class_name UiKit
extends RefCounted
## Đồ nghề giao diện dùng chung (luồng F): phông (05 §8), màu bảng chủ (06 §2), theme, khung 9-slice, nút.
## Lớp tĩnh nạp lười. Gọi `clear_cache()` trước khi thoát để Godot không báo tài nguyên còn giữ.

const FONT_REGULAR := "res://assets/phong/BeVietnamPro-Regular.ttf"
const FONT_BOLD := "res://assets/phong/BeVietnamPro-Bold.ttf"
const FONT_NUMBER := "res://assets/phong/so.fnt"
const FRAME_9 := "res://assets/ui/khung_9.png"
const NUMBER_FONT_SIZE := 10        # cỡ gốc của phông số BMFont (so.fnt: size=10)

# Màu bảng chủ (tools/sinh_hinh/bang_mau.py)
const C_GIAY := Color("#EFE6CF")
const C_DEN := Color("#1E1A16")
const C_DO_SON := Color("#B23A2A")
const C_VANG := Color("#E0A93A")
const C_DONG_TOI := Color("#4A3524")
const C_DONG_XIN := Color("#8C6A3F")
const C_DONG_SANG := Color("#C9A25A")
const C_DONG_BONG := Color("#F0D58C")
const C_NGOC := Color("#3FB5A8")
const C_TRANG_NGA := Color("#F7F3EA")
const C_XAM_SANG := Color("#A9A39A")
const C_XAM_TOI := Color("#5B5650")
const C_BIEN_SAU := Color("#12395B")

## Biến thể khung 9-slice (khung_hinh.json › ui/khung_9.png › bien_the).
enum Frame { DONG, XANH_NGOC, VANG }

static var _cache: Dictionary = {}


static func _res(path: String) -> Resource:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


static func regular() -> Font:
	return _text_font(FONT_REGULAR)


static func bold() -> Font:
	return _text_font(FONT_BOLD)


## Be Vietnam Pro + 1 px khoảng trắng: ở 8–10 px logic dấu cách gốc chỉ ≈ 1,5 px, chữ "Chương 1" dính nhau.
static func _text_font(path: String) -> Font:
	var key := "var_" + path
	if not _cache.has(key):
		var base := _res(path) as Font
		if base == null:
			return null
		var fv := FontVariation.new()
		fv.base_font = base
		fv.spacing_space = 1
		_cache[key] = fv
	return _cache[key] as Font


## Phông số pixel (số sát thương, bộ đếm, "Né!"). Tô màu bằng modulate / font_color.
static func number() -> Font:
	return _res(FONT_NUMBER) as Font


static func frame_texture() -> Texture2D:
	return _res(FRAME_9) as Texture2D


## Khung 9-slice: lề 8, lặp hoa văn (axis_stretch TILE).
static func frame_style(variant: int, fill: bool = true) -> StyleBoxTexture:
	var key := "style_%d_%s" % [variant, fill]
	if _cache.has(key):
		return _cache[key]
	var sb := StyleBoxTexture.new()
	sb.texture = frame_texture()
	sb.region_rect = Rect2(variant * 24, 0, 24, 24)
	sb.texture_margin_left = 8
	sb.texture_margin_top = 8
	sb.texture_margin_right = 8
	sb.texture_margin_bottom = 8
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.draw_center = fill
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	_cache[key] = sb
	return sb


## Theme gốc: Be Vietnam Pro 10 px, chữ giấy dó, nút khung đồng (nhấn/di chuột: khung vàng).
static func theme() -> Theme:
	if _cache.has("theme"):
		return _cache["theme"]
	var t := Theme.new()
	t.default_font = regular()
	t.default_font_size = 10
	t.set_color("font_color", "Label", C_GIAY)
	t.set_font("font", "Button", bold())
	t.set_font_size("font_size", "Button", 12)
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", C_GIAY)
	t.set_color("font_pressed_color", "Button", C_DONG_BONG)
	t.set_color("font_disabled_color", "Button", C_XAM_TOI)
	t.set_stylebox("normal", "Button", frame_style(Frame.DONG))
	t.set_stylebox("hover", "Button", frame_style(Frame.DONG))
	t.set_stylebox("pressed", "Button", frame_style(Frame.VANG))
	t.set_stylebox("hover_pressed", "Button", frame_style(Frame.VANG))
	t.set_stylebox("disabled", "Button", frame_style(Frame.DONG))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	_cache["theme"] = t
	return t


static func label(text: String, size: int = 10, color: Color = C_GIAY, is_bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if is_bold:
		l.add_theme_font_override("font", bold())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Nhãn phông số pixel (cỡ cố định của BMFont).
static func number_label(text: String, color: Color = C_TRANG_NGA) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", number())
	l.add_theme_font_size_override("font_size", NUMBER_FONT_SIZE)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Nút tối thiểu 36 × 36 px logic (05 §1).
static func button(text: String, min_size: Vector2 = Vector2(36, 36)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(maxf(36.0, min_size.x), maxf(36.0, min_size.y))
	b.focus_mode = Control.FOCUS_NONE
	return b


## Autoload AmThanh (luồng E) hoặc null (ngoài cây cảnh / test headless).
static func audio(node: Node) -> Node:
	if node == null or not node.is_inside_tree():
		return null
	return node.get_node_or_null("/root/AmThanh")


## Phát âm giao diện nếu có AmThanh.
static func ui_sound(node: Node, id: String = "sfx_ui_cham") -> void:
	var a := audio(node)
	if a != null and a.has_method("play"):
		a.call("play", id)


## Cỡ vùng logic (px). Ngoài cây cảnh (test headless trong SceneTree._init) thì lấy khung gốc 270 × 480.
static func view_size(node: CanvasItem) -> Vector2:
	if node != null and node.is_inside_tree():
		return node.get_viewport_rect().size
	return Vector2(270, 480)


## tr() có định dạng; chưa nạp bản dịch (test headless) thì dùng mẫu dự phòng tiếng Việt.
static func trf(key: String, fallback: String, args: Array) -> String:
	var f := TranslationServer.translate(key)
	if f == key:
		f = fallback
	return f % args


static func clear_cache() -> void:
	_cache.clear()
