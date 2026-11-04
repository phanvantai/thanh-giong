class_name Shop
extends Control
## Cửa hàng (docs/05 §4.12, 04 §7.2, 07 §11). Story 004: chạy với StubStoreProvider (`Monetization.store`) — dải đỏ "Bản thử" nói rõ là
## mua giả lập, không thanh toán thật; mua thật (Play Billing / StoreKit) là story 008.
## Trên: nút quay lại, tiêu đề, số Ngọc Trai. Thẻ **Ấn Thủy Phủ** (`llq_an_thuy_phu`): liệt kê nội dung, dòng "Không cộng chỉ số", nút
## giá / "Đã có". Hai gói ngọc (`llq_ngoc_120`, `llq_ngoc_650`). Dưới: **Khôi phục giao dịch**, liên kết Chính sách quyền riêng tư (mở
## KiemTien.PRIVACY_URL trong trình duyệt). Không có pop-up tự bật, không đếm ngược, không giá gạch (04 §7.2).
## Mua: `store.purchase(id)` → hộp "Giả lập mua: Đồng ý / Hủy" của Stub → `purchase_finished(id, ok)` → `CuaHang.grant` + `Profile.save()`
## (07 §11: cấp SAU tín hiệu thành công). Store không khả dụng (bản phát hành 1.0 — KiemTien) → chỉ "Sắp có" + dòng giải thích +
## liên kết chính sách (không nút mua, không Khôi phục).
## Store thật (1.0.1: PlayBillingStore / StoreKitStore, `tu_cap = true`): không dải "Bản thử"; giá là chuỗi đã định dạng của store
## (`store.price_text(id)`, "…" và khóa nút khi chưa có); provider tự cấp phần mua → Shop chỉ báo (không cấp lại); `purchase_pending` →
## "Đang chờ thanh toán"; thất bại báo theo `store.ly_do_cuoi` (hủy / lỗi / chưa sẵn sàng). 07 §14.
## Nút giá có tooltip = tên sản phẩm (kịch bản `nut 120 Ngọc Trai`, `nut Ấn Thủy Phủ`).
##
## Ví dụ (main.gd):
##   var s := Shop.new(); s.safe_top = _safe_top; s.back_requested.connect(...); add_child(s)

signal back_requested

const NEN := "res://assets/ui/man/man_nen.png"
const NUT_NHO := "res://assets/ui/nut_nho.png"
const TIEN := "res://assets/ui/tien.png"
const TOAST_S := 2.0

var safe_top: float = 0.0
## StoreProvider (test thay bằng StubStoreProvider riêng). null = `/root/Monetization.store`.
var store: Object = null

var _gems: Label
var _buy: Dictionary = {}                # id → Button
var _toast: Label
var _toast_left: float = 0.0


func _ready() -> void:
	name = "CuaHang"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	if store == null and is_inside_tree():
		var m := get_node_or_null("/root/Monetization")
		if m != null:
			store = m.get("store") as Object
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
	if available():
		_build_body(vp)
		if store.has_signal("purchase_finished"):
			store.connect("purchase_finished", _on_purchase_finished)
		if store.has_signal("restored"):
			store.connect("restored", _on_restored)
		for sig: String in ["products_ready", "trang_thai_doi"]:
			if store.has_signal(sig):
				store.connect(sig, _on_store_changed)
		if store.has_signal("purchase_pending"):
			store.connect("purchase_pending", _on_purchase_pending)
	else:
		var soon := UiKit.label(UiKit.tr_or("ui.chon_chuong.sap_co", "Sắp có"), 16, UiKit.GIAY, true)
		soon.name = "SapCo"
		soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		soon.position = Vector2(0, roundf(vp.y * 0.4))
		soon.size = Vector2(vp.x, 24)
		add_child(soon)
		# Bản phát hành 1.0 (KiemTien): không bán gì — chỉ "Sắp có", một dòng giải thích và liên kết chính sách quyền riêng tư.
		var co_qc := is_inside_tree() and get_node_or_null("/root/Monetization") != null \
			and get_node("/root/Monetization").get("ads") is AdMobAds   # 1.0.1: quảng cáo thật nhưng store của nền tảng chưa có
		var note := UiKit.label(UiKit.tr_or("ui.cua_hang.sap_co_ghi_chu_qc", "Mua trong game sắp có. Không bán gì trong bản này.") if co_qc
			else UiKit.tr_or("ui.cua_hang.sap_co_ghi_chu", "Bản này không có quảng cáo và không bán gì."), 10, UiKit.GIAY)
		note.name = "SapCoGhiChu"
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.position = Vector2(12, roundf(vp.y * 0.4) + 30.0)
		note.size = Vector2(vp.x - 24.0, 0)
		add_child(note)
		var pw := minf(vp.x - 32.0, 238.0)
		var pl := _privacy_link(pw)
		pl.position = Vector2(roundf((vp.x - pw) / 2.0), roundf(vp.y * 0.4) + 72.0)
		pl.size = Vector2(pw, 36)
		add_child(pl)
	_toast = UiKit.label("", 10, UiKit.TRANG, true)
	_toast.name = "DaiThongBao"
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.7)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	_toast.add_theme_stylebox_override("normal", sb)
	_toast.visible = false
	add_child(_toast)
	_refresh()


