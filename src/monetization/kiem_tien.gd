class_name KiemTien
extends RefCounted
## Chế độ kiếm tiền theo bản build — MỘT chỗ duy nhất quyết định (story 008; docs/07 §11, §14).
##   - Bản debug (thẻ tính năng `debug`: editor, template_debug, APK Pixel 3): quảng cáo / mua GIẢ LẬP (StubAdsProvider, StubStoreProvider)
##     để thử — hộp "[Quảng cáo giả lập]", "Giả lập mua: Đồng ý / Hủy", nút Khôi phục giao dịch.
##   - Bản phát hành (thẻ `release` / `template_release`) KHÔNG có đường giả lập nào. Theo `kiem_tien_that` trong assets/data/kiem_tien.json:
##       tắt (1.0): không nút quảng cáo (hồi sinh, +50% vỏ sò, rương, đổi thẻ trả phí), Cửa hàng chỉ "Sắp có" + liên kết chính sách,
##         ẩn "Khôi phục giao dịch", ẩn "Lựa chọn quảng cáo";
##       bật (1.0.1): AdMob thật (AdMobAds) + Play Billing (PlayBillingStore) / StoreKit 2 (StoreKitStore, plugin IOSInAppPurchase) — mỗi phần chỉ khi plugin của
##         nó có mặt trong bản build (Engine singleton / ClassDB); thiếu plugin thì phần đó tắt như 1.0. `chon()` là luật, thuần, có test.
## Liên kết chính sách / hỗ trợ (trang của chủ dự án) mở bằng `mo_lien_ket` ở MỌI bản.
##
## Test giả lập bản phát hành bằng cách ép thẻ tính năng (không cần xuất template release):
##   KiemTien.ep_the = KiemTien.THE_RELEASE; ...; KiemTien.ep_the = PackedStringArray()   # trả về thẻ thật của OS
## ép cấu hình / plugin: `KiemTien.ep_cau_hinh = CauHinhKiemTien.tu_dict({...})`, `KiemTien.ep_plugin = {"ads": {...}, "store": obj}`
## và chặn trình duyệt: `KiemTien.mo_url = func(u: String) -> void: ...` (mặc định OS.shell_open).

const PRIVACY_URL := "https://laclongquan.taiphanvan.dev/privacy.html"
const SUPPORT_URL := "https://laclongquan.taiphanvan.dev/support.html"
const SUPPORT_EMAIL := "hello@taiphanvan.dev"

## Thẻ tính năng của một bản release Android / iOS (OS.has_feature) — test dùng để ép.
const THE_RELEASE: PackedStringArray = ["mobile", "android", "template", "release", "template_release"]
## Thẻ tính năng của bản debug trên điện thoại.
const THE_DEBUG: PackedStringArray = ["mobile", "android", "template", "debug", "template_debug"]

## Test: thẻ tính năng giả (rỗng = hỏi OS thật).
static var ep_the: PackedStringArray = PackedStringArray()
## Mở liên kết ngoài (test thay để không bật trình duyệt trên Mac). Không hợp lệ = OS.shell_open.
static var mo_url: Callable = Callable()
## Test: cấu hình thay assets/data/kiem_tien.json (null = đọc file, nhớ đệm).
static var ep_cau_hinh: CauHinhKiemTien = null
## Test: plugin giả {"ads": {"ads", "rewarded", "consent", "ump"} → Object, "store": Object} (null = hỏi Engine / ClassDB thật).
static var ep_plugin: Variant = null
static var _cau_hinh: CauHinhKiemTien = null


static func co_the(tag: String) -> bool:
	return ep_the.has(tag) if not ep_the.is_empty() else OS.has_feature(tag)


## Bản phát hành (template release) — không có thẻ `debug`, hoặc có thẻ `release` / `template_release`.
static func la_ban_phat_hanh() -> bool:
	return co_the("release") or co_the("template_release") or not co_the("debug")


## Có bật quảng cáo / mua giả lập không (chỉ bản debug).
static func gia_lap() -> bool:
	return not la_ban_phat_hanh()


## Cấu hình kiếm tiền (assets/data/kiem_tien.json; đọc một lần).
static func cau_hinh() -> CauHinhKiemTien:
	if ep_cau_hinh != null:
		return ep_cau_hinh
	if _cau_hinh == null:
		_cau_hinh = CauHinhKiemTien.doc()
		for l in _cau_hinh.loi:
			push_warning("kiem_tien.json: " + l)
	return _cau_hinh


