class_name RunController
extends Node
## Điều khiển một lượt có hình (docs/07 §3.3): giữ World, gọi `step()` theo đồng hồ cố định 60 Hz tích lũy,
## khựng hình / chậm thời gian / tạm dừng (chỉ là không gọi hoặc gọi ít step), gộp nguồn điều khiển (chạm + bàn phím
## hoặc kịch bản / bot), chuyển RunDecision từ UI vào World, ghi cả hai luồng vào RunRecorder, lưu đầu phòng qua SaveIO.
## `run.tscn` (luồng F) gắn script này vào nút gốc; WorldView/HUD nghe tín hiệu và đọc `world`.

signal events_emitted(events: Array[Dictionary])
signal decision_requested(kind: String, options: Variant)
signal run_finished(result: String, record: Dictionary)
## Quảng cáo thưởng xin qua `request_ad` đã xong (`ok` = đã trả thưởng và World đã nhận quyết định `<kind> = "ad"`).
signal ad_finished(kind: String, placement: String, ok: bool)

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
## Lưu đầu phòng hoãn sang khung kế (M2: tách việc ghi file khỏi khung dựng phòng — khung vào phòng trùm trên Pixel 3 sát 150 ms).
## Lúc chết / hồi sinh vẫn ghi ngay (04 §8: tắt app lúc chết không được hồi sinh miễn phí).
var _save_pending: bool = false
var _freeze_left: float = 0.0        # đứng hình thật do lõi yêu cầu (`tutorial_hint.pause`), không tính vào trần khựng hình
var _ad_pending: Dictionary = {}     # {kind, placement, t_ms} khi đang chờ quảng cáo thưởng
var _ad_expired: Dictionary = {}     # lượt chờ vừa hết hạn / bị hủy {kind, placement}: thưởng tới muộn vẫn nhận nếu World còn chờ đúng `kind`
## Hết hạn chờ quảng cáo (giây thật): nhà cung cấp không phát `rewarded` (không tải được, bị đóng) thì sau ngần này `_ad_pending` tự gỡ
## (`ad_finished(kind, placement, false)`) — không kẹt mọi `request_ad` sau đó. Cũng tự gỡ khi World thôi chờ `kind`.
var ad_timeout_s: float = 60.0
## Nhà cung cấp quảng cáo thay cho autoload `Monetization` (test, công cụ). null = tìm `/root/Monetization`.
var ads_provider: Object = null


func _ready() -> void:
	if touch == null:
		touch = TouchInput.new(RulesData.get_default().player.get("can_dieu_khien", {}))


## Biên dịch nền script AI quái/trùm (EnemyAI.prefetch) để vào phòng có kiểu quái mới / phòng Thuồng Luồng không khựng
## (Pixel 3 lượt 2: khựng vào phòng 10 222–419 ms). Chỉ khi có hình — headless (test, bot, công cụ) bỏ qua: không cần khung mượt,
## và không để lượt nạp nền treo lúc thoát. Gọi SAU khi World đã dựng phòng đầu (kiểu quái phòng đầu nạp đồng bộ như cũ): chờ một lượt
## nạp nền chưa xong trên luồng chính làm Godot xả hàng đợi lệnh hoãn giữa `_ready` → `add_child()` của nút khác hỏng (Pixel 3 21:55:
## mất PerfLog). Phòng 2 trở đi tới sau ≥ 10 s, lúc đó mọi lượt nạp nền đã xong.
func _prefetch_ai(rules: RulesData) -> void:
	prefetch_core(rules)


