class_name Village
extends Control
## Làng — màn hình chính (docs/05 §4.2, §2; 04 §1, §8). Story 004 phần 1: Làng + Chọn chương.
## Nền `ui/man/lang_nen.png` (304 × 624 logic, căn giữa ngang, ĐÁY tờ = đáy màn — máy ngắn cắt trời ở trên). Nhà bấm được theo
## `ui/man/lang_nha.png` (khung_hinh.json › nha: vung_cham_px, bien_px, vi_tri_px): thuyền Đông Sơn ở bến = LÊN ĐƯỜNG (→ Chọn chương),
## Mặt Trống, Lò Đúc, Thư Tịch. Nhà chưa mở (05 §7.2 mở dần) vẽ đè bản `vung_khoa` và không bấm được; ô lưới dưới (`ui/man/lang_o.png`:
## Thành tựu, Trang phục, Thử thách, Rương, Cửa hàng) chưa mở thì KHÔNG hiện (05 §4.2). Mặt Trống, Lò Đúc → `screen_requested(id)`
## (story 004 phần 2: src/ui/drum_tree.gd, src/ui/forge.gd), Thư Tịch, Cửa hàng (story 004: src/ui/codex.gd, src/ui/shop.gd), Thành tựu,
## Trang phục, Thử thách, Rương, Cài đặt (story 007: achievements.gd, wardrobe.gd, daily_challenge.gd, daily_chest.gd, settings.gd) →
## `screen_requested(id)` — mọi tính năng đã mở đều có màn (không còn "sắp có"; tests/test_lang_007.gd chốt). Chấm đỏ (05 §4.2): Thư Tịch có
## trang mới chưa xem (`thu_tich_moi`) ở góc biển; ô Thành tựu có cái xong chưa Nhận; ô Rương hôm nay chưa mở. Long Quân mặc trang phục đang
## chọn (TrangPhuc.material). Giảm chuyển động (Cài đặt): mũi tên chỉ đường đứng yên. Mở Làng thì
## mở các trang đủ điều kiện theo hồ sơ (ThuTich.sync: vũ khí, Mặt Trống, tranh). Cửa hàng ẩn khi storefront VN (04 §7.2 `iap_tat_o_vn`). Nhạc Làng (nh_lang) bật ở `_ready` (AmThanh.play_village_music, giữ khi sang Chọn
## chương / Mặt Trống / Lò Đúc).
## Trên: vỏ sò, ngọc trai, nút Cài đặt (bánh răng). Có lượt dở (SaveIO.has_run): thẻ "Tiếp tục: Chương c · Phòng p" + nút nhỏ "Bỏ lượt"
## (chạm hai lần) ở trên thuyền; còn lượt dở thì thuyền không mở Chọn chương (lượt mới sẽ ghi đè bản lưu).
## Long Quân đứng ở `lang_nen › lq_chan_px`, nhìn xuống (2 khung thở, 2 fps).
## Giao diện chỉ đọc hồ sơ (Profile, Unlocks) và phát tín hiệu; main.gd đổi màn / dựng lượt.
##
## Ví dụ (main.gd):
##   var v := Village.new(); v.safe_top = _safe_top; v.has_saved_run = SaveIO.has_run(); v.saved_run_info = {"chuong": 1, "phong": 7}
##   v.chapter_select_requested.connect(...); v.continue_requested.connect(...); v.abandon_requested.connect(...); add_child(v)

signal chapter_select_requested
signal screen_requested(id: String)     # "mat_trong" | "lo_duc" | "thu_tich" | "cua_hang" | "thanh_tuu" | "trang_phuc" | "thu_thach" | "ruong" | "cai_dat"
signal continue_requested
signal abandon_requested
signal quit_requested

const NEN := "res://assets/ui/man/lang_nen.png"
const NHA := "res://assets/ui/man/lang_nha.png"
const BIEN := "res://assets/ui/man/lang_bien.png"
const DAI := "res://assets/ui/man/lang_dai.png"
const O := "res://assets/ui/man/lang_o.png"
const TIEN := "res://assets/ui/tien.png"
const NUT_NHO := "res://assets/ui/nut_nho.png"
const LONG_QUAN := "res://assets/nhan_vat/long_quan.png"
const K := 0.25                         # px tờ HD → px logic
const BG_SIZE := Vector2(304, 624)
const TOAST_S := 2.0
const SCREENS: PackedStringArray = ["mat_trong", "lo_duc", "thu_tich", "cua_hang", "thanh_tuu", "trang_phuc", "thu_thach", "ruong",
	"cai_dat"]   # nhà / ô / nút có màn riêng (story 007: tất cả)
