extends Node
## Autoload `Monetization` (docs/07 §11). Story 004: chỉ Stub — `ads: StubAdsProvider` (hộp "[Quảng cáo giả lập]" 1 s rồi trả thưởng),
## `store: StubStoreProvider` (hộp "Giả lập mua: Đồng ý / Hủy", không billing thật). Bật hay tắt do MỘT chỗ quyết định: `KiemTien`
## (src/monetization/kiem_tien.gd) — chỉ bản debug; bản phát hành 1.0 (story 008, chủ dự án 30/10): không quảng cáo, không mua,
## Cửa hàng "Sắp có", ẩn Khôi phục giao dịch. AdMob / Play Billing / StoreKit: 1.0.1 (provider thật thay Stub ở đây).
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
	ap_dung_che_do()


## Áp chế độ của KiemTien cho các provider (gọi lại sau khi test ép `KiemTien.ep_the`).
func ap_dung_che_do() -> void:
	ads.enabled = KiemTien.gia_lap()
	store.enabled = KiemTien.gia_lap()


## Tương thích mã cũ (card_pick, run_overlay trước story 004): điểm đặt có quảng cáo không.
func ads_available(placement: String) -> bool:
	return ads != null and ads.is_available(placement)
