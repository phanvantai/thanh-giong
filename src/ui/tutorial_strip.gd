class_name TutorialStrip
extends Control
## Dải chữ hướng dẫn phòng 0 "Bãi Biển" (docs/05 §7.1) — lớp con của HUD. Chỉ HIỆN những gì lõi báo (`tutorial_hint {step, hint, pause}`
## của `src/core/tutorial.gd`): không tự đếm, không tự sang bước → bản phát lại, bot và kịch bản thấy cùng một chuỗi bước.
##
##   di        — "Kéo ở đâu cũng được để đi" + bàn tay động (ngón kéo qua lại ở nửa dưới phòng).
##   ban       — "Thả tay ra để tự đánh" + vòng nhấc ngón; lần đầu đạn chạm đá: dòng phụ "Đứng sau đá để chặn đạn" (4 s).
##   vach_do   — "Vạch đỏ là đòn sắp tới — chạy khỏi vạch!" (chữ son; trận đứng 0,3 s do RunController).
##   hoa_rong  — "Chạm nhanh hai lần để Hóa Rồng" + hai vòng nhấp ở thanh Long Khí.
##   ra_cua    — "Vào Biển Đông" + mũi tên chỉ cửa (dải hạ xuống giữa phòng để không che cửa).
## Dải ở lại tới khi lõi báo bước kế (không tự tắt sau vài giây như dải thông báo 05 §3); rời phòng 0 thì tắt.
## Không nhận chạm (MOUSE_FILTER_IGNORE) — chạm ở đâu cũng là cần (02 §2.1).
##
## Ví dụ (Hud):
##   strip.show_hint("ban", "huong_dan_tha_tay")
##   strip.hint_key()     # "huong_dan_tha_tay" — lệnh kịch bản `kiem dai_huong_dan`

const TEXT_PX := 12
const SUB_PX := 10
const MAX_W := 244.0
const TOP_GAP := 22.0           # dưới mép trên phòng (hàng 1–2, như dải thông báo)
const DOOR_GAP := 92.0          # bước ra_cua: dải hạ xuống, mũi tên chỉ cửa ở trên
const SUB_TIME := 4.0
## Khóa dịch `ui.huong_dan.*` theo khóa `hint` của lõi, kèm chữ dự phòng (05 §7.1).
const TEXTS := {
	"huong_dan_keo_de_di": ["ui.huong_dan.keo_de_di", "Kéo ở đâu cũng được để đi"],
	"huong_dan_tha_tay": ["ui.huong_dan.tha_tay", "Thả tay ra để tự đánh"],
	"huong_dan_sau_da": ["ui.huong_dan.sau_da", "Đứng sau đá để chặn đạn"],
	"huong_dan_vach_do": ["ui.huong_dan.vach_do", "Vạch đỏ là đòn sắp tới — chạy khỏi vạch!"],
	"huong_dan_cham_dup": ["ui.huong_dan.cham_dup", "Chạm nhanh hai lần để Hóa Rồng"],
	"huong_dan_vao_bien": ["ui.huong_dan.vao_bien", "Vào Biển Đông"],
}
const SUB_HINTS: PackedStringArray = ["huong_dan_sau_da"]   # dòng phụ, không thay dải chính

## Gốc phòng trên màn (px logic) và đệm an toàn — HUD cập nhật mỗi khung.
var room_offset: Vector2 = Vector2(7, 40)
var safe_top: float = 0.0
## Tâm thanh Long Khí trên màn (bước hoa_rong) — HUD đặt.
var lk_center: Vector2 = Vector2(55, 24)

var _step: String = ""
var _hint: String = ""
var _sub_hint: String = ""
var _sub_left: float = 0.0
var _t: float = 0.0
var _label: Label
var _sub: Label


## Dựng ngay trong _init (không chờ _ready): HUD tạo dải trong _ready của nó; test headless dựng cây không phát _ready.
func _init() -> void:
	name = "DaiHuongDan"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label = _make_label(TEXT_PX, UiKit.GIAY)
	_sub = _make_label(SUB_PX, UiKit.NGHE)
	visible = false


