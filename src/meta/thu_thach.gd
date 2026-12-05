class_name ThuThach
extends RefCounted
## Thử thách ngày (docs/02 §9, 04 §2.2, §8 `thu_thach`, 05 §4.12; dữ liệu `assets/data/thu_thach.json`). Story 007.
## Hàm tĩnh thuần, tất định theo ngày: seed = YYYYMMDD (số); chương = 1 + seed % 3 (chưa mở / chưa có nội dung → chương cao nhất đã mở);
## 2 luật rút theo seed bằng LCG riêng (không phụ thuộc RandomNumberGenerator / phiên bản Godot) trong các luật `co_hieu_luc`; Nhất hành
## rút thêm một hành. `header_patch` trả phần tiêu đề lượt: `thu_thach` = "YYYYMMDD" (lõi bỏ bảng Hồi sinh? — World._can_revive),
## `cai_dat_luat.thu_thach` = {luat, he_so, hanh} (lõi đọc he_so — luật `ap_dung: loi`), vũ khí (Chỉ Rìu), `go_loi.ky_nang` (Phúc trời:
## 3 kỹ năng Quý rút theo seed). Thưởng (04 §2.2): lần thắng đầu trong ngày 300 vỏ sò + 10 ngọc; lần đầu tới phòng 10 trong ngày 100 vỏ sò.
## Chơi lại được, không thưởng thêm. Hồ sơ: `thu_thach.ngay_thuong`, `thu_thach.ngay_phong10`, `dem.thu_thach_thang` (tt23).
##
## Ví dụ:
##   ThuThach.rules_for("20261029")                       # ["chi_riu", "khoi_dau"]
##   ThuThach.chapter_for(Profile.data(), "20261029")     # 1
##   ThuThach.header_patch(Profile.data(), "20261029", "lao_dong")

const PATH := "res://assets/data/thu_thach.json"
const ELEMENTS: PackedStringArray = ["kim", "thuy", "moc", "hoa", "tho"]
## Số chương Thử thách ngày rút trong đó. Fork Thánh Gióng (05/12/2026): game chỉ có chương 5 → DAILY_CHAPTERS = 1
## và `chapter_for()` luôn trả chương 5 (xem dưới). Giữ hằng số vì test/tool còn đọc.
const DAILY_CHAPTERS := 1

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_data = parsed if parsed is Dictionary else {"luat": []}
	return _data


static func clear_cache() -> void:
	_data = {}


static func rule(id: String) -> Dictionary:
	for r: Variant in data().get("luat", []):
		if str((r as Dictionary).get("id", "")) == id:
			return r
	return {}


## Mọi luật (10, 02 §9) theo thứ tự dữ liệu.
static func all_rule_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for r: Variant in data().get("luat", []):
		out.append(str((r as Dictionary).get("id", "")))
	return out


## Luật được rút: `co_hieu_luc` (luật `loi` bật khi lõi đã đọc he_so tương ứng).
static func pool() -> PackedStringArray:
	var out := PackedStringArray()
	for r: Variant in data().get("luat", []):
		if bool((r as Dictionary).get("co_hieu_luc", false)):
			out.append(str((r as Dictionary).get("id", "")))
	return out


static func seed_for(ngay: String) -> int:
	return int(ngay) if Lich.hop_le(ngay) else 0


## LCG 31 bit (Park–Miller kiểu glibc) — tất định trên mọi máy / phiên bản.
static func _next(x: int) -> int:
	return (x * 1103515245 + 12345) & 0x7FFFFFFF


## Dãy số giả ngẫu nhiên của ngày (`n` số, bước đầu trộn seed với `muoi` để mỗi việc một dãy).
static func _stream(ngay: String, muoi: int, n: int) -> Array:
	var x := (seed_for(ngay) ^ (muoi * 0x9E3779B1)) & 0x7FFFFFFF
	var out: Array = []
	for i in n:
		x = _next(x)
		out.append(x >> 8)
	return out


