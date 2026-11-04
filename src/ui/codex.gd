class_name Codex
extends Control
## Thư Tịch (docs/05 §4.11, 04 §5.1, 03 §1.2). Story 004.
## Nền chung `ui/man/man_nen.png`; trên: nút quay lại, tiêu đề, số trang đã mở "n/<số trang>". Giữa: tờ giấy gáy khâu (`ui/man/thu_tich.png`
## › vung.trang, 9-slice lề 96/48/48/48 px tờ) cuộn dọc: trên cùng là trang mở đầu "Về những truyền thuyết này" (luôn mở), rồi lưới 5 nhóm
## theo `assets/data/thu_tich.json › nhom` — mỗi nhóm một dải lụa `dai_<nhom>` (tên ngắn trong lòng dải) + dòng tên nhóm · số đã mở + ô
## 44 × 44: `o_mo` (hình trang), `o_moi` (góc son: mở mà chưa xem), `o_chua_mo` ("?"). Chạm ô → trang: tên, `khung_tranh` có hình,
## nhãn nguồn `nhan_<loai>` theo từng trang (bản dev: chữ đỏ "Bản nháp" cho `chua_doi_chieu`), chữ 2–4 câu; trang chưa mở: "?", tên nhóm,
## gợi ý cách mở (`goi_y`). Xem trang thì bỏ chấm mới (`thu_tich_moi`) và lưu hồ sơ. Luật mở ở ThuTich (src/meta/thu_tich.gd).
## Luyện trùm (05 §4.11, 02 §9; story 007): trang trùm / trùm phụ đã GẶP (LuyenTrum.met — kể cả trang chưa mở vì chưa hạ) có nút
## **Luyện trùm** + dòng phụ "Không nhận thưởng" → `practice_requested(kind)` (main.gd dựng lượt LuyenTrum, xong về lại Thư Tịch).
## Story 006: hàng "Tranh truyện" dưới trang mở đầu — xem lại tranh đã xem (03 §1.3 "xem lại trong Thư Tịch") + lời kết; chạm ô →
## `story_requested(id)` (main.gd mở StoryViewer ở chế độ xem lại, xong quay về Thư Tịch). Ô chưa xem: "?" (tắt).
##
## Ví dụ (main.gd):
##   var c := Codex.new(); c.safe_top = _safe_top; c.back_requested.connect(...); add_child(c)

signal back_requested
signal story_requested(id: String)
signal practice_requested(kind: String)

const NEN := "res://assets/ui/man/man_nen.png"
const SHEET := "res://assets/ui/man/thu_tich.png"
const NUT_NHO := "res://assets/ui/nut_nho.png"
const VK_LON := "res://assets/ui/man/vu_khi_lon.png"
const K := 0.25
const CELL := 44.0
const CELL_GAP := 4
const RIBBON := Vector2(30, 80)
const DARK_RIBBONS: PackedStringArray = ["quai", "trum_phu", "trum", "van_hoa"]   # chữ GIAY; dải nghệ (vu_khi) chữ MUC

var safe_top: float = 0.0

var _sheet: Texture2D
var _meta: Dictionary = {}
var _count: Label
var _scroll: ScrollContainer
var _cells: Dictionary = {}              # id → {button, frame, img, q}
var _page: Control                       # lớp trang đang mở (null = lưới)
var _page_id: String = ""


func _ready() -> void:
	name = "ThuTich"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	_sheet = load(SHEET) as Texture2D if ResourceLoader.exists(SHEET) else null
	_meta = UiKit.meta_of(SHEET)
	if ThuTich.sync(Profile.data()).size() > 0:
		Profile.save()
	var vp := UiKit.view_size(self)
	var fill := ColorRect.new()
	fill.color = UiKit.CHAM
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)
	var nen := load(NEN) as Texture2D if ResourceLoader.exists(NEN) else null
	if nen != null:
		var r := UiKit.icon_rect(nen, Vector2(304, 624))
		r.position = Vector2(roundf((vp.x - 304.0) / 2.0), roundf((vp.y - 624.0) / 2.0))
		add_child(r)
	_build_top(vp)
	_build_book(vp)
	_refresh()


