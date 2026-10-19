class_name RunController
extends Node
## Điều khiển một lượt có hình (docs/07 §3.3): giữ World, gọi `step()` theo đồng hồ cố định 60 Hz tích lũy,
## khựng hình / chậm thời gian / tạm dừng (chỉ là không gọi hoặc gọi ít step), gộp nguồn điều khiển (chạm + bàn phím
## hoặc kịch bản / bot), chuyển RunDecision từ UI vào World, ghi cả hai luồng vào RunRecorder, lưu đầu phòng qua SaveIO.
## `run.tscn` (luồng F) gắn script này vào nút gốc; WorldView/HUD nghe tín hiệu và đọc `world`.

signal events_emitted(events: Array[Dictionary])
signal decision_requested(kind: String, options: Variant)
signal run_finished(result: String, record: Dictionary)

const MAX_STEPS_PER_FRAME := 8
const HITSTOP_BUDGET_S := 0.1       # khựng hình không cộng quá 100 ms mỗi giây (02 §12)
const STALL_WARN_S := 2.0           # chốt chống đứng hình: World đang PLAYING (không tạm dừng, không chờ) mà không tiến bước quá 2 s thật

var world: World
var recorder: RunRecorder = RunRecorder.new()
var touch: TouchInput
var keyboard: KeyboardInput = KeyboardInput.new()
## Nguồn thay cho chạm + bàn phím (ScriptInput, BotInput). null = người chơi thật.
var override_source: InputSource = null
var paused: bool = false
var speed: float = 1.0               # --toc=N (tua nhanh khi máy tự chơi)
var save_enabled: bool = true
var record_to_disk: bool = true      # ghi user://phat_lai/<thời điểm>.json khi hết lượt

var _acc: float = 0.0
var _hitstop_left: float = 0.0
var _hitstop_used: float = 0.0
var _hitstop_window: float = 0.0
var _slow_scale: float = 1.0
var _slow_left: float = 0.0
var _finished_sent: bool = false
var _stall_s: float = 0.0
var _stall_step: int = -1
var _stall_reported: float = 0.0
## Số lần chốt chống đứng hình đã báo (test đọc; báo cáo chơi thử 19/10 C1: đứng hình ở phòng 6, chưa tái hiện).
var stall_reports: int = 0


func _ready() -> void:
	if touch == null:
		touch = TouchInput.new(RulesData.get_default().player.get("can_dieu_khien", {}))


## Biên dịch nền script AI quái/trùm (EnemyAI.prefetch) để vào phòng có kiểu quái mới / phòng Thuồng Luồng không khựng
## (Pixel 3 lượt 2: khựng vào phòng 10 222–419 ms). Chỉ khi có hình — headless (test, bot, công cụ) bỏ qua: không cần khung mượt,
## và không để lượt nạp nền treo lúc thoát. Gọi SAU khi World đã dựng phòng đầu (kiểu quái phòng đầu nạp đồng bộ như cũ): chờ một lượt
## nạp nền chưa xong trên luồng chính làm Godot xả hàng đợi lệnh hoãn giữa `_ready` → `add_child()` của nút khác hỏng (Pixel 3 21:55:
## mất PerfLog). Phòng 2 trở đi tới sau ≥ 10 s, lúc đó mọi lượt nạp nền đã xong.
func _prefetch_ai(rules: RulesData) -> void:
	if DisplayServer.get_name() == "headless":
		return
	EnemyAI.prefetch(rules if rules != null else RulesData.get_default())


## Bắt đầu lượt mới.
func start_new(header: Dictionary, rules: RulesData = null) -> void:
	if touch == null:
		touch = TouchInput.new((rules if rules != null else RulesData.get_default()).player.get("can_dieu_khien", {}))
	world = World.new()
	world.start(header, rules)
	_prefetch_ai(rules)
	recorder.begin(header)
	_finished_sent = false
	_after_events(world.take_events())