## 2 luật của ngày (Fisher–Yates trên pool, lấy so_luat đầu).
static func rules_for(ngay: String) -> PackedStringArray:
	var p := pool()
	var r := _stream(ngay, 1, p.size())
	for i in range(p.size() - 1, 0, -1):
		var j := int(r[i]) % (i + 1)
		var tmp := p[i]
		p[i] = p[j]
		p[j] = tmp
	var n := mini(int(data().get("so_luat", 2)), p.size())
	return p.slice(0, n)


## Hành của Nhất hành (rút theo seed, cả khi luật không có trong ngày — chỉ dùng khi có).
static func element_for(ngay: String) -> String:
	var hs: Array = rule("mot_hanh").get("hanh", ELEMENTS)
	if hs.is_empty():
		return ""
	return str(hs[int(_stream(ngay, 2, 1)[0]) % hs.size()])


## Chương của ngày: fork Thánh Gióng chỉ có chương 5 → luôn là chương 5 ("chương cao nhất đã mở" = 5, checklist fork §4).
## Nếu chương 5 chưa ở trạng thái "mo" (hồ sơ lạ) thì lùi về chương đã mở cao nhất trong các chương có nội dung.
static func chapter_for(profile: Dictionary, ngay: String) -> int:
	if Unlocks.chapter_state(profile, 5) == "mo":
		return 5
	var best := 5
	for n: Variant in Unlocks.card_chapters():
		if Unlocks.chapter_state(profile, int(n)) == "mo":
			best = int(n)
	return best


## Vũ khí: Chỉ Rìu → Rìu Xéo (chưa mở → Lao Đồng); còn lại vũ khí người chơi chọn (đã mở) hoặc Lao Đồng.
static func weapon_for(profile: Dictionary, ngay: String, chosen: String = "lao_dong") -> String:
	if rules_for(ngay).has("chi_riu"):
		var r := rule("chi_riu")
		var w := str(r.get("vu_khi", "riu_xeo"))
		return w if Unlocks.weapon_level(profile, w) > 0 else str(r.get("du_phong", "lao_dong"))
	return chosen if Unlocks.weapon_level(profile, chosen) > 0 else "lao_dong"


static func weapon_forced(ngay: String) -> bool:
	return rules_for(ngay).has("chi_riu")


## Phúc trời: `ky_nang_quy` kỹ năng bậc Quý rút theo seed trong kỹ năng đã mở (mo_khoa null hoặc trong `ky_nang_mo`), không trùng.
static func start_skills(profile: Dictionary, ngay: String, rules: RulesData = null) -> PackedStringArray:
	var rd := rules if rules != null else RulesData.get_default()
	var n := int(rule("khoi_dau").get("ky_nang_quy", 3))
	var cands := PackedStringArray()
	var ids: Array = rd.skills.keys()
	ids.sort()
	var opened: Array = profile.get("ky_nang_mo", [])
	for id: Variant in ids:
		var row: Dictionary = rd.skills[id]
		if str(row.get("bac", "")) != "quy":
			continue
		var mk: Variant = row.get("mo_khoa")
		if mk != null and str(mk) != "" and not opened.has(str(id)):
			continue
		cands.append(str(id))
	var out := PackedStringArray()
	var r := _stream(ngay, 3, n)
	for i in mini(n, cands.size()):
		var j := int(r[i]) % cands.size()
		out.append(cands[j])
		cands.remove_at(j)
	return out


## Hệ số gộp của các luật trong ngày (vào tiêu đề — lõi đọc; dữ liệu đổi sau không lệch bản phát lại cũ).
static func modifiers(ngay: String) -> Dictionary:
	var hs := {}
	for id in rules_for(ngay):
		var r := rule(id)
		var h: Variant = r.get("he_so")
		if h is Dictionary:
			hs.merge((h as Dictionary).duplicate(true), true)
	return hs


