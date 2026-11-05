extends RefCounted
## Kiếm tiền THẬT 1.0.1 (story 008; docs/07 §14, 04 §7): cấu hình assets/data/kiem_tien.json, luật chọn provider (KiemTien.chon),
## AdMobAds (UMP trước quảng cáo, chỉ thưởng khi xem hết, không mời khi chưa tải, trần ngày, thử lại), PlayBillingStore (máy trạng thái
## mua: cấp một lần mỗi token, consume / acknowledge, chờ thanh toán, hủy, lỗi, khôi phục), StoreKitStore, màn Shop / Cài đặt với store
## thật, đồng bộ project.godot ← kiem_tien.json, luật bật export Android. Plugin giả (singleton giả có cùng hàm / tín hiệu) — không mạng.
## Quy ước tests/run_tests.gd.

const DIR := "user://test_kiem_tien_that/"
const MON := "res://src/monetization/monetization.gd"
const DONG_BO := "res://tools/dong_bo_kiem_tien.gd"
const EXPORT := "res://addons/llq_kiem_tien/export_plugin.gd"

var _old_dir: String = ""
var _loc: String = ""


# --- Plugin giả ------------------------------------------------------------------------------------------------------

class FakeAds extends RefCounted:
	signal on_initialization_complete(status: Dictionary)
	var calls: Array = []
	func initialize() -> void:
		calls.append(["initialize"])
	func set_request_configuration(d: Dictionary, ids: PackedStringArray) -> void:
		calls.append(["config", d, ids])


class FakeRewarded extends RefCounted:
	signal on_rewarded_ad_loaded(uid: int)
	signal on_rewarded_ad_failed_to_load(uid: int, err: Dictionary)
	signal on_rewarded_ad_user_earned_reward(uid: int, item: Dictionary)
	signal on_rewarded_ad_dismissed_full_screen_content(uid: int)
	signal on_rewarded_ad_failed_to_show_full_screen_content(uid: int, err: Dictionary)
	var next_uid: int = 0
	var loads: Array = []
	var shows: Array = []
	var destroyed: Array = []
	func create() -> int:
		next_uid += 1
		return next_uid
	func load(unit: String, req: Dictionary, kw: PackedStringArray, uid: int) -> void:
		loads.append([unit, req, kw, uid])
	func show(uid: int) -> void:
		shows.append(uid)
	func destroy(uid: int) -> void:
		destroyed.append(uid)


class FakeConsent extends RefCounted:
	signal on_consent_info_updated_success
	signal on_consent_info_updated_failure(err: Dictionary)
	var status: int = 0
	var form: bool = false
	var privacy: int = 0
	var updates: Array = []
	func get_consent_status() -> int:
		return status
	func get_is_consent_form_available() -> bool:
		return form
	func get_privacy_options_requirement_status() -> int:
		return privacy
	func update(d: Dictionary) -> void:
		updates.append(d)


class FakeUmp extends RefCounted:
	signal on_consent_form_load_success_listener(uid: int)
	signal on_consent_form_load_failure_listener(err: Dictionary)
	signal on_consent_form_dismissed(uid: int, err: Dictionary)
	signal on_privacy_options_form_dismissed_listener(err: Dictionary)
	var calls: Array = []
	func load_consent_form() -> void:
		calls.append("load")
	func show(uid: int) -> void:
		calls.append("show:%d" % uid)
	func show_privacy_options_form() -> void:
		calls.append("privacy")


class FakeBilling extends RefCounted:
	signal connected
	signal disconnected
	signal connect_error(code: int, msg: String)
	signal query_product_details_response(resp: Dictionary)
	signal query_purchases_response(resp: Dictionary)
	signal on_purchase_updated(resp: Dictionary)
	signal consume_purchase_response(resp: Dictionary)
	signal acknowledge_purchase_response(resp: Dictionary)
	var calls: Array = []
	var purchase_result: Dictionary = {"response_code": 0, "debug_message": ""}
	func initPlugin() -> void:
		calls.append(["init"])
	func startConnection() -> void:
		calls.append(["start"])
	func queryProductDetails(ids: PackedStringArray, kind: String) -> void:
		calls.append(["details", ids, kind])
	func queryPurchases(kind: String, susp: bool) -> void:
		calls.append(["purchases", kind, susp])
	func purchase(id: String, opt: String, offer: String, pers: bool) -> Dictionary:
		calls.append(["purchase", id, opt, offer, pers])
		return purchase_result
	func consumePurchase(token: String) -> void:
		calls.append(["consume", token])
	func acknowledgePurchase(token: String) -> void:
		calls.append(["ack", token])
	func named(n: String) -> Array:
		return calls.filter(func(c: Array) -> bool: return c[0] == n)


## Plugin IOSInAppPurchase giả: `request(tên, dữ liệu)` ghi lại và trả `ket_qua`; câu trả lời phát bằng tín hiệu `response`.
class FakeStoreKit extends RefCounted:
	signal response(ten: String, d: Dictionary)
	var calls: Array = []
	var ket_qua: int = 0
	func request(ten: String, d: Dictionary) -> int:
		calls.append([ten, d])
		return ket_qua
	func named(n: String) -> Array:
		return calls.filter(func(c: Array) -> bool: return c[0] == n)


func _fake_ads() -> Dictionary:
	return {"ads": FakeAds.new(), "rewarded": FakeRewarded.new(), "consent": FakeConsent.new(), "ump": FakeUmp.new()}


func _cfg(extra: Dictionary = {}) -> CauHinhKiemTien:
	var d := {
		"kiem_tien_that": true,
		"quang_cao": {"tran_ngay": 8, "max_ad_content_rating": "PG", "child_directed": false, "khong_ca_nhan_hoa": true,
			"thu_lai_giay": [15, 30],
			"android": {"app_id": "ca-app-pub-1111111111111111~2222222222", "rewarded_id": "ca-app-pub-1111111111111111/3333333333"},
			"ios": {"app_id": "ca-app-pub-1111111111111111~4444444444", "rewarded_id": "ca-app-pub-1111111111111111/5555555555"}},
		"mua_hang": {"san_pham": ["llq_an_thuy_phu", "llq_ngoc_120", "llq_ngoc_650"]},
	}
	d.merge(extra, true)
	return CauHinhKiemTien.tu_dict(d)


func _profile(extra: Dictionary = {}) -> Dictionary:
	var d := Profile.defaults()
	d["so_luot"] = 3
	d.merge(extra, true)
	return d


func _admob(pl: Dictionary, p: Dictionary) -> AdMobAds:
	var a := AdMobAds.new()
	a.cau_hinh = _cfg()
	a.plugins = pl
	a.profile_override = p
	a.save_profile = false
	a.hen_gio = func(_g: float, _v: Callable) -> void: pass
	return a


