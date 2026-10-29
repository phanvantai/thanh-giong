class_name Skills
extends RefCounted
## Kỹ năng đang có trong lượt (id → số chồng) và rút thẻ (docs/02 §7.1, §7.4, §14; docs/07 §8).
## Rút thẻ: mỗi ô rút **bậc** trước (Thường 62% · Quý 30% · Thần 8% — `ky_nang.json › ti_le_bac`), rồi rút kỹ năng trong bậc theo
## `trong_so` (mặc định 10; ≤ 0 = không ra). Bậc Thần = Song Kỹ đang đủ điều kiện (`song_ky.json`, có ≥ 1 kỹ năng mỗi hành của cặp);
## không có thì ô đó rút bậc Quý. Bậc rút được mà hết thẻ thì lấy bậc khác (Quý → Thường, Thường → Quý). 3 thẻ khác nhau;
## bể hết thì bù `tr_hoi_15` (02 §14). Trùm phụ: cả 3 thẻ bậc Quý trở lên (`min_tier = "quy"`). Lượt đầu đời, phòng 2: ≥ 1 thẻ Quý.
## Hiệu ứng của kỹ năng KHÔNG ở đây mà ở `skill_effects.gd` (luồng C).

const HEAL_CARD := "tr_hoi_15"
const THUONG := "thuong"
const QUY := "quy"
const THAN := "than"
const TIER_RANK := {"thuong": 0, "quy": 1, "than": 2}

var stacks: Dictionary = {}   # id → int (kỹ năng thường + Song Kỹ đã lấy)


func add(id: String) -> int:
	stacks[id] = int(stacks.get(id, 0)) + 1
	return int(stacks[id])


func count(id: String) -> int:
	return int(stacks.get(id, 0))


func has(id: String) -> bool:
	return count(id) > 0


func to_dict() -> Dictionary:
	return stacks.duplicate()


func from_dict(d: Dictionary) -> void:
	stacks.clear()
	for k: String in d:
		stacks[k] = int(d[k])


## Bậc của một thẻ: "thuong" | "quy" | "than" (Song Kỹ) | "" (thẻ Hồi 15% máu, id lạ).
static func tier_of(rules: RulesData, id: String) -> String:
	if rules.twins.has(id):
		return THAN
	if rules.skills.has(id):
		return str((rules.skills[id] as Dictionary).get("bac", THUONG))
	return ""


## Hành của kỹ năng (Song Kỹ: "").
static func element_of(rules: RulesData, id: String) -> String:
	return str((rules.skills.get(id, {}) as Dictionary).get("hanh", ""))


