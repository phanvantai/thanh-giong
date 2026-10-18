class_name Skills
extends RefCounted
## Kỹ năng đang có trong lượt (id → số chồng) và rút thẻ (docs/02 §7.1, docs/07 §8).
## M0b: rút 3 thẻ khác nhau theo `trong_so` trong bể hợp lệ (đã mở khóa, chưa đủ chồng); thiếu thì bù `tr_hoi_15`.
## M1 (luồng A + C): rút bậc trước (Thường/Quý/Thần theo data), Song Kỹ, luật lượt đầu, đổi thẻ có trọng số riêng.
## Hiệu ứng của kỹ năng KHÔNG ở đây mà ở `skill_effects.gd` (luồng C).

const HEAL_CARD := "tr_hoi_15"

var stacks: Dictionary = {}   # id → int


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


## Bể thẻ hợp lệ theo thứ tự file (tất định).
static func pool(rules: RulesData, owned: Dictionary, unlocked: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for id in rules.skill_order:
		var row: Dictionary = rules.skills[id]
		var lock: Variant = row.get("mo_khoa")
		if lock != null and not unlocked.has(id):
			continue
		if int(owned.get(id, 0)) >= int(row.get("chong_toi_da", 1)):
			continue
		out.append(id)
	return out


## Rút `n` thẻ khác nhau theo trọng số `trong_so` bằng luồng RNG `cards`.
static func draw_offer(rules: RulesData, owned: Dictionary, unlocked: Array, rng: RandomNumberGenerator, n: int = 3) -> PackedStringArray:
	var candidates := pool(rules, owned, unlocked)
	var weights := PackedFloat32Array()
	for id in candidates:
		var row: Dictionary = rules.skills[id]
		weights.append(maxf(0.0, float(row.get("trong_so", 10))))
	var out := PackedStringArray()
	while out.size() < n and candidates.size() > 0:
		var total := 0.0
		for w in weights:
			total += w
		var idx := 0
		if total > 0.0:
			var roll := rng.randf() * total
			var acc := 0.0
			idx = weights.size() - 1
			for i in weights.size():
				acc += weights[i]
				if roll < acc:
					idx = i
					break
		else:
			idx = rng.randi_range(0, candidates.size() - 1)
		out.append(candidates[idx])
		candidates.remove_at(idx)
		weights.remove_at(idx)
	while out.size() < n:
		out.append(HEAL_CARD)
	return out
