class_name StoreKitStore
extends Node
## StoreProvider THẬT cho iOS (1.0.1, story 008; docs/07 §11, §14) — StoreKit 2 qua plugin IOSInAppPurchase
## (hrk4649/godot_ios_plugin_iap v0.4.0, MIT; bản dựng theo header Godot 4.7.2, iOS 15, lấy từ dự án Mistmarch — đã mua thử sandbox trên
## iPhone 15). File: `ios/plugins/ios-in-app-purchase/`, bật bằng `plugins/IOSInAppPurchase=true` trong preset "iOS".
## Cùng giao diện với PlayBillingStore (kể cả `tu_cap`, `price_text`, `purchase_pending`, `ly_do_cuoi`).
##
## API plugin: singleton `IOSInAppPurchase`, `request(tên, Dictionary) -> int` (0 = đã gửi), trả lời qua tín hiệu
## `response(tên, Dictionary)` — PHÁT TỪ LUỒNG NỀN của Swift → nối CONNECT_DEFERRED (`noi_tre`, test tắt để chạy đồng bộ).
##   products {productIDs} → {result, products: [{id, displayPrice, json…}]}
##   purchase {productID}  → {result: success | revoked | pending | userCancelled | unverified | unknown | error, productID, json…}
##       plugin `finish()` giao dịch TRƯỚC khi báo → game cấp ngay; mỗi giao dịch cấp MỘT lần theo `transactionId` (trong `json`),
##       ghi chung danh sách `giao_dich_da_cap` với Play (phòng Transaction.updates / unfinished báo lại).
##   startUpdateTask → các giao dịch duyệt sau (Hỏi mua — Ask to Buy), hoàn tiền, mua ngoài app về sau cũng qua "purchase".
##   proceedUnfinishedTransactions → giao dịch chưa finish (app tắt giữa chừng) báo lại qua "purchase".
##   transactionCurrentEntitlements → {transactions: [{productID, revocationDate?…}]} — quyền không tiêu hao hiện hành (không cần đăng nhập).
##   appStoreSync → AppStore.sync() (Apple có thể hỏi đăng nhập — chỉ gọi khi người chơi bấm Khôi phục) → hỏi lại quyền hiện hành.

signal products_ready(list: Array)
signal purchase_finished(id: String, ok: bool)
signal restored(ids: Array)
signal purchase_pending(id: String)
signal trang_thai_doi

const SINGLETON := "IOSInAppPurchase"

var enabled: bool = true
var tu_cap: bool = true
var cau_hinh: CauHinhKiemTien = null
var plugin: Object = null
var profile_override: Variant = null
var save_profile: bool = true
var ly_do_cuoi: String = ""
## Nối `response` kiểu deferred (luồng nền → luồng chính). Test với plugin giả đặt false.
var noi_tre: bool = true

var _gia: Dictionary = {}
var _tien_te: String = ""
var _dang_mua: String = ""
var _dang_khoi_phuc: bool = false
var _da_noi: bool = false


static func tu_engine() -> Object:
	return Engine.get_singleton(SINGLETON) if Engine.has_singleton(SINGLETON) else null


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


func _gui(ten: String, du_lieu: Dictionary = {}) -> bool:
	return plugin != null and int(plugin.call("request", ten, du_lieu)) == 0


func khoi_dong() -> void:
	if plugin == null or not enabled:
		return
	if not _da_noi and plugin.has_signal("response"):
		_da_noi = true
		plugin.connect("response", _on_response, CONNECT_DEFERRED if noi_tre else 0)
	_gui("startUpdateTask")
	query_products(_san_pham())
	_gui("proceedUnfinishedTransactions")
	_gui("transactionCurrentEntitlements")    # máy mới / cài lại: trả quyền không tiêu hao mà không hỏi đăng nhập


func is_available() -> bool:
	return enabled and plugin != null


func co_san_pham(id: String) -> bool:
	return _gia.has(id)


func price_text(id: String) -> String:
	return str(_gia.get(id, ""))


func query_products(ids: Array) -> void:
	var ma: Array = []
	for v: Variant in ids:
		ma.append(_cfg().ma_san_pham(str(v), "ios"))
	if not ma.is_empty():
		_gui("products", {"productIDs": ma})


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
	if not _gui("purchase", {"productID": _cfg().ma_san_pham(id, "ios")}):
		_xong(id, false, "loi")


func restore() -> void:
	if not is_available():
		restored.emit([])
		return
	if _dang_khoi_phuc:
		return
	_dang_khoi_phuc = true
	if not _gui("appStoreSync"):
		_dang_khoi_phuc = false
		ly_do_cuoi = "loi"
		restored.emit([])


