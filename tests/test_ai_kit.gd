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


## Bảng `Grid.CLEAR_WALK / CLEAR_FLY` khớp `blocks_walk` (mọi loại ô, cửa đóng lẫn mở), và đường nhanh (move_circle, move_circle_fast)
## cho đúng bằng đường chậm `_push_out` — cả quái bay trên nước sâu / cọc, quái đi bộ trên lò rèn / bẫy kẹp.
func test_grid_bang_tra_ro_rang(t: Object) -> bool:
	var g := Grid.new()
	for tt in Grid.TILE_NAMES.size():
		g.cells[0] = tt
		for fl: bool in [false, true]:
			var clear: Array[int] = Grid.CLEAR_FLY if fl else Grid.CLEAR_WALK
			if clear[tt] != 0:
				for door: bool in [false, true]:
					g.door_open = door
					t.check(not g.blocks_walk(Vector2i(0, 0), fl), "ô %s (bay %s) trong bảng CLEAR nhưng chặn" % [Grid.TILE_NAMES[tt], fl])
	var rows: Array = RulesData.get_default().room("c1_01").get("luoi", []).duplicate()
	rows[6] = "#~~~~||LLkk~~~.#"
	rows[7] = "#~~~~||LLkk~~~.#"
	rows[12] = "#~~~~~~##^^^^^.#"
	var g2 := Grid.from_rows(rows)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var mismatch := 0
	var fast_hits := 0
	for i in 6000:
		var p := Vector2(rng.randf_range(-4.0, 260.0), rng.randf_range(-4.0, 420.0))
		var m := Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
		var r := 4.0 if i % 3 == 0 else 6.0
		var fl := i % 2 == 0
		var slow: Vector2 = g2._push_out(p + m, r, fl, m)   # = nhánh chậm của move_circle khi bước ≤ 4 px (1 phần)
		var a := g2.move_circle(p, m, r, fl)
		var b := AIKit.move_circle_fast(g2, p, m, r, fl)
		if a != slow or b != slow:
			mismatch += 1
		if g2._box_clear(p, p + m, r, fl):
			fast_hits += 1
	t.eq(mismatch, 0, "đường nhanh = _push_out trên 6000 mẫu")
	t.check(fast_hits > 1500, "nhiều mẫu đi đường nhanh (%d)" % fast_hits)
	return true


## NavField._build (bản viết thẳng) = bản Dial gốc (`_build_goc` dưới, chép nguyên văn trước tối ưu) trên mọi sơ đồ phòng, cả bay / đi bộ,
## một nguồn và đa nguồn (kể cả nguồn ngoài lưới, trùng, trên ô chặn) — trường dòng quyết định đường quái nên phải khớp từng ô.
func test_truong_dong_khop_ban_goc(t: Object) -> bool:
	var rules := RulesData.get_default()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var nav := NavField.new()
	nav.configure(rules)
	var mismatch := 0
	var cases := 0
	for id: String in rules.room_ids():
		var rows: Array = rules.room(id).get("luoi", [])
		if rows.size() != Grid.H:
			continue
		var g := Grid.from_rows(rows)
		g.tide_wet = rng.randi_range(0, 1) == 1
		for fl: bool in [false, true]:
			var cost := nav.costs(g, fl)
			for k in 3:
				var srcs: Array[Vector2i] = []
				for m in (1 if k == 0 else rng.randi_range(2, 40)):
					srcs.append(Vector2i(rng.randi_range(-1, Grid.W), rng.randi_range(-1, Grid.H)))
				if k == 2 and not srcs.is_empty():
					srcs.append(srcs[0])
				cases += 1
				if nav._build(cost, srcs) != _build_goc(cost, srcs, nav.slow_cost, nav.spike_cost):
					mismatch += 1
	t.eq(mismatch, 0, "trường dòng = bản gốc trên %d ca" % cases)
	t.check(cases > 50, "đủ ca (%d)" % cases)
	return true


static func _build_goc(cost: PackedByteArray, targets: Array[Vector2i], slow_cost: int, spike_cost: int) -> PackedInt32Array:
	var w := Grid.W
	var n := w * Grid.H
	var dist := PackedInt32Array()
	dist.resize(n)
	dist.fill(-1)
	var head := PackedInt32Array()
	head.resize(n * maxi(slow_cost, spike_cost) + 2)
	head.fill(-1)
	var node_cell := PackedInt32Array()
	var node_next := PackedInt32Array()
	var max_d := 0
	for tg in targets:
		if tg.x < 0 or tg.y < 0 or tg.x >= w or tg.y >= Grid.H:
			continue
		var i := tg.y * w + tg.x
		if dist[i] == 0:
			continue
		dist[i] = 0
		node_cell.append(i)
		node_next.append(head[0])
		head[0] = node_cell.size() - 1
	var d := 0
	while d <= max_d:
		var k := head[d]
		var order := PackedInt32Array()
		while k >= 0:
			order.append(node_cell[k])
			k = node_next[k]
		for j in range(order.size() - 1, -1, -1):
			var cur := order[j]
			if dist[cur] != d:
				continue
			var x := cur % w
			for step in 4:
				var ni := -1
				match step:
					0:
						if x > 0:
							ni = cur - 1
					1:
						if x < w - 1:
							ni = cur + 1
					2:
						if cur >= w:
							ni = cur - w
					3:
						if cur + w < n:
							ni = cur + w
				if ni < 0:
					continue
				var c := int(cost[ni])
				if c == 0:
					continue
				var nd := d + c
				if dist[ni] >= 0 and dist[ni] <= nd:
					continue
				dist[ni] = nd
				node_cell.append(ni)
				node_next.append(head[nd])
				head[nd] = node_cell.size() - 1
				if nd > max_d:
					max_d = nd
		d += 1
	return dist


## NavField._sync (bảng chi phí viết thẳng) = `Grid.walk_cost` từng ô: mọi loại ô × cửa đóng/mở × triều khô/dâng × bay/đi bộ.
func test_chi_phi_truong_dong_khop_walk_cost(t: Object) -> bool:
	var nav := NavField.new()
	nav.configure(RulesData.get_default())
	var mismatch := 0
	for door: bool in [false, true]:
		for wet: bool in [false, true]:
			var g := Grid.new()
			for i in Grid.W * Grid.H:
				g.cells[i] = i % Grid.TILE_NAMES.size()
			g.door_open = door
			g.tide_wet = wet
			g.version += 1
			for fl: bool in [false, true]:
				var cost := nav.costs(g, fl)
				for y in Grid.H:
					for x in Grid.W:
						if int(cost[y * Grid.W + x]) != g.walk_cost(Vector2i(x, y), fl, nav.slow_cost, nav.spike_cost):
							mismatch += 1
	t.eq(mismatch, 0, "chi phí trường dòng = walk_cost")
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
