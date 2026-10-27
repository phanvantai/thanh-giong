extends RefCounted
## Test nhập liệu (luồng A): cần điều khiển nổi (02 §2.1), chạm đúp (02 §2.3, 07 §7), InputFrame, bàn phím, kịch bản chạm.

const CFG := {"ban_kinh": 28, "vung_chet": 3, "toc_toi_da_o": 0.6, "go_giu_toi_da": 0.15,
	"go_xe_dich_toi_da": 6, "dup_cach_toi_da": 0.25, "dup_khoang_cach_toi_da": 24}


static func tap(j: JoystickLogic, p: Vector2, at: int, hold: int = 3, drift: Vector2 = Vector2.ZERO) -> void:
	j.touch_down(0, p, at)
	if drift != Vector2.ZERO:
		j.touch_move(0, p + drift, at + 1)
	j.touch_up(0, p + drift, at + hold)


func test_joystick_dead_zone_and_speed(t: Object) -> bool:
	var j := JoystickLogic.new(CFG)
	t.eq(j.move_vector(), Vector2.ZERO, "không chạm → 0")
	j.touch_down(0, Vector2(100, 300), 0)
	j.touch_move(0, Vector2(103, 300), 1)
	t.eq(j.move_vector(), Vector2.ZERO, "trong vùng chết 3 px → đứng yên")
	j.touch_move(0, Vector2(100 + 9.9, 300), 2)
	t.near(j.move_vector().x, 0.5, 0.001, "hệ số = (d − 3) / (0,6R − 3)")
	j.touch_move(0, Vector2(100 + 16.8, 300), 3)
	t.near(j.move_vector().length(), 1.0, 0.001, "tốc tối đa ở 60% R")
	j.touch_move(0, Vector2(100, 300 - 20), 4)
	t.near(j.move_vector().y, -1.0, 0.001, "hướng theo gốc → núm")
	j.touch_move(0, Vector2(100, 300 - 90), 5)
	t.near(j.origin.distance_to(j.knob), 28.0, 0.001, "kéo quá R: gốc trượt theo ngón")
	t.eq(j.origin, Vector2(100, 300 - 62), "gốc mới cách núm đúng R")
	j.touch_move(0, Vector2(100, 300 - 42), 6)
	t.near(j.move_vector().y, 1.0, 0.001, "kéo ngược 20 px qua gốc mới → đổi hướng ngay")
	j.touch_down(1, Vector2(10, 10), 7)
	j.touch_move(1, Vector2(200, 10), 8)
	t.near(j.move_vector().y, 1.0, 0.001, "ngón thứ hai bị bỏ qua")
	j.touch_up(0, Vector2(100, 300 - 42), 9)
	t.eq(j.move_vector(), Vector2.ZERO, "nhả tay → 0")
	t.check(not j.is_active(), "hết ngón điều khiển")
	return true


func test_double_tap_valid(t: Object) -> bool:
	var j := JoystickLogic.new(CFG)
	tap(j, Vector2(120, 300), 0)
	t.check(not j.consume_double_tap(), "một cú chưa phải chạm đúp")
	tap(j, Vector2(130, 305), 8)
	t.check(j.consume_double_tap(), "hai cú đúng luật → Hóa Rồng")
	t.check(not j.consume_double_tap(), "cờ chỉ lấy một lần")
	# Cú gõ có xê dịch 5 px (≤ 6) vẫn là cú gõ thứ nhất hợp lệ.
	tap(j, Vector2(60, 300), 100, 3, Vector2(5, 0))
	tap(j, Vector2(62, 300), 108)
	t.check(j.consume_double_tap(), "cú thứ nhất xê dịch 5 px vẫn tính")
	# Sát ngưỡng: giữ 9 bước (150 ms), cách 15 bước (250 ms), cách 24 px.
	tap(j, Vector2(100, 300), 200, 9)
	tap(j, Vector2(124, 300), 224, 9)
	t.check(j.consume_double_tap(), "đúng ngưỡng 150 ms / 250 ms / 24 px vẫn nhận")
	return true


