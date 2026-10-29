class_name Wardrobe
extends Control
## Trang phục (docs/05 §4.11, 04 §6; luật TrangPhuc src/meta/trang_phuc.gd, shader assets/shaders/trang_phuc.gdshader). Story 007.
## Trên: quay lại, tiêu đề, chip Ngọc Trai. Khung xem: Long Quân xoay 4 hướng (xuống → phải → lên → trái, 0,8 s mỗi hướng; Giảm chuyển
## động: đứng yên nhìn xuống) + dạng rồng (đầu + thân, `nhan_vat/rong_nuoc.png`), cùng bảng màu của trang phục đang xem; tên + lời.
## Dưới: 4 thẻ (2 × 2): mặt Long Quân theo bảng màu, tên, nút trạng thái — "Đang dùng" (tắt) / **Dùng** / **Mua · 300** (chạm hai lần:
## "Chắc chắn mua?") / "Có trong Ấn Thủy Phủ" (tắt) / thiếu ngọc (tắt, ghi "Cần 300 Ngọc"); Hắc Long thêm dòng "hoặc thắng Ác Mộng chương 3".
## Chạm thẻ = xem thử (kể cả chưa có). Nút có tooltip "<hành động> <tên>" cho kịch bản (`nut Dùng Hắc Long`, `nut Mua Áo Lông Vũ Đông Sơn`).
##
## Ví dụ (main.gd):
##   var w := Wardrobe.new(); w.safe_top = _safe_top; w.back_requested.connect(...); add_child(w)

signal back_requested

const LONG_QUAN := "res://assets/nhan_vat/long_quan.png"
const RONG := "res://assets/nhan_vat/rong_nuoc.png"
const TIEN := "res://assets/ui/tien.png"
const DIR_S := 0.8
## Ô khung của 4 hướng (khung_hinh.json › long_quan › hoat_canh): xuống, phải (chạy xuống), lên, trái (chạy xuống lật ngang).
const DIRS := [[0, false], [2, false], [10, false], [2, true]]

var safe_top: float = 0.0
var preview_id: String = ""

var _chip: PanelContainer
var _lq: TextureRect
var _dragon: Array[TextureRect] = []
var _name: Label
var _flavour: Label
var _grid: GridContainer
var _toast: Label
var _armed: String = ""
var _t: float = 0.0
var _dir: int = 0


func _ready() -> void:
	name = "TrangPhuc"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	if preview_id == "":
		preview_id = TrangPhuc.equipped(Profile.data())
	ManChung.background(self)
	ManChung.back_button(self, safe_top, func() -> void: back_requested.emit())
	ManChung.title(self, UiKit.tr_or("ui.lang.trang_phuc", "Trang phục"), safe_top)
	_chip = ManChung.money_chip(self, safe_top, false)
	var sc := ManChung.scroll(self, safe_top)
	var w := sc.size.x - 6.0
	var col := VBoxContainer.new()
	col.name = "Cot"
	col.add_theme_constant_override("separation", 6)
	col.custom_minimum_size = Vector2(w, 0)
	sc.add_child(col)
	col.add_child(_build_preview(w))
	_grid = GridContainer.new()
	_grid.name = "Luoi"
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	col.add_child(_grid)
	_toast = ManChung.toast(self)
	_refresh()


func _build_preview(w: float) -> Control:
	var card := ManChung.card(UiKit.Frame.VANG, Vector4(8, 6, 8, 6))
	card.name = "KhungXem"
	card.custom_minimum_size = Vector2(w, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var cs := UiKit.cell_size(LONG_QUAN)
	_lq = UiKit.icon_rect(UiKit.cell(LONG_QUAN, 0), cs)
	_lq.name = "LongQuan"
	row.add_child(_lq)
	var drag := VBoxContainer.new()
	drag.name = "DangRong"
	drag.alignment = BoxContainer.ALIGNMENT_CENTER
	drag.add_theme_constant_override("separation", 0)
	row.add_child(drag)
	var sheet := load(RONG) as Texture2D if ResourceLoader.exists(RONG) else null
	var manh: Dictionary = UiKit.meta_of(RONG).get("manh", {})
	if sheet != null:
		for spec: Array in [["dau_ngam", 0.18], ["than_dai", 0.18]]:
			var m: Dictionary = manh.get(str(spec[0]), {})
			if m.is_empty():
				continue
			var kh: Array = m.get("khung", [128, 128])
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(float(m.get("x", 0)), float(m.get("y", 0)), float(kh[0]), float(kh[1]))
			var r := UiKit.icon_rect(at, (at.region.size * float(spec[1])).round())
			r.name = "Rong_" + str(spec[0])
			drag.add_child(r)
			_dragon.append(r)
	_name = UiKit.label("", 12, UiKit.MUC, true)
	_name.name = "TenTrangPhuc"
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_name)
	_flavour = ManChung.wrap_label("", 8, UiKit.CHU_MO_TA, w - 16.0)
	_flavour.name = "Loi"
	_flavour.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_flavour)
	return card