func _exit_tree() -> void:
	if store != null and is_instance_valid(store):
		if store.has_signal("purchase_finished") and store.is_connected("purchase_finished", _on_purchase_finished):
			store.disconnect("purchase_finished", _on_purchase_finished)
		if store.has_signal("restored") and store.is_connected("restored", _on_restored):
			store.disconnect("restored", _on_restored)
		for sig: String in ["products_ready", "trang_thai_doi"]:
			if store.has_signal(sig) and store.is_connected(sig, _on_store_changed):
				store.disconnect(sig, _on_store_changed)
		if store.has_signal("purchase_pending") and store.is_connected("purchase_pending", _on_purchase_pending):
			store.disconnect("purchase_pending", _on_purchase_pending)


func available() -> bool:
	return store != null and store.has_method("is_available") and bool(store.call("is_available"))


## Store giả lập (Stub) — dải "Bản thử". Store thật không có dải.
func la_gia_lap() -> bool:
	return store is StubStoreProvider


## Store tự cấp phần mua (provider thật) — Shop chỉ báo.
func _tu_cap() -> bool:
	if store == null or not ("tu_cap" in store):
		return false
	return bool(store.get("tu_cap"))


## Giá hiển thị: store thật → chuỗi của store ("" khi chưa có); Stub → giá tham khảo (CuaHang).
func gia(id: String) -> String:
	if store != null and store.has_method("price_text"):
		return str(store.call("price_text", id))
	return CuaHang.price_text(id)


static func product_name(id: String) -> String:
	# Tên ở chuoi.csv `ui.cua_hang.sp.<id>.ten` (tests/test_ngon_ngu.gd chốt đủ mọi id của CuaHang) — không giữ bản dự phòng chữ Việt.
	return UiKit.tr_or("ui.cua_hang.sp.%s.ten" % id, id)


# --- Dựng màn ---------------------------------------------------------------------------------------------------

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
		back_requested.emit())
	add_child(back)
	var t := UiKit.label(UiKit.tr_or("ui.lang.cua_hang", "Cửa hàng"), 16, UiKit.GIAY, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(40, safe_top + 8)
	t.size = Vector2(vp.x - 80.0, 24)
	add_child(t)
	var chip := PanelContainer.new()
	chip.name = "NgocChip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.MUC, 0.78)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 5
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	chip.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	var gi := UiKit.cell(TIEN, 1)
	if gi != null:
		var cc := CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.add_child(UiKit.icon_rect(gi, Vector2(14, 14)))
		row.add_child(cc)
	_gems = UiKit.label("0", 10, UiKit.GIAY, true)
	_gems.name = "NgocTrai"
	_gems.custom_minimum_size = Vector2(28, 0)
	_gems.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_gems)
	add_child(chip)
	chip.reset_size()
	chip.position = Vector2(vp.x - 4.0 - chip.size.x, safe_top + 10)


