class_name UiKit
extends RefCounted
## Đồ nghề giao diện dùng chung (luồng F): phông (05 §8), bảng màu Khắc gỗ & Mực (06 §0, HUONG §4), theme, khung 9-slice HD, nút.
## Lớp tĩnh nạp lười. Gọi `clear_cache()` trước khi thoát để Godot không báo tài nguyên còn giữ.
##
## Tờ HD (06 §0.3): mọi `ui/*.png` vẽ ×4 — `khung_hinh.json` có `ti_le` 0,25, `khung_px` = cỡ một khung bằng px texture. Cỡ HIỂN THỊ
## (px logic) = `khung_px × ti_le`. Khung 9-slice vẽ bằng `StyleBoxHD` (lề px texture × ti_le). Không lọc Nearest (mặc định dự án
## Linear + mipmap).

const FONT_REGULAR := "res://assets/phong/BeVietnamPro-Regular.ttf"
const FONT_BOLD := "res://assets/phong/BeVietnamPro-Bold.ttf"
const FONT_NUMBER := "res://assets/phong/so_vien.ttf"   # MSDF có viền (D2) — thay phông số pixel so.fnt
const NUMBER_SETTINGS := {
	"thuong": "res://assets/phong/so_vien_thuong.tres",      # 16 px trắng điệp viền mực 4 — số sát thương (story 001 chơi thử lượt 1: 12 → 16 px, cỡ sinh ở kgd_so.py)
	"chi_mang": "res://assets/phong/so_vien_chi_mang.tres",  # 22 px viền 5 + bóng — chí mạng (trên mộc son)
	"vang": "res://assets/phong/so_vien_vang.tres",          # 11 px nghệ viền 3 — "Cháy", "Độn!"
	"ne": "res://assets/phong/so_vien_ne.tres",              # 16 px ngọc viền mực 4 — "Né!" (đề xuất lượt 3 T2: 11 px nghệ không ai thấy)
	"hud": "res://assets/phong/so_vien_hud.tres",            # 10 px — số trên HUD
}
const FRAME_9 := "res://assets/ui/khung_9.png"
const BUTTON_SHEET := "res://assets/ui/nut.png"
const NUMBER_FONT_SIZE := 12
const TI_LE := 0.25

# --- Bảng màu (HUONG §4, tools/sinh_hinh/kg_mau.py) -----------------------------------------------------------------------
const GIAY := Color("#EEE3C8")          # giấy dó quét điệp
const GIAY_TOI := Color("#D9C9A3")      # giấy ố
const TRANG := Color("#FAF4E4")         # trắng điệp
const MUC := Color("#1C1814")           # mực than (không dùng đen tuyền)
const CHAM := Color("#24506A")          # chàm — phe ta, nước, Long Khí
const CHAM_NHAT := Color("#7FA3AD")
const CHAM_SANG := Color("#5F98A8")
const SON := Color("#BE3A26")           # đỏ son — NGUY HIỂM (báo trước, máu, chí mạng)
const SON_NHAT := Color("#E3A08A")
const NGHE := Color("#E7A321")          # vàng nghệ — ánh sáng, đòn người chơi, bậc Thần
const NGHE_NHAT := Color("#F0D9A0")
const NHU := Color("#C8A251")           # nhũ vàng — chỉ Hóa Rồng / Thần / Song Kỹ (≤ 5% màn)
const NHU_SANG := Color("#F4E2A4")
const NGOC := Color("#3FB5A8")         # xanh ngọc (06 §0 bảng Biển Đông) — chữ "Né!" + vòng chớp né (đề xuất lượt 3 T2)
const LUC := Color("#5E8B3A")           # mã hoá hành (chỉ giao diện): Mộc
const BAC := Color("#9B988F")           # Kim
const THO := Color("#A9782F")           # Thổ
const CHU_MO_TA := Color("#3A3127")     # chữ mô tả trên giấy (mockup_the)
const CHU_CHAN := Color("#4A3F31")
const CHU_LAN := Color("#6D5F45")