## Tiếp tục từ bản lưu đầu phòng (SaveIO.load_run()). Bản phát lại của lượt tiếp tục mang trạng thái đầu phòng đó
## (`dau_phong`) + input/decisions từ lúc nạp → RunRecorder.replay dựng lại bằng World.restore, phát lại được.
func resume(snapshot: Dictionary, rules: RulesData = null) -> void:
	if touch == null:
		touch = TouchInput.new((rules if rules != null else RulesData.get_default()).player.get("can_dieu_khien", {}))
	world = World.new()
	world.restore(snapshot, rules)
	_prefetch_ai(rules)
	recorder.begin(world.state.to_header(), snapshot)
	_finished_sent = false
	_after_events(world.take_events())


func _process(delta: float) -> void:
	advance(delta)


func _input(ev: InputEvent) -> void:
	if world == null:
		return
	keyboard.handle_event(ev)
	if touch == null or override_source != null:
		return
	if world.phase != World.Phase.PLAYING or paused:
		# Đang chọn thẻ / tạm dừng: chạm thuộc về lớp phủ UI, cần điều khiển nhả ra.
		touch.joystick.cancel()
		return
	touch.current_step = world.step_index
	touch.handle_event(ev)


## Kịch bản chạm đang bị giữ (`anh` chờ khung vẽ, `nut` chờ thẻ lật): World **không chạy bước** — kịch bản tất định dù cửa sổ bị che
## (khung vẽ đứng thì World cũng đứng, không để nhân vật chết trong lúc kịch bản chờ ảnh).
func is_script_held() -> bool:
	return override_source is ScriptInput and (override_source as ScriptInput).is_held()


## Tiến theo thời gian thật `delta` giây. Trả số bước đã chạy (test gọi trực tiếp).
func advance(delta: float) -> int:
	if world == null or paused or is_script_held():
		_stall_s = 0.0
		return 0
	_hitstop_window += delta
	if _hitstop_window >= 1.0:
		_hitstop_window = 0.0
		_hitstop_used = 0.0
	var d := delta * speed
	if _hitstop_left > 0.0:
		var used := minf(_hitstop_left, delta)
		_hitstop_left -= used
		if _hitstop_left < 0.0001:
			_hitstop_left = 0.0
			used = delta if used > delta - 0.0001 else used
		d = (delta - used) * speed
	if _slow_left > 0.0:
		_slow_left = maxf(0.0, _slow_left - delta)
		d *= _slow_scale
	_acc += d
	var n := 0
	var max_steps := maxi(MAX_STEPS_PER_FRAME, ceili(speed) * MAX_STEPS_PER_FRAME)
	while _acc >= World.DT and n < max_steps:
		if world.is_over():
			_acc = 0.0
			break
		if world.is_awaiting():
			_poll_sources_for_decision()
			if world.is_awaiting():
				_acc = 0.0
				break
			continue
		_acc -= World.DT
		_sim_step()
		n += 1
	if n >= max_steps:
		_acc = 0.0   # máy chậm: bỏ phần dư thay vì dồn
	if world.is_awaiting():
		_poll_sources_for_decision()
	_watch_stall(delta)
	return n


## Chốt chống đứng hình: World ở PLAYING mà `step_index` không đổi quá STALL_WARN_S giây thật → in trạng thái đồng hồ ra log (mỗi 10 s
## một lần trong cùng một lần đứng) và gỡ khựng hình / chậm thời gian / phần dư (nếu đó là nguyên nhân thì lượt chạy tiếp).
func _watch_stall(delta: float) -> void:
	if world.phase != World.Phase.PLAYING:
		_stall_s = 0.0
		_stall_step = world.step_index
		return
	if world.step_index != _stall_step:
		_stall_step = world.step_index
		_stall_s = 0.0
		_stall_reported = 0.0
		return
	_stall_s += delta
	if _stall_s < STALL_WARN_S or _stall_s - _stall_reported < (10.0 if _stall_reported > 0.0 else 0.0):
		return
	_stall_reported = _stall_s
	stall_reports += 1
	var src := "người chơi" if override_source == null else str(override_source.get_script().get_global_name())
	push_warning(("RunController: World không tiến bước %.1f s (bước %d, phòng %d) — delta=%.4f acc=%.4f speed=%.2f hitstop_left=%.4f " +
		"hitstop_used=%.4f slow_left=%.3f slow_scale=%.3f paused=%s awaiting=%s held=%s nguồn=%s") % [_stall_s, world.step_index,
		world.state.room_index, delta, _acc, speed, _hitstop_left, _hitstop_used, _slow_left, _slow_scale, paused, world.is_awaiting(),
		is_script_held(), src])
	_hitstop_left = 0.0
	_slow_left = 0.0
	_slow_scale = 1.0


