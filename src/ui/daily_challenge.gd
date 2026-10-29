class_name DailyChallenge
extends Control
## Thử thách ngày (docs/05 §4.12, 02 §9, 04 §2.2; luật ThuThach src/meta/thu_thach.gd). Story 007.
## Trên: quay lại, tiêu đề, chip tiền. Thẻ giấy: ngày (Lich.hien_thi), lời mở, chương của ngày, 2 luật biến đổi (biểu tượng nhóm + tên +
## mô tả), vũ khí (Chỉ Rìu: vũ khí ép, không chọn; còn lại: hàng vũ khí đã mở để chọn), dòng "Không có Hồi sinh?", thưởng (thắng lần đầu
## hôm nay 300 vỏ sò + 10 Ngọc; tới phòng 10: 100 vỏ sò), trạng thái "Đã nhận hôm nay" (+ lời). Nút **VÀO** → `start_requested(vũ khí)`
## (main.gd dựng tiêu đề bằng ThuThach.header_patch). Có lượt dở → VÀO tắt, dòng nhắc (lượt mới sẽ ghi đè bản lưu).
##
## Ví dụ (main.gd):
##   var d := DailyChallenge.new(); d.ngay = Lich.hom_nay(); d.start_requested.connect(func(w): ...); add_child(d)

signal back_requested
signal start_requested(weapon: String)

const VK := "res://assets/ui/bieu_tuong_vu_khi.png"

var safe_top: float = 0.0
var ngay: String = ""
var weapon: String = "lao_dong"
var has_saved_run: bool = false

var _chip: PanelContainer
var _weapons: Dictionary = {}           # id → Button
var _go: Button
var _toast: Label


func _ready() -> void:
	name = "ThuThachNgay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	if ngay == "":
		ngay = Lich.hom_nay()
	var p := Profile.data()
	weapon = ThuThach.weapon_for(p, ngay, weapon)
	ManChung.background(self)
	ManChung.back_button(self, safe_top, func() -> void: back_requested.emit())
	ManChung.title(self, UiKit.tr_or("ui.lang.thu_thach", "Thử thách"), safe_top)
	_chip = ManChung.money_chip(self, safe_top)
	ManChung.set_money(_chip, p)
	var sc := ManChung.scroll(self, safe_top)
	var w := sc.size.x - 6.0
	var card := ManChung.card(UiKit.Frame.VANG, Vector4(10, 8, 10, 8))
	card.name = "TheThuThach"
	card.custom_minimum_size = Vector2(w, 0)
	sc.add_child(card)
	var inner := w - 20.0
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var day := UiKit.label(Lich.hien_thi(ngay), 12, UiKit.MUC, true)
	day.name = "Ngay"
	day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(day)
	var intro := ManChung.wrap_label(UiKit.tr_or("thu_thach.loi_mo", ""), 8, UiKit.CHU_LAN, inner)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(intro)
	var ch := ThuThach.chapter_for(p, ngay)
	var chl := UiKit.label("%s · %s" % [UiKit.trf("ui.chuong.so", "Chương %d", [ch]), ChapterSelect.chapter_name(ch)], 10, UiKit.CHAM, true)
	chl.name = "Chuong"
	chl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chl.custom_minimum_size = Vector2(inner, 0)
	box.add_child(chl)
	box.add_child(_sep(inner))
	var rules_head := UiKit.label(UiKit.tr_or("ui.thu_thach.luat", "Luật hôm nay"), 8, UiKit.CHU_CHAN, true)
	box.add_child(rules_head)
	for id in ThuThach.rules_for(ngay):
		box.add_child(_rule_row(id, inner))
	box.add_child(_sep(inner))
	box.add_child(_weapon_row(inner))
	var no_rev := ManChung.wrap_label(UiKit.tr_or("ui.thu_thach.khong_hoi_sinh", "Không có Hồi sinh? (Long Mạch Hộ Mệnh vẫn có tác dụng)"),
		8, UiKit.SON, inner)
	no_rev.name = "KhongHoiSinh"
	box.add_child(no_rev)
	box.add_child(_sep(inner))
	var th := UiKit.label(UiKit.tr_or("ui.thu_thach.thuong", "Thưởng (một lần mỗi ngày)"), 8, UiKit.CHU_CHAN, true)
	box.add_child(th)
	var won := ThuThach.won_today(p, ngay)
	var mile := ThuThach.milestone_today(p, ngay)
	var r1 := ManChung.wrap_label(UiKit.tr_or("ui.thu_thach.thuong_thang", "Thắng: 300 vỏ sò + 10 Ngọc Trai"), 10,
		UiKit.CHU_LAN if won else UiKit.MUC, inner, not won)
	r1.name = "ThuongThang"
	box.add_child(r1)
	var r2 := ManChung.wrap_label(UiKit.tr_or("ui.thu_thach.thuong_phong10", "Tới phòng 10: 100 vỏ sò"), 10,
		UiKit.CHU_LAN if mile else UiKit.MUC, inner, not mile)
	r2.name = "ThuongPhong10"
	box.add_child(r2)
	if won:
		var done := UiKit.label(UiKit.tr_or("ui.thu_thach.da_nhan", "Đã nhận hôm nay"), 12, UiKit.SON, true)
		done.name = "DaNhanHomNay"
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(done)
		var lx := ManChung.wrap_label(UiKit.tr_or("thu_thach.loi_xong", ""), 8, UiKit.CHU_LAN, inner)
		lx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(lx)
	if has_saved_run:
		var warn := ManChung.wrap_label(UiKit.tr_or("ui.lang.con_luot_do", "Còn lượt dở: Tiếp tục hoặc Bỏ lượt trước"), 8, UiKit.SON, inner, true)
		warn.name = "ConLuotDo"
		warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(warn)
	_go = UiKit.button(UiKit.tr_or("ui.chon_chuong.vao", "VÀO"), Vector2(140, 40))
	_go.name = "NutVao"
	_go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_go.disabled = has_saved_run
	_go.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		start_requested.emit(weapon))
	box.add_child(_go)
	ManChung.drag_through(sc)
	_toast = ManChung.toast(self)
	_sync_weapons()