# Tên cũ (bảng pixel M0b) → màu khắc gỗ tương ứng, để mã cũ vẫn chạy đúng bảng mới.
const C_GIAY := GIAY
const C_DEN := MUC
const C_DO_SON := SON
const C_VANG := NGHE
const C_DONG_TOI := Color("#2A231C")    # lòng thanh tối (mực pha giấy)
const C_DONG_XIN := CHU_LAN
const C_DONG_SANG := GIAY_TOI
const C_DONG_BONG := NGHE_NHAT
const C_NGOC := CHAM_SANG
const C_TRANG_NGA := TRANG
const C_XAM_SANG := GIAY_TOI
const C_XAM_TOI := CHU_LAN
const C_BIEN_SAU := CHAM
const C_BOT := TRANG
const C_LUA := NGHE                     # Cháy: nghệ (đòn của người chơi), không dùng son diện rộng
const C_LA := LUC
const C_GO := THO
const C_SAN_HO := SON_NHAT

const FRAMES_PATH := "res://assets/khung_hinh.json"
const SKILL_ICONS := "res://assets/ui/bieu_tuong_ky_nang.png"
const ELEMENT_ICONS := "res://assets/ui/bieu_tuong_hanh.png"
const HEAL_ICON := "res://assets/ui/bieu_tuong_hoi_mau.png"

## Biến thể khung 9-slice (khung_hinh.json › ui/khung_9.png › bien_the: thuong / quy / than).
enum Frame { DONG, XANH_NGOC, VANG }

static var _cache: Dictionary = {}


static func _res(path: String) -> Resource:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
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


## Phông số vector có viền (MSDF, D2): số sát thương, bộ đếm HUD, "Né!".
static func number() -> Font:
	return _res(FONT_NUMBER) as Font


## LabelSettings của phông số (`thuong` / `chi_mang` / `vang` / `ne` / `hud`) — có viền mực sẵn.
static func number_settings(kind: String = "thuong") -> LabelSettings:
	return _res(str(NUMBER_SETTINGS.get(kind, NUMBER_SETTINGS["thuong"]))) as LabelSettings


static func frame_texture() -> Texture2D:
	return _res(FRAME_9) as Texture2D


## Khung giấy 9-slice HD (`ui/khung_9.png`, ô 96 px, lề 32 px texture = 8 px logic): Thường / Quý / Thần.
static func frame_style(variant: int, fill: bool = true) -> StyleBox:
	var key := "style_%d_%s" % [variant, fill]
	if _cache.has(key):
		return _cache[key]
	var tex := frame_texture()
	var meta: Dictionary = frames().get("ui/khung_9.png", {})
	var k := khung_px(meta, Vector2i(96, 96))
	var m := float(meta.get("le_9_slice", 32))
	var sb := StyleBoxHD.make(tex, Rect2(float(variant * k.x), 0, float(k.x), float(k.y)), Vector4(m, m, m, m), ti_le(meta),
		Vector4(8, 6, 8, 6))
	sb.draw_center = fill
	if fill:
		sb.fill = GIAY
	_cache[key] = sb
	return sb


## Nút chữ nhật HD (`ui/nut.png`: thuong / nhan), lề 28 px texture = 7 px logic.
static func button_style(pressed: bool) -> StyleBox:
	var key := "nut_%s" % pressed
	if _cache.has(key):
		return _cache[key]
	var tex := _res(BUTTON_SHEET) as Texture2D
	var meta: Dictionary = frames().get("ui/nut.png", {})
	var k := khung_px(meta, Vector2i(160, 112))
	var m := float(meta.get("le_9_slice_px", 28))
	var sb := StyleBoxHD.make(tex, Rect2(float((1 if pressed else 0) * k.x), 0, float(k.x), float(k.y)), Vector4(m, m, m, m),
		ti_le(meta), Vector4(10, 4, 10, 5))
	_cache[key] = sb
	return sb


