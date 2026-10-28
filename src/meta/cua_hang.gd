class_name CuaHang
extends RefCounted
## Cửa hàng — sản phẩm và phần cấp sau khi mua (docs/04 §7.2, 05 §4.12, 07 §11). Story 004: chỉ Stub (StubStoreProvider); mua thật là
## story 008. Hàm tĩnh thuần trên Dictionary hồ sơ: `grant` gọi SAU tín hiệu `purchase_finished(id, true)` / `restored(ids)` (07 §11).
## `quyen_mua` trong hồ sơ là bộ đệm quyền không tiêu hao (nguồn chuẩn là store; StubStoreProvider dùng chính bộ đệm này làm "store").
##
## Ví dụ:
##   CuaHang.grant(Profile.data(), "llq_ngoc_120")      # +120 Ngọc Trai
##   CuaHang.owns_an_thuy_phu(Profile.data())            # true sau khi mua / khôi phục Ấn Thủy Phủ

const AN_THUY_PHU := "llq_an_thuy_phu"
## 04 §7.2: id → loại, ngọc cấp, giá tham khảo (Stub hiện giá này; store thật trả price_text của nó).
const PRODUCTS := {
	"llq_an_thuy_phu": {"loai": "khong_tieu_hao", "ngoc": 300, "trang_phuc": "long_vuong_giap", "gia": {"vi": "79.000đ", "en": "US$2.99"}},
	"llq_ngoc_120": {"loai": "tieu_hao", "ngoc": 120, "gia": {"vi": "25.000đ", "en": "US$0.99"}},
	"llq_ngoc_650": {"loai": "tieu_hao", "ngoc": 650, "gia": {"vi": "129.000đ", "en": "US$4.99"}},
}
const ORDER: PackedStringArray = ["llq_an_thuy_phu", "llq_ngoc_120", "llq_ngoc_650"]


static func ids() -> PackedStringArray:
	return ORDER


static func is_consumable(id: String) -> bool:
	return str((PRODUCTS.get(id, {}) as Dictionary).get("loai", "")) == "tieu_hao"


static func gems(id: String) -> int:
	return int((PRODUCTS.get(id, {}) as Dictionary).get("ngoc", 0))


## Giá tham khảo theo ngôn ngữ (Stub).
static func price_text(id: String, lang: String = "") -> String:
	var l := lang if lang != "" else TranslationServer.get_locale().substr(0, 2)
	var g: Dictionary = (PRODUCTS.get(id, {}) as Dictionary).get("gia", {})
	return str(g.get(l, g.get("vi", "")))


static func owns(profile: Dictionary, id: String) -> bool:
	return (profile.get("quyen_mua", []) as Array).has(id)


static func owns_an_thuy_phu(profile: Dictionary) -> bool:
	return owns(profile, AN_THUY_PHU)


## Cấp phần thưởng của một lần mua thành công. Không tiêu hao đã có → không cấp lại (mua lại / khôi phục không nhân ngọc).
## Trả số ngọc đã cộng (−1 nếu id lạ). Không ghi đĩa — người gọi `Profile.save()`.
static func grant(profile: Dictionary, id: String) -> int:
	if not PRODUCTS.has(id):
		return -1
	if not is_consumable(id):
		if owns(profile, id):
			return 0
		if not (profile.get("quyen_mua") is Array):
			profile["quyen_mua"] = []
		(profile["quyen_mua"] as Array).append(id)
		var tp := str((PRODUCTS[id] as Dictionary).get("trang_phuc", ""))
		if tp != "":
			if not (profile.get("trang_phuc_co") is Array):
				profile["trang_phuc_co"] = []
			if not (profile["trang_phuc_co"] as Array).has(tp):
				(profile["trang_phuc_co"] as Array).append(tp)
	var n := gems(id)
	profile["ngoc_trai"] = int(profile.get("ngoc_trai", 0)) + n
	return n


## Khôi phục giao dịch (`restored(ids)`): cấp lại quyền không tiêu hao chưa có trong bộ đệm (máy mới / cài lại). Trả các id mới khôi phục.
static func restore(profile: Dictionary, restored_ids: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for v: Variant in restored_ids:
		var id := str(v)
		if PRODUCTS.has(id) and not is_consumable(id) and not owns(profile, id):
			grant(profile, id)
			out.append(id)
	return out


## Cửa hàng hiện ở Làng (04 §7.2): đã mở theo lượt (Unlocks, sau lượt 3) và không phải storefront VN khi `iap_tat_o_vn`.
static func visible_for(storefront: String, iap_off_in_vn: bool = true) -> bool:
	return not (iap_off_in_vn and storefront.to_upper() == "VN")


## `kiem quyen_mua`: id không tiêu hao đang có, nối dấu phẩy; "-" khi chưa có.
static func summary(profile: Dictionary) -> String:
	var arr: Array = profile.get("quyen_mua", [])
	return "-" if arr.is_empty() else ",".join(PackedStringArray(arr))
