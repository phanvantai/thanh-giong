class_name CauHinhKiemTien
extends RefCounted
## Cấu hình kiếm tiền thật 1.0.1 (story 008; docs/07 §14) — đọc `assets/data/kiem_tien.json`, MỘT file cho mọi mã (app id, ad unit id,
## sản phẩm, cờ). Thuần dữ liệu: không gọi OS / Engine, test dựng thẳng từ Dictionary (`tu_dict`). Thiếu khóa → mặc định an toàn
## (`kiem_tien_that` false = hành vi 1.0: không quảng cáo, không mua ở bản phát hành). Lỗi đọc / sai kiểu ghi vào `loi` (không ném).
##
## Ví dụ:
##   var c := CauHinhKiemTien.doc()                       # res://assets/data/kiem_tien.json
##   c.ad_unit("android", "hoi_sinh")                      # rewarded_theo_diem.hoi_sinh, không có thì rewarded_id
##   c.dung_ma_thu("android")                              # true khi còn mã thử của Google → không được nộp store

const DUONG_DAN := "res://assets/data/kiem_tien.json"
## Mã nhà phát hành THỬ của Google (developers.google.com/admob/android/test-ads): app id / ad unit id bắt đầu bằng mã này là quảng cáo thử.
const MA_THU_GOOGLE := "ca-app-pub-3940256099942544"
## Mã thử chính thức (dùng khi file thiếu mã — không bao giờ để trống, SDK sẽ crash khi thiếu APPLICATION_ID).
const THU := {
	"android": {"app_id": "ca-app-pub-3940256099942544~3347511713", "rewarded_id": "ca-app-pub-3940256099942544/5224354917"},
	"ios": {"app_id": "ca-app-pub-3940256099942544~1458002511", "rewarded_id": "ca-app-pub-3940256099942544/1712485313"},
}
const DIEM_DAT: PackedStringArray = ["hoi_sinh", "thuong_them", "doi_the", "ruong_ngay"]
const XEP_HANG: PackedStringArray = ["G", "PG", "T", "MA"]

var kiem_tien_that: bool = false
## 04 §7.2 (NĐ 147/2024): storefront VN thì ẩn Cửa hàng IAP. Chủ dự án 30/10: bán cả ở VN → mặc định false, giữ cờ.
var iap_tat_o_vn: bool = false
var tran_ngay: int = 8
var max_ad_content_rating: String = "PG"
var child_directed: bool = false
## Quảng cáo không cá nhân hóa (`npa=1`, 07 §11) — không cần ATT trên iOS.
var khong_ca_nhan_hoa: bool = true
## Giây chờ trước lần tải lại thứ n sau khi tải quảng cáo lỗi (phần tử cuối lặp lại).
var thu_lai_giay: PackedFloat32Array = PackedFloat32Array([15.0, 30.0, 60.0, 120.0, 300.0])
## "android" | "ios" → {app_id, rewarded_id, rewarded_theo_diem: {placement: id}}
var nen_tang: Dictionary = {}
var san_pham: PackedStringArray = PackedStringArray()
## id nội bộ (CuaHang) → id trên store nếu khác ({"llq_ngoc_120": {"android": "...", "ios": "..."}}); rỗng = cùng id.
var ma_cua_hang: Dictionary = {}
var loi: PackedStringArray = PackedStringArray()


static func doc(path: String = DUONG_DAN) -> CauHinhKiemTien:
	if not FileAccess.file_exists(path):
		var c := tu_dict({})
		c.loi.append("không có %s" % path)
		return c
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (v is Dictionary):
		var c2 := tu_dict({})
		c2.loi.append("%s không phải JSON object" % path)
		return c2
	return tu_dict(v as Dictionary)