## Một bước mô phỏng: lấy InputFrame, ghi, step, xử lý sự kiện.
func _sim_step() -> void:
	var f := _gather_input()
	recorder.record_input(world.step_index, f)
	_after_events(world.step(f))


func _gather_input() -> InputFrame:
	if override_source != null:
		if override_source is ScriptInput and touch != null:
			# Kịch bản chạm đi qua cùng bộ lọc vùng nhận chạm như chạm thật (dải HUD + đệm an toàn + nút ≡, 02 §2.1).
			(override_source as ScriptInput).touch.copy_filter_from(touch)
		return override_source.next_frame(world)
	var t := touch.next_frame(world) if touch != null else InputFrame.new()
	return InputSource.merge(t, keyboard.next_frame(world))


func _poll_sources_for_decision() -> void:
	var d: RunDecision = null
	if override_source != null:
		d = override_source.poll_decision(world)
	else:
		d = keyboard.poll_decision(world)
	if d != null:
		_apply(d)


## UI gọi khi người chơi chọn (thẻ, hồi sinh, bỏ lượt...). Trả true nếu World nhận.
func submit_decision(kind: String, value: Variant) -> bool:
	if world == null:
		return false
	return _apply(RunDecision.new(world.step_index, kind, value))


func _apply(d: RunDecision) -> bool:
	var ok := world.apply_decision(d)
	if ok:
		recorder.record_decision(d)
		_after_events(world.take_events())
	return ok


func _after_events(events: Array[Dictionary]) -> void:
	if events.is_empty():
		return
	for e in events:
		match str(e["type"]):
			Events.ROOM_STARTED:
				_on_room_started()
			Events.PLAYER_DIED, Events.PLAYER_REVIVED:
				# Chết: ghi `cho_hoi_sinh = true` ngay (04 §8). Hồi sinh: ghi lại để bản lưu mang quyền hồi sinh đã dùng.
				if save_enabled and not world.room_snapshot.is_empty():
					SaveIO.save_run(world.room_snapshot)
			Events.DECISION_NEEDED:
				decision_requested.emit(str(e["kind"]), e["options"])
			Events.RUN_ENDED:
				_on_run_ended(str(e["result"]))
	events_emitted.emit(events)


func _on_room_started() -> void:
	if save_enabled and world != null and not world.room_snapshot.is_empty():
		SaveIO.save_run(world.room_snapshot)


func _on_run_ended(result: String) -> void:
	if _finished_sent:
		return
	_finished_sent = true
	if save_enabled:
		SaveIO.clear_run()
	var rec := recorder.finish(world)
	if record_to_disk:
		var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
		RunRecorder.save_json(rec, "user://phat_lai/%s.json" % stamp)
	run_finished.emit(result, rec)


## Khựng hình (giây thật). Không cộng dồn quá HITSTOP_BUDGET_S mỗi giây.
func hitstop(seconds: float) -> void:
	var allow := maxf(0.0, HITSTOP_BUDGET_S - _hitstop_used)
	var s := minf(seconds, allow)
	if s <= 0.0:
		return
	_hitstop_used += s
	_hitstop_left = maxf(_hitstop_left, s)


## Chậm thời gian (vd. trùm chết 0,25× trong 1,2 s).
func slow_motion(scale: float, seconds: float) -> void:
	_slow_scale = scale
	_slow_left = seconds


func set_paused(p: bool) -> void:
	paused = p
	if p and touch != null:
		touch.joystick.cancel()


## Hệ số nội suy 0..1 giữa bước trước và bước hiện tại (view vẽ mượt trên màn 90/120 Hz, docs/07 §8).
func interpolation_alpha() -> float:
	return clampf(_acc / World.DT, 0.0, 1.0)
