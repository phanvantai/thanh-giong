class_name DailyChest
extends Control
## Rương ngày (docs/05 §4.12, 04 §7.1; luật RuongNgay src/meta/ruong_ngay.gd). Story 007.
## Trên: quay lại, tiêu đề, chip tiền. Giữa: thứ + ngày, rương đồng (vẽ nét khắc: thân đồng, nắp vòm, hoa văn mặt trời / vòng tròn tiếp
## tuyến Đông Sơn; mở: nắp bật, ánh nghệ), lời của thứ (ruong.loi.<thứ>), nội dung hôm nay hiện **trước** khi mở (không ngẫu nhiên).
## Nút: "Mở (xem quảng cáo)" (Monetization.ads `ruong_ngay`) hoặc "Mở" (Ấn Thủy Phủ hoặc quảng cáo không khả dụng — 04 §7.1 mở miễn
## phí). Đã mở hôm nay: rương mở, "Đã mở hôm nay — mai quay lại". Quảng cáo trả thưởng → RuongNgay.open + lưu + tiếng nhận thưởng.
##
## Ví dụ (main.gd):
##   var c := DailyChest.new(); c.ngay = Lich.hom_nay(); c.back_requested.connect(...); add_child(c)

signal back_requested

var safe_top: float = 0.0
var ngay: String = ""
## AdsProvider (test thay); null = `/root/Monetization.ads`.
var ads: Object = null

var _chip: PanelContainer
var _chest: _Ruong
var _open_btn: Button
var _status: Label
var _toast: Label
var _waiting_ad: bool = false