# --- Dải trên --------------------------------------------------------------------------------------------------

func _build_top(vp: Vector2) -> void:
	var back := Button.new()
	back.name = "NutQuayLai"
	back.flat = true
	back.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		back.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	back.tooltip_text = UiKit.tr_or("ui.chon_chuong.quay_lai", "Quay lại")
	back.position = Vector2(4, safe_top + 2)
	back.size = Vector2(36, 36)
	var ic := UiKit.cell(NUT_NHO, 2)
	if ic != null:
		var r := UiKit.icon_rect(ic, Vector2(28, 28))
		r.position = Vector2(4, 4)
		back.add_child(r)
	back.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		go_back())
	add_child(back)
	var t := UiKit.label(UiKit.tr_or("ui.lang.thu_tich", "Thư Tịch"), 16, UiKit.GIAY, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(40, safe_top + 8)
	t.size = Vector2(vp.x - 80.0, 24)
	add_child(t)
	_count = UiKit.label("", 10, UiKit.GIAY, true)
	_count.name = "SoTrang"
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.position = Vector2(vp.x - 64.0, safe_top + 12)
	_count.size = Vector2(58, 16)
	add_child(_count)


# --- Tờ sách + lưới --------------------------------------------------------------------------------------------

func _paper_style() -> StyleBox:
	if _sheet == null:
		return UiKit.frame_style(UiKit.Frame.DONG)
	var m: Dictionary = (_meta.get("le_9_slice", {}) as Dictionary).get("trang", {})
	return StyleBoxHD.make(_sheet, _region("trang", Rect2(0, 0, 512, 512)), Vector4(float(m.get("trai", 96)), float(m.get("tren", 48)),
		float(m.get("phai", 48)), float(m.get("duoi", 48))), K, Vector4(24, 10, 10, 10))


func _build_book(vp: Vector2) -> void:
	var p := PanelContainer.new()
	p.name = "To"
	p.add_theme_stylebox_override("panel", _paper_style())
	p.position = Vector2(4, safe_top + 42)
	p.size = Vector2(vp.x - 8.0, vp.y - safe_top - 46.0)
	add_child(p)
	_scroll = ScrollContainer.new()
	_scroll.name = "Cuon"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(_scroll)
	var col := VBoxContainer.new()
	col.name = "Cot"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	_scroll.add_child(col)
	col.add_child(_intro_row())
	col.add_child(_story_row())
	for g: Variant in ThuTich.groups():
		col.add_child(_group_row(str((g as Dictionary).get("id", ""))))


func _intro_row() -> Button:
	var intro := ThuTich.intro()
	var id := str(intro.get("id", "mo_dau"))
	var b := Button.new()
	b.name = "TrangMoDau"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40)
	b.tooltip_text = ThuTich.page_name(id)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.offset_right = -6
	b.add_child(row)
	var tex := page_texture(intro)
	if tex != null:
		var cc := CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.add_child(UiKit.icon_rect(tex, Vector2(30, 30)))
		row.add_child(cc)
	var l := UiKit.label(ThuTich.page_name(id), 10, UiKit.MUC, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(l)
	b.pressed.connect(open_page.bind(id))
	return b


## Hàng Tranh truyện: 8 ô tranh theo thứ tự kể + ô lời kết (khi đã xem). Ô đã xem: hình thu nhỏ (chưa có hình: tên tranh), tooltip =
## tên tranh (kịch bản `nut <tên tranh>`); chưa xem: "?" tắt.
func _story_row() -> Control:
	var box := VBoxContainer.new()
	box.name = "TranhTruyen"
	box.add_theme_constant_override("separation", 2)
	var profile := Profile.data()
	var pics := TranhTruyen.pictures()
	var n_seen := 0
	for p: Dictionary in pics:
		if TranhTruyen.is_seen(profile, str(p.get("id", ""))):
			n_seen += 1
	var head := UiKit.label("%s · %d/%d" % [UiKit.tr_or("ui.thu_tich.tranh_truyen", "Tranh truyện"), n_seen, pics.size()], 8,
		UiKit.CHU_CHAN, true)
	head.name = "TieuDeTranh"
	box.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	box.add_child(grid)
	var entries: Array = pics.duplicate()
	for k: String in TranhTruyen.ending_ids():
		if TranhTruyen.is_seen(profile, k):
			entries.append(TranhTruyen.entry(k))
	for e: Dictionary in entries:
		grid.add_child(_story_cell(e, TranhTruyen.is_seen(profile, str(e.get("id", "")))))
	return box


func _story_cell(e: Dictionary, seen: bool) -> Button:
	var id := str(e.get("id", ""))
	var sz := Vector2(40, 30)
	var b := Button.new()
	b.name = "Tranh_" + id
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(sz.x, 36)
	b.disabled = not seen
	var nm := ThuTich.text(e.get("ten"))
	if TranhTruyen.is_ending(id) and nm == "":
		nm = UiKit.tr_or("ui.ket.tieu_de", "Lời kết")
	b.tooltip_text = nm if seen else id
	var bg := ColorRect.new()
	bg.color = UiKit.GIAY_TOI if seen else Color(UiKit.CHU_CHAN, 0.85)
	bg.position = Vector2(0, 3)
	bg.size = sz
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(bg)
	var path := TranhTruyen.image_path(e)
	if seen and path != "":
		var r := UiKit.icon_rect(load(path) as Texture2D, sz - Vector2(2, 2))
		r.position = Vector2(1, 4)
		b.add_child(r)
	else:
		var l := UiKit.label(nm if seen else "?", 8 if seen else 12, UiKit.CHU_LAN if seen else UiKit.GIAY_TOI, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector2(0, 3)
		l.size = sz
		b.add_child(l)
	b.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		story_requested.emit(id))
	return b


func _group_row(gid: String) -> Control:
	var row := HBoxContainer.new()
	row.name = "Nhom_" + gid
	row.add_theme_constant_override("separation", 4)
	# Dải lụa + tên ngắn trong lòng dải.
	var rib := Control.new()
	rib.custom_minimum_size = RIBBON
	rib.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	rib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _sheet != null:
		var at := AtlasTexture.new()
		at.atlas = _sheet
		at.region = _region("dai_" + gid, Rect2(520, 256, 96, 256))
		var rt := UiKit.icon_rect(at, RIBBON)
		rt.stretch_mode = TextureRect.STRETCH_SCALE
		rib.add_child(rt)
	var short := UiKit.label(UiKit.tr_or("ui.thu_tich.dai.%s" % gid, gid), 8, UiKit.GIAY if gid in DARK_RIBBONS else UiKit.MUC, true)
	short.name = "TenDai"
	short.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	short.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	short.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	short.add_theme_constant_override("line_spacing", -3)
	short.custom_minimum_size = Vector2(RIBBON.x, 0)
	short.position = Vector2(0, 14)
	short.size = Vector2(RIBBON.x, 40)
	rib.add_child(short)
	row.add_child(rib)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 2)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	var head := UiKit.label("", 8, UiKit.CHU_CHAN, true)
	head.name = "TieuDe_" + gid
	right.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", CELL_GAP)
	grid.add_theme_constant_override("v_separation", CELL_GAP)
	right.add_child(grid)
	for p: Variant in ThuTich.group_pages(gid):
		grid.add_child(_cell(p as Dictionary))
	return row


