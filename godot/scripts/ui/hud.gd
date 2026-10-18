class_name Hud
extends CanvasLayer
## HUD trong lượt (docs/05 §3) — bản M0b tối thiểu: dải trên 40 px + đệm vùng an toàn; trái: thanh máu 84 × 8 (đỏ son, viền đồng)
## + số "72/120" (phông số pixel) đặt NGAY BÊN PHẢI thanh (không đè thanh), thanh Long Khí 84 × 5 (xanh ngọc, đầy thì nhấp + "×2");
## giữa: "Phòng 7/20" (Be Vietnam Pro 10 px) — giữa màn, nhưng dịch sang phải khi khung hẹp để không chạm số máu;
## phải: vỏ sò trong lượt + nút ≡ (vùng chạm 36 × 36, đưa vào `rc.touch.excluded_rects`). Viền đỏ mép màn khi trúng đòn (02 §12).
## Cửa đồng nhô 8 px lên dải HUD (khung_hinh.json, luồng D): dải đục che mất phần đó nên HUD vẽ lại phần cửa nằm trong dải (`_door_top`).
## Cần điều khiển nổi (JoystickView) là con của lớp này để không rung theo màn.
## M1: biểu tượng chương, thanh máu trùm đè hàng tường 0, dải thông báo giữa màn.

signal pause_pressed

const BAND_H := 40.0
const HP_BAR := Rect2(6, 7, 84, 8)
const GAP := 4.0

var rc: RunController
var world_view: WorldView
var safe_top: float = 0.0

var _root: Control
var _band: ColorRect
var _door_top: Control
var _bars: Control
var _hp_label: Label
var _room_label: Label
var _shell_label: Label
var _lk_hint: Label
var _pause_btn: Button
var _edge: Control
var joystick_view: JoystickView
var _t: float = 0.0


func _ready() -> void:
	layer = 5
	if rc == null:
		rc = get_parent() as RunController
	if world_view == null and rc != null:
		world_view = rc.get_node_or_null("WorldView") as WorldView
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	_band = ColorRect.new()
	_band.color = UiKit.C_DEN
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_band)
	_door_top = Control.new()
	_door_top.name = "DoorTop"
	_door_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_door_top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_door_top.draw.connect(_draw_door_top)
	_root.add_child(_door_top)
	_bars = Control.new()
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	_root.add_child(_bars)
	_hp_label = UiKit.number_label("")
	_root.add_child(_hp_label)
	_lk_hint = UiKit.number_label("×2", UiKit.C_NGOC)
	_root.add_child(_lk_hint)
	_room_label = UiKit.label("", 10, UiKit.C_GIAY)   # thường (không đậm): "Phòng 20/20" + "120/120" vừa khung 270 px
	# Ghi rõ phông (đo bề rộng đúng cả ngoài cây cảnh); nét thường 10 px dấu cách hẹp → thêm 1 px nữa cho "Phòng 7/20" khỏi dính.
	var room_font := FontVariation.new()
	room_font.base_font = UiKit.regular()
	room_font.spacing_space = 1
	_room_label.add_theme_font_override("font", room_font)
	_room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_room_label)
	_shell_label = UiKit.number_label("0", UiKit.C_GIAY)
	_root.add_child(_shell_label)
	_pause_btn = Button.new()
	_pause_btn.name = "NutTamDung"
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.custom_minimum_size = Vector2(36, 36)
	_pause_btn.size = Vector2(36, 36)
	_pause_btn.flat = true
	_pause_btn.tooltip_text = "≡"
	_pause_btn.draw.connect(_draw_pause_icon)
	_pause_btn.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		pause_pressed.emit())
	_root.add_child(_pause_btn)
	_edge = Control.new()
	_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.draw.connect(_draw_edge)
	_root.add_child(_edge)
	joystick_view = JoystickView.new()
	joystick_view.name = "Joystick"
	joystick_view.rc = rc
	add_child(joystick_view)
	_layout()


