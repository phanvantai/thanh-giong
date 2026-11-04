extends RefCounted
## Test hàm dùng chung AIKit và dữ liệu quai.json (luồng B, docs/03 §2, 07 §5, 02 §5).

const AI_KINDS: PackedStringArray = ["lao", "huc", "ban_thang", "ban_toa", "nem_vong", "tach", "bay", "don_tho", "khien"]


## move_circle_fast phải cho **đúng bằng** Grid.move_circle (tất định, bản ghi phát lại không đổi theo đường đi nhanh/chậm).
func test_move_circle_fast_equals_move_circle(t: Object) -> bool:
	var rules := RulesData.get_default()
	var g := Grid.from_rows(rules.room("c1_01").get("luoi", []))
	var rows: Array = rules.room("c1_01").get("luoi", []).duplicate()
	rows[12] = "#~~~~~~##^^^^^.#"
	var g2 := Grid.from_rows(rows)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var mismatch := 0
	var fast_hits := 0
	for grid: Grid in [g, g2]:
		for i in 4000:
			var p := Vector2(rng.randf_range(-4.0, 260.0), rng.randf_range(-4.0, 420.0))
			var m := Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
			if i % 50 == 0:
				m *= 3.0  # cả bước > 4 px (đi đường chậm)
			var r := 4.0 if i % 3 == 0 else 6.0
			var fl := i % 4 == 0
			var a := grid.move_circle(p, m, r, fl)
			var b := AIKit.move_circle_fast(grid, p, m, r, fl)
			if a != b:
				mismatch += 1
			if b == p + m:
				fast_hits += 1
	t.eq(mismatch, 0, "đường nhanh = move_circle trên 8000 mẫu")
	t.check(fast_hits > 2000, "phần lớn mẫu đi thẳng (%d)" % fast_hits)
	return true


func test_fan_and_ray(t: Object) -> bool:
	var one := AIKit.fan_dirs(Vector2(0, 2), 1, 12.0)
	t.eq(one.size(), 1, "1 hướng")
	t.check(one[0].is_equal_approx(Vector2.DOWN), "1 hướng = chính hướng (đã chuẩn hóa)")
	var three := AIKit.fan_dirs(Vector2.RIGHT, 3, 15.0)
	t.near(rad_to_deg(three[0].angle()), -15.0, 0.001, "quạt 3: −15°")
	t.near(rad_to_deg(three[1].angle()), 0.0, 0.001, "quạt 3: 0°")
	t.near(rad_to_deg(three[2].angle()), 15.0, 0.001, "quạt 3: +15°")
	var three_side := AIKit.fan_dirs(Vector2.RIGHT, 3, 15.0, -1)
	t.near(rad_to_deg(three_side[0].angle()), -15.0, 0.001, "quạt lẻ: side không đổi gì")
	var two := AIKit.fan_dirs(Vector2.RIGHT, 2, 12.0)
	t.near(rad_to_deg(two[0].angle()), -6.0, 0.001, "quạt 2, side 0: đối xứng −6°")
	t.near(rad_to_deg(two[1].angle()), 6.0, 0.001, "quạt 2, side 0: +6°")
	var two_r := AIKit.fan_dirs(Vector2.RIGHT, 2, 12.0, 1)
	t.eq(two_r[0], Vector2.RIGHT, "quạt 2, side +1: một viên đúng hướng")
	t.near(rad_to_deg(two_r[1].angle()), 12.0, 0.001, "quạt 2, side +1: viên lệch +12°")
	var two_l := AIKit.fan_dirs(Vector2.RIGHT, 2, 12.0, -1)
	t.near(rad_to_deg(two_l[0].angle()), -12.0, 0.001, "quạt 2, side −1: viên lệch −12°")
	t.eq(two_l[1], Vector2.RIGHT, "quạt 2, side −1: một viên đúng hướng")
	var four := AIKit.fan_dirs(Vector2.RIGHT, 4, 10.0, 1)
	t.near(rad_to_deg(four[0].angle()), -10.0, 0.001, "quạt 4, side +1: −10, 0, +10, +20")
	t.eq(four[1], Vector2.RIGHT, "quạt 4: viên thứ hai đúng hướng")
	t.near(rad_to_deg(four[3].angle()), 20.0, 0.001, "quạt 4: +20°")
	var rows: Array = ["################"]
	for y in range(1, 25):
		rows.append("#..............#")
	rows.append("################")
	var g := Grid.from_rows(rows)
	t.near(AIKit.ray_length(g, Vector2(136, 200), Vector2.DOWN, 999.0), 200.0, 2.01, "tới tường đáy (y = 400)")
	t.near(AIKit.ray_length(g, Vector2(136, 200), Vector2.DOWN, 50.0), 50.0, 0.001, "cắt ở độ dài tối đa")
	t.near(AIKit.ray_length(g, Vector2(20, 200), Vector2.LEFT, 999.0), 4.0, 2.01, "sát tường trái")
	return true


