@tool
extends EditorExportPlugin
## Android, 1.0.1 kiếm tiền thật (story 008; docs/07 §14). BẬT khi cả ba: preset dùng Gradle build, xuất RELEASE (`--export-release`),
## assets/data/kiem_tien.json có `"kiem_tien_that": true`. Khi bật, thêm vào bản build:
##   - AAR plugin AdMob của Poing Studios v5.1.0 (addons/admob/android/bin/ads/libs — singleton PoingGodotAdMob*) + Google Mobile Ads
##     Next-Gen SDK 1.4.0 (Maven; kéo theo UMP), AAR Google Play Billing của godot-sdk-integrations 3.3.0 + billing-ktx 9.1.0;
##   - `<meta-data com.google.android.gms.ads.APPLICATION_ID>` = quang_cao.android.app_id của kiem_tien.json (SDK dừng app nếu thiếu).
##   Quyền INTERNET, ACCESS_NETWORK_STATE, AD_ID (AAR AdMob) và BILLING (billing-ktx) vào manifest qua manifest merger của Gradle.
## Tắt (preset "Android" debug của Pixel 3, "Android HieuNang", hoặc `kiem_tien_that` false) → không thêm gì: bản build y như 1.0
## (chỉ quyền VIBRATE, không SDK bên thứ ba). Plugin Android của Poing bị tắt ở project.godot (`admob/general/android/enabled=false`)
## để luật bật / tắt nằm ở MỘT chỗ này. Không dùng lớp của game (script không @tool) — đọc thẳng JSON.

const CFG := "res://assets/data/kiem_tien.json"
const ADMOB_AAR: PackedStringArray = ["res://addons/admob/android/bin/ads/libs/poing-godot-admob-ads-%s.aar",
	"res://addons/admob/android/bin/ads/libs/poing-godot-admob-core-%s.aar"]
## Cùng danh sách với addons/admob/android/bin/ads/poing_godot_admob_ads.gd (v5.1.0) — đổi bản plugin thì đổi theo.
const ADMOB_DEPS: PackedStringArray = ["com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.4.0",
	"androidx.constraintlayout:constraintlayout:2.2.0"]
const BILLING_AAR := "res://addons/GodotGooglePlayBilling/bin/%s/GodotGooglePlayBilling-%s.aar"
## Cùng phụ thuộc với addons/GodotGooglePlayBilling/export_plugin.gd (3.3.0).
const BILLING_DEPS: PackedStringArray = ["com.android.billingclient:billing-ktx:9.1.0"]
const MA_THU := "ca-app-pub-3940256099942544"
const APP_ID_THU := "ca-app-pub-3940256099942544~3347511713"

var _bat: bool = false
var _app_id: String = ""


func _get_name() -> String:
	return "LlqKiemTien"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid


static func doc_cfg() -> Dictionary:
	if not FileAccess.file_exists(CFG):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(CFG))
	return v if v is Dictionary else {}


static func app_id_android(cfg: Dictionary) -> String:
	var qc: Variant = cfg.get("quang_cao", {})
	var an: Variant = (qc as Dictionary).get("android", {}) if qc is Dictionary else {}
	var id := str((an as Dictionary).get("app_id", "")) if an is Dictionary else ""
	return id if id != "" else APP_ID_THU


## Luật bật (thuần, có test): Gradle + release + kiem_tien_that.
static func bat(gradle: bool, is_debug: bool, cfg: Dictionary) -> bool:
	return gradle and not is_debug and bool(cfg.get("kiem_tien_that", false))


func _export_begin(features: PackedStringArray, is_debug: bool, _path: String, _flags: int) -> void:
	_bat = false
	if not features.has("android"):
		return
	var cfg := doc_cfg()
	var gradle := bool(get_option("gradle_build/use_gradle_build"))
	_bat = bat(gradle, is_debug, cfg)
	_app_id = app_id_android(cfg)
	var note := ""
	if _bat:
		note = " — APPLICATION_ID %s%s" % [_app_id, " (MÃ THỬ của Google)" if _app_id.begins_with(MA_THU) else ""]
	print("LlqKiemTien: kiếm tiền thật %s (gradle=%s, debug=%s, kiem_tien_that=%s)%s" % ["BẬT" if _bat else "tắt", gradle, is_debug,
		cfg.get("kiem_tien_that", false), note])


func _export_end() -> void:
	_bat = false


func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
	if not _bat:
		return PackedStringArray()
	var v := "debug" if debug else "release"
	return PackedStringArray([ADMOB_AAR[0] % v, ADMOB_AAR[1] % v, BILLING_AAR % [v, v]])


func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	if not _bat:
		return PackedStringArray()
	var out := ADMOB_DEPS.duplicate()
	out.append_array(BILLING_DEPS)
	return out


func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
	if not _bat:
		return ""
	return '\n\t\t<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s"/>\n' % _app_id
