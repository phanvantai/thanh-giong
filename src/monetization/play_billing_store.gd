class_name PlayBillingStore
extends Node
## StoreProvider THẬT cho Android (1.0.1, story 008; docs/07 §11, §14; 04 §7.2) — Google Play Billing Library 9.1 qua plugin chính thức
## godot-sdk-integrations/godot-google-play-billing 3.3.0 (singleton `GodotGooglePlayBilling`). Cùng giao diện với StubStoreProvider:
## `is_available()`, `query_products(ids)` → `products_ready([{id, price_text}])`, `purchase(id)` → `purchase_finished(id, ok)`,
## `restore()` → `restored(ids)`, `owns(id)`, `storefront_country()`, `is_pending()`; thêm `price_text(id)` (giá thật đã định dạng theo
## máy của store, "" khi chưa có), `purchase_pending(id)` (thanh toán chờ — vd. tiền mặt / thẻ cào), `ly_do_cuoi` ("huy" | "loi" | "cho"
## | "chua_san_sang" | "da_co").
##
## TỰ CẤP (`tu_cap = true`): provider cộng phần mua vào hồ sơ (CuaHang.grant + Profile.save) NGAY khi Play báo PURCHASED — kể cả khi
## Cửa hàng đã đóng, giao dịch chờ xong ở lần mở app sau, hay mua trên máy khác (không tiêu hao) — rồi mới phát `purchase_finished`
## (07 §11: cấp SAU tín hiệu thành công của store). Màn Shop thấy `tu_cap` thì chỉ báo, không cấp lại.
## Máy trạng thái một giao dịch: purchase(id) → [Play UI] → on_purchase_updated:
##   OK + PURCHASED → cấp (tiêu hao: một lần cho mỗi purchase_token — `giao_dich_da_cap` trong hồ sơ — rồi consume; không tiêu hao:
##                    cấp nếu chưa có rồi acknowledge — Play hoàn tiền nếu không acknowledge trong 3 ngày) → purchase_finished(id, true)
##   OK + PENDING   → purchase_pending(id), KHÔNG cấp; giao dịch xong sau → on_purchase_updated / query_purchases lúc mở app → cấp
##   USER_CANCELED  → purchase_finished(id, false), ly_do "huy";  ITEM_ALREADY_OWNED → query_purchases (cấp lại / consume dở) → true
##   lỗi khác       → purchase_finished(id, false), ly_do "loi"
## Mỗi lần kết nối: query_product_details (giá) + query_purchases (giao dịch dở, chưa acknowledge / consume). Mất kết nối → nối lại sau.
##
## Ví dụ:
##   var s := PlayBillingStore.new(); s.cau_hinh = KiemTien.cau_hinh(); s.plugin = Engine.get_singleton("GodotGooglePlayBilling"); add_child(s)

signal products_ready(list: Array)
signal purchase_finished(id: String, ok: bool)
signal restored(ids: Array)
signal purchase_pending(id: String)
signal trang_thai_doi

const SINGLETON := "GodotGooglePlayBilling"
## BillingClient.BillingResponseCode
enum Ma { OK = 0, USER_CANCELED = 1, SERVICE_UNAVAILABLE = 2, BILLING_UNAVAILABLE = 3, ITEM_UNAVAILABLE = 4, DEVELOPER_ERROR = 5,
	ERROR = 6, ITEM_ALREADY_OWNED = 7, ITEM_NOT_OWNED = 8, NETWORK_ERROR = 12, SERVICE_DISCONNECTED = -1 }
## Purchase.PurchaseState
enum TrangThaiMua { UNSPECIFIED = 0, PURCHASED = 1, PENDING = 2 }
const GIU_TOKEN := 100

var enabled: bool = true
var tu_cap: bool = true
var cau_hinh: CauHinhKiemTien = null
var plugin: Object = null
var profile_override: Variant = null
var save_profile: bool = true
var hen_gio: Callable = Callable()
var ly_do_cuoi: String = ""
var ket_noi: bool = false
var so_lan_noi_lai: int = 0

var _gia: Dictionary = {}          # id nội bộ → "25.000 ₫"
var _tien_te: String = ""
var _dang_mua: String = ""
var _dang_khoi_phuc: bool = false
var _cho: Dictionary = {}          # id → token đang chờ thanh toán
var _da_noi: bool = false


func _cfg() -> CauHinhKiemTien:
	if cau_hinh == null:
		cau_hinh = CauHinhKiemTien.tu_dict({})
	return cau_hinh


func _profile() -> Dictionary:
	return profile_override if profile_override is Dictionary else Profile.data()


func _luu() -> void:
	if save_profile and profile_override == null:
		Profile.save()


func _ma(id: String) -> String:
	return _cfg().ma_san_pham(id, "android")


func _san_pham() -> PackedStringArray:
	return _cfg().san_pham if not _cfg().san_pham.is_empty() else CuaHang.ids()