## Ô của nút ≡ (px logic) — main.gd đưa vào `rc.touch.excluded_rects`.
func pause_rect() -> Rect2:
	return Rect2(_pause_btn.position, _pause_btn.size)


func _layout() -> void:
	var vp := UiKit.view_size(_root)
	var top := safe_top
	_band.position = Vector2.ZERO
	_band.size = Vector2(vp.x, BAND_H + top)
	_bars.position = Vector2(0, top)
	_bars.size = Vector2(vp.x, BAND_H)
	# Số máu bên phải thanh, cùng hàng (05 §3 "Trái, hàng 1"); phông số cao 10 px, thanh 8 px → lệch lên 1 px cho cùng tâm.
	var hp_w := _text_w(_hp_label)
	_hp_label.position = Vector2(HP_BAR.end.x + GAP, top + HP_BAR.position.y - 1.0)
	_lk_hint.position = Vector2(94, top + 19)
	# "Phòng N/20": giữa màn nếu đủ chỗ, không thì giữa khoảng trống từ số máu tới biểu tượng vỏ sò.
	var room_w := _text_w(_room_label)
	var left := HP_BAR.end.x + GAP + hp_w + GAP
	var right := shell_icon_center(vp.x).x - 4.0 - GAP
	var cx := clampf(vp.x / 2.0, left + room_w / 2.0, maxf(left + room_w / 2.0, right - room_w / 2.0))
	_room_label.position = Vector2(roundf(cx - room_w / 2.0), top + 6)
	_room_label.size = Vector2(room_w, 14)
	_pause_btn.position = Vector2(vp.x - 38, top + 2)
	_shell_label.position = Vector2(vp.x - 56, top + 13)


## Tâm biểu tượng vỏ sò (px logic, chưa cộng đệm an toàn — vẽ trong _bars đã dời xuống `safe_top`).
static func shell_icon_center(view_w: float) -> Vector2:
	return Vector2(view_w - 64, 18)


## Bề rộng chữ đo bằng chính phông + cỡ của nhãn (đúng cả khi nhãn ngoài cây cảnh, lúc get_minimum_size chưa có theme).
static func _text_w(l: Label) -> float:
	var f := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	if f == null:
		return l.get_minimum_size().x
	return ceilf(f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)


## Ô (px logic) chữ thật của số máu và chữ phòng — test kiểm không đè thanh máu / không chạm nhau.
func hp_label_rect() -> Rect2:
	return Rect2(_hp_label.position, Vector2(_text_w(_hp_label), 10))


func room_label_rect() -> Rect2:
	return Rect2(_room_label.position, Vector2(_text_w(_room_label), 12))


func _process(delta: float) -> void:
	_t += delta
	if rc == null or rc.world == null:
		return
	_layout()
	var w := rc.world
	var p := w.player
	_hp_label.text = "%d/%d" % [maxi(0, p.hp), p.hp_max]
	var lk_max := float(p.stats.get("lk_max", 100.0))
	var full := p.long_khi >= lk_max - 0.001
	_lk_hint.visible = full
	# Nhấp nháy bằng độ sáng, alpha giữ 1 (alpha < 1 làm cột viền chung giữa "×" và "2" đậm thành vạch tối).
	var v := 0.55 + 0.45 * absf(sin(_t * 5.0))
	_lk_hint.modulate = Color(v, v, v, 1.0)
	_room_label.text = UiKit.trf("ui.hud.phong", "Phòng %d/%d", [w.state.room_index, int(w.rules.b("so_phong", 20.0))])
	_shell_label.text = str(w.state.shells)
	_bars.queue_redraw()
	_door_top.queue_redraw()
	_edge.queue_redraw()


func _draw_bar(at: Vector2, size: Vector2, k: float, fill: Color) -> void:
	_bars.draw_rect(Rect2(at - Vector2(1, 1), size + Vector2(2, 2)), UiKit.C_DONG_SANG)
	_bars.draw_rect(Rect2(at, size), UiKit.C_DONG_TOI)
	var wpx := roundf(size.x * clampf(k, 0.0, 1.0))
	if wpx > 0.0:
		_bars.draw_rect(Rect2(at, Vector2(wpx, size.y)), fill)