func _cell(p: Dictionary) -> Button:
	var id := str(p.get("id", ""))
	var b := Button.new()
	b.name = "O_" + id
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(CELL, CELL)
	var frame := UiKit.icon_rect(null, Vector2(CELL, CELL))
	b.add_child(frame)
	var img := UiKit.icon_rect(page_texture(p), Vector2(CELL - 12.0, CELL - 12.0))
	img.position = Vector2(6, 6)
	b.add_child(img)
	var q := UiKit.label("?", 16, UiKit.GIAY_TOI, true)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	q.size = Vector2(CELL, CELL)
	b.add_child(q)
	b.pressed.connect(open_page.bind(id))
	_cells[id] = {"button": b, "frame": frame, "img": img, "q": q}
	return b


func _refresh() -> void:
	var profile := Profile.data()
	_count.text = "%d/%d" % [ThuTich.count(profile), ThuTich.total()]
	for id: String in _cells:
		var c: Dictionary = _cells[id]
		var open := ThuTich.is_unlocked(profile, id)
		var vung := "o_chua_mo" if not open else ("o_moi" if ThuTich.is_new(profile, id) else "o_mo")
		(c["frame"] as TextureRect).texture = _atlas(vung)
		(c["img"] as TextureRect).visible = open
		(c["q"] as Label).visible = not open
		# Tooltip = tên trang (kịch bản `nut <tên>`); trang chưa mở không lộ tên → id trang.
		(c["button"] as Button).tooltip_text = ThuTich.page_name(id) if open else id
	for g: Variant in ThuTich.groups():
		var gid := str((g as Dictionary).get("id", ""))
		var head := find_child("TieuDe_" + gid, true, false) as Label
		if head != null:
			var n := 0
			var ps := ThuTich.group_pages(gid)
			for p: Variant in ps:
				if ThuTich.is_unlocked(profile, str((p as Dictionary).get("id", ""))):
					n += 1
			head.text = "%s · %d/%d" % [ThuTich.group_name(gid), n, ps.size()]