const NAME_KEYS := {
	"chon_chuong": "ui.lang.len_duong", "mat_trong": "ui.lang.mat_trong", "lo_duc": "ui.lang.lo_duc", "thu_tich": "ui.lang.thu_tich",
	"thanh_tuu": "ui.lang.thanh_tuu", "trang_phuc": "ui.lang.trang_phuc", "thu_thach": "ui.lang.thu_thach", "ruong": "ui.lang.ruong",
	"cua_hang": "ui.lang.cua_hang", "cai_dat": "ui.lang.cai_dat",
}

var safe_top: float = 0.0
var has_saved_run: bool = false
var saved_run_info: Dictionary = {}     # {"chuong": int, "phong": int}
var chapter: int = 1                    # lựa chọn đang giữ (dòng phụ dưới biển thuyền)
var difficulty: String = "thuong"

var _bg: Control                        # gốc toạ độ tờ lang_nen (px logic)
var _lq: TextureRect
var _lq_t: float = 0.0
var _toast: Label
var _toast_left: float = 0.0
var _quit_box: Control
var _abandon_btn: Button
var _abandon_armed: bool = false
var _house_buttons: Dictionary = {}     # id → Button


func _ready() -> void:
	name = "Lang"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var opened := ThuTich.sync(Profile.data()).size() + ThanhTuu.sync(Profile.data()).size()
	if opened > 0:
		Profile.save()
	var vp := UiKit.view_size(self)
	var sky := ColorRect.new()          # màn cao hơn 624 logic (máy tính bảng / máy rất dài): phần dư là màu trời của tờ
	sky.color = UiKit.GIAY
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	_bg = Control.new()
	_bg.name = "Nen"
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.position = Vector2(roundf((vp.x - BG_SIZE.x) / 2.0), vp.y - BG_SIZE.y)
	_bg.size = BG_SIZE
	add_child(_bg)
	var nen := _tex(NEN)
	if nen != null:
		var r := UiKit.icon_rect(nen, BG_SIZE)
		r.name = "LangNen"
		_bg.add_child(r)
	_build_houses()
	_build_long_quan()
	_build_grid(vp)
	_build_top(vp)
	if has_saved_run:
		_build_continue(vp)
	_toast = UiKit.label("", 12, UiKit.TRANG, true)
	_toast.name = "DaiThongBao"
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	_toast.add_theme_stylebox_override("normal", sb)
	_toast.size = Vector2(vp.x - 40.0, 0)
	_toast.visible = false
	add_child(_toast)
	var a := UiKit.audio(self)
	if a != null and a.has_method("play_village_music"):
		a.call("play_village_music")


# --- Nhà trong cảnh --------------------------------------------------------------------------------------

func _nha_meta() -> Dictionary:
	return UiKit.meta_of(NHA).get("nha", {})


func _build_houses() -> void:
	var meta := _nha_meta()
	var profile := Profile.data()
	var sheet := _tex(NHA)
	for id in Unlocks.HOUSES:
		if not meta.has(id):
			continue
		var m: Dictionary = meta[id]
		var open := Unlocks.is_feature_open(profile, id)
		var pos := _v2(m.get("vi_tri_px", [0, 0])) * K
		if not open and sheet != null:
			# Nhà chưa mở: bản cửa liếp cài then vẽ đè lên nền (lang_nha ghi_chu); không biển tên, không bấm.
			_bg.add_child(_region_rect(sheet, _r2(m.get("vung_khoa_px", [0, 0, 0, 0])), pos, "Khoa_" + id))
			continue
		var hl: TextureRect = null
		if sheet != null:
			hl = _region_rect(sheet, _r2(m.get("vung_sang_px", [0, 0, 0, 0])), pos, "Sang_" + id)
			hl.visible = false
			_bg.add_child(hl)
		var hit := _r2(m.get("vung_cham_px", [0, 0, 0, 0]))
		var b := Button.new()
		b.name = "Nha_" + id
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.tooltip_text = feature_name(id)
		b.position = hit.position * K
		b.size = hit.size * K
		if hl != null:
			b.button_down.connect(func() -> void: hl.visible = true)
			b.button_up.connect(func() -> void: hl.visible = false)
		b.pressed.connect(_on_feature.bind(id))
		_bg.add_child(b)
		_house_buttons[id] = b
		var sign := _add_sign(id, _v2(m.get("bien_px", [0, 0])) * K)
		_add_sign_button(id, sign, hl)
		if id == Unlocks.village_pointer(profile):
			var arrow := _MuiTen.new()
			arrow.name = "MuiTen_" + id
			arrow.position = _v2(m.get("bien_px", [0, 0])) * K - Vector2(0, 16)
			_bg.add_child(arrow)


