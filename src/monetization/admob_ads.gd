class_name AdMobAds
extends Node
## AdsProvider THẬT (1.0.1, story 008; docs/07 §11, §14; 04 §7.1) — quảng cáo thưởng Google AdMob qua plugin Poing Studios v5.1.0
## (singleton Android / iOS `PoingGodotAdMob*`). Cùng giao diện với StubAdsProvider: `is_available(placement)`, `show_rewarded(placement)`
## → `rewarded(placement, ok)` rồi `finished(placement)`, `is_showing()`, `watched_today()`, `request_consent()`,
## `can_show_privacy_options()`, `show_privacy_options()`.
##
## Luồng (Google UMP trước mọi yêu cầu quảng cáo, 07 §11):
##   request_consent() → ConsentInformation.update(params) → thành công: cần form (REQUIRED + có form) → UMP.load_consent_form → show(uid)
##   → đóng form → nếu được yêu cầu quảng cáo (NOT_REQUIRED | OBTAINED) → set_request_configuration(PG, child_directed) → initialize()
##   → on_initialization_complete → tải 1 quảng cáo thưởng (extras `npa=1` khi `khong_ca_nhan_hoa`) → sẵn sàng.
## Không có quảng cáo đã tải → `is_available` false → giao diện ẩn nút (không bao giờ mời xem một quảng cáo chưa có). Tải lỗi → thử lại
## sau `thu_lai_giay` (15 s, 30 s, … 300 s). Xem xong / đóng → tải cái kế. Thưởng chỉ khi SDK báo `user_earned_reward` (đóng sớm = không thưởng).
## Trần 8/ngày và Ấn Thủy Phủ y như Stub (04 §7.1–7.2): cùng khóa hồ sơ `quang_cao_hom_nay`; có Ấn Thủy Phủ → thưởng ngay, không xem.
## Không ATT (iOS): quảng cáo không cá nhân hóa, không theo dõi (07 §14.4).
##
## Test: truyền singleton giả qua `plugins` ({"ads", "rewarded", "consent", "ump"} → Object có cùng hàm / tín hiệu), `hen_gio` thay timer.
## Ví dụ:
##   var a := AdMobAds.new(); a.cau_hinh = KiemTien.cau_hinh(); a.plugins = AdMobAds.tu_engine(); add_child(a); a.request_consent()

signal rewarded(placement: String, ok: bool)
signal finished(placement: String)
## Trạng thái đồng ý / tải đổi (giao diện Cài đặt cập nhật nút "Lựa chọn quảng cáo").
signal trang_thai_doi

const SINGLETON := {
	"ads": "PoingGodotAdMob",
	"rewarded": "PoingGodotAdMobRewardedAd",
	"consent": "PoingGodotAdMobConsentInformation",
	"ump": "PoingGodotAdMobUserMessagingPlatform",
}
## UMP ConsentStatus / PrivacyOptionsRequirementStatus (Google UMP; plugin trả int).
enum Consent { UNKNOWN, NOT_REQUIRED, REQUIRED, OBTAINED }
enum PrivacyOptions { UNKNOWN, NOT_REQUIRED, REQUIRED }
## DebugGeography của UMP (chỉ dùng với mã thử): 0 tắt, 1 EEA, 2 ngoài EEA.
enum DebugGeo { DISABLED, EEA, NOT_EEA }
const REQUEST_AGENT := "Godot-PoingStudios-5.1.0"

var enabled: bool = true
var cau_hinh: CauHinhKiemTien = null
## "android" | "ios" (chọn ad unit).
var nen_tang: String = "android"
var plugins: Dictionary = {}
## Test: hồ sơ riêng thay Profile.data(); tắt lưu.
var profile_override: Variant = null
var save_profile: bool = true
## Test: `func(giay: float, viec: Callable)` thay SceneTreeTimer.
var hen_gio: Callable = Callable()
## Gỡ lỗi UMP trên máy thật (chỉ khi cấu hình còn mã thử — KiemTien): DebugGeo + mã băm thiết bị thử (logcat UMP in ra).
var ump_debug_geography: int = DebugGeo.DISABLED
var ump_test_device_ids: PackedStringArray = PackedStringArray()

