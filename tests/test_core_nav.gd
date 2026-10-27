extends RefCounted
## Test trường dòng NavField (luồng A, THIET_KE_MAN §7.3, docs/06 §0.3): trọng số ô, cập nhật khi vật cản đổi, và **đo % quái kẹt**
## trên mọi sơ đồ chiến đấu đang có + 8 sơ đồ mẫu của thiết kế màn (`bao-cao/phong-cach/thiet-ke-man/mau_phong_c1.json`).
## Đo đầy đủ (mọi điểm `s` × mọi chỗ đứng cách 3 ô, cả cách lái thẳng cũ): `GODOT --headless --path . -s res://tools/do_quai_ket.gd`.

const MAU_PHONG := "bao-cao/phong-cach/thiet-ke-man/mau_phong_c1.json"


## Sơ đồ mẫu thiết kế màn (id → hàng sơ đồ); {} nếu không có file (chạy ngoài repo).
static func sample_rooms() -> Dictionary:
	var path := ProjectSettings.globalize_path("res://").path_join(MAU_PHONG).simplify_path()
	var out := {}
	if not FileAccess.file_exists(path):
		return out
	var v: Variant = RulesData.read_json(path)
	if v is Array:
		for row: Variant in v:
			if row is Dictionary:
				out[str((row as Dictionary).get("id", ""))] = row
	return out


## Mọi sơ đồ chiến đấu cần đo: assets/data/phong (loai chien_dau / tinh_anh) + mẫu thiết kế màn.
static func combat_rooms(rules: RulesData) -> Dictionary:
	var out := {}
	for id in rules.room_ids():
		var row := rules.room(id)
		if str(row.get("loai", "")) in ["chien_dau", "tinh_anh"]:
			out[id] = row
	out.merge(sample_rooms())
	return out


## Một quái đi bộ bán kính `r` đi từ `from` tới `target` theo NavField (hướng chính, kẹt thì thử lệch ±45°/±90° như AIKit.walk).
## `mode`: "nav" (NavField), "thang" (lái thẳng cũ: hướng tới đích + lệch). Trả true nếu tới trong `max_px` quãng đi.
static func walk_reaches(g: Grid, nav: NavField, from: Vector2, target: Vector2, r: float, mode: String, max_px: float = 2400.0) -> bool:
	var pos := from
	var stepd := 2.0
	var travelled := 0.0
	var idle := 0
	while travelled < max_px:
		if pos.distance_to(target) <= 10.0:
			return true
		var d := Vector2.ZERO
		if mode == "nav":
			d = nav.dir_toward(g, pos, target, false, r)
		else:
			d = (target - pos).normalized()
		if d == Vector2.ZERO:
			return true
		var moved := false
		for a: float in [0.0, PI * 0.25, -PI * 0.25, PI * 0.5, -PI * 0.5]:
			var n := d.rotated(a) if a != 0.0 else d
			var np := g.move_circle(pos, n * stepd, r, false)
			if (np - pos).dot(n) >= stepd * 0.3:
				pos = np
				moved = true
				break
		travelled += stepd
		if not moved:
			idle += 1
			if idle > 40:
				return false
		else:
			idle = 0
	return false


## Đo kẹt trên một lưới: mọi điểm `s` × chỗ đứng cách `stride` ô (ô đi được, tới được bằng BFS). Trả [số cặp, số cặp kẹt].
static func measure(rows: Array, r: float, mode: String, stride: int) -> Array:
	var g := Grid.from_rows(rows)
	var nav := NavField.new()
	var pairs := 0
	var stuck := 0
	for s in g.spawn_ground:
		for y in range(1, Grid.H - 1, stride):
			for x in range(1, Grid.W - 1, stride):
				var c := Vector2i(x, y)
				if g.blocks_walk(c, false) or g.tile(c) == Grid.SPIKE:
					continue
				if c == s or g.find_path(s, c, false).is_empty():
					continue
				pairs += 1
				if not walk_reaches(g, nav, Grid.cell_center(s), Grid.cell_center(c), r, mode):
					stuck += 1
	return [pairs, stuck]


# ---------------------------------------------------------------- test

func test_truong_trong_so(t: Object) -> bool:
	var rows: Array = ["################"]
	for y in range(1, 25):
		rows.append("#..............#")
	rows.append("################")
	rows[10] = "#^^^^^^^^^^^^^.#"   # dải gai, chừa một khe ở cột 14
	rows[20] = "#,,,,,,,,,,,,,,#"   # dải nước nông
	rows[24] = "#.......P......#"
	var g := Grid.from_rows(rows)
	var nav := NavField.new()
	var f := nav.field(g, Vector2i(1, 5), false)
	t.eq(f[5 * Grid.W + 1], 0, "ô đích = 0")
	t.eq(f[5 * Grid.W + 2], 1, "sàn chi phí 1")
	t.eq(f[0], -1, "ô tường = -1")
	# Qua gai (6) hay vòng qua khe cột 14: từ (1, 11) đi thẳng lên tốn 6 + 5 = 11, vòng qua khe tốn 13 + 2 + 13 + ... > 11 → giá trị đúng 11.
	t.eq(f[11 * Grid.W + 1], 11, "đi thẳng qua một ô gai tốn 6")
	# Hàng nước nông: ô (1, 20) từ (1, 21) — chi phí vào ô nước nông là 2.
	var f2 := nav.field(g, Vector2i(1, 21), false)
	t.eq(f2[20 * Grid.W + 1], 2, "vào ô nước nông tốn 2")
	t.eq(f2[19 * Grid.W + 1], 3, "qua nước nông rồi sàn")
	var flying := nav.field(g, Vector2i(1, 5), true)
	t.eq(flying[11 * Grid.W + 1], 6, "quái bay: gai không tốn thêm")
	# Đệm: hỏi lại cùng đích không dựng lại.
	var b0 := nav.builds
	nav.field(g, Vector2i(1, 5), false)
	t.eq(nav.builds, b0, "trường đã đệm")
	return true