func _draw_bars() -> void:
	if rc == null or rc.world == null:
		return
	var p := rc.world.player
	_draw_bar(HP_BAR.position, HP_BAR.size, float(p.hp) / maxf(1.0, float(p.hp_max)), UiKit.C_DO_SON)
	var lk_max := float(p.stats.get("lk_max", 100.0))
	var k := p.long_khi / maxf(1.0, lk_max)
	var col := UiKit.C_NGOC
	if k >= 0.999:
		col = UiKit.C_NGOC.lerp(UiKit.C_TRANG_NGA, 0.35 * absf(sin(_t * 5.0)))
	_draw_bar(Vector2(6, 21), Vector2(84, 5), k, col)
	# Biểu tượng vỏ sò (vẽ tạm; M1 dùng hình của luồng D)
	var vp := UiKit.view_size(_root)
	var c := shell_icon_center(vp.x)
	_bars.draw_circle(c, 4.0, UiKit.C_GIAY)
	_bars.draw_line(c + Vector2(-2, -2), c + Vector2(-2, 3), UiKit.C_DONG_XIN, 1.0)
	_bars.draw_line(c + Vector2(0, -3), c + Vector2(0, 3), UiKit.C_DONG_XIN, 1.0)
	_bars.draw_line(c + Vector2(2, -2), c + Vector2(2, 3), UiKit.C_DONG_XIN, 1.0)


## Phần cửa đồng nằm trong dải HUD (8 px hoa văn trống đồng trên cùng của cua_dong.png) — vẽ trên nền dải, dưới thanh/chữ.
func _draw_door_top() -> void:
	var r := door_top_rect()
	if r.size.y <= 0.0:
		return
	var info := world_view.door_draw_info()
	var src: Rect2 = info["src"]
	var dest: Rect2 = info["dest"]
	var k := src.size.y / maxf(1.0, dest.size.y)
	_door_top.draw_texture_rect_region(info["tex"] as Texture2D, r, Rect2(src.position, Vector2(src.size.x, r.size.y * k)))


## Ô (px logic) của phần cửa vẽ trong dải HUD; cỡ 0 nếu không có cửa hoặc cửa không nhô lên dải.
func door_top_rect() -> Rect2:
	if world_view == null:
		return Rect2()
	var info := world_view.door_draw_info()
	if info.is_empty():
		return Rect2()
	var dest: Rect2 = info["dest"]
	var band_bottom := BAND_H + safe_top
	var h := minf(dest.size.y, band_bottom - dest.position.y)
	if h <= 0.0:
		return Rect2()
	return Rect2(dest.position, Vector2(dest.size.x, h))


func _draw_pause_icon() -> void:
	var s := _pause_btn.size
	var col := UiKit.C_GIAY
	for i in 3:
		var y := roundf(s.y / 2.0 - 5.0 + i * 5.0)
		_pause_btn.draw_rect(Rect2(s.x / 2.0 - 7.0, y, 14, 2), col)


## Viền đỏ mép màn 0,2 s khi trúng đòn (02 §12).
func _draw_edge() -> void:
	if world_view == null or world_view.juice == null:
		return
	var left := world_view.juice.red_edge_left
	if left <= 0.0:
		return
	var a := 0.55 * left / world_view.juice.red_edge_total
	var vp := _edge.size
	var col := Color(UiKit.C_DO_SON, a)
	var th := 4.0
	_edge.draw_rect(Rect2(0, 0, vp.x, th), col)
	_edge.draw_rect(Rect2(0, vp.y - th, vp.x, th), col)
	_edge.draw_rect(Rect2(0, 0, th, vp.y), col)
	_edge.draw_rect(Rect2(vp.x - th, 0, th, vp.y), col)