## "chua" → "dong_y" (đang hỏi UMP) → "khoi_tao" (initialize) → "san_sang" | "khong_duoc" (không được yêu cầu quảng cáo)
var trang_thai: String = "chua"
var so_lan_loi: int = 0
var loi_cuoi: String = ""

var _uid: int = -1
var _da_tai: bool = false
var _dang_tai: bool = false
var _showing: String = ""
var _earned: bool = false
var _form_uid: int = -1
var _da_noi: bool = false


static func tu_engine() -> Dictionary:
	var out := {}
	for k: String in SINGLETON:
		if Engine.has_singleton(SINGLETON[k]):
			out[k] = Engine.get_singleton(SINGLETON[k])
	return out


## Đủ bốn singleton của plugin (Android: preset Gradle có addons/llq_kiem_tien; iOS: addons/admob).
static func co_plugin(p: Dictionary) -> bool:
	for k: String in SINGLETON:
		if not (p.get(k) is Object):
			return false
	return true


func _cfg() -> CauHinhKiemTien:
	if cau_hinh == null:
		cau_hinh = CauHinhKiemTien.tu_dict({})
	return cau_hinh


func _profile() -> Dictionary:
	return profile_override if profile_override is Dictionary else Profile.data()


func _p(k: String) -> Object:
	return plugins.get(k) as Object if plugins.get(k) is Object else null


func _noi_tin_hieu() -> void:
	if _da_noi or not co_plugin(plugins):
		return
	_da_noi = true
	_noi(_p("ads"), "on_initialization_complete", _on_init_done)
	_noi(_p("rewarded"), "on_rewarded_ad_loaded", _on_loaded)
	_noi(_p("rewarded"), "on_rewarded_ad_failed_to_load", _on_load_failed)
	_noi(_p("rewarded"), "on_rewarded_ad_user_earned_reward", _on_earned)
	_noi(_p("rewarded"), "on_rewarded_ad_dismissed_full_screen_content", _on_dismissed)
	_noi(_p("rewarded"), "on_rewarded_ad_failed_to_show_full_screen_content", _on_show_failed)
	_noi(_p("consent"), "on_consent_info_updated_success", _on_consent_ok)
	_noi(_p("consent"), "on_consent_info_updated_failure", _on_consent_fail)
	_noi(_p("ump"), "on_consent_form_load_success_listener", _on_form_loaded)
	_noi(_p("ump"), "on_consent_form_load_failure_listener", _on_form_load_failed)
	_noi(_p("ump"), "on_consent_form_dismissed", _on_form_dismissed)
	_noi(_p("ump"), "on_privacy_options_form_dismissed_listener", _on_privacy_dismissed)


func _noi(o: Object, sig: String, c: Callable) -> void:
	if o != null and o.has_signal(sig) and not o.is_connected(sig, c):
		o.connect(sig, c)


# --- Trần ngày (chung khóa hồ sơ với StubAdsProvider) ------------------------------------------------------------

func watched_today() -> int:
	var q: Variant = _profile().get("quang_cao_hom_nay", {})
	if not (q is Dictionary) or str((q as Dictionary).get("ngay", "")) != StubAdsProvider.today():
		return 0
	return int((q as Dictionary).get("so", 0))


func _dem_luot() -> void:
	var p := _profile()
	p["quang_cao_hom_nay"] = {"ngay": StubAdsProvider.today(), "so": watched_today() + 1}
	if save_profile and profile_override == null:
		Profile.save()


# --- AdsProvider ---------------------------------------------------------------------------------------------------

func is_on() -> bool:
	return enabled and co_plugin(plugins)