## AdMob đã qua UMP (ngoài EEA), khởi tạo xong và tải xong một quảng cáo.
func _admob_san_sang(pl: Dictionary, p: Dictionary) -> AdMobAds:
	var a := _admob(pl, p)
	(pl["consent"] as FakeConsent).status = AdMobAds.Consent.NOT_REQUIRED
	a.request_consent()
	(pl["consent"] as FakeConsent).on_consent_info_updated_success.emit()
	(pl["ads"] as FakeAds).on_initialization_complete.emit({})
	var rw := pl["rewarded"] as FakeRewarded
	rw.on_rewarded_ad_loaded.emit(rw.next_uid)
	return a


func _billing(fb: FakeBilling, p: Dictionary) -> PlayBillingStore:
	var s := PlayBillingStore.new()
	s.cau_hinh = _cfg()
	s.plugin = fb
	s.profile_override = p
	s.save_profile = false
	s.hen_gio = func(_g: float, _v: Callable) -> void: pass
	return s


## Billing đã kết nối, có giá cả ba sản phẩm, không có giao dịch cũ.
func _billing_san_sang(fb: FakeBilling, p: Dictionary) -> PlayBillingStore:
	var s := _billing(fb, p)
	s.khoi_dong()
	fb.connected.emit()
	var details: Array = []
	for pair: Array in [["llq_an_thuy_phu", "79.000 ₫"], ["llq_ngoc_120", "25.000 ₫"], ["llq_ngoc_650", "129.000 ₫"]]:
		details.append({"product_id": pair[0], "one_time_purchase_offer_details_list": [
			{"formatted_price": pair[1], "price_currency_code": "VND", "price_amount_micros": 1}]})
	fb.query_product_details_response.emit({"response_code": 0, "debug_message": "", "product_details": details})
	fb.query_purchases_response.emit({"response_code": 0, "debug_message": "", "purchases": []})
	return s


static func _mua(id: String, token: String, state: int = 1, ack: bool = false) -> Dictionary:
	return {"product_ids": PackedStringArray([id]), "purchase_token": token, "purchase_state": state, "is_acknowledged": ack,
		"order_id": "GPA.1", "quantity": 1}


func _mode(release: bool, cfg: CauHinhKiemTien, plugins: Variant) -> void:
	_loc = TranslationServer.get_locale()
	TranslationServer.set_locale("vi")
	_old_dir = SaveIO.base_dir
	SaveIO.base_dir = DIR
	Profile.reset()
	Profile.data().merge({"so_luot": 3}, true)
	KiemTien.ep_the = KiemTien.THE_RELEASE if release else KiemTien.THE_DEBUG
	KiemTien.ep_cau_hinh = cfg
	KiemTien.ep_plugin = plugins
	KiemTien.mo_url = func(_u: String) -> void: pass


func _done() -> void:
	KiemTien.ep_the = PackedStringArray()
	KiemTien.ep_cau_hinh = null
	KiemTien.ep_plugin = null
	KiemTien.mo_url = Callable()
	Profile.reset()
	Profile.unload()
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR.path_join(f))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	SaveIO.base_dir = _old_dir
	UiKit.clear_cache()
	TranslationServer.set_locale(_loc)


func _mon(t: Object) -> Node:
	var m := (load(MON) as GDScript).new() as Node
	m.name = "Monetization"
	(t as SceneTree).root.add_child(m)
	return m


func _free(t: Object, n: Node) -> void:
	(t as SceneTree).root.remove_child(n)
	n.free()


# --- Cấu hình ------------------------------------------------------------------------------------------------------

## File thật: kiếm tiền thật bật (1.0.1), bán cả ở VN, trần 8, PG, cùng 3 sản phẩm với CuaHang; đang là MÃ THỬ của Google (chủ dự án chưa
## đưa mã thật) → dung_ma_thu → build_phat_hanh.sh chặn bản nộp store.
func test_cau_hinh_file_that_dung_luat_04(t: Object) -> bool:
	var c := CauHinhKiemTien.doc()
	t.eq(c.loi, PackedStringArray(), "kiem_tien.json không lỗi")
	t.check(c.kiem_tien_that, "kiem_tien_that bật (1.0.1)")
	t.check(not c.iap_tat_o_vn, "iap_tat_o_vn = false (chủ dự án 30/10: bán cả ở VN)")
	t.eq(c.tran_ngay, StubAdsProvider.DAILY_CAP, "trần 8 quảng cáo / ngày như Stub (04 §7.1)")
	t.eq(c.max_ad_content_rating, "PG", "max_ad_content_rating PG (04 §7.1)")
	t.check(c.khong_ca_nhan_hoa and not c.child_directed, "không cá nhân hóa, không hướng trẻ em")
	t.eq(c.san_pham, CuaHang.ids(), "sản phẩm = CuaHang (04 §7.2)")
	# Mã AdMob thật (05/11/2026, tài khoản pub-8555407335287438): cùng một nhà xuất bản cho cả hai nền tảng, khớp app-ads.txt của trang giới thiệu.
	for p: String in ["android", "ios"]:
		t.check(c.app_id(p).contains("~") and c.ad_unit(p).contains("/"), "%s: app id ~ và ad unit /" % p)
		t.check(not c.dung_ma_thu(p), "%s: mã thật (nộp store được)" % p)
		t.check(c.app_id(p).begins_with("ca-app-pub-8555407335287438~") and c.ad_unit(p).begins_with("ca-app-pub-8555407335287438/"),
			"%s: đúng nhà xuất bản của app-ads.txt" % p)
	return true


func test_cau_hinh_thieu_khoa_ve_mac_dinh_an_toan(t: Object) -> bool:
	var c := CauHinhKiemTien.tu_dict({})
	t.check(not c.kiem_tien_that, "thiếu cờ → tắt (như 1.0)")
	t.check(not c.iap_tat_o_vn and c.tran_ngay == 8 and c.max_ad_content_rating == "PG", "mặc định")
	t.check(c.loi.size() >= 4, "báo thiếu app id / ad unit")
	t.check(c.dung_ma_thu("android") and c.app_id("ios") != "", "thiếu mã → mã thử (không để trống)")
	c = CauHinhKiemTien.tu_dict({"kiem_tien_that": "co", "quang_cao": {"max_ad_content_rating": "X"}})
	t.check(not c.kiem_tien_that and c.max_ad_content_rating == "PG", "sai kiểu / giá trị → mặc định")
	t.check(c.loi.size() >= 2, "báo sai kiểu")
	var that := _cfg({"mua_hang": {"san_pham": ["llq_ngoc_120"], "ma_cua_hang": {"llq_ngoc_120": {"ios": "vn.llq.ngoc120"}}}})
	t.check(not that.dung_ma_thu("android") and not that.dung_ma_thu("ios"), "mã thật → nộp được")
	t.eq(that.ma_san_pham("llq_ngoc_120", "ios"), "vn.llq.ngoc120", "id store riêng iOS")
	t.eq(that.ma_san_pham("llq_ngoc_120", "android"), "llq_ngoc_120", "Android cùng id")
	t.eq(that.ma_noi_bo("vn.llq.ngoc120", "ios"), "llq_ngoc_120", "id store → id nội bộ")
	t.eq(that.ma_noi_bo("la", "android"), "", "id lạ → rỗng")
	var rieng := CauHinhKiemTien.tu_dict({"quang_cao": {"android": {"app_id": "a~b", "rewarded_id": "x/y",
		"rewarded_theo_diem": {"hoi_sinh": "x/hs"}}}})
	t.eq(rieng.ad_unit("android", "hoi_sinh"), "x/hs", "ad unit riêng cho điểm đặt")
	t.eq(rieng.ad_unit("android", "doi_the"), "x/y", "điểm khác → ad unit chung")
	t.eq(CauHinhKiemTien.nen_tang_may(func(tag: String) -> bool: return tag == "ios"), "ios", "nền tảng iOS")
	return true