## Theme gốc: Be Vietnam Pro 10 px, chữ giấy (trên nền mực); nút giấy in mực (`ui/nut.png`), chữ mực.
static func theme() -> Theme:
	if _cache.has("theme"):
		return _cache["theme"]
	var t := Theme.new()
	t.default_font = regular()
	t.default_font_size = 10
	t.set_color("font_color", "Label", GIAY)
	t.set_font("font", "Button", bold())
	t.set_font_size("font_size", "Button", 11)
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_pressed_color"]:
		t.set_color(c, "Button", MUC)
	t.set_color("font_disabled_color", "Button", CHU_LAN)
	if _res(BUTTON_SHEET) != null:
		t.set_stylebox("normal", "Button", button_style(false))
		t.set_stylebox("hover", "Button", button_style(false))
		t.set_stylebox("pressed", "Button", button_style(true))
		t.set_stylebox("hover_pressed", "Button", button_style(true))
		t.set_stylebox("disabled", "Button", button_style(false))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	_cache["theme"] = t
	return t


static func label(text: String, size: int = 10, color: Color = GIAY, is_bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if is_bold:
		l.add_theme_font_override("font", bold())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Nhãn phông số có viền (MSDF). `kind` chọn LabelSettings của D2; `color` (nếu khác trắng điệp) nhân lên màu chữ.
static func number_label(text: String, color: Color = TRANG, kind: String = "thuong") -> Label:
	var l := Label.new()
	l.text = text
	var ls := number_settings(kind)
	if ls != null:
		var mine := ls.duplicate() as LabelSettings
		if color != TRANG:
			mine.font_color = color
		l.label_settings = mine
	else:
		l.add_theme_font_override("font", number())
		l.add_theme_font_size_override("font_size", NUMBER_FONT_SIZE)
		l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Đặt màu chữ của nhãn số (LabelSettings riêng của nhãn).
static func set_number_color(l: Label, color: Color) -> void:
	if l.label_settings != null:
		l.label_settings.font_color = color
	else:
		l.add_theme_color_override("font_color", color)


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


## Cỡ chữ lớn nhất trong [min_px, max_px] để `text` một dòng vừa bề ngang `w` (phông đậm khi `is_bold`); không vừa cả ở min_px thì
## trả min_px. Dùng cho ô chữ cố định mà bản Anh dài hơn (05 §9: tiếng Anh dài hơn tới 30%) — tên thẻ kỹ năng, tên vũ khí ở Lò Đúc.
static func fit_px(text: String, max_px: int, min_px: int, w: float, is_bold: bool = true) -> int:
	var f := bold() if is_bold else regular()
	if f == null:
		return max_px
	for px in range(max_px, min_px - 1, -1):
		if f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= w:
			return px
	return min_px


## tr() có định dạng; chưa nạp bản dịch (test headless) thì dùng mẫu dự phòng tiếng Việt.
static func trf(key: String, fallback: String, args: Array) -> String:
	var f := TranslationServer.translate(key)
	if f == key:
		f = fallback
	return f % args


# =====================================================================================================
# Số liệu khung (khung_hinh.json, luồng D/D2) và biểu tượng
# =====================================================================================================

## khung_hinh.json (đọc một lần).
static func frames() -> Dictionary:
	if not _cache.has("frames"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FRAMES_PATH))
		_cache["frames"] = parsed if parsed is Dictionary else {}
	return _cache["frames"]


## Cỡ MỘT khung bằng px texture: `khung_px` nếu có, không thì `khung` (tờ cũ / tờ HD không phải quai/*) — MỘT hàm chung cho mọi
## view (ghi chú luồng D 19/10 mục F.4: không rẽ nhánh theo thư mục). `don_vi == "logic"` (quai/*): `khung` không hậu tố là logic.
static func khung_px(meta: Dictionary, fallback: Vector2i = Vector2i(16, 16)) -> Vector2i:
	var k: Variant = meta.get("khung_px", meta.get("khung", [fallback.x, fallback.y]))
	if k is Array and (k as Array).size() >= 2:
		return Vector2i(int(k[0]), int(k[1]))
	return fallback


