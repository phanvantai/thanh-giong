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


func _ready() -> void:
	if touch == null:
		touch = TouchInput.new(RulesData.get_default().player.get("can_dieu_khien", {}))


## Bắt đầu lượt mới.
func start_new(header: Dictionary, rules: RulesData = null) -> void:
	if touch == null:
		touch = TouchInput.new((rules if rules != null else RulesData.get_default()).player.get("can_dieu_khien", {}))
	world = World.new()
	world.start(header, rules)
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


## Tiến theo thời gian thật `delta` giây. Trả số bước đã chạy (test gọi trực tiếp).
func advance(delta: float) -> int:
	if world == null or paused:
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
	return n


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
