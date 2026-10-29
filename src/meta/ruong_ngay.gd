class_name RuongNgay
extends RefCounted
## Rương ngày (docs/04 §7.1, 05 §4.12; dữ liệu `assets/data/ruong.json`). Story 007. Nội dung cố định theo thứ trong tuần (không ngẫu nhiên),
## hiện TRƯỚC khi mở; 1 lần/ngày theo ngày giờ máy (Lich.hom_nay). Hồ sơ `ruong_ngay` = ngày đã mở "YYYYMMDD". Cách mở do màn chọn:
## quảng cáo thưởng `ruong_ngay` (Monetization.ads) — Ấn Thủy Phủ hoặc quảng cáo không khả dụng thì mở miễn phí (04 §7.1).
##
## Ví dụ:
##   RuongNgay.contents("20261029")                 # {"vo_so": 150, "doi_the_du_tru": 1} (thứ Năm)
##   RuongNgay.open(Profile.data(), "20261029")     # cấp nội dung, ghi ngày; {} nếu đã mở hôm nay

const PATH := "res://assets/data/ruong.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_data = parsed if parsed is Dictionary else {"theo_thu": {}}
	return _data


static func clear_cache() -> void:
	_data = {}


static func contents(ngay: String) -> Dictionary:
	var out := {}
	var c: Dictionary = (data().get("theo_thu", {}) as Dictionary).get(Lich.thu(ngay), {})
	for k: String in c:
		out[k] = int(c[k])
	return out


static func opened_today(profile: Dictionary, ngay: String) -> bool:
	return str(profile.get("ruong_ngay", "")) == ngay


## Mở rương hôm nay: cộng vỏ sò / ngọc / lượt đổi thẻ dự trữ, ghi ngày. Trả nội dung đã cấp ({} nếu đã mở). Không ghi đĩa.
static func open(profile: Dictionary, ngay: String) -> Dictionary:
	if opened_today(profile, ngay):
		return {}
	var c := contents(ngay)
	for k: String in ["vo_so", "ngoc_trai", "doi_the_du_tru"]:
		if c.has(k):
			profile[k] = int(profile.get(k, 0)) + int(c[k])
	profile["ruong_ngay"] = ngay
	return c


## Dòng nội dung cho giao diện: ["150 vỏ sò", "1 lượt đổi thẻ dự trữ"].
static func lines(c: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if c.has("vo_so"):
		out.append(UiKit.trf("ui.ruong.vo_so", "%d vỏ sò", [int(c["vo_so"])]))
	if c.has("ngoc_trai"):
		out.append(UiKit.trf("ui.ruong.ngoc", "%d Ngọc Trai", [int(c["ngoc_trai"])]))
	if c.has("doi_the_du_tru"):
		out.append(UiKit.trf("ui.ruong.doi_the", "%d lượt đổi thẻ dự trữ (lượt sau)", [int(c["doi_the_du_tru"])]))
	return out


## `kiem ruong`: "<thứ>:<khóa=số+…>,mo=<co|chua>".
static func summary(profile: Dictionary, ngay: String) -> String:
	var c := contents(ngay)
	var parts := PackedStringArray()
	for k: String in ["vo_so", "ngoc_trai", "doi_the_du_tru"]:
		if c.has(k):
			parts.append("%s=%d" % [k, int(c[k])])
	return "%s:%s,mo=%s" % [Lich.thu(ngay), "+".join(parts), "co" if opened_today(profile, ngay) else "chua"]