## Tâm khung (px texture): `tam_px`, không thì `tam` (chỉ khi tờ không phải đơn vị logic), không thì giữa khung.
static func tam_px(meta: Dictionary) -> Vector2:
	var t: Variant = meta.get("tam_px", null)
	if t == null and str(meta.get("don_vi", "px")) != "logic":
		t = meta.get("tam", null)
	if t is Array and (t as Array).size() >= 2:
		return Vector2(float(t[0]), float(t[1]))
	return Vector2(khung_px(meta)) / 2.0


## Tỉ lệ texture → px logic (tờ HD 0,25; tờ pixel cũ 1).
static func ti_le(meta: Dictionary) -> float:
	return float(meta.get("ti_le", 1.0))


static func meta_of(path: String) -> Dictionary:
	return frames().get(path.trim_prefix("res://assets/"), {})


## Ô thứ `i` của tờ `path` (lưới đều theo `khung_px`/`cot`, khóa = đường dẫn sau "res://assets/"); AtlasTexture cỡ px texture.
## Vẽ ở `cell_size(path)` px logic. null nếu thiếu hình.
static func cell(path: String, i: int) -> Texture2D:
	var key := "cell_%s_%d" % [path, i]
	if _cache.has(key):
		return _cache[key]
	var tex := _res(path) as Texture2D
	if tex == null:
		return null
	var meta := meta_of(path)
	var k := khung_px(meta, Vector2i(tex.get_width(), tex.get_height()))
	var cols := maxi(1, int(meta.get("cot", 1)))
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2((i % cols) * float(k.x), (i / cols) * float(k.y), float(k.x), float(k.y))
	_cache[key] = at
	return at


## Cỡ hiển thị (px logic) của một ô tờ `path` = khung_px × ti_le.
static func cell_size(path: String) -> Vector2:
	var meta := meta_of(path)
	var tex := _res(path) as Texture2D
	var fb := Vector2i(16, 16) if tex == null else Vector2i(tex.get_width(), tex.get_height())
	return Vector2(khung_px(meta, fb)) * ti_le(meta)