## Nối tín hiệu plugin và bắt đầu kết nối Play (Monetization gọi một lần; test gọi thẳng).
func khoi_dong() -> void:
	if plugin == null or not enabled:
		return
	if not _da_noi:
		_da_noi = true
		for pair: Array in [["connected", _on_connected], ["disconnected", _on_disconnected], ["connect_error", _on_connect_error],
				["query_product_details_response", _on_products], ["query_purchases_response", _on_purchases],
				["on_purchase_updated", _on_purchase_updated], ["consume_purchase_response", _on_consumed],
				["acknowledge_purchase_response", _on_acknowledged]]:
			if plugin.has_signal(str(pair[0])) and not plugin.is_connected(str(pair[0]), pair[1] as Callable):
				plugin.connect(str(pair[0]), pair[1] as Callable)
		# Gọi thẳng: JNISingleton không báo has_method cho hàm Java (Pixel 3, 30/10 — có điều kiện thì initPlugin không chạy,
		# startConnection ném UninitializedPropertyAccessException, Play không bao giờ kết nối). Như BillingClient.gd của plugin.
		plugin.call("initPlugin")
	plugin.call("startConnection")


func _on_connected() -> void:
	print("PlayBillingStore: đã kết nối Google Play Billing")
	ket_noi = true
	so_lan_noi_lai = 0
	query_products(_san_pham())
	plugin.call("queryPurchases", "inapp", false)
	trang_thai_doi.emit()


func _on_disconnected() -> void:
	ket_noi = false
	trang_thai_doi.emit()
	_noi_lai()


func _on_connect_error(code: int, msg: String) -> void:
	print("PlayBillingStore: lỗi kết nối Play (mã %d: %s)" % [code, msg])
	ket_noi = false
	ly_do_cuoi = "loi"
	push_warning("PlayBillingStore: không kết nối được Play (%s)" % msg)
	_noi_lai()


func _noi_lai() -> void:
	var waits := _cfg().thu_lai_giay
	var giay: float = waits[mini(so_lan_noi_lai, waits.size() - 1)] if not waits.is_empty() else 60.0
	so_lan_noi_lai += 1
	var viec := func() -> void:
		if not ket_noi and plugin != null:
			plugin.call("startConnection")
	if hen_gio.is_valid():
		hen_gio.call(giay, viec)
	elif is_inside_tree():
		get_tree().create_timer(giay, true, false, true).timeout.connect(viec)


# --- StoreProvider ---------------------------------------------------------------------------------------------------

func is_available() -> bool:
	return enabled and plugin != null


## Đã kết nối và biết giá của `id` (nút mua bấm được).
func co_san_pham(id: String) -> bool:
	return ket_noi and _gia.has(id)


func price_text(id: String) -> String:
	return str(_gia.get(id, ""))


func query_products(ids: Array) -> void:
	if plugin == null or not ket_noi:
		return
	var store_ids := PackedStringArray()
	for v: Variant in ids:
		store_ids.append(_ma(str(v)))
	plugin.call("queryProductDetails", store_ids, "inapp")


func _on_products(resp: Dictionary) -> void:
	print("PlayBillingStore: query_product_details mã %d, %d sản phẩm (%s)" % [int(resp.get("response_code", Ma.ERROR)),
		(resp.get("product_details", []) as Array).size(), str(resp.get("debug_message", ""))])
	if int(resp.get("response_code", Ma.ERROR)) != Ma.OK:
		ly_do_cuoi = "loi"
		products_ready.emit([])
		return
	var out: Array = []
	for d: Variant in resp.get("product_details", []):
		if not (d is Dictionary):
			continue
		var pd: Dictionary = d
		var id := _cfg().ma_noi_bo(str(pd.get("product_id", "")), "android")
		if id == "":
			continue
		var gia := gia_tu_chi_tiet(pd)
		if gia["text"] == "":
			continue
		_gia[id] = gia["text"]
		if _tien_te == "":
			_tien_te = str(gia["currency"])
		out.append({"id": id, "price_text": gia["text"]})
	products_ready.emit(out)
	trang_thai_doi.emit()


## Giá đã định dạng của một sản phẩm một lần (Billing 8+: `one_time_purchase_offer_details_list[0]`; bản cũ: một dict).
static func gia_tu_chi_tiet(pd: Dictionary) -> Dictionary:
	var offer: Dictionary = {}
	var lst: Variant = pd.get("one_time_purchase_offer_details_list", null)
	if lst is Array and not (lst as Array).is_empty() and (lst as Array)[0] is Dictionary:
		offer = (lst as Array)[0]
	elif pd.get("one_time_purchase_offer_details", null) is Dictionary:
		offer = pd["one_time_purchase_offer_details"]
	return {"text": str(offer.get("formatted_price", "")), "currency": str(offer.get("price_currency_code", ""))}


func owns(id: String) -> bool:
	return CuaHang.owns(_profile(), id)


## Quốc gia storefront: Play Billing không cho mã quốc gia qua plugin → suy từ tiền tệ giá (VND → "VN"); chưa biết → "".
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
	if not CuaHang.is_consumable(id) and owns(id):
		ly_do_cuoi = "da_co"
		purchase_finished.emit(id, true)
		return
	_dang_mua = id
	var r: Variant = plugin.call("purchase", _ma(id), "", "", false)
	var code := int((r as Dictionary).get("response_code", Ma.OK)) if r is Dictionary else Ma.OK
	if code != Ma.OK:
		_dang_mua = ""
		ly_do_cuoi = "huy" if code == Ma.USER_CANCELED else "loi"
		purchase_finished.emit(id, false)