## Biên dịch nền lõi (`World.prefetch`: `skill_effects.gd` + AI quái / trùm) — chỉ khi có hình. Luồng F gọi lúc Làng / màn khởi động /
## chọn chương HIỆN LÊN (≥ vài khung trước `start_new` / `resume`) để `World.start` đầu tiên không biên dịch `skill_effects.gd` trên luồng
## chính. Đừng gọi ngay trước `start_new` trong cùng khung (World sẽ phải chờ lượt nạp nền — xem `World.prefetch`). Trả số lượt vừa xin.
static func prefetch_core(rules: RulesData = null) -> int:
	if DisplayServer.get_name() == "headless":
		return 0
	return World.prefetch(rules if rules != null else RulesData.get_default())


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
	var t0 := Time.get_ticks_usec()
	advance(delta)
	SpikeTrace.add("rc_advance", Time.get_ticks_usec() - t0)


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
	if not _ad_pending.is_empty():
		_expire_ad_pending()
	if _save_pending:
		_save_pending = false
		if save_enabled and world != null and not world.room_snapshot.is_empty() and not world.is_over():
			var ts := Time.get_ticks_usec()
			SaveIO.save_run_async(world.room_snapshot)
			SpikeTrace.add("save_run", Time.get_ticks_usec() - ts)
	if world == null or paused or is_script_held():
		_stall_s = 0.0
		return 0
	if _freeze_left > 0.0:
		_freeze_left = maxf(0.0, _freeze_left - delta)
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
	var t0 := Time.get_ticks_usec()
	var f := _gather_input()
	recorder.record_input(world.step_index, f)
	var t1 := Time.get_ticks_usec()
	var evs := world.step(f)
	var t2 := Time.get_ticks_usec()
	SpikeTrace.add("input", t1 - t0)
	SpikeTrace.add("core", t2 - t1)
	_after_events(evs)
	SpikeTrace.add("events_all", Time.get_ticks_usec() - t2)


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
				if str(e["kind"]) == RunDecision.START_BONUS:
					# Đầu lượt chờ Hành Trang (chưa có phòng nào): lưu bản "trước lượt rút" như đầu phòng — tắt app / "Lưu và về Làng" lúc đang
					# chọn thì Làng có thẻ "Tiếp tục" và hỏi lại đúng bộ thẻ (World._begin_start_bonus; chơi thử 29/10 mất lượt).
					_on_room_started()
				var tdq := Time.get_ticks_usec()
				decision_requested.emit(str(e["kind"]), e["options"])
				SpikeTrace.add("decision_emit", Time.get_ticks_usec() - tdq)
			Events.TUTORIAL_HINT:
				_freeze_left = maxf(_freeze_left, float(e.get("pause", 0.0)))
			Events.ROOM_EXITED:
				if int(e.get("room", -1)) == 0 and world.state.has_tutorial():
					_mark_tutorial_done()
			Events.RUN_ENDED:
				_on_run_ended(str(e["result"]))
	var tee := Time.get_ticks_usec()
	events_emitted.emit(events)
	SpikeTrace.add("events_emit", Time.get_ticks_usec() - tee)


## Hết phòng 0 (05 §7.1): hồ sơ ghi `huong_dan_xong` — lần mở app sau (dù lượt này chưa hết) không chiếu lại phòng 0.
func _mark_tutorial_done() -> void:
	if not save_enabled:
		return
	var d := Profile.data()
	if not bool(d.get("huong_dan_xong", false)):
		d["huong_dan_xong"] = true
		Profile.save()


## Phòng 0 không lưu đầu phòng (05 §7.1 "lần mở đầu tiên"): tắt app giữa phòng 0 thì lần mở sau vẫn là lần đầu (vào lại phòng 0),
## không hiện Làng với thẻ "Tiếp tục".
func _in_tutorial_room() -> bool:
	return world != null and world.room != null and world.room.is_tutorial_room()


func _on_room_started() -> void:
	if _in_tutorial_room():
		return
	if save_enabled and world != null and not world.room_snapshot.is_empty():
		_save_pending = true   # ghi ở đầu lần `advance` kế (khung sau) — xem `_save_pending`


## Ghi ngay bản lưu đầu phòng đang có (nút "Lưu và về Làng" của Tạm dừng, app xuống nền — 05 §4.7, 04 §8). Trả true nếu đã ghi.
## Tiếp tục bằng `resume(SaveIO.load_run())`: vào lại **đầu** phòng (tiến độ trong phòng dở dang bị bỏ), đang chờ hồi sinh thì vào thẳng bảng Hồi sinh?.
func save_now() -> bool:
	_save_pending = false
	if not save_enabled or world == null or world.room_snapshot.is_empty() or world.is_over() or _in_tutorial_room():
		return false
	return SaveIO.save_run(world.room_snapshot)


func _on_run_ended(result: String) -> void:
	if _finished_sent:
		return
	_finished_sent = true
	_save_pending = false
	if save_enabled:
		SaveIO.clear_run()
	var rec := recorder.finish(world)
	if record_to_disk:
		var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
		RunRecorder.save_json(rec, "user://phat_lai/%s.json" % stamp)
	run_finished.emit(result, rec)


# =====================================================================================================
# Quảng cáo thưởng (hồi sinh `hoi_sinh`, đổi thẻ `doi_the` — 04 §7.1) qua autoload `Monetization` (luồng M, Stub mặc định)
# =====================================================================================================

## Nhà cung cấp quảng cáo: `Monetization.ads` (AdsProvider, 07 §11) nếu có, không thì chính `Monetization`; null nếu không có autoload.
func _ads() -> Object:
	if ads_provider != null:
		return ads_provider
	var m := get_node_or_null("/root/Monetization") if is_inside_tree() else null
	if m == null:
		return null
	var a: Variant = m.get("ads")
	return a as Object if a is Object and a != null else m


## Nhà cung cấp quảng cáo của lượt (giao diện trong trận dùng chung: RunOverlay, CardPick). null nếu không có.
func ads() -> Object:
	return _ads()


## Điểm đặt `placement` có quảng cáo không (`is_available` / `ads_available`). Không có nhà cung cấp → false (giao diện ẩn nút quảng cáo).
func ad_available(placement: String) -> bool:
	var a := _ads()
	if a == null:
		return false
	if a.has_method("is_available"):
		return bool(a.call("is_available", placement))
	if a.has_method("ads_available"):
		return bool(a.call("ads_available", placement))
	return false