## Biển tên cũng là vùng chạm của nhà (duyệt RC 30/10 N11 — còn từ lượt B: chạm nhãn "Mặt Trống" không mở): nút phẳng trùm biển, cao
## tối thiểu 36 px (05 §1), cùng việc + cùng sáng nhà khi đè. Không tooltip (kịch bản `nut <tên nhà>` vẫn bấm nút nhà).
func _add_sign_button(id: String, sign: Control, hl: TextureRect) -> void:
	if sign == null:
		return
	var r := Rect2(sign.position, sign.size)
	if r.size.y < 36.0:
		r = r.grow_individual(0, (36.0 - r.size.y) / 2.0, 0, (36.0 - r.size.y) / 2.0)
	var b := Button.new()
	b.name = "BienNut_" + id
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.position = r.position.round()
	b.size = r.size.round()
	if hl != null:
		b.button_down.connect(func() -> void: hl.visible = true)
		b.button_up.connect(func() -> void: hl.visible = false)
	b.pressed.connect(_on_feature.bind(id))
	_bg.add_child(b)
	_bg.move_child(b, sign.get_index())   # dưới biển (biển IGNORE — chữ vẫn vẽ trên, chạm rơi xuống nút)


## Biển tên treo dây (`ui/man/lang_bien.png`, 9-slice ngang), chữ đậm 10 px màu mực, căn giữa tại `center`. Thuyền thêm dòng phụ chương · độ khó.
func _add_sign(id: String, center: Vector2) -> Control:
	var p := PanelContainer.new()
	p.name = "Bien_" + id
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := _tex(BIEN)
	if tex != null:
		var bm: Dictionary = UiKit.meta_of(BIEN).get("le_9_slice", {})
		var sb := StyleBoxHD.make(tex, Rect2(0, 0, 320, 112), Vector4(float(bm.get("trai", 64)), float(bm.get("tren", 36)),
			float(bm.get("phai", 64)), float(bm.get("duoi", 24))), K, Vector4(10, 8, 10, 5))
		p.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(box)
	var l := UiKit.label(feature_name(id), 10, UiKit.MUC, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	if id == "chon_chuong":
		var sub := UiKit.label(UiKit.trf("ui.lang.dang_chon", "Chương %d · %s", [chapter, difficulty_name(difficulty)]), 8, UiKit.CHU_CHAN)
		sub.name = "DongPhu"
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(sub)
	_bg.add_child(p)
	p.reset_size()
	p.position = (center - p.size / 2.0).round()
	# Không để biển tràn khỏi màn (nhà sát mép: Mặt Trống bên trái, Lò Đúc bên phải).
	var vp_x := UiKit.view_size(self).x
	var gx := _bg.position.x + p.position.x
	if gx < 2.0:
		p.position.x += 2.0 - gx
	elif gx + p.size.x > vp_x - 2.0:
		p.position.x -= gx + p.size.x - (vp_x - 2.0)
	if id == "thu_tich" and ThuTich.new_count(Profile.data()) > 0:
		var dot_tex := UiKit.cell(NUT_NHO, 4)   # cham_do
		var dot := UiKit.icon_rect(dot_tex, Vector2(10, 10)) if dot_tex != null else null
		if dot != null:
			dot.name = "ChamDo_thu_tich"
			dot.position = p.position + Vector2(p.size.x - 7.0, -3.0)   # trên _bg (PanelContainer tự xếp con của nó)
			_bg.add_child(dot)
	return p


func _build_long_quan() -> void:
	var tex := UiKit.cell(LONG_QUAN, 0)
	if tex == null:
		return
	var nm := UiKit.meta_of(NEN)
	var lm := UiKit.meta_of(LONG_QUAN)
	var cs := UiKit.cell_size(LONG_QUAN)
	var foot := _v2(nm.get("lq_chan_px", [656, 2000])) * K
	var chan := _v2(lm.get("chan", [156, 298])) * UiKit.ti_le(lm)
	_lq = UiKit.icon_rect(tex, cs)
	_lq.name = "LongQuan"
	_lq.material = TrangPhuc.material(TrangPhuc.equipped(Profile.data()))   # 05 §4.2: "mặc trang phục đang chọn"
	_lq.position = (foot - chan).round()
	_bg.add_child(_lq)


# --- Lưới ô dưới (05 §4.2: chỉ hiện ô đã mở) --------------------------------------------------------------

func _build_grid(vp: Vector2) -> void:
	var ids := PackedStringArray()
	var profile := Profile.data()
	for id in Unlocks.GRID:
		if Unlocks.is_feature_open(profile, id) and (id != "cua_hang" or _shop_allowed()):
			ids.append(id)
	if ids.is_empty():
		return
	var dai := _tex(DAI)
	var band_h := 110.0
	if dai != null:
		var r := UiKit.icon_rect(dai, Vector2(304, band_h))
		r.name = "DaiDuoi"
		r.position = Vector2(roundf((vp.x - 304.0) / 2.0), vp.y - band_h)
		add_child(r)
	var row := HBoxContainer.new()
	row.name = "LuoiO"
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var order: Array = UiKit.meta_of(O).get("thu_tu", [])
	for id in ids:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var b := Button.new()
		b.name = "O_" + id
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.custom_minimum_size = Vector2(48, 48)
		b.tooltip_text = feature_name(id)
		var icon := UiKit.cell(O, maxi(0, order.find(id)))
		if icon != null:
			b.add_child(UiKit.icon_rect(icon, Vector2(48, 48)))
		if has_news(id):
			var dot_tex := UiKit.cell(NUT_NHO, 4)   # cham_do góc trên-phải (lang_o ghi_chu)
			if dot_tex != null:
				var dot := UiKit.icon_rect(dot_tex, Vector2(10, 10))
				dot.name = "ChamDo_" + id
				dot.position = Vector2(38, 0)
				b.add_child(dot)
		b.pressed.connect(_on_feature.bind(id))
		cell.add_child(b)
		var l := UiKit.label(feature_name(id), 8, UiKit.MUC, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(50, 0)
		cell.add_child(l)
		row.add_child(cell)
	add_child(row)
	row.reset_size()
	row.position = Vector2(roundf((vp.x - row.size.x) / 2.0), vp.y - band_h + 24.0)


# --- Dải trên: vỏ sò, ngọc trai, Cài đặt ------------------------------------------------------------------

func _build_top(vp: Vector2) -> void:
	var d := Profile.data()
	var bar := HBoxContainer.new()
	bar.name = "DaiTren"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 3)
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.MUC, 0.78)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 6
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	chip.add_theme_stylebox_override("panel", sb)
	var inner := HBoxContainer.new()
	inner.add_theme_constant_override("separation", 3)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(inner)
	for pair: Array in [[0, int(d.get("vo_so", 0)), "VoSo"], [1, int(d.get("ngoc_trai", 0)), "NgocTrai"]]:
		var ic := UiKit.cell(TIEN, int(pair[0]))
		if ic != null:
			var cc := CenterContainer.new()
			cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cc.add_child(UiKit.icon_rect(ic, Vector2(14, 14)))
			inner.add_child(cc)
		var l := UiKit.label(str(pair[1]), 10, UiKit.GIAY, true)
		l.name = str(pair[2])
		l.custom_minimum_size = Vector2(22, 0)
		inner.add_child(l)
	bar.add_child(chip)
	add_child(bar)
	bar.position = Vector2(6, safe_top + 6)
	var gear := _seal_button(0, feature_name("cai_dat"))
	gear.name = "NutCaiDat"
	gear.position = Vector2(vp.x - 40.0, safe_top + 2)
	gear.pressed.connect(_on_feature.bind("cai_dat"))
	add_child(gear)