# --- Luật chọn provider ------------------------------------------------------------------------------------------------

func test_chon_provider_khong_bao_gio_gia_lap_o_ban_phat_hanh(t: Object) -> bool:
	t.eq(KiemTien.chon(false, true, "android", true, true), {"ads": "stub", "store": "stub"}, "debug → Stub")
	t.eq(KiemTien.chon(true, false, "android", true, true), {"ads": "tat", "store": "tat"}, "release + tắt → như 1.0")
	t.eq(KiemTien.chon(true, true, "android", true, true), {"ads": "admob", "store": "play_billing"}, "Android thật")
	t.eq(KiemTien.chon(true, true, "ios", true, true), {"ads": "admob", "store": "storekit"}, "iOS thật")
	t.eq(KiemTien.chon(true, true, "ios", true, false), {"ads": "admob", "store": "tat"}, "iOS thiếu plugin IOSInAppPurchase → store tắt")
	t.eq(KiemTien.chon(true, true, "android", false, false), {"ads": "tat", "store": "tat"}, "thiếu plugin → tắt, không Stub")
	t.eq(KiemTien.ump_tu_co(PackedStringArray(["--phong=4", "--ump-eea", "--ump-thiet-bi=ABC123"])),
		{"geo": AdMobAds.DebugGeo.EEA, "ids": PackedStringArray(["ABC123"])}, "cờ gỡ lỗi UMP")
	t.eq(KiemTien.ump_tu_co(PackedStringArray())["geo"], AdMobAds.DebugGeo.DISABLED, "không cờ → tắt")
	return true


## Autoload Monetization thật: release + bật + có plugin → AdMobAds + PlayBillingStore; thiếu plugin → Stub TẮT (như 1.0); debug → Stub.
func test_monetization_chon_provider_that_theo_plugin(t: Object) -> bool:
	var fb := FakeBilling.new()
	_mode(true, _cfg(), {"ads": _fake_ads(), "store": fb})
	var m := _mon(t)
	t.check(m.get("ads") is AdMobAds and m.get("store") is PlayBillingStore, "release + plugin → provider thật")
	t.eq(m.call("mo_ta"), "ads=admob store=play_billing", "mô tả")
	t.check(bool(m.call("la_that")), "la_that")
	t.check(KiemTien.hien_khoi_phuc(m.get("store") as Object), "có Khôi phục giao dịch")
	t.check(KiemTien.hien_lua_chon_quang_cao(m.get("ads") as Object), "có Lựa chọn quảng cáo")
	t.check(not bool(m.call("ads_available", "hoi_sinh")), "chưa qua UMP / chưa tải → không mời quảng cáo")
	_free(t, m)
	_done()
	_mode(true, _cfg(), {"ads": {}, "store": null})
	m = _mon(t)
	t.check(m.get("ads") is StubAdsProvider and m.get("store") is StubStoreProvider, "thiếu plugin → Stub")
	t.check(not (m.get("ads") as StubAdsProvider).is_available("hoi_sinh") and not (m.get("store") as StubStoreProvider).is_available(),
		"Stub tắt ở release")
	t.check(not KiemTien.hien_khoi_phuc(m.get("store") as Object) and not KiemTien.hien_lua_chon_quang_cao(m.get("ads") as Object),
		"không Khôi phục / Lựa chọn quảng cáo")
	t.check(not bool(m.call("la_that")), "không thật")
	_free(t, m)
	_done()
	_mode(true, _cfg({"kiem_tien_that": false}), {"ads": _fake_ads(), "store": FakeBilling.new()})
	m = _mon(t)
	t.eq(m.call("mo_ta"), "ads=tat store=tat", "cờ tắt → như 1.0 dù có plugin")
	_free(t, m)
	_done()
	_mode(false, _cfg(), {"ads": _fake_ads(), "store": FakeBilling.new()})
	m = _mon(t)
	t.eq(m.call("mo_ta"), "ads=stub store=stub", "debug → Stub giả lập dù có plugin")
	t.check(bool(m.call("ads_available", "hoi_sinh")), "debug: Stub bật")
	_free(t, m)
	_done()
	return true


# --- AdMobAds -------------------------------------------------------------------------------------------------------------

## EEA: UMP cập nhật → cần form → tải form → hiện → đóng (OBTAINED) → cấu hình PG → initialize → tải quảng cáo (npa=1). Trước đó không tải.
func test_admob_ump_truoc_moi_yeu_cau_quang_cao(t: Object) -> bool:
	var pl := _fake_ads()
	var p := _profile()
	var a := _admob(pl, p)
	var co := pl["consent"] as FakeConsent
	var ump := pl["ump"] as FakeUmp
	var rw := pl["rewarded"] as FakeRewarded
	var ads := pl["ads"] as FakeAds
	co.status = AdMobAds.Consent.REQUIRED
	co.form = true
	a.ump_debug_geography = AdMobAds.DebugGeo.EEA
	a.ump_test_device_ids = PackedStringArray(["HASH1"])
	a.request_consent()
	t.eq(co.updates.size(), 1, "hỏi UMP một lần")
	t.eq((co.updates[0] as Dictionary)["consent_debug_settings"], {"debug_geography": 1, "test_device_hashed_ids": {0: "HASH1"}},
		"gỡ lỗi EEA + máy thử")
	co.on_consent_info_updated_success.emit()
	t.eq(ump.calls, ["load"], "cần form → tải form")
	ump.on_consent_form_load_success_listener.emit(7)
	t.eq(ump.calls, ["load", "show:7"], "hiện form")
	t.check(ads.calls.is_empty() and rw.loads.is_empty(), "form chưa đóng: không khởi tạo, không tải quảng cáo")
	t.check(not a.is_available("hoi_sinh"), "không mời quảng cáo")
	co.status = AdMobAds.Consent.OBTAINED
	ump.on_consent_form_dismissed.emit(7, {})
	t.eq(ads.calls[0], ["config", {"max_ad_content_rating": "PG", "tag_for_child_directed_treatment": 0,
		"tag_for_under_age_of_consent": -1}, PackedStringArray()], "RequestConfiguration PG, không hướng trẻ em")
	t.eq(ads.calls[1], ["initialize"], "rồi mới initialize")
	t.check(rw.loads.is_empty(), "chưa tải trước khi khởi tạo xong")
	ads.on_initialization_complete.emit({})
	t.eq(rw.loads.size(), 1, "tải một quảng cáo")
	t.eq(rw.loads[0][0], "ca-app-pub-1111111111111111/3333333333", "ad unit Android từ cấu hình")
	t.eq((rw.loads[0][1] as Dictionary)["extras"], {"npa": "1"}, "không cá nhân hóa (npa=1)")
	t.check(not a.is_available("hoi_sinh"), "đang tải: chưa mời")
	rw.on_rewarded_ad_loaded.emit(rw.next_uid)
	t.check(a.is_available("hoi_sinh") and a.is_loaded(), "tải xong → có nút")
	a.free()
	return true