# --- Một trang -------------------------------------------------------------------------------------------------

## Mở trang `id` (chạm ô / kịch bản `nut <tên trang>`). Trang đã mở mà mới → bỏ chấm mới, lưu hồ sơ.
func open_page(id: String) -> void:
	UiKit.ui_sound(self)
	close_page()
	var p := ThuTich.page(id)
	if p.is_empty():
		return
	var profile := Profile.data()
	var open := ThuTich.is_unlocked(profile, id)
	if open and ThuTich.mark_seen(profile, id):
		Profile.save()
	_page_id = id
	var vp := UiKit.view_size(self)
	_page = Control.new()
	_page.name = "Trang"
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_page)
	var dim := ColorRect.new()
	dim.color = Color(UiKit.MUC, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_page.add_child(dim)
	var panel := PanelContainer.new()
	panel.name = "ToTrang"
	panel.add_theme_stylebox_override("panel", _paper_style())
	_page.add_child(panel)
	var w := vp.x - 16.0
	var inner := w - 24.0 - 10.0
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	var title := UiKit.label(ThuTich.page_name(id) if open else "?", 16, UiKit.MUC, true)
	title.name = "TenTrang"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(inner, 0)
	box.add_child(title)
	var pic_w := minf(200.0, inner)
	var pic := _picture(p, open, pic_w)
	box.add_child(pic)
	var body_node: Label = null
	if open:
		var tag := _label_tag(p.get("nhan"))
		if tag != null:
			box.add_child(tag)
		var body := ThuTich.text(p.get("chu"))
		if body == "":
			body = UiKit.tr_or("ui.thu_tich.chua_co_chu", "Trang này chưa có chữ.")
		body_node = _body(body, inner, UiKit.CHU_MO_TA)
		box.add_child(body_node)
	else:
		var grp := UiKit.label(ThuTich.group_name(str(p.get("nhom", ""))), 10, UiKit.CHU_CHAN, true)
		grp.name = "TenNhom"
		grp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(grp)
		var hint := _body(ThuTich.text(p.get("goi_y")), inner, UiKit.CHU_MO_TA)
		hint.name = "GoiY"
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(hint)
	var boss := LuyenTrum.kind_of_page(id)
	if boss != "" and LuyenTrum.met(profile, boss):
		var lt := UiKit.button(UiKit.tr_or("ui.thu_tich.luyen_trum", "Luyện trùm"), Vector2(160, 36))
		lt.name = "NutLuyenTrum"
		lt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		lt.pressed.connect(func() -> void:
			UiKit.ui_sound(self)
			practice_requested.emit(boss))
		box.add_child(lt)
		var sub := UiKit.label(UiKit.tr_or("ui.thu_tich.khong_thuong", "Không nhận thưởng"), 8, UiKit.CHU_LAN, true)
		sub.name = "KhongThuong"
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(sub)
	var close := UiKit.button(UiKit.tr_or("ui.thu_tich.dong", "Đóng"), Vector2(120, 36))
	close.name = "NutDong"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		close_page())
	box.add_child(close)
	panel.custom_minimum_size = Vector2(w, 0)
	panel.reset_size()
	var h := panel.get_combined_minimum_size().y
	# Trang dài hơn màn (khung 270 × 480, bản Anh dài hơn tới 30% — 05 §9; tests/kiem_chu_man.gd: nút Đóng / Luyện trùm rơi khỏi đáy
	# màn ở trang trùm): thu tranh trước (tới 120 px), còn dư thì cho chữ trang cuộn trong khung cao vừa chỗ — nút luôn ở trong màn.
	var avail := vp.y - safe_top - 16.0
	if h > avail:
		var ratio := (pic.get_combined_minimum_size().y) / maxf(1.0, pic_w)
		var new_w := maxf(120.0, pic_w - (h - avail) / maxf(0.01, ratio))
		if new_w < pic_w:
			var small := _picture(p, open, new_w)
			box.add_child(small)
			box.move_child(small, pic.get_index())
			box.remove_child(pic)
			pic.free()
			panel.reset_size()
			h = panel.get_combined_minimum_size().y
	if h > avail and body_node != null:
		var keep := body_node.get_combined_minimum_size().y - (h - avail)
		var sc := ScrollContainer.new()
		sc.name = "CuonChu"
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size = Vector2(inner, maxf(40.0, keep))
		box.add_child(sc)
		box.move_child(sc, body_node.get_index())
		box.remove_child(body_node)
		sc.add_child(body_node)
		panel.reset_size()
		h = panel.get_combined_minimum_size().y
	panel.position = Vector2(8, roundf(maxf(safe_top + 8.0, (vp.y - h) / 2.0)))
	_refresh()


