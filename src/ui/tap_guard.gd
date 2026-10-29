class_name TapGuard
extends RefCounted
## Lọc "chạm đúng nghĩa" cho thẻ (màn Chọn kỹ năng, Miếu) — chơi thử M1 lượt 3 C1: màn chọn thẻ ăn một cú né (đè ngón + kéo 25 px trong
## 0,15 s, giữ 0,5 s) đúng mép thẻ 3 → chọn hộ người chơi. Một lần chạm chỉ được chọn thẻ khi:
##   - ngón đặt xuống SAU lúc thẻ cuối lật xong + chống chạm nhầm (`ready_at`, giây theo đồng hồ của màn);
##   - nhấc lên trong ≤ MAX_S (300 ms);
##   - suốt lúc giữ không xê dịch quá MAX_MOVE (8 px logic) so với chỗ đặt.
## Kéo, giữ, hay ngón đã đặt từ lúc còn đánh nhau đều bị bỏ. Màn gọi `feed(ev, clock)` trong `_input` (trước GUI — Button phát
## `pressed` sau khi `_input` đã thấy sự kiện nhấc ngón), rồi hỏi `is_tap(ready_at, clock)` trong hàm nhận `pressed`.
## Vị trí sự kiện trong `_input` đã là px logic (stretch canvas_items — TouchInput). Chuột trên Mac đi qua `emulate_touch_from_mouse`.
## Kịch bản / bot / phím chọn thẻ qua `choose(i)` trực tiếp, không qua lọc này.

const MAX_S := 0.3
const MAX_MOVE := 8.0

var _down_t: float = -INF
var _down_pos: Vector2 = Vector2.ZERO
var _moved: float = 0.0
var _up_t: float = -INF


## Ghi lại một sự kiện chạm thô. `clock` = đồng hồ của màn (giây). Nhận cả chạm (ScreenTouch/Drag) lẫn chuột (MouseButton/Motion):
## trên điện thoại Godot phát chuột giả TRƯỚC sự kiện chạm gốc (Button phát `pressed` từ chuột giả), trên Mac thì ngược lại — nên đặt /
## nhấc trùng khung (cùng `clock`, cùng chỗ) chỉ tính một lần.
func feed(ev: InputEvent, clock: float) -> void:
	var down := false
	var up := false
	var pos := Vector2.ZERO
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		down = t.pressed
		up = not t.pressed
		pos = t.position
	elif ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		down = mb.pressed
		up = not mb.pressed
		pos = mb.position
	elif ev is InputEventScreenDrag:
		_moved = maxf(_moved, (ev as InputEventScreenDrag).position.distance_to(_down_pos))
		return
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT and _up_t < _down_t:
			_moved = maxf(_moved, mm.position.distance_to(_down_pos))
		return
	else:
		return
	if down:
		if _down_t == clock and pos.distance_to(_down_pos) < 1.0:
			return
		_down_t = clock
		_down_pos = pos
		_moved = 0.0
		_up_t = -INF
	elif up:
		_moved = maxf(_moved, pos.distance_to(_down_pos))
		_up_t = clock


## Lần nhấc ngón gần nhất có phải chạm đúng nghĩa không (ngón đặt sau `ready_at`, ngắn (≤ `max_s`), gần như không xê dịch).
func is_tap(ready_at: float, clock: float, max_s: float = MAX_S) -> bool:
	return reject_reason(ready_at, clock, max_s) == ""


## Vì sao lần nhấc gần nhất KHÔNG là chạm đúng nghĩa ("" = là chạm): "chua_cham" | "khong_cung_khung" | "dat_som" | "giu_lau" | "keo".
## Bản debug in ra để soi chạm bị bỏ trên máy thật (duyệt RC 30/10 N4).
func reject_reason(ready_at: float, clock: float, max_s: float = MAX_S) -> String:
	if _up_t == -INF or _down_t == -INF:
		return "chua_cham"
	if clock - _up_t > 0.05:          # `pressed` phải đến ngay sau lần nhấc (cùng khung)
		return "khong_cung_khung"
	if _down_t < ready_at:
		return "dat_som"
	if _up_t - _down_t > max_s:
		return "giu_lau"
	if _moved > MAX_MOVE:
		return "keo"
	return ""


## Vừa có một lần nhấc ngón thật (cùng khung với `pressed`)? Không có → nút được bấm bằng mã (kịch bản / test), không qua lọc.
func just_released(clock: float) -> bool:
	return _up_t != -INF and clock - _up_t <= 0.05


## Mô phỏng một lần chạm (test): đặt ở `at` lúc `t0`, nhấc ở `at + move` lúc `t1`.
func simulate(at: Vector2, t0: float, t1: float, move: Vector2 = Vector2.ZERO) -> void:
	var d := InputEventScreenTouch.new()
	d.pressed = true
	d.position = at
	feed(d, t0)
	if move != Vector2.ZERO:
		var m := InputEventScreenDrag.new()
		m.position = at + move
		feed(m, (t0 + t1) / 2.0)
	var u := InputEventScreenTouch.new()
	u.pressed = false
	u.position = at + move
	feed(u, t1)
