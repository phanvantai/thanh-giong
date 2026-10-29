class_name MatTrong
extends RefCounted
## Luật khắc Mặt Trống Đồng (docs/04 §3) trên hồ sơ — hàm tĩnh thuần trên một Dictionary hồ sơ (Profile.data()) + RulesData
## (`assets/data/mat_trong.json`: `mat_trong[{id, vong, cap_toi_da, gia}]`, `mo_vong[{vong, vong_truoc, tong_cap}]`).
## Màn Mặt Trống (src/ui/drum_tree.gd) chỉ hỏi ở đây và gọi `carve`; hiệu ứng ô áp vào lượt sau qua `Profile.run_profile()` →
## `RunState.profile.mat_trong` → `MetaEffects` (lõi). Hàm không ghi đĩa — người gọi `Profile.save()`.
##
## Ví dụ:
##   MatTrong.state(Profile.data(), "mt_mau")    # "du_tien" | "thieu_so" | "khoa" | "toi_da"
##   MatTrong.next_cost(Profile.data(), "mt_mau") # 150 (cấp 0 → 1); -1 khi đã tối đa
##   if MatTrong.carve(Profile.data(), "mt_mau"): Profile.save()

const OK := "du_tien"
const NO_SHELLS := "thieu_so"
const LOCKED := "khoa"
const MAXED := "toi_da"


static func _rules(rules: RulesData) -> RulesData:
	return rules if rules != null else RulesData.get_default()


## 28 id theo thứ tự file (vòng 1 ngoài → 4 trong, thứ tự bảng 04 §3).
static func ids(rules: RulesData = null) -> PackedStringArray:
	return PackedStringArray(_rules(rules).drum.keys())


static func ring_of(id: String, rules: RulesData = null) -> int:
	return int((_rules(rules).drum.get(id, {}) as Dictionary).get("vong", 0))


static func ring_ids(ring: int, rules: RulesData = null) -> PackedStringArray:
	var out := PackedStringArray()
	var r := _rules(rules)
	for id: String in r.drum:
		if int((r.drum[id] as Dictionary).get("vong", 0)) == ring:
			out.append(id)
	return out


static func max_level(id: String, rules: RulesData = null) -> int:
	return int((_rules(rules).drum.get(id, {}) as Dictionary).get("cap_toi_da", 1))


## Cấp đang có trong hồ sơ (0 = chưa khắc).
static func level(profile: Dictionary, id: String) -> int:
	var mt: Variant = profile.get("mat_trong", {})
	return int((mt as Dictionary).get(id, 0)) if mt is Dictionary else 0


## Giá lên cấp kế tiếp; -1 khi đã tối đa / id lạ.
static func next_cost(profile: Dictionary, id: String, rules: RulesData = null) -> int:
	var row: Dictionary = _rules(rules).drum.get(id, {})
	var prices: Array = row.get("gia", [])
	var lv := level(profile, id)
	if row.is_empty() or lv >= max_level(id, rules) or lv >= prices.size():
		return -1
	return int(prices[lv])


## Tổng cấp các ô của vòng `ring`.
static func ring_total(profile: Dictionary, ring: int, rules: RulesData = null) -> int:
	var sum := 0
	for id in ring_ids(ring, rules):
		sum += level(profile, id)
	return sum


## Điều kiện mở vòng (mo_vong): {vong_truoc, tong_cap}; {} = có sẵn.
static func ring_rule(ring: int, rules: RulesData = null) -> Dictionary:
	for c: Variant in _rules(rules).drum_meta.get("mo_vong", []):
		if c is Dictionary and int((c as Dictionary).get("vong", 0)) == ring:
			return c
	return {}


static func ring_open(profile: Dictionary, ring: int, rules: RulesData = null) -> bool:
	var c := ring_rule(ring, rules)
	if c.is_empty():
		return true
	return ring_total(profile, int(c.get("vong_truoc", ring - 1)), rules) >= int(c.get("tong_cap", 0))


## Trạng thái ô: OK (khắc được ngay) · NO_SHELLS · LOCKED (vòng chưa mở) · MAXED.
static func state(profile: Dictionary, id: String, rules: RulesData = null) -> String:
	if not ring_open(profile, ring_of(id, rules), rules):
		return LOCKED
	var cost := next_cost(profile, id, rules)
	if cost < 0:
		return MAXED
	return OK if int(profile.get("vo_so", 0)) >= cost else NO_SHELLS


## Khắc một cấp: trừ vỏ sò, tăng cấp. false (không đổi gì) nếu chưa được khắc.
static func carve(profile: Dictionary, id: String, rules: RulesData = null) -> bool:
	if state(profile, id, rules) != OK:
		return false
	var cost := next_cost(profile, id, rules)
	profile["vo_so"] = int(profile.get("vo_so", 0)) - cost
	if not (profile.get("mat_trong") is Dictionary):
		profile["mat_trong"] = {}
	(profile["mat_trong"] as Dictionary)[id] = level(profile, id) + 1
	return true


## Có ô khắc được ngay (chấm đỏ ở Làng, 05 §4.2).
static func any_affordable(profile: Dictionary, rules: RulesData = null) -> bool:
	for id in ids(rules):
		if state(profile, id, rules) == OK:
			return true
	return false


## Giá rẻ nhất để khắc một ô từ hồ sơ trống (cấp 1 của ô vòng 1 rẻ nhất) — mức sàn vỏ sò của lượt đầu đời (04 §2.1 "đủ khắc ô đầu tiên").
static func first_carve_cost(rules: RulesData = null) -> int:
	var best := -1
	var empty := {"mat_trong": {}}
	for id in ring_ids(1, rules):
		var c := next_cost(empty, id, rules)
		if c >= 0 and (best < 0 or c < best):
			best = c
	return maxi(0, best)


## Vỏ sò mang về hồ sơ ở màn Kết quả (04 §2.1): số nhặt trong lượt; riêng lượt đầu đời (`so_luot_truoc` = 0) tối thiểu `first_carve_cost`
## (150) — người mới thua sớm vẫn khắc được ô đầu tiên. 29/10 (story 006 AC5): trước đây chưa có sàn — 6/60 lượt đầu `trung_binh` mang về < 150.
static func shells_home(shells: int, so_luot_truoc: int, rules: RulesData = null) -> int:
	var n := maxi(0, shells)
	if so_luot_truoc <= 0:
		n = maxi(n, first_carve_cost(rules))
	return n


## Đủ 28 ô (mặt trời 14 cánh sáng).
static func complete(profile: Dictionary, rules: RulesData = null) -> bool:
	for id in ids(rules):
		if level(profile, id) < max_level(id, rules):
			return false
	return not ids(rules).is_empty()


## Tóm tắt cho kịch bản `kiem mat_trong`: "mt_mau:1,mt_cong:2" theo thứ tự ô; "-" khi chưa khắc ô nào.
static func summary(profile: Dictionary, rules: RulesData = null) -> String:
	var parts := PackedStringArray()
	for id in ids(rules):
		var lv := level(profile, id)
		if lv > 0:
			parts.append("%s:%d" % [id, lv])
	return ",".join(parts) if not parts.is_empty() else "-"