## Phần tiêu đề lượt của thử thách ngày `ngay` (main.gd ghép vào RunState).
static func header_patch(profile: Dictionary, ngay: String, chosen_weapon: String = "lao_dong", rules: RulesData = null) -> Dictionary:
	var luat := rules_for(ngay)
	var tt := {"luat": Array(luat), "he_so": modifiers(ngay)}
	if luat.has("mot_hanh"):
		tt["hanh"] = element_for(ngay)
	var out := {
		"thu_thach": ngay,
		"seed": seed_for(ngay),
		"chuong": chapter_for(profile, ngay),
		"vu_khi": weapon_for(profile, ngay, chosen_weapon),
		"thu_thach_luat": tt,
	}
	if luat.has("khoi_dau"):
		out["ky_nang"] = Array(start_skills(profile, ngay, rules))
	return out


static func _store(profile: Dictionary) -> Dictionary:
	if not (profile.get("thu_thach") is Dictionary):
		profile["thu_thach"] = {"ngay_thuong": "", "ngay_phong10": ""}
	return profile["thu_thach"]


## Đã nhận thưởng thắng hôm nay chưa (05 §4.12 "Đã nhận hôm nay").
static func won_today(profile: Dictionary, ngay: String) -> bool:
	return str((profile.get("thu_thach", {}) as Dictionary).get("ngay_thuong", "")) == ngay


static func milestone_today(profile: Dictionary, ngay: String) -> bool:
	return str((profile.get("thu_thach", {}) as Dictionary).get("ngay_phong10", "")) == ngay


## Thưởng một lượt thử thách của ngày `ngay` (phòng xa nhất `room`, `won`); ghi hồ sơ (ngày đã nhận, dem.thu_thach_thang, vỏ sò, ngọc).
## Trả {vo_so, ngoc_trai, thang_moi, moc_moi}. Không ghi đĩa.
static func apply_reward(profile: Dictionary, ngay: String, room: int, won: bool) -> Dictionary:
	var th: Dictionary = data().get("thuong", {})
	var out := {"vo_so": 0, "ngoc_trai": 0, "thang_moi": false, "moc_moi": false}
	var st := _store(profile)
	if (room >= int(data().get("phong_moc", 10)) or won) and str(st.get("ngay_phong10", "")) != ngay:
		st["ngay_phong10"] = ngay
		out["moc_moi"] = true
		out["vo_so"] = int(out["vo_so"]) + int((th.get("phong_moc", {}) as Dictionary).get("vo_so", 100))
	if won and str(st.get("ngay_thuong", "")) != ngay:
		st["ngay_thuong"] = ngay
		out["thang_moi"] = true
		var w: Dictionary = th.get("thang", {})
		out["vo_so"] = int(out["vo_so"]) + int(w.get("vo_so", 300))
		out["ngoc_trai"] = int(w.get("ngoc_trai", 10))
		if not (profile.get("dem") is Dictionary):
			profile["dem"] = {}
		profile["dem"]["thu_thach_thang"] = int((profile["dem"] as Dictionary).get("thu_thach_thang", 0)) + 1
	profile["vo_so"] = int(profile.get("vo_so", 0)) + int(out["vo_so"])
	profile["ngoc_trai"] = int(profile.get("ngoc_trai", 0)) + int(out["ngoc_trai"])
	return out


static func rule_name(id: String) -> String:
	return UiKit.tr_or("thu_thach.luat.%s.ten" % id, id)


static func rule_desc(id: String, ngay: String = "") -> String:
	var s := UiKit.tr_or("thu_thach.luat.%s.mo_ta" % id, "")
	if id == "mot_hanh" and s.contains("%s"):
		s = s % UiKit.tr_or("hanh." + element_for(ngay), element_for(ngay))
	return s


## `kiem thu_thach`: "ngay=<YYYYMMDD>,chuong=<n>,luat=<a+b>,thang=<chua|da_nhan>".
static func summary(profile: Dictionary, ngay: String) -> String:
	return "ngay=%s,chuong=%d,luat=%s,thang=%s" % [ngay, chapter_for(profile, ngay), "+".join(rules_for(ngay)),
		"da_nhan" if won_today(profile, ngay) else "chua"]