func test_admob_khong_duoc_yeu_cau_thi_khong_tai(t: Object) -> bool:
	var pl := _fake_ads()
	var a := _admob(pl, _profile())
	(pl["consent"] as FakeConsent).status = AdMobAds.Consent.UNKNOWN
	a.request_consent()
	(pl["consent"] as FakeConsent).on_consent_info_updated_failure.emit({"error_code": 2, "message": "no network"})
	t.eq(a.trang_thai, "khong_duoc", "UMP lỗi + chưa có đồng ý → không được yêu cầu quảng cáo")
	t.check((pl["ads"] as FakeAds).calls.is_empty() and (pl["rewarded"] as FakeRewarded).loads.is_empty(), "không khởi tạo / tải")
	t.check(a.loi_cuoi.contains("no network"), "ghi lỗi")
	a.free()
	# Không đủ singleton → tắt hẳn.
	var thieu := _fake_ads()
	thieu.erase("ump")
	var b := _admob(thieu, _profile())
	t.check(not b.is_on() and not b.is_available("hoi_sinh"), "thiếu singleton → tắt")
	var got: Array = []
	b.rewarded.connect(func(pl2: String, ok: bool) -> void: got.append([pl2, ok]))
	b.show_rewarded("hoi_sinh")
	t.eq(got, [["hoi_sinh", false]], "show trả false ngay")
	b.free()
	return true


## Thưởng chỉ khi SDK báo đã xem hết (earned) rồi đóng; đóng sớm / hiện lỗi → không thưởng, không đếm. Xong → tải cái kế.
func test_admob_chi_thuong_khi_xem_het(t: Object) -> bool:
	var pl := _fake_ads()
	var p := _profile()
	var a := _admob_san_sang(pl, p)
	var rw := pl["rewarded"] as FakeRewarded
	var got: Array = []
	a.rewarded.connect(func(pl2: String, ok: bool) -> void: got.append([pl2, ok]))
	var uid := rw.next_uid
	a.show_rewarded("hoi_sinh")
	t.eq(rw.shows, [uid], "hiện quảng cáo đã tải")
	t.check(a.is_showing() and not a.is_available("thuong_them"), "đang hiện: không mời cái khác")
	rw.on_rewarded_ad_user_earned_reward.emit(uid, {"amount": 1, "type": "reward"})
	t.eq(got, [], "chưa đóng: chưa trả")
	rw.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	t.eq(got, [["hoi_sinh", true]], "xem hết + đóng → thưởng")
	t.eq(a.watched_today(), 1, "đếm trần")
	t.check(rw.destroyed.has(uid) and rw.loads.size() == 2, "hủy cái cũ, tải cái kế")
	rw.on_rewarded_ad_loaded.emit(rw.next_uid)
	uid = rw.next_uid
	a.show_rewarded("doi_the")
	rw.on_rewarded_ad_dismissed_full_screen_content.emit(uid)
	t.eq(got[1], ["doi_the", false], "đóng sớm → không thưởng")
	t.eq(a.watched_today(), 1, "không đếm")
	rw.on_rewarded_ad_loaded.emit(rw.next_uid)
	uid = rw.next_uid
	a.show_rewarded("ruong_ngay")
	rw.on_rewarded_ad_failed_to_show_full_screen_content.emit(uid, {"code": 1, "message": "x"})
	t.eq(got[2], ["ruong_ngay", false], "hiện lỗi → không thưởng")
	t.check(not a.is_showing(), "thôi hiện")
	t.check(not a.is_available("ruong_ngay"), "chưa tải lại xong → không mời")
	a.free()
	return true


func test_admob_tran_ngay_an_thuy_phu_va_thu_lai(t: Object) -> bool:
	var pl := _fake_ads()
	var p := _profile({"quang_cao_hom_nay": {"ngay": StubAdsProvider.today(), "so": 8}})
	var a := _admob_san_sang(pl, p)
	t.check(not a.is_available("hoi_sinh"), "hết trần 8 → không mời")
	p["quyen_mua"] = [CuaHang.AN_THUY_PHU]
	t.check(a.is_available("hoi_sinh"), "Ấn Thủy Phủ: bỏ trần")
	var got: Array = []
	a.rewarded.connect(func(pl2: String, ok: bool) -> void: got.append([pl2, ok]))
	a.show_rewarded("hoi_sinh")
	t.eq(got, [["hoi_sinh", true]], "Ấn Thủy Phủ: thưởng ngay")
	t.eq((pl["rewarded"] as FakeRewarded).shows, [], "không hiện quảng cáo")
	a.free()
	# Tải lỗi → hẹn thử lại 15 s, 30 s (phần tử cuối lặp lại); gọi việc đã hẹn → tải lại.
	var pl2 := _fake_ads()
	var b := _admob_san_sang(pl2, _profile())
	var rw := pl2["rewarded"] as FakeRewarded
	b.show_rewarded("hoi_sinh")
	rw.on_rewarded_ad_dismissed_full_screen_content.emit(rw.next_uid)
	var hen: Array = []
	b.hen_gio = func(g: float, v: Callable) -> void: hen.append([g, v])
	rw.on_rewarded_ad_failed_to_load.emit(rw.next_uid, {"code": 3, "message": "No fill"})
	rw.on_rewarded_ad_failed_to_load.emit(rw.next_uid, {})   # uid cũ đã hủy → bỏ qua
	t.eq(hen.size(), 1, "hẹn một lần")
	t.eq(float(hen[0][0]), 15.0, "lần 1: 15 s")
	var n := rw.loads.size()
	(hen[0][1] as Callable).call()
	t.eq(rw.loads.size(), n + 1, "hết giờ → tải lại")
	rw.on_rewarded_ad_failed_to_load.emit(rw.next_uid, {"message": "No fill"})
	rw.on_rewarded_ad_failed_to_load.emit(rw.next_uid, {})
	(hen[1][1] as Callable).call()
	rw.on_rewarded_ad_failed_to_load.emit(rw.next_uid, {"message": "No fill"})
	t.eq([float(hen[1][0]), float(hen[2][0])], [30.0, 30.0], "lần 2, 3: 30 s (lặp phần tử cuối)")
	t.check(not b.is_available("hoi_sinh"), "không có quảng cáo → không mời")
	b.free()
	return true