func _refresh() -> void:
	var p := Profile.data()
	ManChung.set_money(_chip, p)
	var mat := TrangPhuc.material(preview_id)
	_lq.material = mat
	for r in _dragon:
		r.material = mat
	_name.text = TrangPhuc.title(preview_id)
	_flavour.text = TrangPhuc.flavour(preview_id)
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var cw := floorf((_grid.get_parent_control().custom_minimum_size.x - 6.0) / 2.0)
	for id in TrangPhuc.ids():
		_grid.add_child(_card(id, cw))
	ManChung.drag_through(_grid.get_parent())


func _card(id: String, w: float) -> Control:
	var p := Profile.data()
	var st := TrangPhuc.state(p, id)
	var card := ManChung.card(UiKit.Frame.XANH_NGOC if id == preview_id else UiKit.Frame.DONG, Vector4(6, 5, 6, 5))
	card.name = "The_" + id
	card.custom_minimum_size = Vector2(w, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var pick := ManChung.flat(Button.new())
	pick.name = "Xem_" + id
	pick.tooltip_text = UiKit.trf("ui.trang_phuc.xem_tt", "Xem %s", [TrangPhuc.title(id)])
	pick.custom_minimum_size = Vector2(w - 12.0, 52)
	var face := UiKit.icon_rect(UiKit.cell(LONG_QUAN, 0), Vector2(52, 52))
	face.material = TrangPhuc.material(id)
	face.position = Vector2(roundf((w - 12.0 - 52.0) / 2.0), 0)
	pick.add_child(face)
	pick.pressed.connect(_on_preview.bind(id))
	box.add_child(pick)
	var nm := ManChung.wrap_label(TrangPhuc.title(id), 8, UiKit.MUC, w - 12.0, true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(nm)
	var b := UiKit.button("", Vector2(w - 12.0, 30))
	b.name = "Nut_" + id
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 8)
	match st:
		TrangPhuc.EQUIPPED:
			b.text = UiKit.tr_or("ui.trang_phuc.dang_dung", "Đang dùng")
			b.disabled = true
		TrangPhuc.OWNED:
			b.text = UiKit.tr_or("ui.trang_phuc.dung", "Dùng")
			b.tooltip_text = UiKit.trf("ui.trang_phuc.dung_tt", "Dùng %s", [TrangPhuc.title(id)])
			b.pressed.connect(_on_equip.bind(id))
		TrangPhuc.CAN_BUY:
			b.text = UiKit.tr_or("ui.trang_phuc.chac_mua", "Chắc chắn mua?") if _armed == id \
				else UiKit.trf("ui.trang_phuc.mua", "Mua · %d Ngọc", [TrangPhuc.price(id)])
			b.tooltip_text = UiKit.trf("ui.trang_phuc.mua_tt", "Mua %s", [TrangPhuc.title(id)])
			b.pressed.connect(_on_buy.bind(id))
		TrangPhuc.NO_GEMS:
			b.text = UiKit.trf("ui.trang_phuc.can_ngoc", "Cần %d Ngọc", [TrangPhuc.price(id)])
			b.disabled = true
		_:
			b.text = UiKit.tr_or("ui.trang_phuc.co_trong_atp", "Có trong Ấn Thủy Phủ")
			b.disabled = true
	box.add_child(b)
	if TrangPhuc.ways(id).has("thang_ac_mong") and not TrangPhuc.owns(p, id):
		var alt := ManChung.wrap_label(UiKit.trf("ui.trang_phuc.hoac_ac_mong", "hoặc thắng Ác Mộng chương %d",
			[int(TrangPhuc.def(id).get("chuong", 3))]), 8, UiKit.CHU_LAN, w - 12.0)
		alt.name = "CachKhac"
		alt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(alt)
	return card


func _on_preview(id: String) -> void:
	UiKit.ui_sound(self)
	preview_id = id
	_armed = ""
	_refresh.call_deferred()


func _on_equip(id: String) -> void:
	UiKit.ui_sound(self)
	if TrangPhuc.equip(Profile.data(), id):
		Profile.save()
		preview_id = id
		ManChung.show_toast(_toast, UiKit.trf("ui.trang_phuc.da_mac", "Đã khoác %s", [TrangPhuc.title(id)]))
	_armed = ""
	_refresh.call_deferred()


func _on_buy(id: String) -> void:
	UiKit.ui_sound(self)
	preview_id = id
	if _armed != id:
		_armed = id
		_refresh.call_deferred()
		return
	_armed = ""
	if TrangPhuc.buy(Profile.data(), id):
		TrangPhuc.equip(Profile.data(), id)
		Profile.save()
		UiKit.ui_sound(self, "sfx_trong_danh")
		ManChung.show_toast(_toast, UiKit.trf("ui.trang_phuc.da_mua", "Đã có %s — đang khoác", [TrangPhuc.title(id)]))
	_refresh.call_deferred()


func toast_text() -> String:
	return ManChung.toast_text(_toast)


## `kiem trang_phuc_xem`: id đang xem thử.
func selected_text() -> String:
	return preview_id


func _process(delta: float) -> void:
	ManChung.tick_toast(_toast, delta)
	if _lq == null or Profile.reduced_motion():
		return
	_t += delta
	var d := int(_t / DIR_S) % DIRS.size()
	if d != _dir:
		_dir = d
		var spec: Array = DIRS[d]
		_lq.texture = UiKit.cell(LONG_QUAN, int(spec[0]))
		_lq.flip_h = bool(spec[1])