func _ready() -> void:
	name = "RuongNgay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	if ngay == "":
		ngay = Lich.hom_nay()
	if ads == null and is_inside_tree():
		var m := get_node_or_null("/root/Monetization")
		if m != null:
			ads = m.get("ads") as Object
	var vp := UiKit.view_size(self)
	ManChung.background(self)
	ManChung.back_button(self, safe_top, func() -> void: back_requested.emit())
	ManChung.title(self, UiKit.tr_or("ui.lang.ruong", "Rương ngày"), safe_top)
	_chip = ManChung.money_chip(self, safe_top)
	var w := minf(vp.x - 16.0, 258.0)
	var card := ManChung.card(UiKit.Frame.VANG, Vector4(10, 8, 10, 10))
	card.name = "TheRuong"
	card.custom_minimum_size = Vector2(w, 0)
	add_child(card)
	var inner := w - 20.0
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var day := UiKit.label("%s · %s" % [UiKit.tr_or("ui.ruong.thu." + Lich.thu(ngay), Lich.thu(ngay)), Lich.hien_thi(ngay)], 12, UiKit.MUC, true)
	day.name = "Ngay"
	day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(day)
	var cc := CenterContainer.new()
	_chest = _Ruong.new()
	_chest.name = "Ruong"
	cc.add_child(_chest)
	box.add_child(cc)
	var lo := ManChung.wrap_label(UiKit.tr_or("ruong.loi." + Lich.thu(ngay), ""), 8, UiKit.CHU_LAN, inner)
	lo.name = "Loi"
	lo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(lo)
	var head := UiKit.label(UiKit.tr_or("ui.ruong.hom_nay", "Trong rương hôm nay"), 8, UiKit.CHU_CHAN, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var lines := VBoxContainer.new()
	lines.name = "NoiDung"
	lines.add_theme_constant_override("separation", 0)
	for s in RuongNgay.lines(RuongNgay.contents(ngay)):
		var l := UiKit.label(s, 12, UiKit.MUC, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(inner, 0)
		lines.add_child(l)
	box.add_child(lines)
	_status = ManChung.wrap_label("", 10, UiKit.SON, inner, true)
	_status.name = "TrangThai"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_status)
	_open_btn = UiKit.button("", Vector2(inner, 40))
	_open_btn.name = "NutMo"
	_open_btn.pressed.connect(_on_open)
	box.add_child(_open_btn)
	card.reset_size()
	card.position = Vector2(roundf((vp.x - w) / 2.0), roundf(maxf(safe_top + ManChung.TOP_H + 8.0, (vp.y - card.size.y) / 2.0)))
	_toast = ManChung.toast(self)
	if ads != null and ads.has_signal("rewarded"):
		ads.connect("rewarded", _on_rewarded)
	_refresh()


func _exit_tree() -> void:
	if ads != null and is_instance_valid(ads) and ads.has_signal("rewarded") and ads.is_connected("rewarded", _on_rewarded):
		ads.disconnect("rewarded", _on_rewarded)


## Mở bằng quảng cáo khi có quảng cáo và chưa có Ấn Thủy Phủ; còn lại mở thẳng (04 §7.1).
func needs_ad() -> bool:
	if CuaHang.owns_an_thuy_phu(Profile.data()):
		return false
	return ads != null and ads.has_method("is_available") and bool(ads.call("is_available", "ruong_ngay"))


func _refresh() -> void:
	var p := Profile.data()
	ManChung.set_money(_chip, p)
	var opened := RuongNgay.opened_today(p, ngay)
	_chest.opened = opened
	_chest.queue_redraw()
	_open_btn.visible = not opened
	_status.text = UiKit.tr_or("ui.ruong.da_mo", "Đã mở hôm nay — mai quay lại") if opened else ""
	_status.visible = opened
	if not opened:
		_open_btn.text = UiKit.tr_or("ui.ruong.mo_qc", "Mở (xem quảng cáo)") if needs_ad() else UiKit.tr_or("ui.ruong.mo", "Mở")
		_open_btn.tooltip_text = UiKit.tr_or("ui.ruong.mo", "Mở")
		_open_btn.disabled = _waiting_ad


func _on_open() -> void:
	UiKit.ui_sound(self)
	if RuongNgay.opened_today(Profile.data(), ngay) or _waiting_ad:
		return
	if needs_ad():
		_waiting_ad = true
		_refresh()
		ads.call("show_rewarded", "ruong_ngay")
		return
	_grant()


func _on_rewarded(placement: String, ok: bool) -> void:
	if placement != "ruong_ngay" or not _waiting_ad:
		return
	_waiting_ad = false
	if ok:
		_grant()
	else:
		_refresh()


func _grant() -> void:
	var got := RuongNgay.open(Profile.data(), ngay)
	if got.is_empty():
		_refresh()
		return
	Profile.save()
	UiKit.ui_sound(self, "sfx_trong_danh")
	ManChung.show_toast(_toast, UiKit.trf("ui.ruong.da_nhan", "Đã nhận: %s", [", ".join(RuongNgay.lines(got))]))
	_chest.flash = 1.0
	_refresh()


func toast_text() -> String:
	return ManChung.toast_text(_toast)


func _process(delta: float) -> void:
	ManChung.tick_toast(_toast, delta)
	if _chest != null and _chest.flash > 0.0:
		_chest.flash = maxf(0.0, _chest.flash - delta * (4.0 if Profile.reduced_motion() else 1.2))
		_chest.queue_redraw()


## Rương đồng Đông Sơn vẽ nét khắc (06 §5 `ui/ruong_dong.png` chưa vẽ: đóng / mở / sáng).
class _Ruong extends Control:
	var opened: bool = false
	var flash: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(112, 92)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ink := UiKit.MUC
		var bronze := UiKit.THO
		var bright := UiKit.NHU
		var w := 96.0
		var x0 := (size.x - w) / 2.0
		var body := Rect2(x0, 42, w, 44)
		if opened:
			# Ánh nghệ trong lòng rương.
			var glow := Color(UiKit.NGHE, 0.35 + 0.5 * flash)
			draw_colored_polygon(PackedVector2Array([Vector2(x0 + 8, 44), Vector2(x0 + w - 8, 44), Vector2(x0 + w + 6, 6),
				Vector2(x0 - 6, 6)]), Color(glow, glow.a * 0.5))
		draw_rect(body, bronze)
		draw_rect(Rect2(body.position + Vector2(0, 30), Vector2(w, 14)), Color(UiKit.CHU_CHAN, 0.55))
		draw_rect(body, ink, false, 2.5)
		# Băng hoa văn: vòng tròn tiếp tuyến (Đông Sơn) + mặt trời ở khóa.
		for i in 6:
			var c := Vector2(x0 + 10.0 + float(i) * 15.2, body.position.y + 9.0)
			draw_arc(c, 5.0, 0.0, TAU, 14, ink, 1.2, true)
			draw_circle(c, 1.4, ink)
		draw_line(Vector2(x0, body.position.y + 17), Vector2(x0 + w, body.position.y + 17), ink, 1.5)
		var lock := Vector2(x0 + w / 2.0, body.position.y + 28)
		draw_circle(lock, 7.0, bright)
		for i in 8:
			var a := TAU * float(i) / 8.0
			draw_line(lock + Vector2(cos(a), sin(a)) * 3.0, lock + Vector2(cos(a), sin(a)) * 6.5, ink, 1.0)
		draw_arc(lock, 7.0, 0.0, TAU, 16, ink, 1.5, true)
		if opened:
			# Nắp bật ngửa ra sau.
			var lid := PackedVector2Array([Vector2(x0 + 4, 40), Vector2(x0 + w - 4, 40), Vector2(x0 + w - 12, 14), Vector2(x0 + 12, 14)])
			draw_colored_polygon(lid, Color(bronze, 0.95))
			draw_polyline(lid + PackedVector2Array([lid[0]]), ink, 2.0, true)
			for i in 3:
				var y := 20.0 + float(i) * 6.0
				draw_line(Vector2(x0 + 14 + i * 2, y), Vector2(x0 + w - 14 - i * 2, y), Color(ink, 0.6), 1.0)
			for i in 5:
				var sp := Vector2(x0 + 18.0 + float(i) * 15.0, 30.0 - float(i % 2) * 6.0)
				draw_circle(sp, 3.0 + flash * 2.0, UiKit.NHU_SANG)
		else:
			var lid := PackedVector2Array()
			for i in 13:
				var a := PI + PI * float(i) / 12.0
				lid.append(Vector2(x0 + w / 2.0 + cos(a) * w / 2.0, 42.0 + sin(a) * 22.0))
			draw_colored_polygon(lid, bronze)
			draw_polyline(lid, ink, 2.5, true)
			draw_line(Vector2(x0, 42), Vector2(x0 + w, 42), ink, 2.5)
			for i in 14:
				var a := PI + PI * (float(i) + 0.5) / 14.0
				var c := Vector2(x0 + w / 2.0, 42.0)
				draw_line(c + Vector2(cos(a), sin(a)) * 8.0, c + Vector2(cos(a), sin(a)) * 18.0, Color(ink, 0.7), 1.2)
			draw_circle(Vector2(x0 + w / 2.0, 42.0), 6.0, bright)
			draw_arc(Vector2(x0 + w / 2.0, 42.0), 6.0, PI, TAU, 10, ink, 1.5, true)
