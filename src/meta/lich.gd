class_name Lich
extends RefCounted
## Ngày theo giờ máy cho tính năng hằng ngày (thử thách ngày, rương ngày, trần quảng cáo — docs/02 §9, 04 §7.1). Một chỗ đọc đồng hồ:
## kịch bản / test / ảnh chụp ghim ngày bằng `ngay_gia` (cờ main.gd `--ngay=YYYYMMDD`) để kết quả tất định.
##
## Ví dụ:
##   Lich.hom_nay()                 # "20261029"
##   Lich.thu("20261029")           # "thu5" (thu2..thu7, cn)
##   Lich.hien_thi("20261029")      # "29/10/2026" (vi) | "Oct 29, 2026" (en)

## Ngày giả (YYYYMMDD) thay đồng hồ máy; "" = theo máy.
static var ngay_gia: String = ""

const THU: PackedStringArray = ["cn", "thu2", "thu3", "thu4", "thu5", "thu6", "thu7"]   # theo Time weekday (0 = Chủ nhật)
const THANG_EN: PackedStringArray = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]


static func hom_nay() -> String:
	if hop_le(ngay_gia):
		return ngay_gia
	return Time.get_date_string_from_system().replace("-", "")


## "YYYYMMDD" gồm 8 chữ số, tháng 1–12, ngày 1–31.
static func hop_le(s: String) -> bool:
	if s.length() != 8 or not s.is_valid_int():
		return false
	var m := int(s.substr(4, 2))
	var d := int(s.substr(6, 2))
	return m >= 1 and m <= 12 and d >= 1 and d <= 31


## Thứ trong tuần của ngày `s` ("thu2".."thu7", "cn").
static func thu(s: String) -> String:
	if not hop_le(s):
		return "cn"
	var unix := Time.get_unix_time_from_datetime_dict({"year": int(s.substr(0, 4)), "month": int(s.substr(4, 2)),
		"day": int(s.substr(6, 2)), "hour": 12, "minute": 0, "second": 0})
	var wd := int(Time.get_datetime_dict_from_unix_time(unix).get("weekday", 0))
	return THU[clampi(wd, 0, 6)]


## Ngày hiển thị theo ngôn ngữ hiện tại.
static func hien_thi(s: String) -> String:
	if not hop_le(s):
		return s
	var y := s.substr(0, 4)
	var m := int(s.substr(4, 2))
	var d := int(s.substr(6, 2))
	if TranslationServer.get_locale().begins_with("vi"):
		return "%d/%d/%s" % [d, m, y]
	return "%s %d, %s" % [THANG_EN[m - 1], d, y]