## Nút con dấu tròn 24 px (ui/nut_nho.png › ô `cell`), vùng chạm 36 × 36; `tip` là tooltip (để `nut <tên>` của kịch bản tìm được).
func _seal_button(cell: int, tip: String) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(36, 36)
	b.size = Vector2(36, 36)
	b.tooltip_text = tip
	var ic := UiKit.cell(NUT_NHO, cell)
	if ic != null:
		var r := UiKit.icon_rect(ic, Vector2(28, 28))
		r.position = Vector2(4, 4)
		b.add_child(r)
	return b


# --- Thẻ Tiếp tục (lượt dở, 04 §8) ------------------------------------------------------------------------

func _build_continue(vp: Vector2) -> void:
	var p := PanelContainer.new()
	p.name = "TheTiepTuc"
	var sb := UiKit.frame_style(UiKit.Frame.VANG).duplicate() as StyleBox
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	p.add_child(row)
	var txt := continue_text(int(saved_run_info.get("chuong", 5)), int(saved_run_info.get("phong", 1)))
	var go := UiKit.button(txt, Vector2(minf(168.0, vp.x - 104.0), 40))
	go.name = "NutTiepTuc"
	go.tooltip_text = UiKit.tr_or("ui.tam_dung.tiep_tuc", "Tiếp tục")
	go.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	go.add_theme_font_size_override("font_size", 12)
	go.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		continue_requested.emit())
	row.add_child(go)
	# 64 px (trước 56): bản Anh "Abandon" 8 px đậm không vừa lòng nút 56 → bị ngắt giữa chữ "Abando / n run" (ảnh duyệt 32 màn 30/10).
	_abandon_btn = UiKit.button(UiKit.tr_or("ui.lang.bo_luot", "Bỏ lượt"), Vector2(64, 40))
	_abandon_btn.name = "NutBoLuot"
	_abandon_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_abandon_btn.add_theme_font_size_override("font_size", 8)
	_abandon_btn.pressed.connect(_on_abandon)
	row.add_child(_abandon_btn)
	add_child(p)
	p.reset_size()
	p.position = Vector2(roundf((vp.x - p.size.x) / 2.0), safe_top + 34)