func _make_label(px: int, col: Color) -> Label:
	var l := UiKit.label("", px, col, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


static func text_for(hint: String) -> String:
	var pair: Array = TEXTS.get(hint, [])
	if pair.is_empty():
		return UiKit.tr_or("ui." + hint, hint)
	return UiKit.tr_or(str(pair[0]), str(pair[1]))


## Lõi báo một bước / một câu nhắc (`tutorial_hint`).
func show_hint(step: String, hint: String) -> void:
	if SUB_HINTS.has(hint):
		_sub_hint = hint
		_sub_left = SUB_TIME
		_sub.text = text_for(hint)
	else:
		_step = step
		_hint = hint
		_label.text = text_for(hint)
		_label.add_theme_color_override("font_color", UiKit.SON_NHAT if step == "vach_do" else UiKit.GIAY)
		_t = 0.0
		if step != "ban":
			_sub_left = 0.0
	visible = true
	_layout()
	queue_redraw()


## Lõi đã sang bước `step` mà chưa báo câu nhắc (vd. Cá Kiếm vừa hiện, vạch đỏ chưa có): thôi hiện câu của bước cũ.
func hide_main(p_step: String) -> void:
	_step = p_step
	_hint = ""
	_label.text = ""
	_sub_left = 0.0
	visible = false


## Rời phòng 0: tắt hẳn.
func clear() -> void:
	_step = ""
	_hint = ""
	_sub_hint = ""
	_sub_left = 0.0
	visible = false


func step() -> String:
	return _step


## Khóa `hint` của dải chính ("" khi tắt).
func hint_key() -> String:
	return _hint if visible else ""


func sub_key() -> String:
	return _sub_hint if visible and _sub_left > 0.0 else ""


func text() -> String:
	return _label.text if visible else ""


## Ô dải chính trên màn (px logic) — test kiểm chữ không tràn màn.
func strip_rect() -> Rect2:
	return _strip_rect(UiKit.view_size(self))


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _sub_left > 0.0:
		_sub_left = maxf(0.0, _sub_left - delta)
	_layout()
	queue_redraw()


func _strip_y() -> float:
	return room_offset.y + (DOOR_GAP if _step == "ra_cua" else TOP_GAP)


func _strip_rect(vp: Vector2) -> Rect2:
	var w := minf(vp.x - 16.0, MAX_W)
	var h := maxf(_label.size.y, float(TEXT_PX) + 6.0) + 12.0
	return Rect2(roundf((vp.x - w) / 2.0), roundf(_strip_y()), w, h)


func _layout() -> void:
	var vp := UiKit.view_size(self)
	var w := minf(vp.x - 16.0, MAX_W)
	_label.custom_minimum_size = Vector2(w - 26.0, 0)
	_label.size = Vector2(w - 26.0, 0)
	_label.reset_size()
	var r := _strip_rect(vp)
	_label.position = Vector2(r.position.x + 15.0, r.position.y + (r.size.y - _label.size.y) / 2.0)
	_label.modulate.a = 1.0   # hiện ngay, không mờ dần: đọc được ngay khung đầu (vạch đỏ đứng hình 0,3 s đúng lúc này)
	var show_sub := _sub_left > 0.0
	_sub.visible = show_sub
	if show_sub:
		_sub.custom_minimum_size = Vector2(w - 40.0, 0)
		_sub.size = Vector2(w - 40.0, 0)
		_sub.reset_size()
		_sub.position = Vector2(r.position.x + 20.0, r.end.y + 8.0)
		_sub.modulate.a = clampf(minf((SUB_TIME - _sub_left) / 0.15, _sub_left / 0.3), 0.0, 1.0)


func _draw() -> void:
	if _hint == "":
		return
	var vp := UiKit.view_size(self)
	var r := _strip_rect(vp)
	var a := 1.0
	# Dải mực (nền giấy dó tối) + mép giấy + dấu son bên trái (như dải thông báo 05 §3, đậm hơn để đọc trên bãi cát sáng).
	draw_rect(r.grow(1.0), Color(UiKit.GIAY_TOI, 0.9 * a))
	draw_rect(r, Color(UiKit.MUC, 0.92 * a))
	draw_rect(Rect2(r.position + Vector2(4, 4), Vector2(5, r.size.y - 8)), Color(UiKit.SON, a))
	if _sub_left > 0.0:
		var sr := Rect2(Vector2(r.position.x + 14.0, r.end.y + 4.0), Vector2(r.size.x - 28.0, _sub.size.y + 8.0))
		draw_rect(sr, Color(UiKit.MUC, 0.85 * _sub.modulate.a))
	match _step:
		"di":
			_draw_drag_hand(vp, a)
		"ban":
			_draw_release(vp, a)
		"hoa_rong":
			_draw_double_tap(lk_center, a)
		"ra_cua":
			_draw_door_arrow(r, a)


## Bàn tay động "kéo ở đâu cũng được": đầu ngón trượt qua lại 56 px ở nửa dưới phòng, vệt chấm phía sau.
func _draw_drag_hand(vp: Vector2, a: float) -> void:
	var c := Vector2(vp.x / 2.0, room_offset.y + 300.0)
	var ph := fmod(_t, 1.6) / 1.6
	var x := sin(ph * TAU) * 28.0
	var tip := c + Vector2(x, 0)
	for i in 4:
		var back := sin((ph - 0.04 * float(i + 1)) * TAU) * 28.0
		draw_circle(c + Vector2(back, 0), 3.0 - 0.5 * float(i), Color(UiKit.GIAY, 0.45 * a * (1.0 - 0.2 * float(i))))
	_draw_finger(tip, a, 1.5)


## "Thả tay ra": ngón nhấc lên, vòng tỏa ra quanh chỗ vừa nhấc.
func _draw_release(vp: Vector2, a: float) -> void:
	var c := Vector2(vp.x / 2.0, room_offset.y + 300.0)
	var ph := fmod(_t, 1.4) / 1.4
	var lift := clampf(ph * 2.0, 0.0, 1.0)
	if ph > 0.3:
		var k := (ph - 0.3) / 0.7
		draw_arc(c, 6.0 + 16.0 * k, 0.0, TAU, 28, Color(UiKit.NGHE, (1.0 - k) * a), 2.0)
	_draw_finger(c + Vector2(0, -10.0 * lift), a, 1.5 - 0.5 * lift)


## Hai vòng nhấp ở thanh Long Khí (nhịp chạm đúp: hai cú cách 0,15 s rồi nghỉ).
func _draw_double_tap(at: Vector2, a: float) -> void:
	var ph := fmod(_t, 1.2)
	for start: float in [0.0, 0.18]:
		var k := (ph - start) / 0.45
		if k >= 0.0 and k <= 1.0:
			draw_arc(at, 8.0 + 14.0 * k, 0.0, TAU, 28, Color(UiKit.NGHE, (1.0 - k) * a), 2.0)
	_draw_finger(at + Vector2(10, 12), a, 0.8 if ph < 0.4 else 1.0)


## Mũi tên chỉ cửa (hàng 0 của sơ đồ, giữa phòng) — nhấp lên xuống 4 px.
func _draw_door_arrow(r: Rect2, a: float) -> void:
	var x := r.get_center().x
	var bob := sin(_t * 5.0) * 4.0
	for i in 2:
		var y := r.position.y - 18.0 - float(i) * 14.0 + bob
		var pts := PackedVector2Array([Vector2(x - 10, y + 7), Vector2(x, y - 3), Vector2(x + 10, y + 7)])
		draw_polyline(pts, Color(UiKit.MUC, a), 6.0)
		draw_polyline(pts, Color(UiKit.NGHE, a), 3.0)


## Bàn tay chỉ (biểu tượng chạm, 05 §7.1): ngón trỏ duỗi lên tới `tip` (có móng, hai ngấn đốt), ba ngón gập thành nắm bên phải, ngón cái
## bên trái, cổ tay áo son. Vẽ hai lượt: mọi hình nở 1,5 px bằng mực (viền chung một bóng) rồi tô giấy — đọc ra bàn tay, không phải khối
## trắng trơn (duyệt RC 30/10 N3: "trông như bia mộ trống"). `s` < 1 là đang nhấn (bàn tay co lại). Bóng mờ lệch phải dưới tách khỏi nền cát.
func _draw_finger(tip: Vector2, a: float, s: float) -> void:
	var k := 0.85 * s
	_hand_pass(tip + Vector2(2, 2), k, 1.5, Color(0, 0, 0, 0.25 * a))   # bóng
	_hand_pass(tip, k, 1.5, Color(UiKit.MUC, a))                       # viền mực
	_hand_pass(tip, k, 0.0, Color(UiKit.GIAY, a))                      # thân giấy
	# cổ tay áo son + nét viền
	var cuff := Rect2(tip + Vector2(-6, 36) * k, Vector2(22, 6) * k)
	draw_rect(cuff.grow(1.5), Color(UiKit.MUC, a))
	draw_rect(cuff, Color(UiKit.SON, a))
	# móng + ngấn đốt ngón trỏ, khe giữa các ngón gập
	draw_rect(Rect2(tip + Vector2(-2.2, 1.6) * k, Vector2(4.4, 4.2) * k), Color(UiKit.GIAY_TOI, 0.8 * a))
	for y: float in [11.0, 16.0]:
		draw_line(tip + Vector2(-2.5, y) * k, tip + Vector2(2.5, y) * k, Color(UiKit.MUC, 0.7 * a), 1.0)
	for y: float in [22.5, 27.5]:
		draw_line(tip + Vector2(6, y) * k, tip + Vector2(13, y) * k, Color(UiKit.MUC, 0.8 * a), 1.0)


## Một lượt hình bàn tay (tọa độ theo đầu ngón `tip`, hệ số `k`), mỗi hình nở `grow` px.
func _hand_pass(tip: Vector2, k: float, grow: float, col: Color) -> void:
	# ngón trỏ: đầu tròn + thân
	draw_circle(tip + Vector2(0, 4) * k, 4.0 * k + grow, col)
	draw_rect(Rect2(tip + Vector2(-4, 4) * k, Vector2(8, 16) * k).grow(grow), col)
	# lòng bàn tay
	draw_rect(Rect2(tip + Vector2(-5, 17) * k, Vector2(19, 20) * k).grow(grow), col)
	# ba ngón gập (đốt tròn bên phải)
	for c: Vector2 in [Vector2(10, 20), Vector2(12, 25), Vector2(12, 30)]:
		draw_circle(tip + c * k, 4.0 * k + grow, col)
	# ngón cái chéo bên trái
	var th := PackedVector2Array([tip + Vector2(-5, 20) * k, tip + Vector2(-11, 25) * k, tip + Vector2(-10, 29) * k,
		tip + Vector2(-4, 30) * k])
	if grow > 0.0:
		var c0 := tip + Vector2(-7.5, 26) * k
		for i in th.size():
			th[i] = th[i] + (th[i] - c0).normalized() * grow
	draw_colored_polygon(th, col)
	draw_circle(tip + Vector2(-10, 27) * k, 2.2 * k + grow, col)