func _build_body(vp: Vector2) -> void:
	var w := vp.x - 16.0
	var col := VBoxContainer.new()
	col.name = "Cot"
	col.add_theme_constant_override("separation", 8)
	col.position = Vector2(8, safe_top + 44)
	col.custom_minimum_size = Vector2(w, 0)
	add_child(col)
	# Dải "Bản thử" (Stub): không thanh toán thật. Store thật: không có dải.
	var stub := PanelContainer.new()
	stub.visible = la_gia_lap()
	stub.name = "DaiBanThu"
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = UiKit.SON
	ssb.set_corner_radius_all(3)
	ssb.content_margin_left = 6
	ssb.content_margin_right = 6
	ssb.content_margin_top = 3
	ssb.content_margin_bottom = 3
	stub.add_theme_stylebox_override("panel", ssb)
	var sl := UiKit.label(UiKit.tr_or("ui.cua_hang.ban_thu", "BẢN THỬ — mua giả lập, không trừ tiền thật"), 8, UiKit.TRANG, true)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sl.custom_minimum_size = Vector2(w - 12.0, 0)
	stub.add_child(sl)
	col.add_child(stub)
	col.add_child(_seal_card(w))
	var packs := HBoxContainer.new()
	packs.name = "GoiNgoc"
	packs.add_theme_constant_override("separation", 8)
	for id: String in ["llq_ngoc_120", "llq_ngoc_650"]:
		packs.add_child(_gem_card(id, (w - 8.0) / 2.0))
	col.add_child(packs)
	var restore := UiKit.button(UiKit.tr_or("ui.cua_hang.khoi_phuc", "Khôi phục giao dịch"), Vector2(w, 36))
	restore.name = "NutKhoiPhuc"
	restore.pressed.connect(_on_restore)
	col.add_child(restore)
	col.add_child(_privacy_link(w))


## Liên kết "Chính sách quyền riêng tư" (mọi bản): mở trang của chủ dự án trong trình duyệt (KiemTien.PRIVACY_URL, story 008).
func _privacy_link(w: float) -> Button:
	var privacy := UiKit.button(UiKit.tr_or("ui.cua_hang.quyen_rieng_tu", "Chính sách quyền riêng tư"), Vector2(w, 36))
	privacy.name = "NutQuyenRiengTu"
	privacy.flat = true
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		privacy.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		privacy.add_theme_color_override(c, UiKit.NGHE_NHAT)
	privacy.add_theme_font_size_override("font_size", 10)
	privacy.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		KiemTien.mo_chinh_sach())
	return privacy


