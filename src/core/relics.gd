class_name Relics
extends RefCounted
## Thần khí (docs/02 §7.5): khung lõi. Danh sách đang có nằm ở `RunState.relics` (id, không chồng, lưu đầu phòng);
## bảng Thần khí đọc từ `assets/data/than_khi.json` (`than_khi: [{id, tham_so}]`, luồng C) qua `RulesData.relics` / `relic_order`.
##
## **Hiệu ứng** viết ở `skill_effects.gd` (luồng C), cùng các móc như kỹ năng:
##   on_relic(w, id)                 — vừa nhận (Vảy Rồng Mẹ +20 máu tối đa...)
##   modify_stats(w, stats)          — gọi lại sau mỗi lần nhận; đọc `w.has_relic(id)` (giảm sát thương, tốc chạy, lk_mult, shell_pct...)
##   on_room_start(w)                — đầu mỗi phòng, sau khi dựng phòng + hiện đợt 1 (Chiêng Đồng choáng quái)
##   tick(w)                         — mỗi bước (Trống Đồng mỗi 6 s, chiêng mỗi 10 s)
##   on_room_clear(w)                — sạch phòng chiến đấu (Ngọc Biển Đông hồi 8%)
## Tham số: `Relics.params(w.rules, id)` (= `tham_so` của dòng). Thần khí nào chưa có hiệu ứng thì chỉ hiện tên, không làm gì.


## Bể Thần khí còn rút được (theo thứ tự file, bỏ cái đã có, bỏ dòng `trong_so` ≤ 0).
static func pool(rules: RulesData, owned: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for id in rules.relic_order:
		if owned.has(id):
			continue
		var row: Dictionary = rules.relics.get(id, {})
		if float(row.get("trong_so", 10)) <= 0.0:
			continue
		out.append(id)
	return out


## Rút 1 Thần khí chưa có (luồng RNG `cards`); "" nếu hết.
static func draw(rules: RulesData, owned: Array, rng: RandomNumberGenerator) -> String:
	var p := pool(rules, owned)
	if p.is_empty():
		return ""
	var weights := PackedFloat32Array()
	var total := 0.0
	for id in p:
		var w := float((rules.relics.get(id, {}) as Dictionary).get("trong_so", 10))
		weights.append(w)
		total += w
	var roll := rng.randf() * total
	var acc := 0.0
	for i in p.size():
		acc += weights[i]
		if roll < acc:
			return p[i]
	return p[p.size() - 1]


static func params(rules: RulesData, id: String) -> Dictionary:
	var row: Dictionary = rules.relics.get(id, {})
	var tp: Variant = row.get("tham_so", {})
	return tp if tp is Dictionary else {}