func test_random_steps_and_param(t: Object) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 200:
		var s := AIKit.random_steps(rng, [0.5, 1.5], 1.0)
		if s < 30 or s > 90:
			t.check(false, "ngoài [30, 90]: %d" % s)
			break
	t.eq(AIKit.random_steps(rng, null, 1.0), 60, "không có khoảng → mặc định")
	t.eq(AIKit.param({"a": 1}, "a", 2), 1, "có khóa")
	t.eq(AIKit.param({}, "a", 2), 2, "mặc định")
	return true


## Lược đồ quai.json (07 §5) + luật đọc được (02 §5) cho mọi hàng — chặn sai sót khi M1+ thêm quái.
func test_quai_json_schema(t: Object) -> bool:
	var raw: Variant = RulesData.read_json("res://assets/data/quai.json")
	t.check(raw is Dictionary and (raw as Dictionary).get("quai") is Array, "quai.json có mảng `quai`")
	if not (raw is Dictionary):
		return true
	t.check((raw as Dictionary).has("_luoc_do"), "có _luoc_do cho các quái sau")
	var rows: Array = RulesData.rows_of(raw, "quai")
	t.check(rows.size() >= 1, "có ít nhất Tôm Binh")
	var ids := {}
	var nm := RulesData.get_default().budget
	var cap_normal := float((nm.get("tran_toc_dan", {}) as Dictionary).get("quai", 110))
	for rv: Variant in rows:
		var row: Dictionary = rv
		var id := str(row.get("id", ""))
		t.check(id != "" and not ids.has(id), "id rỗng hoặc trùng: '%s'" % id)
		ids[id] = true
		t.check(RegEx.create_from_string("^[a-z0-9_]+$").search(id) != null, "%s: id tiếng Việt không dấu, chữ thường" % id)
		for k: String in ["chuong", "hinh", "hb", "mau", "cham", "toc", "ai", "bay", "tham_so_ai"]:
			t.check(row.has(k), "%s: thiếu khóa %s" % [id, k])
		t.check(row.has("gia") and row.has("dan"), "%s: phải có gia và dan (null được)" % id)
		t.check(int(row.get("chuong", 0)) >= 1 and int(row.get("chuong", 0)) <= 5, "%s: chương 1..5 (1.1 thêm chương 4, 1.2 chương 5)" % id)
		t.check(float(row.get("mau", 0)) > 0.0, "%s: máu > 0" % id)
		t.check(float(row.get("hb", 0)) > 0.0, "%s: HB > 0" % id)
		var g: Variant = row.get("gia")
		t.check(g == null or (int(g) >= 1 and int(g) <= 4), "%s: gia 1..4 hoặc null" % id)
		var kinds: Array = row["ai"] if row.get("ai") is Array else [str(row.get("ai", ""))]
		for k: Variant in kinds:
			t.check(AI_KINDS.has(str(k)), "%s: kiểu AI lạ '%s' (9 kiểu, 03 §2)" % [id, str(k)])
			t.check(EnemyAI.has_kind(str(k)), "%s: chưa có src/core/ai/%s.gd — quái sẽ đứng yên" % [id, str(k)])
		var ps: Dictionary = row.get("tham_so_ai", {})
		# Khóa tham số phải có trong DEFAULTS của ít nhất một kiểu AI của quái (bắt lỗi gõ sai).
		var known := {}
		for k: Variant in kinds:
			var ai := EnemyAI.create(str(k), ps)
			var d: Variant = ai.get("DEFAULTS")
			if d is Dictionary:
				known.merge(d)
		for key: String in ps:
			if key in ["neo_ban", "tam", "khung"]:
				continue
			t.check(known.is_empty() or known.has(key), "%s: tham_so_ai.%s không kiểu AI nào đọc" % [id, key])
		# 02 §5: đạn quái thường ≤ 110 px/s; báo trước ≥ 0,45 s; chạm > 15 thì chạy ≤ 40 px/s (trừ AI chỉ gây chạm trong đòn đã báo).
		if ps.has("toc_dan"):
			t.check(float(ps["toc_dan"]) <= cap_normal, "%s: tốc đạn %.0f ≤ %.0f" % [id, float(ps["toc_dan"]), cap_normal])
		if kinds.has("ban_thang"):
			t.check(float(ps.get("ngam", 0.5)) >= 0.45, "%s: ngắm ≥ 0,45 s" % id)
		if float(row.get("cham", 0)) > 15.0 and not (kinds.has("huc") or kinds.has("lao")):
			t.check(float(row.get("toc", 0)) <= 40.0, "%s: chạm > 15 phải chạy ≤ 40 px/s" % id)
	return true