static func tu_dict(d: Dictionary) -> CauHinhKiemTien:
	var c := CauHinhKiemTien.new()
	c.kiem_tien_that = c._bool(d, "kiem_tien_that", false)
	c.iap_tat_o_vn = c._bool(d, "iap_tat_o_vn", false)
	var qc: Dictionary = d.get("quang_cao", {}) if d.get("quang_cao", {}) is Dictionary else {}
	c.tran_ngay = maxi(0, int(qc.get("tran_ngay", 8)))
	var r := str(qc.get("max_ad_content_rating", "PG")).to_upper()
	if not XEP_HANG.has(r):
		c.loi.append("max_ad_content_rating '%s' không thuộc G|PG|T|MA — dùng PG" % r)
		r = "PG"
	c.max_ad_content_rating = r
	c.child_directed = c._bool(qc, "child_directed", false)
	c.khong_ca_nhan_hoa = c._bool(qc, "khong_ca_nhan_hoa", true)
	var tl: Variant = qc.get("thu_lai_giay", [])
	if tl is Array and not (tl as Array).is_empty():
		c.thu_lai_giay = PackedFloat32Array()
		for x: Variant in tl:
			c.thu_lai_giay.append(maxf(1.0, float(x)))
	for p: String in ["android", "ios"]:
		var src: Dictionary = qc.get(p, {}) if qc.get(p, {}) is Dictionary else {}
		var app := str(src.get("app_id", "")).strip_edges()
		var rw := str(src.get("rewarded_id", "")).strip_edges()
		if app == "":
			c.loi.append("%s.app_id trống — dùng mã thử của Google" % p)
			app = str((THU[p] as Dictionary)["app_id"])
		if rw == "":
			c.loi.append("%s.rewarded_id trống — dùng mã thử của Google" % p)
			rw = str((THU[p] as Dictionary)["rewarded_id"])
		if not app.contains("~"):
			c.loi.append("%s.app_id '%s' không có dạng ca-app-pub-…~…" % [p, app])
		if not rw.contains("/"):
			c.loi.append("%s.rewarded_id '%s' không có dạng ca-app-pub-…/…" % [p, rw])
		var theo: Dictionary = {}
		var td: Variant = src.get("rewarded_theo_diem", {})
		if td is Dictionary:
			for k: Variant in (td as Dictionary):
				if not DIEM_DAT.has(str(k)):
					c.loi.append("%s.rewarded_theo_diem có điểm đặt lạ '%s'" % [p, k])
				theo[str(k)] = str((td as Dictionary)[k])
		c.nen_tang[p] = {"app_id": app, "rewarded_id": rw, "rewarded_theo_diem": theo}
	var mh: Dictionary = d.get("mua_hang", {}) if d.get("mua_hang", {}) is Dictionary else {}
	var sp: Variant = mh.get("san_pham", [])
	if sp is Array:
		for x: Variant in sp:
			c.san_pham.append(str(x))
	var mc: Variant = mh.get("ma_cua_hang", {})
	if mc is Dictionary:
		c.ma_cua_hang = (mc as Dictionary).duplicate(true)
	return c


func _bool(d: Dictionary, k: String, mac_dinh: bool) -> bool:
	if not d.has(k):
		return mac_dinh
	if d[k] is bool:
		return bool(d[k])
	loi.append("%s phải là true/false" % k)
	return mac_dinh


## "android" | "ios" của máy đang chạy (test truyền thẳng). Máy khác → "android" (chỉ để đọc cấu hình).
static func nen_tang_may(co: Callable = Callable()) -> String:
	var ios := bool(co.call("ios")) if co.is_valid() else OS.has_feature("ios")
	return "ios" if ios else "android"


func app_id(p: String) -> String:
	return str((nen_tang.get(p, {}) as Dictionary).get("app_id", ""))


## Ad unit rewarded của điểm đặt (riêng nếu có trong `rewarded_theo_diem`, không thì `rewarded_id` chung).
func ad_unit(p: String, placement: String = "") -> String:
	var n: Dictionary = nen_tang.get(p, {})
	var theo: Dictionary = n.get("rewarded_theo_diem", {})
	if placement != "" and str(theo.get(placement, "")) != "":
		return str(theo[placement])
	return str(n.get("rewarded_id", ""))


## Còn mã thử của Google (app id hoặc bất kỳ ad unit nào) → bản đó không được nộp store (tools/build_phat_hanh.sh).
func dung_ma_thu(p: String) -> bool:
	if app_id(p).begins_with(MA_THU_GOOGLE) or ad_unit(p).begins_with(MA_THU_GOOGLE):
		return true
	for v: Variant in ((nen_tang.get(p, {}) as Dictionary).get("rewarded_theo_diem", {}) as Dictionary).values():
		if str(v).begins_with(MA_THU_GOOGLE):
			return true
	return false


## id sản phẩm trên store của nền tảng `p` cho id nội bộ.
func ma_san_pham(id: String, p: String) -> String:
	var m: Variant = ma_cua_hang.get(id, {})
	if m is Dictionary and str((m as Dictionary).get(p, "")) != "":
		return str((m as Dictionary)[p])
	return id


## Ngược lại: id store → id nội bộ ("" nếu không phải sản phẩm của game).
func ma_noi_bo(store_id: String, p: String) -> String:
	for id in san_pham:
		if ma_san_pham(id, p) == store_id:
			return id
	return ""