## Bản phát hành có bật kiếm tiền thật (1.0.1) không — chưa xét plugin có mặt.
static func that() -> bool:
	return la_ban_phat_hanh() and cau_hinh().kiem_tien_that


## LUẬT chọn provider (thuần): debug → Stub giả lập; release + tắt → "tat" (Stub tắt, như 1.0); release + bật → provider thật của phần nào
## có plugin, phần thiếu plugin → "tat". Không bao giờ trả "stub" ở bản phát hành.
static func chon(phat_hanh: bool, bat_that: bool, nen_tang: String, co_ads: bool, co_store: bool) -> Dictionary:
	if not phat_hanh:
		return {"ads": "stub", "store": "stub"}
	if not bat_that:
		return {"ads": "tat", "store": "tat"}
	return {"ads": "admob" if co_ads else "tat",
		"store": ("storekit" if nen_tang == "ios" else "play_billing") if co_store else "tat"}


## Plugin có trong bản build đang chạy (hoặc `ep_plugin` của test): {"ads": {...singleton AdMob}, "store": Object | null}.
static func plugin_hien_co(nen_tang: String) -> Dictionary:
	if ep_plugin is Dictionary:
		return ep_plugin
	if not that():
		return {"ads": {}, "store": null}   # không hỏi Engine ở bản debug / 1.0 (Stub)
	var st: Object = null
	if nen_tang == "ios":
		st = StoreKitStore.tu_engine()
	elif Engine.has_singleton(PlayBillingStore.SINGLETON):
		st = Engine.get_singleton(PlayBillingStore.SINGLETON)
	return {"ads": AdMobAds.tu_engine(), "store": st}


## Cờ gỡ lỗi UMP từ file cờ thử (chỉ bản thử có thẻ `thu_kiem_tien`, preset "Android KiemTienThu" — và chỉ khi còn mã THỬ của Google;
## bản nộp store dùng mã thật nên không bao giờ đọc): xem co_thu.gd FILE_HIEU_NANG.
static func co_thu_ump(nen_tang: String) -> PackedStringArray:
	if not (co_the("mobile") and co_the("thu_kiem_tien") and cau_hinh().dung_ma_thu(nen_tang)):
		return PackedStringArray()
	return CoThu.doc(CoThu.FILE_HIEU_NANG)


## `--ump-eea` / `--ump-ngoai-eea` (DebugGeography) và `--ump-thiet-bi=<mã băm>` (mã logcat UMP in ra cho máy thật).
static func ump_tu_co(flags: PackedStringArray) -> Dictionary:
	var geo: int = AdMobAds.DebugGeo.DISABLED
	var ids := PackedStringArray()
	for f in flags:
		if f == "--ump-eea":
			geo = AdMobAds.DebugGeo.EEA
		elif f == "--ump-ngoai-eea":
			geo = AdMobAds.DebugGeo.NOT_EEA
		elif f.begins_with("--ump-thiet-bi="):
			ids.append(f.get_slice("=", 1))
	return {"geo": geo, "ids": ids}


## Có nút "Khôi phục giao dịch" không: bản debug (Stub) có; bản phát hành chỉ khi `store` là store thật đang dùng được (1.0.1).
static func hien_khoi_phuc(store: Object = null) -> bool:
	if gia_lap():
		return true
	return that() and store != null and not (store is StubStoreProvider) and store.has_method("is_available") \
		and bool(store.call("is_available"))


## Có nút "Lựa chọn quảng cáo" (form UMP) không: bản debug (Stub) có; bản phát hành chỉ khi có quảng cáo thật (AdMobAds đang bật).
static func hien_lua_chon_quang_cao(ads: Object = null) -> bool:
	if gia_lap():
		return true
	return that() and ads is AdMobAds and (ads as AdMobAds).is_on()


## Mở trang chính sách quyền riêng tư / hỗ trợ trong trình duyệt của máy. Trả URL đã mở.
static func mo_lien_ket(url: String) -> String:
	if mo_url.is_valid():
		mo_url.call(url)
	else:
		OS.shell_open(url)
	return url


static func mo_chinh_sach() -> String:
	return mo_lien_ket(PRIVACY_URL)


static func mo_ho_tro() -> String:
	return mo_lien_ket(SUPPORT_URL)


## Một dòng cho log / `kiem`: "release" | "debug_stub".
static func mo_ta() -> String:
	return "release" if la_ban_phat_hanh() else "debug_stub"
