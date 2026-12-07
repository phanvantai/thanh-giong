class_name LoDuc
extends RefCounted
## Luật Lò Đúc (docs/04 §4, 02 §6) trên hồ sơ — hàm tĩnh thuần trên Dictionary hồ sơ + RulesData (`assets/data/vu_khi.json`:
## `gia_nang` = giá lên cấp 2..5, `mo_khoa` = null (có sẵn) | {thang_chuong, do_kho} | {thanh_tuu: id} (fork Gióng 06/12: Long Châu
## mở khi xong thành tựu tt31 "Tre đằng ngà", thay thắng chương 3 đã cắt). Vũ khí mở bằng cách chơi, **không bán**: mở là
## miễn phí khi đủ điều kiện (Nỏ Đồng: thắng chương 1 ở Thường), cấp 1. Nâng bằng vỏ sò. Cấp vũ khí vào lượt qua
## `Profile.run_profile().vu_khi` → `RunState.weapon_level()` (lõi: `he_so_moi_cap`, `cap3`, `cap5`). Hàm không ghi đĩa.
##
## Ví dụ:
##   LoDuc.state(Profile.data(), "lao_dong")   # "nang_duoc" | "thieu_so" | "toi_da" | "mo_duoc" | "khoa" | "sap_co"
##   if LoDuc.upgrade(Profile.data(), "lao_dong"): Profile.save()

const CAN_UPGRADE := "nang_duoc"
const NO_SHELLS := "thieu_so"
const MAXED := "toi_da"
const CAN_UNLOCK := "mo_duoc"
const LOCKED := "khoa"
const SOON := "sap_co"          # có trong hàng vũ khí (Unlocks.WEAPONS) nhưng chưa có trong vu_khi.json (Rìu, Long Châu — M3+)


static func _rules(rules: RulesData) -> RulesData:
	return rules if rules != null else RulesData.get_default()


static func level(profile: Dictionary, id: String) -> int:
	var vk: Variant = profile.get("vu_khi", {})
	return int((vk as Dictionary).get(id, 0)) if vk is Dictionary else 0


static func max_level(id: String, rules: RulesData = null) -> int:
	return (_rules(rules).weapons.get(id, {}) as Dictionary).get("gia_nang", []).size() + 1


## Giá lên cấp kế tiếp; -1 khi chưa mở / tối đa / chưa có.
static func next_cost(profile: Dictionary, id: String, rules: RulesData = null) -> int:
	var row: Dictionary = _rules(rules).weapons.get(id, {})
	var prices: Array = row.get("gia_nang", [])
	var lv := level(profile, id)
	if row.is_empty() or lv <= 0 or lv - 1 >= prices.size():
		return -1
	return int(prices[lv - 1])


## Điều kiện mở `mo_khoa` (02 §6): {thang_chuong: n, do_kho: "thuong"|"ac_mong"} hoặc {thanh_tuu: id} (xong thành tựu id); {} = có sẵn.
static func unlock_rule(id: String, rules: RulesData = null) -> Dictionary:
	var v: Variant = (_rules(rules).weapons.get(id, {}) as Dictionary).get("mo_khoa")
	return v if v is Dictionary else {}


static func unlock_met(profile: Dictionary, id: String, rules: RulesData = null) -> bool:
	var c := unlock_rule(id, rules)
	if c.is_empty():
		return true
	if c.has("thanh_tuu"):
		return ThanhTuu.is_done(profile, str(c.get("thanh_tuu", "")))
	var n := int(c.get("thang_chuong", 1))
	var key := "ac_mong_thang" if str(c.get("do_kho", "thuong")) == "ac_mong" else "chuong_thang"
	for v: Variant in profile.get(key, []):
		if int(v) == n:
			return true
	return false


## Điều kiện mở dạng chữ để UI hiển thị (02 §6): thắng chương n (Thường) hoặc hoàn thành thành tựu <tên>.
static func unlock_hint(id: String, rules: RulesData = null) -> String:
	var c := unlock_rule(id, rules)
	if c.has("thanh_tuu"):
		return UiKit.trf("ui.lo_duc.dieu_kien_thanh_tuu", "Hoàn thành thành tựu “%s” để mở",
			[ThanhTuu.title(str(c.get("thanh_tuu", "")))])
	var n := int(c.get("thang_chuong", 1))
	if str(c.get("do_kho", "thuong")) == "ac_mong":
		return UiKit.trf("ui.lo_duc.dieu_kien_ac_mong", "Thắng chương %d (Ác Mộng) để mở", [n])
	return UiKit.trf("ui.lo_duc.dieu_kien", "Thắng chương %d (Thường) để mở", [n])


static func state(profile: Dictionary, id: String, rules: RulesData = null) -> String:
	if not _rules(rules).weapons.has(id):
		return SOON
	if level(profile, id) <= 0:
		return CAN_UNLOCK if unlock_met(profile, id, rules) else LOCKED
	var cost := next_cost(profile, id, rules)
	if cost < 0:
		return MAXED
	return CAN_UPGRADE if int(profile.get("vo_so", 0)) >= cost else NO_SHELLS


## Nâng một cấp: trừ vỏ sò. false (không đổi gì) nếu không nâng được.
static func upgrade(profile: Dictionary, id: String, rules: RulesData = null) -> bool:
	if state(profile, id, rules) != CAN_UPGRADE:
		return false
	profile["vo_so"] = int(profile.get("vo_so", 0)) - next_cost(profile, id, rules)
	(profile["vu_khi"] as Dictionary)[id] = level(profile, id) + 1
	return true


## Mở vũ khí (miễn phí, cấp 1) khi đủ điều kiện.
static func unlock(profile: Dictionary, id: String, rules: RulesData = null) -> bool:
	if state(profile, id, rules) != CAN_UNLOCK:
		return false
	if not (profile.get("vu_khi") is Dictionary):
		profile["vu_khi"] = {}
	(profile["vu_khi"] as Dictionary)[id] = 1
	return true


## Tóm tắt cho kịch bản `kiem vu_khi_ho_so`: "lao_dong:2,no_dong:1" theo hàng vũ khí.
static func summary(profile: Dictionary) -> String:
	var parts := PackedStringArray()
	for id in Unlocks.WEAPONS:
		if level(profile, id) > 0:
			parts.append("%s:%d" % [id, level(profile, id)])
	return ",".join(parts) if not parts.is_empty() else "-"