func test_admob_lua_chon_quang_cao_chi_khi_ump_doi(t: Object) -> bool:
	var pl := _fake_ads()
	var a := _admob_san_sang(pl, _profile())
	var co := pl["consent"] as FakeConsent
	co.privacy = AdMobAds.PrivacyOptions.NOT_REQUIRED
	t.check(not a.can_show_privacy_options(), "ngoài EEA: không cần")
	a.show_privacy_options()
	t.eq((pl["ump"] as FakeUmp).calls, [], "không mở form")
	co.privacy = AdMobAds.PrivacyOptions.REQUIRED
	t.check(a.can_show_privacy_options(), "EEA: có")
	a.show_privacy_options()
	t.eq((pl["ump"] as FakeUmp).calls, ["privacy"], "mở form tùy chọn quyền riêng tư")
	a.free()
	return true


# --- PlayBillingStore ---------------------------------------------------------------------------------------------------

func test_play_billing_ket_noi_lay_gia_that(t: Object) -> bool:
	var fb := FakeBilling.new()
	var p := _profile()
	var s := _billing(fb, p)
	t.check(s.is_available() and not s.co_san_pham("llq_ngoc_120"), "chưa kết nối: có store, chưa có giá")
	t.eq(s.price_text("llq_ngoc_120"), "", "chưa có giá")
	s.purchase("llq_ngoc_120")
	t.eq(s.ly_do_cuoi, "chua_san_sang", "mua khi chưa có giá → chưa sẵn sàng")
	s.khoi_dong()
	t.eq(fb.named("init").size() + fb.named("start").size(), 2, "initPlugin + startConnection")
	fb.connected.emit()
	t.eq(fb.named("details")[0], ["details", PackedStringArray(["llq_an_thuy_phu", "llq_ngoc_120", "llq_ngoc_650"]), "inapp"], "hỏi giá 3 sản phẩm")
	t.eq(fb.named("purchases").size(), 1, "hỏi giao dịch dở")
	var ready: Array = []
	s.products_ready.connect(func(l: Array) -> void: ready.append(l))
	fb.query_product_details_response.emit({"response_code": 0, "product_details": [
		{"product_id": "llq_ngoc_120", "one_time_purchase_offer_details_list": [{"formatted_price": "25.000 ₫", "price_currency_code": "VND"}]},
		{"product_id": "khac", "one_time_purchase_offer_details_list": [{"formatted_price": "1 ₫"}]}]})
	t.eq(ready, [[{"id": "llq_ngoc_120", "price_text": "25.000 ₫"}]], "giá thật đã định dạng; bỏ sản phẩm lạ")
	t.eq(s.price_text("llq_ngoc_120"), "25.000 ₫", "price_text")
	t.eq(s.storefront_country(), "VN", "VND → storefront VN (04 §7.2)")
	t.eq(PlayBillingStore.gia_tu_chi_tiet({"one_time_purchase_offer_details": {"formatted_price": "$0.99", "price_currency_code": "USD"}}),
		{"text": "$0.99", "currency": "USD"}, "định dạng cũ (một dict)")
	var hen: Array = []
	s.hen_gio = func(g: float, v: Callable) -> void: hen.append([g, v])
	fb.disconnected.emit()
	t.check(not s.ket_noi and hen.size() == 1, "mất kết nối → hẹn nối lại")
	(hen[0][1] as Callable).call()
	t.eq(fb.named("start").size(), 2, "nối lại")
	s.free()
	return true


## Tiêu hao: PURCHASED → +120 ngọc đúng một lần cho mỗi token (Play báo lại / truy vấn lại không cấp thêm) → consume → finished true.
func test_play_billing_tieu_hao_cap_mot_lan_moi_token(t: Object) -> bool:
	var fb := FakeBilling.new()
	var p := _profile({"ngoc_trai": 0})
	var s := _billing_san_sang(fb, p)
	var fin: Array = []
	s.purchase_finished.connect(func(id: String, ok: bool) -> void: fin.append([id, ok]))
	s.purchase("llq_ngoc_120")
	t.eq(fb.named("purchase")[0], ["purchase", "llq_ngoc_120", "", "", false], "mở luồng mua của Play")
	t.check(s.is_pending(), "đang mua")
	t.eq(int(p["ngoc_trai"]), 0, "chưa cấp trước khi Play báo")
	fb.on_purchase_updated.emit({"response_code": 0, "purchases": [_mua("llq_ngoc_120", "tok1")]})
	t.eq(int(p["ngoc_trai"]), 120, "+120 ngọc")
	t.eq(fb.named("consume"), [["consume", "tok1"]], "consume token")
	t.eq(fin, [["llq_ngoc_120", true]], "purchase_finished true")
	t.check(not s.is_pending() and s.da_cap_token("tok1"), "xong, nhớ token")
	fb.query_purchases_response.emit({"response_code": 0, "purchases": [_mua("llq_ngoc_120", "tok1")]})   # consume chưa xong, mở lại app
	t.eq(int(p["ngoc_trai"]), 120, "cùng token: không cấp lại")
	t.eq(fb.named("consume").size(), 2, "consume lại")
	fb.consume_purchase_response.emit({"response_code": 6, "debug_message": "err", "token": "tok1"})
	t.eq(int(p["ngoc_trai"]), 120, "consume lỗi: không đụng ngọc")
	s.free()
	return true