func _xong(id: String, ok: bool, ly_do: String = "") -> void:
	if id == "" or _dang_mua != id:
		return
	_dang_mua = ""
	ly_do_cuoi = ly_do
	purchase_finished.emit(id, ok)


func _on_response(ten: String, d: Dictionary) -> void:
	match ten:
		"products":
			_on_products(d)
		"purchase":
			_on_purchase(d)
		"transactionCurrentEntitlements":
			_on_entitlements(d)
		"appStoreSync":
			if str(d.get("result", "")) == "success":
				_gui("transactionCurrentEntitlements")
			else:
				_dang_khoi_phuc = false
				ly_do_cuoi = "loi"
				restored.emit([])


func _on_products(d: Dictionary) -> void:
	if str(d.get("result", "")) != "success":
		return
	var list: Array = []
	for v: Variant in d.get("products", []):
		if not (v is Dictionary):
			continue
		var sp: Dictionary = v
		var id := _cfg().ma_noi_bo(str(sp.get("id", "")), "ios")
		var gia := str(sp.get("displayPrice", ""))
		if id == "" or gia == "":
			continue
		_gia[id] = gia
		if _tien_te == "":
			_tien_te = _tien_te_tu(sp, gia)
		list.append({"id": id, "price_text": gia})
	if not list.is_empty():
		products_ready.emit(list)
		trang_thai_doi.emit()


## Mã tiền tệ: `currencyCode` trong JSON của Product nếu có; không thì đoán từ ký hiệu ₫ của displayPrice.
static func _tien_te_tu(sp: Dictionary, gia: String) -> String:
	var j: Variant = _json(sp)
	if j is Dictionary:
		for k: String in ["currencyCode", "currency"]:
			if str((j as Dictionary).get(k, "")) != "":
				return str((j as Dictionary)[k])
	return "VND" if gia.contains("₫") else ""


static func _json(d: Dictionary) -> Variant:
	var s := str(d.get("json", ""))
	return JSON.parse_string(s) if s.begins_with("{") else null


static func _ma_giao_dich(d: Dictionary) -> String:
	var j: Variant = _json(d)
	if j is Dictionary:
		var v: Variant = (j as Dictionary).get("transactionId", (j as Dictionary).get("id", ""))
		return str(int(v)) if (v is float or v is int) else str(v)
	return str(d.get("id", ""))


func _on_purchase(d: Dictionary) -> void:
	var ma := str(d.get("productID", ""))
	var id := _cfg().ma_noi_bo(ma, "ios") if ma != "" else _dang_mua
	if id == "":
		return
	match str(d.get("result", "")):
		"success":
			var gd := _ma_giao_dich(d)
			if CuaHang.is_consumable(id):
				if not da_cap(gd):
					CuaHang.grant(_profile(), id)
					_ghi(gd)
					_luu()
			elif not owns(id):
				CuaHang.grant(_profile(), id)
				_ghi(gd)
				_luu()
			_xong(id, true)
			trang_thai_doi.emit()
		"pending":
			if _dang_mua == id:
				_dang_mua = ""
				ly_do_cuoi = "cho"
				purchase_pending.emit(id)
		"userCancelled":
			_xong(id, false, "huy")
		"revoked":
			if not CuaHang.is_consumable(id):
				(_profile().get("quyen_mua", []) as Array).erase(id)
				_luu()
				trang_thai_doi.emit()
			_xong(id, false, "loi")
		_:
			_xong(id, false, "loi")


func _on_entitlements(d: Dictionary) -> void:
	var co: Array = []
	if str(d.get("result", "")) == "success":
		for v: Variant in d.get("transactions", []):
			if not (v is Dictionary):
				continue
			var t: Dictionary = v
			var id := _cfg().ma_noi_bo(str(t.get("productID", "")), "ios")
			if id == "" or CuaHang.is_consumable(id) or str(t.get("revocationDate", "")) != "":
				continue
			if not co.has(id):
				co.append(id)
			if not owns(id):
				CuaHang.grant(_profile(), id)
				_luu()
				trang_thai_doi.emit()
	if _dang_khoi_phuc:
		_dang_khoi_phuc = false
		restored.emit(co)


func da_cap(gd: String) -> bool:
	return gd != "" and (_profile().get("giao_dich_da_cap", []) as Array).has(gd)


func _ghi(gd: String) -> void:
	if gd == "":
		return
	var p := _profile()
	if not (p.get("giao_dich_da_cap") is Array):
		p["giao_dich_da_cap"] = []
	var a: Array = p["giao_dich_da_cap"]
	a.append(gd)
	while a.size() > PlayBillingStore.GIU_TOKEN:
		a.pop_front()
