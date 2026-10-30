class_name StubStoreProvider
extends Node
## StoreProvider giả lập (docs/07 §11, 04 §7.2) — bản debug: `purchase(id)` hiện hộp "Giả lập mua: Đồng ý / Hủy" (không có thanh toán
## thật, không trừ tiền); Đồng ý → `purchase_finished(id, true)`, Hủy → false. Quyền không tiêu hao của "store" giả là bộ đệm hồ sơ
## `quyen_mua` (người gọi cấp qua CuaHang.grant). `restore()` trả các quyền đó. Bản release 1.0 (KiemTien): `enabled = false` →
## Cửa hàng ghi "Sắp có". `storefront_country()` = "" (không biết) → không ẩn Cửa hàng theo luật VN (04 §7.2 `iap_tat_o_vn`).
##
## Ví dụ:
##   store.purchase_finished.connect(func(id, ok): if ok: CuaHang.grant(Profile.data(), id)); store.purchase("llq_ngoc_120")

signal products_ready(list: Array)
signal purchase_finished(id: String, ok: bool)
signal restored(ids: Array)

var enabled: bool = KiemTien.gia_lap()   # một chỗ quyết định: src/monetization/kiem_tien.gd (release 1.0: false)
## Test: trả lời hộp ngay ("" = hỏi người chơi; "dong_y" | "huy").
var auto_answer: String = ""
var profile_override: Variant = null

var _pending: String = ""
var _box: CanvasLayer


func _profile() -> Dictionary:
	return profile_override if profile_override is Dictionary else Profile.data()


## Bật thật: `enabled` VÀ bản debug (KiemTien.gia_lap) — bản phát hành không bao giờ hiện hộp mua giả lập.
func is_available() -> bool:
	return enabled and KiemTien.gia_lap()


func query_products(ids: Array) -> void:
	var out: Array = []
	for v: Variant in ids:
		var id := str(v)
		if CuaHang.PRODUCTS.has(id):
			out.append({"id": id, "price_text": CuaHang.price_text(id)})
	products_ready.emit(out)


func owns(id: String) -> bool:
	return CuaHang.owns(_profile(), id)


func storefront_country() -> String:
	return ""


func is_pending() -> bool:
	return _pending != ""


func purchase(id: String) -> void:
	if not is_available() or _pending != "" or not CuaHang.PRODUCTS.has(id):
		purchase_finished.emit(id, false)
		return
	_pending = id
	if auto_answer != "" or not is_inside_tree():
		answer(auto_answer == "dong_y")
		return
	_open_box(id)


## Trả lời hộp giả lập (nút Đồng ý / Hủy; test gọi thẳng).
func answer(ok: bool) -> void:
	if _pending == "":
		return
	var id := _pending
	_pending = ""
	_close_box()
	purchase_finished.emit(id, ok)


func restore() -> void:
	var out: Array = []
	if not is_available():
		restored.emit(out)
		return
	for v: Variant in _profile().get("quyen_mua", []):
		out.append(str(v))
	restored.emit(out)


func _open_box(id: String) -> void:
	_box = CanvasLayer.new()
	_box.name = "HopMuaGia"
	_box.layer = 60
	add_child(_box)
	var dim := ColorRect.new()
	dim.color = Color(UiKit.MUC, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.theme = UiKit.theme()
	dim.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.frame_style(UiKit.Frame.DONG))
	cc.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	p.add_child(box)
	var t := UiKit.label(UiKit.tr_or("ui.cua_hang.gia_lap_mua", "Giả lập mua"), 16, UiKit.MUC, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var name_l := UiKit.label("%s · %s" % [UiKit.tr_or("ui.cua_hang.sp.%s.ten" % id, id), CuaHang.price_text(id)], 10, UiKit.MUC, true)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_l)
	var note := UiKit.label(UiKit.tr_or("ui.cua_hang.gia_lap_ghi_chu", "Bản thử: không trừ tiền thật"), 8, UiKit.SON)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var yes := UiKit.button(UiKit.tr_or("ui.cua_hang.dong_y", "Đồng ý"), Vector2(84, 36))
	yes.name = "NutDongY"
	yes.pressed.connect(answer.bind(true))
	row.add_child(yes)
	var no := UiKit.button(UiKit.tr_or("ui.cua_hang.huy", "Hủy"), Vector2(84, 36))
	no.name = "NutHuy"
	no.pressed.connect(answer.bind(false))
	row.add_child(no)


func _close_box() -> void:
	if _box != null and is_instance_valid(_box):
		_box.queue_free()
	_box = null