func is_loaded() -> bool:
	return _da_tai and _uid >= 0


func is_available(_placement: String) -> bool:
	if not is_on() or _showing != "":
		return false
	if CuaHang.owns_an_thuy_phu(_profile()):
		return true
	return is_loaded() and watched_today() < _cfg().tran_ngay


func is_showing() -> bool:
	return _showing != ""


func show_rewarded(placement: String) -> void:
	if not is_on() or _showing != "":
		rewarded.emit(placement, false)
		finished.emit(placement)
		return
	if CuaHang.owns_an_thuy_phu(_profile()):
		rewarded.emit(placement, true)    # Ấn Thủy Phủ: nhận ngay, không xem, không đếm trần
		finished.emit(placement)
		return
	if not is_loaded() or watched_today() >= _cfg().tran_ngay:
		rewarded.emit(placement, false)
		finished.emit(placement)
		return
	_showing = placement
	_earned = false
	_da_tai = false     # một quảng cáo chỉ hiện một lần
	_p("rewarded").call("show", _uid)


func _ket_thuc_hien(ok: bool) -> void:
	var placement := _showing
	_showing = ""
	if _uid >= 0 and _p("rewarded") != null:
		_p("rewarded").call("destroy", _uid)
	_uid = -1
	if ok:
		_dem_luot()
	rewarded.emit(placement, ok)
	finished.emit(placement)
	tai_quang_cao()


func _on_earned(uid: int, _item: Dictionary) -> void:
	if uid == _uid and _showing != "":
		_earned = true


func _on_dismissed(uid: int) -> void:
	if uid == _uid and _showing != "":
		_ket_thuc_hien(_earned)


func _on_show_failed(uid: int, err: Dictionary) -> void:
	if uid == _uid and _showing != "":
		loi_cuoi = "hien: %s" % str(err.get("message", err))
		_ket_thuc_hien(false)


# --- Đồng ý (UMP) → khởi tạo → tải ---------------------------------------------------------------------------------

## Gọi một lần lúc mở app (Monetization). Hỏi UMP; form EEA/UK hiện nếu cần. Sau đó mới khởi tạo SDK và tải quảng cáo.
func request_consent() -> void:
	if not is_on() or trang_thai == "dong_y":
		return
	_noi_tin_hieu()
	trang_thai = "dong_y"
	var debug: Variant = null
	if ump_debug_geography != DebugGeo.DISABLED or not ump_test_device_ids.is_empty():
		var ids := {}
		for i in ump_test_device_ids.size():
			ids[i] = ump_test_device_ids[i]
		debug = {"debug_geography": ump_debug_geography, "test_device_hashed_ids": ids}
	_p("consent").call("update", {"tag_for_under_age_of_consent": false, "consent_debug_settings": debug})


func consent_status() -> int:
	return int(_p("consent").call("get_consent_status")) if is_on() else Consent.UNKNOWN


## Google UMP: được yêu cầu quảng cáo khi NOT_REQUIRED (ngoài EEA/UK) hoặc OBTAINED (đã chọn trong form — kể cả từ chối cá nhân hóa).
func can_request_ads() -> bool:
	var s := consent_status()
	return s == Consent.NOT_REQUIRED or s == Consent.OBTAINED


func _on_consent_ok() -> void:
	if consent_status() == Consent.REQUIRED and bool(_p("consent").call("get_is_consent_form_available")):
		_p("ump").call("load_consent_form")
		return
	_sau_dong_y()


func _on_consent_fail(err: Dictionary) -> void:
	loi_cuoi = "dong_y: %s" % str(err.get("message", err))
	_sau_dong_y()    # UMP: lỗi cập nhật vẫn dùng trạng thái phiên trước (can_request_ads)


func _on_form_loaded(uid: int) -> void:
	_form_uid = uid
	_p("ump").call("show", uid)


