class_name KiemTien
extends RefCounted
## Chế độ kiếm tiền theo bản build — MỘT chỗ duy nhất quyết định (story 008; chủ dự án 30/10, docs/08 §6: 1.0 phát hành với Stub).
##   - Bản debug (thẻ tính năng `debug`: editor, template_debug, APK Pixel 3): quảng cáo / mua GIẢ LẬP (StubAdsProvider, StubStoreProvider)
##     để thử — hộp "[Quảng cáo giả lập]", "Giả lập mua: Đồng ý / Hủy", nút Khôi phục giao dịch.
##   - Bản phát hành 1.0 (thẻ `release` / `template_release`): KHÔNG có đường giả lập nào — không nút quảng cáo (hồi sinh, +50% vỏ sò,
##     rương, đổi thẻ trả phí), không hộp mua, Cửa hàng chỉ "Sắp có" + liên kết chính sách, ẩn "Khôi phục giao dịch", ẩn "Lựa chọn quảng cáo".
## AdMob / Play Billing / StoreKit thật: 1.0.1 (khi đó `gia_lap()` vẫn false ở release, provider thật thay Stub trong monetization.gd).
## Liên kết chính sách / hỗ trợ (trang của chủ dự án) mở bằng `mo_lien_ket` ở MỌI bản.
##
## Test giả lập bản phát hành bằng cách ép thẻ tính năng (không cần xuất template release):
##   KiemTien.ep_the = KiemTien.THE_RELEASE; ...; KiemTien.ep_the = PackedStringArray()   # trả về thẻ thật của OS
## và chặn trình duyệt: `KiemTien.mo_url = func(u: String) -> void: ...` (mặc định OS.shell_open).

const PRIVACY_URL := "https://laclongquan.taiphanvan.dev/privacy.html"
const SUPPORT_URL := "https://laclongquan.taiphanvan.dev/support.html"
const SUPPORT_EMAIL := "taipv.swe@gmail.com"

## Thẻ tính năng của một bản release Android / iOS (OS.has_feature) — test dùng để ép.
const THE_RELEASE: PackedStringArray = ["mobile", "android", "template", "release", "template_release"]
## Thẻ tính năng của bản debug trên điện thoại.
const THE_DEBUG: PackedStringArray = ["mobile", "android", "template", "debug", "template_debug"]

## Test: thẻ tính năng giả (rỗng = hỏi OS thật).
static var ep_the: PackedStringArray = PackedStringArray()
## Mở liên kết ngoài (test thay để không bật trình duyệt trên Mac). Không hợp lệ = OS.shell_open.
static var mo_url: Callable = Callable()


static func co_the(tag: String) -> bool:
	return ep_the.has(tag) if not ep_the.is_empty() else OS.has_feature(tag)


## Bản phát hành (template release) — không có thẻ `debug`, hoặc có thẻ `release` / `template_release`.
static func la_ban_phat_hanh() -> bool:
	return co_the("release") or co_the("template_release") or not co_the("debug")


## Có bật quảng cáo / mua giả lập không (chỉ bản debug).
static func gia_lap() -> bool:
	return not la_ban_phat_hanh()


## Có nút "Khôi phục giao dịch" không: 1.0 không bán gì ở bản phát hành → ẩn; bản debug giữ cho Stub.
static func hien_khoi_phuc() -> bool:
	return gia_lap()


## Có nút "Lựa chọn quảng cáo" (form UMP) không: chỉ khi có quảng cáo (bản debug: Stub; 1.0 release: không quảng cáo → ẩn).
static func hien_lua_chon_quang_cao() -> bool:
	return gia_lap()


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