## Xin quảng cáo thưởng cho quyết định `kind` (`"revive"` → `hoi_sinh`, `"reroll"` → `doi_the`): gọi `show_rewarded(placement)` và chờ
## tín hiệu `rewarded(placement, ok)`; `ok` thì gửi `RunDecision(kind, "ad")` (07 §7: "ad" chỉ ghi khi quảng cáo đã trả ok). Trả false nếu
## không xin được (không có nhà cung cấp, không khả dụng, đang chờ một quảng cáo khác, World không chờ `kind`). Kết quả: `ad_finished`.
func request_ad(kind: String, placement: String = "") -> bool:
	if placement == "":
		placement = {"revive": "hoi_sinh", "reroll": "doi_the"}.get(kind, kind)
	if not _ad_pending.is_empty():
		_expire_ad_pending()
	if world == null or not _ad_pending.is_empty():
		return false
	if not _world_awaits_ad(kind):
		return false
	var a := _ads()
	if a == null or not a.has_method("show_rewarded") or not a.has_signal("rewarded") or not ad_available(placement):
		return false
	_ad_pending = {"kind": kind, "placement": placement, "t_ms": Time.get_ticks_msec()}
	_ad_expired = {}
	# Nối một lần (không ONE_SHOT): tín hiệu của placement khác không được tiêu mất lượt chờ này (`_on_ad_rewarded` bỏ qua nó).
	if not a.is_connected("rewarded", _on_ad_rewarded):
		a.connect("rewarded", _on_ad_rewarded)
	a.call("show_rewarded", placement)
	return true


## Đang chờ quảng cáo thưởng (giao diện khóa nút quảng cáo).
func is_ad_pending() -> bool:
	return not _ad_pending.is_empty()


## Hủy lượt chờ quảng cáo (giao diện: người chơi đóng bảng, app quay lại mà không có thưởng). Phát `ad_finished(…, false)`.
## Thưởng tới muộn vẫn được nhận nếu World còn chờ đúng quyết định đó.
func cancel_ad() -> void:
	if _ad_pending.is_empty():
		return
	var p := _ad_pending
	_ad_pending = {}
	_ad_expired = {"kind": p["kind"], "placement": p["placement"]}
	ad_finished.emit(str(p["kind"]), str(p["placement"]), false)


func _world_awaits_ad(kind: String) -> bool:
	return world != null and world.is_awaiting() and world.awaiting_kind == (RunDecision.CARD if kind == RunDecision.REROLL else kind)


## Gỡ lượt chờ quá `ad_timeout_s` giây thật hoặc World không còn chờ `kind` (đã chọn cách khác, hết lượt).
func _expire_ad_pending() -> void:
	var waited := float(Time.get_ticks_msec() - int(_ad_pending.get("t_ms", 0))) / 1000.0
	if waited >= ad_timeout_s or not _world_awaits_ad(str(_ad_pending["kind"])):
		cancel_ad()


## Hồi sinh bằng quảng cáo (bảng "Hồi sinh?", 02 §10: 1 lần mỗi lượt — chung với ngọc, World giữ quyền).
func request_revive_ad() -> bool:
	return request_ad(RunDecision.REVIVE, "hoi_sinh")


## Tín hiệu `rewarded(placement, ok)` của nhà cung cấp: chỉ nhận khi `placement` khớp lượt đang chờ (placement khác → bỏ qua, vẫn chờ).
## Không có lượt chờ mà khớp lượt vừa hết hạn / bị hủy và World còn chờ đúng quyết định → vẫn trả thưởng (người chơi đã xem hết).
func _on_ad_rewarded(placement: String, ok: bool) -> void:
	var p := _ad_pending
	var late := false
	if p.is_empty():
		p = _ad_expired
		late = true
	if p.is_empty() or str(p["placement"]) != placement:
		return
	_ad_pending = {}
	_ad_expired = {}
	var kind := str(p["kind"])
	if late and not (ok and _world_awaits_ad(kind)):
		return
	var accepted := false
	if ok:
		accepted = submit_decision(kind, "ad")
	ad_finished.emit(kind, placement, accepted)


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
	if p and _save_pending:
		# Đầu phòng chưa kịp ghi (hoãn sang khung kế) mà đã Tạm dừng: ghi luôn — đang dừng thì `advance` không chạy, tắt app lúc này
		# (kịch bản `huong_dan`: vào phòng 1 → ≡ → `mo_lai` cùng khung) không được mất bản lưu đầu phòng.
		save_now()
	if p and touch != null:
		touch.joystick.cancel()


## Hệ số nội suy 0..1 giữa bước trước và bước hiện tại (view vẽ mượt trên màn 90/120 Hz, docs/07 §8).
func interpolation_alpha() -> float:
	return clampf(_acc / World.DT, 0.0, 1.0)