func test_play_billing_khong_tieu_hao_acknowledge_va_khoi_phuc(t: Object) -> bool:
	var fb := FakeBilling.new()
	var p := _profile({"ngoc_trai": 0})
	var s := _billing_san_sang(fb, p)
	var fin: Array = []
	s.purchase_finished.connect(func(id: String, ok: bool) -> void: fin.append([id, ok]))
	s.purchase(CuaHang.AN_THUY_PHU)
	fb.on_purchase_updated.emit({"response_code": 0, "purchases": [_mua(CuaHang.AN_THUY_PHU, "tokA")]})
	t.check(s.owns(CuaHang.AN_THUY_PHU) and int(p["ngoc_trai"]) == 300, "quyền + 300 ngọc")
	t.check((p["trang_phuc_co"] as Array).has("tp_long_vuong"), "trang phục Long Vương Giáp")
	t.eq(fb.named("ack"), [["ack", "tokA"]], "acknowledge (Play hoàn tiền nếu không)")
	t.eq(fb.named("consume"), [], "không consume đồ không tiêu hao")
	s.purchase(CuaHang.AN_THUY_PHU)
	t.eq(s.ly_do_cuoi, "da_co", "đã có → không mở Play")
	t.eq(fb.named("purchase").size(), 1, "không mua lại")
	# Máy mới: hồ sơ trống, Khôi phục → Play trả giao dịch đã acknowledge → cấp lại quyền, không thêm acknowledge.
	var fb2 := FakeBilling.new()
	var p2 := _profile({"ngoc_trai": 0})
	var s2 := _billing_san_sang(fb2, p2)
	var rest: Array = []
	s2.restored.connect(func(ids: Array) -> void: rest.append(ids))
	s2.restore()
	t.eq(fb2.named("purchases").size(), 2, "khôi phục = hỏi lại Play")
	fb2.query_purchases_response.emit({"response_code": 0, "purchases": [_mua(CuaHang.AN_THUY_PHU, "tokA", 1, true)]})
	t.eq(rest, [[CuaHang.AN_THUY_PHU]], "restored([Ấn Thủy Phủ])")
	t.check(s2.owns(CuaHang.AN_THUY_PHU), "quyền về máy mới")
	t.eq(fb2.named("ack"), [], "đã acknowledge → không gửi lại")
	s.free()
	s2.free()
	return true


## Chờ thanh toán (PENDING) → purchase_pending, KHÔNG cấp; Play báo xong sau (cả khi Cửa hàng đã đóng) → cấp. Hủy / lỗi → false.
func test_play_billing_cho_thanh_toan_huy_va_loi(t: Object) -> bool:
	var fb := FakeBilling.new()
	var p := _profile({"ngoc_trai": 0})
	var s := _billing_san_sang(fb, p)
	var fin: Array = []
	var pend: Array = []
	s.purchase_finished.connect(func(id: String, ok: bool) -> void: fin.append([id, ok, s.ly_do_cuoi]))
	s.purchase_pending.connect(func(id: String) -> void: pend.append(id))
	s.purchase("llq_ngoc_650")
	fb.on_purchase_updated.emit({"response_code": 0, "purchases": [_mua("llq_ngoc_650", "tokP", 2)]})
	t.eq(pend, ["llq_ngoc_650"], "chờ thanh toán")
	t.eq(int(p["ngoc_trai"]), 0, "chưa cấp")
	t.check(not s.is_pending() and s.dang_cho() == PackedStringArray(["llq_ngoc_650"]), "người chơi mua tiếp được; nhớ giao dịch chờ")
	t.eq(fb.named("consume"), [], "không consume giao dịch chờ")
	fb.on_purchase_updated.emit({"response_code": 0, "purchases": [_mua("llq_ngoc_650", "tokP", 1)]})
	t.eq(int(p["ngoc_trai"]), 650, "thanh toán xong → +650")
	t.eq(fin, [], "không purchase_finished cho lượt mua đã trả về (Shop đã báo chờ)")
	s.purchase("llq_ngoc_120")
	fb.on_purchase_updated.emit({"response_code": 1, "purchases": []})
	t.eq(fin, [["llq_ngoc_120", false, "huy"]], "người chơi hủy")
	fb.purchase_result = {"response_code": 3, "debug_message": "Billing unavailable"}
	s.purchase("llq_ngoc_120")
	t.eq(fin[1], ["llq_ngoc_120", false, "loi"], "Play không mở được luồng mua")
	fb.purchase_result = {"response_code": 0}
	s.purchase("llq_ngoc_120")
	fb.on_purchase_updated.emit({"response_code": 6, "purchases": []})
	t.eq(fin[2], ["llq_ngoc_120", false, "loi"], "lỗi khác")
	t.eq(int(p["ngoc_trai"]), 650, "không cấp khi hủy / lỗi")
	# ITEM_ALREADY_OWNED (lần trước consume dở) → hỏi lại Play → cấp theo token mới → finished true
	s.purchase("llq_ngoc_120")
	fb.on_purchase_updated.emit({"response_code": 7, "purchases": []})
	fb.query_purchases_response.emit({"response_code": 0, "purchases": [_mua("llq_ngoc_120", "tokO")]})
	t.eq(fin[3], ["llq_ngoc_120", true, ""], "đã sở hữu → xử lý giao dịch dở → true")
	t.eq(int(p["ngoc_trai"]), 770, "+120 một lần")
	s.free()
	return true


# --- StoreKitStore (iOS — plugin IOSInAppPurchase, hrk4649 v0.4.0; ở đây dùng plugin giả) -------------------------------------

func _storekit(p: Dictionary) -> Array:
	var sk := FakeStoreKit.new()
	var s := StoreKitStore.new()
	s.cau_hinh = _cfg()
	s.plugin = sk
	s.noi_tre = false
	s.profile_override = p
	s.save_profile = false
	s.khoi_dong()
	return [s, sk]


func _gd(id: String, ma_gd: String, ket_qua: String = "success") -> Dictionary:
	return {"request": "purchase", "result": ket_qua, "productID": id, "json": JSON.stringify({"transactionId": ma_gd, "productId": id})}


func _gia_sk(sk: FakeStoreKit) -> void:
	sk.response.emit("products", {"result": "success", "products": [
		{"id": "llq_ngoc_120", "displayPrice": "25.000 ₫"}, {"id": "llq_ngoc_650", "displayPrice": "129.000 ₫"},
		{"id": CuaHang.AN_THUY_PHU, "displayPrice": "79.000 ₫"}]})


func test_storekit_khoi_dong_hoi_gia_va_quyen_hien_hanh(t: Object) -> bool:
	var p := _profile({"ngoc_trai": 0})
	var r := _storekit(p)
	var s: StoreKitStore = r[0]
	var sk: FakeStoreKit = r[1]
	var ten: Array = sk.calls.map(func(c: Array) -> String: return c[0])
	t.eq(ten, ["startUpdateTask", "products", "proceedUnfinishedTransactions", "transactionCurrentEntitlements"], "thứ tự request lúc mở")
	t.eq(sk.named("products")[0][1], {"productIDs": ["llq_an_thuy_phu", "llq_ngoc_120", "llq_ngoc_650"]}, "hỏi giá 3 sản phẩm một lần")
	_gia_sk(sk)
	t.eq(s.price_text("llq_ngoc_120"), "25.000 ₫", "giá StoreKit")
	t.eq(s.storefront_country(), "VN", "₫ → VN")
	sk.response.emit("transactionCurrentEntitlements", {"result": "success", "transactions": [
		{"productID": CuaHang.AN_THUY_PHU}, {"productID": "llq_ngoc_120"}]})
	t.check(s.owns(CuaHang.AN_THUY_PHU) and int(p["ngoc_trai"]) == 300, "quyền hiện hành của Apple → cấp Ấn Thủy Phủ về máy")
	t.eq(int(p["ngoc_trai"]), 300, "hàng tiêu hao trong danh sách quyền không cấp lại")
	s.free()
	return true


