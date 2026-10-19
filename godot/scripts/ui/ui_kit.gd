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
const C_BOT := Color("#CDEFE7")
const C_LUA := Color("#D8642E")         # lửa cao (Cháy)
const C_LA := Color("#7FA645")          # lá (Độc)
const C_GO := Color("#6B4A2E")          # gỗ (Trói)
const C_SAN_HO := Color("#D97A63")

const FRAMES_PATH := "res://assets/khung_hinh.json"
const SKILL_ICONS := "res://assets/ui/bieu_tuong_ky_nang.png"
const ELEMENT_ICONS := "res://assets/ui/bieu_tuong_hanh.png"
const HEAL_ICON := "res://assets/fx/the_hoi_mau.png"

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


# =====================================================================================================
# Số liệu khung (khung_hinh.json, luồng D) và biểu tượng
# =====================================================================================================

## khung_hinh.json (đọc một lần).
static func frames() -> Dictionary:
	if not _cache.has("frames"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FRAMES_PATH))
		_cache["frames"] = parsed if parsed is Dictionary else {}
	return _cache["frames"]


## Ô thứ `i` của tờ `path` (lưới đều theo `khung`/`cot` trong khung_hinh.json, khóa = đường dẫn sau "res://assets/").
## null nếu thiếu hình.
static func cell(path: String, i: int) -> Texture2D:
	var key := "cell_%s_%d" % [path, i]
	if _cache.has(key):
		return _cache[key]
	var tex := _res(path) as Texture2D if ResourceLoader.exists(path) else null
	if tex == null:
		return null
	var meta: Dictionary = frames().get(path.trim_prefix("res://assets/"), {})
	var k: Array = meta.get("khung", [tex.get_width(), tex.get_height()])
	var cols := maxi(1, int(meta.get("cot", 1)))
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2((i % cols) * float(k[0]), (i / cols) * float(k[1]), float(k[0]), float(k[1]))
	_cache[key] = at
	return at


## Biểu tượng 32 × 32 của kỹ năng / Song Kỹ / Thần khí (`ui/bieu_tuong_ky_nang.png` › `chi_so`); thẻ "Hồi 15%" / Miếu "Hồi máu" →
## `fx/the_hoi_mau.png`. null nếu id không có ô (view vẽ chữ thay).
static func skill_icon(id: String) -> Texture2D:
	if id == "tr_hoi_15" or id == "heal":
		return _res(HEAL_ICON) as Texture2D if ResourceLoader.exists(HEAL_ICON) else null
	var meta: Dictionary = frames().get("ui/bieu_tuong_ky_nang.png", {})
	var idx: Dictionary = meta.get("chi_so", {})
	if not idx.has(id):
		return null
	var drawn: Variant = meta.get("da_ve", null)
	if drawn is Array and not (drawn as Array).has(id):
		return null   # ô chưa vẽ (trong suốt) — để giao diện hiện chữ tắt
	return cell(SKILL_ICONS, int(idx[id]))


## Biểu tượng hành 12 × 12 (kim, thuy, moc, hoa, tho); null cho trung tính.
static func element_icon(hanh: String) -> Texture2D:
	var order: Array = (frames().get("ui/bieu_tuong_hanh.png", {}) as Dictionary).get("thu_tu", ["kim", "thuy", "moc", "hoa", "tho"])
	var i := order.find(hanh)
	return cell(ELEMENT_ICONS, i) if i >= 0 else null


## Màu theo bậc thẻ (viền, chữ bậc): Thường đồng, Quý xanh ngọc, Thần vàng hoa hòe (02 §12).
static func tier_color(bac: String) -> Color:
	match bac:
		"quy":
			return C_NGOC
		"than":
			return C_VANG
	return C_DONG_SANG


# =====================================================================================================
# Chữ của kỹ năng / Thần khí / quái (05 §9: mọi chuỗi qua tr(); mô tả nhận tham số từ data)
# =====================================================================================================

## Tiền tố khóa dịch theo id: tk_* → "tk.", sk_* → "sk.", còn lại → "kn.".
static func text_prefix(id: String) -> String:
	if id.begins_with("tk_"):
		return "tk."
	if id.begins_with("sk_"):
		return "sk."
	return "kn."


static func skill_name(id: String) -> String:
	var k := text_prefix(id) + id + ".ten"
	var s := TranslationServer.translate(k)
	return id if s == k else s


## Mô tả 1–2 dòng; `{khoa}` trong chuỗi dịch thay bằng `tham_so` của dòng data (ky_nang / song_ky / than_khi) nếu có.
static func skill_desc(id: String, rules: RulesData = null) -> String:
	var k := text_prefix(id) + id + ".mo_ta"
	var s := TranslationServer.translate(k)
	if s == k:
		return ""
	if rules != null:
		var row: Dictionary = {}
		if rules.skills.has(id):
			row = rules.skills[id]
		elif rules.twins.has(id):
			row = rules.twins[id]
		elif rules.relics.has(id):
			row = rules.relics[id]
		var tp: Variant = row.get("tham_so", {})
		if tp is Dictionary and not (tp as Dictionary).is_empty() and s.find("{") >= 0:
			s = s.format(tp)
	return s


## Tên quái / trùm (`quai.<kind>.ten`); chưa có bản dịch thì trả id.
static func monster_name(kind: String) -> String:
	var k := "quai.%s.ten" % kind
	var s := TranslationServer.translate(k)
	return kind if s == k else s


## tr() trả `fallback` khi chưa có khóa (test headless chưa nạp bản dịch, hoặc khóa dữ liệu của luồng khác chưa có).
static func tr_or(key: String, fallback: String) -> String:
	var s := TranslationServer.translate(key)
	return fallback if s == key else s


static func clear_cache() -> void:
	_cache.clear()
