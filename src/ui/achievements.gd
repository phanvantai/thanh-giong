class_name Achievements
extends Control
## Thành tựu (docs/05 §4.11, 04 §5.2; luật ThanhTuu src/meta/thanh_tuu.gd). Story 007.
## Trên: quay lại, tiêu đề, chip Ngọc Trai; dòng lời ("Việc người làm, dân làng khắc lên đồng…") + "Đã xong n/<số thành tựu>". Danh sách cuộn các thẻ giấy (28 ở bản 1.1):
## biểu tượng nhóm (BieuTuongNhom), tên, điều kiện, thanh tiến độ "hiện có/cần" (thành tựu trong một lượt: 0/1), thưởng ngọc, nút **Nhận**
## khi xong (05 §4.11) → ngọc vào hồ sơ, lưu, tiếng nhận thưởng; đã nhận: dấu triện "Đã nhận" và dòng lời của thành tựu. Thứ tự: chờ nhận
## trước, rồi theo id — chốt lúc mở màn: Nhận xong hàng đổi trạng thái tại chỗ, không tụt xuống dưới ngón (duyệt RC 30/10 N13); mở lại màn
## mới xếp lại. Mở màn: ThanhTuu.sync (xong theo hồ sơ — Mặt Trống / vũ khí / Thư Tịch đạt ngoài lượt).
## Nút Nhận có tooltip = "Nhận <tên>" (kịch bản `nut Nhận Lên bờ`).
##
## Ví dụ (main.gd):
##   var a := Achievements.new(); a.safe_top = _safe_top; a.back_requested.connect(...); add_child(a)

signal back_requested

const TIEN := "res://assets/ui/tien.png"

var safe_top: float = 0.0

var _chip: PanelContainer
var _count: Label
var _list: VBoxContainer
var _toast: Label
var _ids: PackedStringArray = PackedStringArray()   # thứ tự hàng chốt lúc mở màn (duyệt RC 30/10 N13: Nhận xong không đổi chỗ dưới ngón)


func _ready() -> void:
	name = "ThanhTuu"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	if ThanhTuu.sync(Profile.data()).size() > 0:
		Profile.save()
	ManChung.background(self)
	ManChung.back_button(self, safe_top, func() -> void: back_requested.emit())
	ManChung.title(self, UiKit.tr_or("ui.lang.thanh_tuu", "Thành tựu"), safe_top)
	_chip = ManChung.money_chip(self, safe_top, false)
	var sc := ManChung.scroll(self, safe_top)
	var col := VBoxContainer.new()
	col.name = "Cot"
	col.add_theme_constant_override("separation", 6)
	col.custom_minimum_size = Vector2(sc.size.x - 6.0, 0)
	sc.add_child(col)
	var head := ManChung.wrap_label(UiKit.tr_or("thanh_tuu.loi_mo", ""), 8, UiKit.NGHE_NHAT, sc.size.x - 8.0)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	_count = UiKit.label("", 10, UiKit.GIAY, true)
	_count.name = "DemXong"
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_count)
	_list = VBoxContainer.new()
	_list.name = "DanhSach"
	_list.add_theme_constant_override("separation", 5)
	col.add_child(_list)
	_toast = ManChung.toast(self)
	_refresh()


func _order() -> PackedStringArray:
	var p := Profile.data()
	var waiting := PackedStringArray()
	var rest := PackedStringArray()
	for id in ThanhTuu.ids():
		if ThanhTuu.is_done(p, id) and not ThanhTuu.is_claimed(p, id):
			waiting.append(id)
		else:
			rest.append(id)
	waiting.append_array(rest)
	return waiting


func _refresh() -> void:
	var p := Profile.data()
	ManChung.set_money(_chip, p)
	_count.text = UiKit.trf("ui.thanh_tuu.da_xong", "Đã xong %d/%d", [ThanhTuu.done_count(p), ThanhTuu.ids().size()])
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var w := _list.get_parent_control().custom_minimum_size.x
	if _ids.is_empty():
		_ids = _order()
	for id in _ids:
		_list.add_child(_row(id, w))
	ManChung.drag_through(_list)