func _sep(w: float) -> Control:
	var c := ColorRect.new()
	c.color = Color(UiKit.MUC, 0.25)
	c.custom_minimum_size = Vector2(w, 1)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _rule_row(id: String, w: float) -> Control:
	var row := HBoxContainer.new()
	row.name = "Luat_" + id
	row.add_theme_constant_override("separation", 6)
	var ic := BieuTuongNhom.new(_rule_icon(id), true, 24.0)
	var icc := CenterContainer.new()
	icc.add_child(ic)
	row.add_child(icc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(ManChung.wrap_label(ThuThach.rule_name(id), 10, UiKit.MUC, w - 30.0, true))
	col.add_child(ManChung.wrap_label(ThuThach.rule_desc(id, ngay), 8, UiKit.CHU_MO_TA, w - 30.0))
	return row


static func _rule_icon(id: String) -> String:
	return {"dan_nhanh": "hoa_rong", "chi_riu": "trum", "mot_hanh": "ky_nang", "tinh_anh": "quai", "khong_hoi": "ac_mong",
		"rong_gian": "hoa_rong", "bay_dong": "quai", "khoi_dau": "truyen", "mau_mong": "trum", "no_chet": "quai"}.get(id, "thu_thach")


func _weapon_row(w: float) -> Control:
	var box := VBoxContainer.new()
	box.name = "VuKhi"
	box.add_theme_constant_override("separation", 2)
	var forced := ThuThach.weapon_forced(ngay)
	var head := UiKit.label(UiKit.tr_or("ui.thu_thach.vu_khi_ep", "Vũ khí theo luật") if forced
		else UiKit.tr_or("ui.thu_thach.vu_khi", "Vũ khí"), 8, UiKit.CHU_CHAN, true)
	box.add_child(head)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	box.add_child(row)
	var p := Profile.data()
	for i in Unlocks.WEAPONS.size():
		var id := Unlocks.WEAPONS[i]
		if Unlocks.weapon_level(p, id) <= 0 or (forced and id != weapon):
			continue
		var b := ManChung.flat(Button.new())
		b.name = "VuKhi_" + id
		b.tooltip_text = ChapterSelect.weapon_name(id)
		b.custom_minimum_size = Vector2(40, 40)
		var ic := UiKit.cell(VK, i)
		if ic != null:
			var r := UiKit.icon_rect(ic, Vector2(36, 36))
			r.position = Vector2(2, 2)
			b.add_child(r)
		b.disabled = forced
		b.pressed.connect(func() -> void:
			UiKit.ui_sound(self)
			weapon = id
			_sync_weapons())
		row.add_child(b)
		_weapons[id] = b
	var nm := UiKit.label("", 8, UiKit.MUC, true)
	nm.name = "TenVuKhi"
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(nm)
	return box


func _sync_weapons() -> void:
	for id: String in _weapons:
		(_weapons[id] as Button).modulate = Color(1, 1, 1, 1.0 if id == weapon else 0.45)
	var nm := find_child("TenVuKhi", true, false) as Label
	if nm != null:
		nm.text = ChapterSelect.weapon_name(weapon)


func toast_text() -> String:
	return ManChung.toast_text(_toast)


## `kiem thu_thach_chon`: "<ngày>:chuong=<n>,vu_khi=<id>".
func choice_text() -> String:
	return "%s:chuong=%d,vu_khi=%s" % [ngay, ThuThach.chapter_for(Profile.data(), ngay), weapon]


func _process(delta: float) -> void:
	ManChung.tick_toast(_toast, delta)
