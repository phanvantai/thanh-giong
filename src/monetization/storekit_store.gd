class_name StoreKitStore
extends Node
## StoreProvider THẬT cho iOS (1.0.1, story 008; docs/07 §11, §14) — StoreKit 2 qua plugin godot-sdk-integrations/godot-storekit2 (lớp
## `GodotStoreKit2`, ClassDB). Cùng giao diện với PlayBillingStore (kể cả `tu_cap`, `price_text`, `purchase_pending`, `ly_do_cuoi`).
## **KHOẢNG TRỐNG (07 §14.2):** plugin chưa có bản dựng cho Godot 4.7.x (bản v0.2 mới nhất dựng tới 4.6.2; plugin iOS biên dịch theo header
## của đúng bản engine) → bản iOS 1.0.1 hiện KHÔNG có lớp này → `KiemTien` chọn store tắt (Cửa hàng "Sắp có"), quảng cáo vẫn chạy.
## Khi có bản dựng 4.7.2 (scripts/make_release.sh của plugin, header 4.7.2) bỏ vào ios/plugins/ là provider này tự bật; chưa chạy thử trên
## iPhone thật (test: singleton giả trong tests/test_kiem_tien_that.gd).
##
## Máy trạng thái (TransactionState của plugin): PURCHASED → cấp (không tiêu hao: nếu chưa có) → purchase_finished(id, true);
## PENDING / DEFERRED (Hỏi mua — Ask to Buy) → purchase_pending(id); CANCELED → false "huy"; FAILED → false "loi"; RESTORED → cấp lại;
## REFUNDED → bỏ quyền không tiêu hao khỏi bộ đệm (ngọc đã cấp không thu lại). Plugin không trả mã giao dịch → không chống cấp trùng theo
## giao dịch được như Play (07 §14.2); StoreKit 2 chỉ báo lại giao dịch chưa `finish` — plugin finish ngay sau khi báo.
## Khôi phục: `sync()` (Apple có thể hỏi đăng nhập — chỉ gọi khi người chơi bấm) → hỏi lại `is_purchased` của sản phẩm không tiêu hao.

signal products_ready(list: Array)
signal purchase_finished(id: String, ok: bool)
signal restored(ids: Array)
signal purchase_pending(id: String)
signal trang_thai_doi

const LOP := "GodotStoreKit2"
enum TS { FAILED, REFUNDED, PENDING, DEFERRED, PURCHASED, RESTORED, EXPIRED, CANCELED }

var enabled: bool = true
var tu_cap: bool = true
var cau_hinh: CauHinhKiemTien = null
var plugin: Object = null
var profile_override: Variant = null
var save_profile: bool = true
var ly_do_cuoi: String = ""

var _gia: Dictionary = {}
var _tien_te: String = ""
var _dang_mua: String = ""
var _khoi_phuc_cho: Dictionary = {}     # id không tiêu hao đang chờ product_info sau sync → true
var _khoi_phuc_co: Array = []
var _da_noi: bool = false


static func tu_engine() -> Object:
	return ClassDB.instantiate(LOP) as Object if ClassDB.class_exists(LOP) else null


func _cfg() -> CauHinhKiemTien:
	if cau_hinh == null:
		cau_hinh = CauHinhKiemTien.tu_dict({})
	return cau_hinh


func _profile() -> Dictionary:
	return profile_override if profile_override is Dictionary else Profile.data()


func _luu() -> void:
	if save_profile and profile_override == null:
		Profile.save()


func _san_pham() -> PackedStringArray:
	return _cfg().san_pham if not _cfg().san_pham.is_empty() else CuaHang.ids()


func khoi_dong() -> void:
	if plugin == null or not enabled:
		return
	if not _da_noi:
		_da_noi = true
		for pair: Array in [["transaction_state_changed", _on_transaction], ["product_info_received", _on_info],
				["synchronized", _on_synced]]:
			if plugin.has_signal(str(pair[0])) and not plugin.is_connected(str(pair[0]), pair[1] as Callable):
				plugin.connect(str(pair[0]), pair[1] as Callable)
	query_products(_san_pham())