func test_double_tap_rejects(t: Object) -> bool:
	var j := JoystickLogic.new(CFG)
	tap(j, Vector2(100, 300), 0, 10)
	tap(j, Vector2(100, 300), 15)
	t.check(not j.consume_double_tap(), "cú thứ nhất giữ > 150 ms → không")
	tap(j, Vector2(100, 300), 100, 3, Vector2(7, 0))
	tap(j, Vector2(100, 300), 108)
	t.check(not j.consume_double_tap(), "cú thứ nhất kéo > 6 px → không")
	tap(j, Vector2(100, 300), 200)
	tap(j, Vector2(100, 300), 219)
	t.check(not j.consume_double_tap(), "cách > 250 ms → không")
	tap(j, Vector2(100, 300), 300)
	tap(j, Vector2(130, 300), 306)
	t.check(not j.consume_double_tap(), "cách > 24 px → không")
	tap(j, Vector2(100, 300), 400)
	tap(j, Vector2(100, 300), 406, 3, Vector2(4, 0))
	t.check(not j.consume_double_tap(), "cú thứ hai kéo ra khỏi vùng chết → không (luật 3)")
	# Nhấc–đặt lại khi đang chạy: kéo dài rồi nhấc, đặt lại ngay rồi nhấc nhanh.
	j.touch_down(0, Vector2(100, 300), 500)
	for k in 30:
		j.touch_move(0, Vector2(100 + k * 2, 300), 501 + k)
	j.touch_up(0, Vector2(160, 300), 531)
	tap(j, Vector2(160, 300), 534)
	t.check(not j.consume_double_tap(), "nhấc–đặt lại khi đang chạy → không")
	j.touch_down(0, Vector2(160, 300), 540)
	j.touch_move(0, Vector2(150, 300), 541)
	j.touch_up(0, Vector2(150, 300), 542)
	t.check(not j.consume_double_tap(), "cú thứ hai là lần kéo ngắn 10 px → không")
	tap(j, Vector2(100, 300), 600)
	j.touch_down(0, Vector2(100, 300), 605)
	j.touch_up(0, Vector2(100, 300), 625)
	t.check(not j.consume_double_tap(), "cú thứ hai giữ lâu (đặt ngón để chạy) → không")
	t.eq(j.double_tap_count, 0, "không lần nào nhận nhầm")
	return true


func test_input_frame_quantized(t: Object) -> bool:
	var f := InputFrame.new(Vector2(0.123456, -0.98765))
	var v := f.to_ints()
	var g := InputFrame.from_ints(int(v[0]), int(v[1]), int(v[2]) != 0)
	t.eq(g.move, f.move, "nguyên → khung giống hệt")
	var round_trip: Array = JSON.parse_string(JSON.stringify(v))
	t.eq(InputFrame.from_ints(int(round_trip[0]), int(round_trip[1]), false).move, f.move, "qua JSON vẫn bit-đúng")
	t.check(InputFrame.new(Vector2(3, 4)).move.length() <= 1.005, "độ dài ≈ ≤ 1 (lượng tử 1/256; Player còn limit_length)")
	t.check(InputFrame.new().is_idle(), "khung rỗng")
	var m := InputSource.merge(InputFrame.new(Vector2.ZERO, true), InputFrame.new(Vector2.LEFT))
	t.eq(m.move, Vector2.LEFT, "gộp: chạm không di chuyển thì lấy bàn phím")
	t.check(m.ultimate, "gộp: Hóa Rồng từ nguồn bất kỳ")
	return true


func test_keyboard_input(t: Object) -> bool:
	var k := KeyboardInput.new()
	var w := World.new()
	Input.action_press("move_right")
	Input.action_press("move_up")
	var f := k.next_frame(w)
	t.near(f.move.length(), 1.0, 0.01, "8 hướng tốc tối đa")
	t.check(f.move.x > 0.0 and f.move.y < 0.0, "phải + lên")
	Input.action_release("move_right")
	Input.action_release("move_up")
	t.eq(k.next_frame(w).move, Vector2.ZERO, "nhả phím → đứng")
	var ev := InputEventAction.new()
	ev.action = "ultimate"
	ev.pressed = true
	k.handle_event(ev)
	t.check(k.next_frame(w).ultimate, "Space → Hóa Rồng (một lần)")
	t.check(not k.next_frame(w).ultimate, "chỉ một khung")
	return true