func test_storekit_mua_tieu_hao_cap_mot_lan_moi_giao_dich(t: Object) -> bool:
	var p := _profile({"ngoc_trai": 0})
	var r := _storekit(p)
	var s: StoreKitStore = r[0]
	var sk: FakeStoreKit = r[1]
	s.purchase("llq_ngoc_650")
	t.eq(s.ly_do_cuoi, "chua_san_sang", "chưa có giá → không mua")
	_gia_sk(sk)
	var fin: Array = []
	s.purchase_finished.connect(func(id: String, ok: bool) -> void: fin.append([id, ok, s.ly_do_cuoi]))
	s.purchase("llq_ngoc_120")
	t.eq(sk.calls[-1], ["purchase", {"productID": "llq_ngoc_120"}], "request purchase")
	t.check(s.is_pending(), "đang mua")
	sk.response.emit("purchase", _gd("llq_ngoc_120", "2000000001"))
	t.eq(fin[0], ["llq_ngoc_120", true, ""], "success → true")
	t.eq(int(p["ngoc_trai"]), 120, "+120")
	sk.response.emit("purchase", _gd("llq_ngoc_120", "2000000001"))
	t.eq(int(p["ngoc_trai"]), 120, "cùng transactionId báo lại (updates / unfinished) → không cấp lần hai")
	sk.response.emit("purchase", _gd("llq_ngoc_120", "2000000002"))
	t.eq(int(p["ngoc_trai"]), 240, "giao dịch mới ngoài lúc bấm mua (Hỏi mua được duyệt) → cấp")
	t.eq(fin.size(), 1, "giao dịch ngoài lúc bấm không báo purchase_finished")
	s.free()
	return true


func test_storekit_cho_huy_loi_hoan_tien(t: Object) -> bool:
	var p := _profile({"ngoc_trai": 0})
	var r := _storekit(p)
	var s: StoreKitStore = r[0]
	var sk: FakeStoreKit = r[1]
	_gia_sk(sk)
	var fin: Array = []
	var pend: Array = []
	s.purchase_finished.connect(func(id: String, ok: bool) -> void: fin.append([id, ok, s.ly_do_cuoi]))
	s.purchase_pending.connect(func(id: String) -> void: pend.append(id))
	s.purchase("llq_ngoc_120")
	sk.response.emit("purchase", {"request": "purchase", "productID": "llq_ngoc_120", "result": "pending"})
	t.eq(pend, ["llq_ngoc_120"], "Hỏi mua (Ask to Buy) → chờ")
	t.check(not s.is_pending(), "chờ duyệt không khóa nút mua")
	s.purchase("llq_ngoc_120")
	sk.response.emit("purchase", {"request": "purchase", "productID": "llq_ngoc_120", "result": "userCancelled"})
	t.eq(fin[0], ["llq_ngoc_120", false, "huy"], "userCancelled → hủy")
	s.purchase("llq_ngoc_120")
	sk.response.emit("purchase", {"request": "purchase", "result": "error", "error": "Network"})
	t.eq(fin[1], ["llq_ngoc_120", false, "loi"], "lỗi không kèm productID → gán cho món đang mua")
	sk.ket_qua = 1
	s.purchase("llq_ngoc_120")
	t.eq(fin[2], ["llq_ngoc_120", false, "loi"], "plugin từ chối request → lỗi ngay")
	t.check(not s.is_pending(), "không kẹt trạng thái đang mua")
	t.eq(int(p["ngoc_trai"]), 0, "không cấp khi chờ / hủy / lỗi")
	sk.ket_qua = 0
	sk.response.emit("purchase", _gd(CuaHang.AN_THUY_PHU, "2000000009"))
	t.check(s.owns(CuaHang.AN_THUY_PHU), "mua Ấn Thủy Phủ")
	sk.response.emit("purchase", _gd(CuaHang.AN_THUY_PHU, "2000000009", "revoked"))
	t.check(not s.owns(CuaHang.AN_THUY_PHU), "hoàn tiền → bỏ quyền")
	s.free()
	return true


func test_storekit_khoi_phuc_qua_app_store_sync(t: Object) -> bool:
	var p := _profile({"ngoc_trai": 0})
	var r := _storekit(p)
	var s: StoreKitStore = r[0]
	var sk: FakeStoreKit = r[1]
	var rest: Array = []
	s.restored.connect(func(ids: Array) -> void: rest.append(ids))
	s.restore()
	t.eq(sk.calls[-1][0], "appStoreSync", "Khôi phục = AppStore.sync")
	s.restore()
	t.eq(sk.named("appStoreSync").size(), 1, "bấm hai lần không gọi sync hai lần")
	sk.response.emit("appStoreSync", {"result": "success"})
	t.eq(sk.calls[-1][0], "transactionCurrentEntitlements", "sync xong → hỏi quyền hiện hành")
	sk.response.emit("transactionCurrentEntitlements", {"result": "success", "transactions": [
		{"productID": CuaHang.AN_THUY_PHU}]})
	t.eq(rest, [[CuaHang.AN_THUY_PHU]], "restored")
	t.check(s.owns(CuaHang.AN_THUY_PHU), "cấp lại về máy")
	s.restore()
	sk.response.emit("appStoreSync", {"result": "error", "error": "userCancelled"})
	t.eq(rest[-1], [], "sync lỗi → restored rỗng")
	t.eq(s.ly_do_cuoi, "loi", "lý do lỗi")
	s.free()
	return true


# --- Màn Shop / Cài đặt với provider thật ------------------------------------------------------------------------------