func _xong(id: String, ok: bool, ly_do: String = "") -> void:
	if id == "" or _dang_mua != id:
		return
	_dang_mua = ""
	ly_do_cuoi = ly_do
	purchase_finished.emit(id, ok)


func _on_purchase_updated(resp: Dictionary) -> void:
	var code := int(resp.get("response_code", Ma.ERROR))
	match code:
		Ma.OK:
			for p: Variant in resp.get("purchases", []):
				if p is Dictionary:
					_xu_ly(p as Dictionary)
		Ma.USER_CANCELED:
			_xong(_dang_mua, false, "huy")
		Ma.ITEM_ALREADY_OWNED:
			plugin.call("queryPurchases", "inapp", false)   # _on_purchases cấp / consume rồi kết thúc lượt mua
		_:
			_xong(_dang_mua, false, "loi")


func _on_purchases(resp: Dictionary) -> void:
	print("PlayBillingStore: query_purchases mã %d, %d giao dịch" % [int(resp.get("response_code", Ma.ERROR)),
		(resp.get("purchases", []) as Array).size()])
	var owned: Array = []
	if int(resp.get("response_code", Ma.ERROR)) == Ma.OK:
		for p: Variant in resp.get("purchases", []):
			if p is Dictionary:
				_xu_ly(p as Dictionary)
				if int((p as Dictionary).get("purchase_state", 0)) == TrangThaiMua.PURCHASED:
					for sid: Variant in (p as Dictionary).get("product_ids", []):
						var id := _cfg().ma_noi_bo(str(sid), "android")
						if id != "" and not CuaHang.is_consumable(id):
							owned.append(id)
		if _dang_mua != "" and not CuaHang.is_consumable(_dang_mua) and owns(_dang_mua):
			_xong(_dang_mua, true)
	else:
		_xong(_dang_mua, false, "loi")
	if _dang_khoi_phuc:
		_dang_khoi_phuc = false
		restored.emit(owned)


## Một giao dịch từ Play (cập nhật hoặc truy vấn). Cấp đúng một lần, rồi acknowledge / consume.
func _xu_ly(p: Dictionary) -> void:
	var state := int(p.get("purchase_state", TrangThaiMua.UNSPECIFIED))
	var token := str(p.get("purchase_token", ""))
	for sid: Variant in p.get("product_ids", []):
		var id := _cfg().ma_noi_bo(str(sid), "android")
		if id == "":
			continue
		if state == TrangThaiMua.PENDING:
			_cho[id] = token
			if _dang_mua == id:
				_dang_mua = ""
				ly_do_cuoi = "cho"
				purchase_pending.emit(id)
			continue
		if state != TrangThaiMua.PURCHASED:
			continue
		_cho.erase(id)
		if CuaHang.is_consumable(id):
			if not da_cap_token(token):
				CuaHang.grant(_profile(), id)
				_ghi_token(token)
				_luu()
			plugin.call("consumePurchase", token)
		else:
			if not owns(id):
				CuaHang.grant(_profile(), id)
				_luu()
			if not bool(p.get("is_acknowledged", false)):
				plugin.call("acknowledgePurchase", token)
		_xong(id, true)


func da_cap_token(token: String) -> bool:
	return token != "" and (_profile().get("giao_dich_da_cap", []) as Array).has(token)


func _ghi_token(token: String) -> void:
	if token == "":
		return
	var p := _profile()
	if not (p.get("giao_dich_da_cap") is Array):
		p["giao_dich_da_cap"] = []
	var a: Array = p["giao_dich_da_cap"]
	a.append(token)
	while a.size() > GIU_TOKEN:
		a.pop_front()


func _on_consumed(resp: Dictionary) -> void:
	if int(resp.get("response_code", Ma.ERROR)) != Ma.OK:
		push_warning("PlayBillingStore: consume lỗi (%s) — thử lại ở lần mở app sau, không cấp lại" % str(resp.get("debug_message", "")))


func _on_acknowledged(resp: Dictionary) -> void:
	if int(resp.get("response_code", Ma.ERROR)) != Ma.OK:
		push_warning("PlayBillingStore: acknowledge lỗi (%s) — thử lại ở lần mở app sau" % str(resp.get("debug_message", "")))


## Khôi phục: hỏi Play các giao dịch đang sở hữu (không tiêu hao) → cấp lại cái chưa có → `restored(ids)`.
func restore() -> void:
	if not is_available() or not ket_noi:
		ly_do_cuoi = "chua_san_sang"
		restored.emit([])
		return
	_dang_khoi_phuc = true
	plugin.call("queryPurchases", "inapp", false)


## Giao dịch đang chờ thanh toán (id nội bộ).
func dang_cho() -> PackedStringArray:
	return PackedStringArray(_cho.keys())