func test_cap_nhat_khi_vat_can_doi(t: Object) -> bool:
	var rows: Array = ["######DDD#######"]
	for y in range(1, 25):
		rows.append("#..............#")
	rows.append("################")
	rows[12] = "#oooooooooooooo#"   # hàng vò chặn ngang phòng
	rows[24] = "#.......P......#"
	var g := Grid.from_rows(rows)
	var nav := NavField.new()
	var f := nav.field(g, Vector2i(8, 5), false)
	t.eq(f[20 * Grid.W + 8], -1, "hàng vò còn nguyên: không tới được")
	t.eq(nav.dir_toward(g, Grid.cell_center(Vector2i(8, 20)), Grid.cell_center(Vector2i(8, 5)), false, 6.0).y < 0.0, true,
		"không tới được → đi thẳng (lực đẩy tường lo)")
	var v0 := g.version
	g.set_tile(Vector2i(3, 12), Grid.FLOOR)   # một vò vỡ
	t.check(g.version > v0, "set_tile tăng version")
	f = nav.field(g, Vector2i(8, 5), false)
	t.check(f[20 * Grid.W + 8] > 0, "vò vỡ: trường dựng lại, tới được qua khe")
	var d := nav.dir_toward(g, Grid.cell_center(Vector2i(8, 13)), Grid.cell_center(Vector2i(8, 5)), false, 6.0)
	t.check(d.x < -0.3, "đi về phía khe (trái), được %s" % str(d))
	# Cửa mở / triều đổi cũng tăng version.
	var v1 := g.version
	g.door_open = true
	t.check(g.version > v1, "mở cửa tăng version")
	var v2 := g.version
	g.tide_wet = true
	t.check(g.version > v2, "triều dâng tăng version")
	return true


func test_tranh_gai(t: Object) -> bool:
	# Dải gai rộng chắn giữa phòng, có lối vòng qua sàn ở mép phải: quái đi bộ theo trường dòng vòng qua thay vì giẫm gai.
	var rows: Array = ["######DDD#######"]
	for y in range(1, 25):
		rows.append("#..............#")
	rows.append("################")
	for y in range(10, 14):
		rows[y] = "#^^^^^^^^^^^...#"
	rows[24] = "#.......P......#"
	var g := Grid.from_rows(rows)
	var nav := NavField.new()
	var pos := Grid.cell_center(Vector2i(4, 18))
	var target := Grid.cell_center(Vector2i(4, 5))
	var on_spike := 0
	for _i in 600:
		if pos.distance_to(target) < 6.0:
			break
		var d := nav.dir_toward(g, pos, target, false, 6.0)
		pos = g.move_circle(pos, d * 2.0, 6.0, false)
		if g.tile(Grid.cell_of(pos)) == Grid.SPIKE:
			on_spike += 1
	t.check(pos.distance_to(target) < 6.0, "tới đích (vòng qua lối sàn), còn %.1f px" % pos.distance_to(target))
	t.eq(on_spike, 0, "không giẫm ô gai nào")
	return true


func test_dir_tat_dinh(t: Object) -> bool:
	var rules := RulesData.get_default()
	var rows: Array = rules.room("c1_03").get("luoi", [])
	var g := Grid.from_rows(rows)
	var a := NavField.new()
	var b := NavField.new()
	for s in g.spawn_ground:
		var p := Grid.cell_center(s)
		var target := Grid.cell_center(g.player_start)
		t.eq(a.dir_toward(g, p, target, false, 6.0), b.dir_toward(g, p, target, false, 6.0), "hai bản NavField cùng hướng (%s)" % str(s))
	return true


## Đo % quái kẹt (mục tiêu 0%, THIET_KE_MAN §7.2): mọi sơ đồ chiến đấu + 8 sơ đồ mẫu, quái đi bộ hb 8 (Cua Đá, to nhất),
## mọi điểm `s` × chỗ đứng cách 5 ô. (Đo dày hơn, hb 6 + 8, so với AIKit và lái thẳng: tools/do_quai_ket.gd — 0/9514 cặp kẹt lúc viết.)
func test_khong_ket_moi_so_do(t: Object) -> bool:
	var rooms := combat_rooms(RulesData.get_default())
	t.check(rooms.size() >= 8, "có sơ đồ để đo (%d)" % rooms.size())
	var total := 0
	for id: String in rooms:
		var rows: Array = (rooms[id] as Dictionary).get("luoi", [])
		for r: float in [8.0]:
			var m := measure(rows, r, "nav", 5)
			total += int(m[0])
			t.eq(int(m[1]), 0, "%s hb %d: %d/%d cặp kẹt" % [id, int(r), int(m[1]), int(m[0])])
	t.check(total > 300, "đủ cặp đo (%d)" % total)
	if sample_rooms().is_empty():
		print("    test_khong_ket_moi_so_do: không thấy %s — chỉ đo assets/data/phong" % MAU_PHONG)
	return true