func _on_abandon() -> void:
	UiKit.ui_sound(self)
	if not _abandon_armed:
		_abandon_armed = true
		_abandon_btn.text = UiKit.tr_or("ui.lang.bo_luot_chac", "Chắc chắn bỏ lượt")
		return
	abandon_requested.emit()


# --- Bấm nhà / ô -----------------------------------------------------------------------------------------

func _on_feature(id: String) -> void:
	UiKit.ui_sound(self)
	if id == "chon_chuong":
		if has_saved_run:
			show_toast(UiKit.tr_or("ui.lang.con_luot_do", "Còn lượt dở: Tiếp tục hoặc Bỏ lượt trước"))
			return
		chapter_select_requested.emit()
		return
	if id in SCREENS:
		screen_requested.emit(id)
		return
	# Không còn tính năng nào chưa có màn (story 007) — id lạ: bỏ qua, ghi cảnh báo.
	push_warning("Làng: tính năng không có màn '%s'" % id)


## Chấm đỏ ô lưới (05 §4.2 "khi có thứ mới"): Thành tựu xong chưa Nhận, Rương hôm nay chưa mở.
static func has_news(id: String) -> bool:
	var p := Profile.data()
	match id:
		"thanh_tuu":
			return ThanhTuu.claimable_count(p) > 0
		"ruong":
			return not RuongNgay.opened_today(p, Lich.hom_nay())
	return false


## 04 §7.2: storefront VN + `iap_tat_o_vn` (assets/data/kiem_tien.json; chủ dự án 30/10: false — bán cả ở VN) → không có ô Cửa hàng
## (StubStoreProvider trả "" → luôn hiện).
func _shop_allowed() -> bool:
	var m := get_node_or_null("/root/Monetization") if is_inside_tree() else null
	var st: Variant = m.get("store") if m != null else null
	var country := str((st as Object).call("storefront_country")) if st is Object and (st as Object).has_method("storefront_country") else ""
	return CuaHang.visible_for(country, KiemTien.cau_hinh().iap_tat_o_vn)


func show_toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	_toast.reset_size()
	var vp := UiKit.view_size(self)
	_toast.size.x = vp.x - 40.0
	_toast.position = Vector2(20, roundf(vp.y * 0.42))
	_toast_left = TOAST_S