## Shop + PlayBillingStore (tự cấp): không dải "Bản thử", nút ghi giá của store, mua xong ngọc cộng MỘT lần (Shop không cấp lại), chờ thanh
## toán / hủy báo đúng chữ. Store chưa trả giá → "…" và khóa nút.
func test_shop_store_that_gia_store_khong_cap_lai(t: Object) -> bool:
	_mode(true, _cfg(), null)
	Profile.data()["ngoc_trai"] = 0
	var fb := FakeBilling.new()
	var s := PlayBillingStore.new()
	s.cau_hinh = _cfg()
	s.plugin = fb
	s.save_profile = false
	s.hen_gio = func(_g: float, _v: Callable) -> void: pass
	(t as SceneTree).root.add_child(s)
	var shop := Shop.new()
	shop.store = s
	(t as SceneTree).root.add_child(shop)
	if not shop.is_node_ready():
		shop.call("_ready")
	var dai := shop.find_child("DaiBanThu", true, false) as Control
	t.check(dai != null and not dai.visible, "store thật: không dải Bản thử")
	var b := shop.find_child("Mua_llq_ngoc_120", true, false) as Button
	t.check(b.text == "…" and b.disabled, "chưa có giá: … và khóa")
	s.khoi_dong()
	fb.connected.emit()
	fb.query_product_details_response.emit({"response_code": 0, "product_details": [
		{"product_id": "llq_ngoc_120", "one_time_purchase_offer_details_list": [{"formatted_price": "25.000 ₫", "price_currency_code": "VND"}]}]})
	t.check(b.text == "25.000 ₫" and not b.disabled, "giá thật của store")
	b.pressed.emit()
	fb.on_purchase_updated.emit({"response_code": 0, "purchases": [_mua("llq_ngoc_120", "tS")]})
	t.eq(int(Profile.data()["ngoc_trai"]), 120, "+120 một lần (provider cấp, Shop không cấp lại)")
	t.check(shop.toast_text().contains("120"), "báo đã nhận")
	b.pressed.emit()
	fb.on_purchase_updated.emit({"response_code": 0, "purchases": [_mua("llq_ngoc_120", "tP", 2)]})
	t.check(shop.toast_text().begins_with("Đang chờ thanh toán"), "báo chờ thanh toán")
	b.pressed.emit()
	fb.on_purchase_updated.emit({"response_code": 1, "purchases": []})
	t.check(shop.toast_text().begins_with("Đã hủy"), "báo hủy")
	_free(t, shop)
	_free(t, s)
	_done()
	return true


func test_cai_dat_ban_that_co_khoi_phuc_va_lua_chon_quang_cao(t: Object) -> bool:
	var pl := _fake_ads()
	var fb := FakeBilling.new()
	_mode(true, _cfg(), {"ads": pl, "store": fb})
	var m := _mon(t)
	var st := Settings.new()
	st.store = m.get("store") as Object
	st.ads = m.get("ads") as Object
	(t as SceneTree).root.add_child(st)
	if not st.is_node_ready():
		st.call("_ready")
	t.check(st.find_child("NutKhoiPhuc", true, false) != null, "có Khôi phục giao dịch")
	var nut := st.find_child("NutDongYQuangCao", true, false) as Button
	t.check(nut != null, "có Lựa chọn quảng cáo")
	t.check(st.find_child("KhongThuThap", true, false) == null, "không dòng 'không thu thập dữ liệu'")
	(pl["consent"] as FakeConsent).privacy = AdMobAds.PrivacyOptions.REQUIRED
	nut.pressed.emit()
	t.eq((pl["ump"] as FakeUmp).calls, ["privacy"], "EEA: mở form tùy chọn UMP")
	_free(t, st)
	_free(t, m)
	_done()
	return true


# --- Build: một nguồn mã ---------------------------------------------------------------------------------------------------

## project.godot [admob] (plugin iOS của Poing đọc) phải khớp kiem_tien.json — lệch thì chạy tools/dong_bo_kiem_tien.gd.
func test_project_godot_admob_khop_kiem_tien_json(t: Object) -> bool:
	var dong_bo := load(DONG_BO) as GDScript
	var text := FileAccess.get_file_as_string("res://project.godot")
	var c := CauHinhKiemTien.doc()
	t.eq(dong_bo.call("ap_dung", text, c), text, "project.godot [admob] khớp kiem_tien.json")
	t.eq(ProjectSettings.get_setting("admob/general/ios/app_id", ""), c.app_id("ios"), "app id iOS")
	t.eq(bool(ProjectSettings.get_setting("admob/general/ios/enabled", false)), c.kiem_tien_that, "iOS bật theo cờ")
	t.eq(bool(ProjectSettings.get_setting("admob/general/android/enabled", true)), false, "Android của Poing tắt (llq_kiem_tien lo)")
	var doi := dong_bo.call("ap_dung", text, CauHinhKiemTien.tu_dict({"kiem_tien_that": false, "quang_cao": {"ios": {"app_id": "ca-app-pub-9~9",
		"rewarded_id": "x/y"}}})) as String
	t.check(doi.contains('general/ios/app_id="ca-app-pub-9~9"') and doi.contains("general/ios/enabled=false"), "đổi đúng dòng")
	t.eq(doi.split("\n").size(), text.split("\n").size(), "giữ mọi dòng khác (chú thích)")
	# Plugin Poing đủ khóa → không tự ProjectSettings.save() (lệnh đó xóa chú thích project.godot).
	for k: String in ["general/android/enabled", "general/android/app_id", "general/android/enable_r8_optimization",
			"general/android/disable_initialization_optimization", "general/android/disable_ad_loading_optimization",
			"general/ios/enabled", "general/ios/app_id", "mediation/vungle"]:
		t.check(ProjectSettings.has_setting("admob/" + k), "có admob/%s" % k)
	return true


## Luật bật export Android (addons/llq_kiem_tien): chỉ Gradle + release + kiem_tien_that — preset debug của Pixel 3 không đổi.
func test_export_android_chi_bat_o_gradle_release(t: Object) -> bool:
	var ex := load(EXPORT) as GDScript
	t.check(ex != null, "nạp được export plugin")
	if ex == null:
		return true
	var on := {"kiem_tien_that": true}
	t.check(bool(ex.call("bat", true, false, on)), "Gradle + release + bật")
	t.check(not bool(ex.call("bat", false, false, on)), "không Gradle (preset Android / HieuNang) → tắt")
	t.check(not bool(ex.call("bat", true, true, on)), "debug → tắt")
	t.check(not bool(ex.call("bat", true, false, {"kiem_tien_that": false})), "cờ tắt → tắt")
	var raw := JSON.parse_string(FileAccess.get_file_as_string(CauHinhKiemTien.DUONG_DAN)) as Dictionary
	t.eq(ex.call("app_id_android", raw), CauHinhKiemTien.doc().app_id("android"), "APPLICATION_ID = kiem_tien.json")
	for f: String in ["res://addons/admob/android/bin/ads/libs/poing-godot-admob-ads-release.aar",
			"res://addons/admob/android/bin/ads/libs/poing-godot-admob-core-release.aar",
			"res://addons/GodotGooglePlayBilling/bin/release/GodotGooglePlayBilling-release.aar"]:
		t.check(FileAccess.file_exists(f), "có " + f.get_file())
	return true