func _on_form_load_failed(err: Dictionary) -> void:
	loi_cuoi = "form: %s" % str(err.get("message", err))
	_sau_dong_y()


func _on_form_dismissed(uid: int, err: Dictionary) -> void:
	if _form_uid >= 0 and uid != _form_uid:
		return
	_form_uid = -1
	if not err.is_empty():
		loi_cuoi = "form: %s" % str(err.get("message", err))
	_sau_dong_y()


func _sau_dong_y() -> void:
	trang_thai_doi.emit()
	if not can_request_ads():
		trang_thai = "khong_duoc"
		return
	if trang_thai == "san_sang" or trang_thai == "khoi_tao":
		tai_quang_cao()
		return
	trang_thai = "khoi_tao"
	var c := _cfg()
	_p("ads").call("set_request_configuration", {
		"max_ad_content_rating": c.max_ad_content_rating,
		"tag_for_child_directed_treatment": 1 if c.child_directed else 0,
		"tag_for_under_age_of_consent": -1,
	}, PackedStringArray())
	_p("ads").call("initialize")


func _on_init_done(_status: Dictionary) -> void:
	trang_thai = "san_sang"
	tai_quang_cao()


## Tải một quảng cáo thưởng nếu chưa có / chưa đang tải (gọi lại được).
func tai_quang_cao() -> void:
	if not is_on() or trang_thai != "san_sang" or _dang_tai or is_loaded() or _showing != "":
		return
	var unit := _cfg().ad_unit(nen_tang)
	if unit == "":
		loi_cuoi = "không có ad unit"
		return
	_dang_tai = true
	_uid = int(_p("rewarded").call("create"))
	var extras := {"npa": "1"} if _cfg().khong_ca_nhan_hoa else {}
	_p("rewarded").call("load", unit, {"mediation_extras": {}, "extras": extras, "google_request_agent": REQUEST_AGENT},
		PackedStringArray(), _uid)


func _on_loaded(uid: int) -> void:
	if uid != _uid:
		return
	_dang_tai = false
	_da_tai = true
	so_lan_loi = 0
	trang_thai_doi.emit()


func _on_load_failed(uid: int, err: Dictionary) -> void:
	if uid != _uid:
		return
	_dang_tai = false
	_da_tai = false
	if _p("rewarded") != null:
		_p("rewarded").call("destroy", _uid)
	_uid = -1
	loi_cuoi = "tai: %s" % str(err.get("message", err))
	var waits := _cfg().thu_lai_giay
	var giay: float = waits[mini(so_lan_loi, waits.size() - 1)] if not waits.is_empty() else 60.0
	so_lan_loi += 1
	_hen(giay, tai_quang_cao)


func _hen(giay: float, viec: Callable) -> void:
	if hen_gio.is_valid():
		hen_gio.call(giay, viec)
	elif is_inside_tree():
		get_tree().create_timer(giay, true, false, true).timeout.connect(viec)


# --- Lựa chọn quảng cáo (Cài đặt) -------------------------------------------------------------------------------------

## Có nút "Lựa chọn quảng cáo": UMP báo bắt buộc có điểm vào tùy chọn quyền riêng tư (người dùng EEA/UK).
func can_show_privacy_options() -> bool:
	return is_on() and int(_p("consent").call("get_privacy_options_requirement_status")) == PrivacyOptions.REQUIRED


func show_privacy_options() -> void:
	if can_show_privacy_options():
		_p("ump").call("show_privacy_options_form")


func _on_privacy_dismissed(err: Dictionary) -> void:
	if not err.is_empty():
		loi_cuoi = "tuy_chon: %s" % str(err.get("message", err))
	_sau_dong_y()


## Một dòng cho log / `kiem`.
func mo_ta() -> String:
	return "admob %s tai=%s loi=%d%s" % [trang_thai, "co" if is_loaded() else "chua", so_lan_loi,
		(" (" + loi_cuoi + ")") if loi_cuoi != "" else ""]
