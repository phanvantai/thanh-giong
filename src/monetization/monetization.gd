extends Node
## Autoload `Monetization` (docs/07 §11, §14). Chọn provider MỘT lần lúc khởi động theo `KiemTien.chon` (src/monetization/kiem_tien.gd):
##   - bản debug (editor, APK Pixel 3): Stub giả lập — `StubAdsProvider` (hộp "[Quảng cáo giả lập]"), `StubStoreProvider` ("Giả lập mua");
##   - bản phát hành + `kiem_tien_that` tắt trong assets/data/kiem_tien.json: như 1.0 — Stub TẮT (không quảng cáo, Cửa hàng "Sắp có");
##   - bản phát hành + `kiem_tien_that` bật (1.0.1): `AdMobAds` nếu có singleton plugin AdMob, `PlayBillingStore` (Android) /
##     `StoreKitStore` (iOS) nếu có plugin store; phần nào thiếu plugin thì phần đó tắt như 1.0 (không bao giờ rơi về giả lập).
## Provider thật: hỏi đồng ý UMP rồi mới tải quảng cáo (`request_consent` hoãn một khung để autoload / Profile sẵn), store tự kết nối.
## Không phân tích (07 §11: không gửi dữ liệu của game) — `analytics` chưa có.
##
## Ví dụ: `Monetization.ads.show_rewarded("thuong_them")`, `Monetization.store.purchase("llq_ngoc_120")`, `Monetization.che_do`.
## Test: `KiemTien.ep_the` / `KiemTien.ep_cau_hinh` / `KiemTien.ep_plugin` rồi dựng script này (tests/test_kiem_tien_that.gd).

## Nhà cung cấp quảng cáo (StubAdsProvider | AdMobAds) và cửa hàng (StubStoreProvider | PlayBillingStore | StoreKitStore) — cùng giao diện.
var ads: Node
var store: Node
## {"ads": "stub" | "tat" | "admob", "store": "stub" | "tat" | "play_billing" | "storekit"}
var che_do: Dictionary = {}


func _init() -> void:
	var nen := CauHinhKiemTien.nen_tang_may(func(t: String) -> bool: return KiemTien.co_the(t))
	var pl := KiemTien.plugin_hien_co(nen)
	var ump := KiemTien.ump_tu_co(KiemTien.co_thu_ump(nen))
	che_do = KiemTien.chon(KiemTien.la_ban_phat_hanh(), KiemTien.cau_hinh().kiem_tien_that, nen,
		AdMobAds.co_plugin(pl.get("ads", {}) as Dictionary), pl.get("store") is Object)
	if str(che_do["ads"]) == "admob":
		var a := AdMobAds.new()
		a.cau_hinh = KiemTien.cau_hinh()
		a.nen_tang = nen
		a.plugins = pl["ads"]
		a.ump_debug_geography = int(ump["geo"])
		a.ump_test_device_ids = ump["ids"]
		ads = a
	else:
		ads = StubAdsProvider.new()
	ads.name = "Ads"
	add_child(ads)
	match str(che_do["store"]):
		"play_billing":
			var s := PlayBillingStore.new()
			s.cau_hinh = KiemTien.cau_hinh()
			s.plugin = pl["store"]
			store = s
		"storekit":
			var k := StoreKitStore.new()
			k.cau_hinh = KiemTien.cau_hinh()
			k.plugin = pl["store"]
			store = k
		_:
			store = StubStoreProvider.new()
	store.name = "Store"
	add_child(store)
	ap_dung_che_do()


func _ready() -> void:
	if la_that():
		_bat_dau.call_deferred()


func _bat_dau() -> void:
	if ads is AdMobAds:
		(ads as AdMobAds).request_consent()
	if store.has_method("khoi_dong"):
		store.call("khoi_dong")


## Áp chế độ của KiemTien cho Stub (gọi lại sau khi test ép `KiemTien.ep_the`). Provider thật luôn bật (chỉ được tạo khi được phép).
func ap_dung_che_do() -> void:
	if ads is StubAdsProvider:
		(ads as StubAdsProvider).enabled = KiemTien.gia_lap()
	if store is StubStoreProvider:
		(store as StubStoreProvider).enabled = KiemTien.gia_lap()


## Có provider thật (quảng cáo hoặc store) không — Cài đặt bật lại Khôi phục giao dịch / Lựa chọn quảng cáo.
func la_that() -> bool:
	return not (ads is StubAdsProvider) or not (store is StubStoreProvider)


## Tương thích mã cũ (card_pick, run_overlay trước story 004): điểm đặt có quảng cáo không.
func ads_available(placement: String) -> bool:
	return ads != null and bool(ads.call("is_available", placement))


## Một dòng cho log / `kiem kiem_tien`: "ads=admob store=play_billing".
func mo_ta() -> String:
	return "ads=%s store=%s" % [che_do.get("ads", "?"), che_do.get("store", "?")]
