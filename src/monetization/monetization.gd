extends Node
## Autoload `Monetization` (docs/07 §11). Story 004: chỉ Stub — `ads: StubAdsProvider` (hộp "[Quảng cáo giả lập]" 1 s rồi trả thưởng),
## `store: StubStoreProvider` (hộp "Giả lập mua: Đồng ý / Hủy", không billing thật). Cả hai chỉ bật ở bản debug (OS.is_debug_build);
## bản release chưa có plugin: ẩn nút quảng cáo, Cửa hàng "Sắp có" (07 §11). AdMob / Play Billing / StoreKit: story 008 (M6), chọn
## provider theo `features.cfg` khi có plugin.
## Không phân tích (07 §11: 1.0 không gửi dữ liệu) — `analytics` chưa có.
##
## Ví dụ: `Monetization.ads.show_rewarded("thuong_them")`, `Monetization.store.purchase("llq_ngoc_120")`.

var ads: StubAdsProvider
var store: StubStoreProvider


func _init() -> void:
	ads = StubAdsProvider.new()
	ads.name = "Ads"
	add_child(ads)
	store = StubStoreProvider.new()
	store.name = "Store"
	add_child(store)


## Tương thích mã cũ (card_pick, run_overlay trước story 004): điểm đặt có quảng cáo không.
func ads_available(placement: String) -> bool:
	return ads != null and ads.is_available(placement)