## Bể kỹ năng thường hợp lệ theo thứ tự file (tất định): đã mở khóa, chưa đủ chồng, `trong_so` > 0.
static func pool(rules: RulesData, owned: Dictionary, unlocked: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for id in rules.skill_order:
		var row: Dictionary = rules.skills[id]
		var lock: Variant = row.get("mo_khoa")
		if lock != null and not unlocked.has(id):
			continue
		if int(owned.get(id, 0)) >= int(row.get("chong_toi_da", 1)):
			continue
		if float(row.get("trong_so", 10)) <= 0.0:
			continue
		out.append(id)
	return out


## Hành đang có (≥ 1 kỹ năng).
static func owned_elements(rules: RulesData, owned: Dictionary) -> Dictionary:
	var out := {}
	for id: String in owned:
		if int(owned[id]) <= 0:
			continue
		var h := element_of(rules, id)
		if h != "":
			out[h] = true
	return out


## Song Kỹ đủ điều kiện (02 §7.4): có ≥ 1 kỹ năng của mỗi hành trong cặp, chưa lấy.
static func eligible_twins(rules: RulesData, owned: Dictionary) -> PackedStringArray:
	var els := owned_elements(rules, owned)
	var out := PackedStringArray()
	for id in rules.twin_order:
		if int(owned.get(id, 0)) > 0:
			continue
		var row: Dictionary = rules.twins[id]
		if float(row.get("trong_so", 10)) <= 0.0:
			continue
		var cap: Array = row.get("cap", [])
		if cap.size() >= 2 and els.has(str(cap[0])) and els.has(str(cap[1])):
			out.append(id)
	return out


## Song Kỹ sẽ đủ điều kiện **nếu lấy** thẻ `id` (dấu "→ Song Kỹ" trên thẻ, 02 §7.1); "" nếu không.
static func completes_twin(rules: RulesData, owned: Dictionary, id: String) -> String:
	if not rules.skills.has(id):
		return ""
	var before := eligible_twins(rules, owned)
	var after_owned := owned.duplicate()
	after_owned[id] = int(after_owned.get(id, 0)) + 1
	for t in eligible_twins(rules, after_owned):
		if not before.has(t):
			return t
	return ""


## Tỉ lệ bậc {thuong, quy, than} (`ky_nang.json › ti_le_bac`, mặc định 02 §7.1). `than_bonus` lấy từ Thường (Mặt Trống Thiên Cơ, M2).
static func tier_rates(rules: RulesData, than_bonus: float = 0.0) -> Dictionary:
	var src: Variant = rules.skill_meta.get("ti_le_bac", null)
	if not (src is Dictionary):
		src = rules.budget.get("ti_le_bac", {})
	var t: Dictionary = src if src is Dictionary else {}
	var thuong := float(t.get(THUONG, 0.62))
	var quy := float(t.get(QUY, 0.30))
	var than := float(t.get(THAN, 0.08))
	var moved := minf(thuong, maxf(0.0, than_bonus))
	return {THUONG: thuong - moved, QUY: quy, THAN: than + moved}


## Rút `n` thẻ khác nhau (luồng RNG `cards`). `opts`: `min_tier` ("" | "quy"), `guarantee_quy` (bool: ≥ 1 thẻ Quý trở lên),
## `than_bonus` (float), `tier_only` ("thuong" | "quy": mọi ô đúng bậc đó, hết thẻ thì bậc kia — Chợ "kỹ năng Quý", Hành Trang; không rút bậc).
## Mỗi ô: 1 lần randf chọn bậc (trừ khi `tier_only`) + 1 lần randf chọn thẻ (nếu bậc có thẻ).
static func draw_offer(rules: RulesData, owned: Dictionary, unlocked: Array, rng: RandomNumberGenerator, n: int = 3,
		opts: Dictionary = {}) -> PackedStringArray:
	var g_thuong := PackedStringArray()
	var g_quy := PackedStringArray()
	# "Nhất hành" (thử thách ngày, `opts.hanh`): chỉ kỹ năng của hành đó + trung tính, không Song Kỹ; thiếu thẻ thì bù HEAL_CARD (02 §14).
	var only := str(opts.get("hanh", ""))
	for id in pool(rules, owned, unlocked):
		if only != "" and not str((rules.skills[id] as Dictionary).get("hanh", "")) in [only, "trung_tinh"]:
			continue
		if tier_of(rules, id) == QUY:
			g_quy.append(id)
		else:
			g_thuong.append(id)   # bậc lạ / "than" ghi nhầm ở kỹ năng thường → coi như Thường
	var groups := {THUONG: g_thuong, QUY: g_quy, THAN: eligible_twins(rules, owned) if only == "" else PackedStringArray()}
	var rates := tier_rates(rules, float(opts.get("than_bonus", 0.0)))
	var min_tier := str(opts.get("min_tier", ""))
	var tier_only := str(opts.get("tier_only", ""))
	var out := PackedStringArray()
	for _slot in n:
		var tier := tier_only if tier_only == THUONG or tier_only == QUY else _roll_tier(rates, min_tier, rng)
		var id := _pick_in_tiers(rules, groups, _fallback_order(tier, min_tier), out, rng)
		if id == "":
			break
		out.append(id)
	if bool(opts.get("guarantee_quy", false)) and not out.is_empty():
		var has_quy := false
		for id in out:
			if TIER_RANK.get(tier_of(rules, id), 0) >= 1:
				has_quy = true
		if not has_quy:
			var last := out.size() - 1
			var keep := out.slice(0, last)
			var id := _pick_in_tiers(rules, groups, [QUY], keep, rng)
			if id != "":
				out[last] = id
	while out.size() < n:
		out.append(HEAL_CARD)
	return out


static func _roll_tier(rates: Dictionary, min_tier: String, rng: RandomNumberGenerator) -> String:
	var t_thuong := 0.0 if min_tier == QUY else float(rates[THUONG])
	var t_quy := float(rates[QUY])
	var t_than := float(rates[THAN])
	var total := t_thuong + t_quy + t_than
	var roll := rng.randf() * maxf(total, 0.000001)
	if roll < t_thuong:
		return THUONG
	if roll < t_thuong + t_quy:
		return QUY
	return THAN


## Thứ tự lấy bậc khi bậc rút được không còn thẻ: Thần → Quý → Thường; Quý → Thường; Thường → Quý.
## Trùm phụ (min_tier quy): Thần → Quý → Thường, Quý → Thường (thiếu Quý thì vẫn có thẻ, không bù Hồi 15% vội).
static func _fallback_order(tier: String, _min_tier: String) -> Array:
	match tier:
		THAN:
			return [THAN, QUY, THUONG]
		QUY:
			return [QUY, THUONG]
	return [THUONG, QUY]


## Rút 1 thẻ chưa có trong `taken` theo `trong_so`, thử lần lượt các bậc trong `order`. "" nếu hết.
static func _pick_in_tiers(rules: RulesData, groups: Dictionary, order: Array, taken: PackedStringArray, rng: RandomNumberGenerator) -> String:
	for tier: String in order:
		var cands := PackedStringArray()
		var weights := PackedFloat32Array()
		var total := 0.0
		for id in (groups[tier] as PackedStringArray):
			if taken.has(id):
				continue
			var row: Dictionary = rules.twins[id] if tier == THAN else rules.skills[id]
			var w := maxf(0.0, float(row.get("trong_so", 10)))
			if w <= 0.0:
				continue
			cands.append(id)
			weights.append(w)
			total += w
		if cands.is_empty():
			continue
		var roll := rng.randf() * total
		var acc := 0.0
		for i in cands.size():
			acc += weights[i]
			if roll < acc:
				return cands[i]
		return cands[cands.size() - 1]
	return ""