func _row(id: String, w: float) -> Control:
	var p := Profile.data()
	var done := ThanhTuu.is_done(p, id)
	var claimed := ThanhTuu.is_claimed(p, id)
	var card := ManChung.card(UiKit.Frame.VANG if done and not claimed else UiKit.Frame.DONG, Vector4(8, 6, 8, 6))
	card.name = "TT_" + id
	card.custom_minimum_size = Vector2(w, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	card.add_child(row)
	var ic := BieuTuongNhom.new(ThanhTuu.group(id), done, 28.0)
	ic.name = "BieuTuong"
	var icc := CenterContainer.new()
	icc.add_child(ic)
	row.add_child(icc)
	var inner := w - 16.0 - 28.0 - 6.0 - 58.0 - 6.0
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 1)
	mid.custom_minimum_size = Vector2(inner, 0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mid)
	var nm := ManChung.wrap_label(ThanhTuu.title(id), 10, UiKit.MUC, inner, true)
	nm.name = "Ten"
	mid.add_child(nm)
	var ds := ManChung.wrap_label(ThanhTuu.desc(id), 8, UiKit.CHU_MO_TA, inner)
	ds.name = "DieuKien"
	mid.add_child(ds)
	var pr := ThanhTuu.progress(p, id)
	mid.add_child(_bar(int(pr[0]), int(pr[1]), inner))
	if claimed:
		var lo := ManChung.wrap_label(ThanhTuu.flavour(id), 8, UiKit.CHU_LAN, inner)
		lo.name = "Loi"
		mid.add_child(lo)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 2)
	right.custom_minimum_size = Vector2(58, 0)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(right)
	var gem := HBoxContainer.new()
	gem.alignment = BoxContainer.ALIGNMENT_CENTER
	gem.add_theme_constant_override("separation", 2)
	var gi := UiKit.cell(TIEN, 1)
	if gi != null:
		var gc := CenterContainer.new()
		gc.add_child(UiKit.icon_rect(gi, Vector2(12, 12)))
		gem.add_child(gc)
	var gl := UiKit.label("+%d" % ThanhTuu.gems(id), 10, UiKit.CHAM if not claimed else UiKit.CHU_LAN, true)
	gl.name = "Ngoc"
	gem.add_child(gl)
	right.add_child(gem)
	if done and not claimed:
		var b := UiKit.button(UiKit.tr_or("ui.thanh_tuu.nhan", "Nhận"), Vector2(56, 30))
		b.name = "NutNhan_" + id
		b.tooltip_text = UiKit.trf("ui.thanh_tuu.nhan_tt", "Nhận %s", [ThanhTuu.title(id)])
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(_on_claim.bind(id))
		right.add_child(b)
	elif claimed:
		var seal := UiKit.label(UiKit.tr_or("ui.thanh_tuu.da_nhan", "Đã nhận"), 8, UiKit.SON, true)
		seal.name = "DaNhan"
		seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		right.add_child(seal)
	return card


## Thanh tiến độ: lòng tối, ruột nghệ theo tỉ lệ, số "hiện có/cần" bên phải.
func _bar(cur: int, need: int, w: float) -> Control:
	var row := HBoxContainer.new()
	row.name = "TienDo"
	row.add_theme_constant_override("separation", 4)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(maxf(40.0, w - 64.0), 8)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := ColorRect.new()
	bg.color = UiKit.C_DONG_TOI
	bg.size = holder.custom_minimum_size
	holder.add_child(bg)
	var fill := ColorRect.new()
	fill.color = UiKit.NGHE if cur < need else UiKit.LUC
	fill.position = Vector2(1, 1)
	fill.size = Vector2(maxf(0.0, (holder.custom_minimum_size.x - 2.0) * clampf(float(cur) / float(maxi(1, need)), 0.0, 1.0)), 6)
	holder.add_child(fill)
	row.add_child(holder)
	var num := UiKit.label("%s/%s" % [_n(cur), _n(need)], 8, UiKit.CHU_CHAN, true)
	num.name = "So"
	row.add_child(num)
	return row


static func _n(v: int) -> String:
	var s := str(v)
	if v < 1000:
		return s
	var sep := "." if TranslationServer.get_locale().begins_with("vi") else ","
	var out := ""
	while s.length() > 3:
		out = sep + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func _on_claim(id: String) -> void:
	var n := ThanhTuu.claim(Profile.data(), id)
	if n <= 0:
		return
	Profile.save()
	UiKit.ui_sound(self, "sfx_trong_danh")
	ManChung.show_toast(_toast, UiKit.trf("ui.thanh_tuu.da_nhan_ngoc", "%s: +%d Ngọc Trai", [ThanhTuu.title(id), n]))
	_refresh.call_deferred()


func toast_text() -> String:
	return ManChung.toast_text(_toast)


func _process(delta: float) -> void:
	ManChung.tick_toast(_toast, delta)