func _body(text: String, width: float, col: Color) -> Label:
	var l := UiKit.label(text, 10, col)
	l.name = "ChuTrang"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


## Khung tranh (`khung_tranh`, lòng trong suốt) + hình trang ở giữa; trang chưa mở: lòng giấy tối + "?".
func _picture(p: Dictionary, open: bool, width: float) -> Control:
	var src := _region("khung_tranh", Rect2(0, 512, 1088, 832))
	var sz := Vector2(width, roundf(width * src.size.y / src.size.x))
	var cc := CenterContainer.new()
	var holder := Control.new()
	holder.name = "KhungTranh"
	holder.custom_minimum_size = sz
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(holder)
	var bg := ColorRect.new()
	bg.color = UiKit.GIAY_TOI if open else Color(UiKit.CHU_CHAN, 0.85)
	bg.position = Vector2(6, 6)
	bg.size = sz - Vector2(12, 12)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	if open:
		var tex := page_texture(p)
		if tex != null:
			var r := UiKit.icon_rect(tex, sz - Vector2(28, 28))
			r.name = "HinhTrang"
			r.position = Vector2(14, 14)
			holder.add_child(r)
	else:
		var q := UiKit.label("?", 24, UiKit.GIAY, true)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q.size = sz
		holder.add_child(q)
	if _sheet != null:
		var at := AtlasTexture.new()
		at.atlas = _sheet
		at.region = src
		var f := UiKit.icon_rect(at, sz)
		f.stretch_mode = TextureRect.STRETCH_SCALE
		holder.add_child(f)
	return cc