func toast_text() -> String:
	return _toast.text if _toast != null and _toast.visible else ""


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast.visible = false
	if _lq != null:
		_lq_t += delta
		var f := int(_lq_t * 2.0) % 2          # dung_xuong [0, 1], 2 fps
		var tex := UiKit.cell(LONG_QUAN, f)
		if tex != null and _lq.texture != tex:
			_lq.texture = tex


# --- Nút Back của Android ở Làng: hỏi "Thoát game?" (05 §2) --------------------------------------------

func is_quit_open() -> bool:
	return _quit_box != null and is_instance_valid(_quit_box)


func toggle_quit_dialog() -> void:
	if is_quit_open():
		_quit_box.queue_free()
		_quit_box = null
		return
	var dim := ColorRect.new()
	dim.name = "HoiThoat"
	dim.color = Color(UiKit.MUC, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.frame_style(UiKit.Frame.DONG))
	cc.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	p.add_child(box)
	var t := UiKit.label(UiKit.tr_or("ui.lang.thoat_hoi", "Thoát game?"), 16, UiKit.MUC, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var stay := UiKit.button(UiKit.tr_or("ui.lang.o_lai", "Ở lại"), Vector2(84, 36))
	stay.pressed.connect(toggle_quit_dialog)
	row.add_child(stay)
	var quit := UiKit.button(UiKit.tr_or("ui.lang.thoat", "Thoát"), Vector2(84, 36))
	quit.pressed.connect(func() -> void: quit_requested.emit())
	row.add_child(quit)
	add_child(dim)
	_quit_box = dim


# --- Tiện ích --------------------------------------------------------------------------------------------

## Tính năng đang hiện (kịch bản `kiem lang`): như Unlocks.features (trừ Cửa hàng khi storefront VN) + "tiep_tuc" nếu có lượt dở.
func visible_features() -> PackedStringArray:
	var out := Unlocks.features(Profile.data())
	if not _shop_allowed() and out.has("cua_hang"):
		out.remove_at(out.find("cua_hang"))
	if has_saved_run:
		out.append("tiep_tuc")
	return out


## Chữ thẻ Tiếp tục, hai dòng: "Tiếp tục" / "Chương 1 · Phòng 7" (khóa ui.lang.luot_do; 05 §4.2, 04 §8).
static func continue_text(chuong: int, phong: int) -> String:
	return "%s\n%s" % [UiKit.tr_or("ui.tam_dung.tiep_tuc", "Tiếp tục"),
		UiKit.trf("ui.lang.luot_do", "Chương %d · Phòng %d", [chuong, phong])]


static func feature_name(id: String) -> String:
	return UiKit.tr_or(str(NAME_KEYS.get(id, id)), id)


static func difficulty_name(d: String) -> String:
	return UiKit.tr_or("ui.do_kho." + d, "Ác Mộng" if d == "ac_mong" else "Thường")


func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _region_rect(sheet: Texture2D, region: Rect2, pos: Vector2, n: String) -> TextureRect:
	var at := AtlasTexture.new()
	at.atlas = sheet
	at.region = region
	var r := UiKit.icon_rect(at, region.size * K)
	r.name = n
	r.position = pos
	return r


static func _v2(a: Variant) -> Vector2:
	return Vector2(float(a[0]), float(a[1])) if a is Array and (a as Array).size() >= 2 else Vector2.ZERO


static func _r2(a: Variant) -> Rect2:
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3])) if a is Array and (a as Array).size() >= 4 else Rect2()


## Mũi tên bước 6 hướng dẫn (05 §7.1): hai chữ V nghệ viền mực nhún trên biển nhà `Unlocks.village_pointer` (sau lượt đầu, chưa khắc
## ô Mặt Trống nào). Cùng nét với mũi tên ra cửa của `TutorialStrip`; chỉ vẽ, không nhận chạm.
class _MuiTen extends Control:
	var _t: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if Profile.reduced_motion():
			return   # Giảm chuyển động: mũi tên đứng yên (vẫn chỉ đường)
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var bob := 0.0 if Profile.reduced_motion() else sin(_t * 5.0) * 4.0
		for i in 2:
			var y := -float(i) * 14.0 + bob
			var pts := PackedVector2Array([Vector2(-10, y - 7), Vector2(0, y + 3), Vector2(10, y - 7)])
			draw_polyline(pts, UiKit.MUC, 6.0)
			draw_polyline(pts, UiKit.NGHE, 3.0)