func is_available() -> bool:
	return enabled and plugin != null


func co_san_pham(id: String) -> bool:
	return _gia.has(id)


func price_text(id: String) -> String:
	return str(_gia.get(id, ""))


func query_products(ids: Array) -> void:
	if plugin == null:
		return
	for v: Variant in ids:
		plugin.call("request_product_info", _cfg().ma_san_pham(str(v), "ios"))


func _on_info(info: Dictionary) -> void:
	if str(info.get("error", "")) != "":
		return
	var id := _cfg().ma_noi_bo(str(info.get("product_id", "")), "ios")
	if id == "":
		return
	var gia := str(info.get("localized_price", ""))
	if gia != "":
		_gia[id] = gia
	if _tien_te == "":
		_tien_te = str(info.get("currency_code", ""))
	var mua := bool(info.get("is_purchased", false))
	if not CuaHang.is_consumable(id) and mua and not owns(id):
		CuaHang.grant(_profile(), id)       # quyền hiện hành của Apple (không cần đăng nhập) — máy mới / cài lại
		_luu()
	if _khoi_phuc_cho.has(id):
		_khoi_phuc_cho.erase(id)
		if mua:
			_khoi_phuc_co.append(id)
		if _khoi_phuc_cho.is_empty():
			restored.emit(_khoi_phuc_co.duplicate())
			_khoi_phuc_co.clear()
	products_ready.emit([{"id": id, "price_text": gia}])
	trang_thai_doi.emit()


func owns(id: String) -> bool:
	return CuaHang.owns(_profile(), id)


func storefront_country() -> String:
	return "VN" if _tien_te == "VND" else ""


func is_pending() -> bool:
	return _dang_mua != ""


func purchase(id: String) -> void:
	if not is_available() or _dang_mua != "" or not CuaHang.PRODUCTS.has(id):
		ly_do_cuoi = "loi"
		purchase_finished.emit(id, false)
		return
	if not co_san_pham(id):
		ly_do_cuoi = "chua_san_sang"
		purchase_finished.emit(id, false)
		return
	_dang_mua = id
	plugin.call("purchase_product", _cfg().ma_san_pham(id, "ios"), 1)


func _xong(id: String, ok: bool, ly_do: String = "") -> void:
	if id == "" or _dang_mua != id:
		return
	_dang_mua = ""
	ly_do_cuoi = ly_do
	purchase_finished.emit(id, ok)


func _on_transaction(t: Dictionary) -> void:
	if str(t.get("error", "")) != "":
		_xong(_dang_mua, false, "loi")
		return
	var id := _cfg().ma_noi_bo(str(t.get("product_id", "")), "ios")
	if id == "":
		return
	match int(t.get("transaction_state", TS.FAILED)):
		TS.PURCHASED, TS.RESTORED:
			if CuaHang.is_consumable(id) or not owns(id):
				CuaHang.grant(_profile(), id)
				_luu()
			_xong(id, true)
		TS.PENDING, TS.DEFERRED:
			if _dang_mua == id:
				_dang_mua = ""
				ly_do_cuoi = "cho"
				purchase_pending.emit(id)
		TS.CANCELED:
			_xong(id, false, "huy")
		TS.REFUNDED:
			if not CuaHang.is_consumable(id):
				(_profile().get("quyen_mua", []) as Array).erase(id)
				_luu()
			_xong(id, false, "loi")
		_:
			_xong(id, false, "loi")


func restore() -> void:
	if not is_available():
		restored.emit([])
		return
	plugin.call("sync")


func _on_synced(err: String = "") -> void:
	if err != "":
		ly_do_cuoi = "loi"
		restored.emit([])
		return
	_khoi_phuc_cho.clear()
	_khoi_phuc_co.clear()
	for id in _san_pham():
		if not CuaHang.is_consumable(id):
			_khoi_phuc_cho[id] = true
	if _khoi_phuc_cho.is_empty():
		restored.emit([])
		return
	for id: String in _khoi_phuc_cho.keys():
		plugin.call("request_product_info", _cfg().ma_san_pham(id, "ios"))