func test_touch_input_excludes_hud(t: Object) -> bool:
	var ti := TouchInput.new(CFG)
	ti.excluded_rects.append(Rect2(230, 0, 40, 40))
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = Vector2(100, 20)
	t.check(not ti.handle_event(down), "chạm trong dải HUD 40 px bị bỏ")
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(100, 200)
	ti.handle_event(drag)
	t.check(not ti.is_touching(), "kéo của ngón bị bỏ cũng bỏ")
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = Vector2(100, 200)
	ti.handle_event(up)
	down.index = 1
	down.position = Vector2(100, 300)
	t.check(ti.handle_event(down), "chạm trong vùng chơi được nhận")
	drag.index = 1
	drag.position = Vector2(100, 330)
	ti.handle_event(drag)
	t.near(ti.next_frame(World.new()).move.y, 1.0, 0.01, "kéo xuống 30 px → đi xuống tốc tối đa")
	return true


# ---------------------------------------------------------------- Kịch bản chạm

static func sandbox_world() -> World:
	var T: GDScript = load("res://tests/test_core.gd")
	return T.call("sandbox", 2)


func test_script_input_drag_and_double_tap(t: Object) -> bool:
	var w := sandbox_world()
	var si := ScriptInput.new("""
# đi phải 1 s rồi nhả
giu 100 300
keo 30 0 0.2
cho 1
nha
cho 0.5
cham_dup 120 300
cho 0.2
kiem trang_thai
""", CFG)
	var x0 := w.player.pos.x
	var ult := 0
	var moved_steps := 0
	for i in 200:
		var f := si.next_frame(w)
		if f.ultimate:
			ult += 1
		if f.move != Vector2.ZERO:
			moved_steps += 1
		w.step(f)
	t.eq(si.errors.size(), 0, "kịch bản không lỗi: %s" % ", ".join(si.errors))
	t.check(si.is_finished(), "chạy hết kịch bản")
	t.check(w.player.pos.x - x0 > 60.0, "đi phải được > 60 px (được %.1f)" % (w.player.pos.x - x0))
	t.check(moved_steps >= 70 and moved_steps <= 80, "di chuyển ≈ 1,2 s (được %d bước)" % moved_steps)
	t.eq(ult, 1, "cham_dup sinh đúng một lần Hóa Rồng qua JoystickLogic")
	t.eq(si.joystick.double_tap_count, 1, "JoystickLogic nhận chạm đúp")
	t.eq(si.log_lines.size(), 1, "kiem in một dòng")
	t.check(si.log_lines[0].begins_with("KIỂM dòng 10: trang_thai = "), "định dạng KIỂM dòng N")
	return true


func test_script_input_errors_and_tap(t: Object) -> bool:
	var w := sandbox_world()
	var si := ScriptInput.new("nha\nbay 1 2\ncham 10\ncham 100 300\nkeo 1 1 1\n", CFG)
	for i in 20:
		w.step(si.next_frame(w))
	t.eq(si.errors.size(), 4, "4 lỗi: nha khi chưa giu, lệnh lạ, thiếu tham số, keo khi chưa giu")
	t.eq(si.joystick.double_tap_count, 0, "cham đơn không là chạm đúp")
	t.check(si.is_finished(), "kết thúc")
	return true


func test_script_input_waits_and_choose(t: Object) -> bool:
	var w := sandbox_world()
	var si := ScriptInput.new("cho_the\nchon 2\ncho 0.1\nkiem ky_nang\nthoat\ncho 5\n", CFG)
	for i in 5:
		w.step(si.next_frame(w))
	t.check(si.poll_decision(w) == null, "chưa có thẻ thì chờ")
	w.offer_cards()
	var opts: PackedStringArray = w.awaiting_options
	var d := si.poll_decision(w)
	t.check(d != null and d.kind == "card" and d.value == 1, "chon 2 → card 1")
	t.eq(d.step if d != null else -1, w.step_index, "quyết định ở đúng bước World đang chờ")
	t.check(w.apply_decision(d), "World nhận")
	for i in 10:
		w.step(si.next_frame(w))
	t.eq(si.log_lines.size(), 1, "kiem sau khi chọn")
	t.check(si.log_lines[0].ends_with("%s:1" % opts[1]), "kiem ky_nang = id:1")
	t.check(si.is_finished(), "thoat kết thúc kịch bản")
	return true