## TextureRect hiển thị texture HD ở đúng cỡ logic `size` (co giãn theo node, giữ tỉ lệ).
static func icon_rect(tex: Texture2D, size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size = size
	r.custom_minimum_size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Biểu tượng kỹ năng / Song Kỹ / Thần khí (`ui/bieu_tuong_ky_nang.png` › `chi_so`, ô 128 px → 32 px logic); thẻ "Hồi 15%" /
## Miếu "Hồi máu" → `ui/bieu_tuong_hoi_mau.png`. null nếu id không có ô hoặc ô chưa vẽ (giao diện vẽ chữ tắt thay).
static func skill_icon(id: String) -> Texture2D:
	if id == "tr_hoi_15" or id == "heal":
		return _res(HEAL_ICON) as Texture2D
	var meta: Dictionary = frames().get("ui/bieu_tuong_ky_nang.png", {})
	var idx: Dictionary = meta.get("chi_so", {})
	if not idx.has(id):
		return null
	var drawn: Variant = meta.get("da_ve", null)
	if drawn is Array and not (drawn as Array).has(id):
		return null
	return cell(SKILL_ICONS, int(idx[id]))


## Ký hiệu hành (kim, thuy, moc, hoa, tho, tr), ô 64 px → 16 px logic; null nếu không có.
static func element_icon(hanh: String) -> Texture2D:
	var order: Array = (frames().get("ui/bieu_tuong_hanh.png", {}) as Dictionary).get("thu_tu", ["kim", "thuy", "moc", "hoa", "tho", "tr"])
	var i := order.find("tr" if hanh == "" or hanh == "trung_tinh" else hanh)
	return cell(ELEMENT_ICONS, i) if i >= 0 else null


## Màu chữ theo bậc thẻ (chữ tắt, nhãn): Thường mực · Quý chàm · Thần nghệ (06 §0.2: nhũ chỉ ở vành thẻ Thần).
static func tier_color(bac: String) -> Color:
	match bac:
		"quy":
			return CHAM
		"than":
			return NGHE
	return MUC


## Màu mã hoá hành (chỉ giao diện, HUONG §4): Thủy chàm, Hỏa son, Kim bạc, Mộc lục, Thổ thổ, trung tính giấy ố.
static func element_color(hanh: String) -> Color:
	match hanh:
		"kim":
			return BAC
		"thuy":
			return CHAM
		"moc":
			return LUC
		"hoa":
			return SON
		"tho":
			return THO
	return GIAY_TOI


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


## Dòng data của id (ky_nang / song_ky / than_khi), {} nếu không có.
static func skill_row(id: String, rules: RulesData) -> Dictionary:
	if rules == null:
		return {}
	if rules.skills.has(id):
		return rules.skills[id]
	if rules.twins.has(id):
		return rules.twins[id]
	if rules.relics.has(id):
		return rules.relics[id]
	return {}


## Mô tả 1–2 dòng (05 §9): chỗ giữ `{khoa}` trong chuỗi dịch lấy số từ `tham_so` của data — không viết cứng số.
## Cú pháp: `{khoa}` số; `{khoa%}` phần trăm (× 100); `{khoa[i]}` phần tử i của mảng; mảng không chỉ số → "a (lần 2: b)".
## Tiếng Việt dùng dấu phẩy thập phân. Không có `rules` thì thay bằng tham số mặc định (RulesData.get_default()).
static func skill_desc(id: String, rules: RulesData = null) -> String:
	var k := text_prefix(id) + id + ".mo_ta"
	var s := TranslationServer.translate(k)
	if s == k:
		return ""
	if s.find("{") < 0:
		return s
	var r := rules if rules != null else RulesData.get_default()
	var tp: Variant = skill_row(id, r).get("tham_so", {})
	return format_params(s, tp if tp is Dictionary else {})


static func _param_regex() -> RegEx:
	if not _cache.has("re_param"):
		var re := RegEx.new()
		re.compile("\\{([a-z_0-9]+)(%?)(?:\\[(\\d+)\\])?\\}")
		_cache["re_param"] = re
	return _cache["re_param"]


## Thay chỗ giữ tham số (xem skill_desc). Khóa không có trong `tp` giữ nguyên (test bắt được).
static func format_params(s: String, tp: Dictionary) -> String:
	var vi := TranslationServer.get_locale().begins_with("vi") or TranslationServer.get_locale() == ""
	var out := s
	for m in _param_regex().search_all(s):
		var key := m.get_string(1)
		if not tp.has(key):
			continue
		var pct := m.get_string(2) == "%"
		var idx_s := m.get_string(3)
		var v: Variant = tp[key]
		var txt := ""
		if v is Array:
			var arr: Array = v
			if idx_s != "":
				txt = _fmt_num(arr[clampi(int(idx_s), 0, arr.size() - 1)], pct, vi)
			elif arr.size() > 1:
				txt = _fmt_num(arr[0], pct, vi) + tr_or("ui.mo_ta.lan_2", " (lần 2: %s)").replace("%s", _fmt_num(arr[1], pct, vi))
			elif arr.size() == 1:
				txt = _fmt_num(arr[0], pct, vi)
		else:
			txt = _fmt_num(v, pct, vi)
		out = out.replace(m.get_string(0), txt)
	return out


static func _fmt_num(v: Variant, pct: bool, vi: bool) -> String:
	var x := float(v) * (100.0 if pct else 1.0)
	var s := ""
	if absf(x - roundf(x)) < 0.0001:
		s = str(int(roundf(x)))
	else:
		s = String.num(x, 2)
		while s.ends_with("0"):
			s = s.left(-1)
	if vi:
		s = s.replace(".", ",")
	return s + ("%" if pct else "")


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