func _card_panel(variant: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiKit.frame_style(variant).duplicate() as StyleBox
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	return p


func _seal_card(w: float) -> Control:
	var id := CuaHang.AN_THUY_PHU
	var p := _card_panel(UiKit.Frame.VANG)
	p.name = "TheAnThuyPhu"
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	p.add_child(box)
	var t := UiKit.label(product_name(id), 12, UiKit.MUC, true)
	box.add_child(t)
	var inner := w - 20.0
	for key: Array in [["ui.cua_hang.atp.1", "• Nhận thưởng quảng cáo ngay, không cần xem"],
			["ui.cua_hang.atp.2", "• Không giới hạn 8 quảng cáo mỗi ngày"],
			["ui.cua_hang.atp.3", "• Trang phục Long Vương Giáp"],
			["ui.cua_hang.atp.4", "• 300 Ngọc Trai"]]:
		var l := UiKit.label(UiKit.tr_or(str(key[0]), str(key[1])), 8, UiKit.CHU_MO_TA)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(inner, 0)
		box.add_child(l)
	var no_stats := UiKit.label(UiKit.tr_or("ui.cua_hang.khong_chi_so", "Không cộng chỉ số"), 10, UiKit.SON, true)
	no_stats.name = "KhongCongChiSo"
	box.add_child(no_stats)
	var b := UiKit.button("", Vector2(inner, 36))
	b.name = "Mua_" + id
	b.tooltip_text = product_name(id)
	b.pressed.connect(_on_buy.bind(id))
	box.add_child(b)
	_buy[id] = b
	return p


func _gem_card(id: String, w: float) -> Control:
	var p := _card_panel(UiKit.Frame.DONG)
	p.name = "The_" + id
	p.custom_minimum_size = Vector2(w, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	p.add_child(box)
	var gi := UiKit.cell(TIEN, 1)
	if gi != null:
		var cc := CenterContainer.new()
		cc.add_child(UiKit.icon_rect(gi, Vector2(28, 28)))
		box.add_child(cc)
	var t := UiKit.label(product_name(id), 10, UiKit.MUC, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var b := UiKit.button("", Vector2(w - 20.0, 36))
	b.name = "Mua_" + id
	b.tooltip_text = product_name(id)
	b.pressed.connect(_on_buy.bind(id))
	box.add_child(b)
	_buy[id] = b
	return p


func _refresh() -> void:
	var d := Profile.data()
	_gems.text = str(int(d.get("ngoc_trai", 0)))
	for id: String in _buy:
		var b: Button = _buy[id]
		if not CuaHang.is_consumable(id) and CuaHang.owns(d, id):
			b.text = UiKit.tr_or("ui.cua_hang.da_co", "Đã có")
			b.disabled = true
		else:
			var g := gia(id)
			b.text = g if g != "" else "…"   # store thật chưa trả giá (đang kết nối / sản phẩm chưa tạo trên console)
			b.disabled = g == ""


# --- Mua, khôi phục ---------------------------------------------------------------------------------------------

func _on_buy(id: String) -> void:
	UiKit.ui_sound(self)
	if not available():
		return
	store.call("purchase", id)


func _on_purchase_finished(id: String, ok: bool) -> void:
	if not ok:
		var ly_do := str(store.get("ly_do_cuoi")) if store != null and "ly_do_cuoi" in store else "huy"
		match ly_do:
			"loi":
				show_toast(UiKit.tr_or("ui.cua_hang.loi", "Giao dịch không thành — không trừ tiền"))
			"chua_san_sang":
				show_toast(UiKit.tr_or("ui.cua_hang.chua_san_sang", "Cửa hàng chưa sẵn sàng — thử lại sau"))
			_:
				show_toast(UiKit.tr_or("ui.cua_hang.da_huy", "Đã hủy, không trừ gì"))
		_refresh()
		return
	var n := 0
	if _tu_cap():
		n = CuaHang.gems(id) if str(store.get("ly_do_cuoi")) != "da_co" else 0   # provider đã cấp (07 §14)
	else:
		n = CuaHang.grant(Profile.data(), id)
		Profile.save()
	UiKit.ui_sound(self, "sfx_trong_danh")
	if n > 0:
		show_toast(UiKit.trf("ui.cua_hang.da_nhan", "Đã nhận %d Ngọc Trai", [n]))
	_refresh()


func _on_store_changed(_a: Variant = null) -> void:
	_refresh()


func _on_purchase_pending(_id: String) -> void:
	show_toast(UiKit.tr_or("ui.cua_hang.dang_cho", "Đang chờ thanh toán — Ngọc Trai sẽ được cộng khi giao dịch xong"))
	_refresh()


func _on_restore() -> void:
	UiKit.ui_sound(self)
	if available():
		store.call("restore")


func _on_restored(ids: Array) -> void:
	var got := CuaHang.restore(Profile.data(), ids)
	if not got.is_empty():
		Profile.save()
	show_toast(UiKit.trf("ui.cua_hang.da_khoi_phuc", "Đã khôi phục %d giao dịch", [ids.size()]))
	_refresh()


func show_toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	var vp := UiKit.view_size(self)
	_toast.size = Vector2(vp.x - 40.0, 0)
	_toast.reset_size()
	_toast.size.x = vp.x - 40.0
	_toast.position = Vector2(20, roundf(vp.y * 0.82))
	_toast_left = TOAST_S


func toast_text() -> String:
	return _toast.text if _toast != null and _toast.visible else ""


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast.visible = false