## Nhãn nguồn của trang (03 §1.2): mộc `nhan_<loai>` + chữ GIAY; `chua_doi_chieu` ở bản dev: chữ đỏ "Bản nháp" (không mộc);
## null (trang mở đầu) / release + chua_doi_chieu → không có.
func _label_tag(nhan: Variant) -> Control:
	var text := ThuTich.label_text(nhan)
	if text == "":
		return null
	var cc := CenterContainer.new()
	cc.name = "NhanNguon"
	if str(nhan) == "chua_doi_chieu":
		var red := UiKit.label(text, 10, UiKit.SON, true)
		red.name = "BanNhap"
		cc.add_child(red)
		return cc
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.label(text, 8, UiKit.GIAY, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var tw := maxf(72.0, l.get_minimum_size().x + 16.0)
	holder.custom_minimum_size = Vector2(tw, 20)
	if _sheet != null:
		var src := _region("nhan_" + str(nhan), Rect2(512, 1344, 256, 72))
		var m := float((_meta.get("le_9_slice", {}) as Dictionary).get("nhan", 24))
		var pc := Panel.new()
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_theme_stylebox_override("panel", StyleBoxHD.make(_sheet, src, Vector4(m, m, m, m), K))
		pc.size = Vector2(tw, 20)
		holder.add_child(pc)
	l.size = Vector2(tw, 20)
	holder.add_child(l)
	cc.add_child(holder)
	return cc


func close_page() -> void:
	if _page != null and is_instance_valid(_page):
		remove_child(_page)
		_page.queue_free()
	_page = null
	_page_id = ""


func is_page_open() -> bool:
	return _page != null


## Nút quay lại / Back Android: đang mở trang thì đóng trang; không thì về Làng.
func go_back() -> void:
	if is_page_open():
		close_page()
		return
	back_requested.emit()


## `kiem trang_tt`: "<id>:mo|khoa,nhan=<nhãn|->" của trang đang mở; "-" khi đang ở lưới.
func selected_text() -> String:
	if _page_id == "":
		return "-"
	var p := ThuTich.page(_page_id)
	var nhan: Variant = p.get("nhan")
	return "%s:%s,nhan=%s" % [_page_id, "mo" if ThuTich.is_unlocked(Profile.data(), _page_id) else "khoa",
		"-" if nhan == null else str(nhan)]


# --- Hình trang --------------------------------------------------------------------------------------------------

## Hình của trang (`hinh` trong thu_tich.json): "thư_mục/tờ.png#n" = ô n; quái = ô 0; trùm (tờ mảnh xoay) = mảnh đầu `dau_ngam`
## (hoặc mảnh đầu tiên); vũ khí: tờ `ui/vu_khi_to.png` chưa có → `ui/man/vu_khi_lon.png` ô `<id>_mo`. null nếu thiếu hình.
static func page_texture(p: Dictionary) -> Texture2D:
	var hinh := str(p.get("hinh", ""))
	if hinh == "" or hinh == "<null>":
		return null
	var idx := 0
	var file := hinh
	var cut := hinh.find("#")
	if cut >= 0:
		file = hinh.substr(0, cut)
		idx = int(hinh.substr(cut + 1))
	var path := "res://assets/" + file
	if not ResourceLoader.exists(path):
		var rule: Dictionary = p.get("mo_khi", {}) if p.get("mo_khi") is Dictionary else {}
		if str(p.get("nhom", "")) == "vu_khi" and ResourceLoader.exists(VK_LON):
			var order: Array = UiKit.meta_of(VK_LON).get("thu_tu", [])
			return UiKit.cell(VK_LON, maxi(0, order.find(str(rule.get("id", "")) + "_mo")))
		return null
	var meta := UiKit.meta_of(path)
	if str(meta.get("kieu", "")) == "xoay" and meta.get("manh") is Dictionary:
		var manh: Dictionary = meta["manh"]
		var key := "dau_ngam" if manh.has("dau_ngam") else str(manh.keys()[0])
		var m: Dictionary = manh[key]
		var k: Array = m.get("khung", [64, 64])
		var at := AtlasTexture.new()
		at.atlas = load(path) as Texture2D
		at.region = Rect2(float(m.get("x", 0)), float(m.get("y", 0)), float(k[0]), float(k[1]))
		return at
	return UiKit.cell(path, idx)


func _atlas(vung: String) -> Texture2D:
	if _sheet == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = _sheet
	at.region = _region(vung, Rect2(520, 0, 192, 192))
	return at


func _region(key: String, fallback: Rect2) -> Rect2:
	var a: Variant = (_meta.get("vung", {}) as Dictionary).get(key)
	if a is Array and (a as Array).size() >= 4:
		return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))
	return fallback