func test_script_input_timeout(t: Object) -> bool:
	var w := sandbox_world()
	var si := ScriptInput.new("cho_phong\n", CFG)
	for i in 60 * 121:
		w.step(si.next_frame(w))
	t.eq(si.errors.size(), 1, "cho_phong quá 120 s → lỗi")
	return true


## Chuỗi trọn: chạm đúp (kịch bản) → JoystickLogic → InputFrame.ultimate → World → Hóa Rồng / từ chối.
func test_double_tap_to_dragon_chain(t: Object) -> bool:
	var w := sandbox_world()
	var si := ScriptInput.new("cham_dup 120 300\ncho 0.3\ncham_dup 120 300\ncho 0.3\n", CFG)
	var denied := 0
	var started := 0
	var frames_ult := 0
	for i in 60:
		if i == 20:
			w.player.long_khi = 100.0   # lần chạm đúp thứ hai: Long Khí đầy
		var f := si.next_frame(w)
		if f.ultimate:
			frames_ult += 1
		var ev := w.step(f)
		for e in ev:
			if e["type"] == Events.ULTIMATE_DENIED:
				denied += 1
			elif e["type"] == Events.DRAGON_STARTED:
				started += 1
	t.eq(frames_ult, 2, "hai lần chạm đúp → hai khung ultimate")
	t.eq(denied, 1, "lần 1 chưa đầy Long Khí → ULTIMATE_DENIED")
	t.eq(started, 1, "lần 2 đầy → DRAGON_STARTED")
	t.eq(w.player.state, Player.State.DRAGON, "World đang Hóa Rồng")
	return true


## Kịch bản chạm đi qua cùng bộ lọc vùng nhận chạm như chạm thật (dải HUD + đệm an toàn + nút ≡, 02 §2.1).
func test_script_input_respects_touch_exclusion(t: Object) -> bool:
	var w := sandbox_world()
	var si := ScriptInput.new("giu 100 20\nkeo 0 60 0.2\ncho 0.5\nnha\n", CFG)
	var moved := 0
	for i in 60:
		var f := si.next_frame(w)
		if f.move != Vector2.ZERO:
			moved += 1
		w.step(f)
	t.eq(moved, 0, "giữ trong dải HUD 40 px → bị bỏ (cả kéo theo sau)")
	t.check(si.log_lines.size() == 1 and si.log_lines[0].find("ngoài vùng nhận chạm") >= 0, "ghi nhận chạm bị bỏ")
	# Ô loại trừ (nút ≡) + đệm vùng an toàn chép từ TouchInput của RunController.
	var real := TouchInput.new(CFG)
	real.excluded_rects.append(Rect2(200, 100, 60, 60))
	real.set_safe_top(24.0)
	var si2 := ScriptInput.new("cham_dup 220 120\ncho 0.3\ncham_dup 120 55\ncho 0.3\ncham_dup 120 300\ncho 0.3\n", CFG)
	si2.touch.copy_filter_from(real)
	var w2 := sandbox_world()
	for i in 100:
		w2.step(si2.next_frame(w2))
	t.eq(si2.joystick.double_tap_count, 1, "chỉ chạm đúp ngoài nút ≡ và ngoài dải HUD + đệm (64 px) được tính")
	# Qua RunController: override_source là ScriptInput thì tự chép bộ lọc từ rc.touch.
	var rc := RunController.new()
	rc.save_enabled = false
	rc.record_to_disk = false
	var T: GDScript = load("res://tests/test_core.gd")
	rc.start_new(T.call("header", 6, {"go_loi": {"bat_tu": true}}))
	rc.touch.excluded_rects.append(Rect2(80, 280, 60, 60))
	var si3 := ScriptInput.new("giu 100 300\nkeo 0 -40 0.3\ncho 0.5\nnha\n", CFG)
	rc.override_source = si3
	var y0 := rc.world.player.pos.y
	for i in 60:
		rc.advance(1.0 / 60.0)
	t.near(rc.world.player.pos.y, y0, 0.01, "chạm trong ô loại trừ của rc.touch → kịch bản không điều khiển được")
	rc.free()
	return true
