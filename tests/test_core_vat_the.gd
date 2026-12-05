extends RefCounted
## Test vật tương tác trong lõi (luồng A, THIET_KE_MAN §3.3–§3.4, §6; docs/06 §0.3): ký tự lưới mới, ma trận "chặn gì", vò, vò dầu rái
## (nổ hai phe, lan, tự ngắm ưu tiên), cọc đáy, lưới (chậm, rồng xé), nước nông (chậm + tốc đánh), bãi triều (nhịp, lệch pha, rút khi sạch),
## sò tai tượng, gai với quái, `gioi_han` cả phòng, `yeu_to_tu_phong`, cửa lệch, hiển thị HD (project.godot).

const CORE := "res://tests/test_core.gd"
const NAV := preload("res://tests/test_core_nav.gd")


static func header(seed_v: int, extra: Dictionary = {}) -> Dictionary:
	var T: GDScript = load(CORE)
	return T.call("header", seed_v, extra)


static func open_rows() -> Array:
	var T: GDScript = load(CORE)
	return T.call("open_rows")


## World bắt đầu rồi thay phòng bằng lưới `rows` (không quái, không đợt, cửa đóng); Props dựng lại cho lưới mới.
static func sandbox_rows(rows: Array, seed_v: int = 1) -> World:
	var w := World.new()
	w.start(header(seed_v))
	w.take_events()
	w.enemies.clear()
	w.enemy_bullets.clear()
	w.telegraphs.clear()
	w.grid = Grid.from_rows(rows)
	w.nav.invalidate()
	w.props = Props.new()
	w.props.setup(w, {})
	w.player.reset_for_room(Grid.cell_center(w.grid.player_start))
	w.room.wave_index = w.room.waves_total
	w.room.cleared = true
	w.room.card_delay_steps = -1
	w.strict = false
	return w


static func dummy(w: World, p: Vector2, hp: float, kind: String = "tom_binh") -> Enemy:
	var e := Spawner.make_enemy(w, kind, p, false)
	e.ai.clear()
	e.spawn_steps = 0
	e.hp_max = hp
	e.hp = hp
	w.enemies.append(e)
	return e


static func rows_with(changes: Dictionary) -> Array:
	var rows := open_rows()
	for y: int in changes:
		rows[y] = changes[y]
	return rows


static func count_type(events: Array[Dictionary], type: String) -> int:
	var n := 0
	for e in events:
		if e["type"] == type:
			n += 1
	return n


static func first_of(events: Array[Dictionary], type: String) -> Dictionary:
	for e in events:
		if e["type"] == type:
			return e
	return {}


static func run(w: World, n: int, f: InputFrame = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var fr := f if f != null else InputFrame.new()
	for _i in n:
		out.append_array(w.step(fr))
	return out


## Bắn một viên đạn (phe `side`) từ dưới lên vào ô `c`; chạy tới khi viên tan. Trả sự kiện.
static func shoot_cell(w: World, c: Vector2i, side: String) -> Array[Dictionary]:
	var at := Grid.cell_center(c) + Vector2(0, 30)
	if side == "player":
		w.player_bullets.spawn(at, Vector2(0, -220), 3.0, 1.0)
	else:
		w.enemy_bullets.spawn(at, Vector2(0, -220), 3.0, 5.0)
	var bm := w.player_bullets if side == "player" else w.enemy_bullets
	var out: Array[Dictionary] = []
	for _i in 30:
		out.append_array(w.step(InputFrame.new()))
		if bm.count == 0:
			break
	return out


# ---------------------------------------------------------------- lưới, ma trận chặn

func test_ky_tu_va_ma_tran_chan(t: Object) -> bool:
	var rows := rows_with({5: "#.oxz|nt,^.....#"})
	var g := Grid.from_rows(rows)
	t.eq(g.errors.size(), 0, "lưới có ký tự mới không lỗi: %s" % str(g.errors))
	var expect := {
		2: [Grid.CRATE, true, true, true], 3: [Grid.OIL_JAR, true, true, true], 4: [Grid.CLAM, true, true, true],
		5: [Grid.STAKE, true, false, false], 6: [Grid.NET, false, false, false], 7: [Grid.TIDE, false, false, false],
		8: [Grid.SHALLOW, false, false, false], 9: [Grid.SPIKE, false, false, false],
	}
	for x: int in expect:
		var e: Array = expect[x]
		var c := Vector2i(x, 5)
		t.eq(g.tile(c), int(e[0]), "ô (%d,5) đúng loại" % x)
		t.eq(g.blocks_walk(c, false), bool(e[1]), "ô (%d,5) chặn đi bộ" % x)
		t.eq(g.blocks_bullet(c), bool(e[2]), "ô (%d,5) chặn đạn" % x)
		t.eq(g.blocks_walk(c, true), bool(e[3]), "ô (%d,5) chặn quái bay" % x)
	# Bảng tra chặn (Grid._WALK_BLOCK/_BULLET_BLOCK/_PROP) đủ cột cho mọi loại ô; ô cũ giữ đúng luật M0b; ngoài lưới = tường.
	t.eq(Grid._WALK_BLOCK.size(), Grid.TILE_NAMES.size(), "bảng chặn đi đủ loại ô")
	t.eq(Grid._BULLET_BLOCK.size(), Grid.TILE_NAMES.size(), "bảng chặn đạn đủ loại ô")
	t.eq(Grid._PROP.size(), Grid.TILE_NAMES.size(), "bảng vật thể đủ loại ô")
	var old := Grid.from_rows(rows_with({5: "#~L.TMC^,......#"}))
	var old_expect := {1: [true, false, false], 2: [false, false, false], 4: [true, false, true], 5: [true, false, true], 6: [true, false, true],
		7: [false, false, false], 8: [false, false, false]}
	for x: int in old_expect:
		var e2: Array = old_expect[x]
		var c2 := Vector2i(x, 5)
		t.eq(old.blocks_walk(c2, false), bool(e2[0]), "ô cũ (%d,5) chặn đi bộ" % x)
		t.eq(old.blocks_bullet(c2), bool(e2[1]), "ô cũ (%d,5) chặn đạn" % x)
		t.eq(old.blocks_walk(c2, true), bool(e2[2]), "ô cũ (%d,5) chặn quái bay" % x)
	var door := Vector2i(6, 0)
	t.eq(old.tile(door), Grid.DOOR, "hàng 0 có cửa")
	t.check(old.blocks_walk(door) and old.blocks_bullet(door), "cửa đóng chặn đi + đạn")
	old.door_open = true
	t.check(not old.blocks_walk(door) and not old.blocks_bullet(door), "cửa mở thông")
	t.check(old.blocks_walk(Vector2i(-1, 3), true) and old.blocks_bullet(Vector2i(3, 26)) and not old.is_prop(Vector2i(16, 0)), "ngoài lưới = tường")
	t.eq(g.prop_cells, [Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5)] as Array[Vector2i], "prop_cells theo thứ tự đọc lưới")
	t.eq(g.tide_cells.size(), 1, "tide_cells")
	t.check(g.is_shallow(Vector2i(8, 5)), "',' là nước nông")
	t.check(not g.is_shallow(Vector2i(7, 5)), "triều khô không phải nước nông")
	g.tide_wet = true
	t.check(g.is_shallow(Vector2i(7, 5)), "triều dâng = nước nông")
	# Đường bắn tới chính ô vật thể (ignore_end).
	var from := Grid.cell_center(Vector2i(2, 12))
	t.check(not g.line_of_sight(from, Grid.cell_center(Vector2i(2, 5))), "vò chặn đạn: không thấy tâm vò theo luật thường")
	t.check(g.line_of_sight(from, Grid.cell_center(Vector2i(2, 5)), true), "ignore_end: ngắm được chính vò")
	t.check(g.line_of_sight(Grid.cell_center(Vector2i(5, 12)), Grid.cell_center(Vector2i(5, 3))), "cọc đáy không chặn đạn")
	# Mọi sơ đồ mẫu thiết kế màn dựng được (ký hiệu theo mau_phong_c1.json).
	var samples := NAV.sample_rooms()
	for id: String in samples:
		var gg := Grid.from_rows((samples[id] as Dictionary).get("luoi", []))
		t.eq(gg.errors.size(), 0, "sơ đồ mẫu %s dựng được: %s" % [id, str(gg.errors)])
	return true


# ---------------------------------------------------------------- vò, vò dầu

func test_vo_vo_sau_3_don_hai_phe(t: Object) -> bool:
	var w := sandbox_rows(rows_with({8: "#......o.......#"}))
	var c := Vector2i(7, 8)
	t.eq(int(w.props.hp[c.y * Grid.W + c.x]), 3, "vò 3 đòn")
	var ev := shoot_cell(w, c, "player")
	var h := first_of(ev, Events.PROP_HIT)
	t.eq(int(h.get("hp", -1)), 2, "đạn ta: còn 2")
	ev = shoot_cell(w, c, "enemy")
	t.eq(str(first_of(ev, Events.PROP_HIT).get("side", "")), "enemy", "đạn địch cũng mòn vò")
	t.eq(w.grid.tile(c), Grid.CRATE, "2 đòn: vò còn")
	# Đạn xuyên cũng chỉ 1 đòn và dừng ở vò.
	w.player_bullets.spawn(Grid.cell_center(c) + Vector2(0, 30), Vector2(0, -220), 3.0, 1.0, 0, 5)
	var v0 := w.grid.version
	ev = run(w, 20)
	t.eq(count_type(ev, Events.PROP_HIT), 1, "đạn xuyên: 1 đòn")
	t.eq(w.player_bullets.count, 0, "đạn xuyên dừng ở vò")
	t.eq(w.grid.tile(c), Grid.FLOOR, "3 đòn: vò vỡ thành sàn")
	t.check(w.grid.version > v0, "vò vỡ tăng version lưới (trường dòng dựng lại)")
	var br := first_of(ev, Events.PROP_BROKEN)
	t.eq(str(br.get("kind", "")), "vo", "prop_broken kind vo")
	t.check(str(br.get("drop", "")) in ["vo_so", "long_khi"], "vò rơi vỏ sò hoặc Long Khí")
	if str(br.get("drop", "")) == "vo_so":
		t.eq(w.pickups.count, 1, "rơi 1 đống vỏ sò")
	else:
		t.near(w.player.long_khi, 3.0, 0.001, "+3 Long Khí")
	# Đủ nhiều seed: cả hai kiểu rơi đều xảy ra (50/50, luồng combat).
	var kinds := {}
	for sd in range(1, 21):
		var w2 := sandbox_rows(rows_with({8: "#......o.......#"}), sd)
		for _k in 3:
			for e: Dictionary in shoot_cell(w2, c, "player"):
				if e["type"] == Events.PROP_BROKEN:
					kinds[str(e["drop"])] = true
	t.check(kinds.has("vo_so") and kinds.has("long_khi"), "20 seed ra cả vỏ sò lẫn Long Khí: %s" % str(kinds.keys()))
	return true


func test_vo_dau_chay_no_lan(t: Object) -> bool:
	# Hàng 8: vò dầu ở cột 4 và 6 (cách 32 px: lan), cột 12 (xa: không lan).
	var w := sandbox_rows(rows_with({8: "#...x.x.....x..#"}))
	var a := Vector2i(4, 8)
	var near := dummy(w, Grid.cell_center(Vector2i(5, 8)), 200.0)       # cách vò a 16 px: trong vòng nổ (ngoài đường đạn)
	var far := dummy(w, Grid.cell_center(Vector2i(4, 12)), 200.0)        # ngoài
	w.player.pos = Grid.cell_center(Vector2i(5, 9))                       # cách vò a ~ 22 px: trong vòng nổ
	w.player.cooldown = 1.0e6                                             # không tự đánh (đo riêng vò)
	var ev := shoot_cell(w, a, "player")
	t.eq(w.grid.tile(a), Grid.OIL_JAR, "1 đòn: vò dầu còn")
	w.player.invuln_steps = 0
	ev = shoot_cell(w, a, "player")
	t.eq(w.grid.tile(a), Grid.FLOOR, "2 đòn: vò dầu vỡ")
	var ig := first_of(ev, Events.PROP_IGNITED)
	t.near(float(ig.get("seconds", 0.0)), 0.6, 0.001, "cháy âm ỉ 0,6 s")
	var ring: Telegraph = null
	for tg in w.telegraphs:
		if tg.kind == Telegraph.RING and tg.owner_uid == 0:
			ring = tg
	t.check(ring != null, "vòng đỏ hiện ngay")
	if ring != null:
		t.near(ring.radius, 28.0, 0.001, "vòng r 28")
		t.check(not ring.soft and ring.time_total >= 0.45, "báo trước thật ≥ 0,45 s (02 §5)")
	var hp0 := w.player.hp
	w.player.invuln_steps = 0
	ev = run(w, 40)
	t.eq(count_type(ev, Events.PROP_EXPLODED) >= 1, true, "nổ")
	t.eq(hp0 - w.player.hp, 21, "người chơi trong vòng mất 14 × hệ số chương 5 (1,5) = 21")
	t.near(near.hp, 110.0, 0.001, "quái trong vòng mất 60 × 1,5 = 90")
	t.near(far.hp, 200.0, 0.001, "quái ngoài vòng không mất")
	t.eq(w.grid.tile(Vector2i(6, 8)), Grid.OIL_JAR, "vò dầu cách 32 px (> 28) không bắt lửa")
	t.eq(w.grid.tile(Vector2i(12, 8)), Grid.OIL_JAR, "vò dầu xa không bắt lửa")
	return true


## Ngòi đúng 36 bước (0,6 s = vòng đỏ) từ bước châm tới bước nổ, cho cả vò bị bắn lẫn vò bắt lửa lan (review: vò bị bắn từng nổ sau 35).
func test_vo_dau_ngoi_dung_36_buoc(t: Object) -> bool:
	var w := sandbox_rows(rows_with({8: "#...xx...x.....#"}))
	w.player.pos = Grid.cell_center(Vector2i(8, 20))
	w.player.cooldown = 1.0e6
	var a := Vector2i(4, 8)
	var b := Vector2i(5, 8)
	w.props.hp[a.y * Grid.W + a.x] = 1
	w.player_bullets.spawn(Grid.cell_center(a) + Vector2(0, 30), Vector2(0, -220), 3.0, 1.0)
	var lit: Dictionary = {}
	var boom: Dictionary = {}
	var ring_steps := -1
	for _i in 120:
		var s := w.step_index
		for x in w.step(InputFrame.new()):
			if x["type"] == Events.PROP_IGNITED:
				lit[x["cell"]] = s
			elif x["type"] == Events.PROP_EXPLODED:
				boom[x["cell"]] = s
		if ring_steps < 0 and lit.has(a):
			for tg in w.telegraphs:
				if tg.kind == Telegraph.RING and tg.owner_uid == 0:
					ring_steps = roundi(tg.time_total / World.DT)
	var want := World.steps(0.6)
	t.eq(want, 36, "0,6 s = 36 bước")
	t.check(lit.has(a) and boom.has(a), "vò bị bắn: châm rồi nổ")
	t.check(lit.has(b) and boom.has(b), "vò kề: bắt lửa lan rồi nổ")
	t.eq(int(boom.get(a, -99)) - int(lit.get(a, 0)), want, "vò bị bắn nổ đúng 36 bước sau khi châm")
	t.eq(int(boom.get(b, -99)) - int(lit.get(b, 0)), want, "vò lan nổ đúng 36 bước sau khi bắt lửa")
	t.eq(ring_steps, want, "vòng đỏ dài đúng bằng ngòi")
	return true


func test_vo_dau_lan_trong_28px(t: Object) -> bool:
	var w := sandbox_rows(rows_with({8: "#...xx...x.....#"}))
	w.player.pos = Grid.cell_center(Vector2i(8, 20))
	shoot_cell(w, Vector2i(4, 8), "player")
	var ev := shoot_cell(w, Vector2i(4, 8), "player")
	ev.append_array(run(w, 45))
	t.eq(w.grid.tile(Vector2i(5, 8)), Grid.FLOOR, "vò dầu kề (16 px) bắt lửa, vỡ")
	t.eq(w.grid.tile(Vector2i(9, 8)), Grid.OIL_JAR, "vò dầu cách 80 px còn nguyên")
	ev.append_array(run(w, 45))
	t.eq(count_type(ev, Events.PROP_EXPLODED), 2, "hai lần nổ (lan)")
	return true


func test_tu_ngam_uu_tien_vo_dau(t: Object) -> bool:
	var w := sandbox_rows(rows_with({6: "#......x.......#"}))
	var jar := Vector2i(7, 6)
	var e1 := dummy(w, Grid.cell_center(jar) + Vector2(-18, 0), 50.0)
	var e2 := dummy(w, Grid.cell_center(jar) + Vector2(18, 0), 50.0)
	var e3 := dummy(w, Grid.cell_center(Vector2i(3, 18)), 50.0)          # gần người chơi hơn, có đường bắn (ngoài đường đạn tới vò)
	w.player.pos = Grid.cell_center(Vector2i(7, 22))
	var a := w.select_aim(w.player.pos)
	t.check(a != null and a.is_prop() and a.cell == jar, "≥ 2 quái trong 28 px của vò dầu → ngắm vò dầu trước quái")
	# Chỉ 1 quái quanh vò → vẫn ngắm vò (tu_ngam.vo_dau_so_quai = 1, chơi thử 19/10 T5).
	e2.alive = false
	w.enemies.erase(e2)
	a = w.select_aim(w.player.pos)
	t.check(a != null and a.is_prop() and a.cell == jar, "1 quái quanh vò: ngắm vò dầu")
	# Không quái nào quanh vò → quái gần nhất.
	e1.pos = Grid.cell_center(Vector2i(12, 3))
	a = w.select_aim(w.player.pos)
	t.check(a != null and a.enemy == e3, "0 quái quanh vò: ngắm quái gần nhất")
	# Quái đang hiện không tính.
	var e4 := dummy(w, Grid.cell_center(jar) + Vector2(0, -18), 50.0)
	e4.spawn_steps = 10
	a = w.select_aim(w.player.pos)
	t.check(a != null and not a.is_prop(), "quái đang hiện không tính")
	e4.spawn_steps = 0
	e1.pos = Grid.cell_center(jar) + Vector2(-18, 0)
	# Người chơi trong 40 px của vò → không ngắm vò.
	w.player.pos = Grid.cell_center(jar) + Vector2(0, 36)
	a = w.select_aim(w.player.pos)
	t.check(a != null and not a.is_prop(), "người chơi cách vò ≤ 40 px: không tự nổ mình")
	t.check(e1.alive, "chưa ai chết")
	# Đòn thật: đứng xa, tự đánh → đạn bay vào vò dầu.
	w.player.pos = Grid.cell_center(Vector2i(7, 22))
	var ev := run(w, 30)
	var wind := first_of(ev, Events.ATTACK_WINDUP)
	t.eq(wind.get("cell", Vector2i(-1, -1)), jar, "attack_windup.cell = vò dầu")
	ev = run(w, 150)
	t.check(count_type(ev, Events.PROP_IGNITED) >= 1, "vò dầu bị bắn vỡ, cháy")
	return true


## Vò dầu bắn dở (còn 1 đòn) được giữ làm mục tiêu tới khi vỡ, dù vò khác gần hơn; hết quái quanh vò bắn dở thì thôi giữ.
func test_tu_ngam_giu_vo_dau_ban_do(t: Object) -> bool:
	var w := sandbox_rows(rows_with({6: "#......x.......#", 14: "#..x...........#"}))
	var far_jar := Vector2i(7, 6)
	var near_jar := Vector2i(3, 14)
	var ef := dummy(w, Grid.cell_center(far_jar) + Vector2(-18, 0), 500.0)
	dummy(w, Grid.cell_center(near_jar) + Vector2(18, 0), 500.0)
	w.player.pos = Grid.cell_center(Vector2i(7, 22))
	var a := w.select_aim(w.player.pos)
	t.check(a != null and a.cell == near_jar, "hai vò đủ điều kiện → vò gần hơn")
	w.player.target_cell = far_jar
	w.props.hp[far_jar.y * Grid.W + far_jar.x] = 1
	a = w.select_aim(w.player.pos)
	t.check(a != null and a.cell == far_jar, "vò đang bắn dở (1 máu, là target_cell) → giữ mục tiêu")
	w.props.hp[far_jar.y * Grid.W + far_jar.x] = 2
	a = w.select_aim(w.player.pos)
	t.check(a != null and a.cell == near_jar, "target_cell còn nguyên 2 máu → không ưu tiên")
	w.props.hp[far_jar.y * Grid.W + far_jar.x] = 1
	# Quái vừa bước ra mép vòng nổ (36 px > 28) — vò bắn dở vẫn giữ (vòng + tu_ngam.vo_dau_giu_them 16 px, chơi thử 19/10 T6);
	# vò còn nguyên 2 máu thì không tính quái ở 36 px.
	ef.pos = Grid.cell_center(far_jar) + Vector2(-36, 0)
	a = w.select_aim(w.player.pos)
	t.check(a != null and a.cell == far_jar, "vò bắn dở, quái ở 36 px (mép vòng nổ + 16) → vẫn giữ, bắn nốt đòn 2")
	w.props.hp[far_jar.y * Grid.W + far_jar.x] = 2
	a = w.select_aim(w.player.pos)
	t.check(a != null and a.cell == near_jar, "vò còn nguyên, quái ở 36 px ngoài vòng 28 px → không chọn vò này")
	w.props.hp[far_jar.y * Grid.W + far_jar.x] = 1
	ef.pos = Grid.cell_center(Vector2i(13, 3))
	a = w.select_aim(w.player.pos)
	t.check(a != null and a.cell == near_jar, "vò bắn dở mà không còn quái quanh → thôi giữ")
	# Đòn thật: hai đòn liên tiếp vào cùng một vò dầu tới khi vỡ.
	ef.pos = Grid.cell_center(far_jar) + Vector2(-18, 0)
	w.player.target_cell = Vector2i(-1, -1)
	w.props.hp[far_jar.y * Grid.W + far_jar.x] = 2
	w.grid.set_tile(near_jar, Grid.FLOOR)
	w.props.hp[near_jar.y * Grid.W + near_jar.x] = 0
	var ev := run(w, 240)
	var hits := 0
	for e in ev:
		if e["type"] == Events.PROP_HIT and e["cell"] == far_jar:
			hits += 1
	t.eq(hits, 2, "2 đòn vào vò dầu")
	t.check(count_type(ev, Events.PROP_IGNITED) == 1, "vò dầu vỡ, cháy")
	return true


func test_kiem_vat_the(t: Object) -> bool:
	var w := sandbox_rows(rows_with({6: "#......x..o....#", 14: "#..x...........#"}))
	t.eq(ScriptInput.check_value(w, "vat_the"), "vo:1 vo_dau:2 chay:0", "kiem vat_the lúc đầu")
	t.eq(ScriptInput.check_value(w, "vo_dau"), "7,6:2 3,14:2", "kiem vo_dau")
	shoot_cell(w, Vector2i(3, 14), "enemy")
	shoot_cell(w, Vector2i(3, 14), "enemy")
	t.eq(ScriptInput.check_value(w, "vat_the"), "vo:1 vo_dau:1 chay:1", "vò dầu vỡ đang cháy")
	t.eq(ScriptInput.check_value(w, "vo_dau"), "7,6:2 3,14:chay", "kiem vo_dau: đang cháy")
	return true


func test_tu_ngam_vat_the_khi_khong_thay_quai(t: Object) -> bool:
	# Quái nấp sau tường (không có đường bắn), vò trong 120 px có đường bắn → ngắm vò.
	var w := sandbox_rows(rows_with({4: "#..............#", 5: "################", 16: "#.......o......#"}))
	var hidden := dummy(w, Grid.cell_center(Vector2i(7, 3)), 50.0)
	w.player.pos = Grid.cell_center(Vector2i(8, 22))
	var a := w.select_aim(w.player.pos)
	t.check(a != null and a.is_prop() and a.cell == Vector2i(8, 16), "không quái nào có đường bắn → vò trong 120 px")
	w.player.pos = Grid.cell_center(Vector2i(8, 24)) + Vector2(0, 4)
	w.grid.set_tile(Vector2i(8, 16), Grid.FLOOR)
	w.grid.set_tile(Vector2i(8, 12), Grid.CRATE)    # vò thứ hai > 120 px (≈ 196 px)
	w.props.hp[12 * Grid.W + 8] = 3
	w.grid.prop_cells.append(Vector2i(8, 12))
	a = w.select_aim(w.player.pos)
	t.check(a != null and a.enemy == hidden, "vò ngoài 120 px → quái gần nhất (không đường bắn)")
	# Hết quái: không ngắm vật thể.
	hidden.alive = false
	w.enemies.clear()
	w.player.pos = Grid.cell_center(Vector2i(8, 14))
	t.eq(w.select_aim(w.player.pos), null, "phòng hết quái: không tự đánh vò")
	return true


# ---------------------------------------------------------------- cọc, lưới, nước nông, triều, sò, gai

func test_coc_day(t: Object) -> bool:
	var w := sandbox_rows(rows_with({12: "#||||||||||||||#"}))
	var right := InputFrame.new()
	right.move = Vector2(0, -1)
	w.player.pos = Grid.cell_center(Vector2i(8, 14))
	run(w, 120, right)
	t.check(w.player.pos.y > 13 * 16.0, "cọc chặn người chơi (y = %.1f)" % w.player.pos.y)
	var e := dummy(w, Grid.cell_center(Vector2i(8, 8)), 50.0)
	w.player.pos = Grid.cell_center(Vector2i(8, 20))
	var ev := run(w, 90)
	t.check(count_type(ev, Events.ATTACK_FIRED) >= 1, "đạn bay qua cọc")
	t.check(e.hp < 50.0, "đạn qua cọc trúng quái")
	return true


func test_luoi_cham_va_rong_xe(t: Object) -> bool:
	var rows := open_rows()
	for y in range(8, 20):
		rows[y] = "#nnnnnnnnnnnnnn#"
	var w := sandbox_rows(rows)
	var up := InputFrame.new()
	up.move = Vector2(0, -1)
	w.player.pos = Grid.cell_center(Vector2i(8, 16))
	run(w, 20, up)
	var y0 := w.player.pos.y
	run(w, 30, up)
	t.near((y0 - w.player.pos.y) / 0.5, 84.0 * 0.6, 1.0, "trên lưới người chơi chạy 60% tốc (Gióng 84)")
	var e := dummy(w, Grid.cell_center(Vector2i(3, 10)), 50.0)
	run(w, 1)
	t.near(e.terrain_mult, 0.6, 0.001, "quái đi bộ trên lưới: terrain_mult 0,6")
	t.near(e.speed_mult(), 0.6, 0.001, "speed_mult nhân địa hình")
	var fly := dummy(w, Grid.cell_center(Vector2i(5, 10)), 50.0, "chau_chau_lua")
	fly.ai.clear()
	run(w, 1)
	t.near(fly.terrain_mult, 1.0, 0.001, "quái bay không chậm")
	# Hóa Rồng xé lưới dưới thân rồng.
	w.player.long_khi = 100.0
	var ult := InputFrame.new()
	ult.ultimate = true
	var ev := w.step(ult)
	ev.append_array(run(w, 30, up))
	t.check(count_type(ev, Events.PROP_BROKEN) >= 1, "rồng xé lưới (prop_broken luoi)")
	t.eq(str(first_of(ev, Events.PROP_BROKEN).get("kind", "")), "luoi", "kind luoi")
	var torn := 0
	for y in range(8, 20):
		for x in range(1, 15):
			if w.grid.tile(Vector2i(x, y)) == Grid.FLOOR:
				torn += 1
	t.check(torn >= 3, "vệt rồng đi qua thành sàn (%d ô)" % torn)
	return true


func test_nuoc_nong_cham_va_danh_nhanh(t: Object) -> bool:
	var rows := open_rows()
	for y in range(14, 24):
		rows[y] = "#,,,,,,,,,,,,,,#"
	var w := sandbox_rows(rows)
	var up := InputFrame.new()
	up.move = Vector2(0, -1)
	w.player.pos = Grid.cell_center(Vector2i(8, 22))
	run(w, 20, up)
	var y0 := w.player.pos.y
	run(w, 30, up)
	t.near((y0 - w.player.pos.y) / 0.5, 84.0 * 0.75, 1.0, "nước nông: người chơi chạy 75% tốc (Gióng 84)")
	var e := dummy(w, Grid.cell_center(Vector2i(8, 15)), 5000.0)
	run(w, 1)
	t.near(e.terrain_mult, 1.0, 0.001, "chương 1: quái biển không chậm trong nước nông")
	# Tốc đánh +20%: hồi đòn = 1 / (tốc × 1,2).
	w.player.pos = Grid.cell_center(Vector2i(8, 20))
	var ev := run(w, 30)
	t.check(count_type(ev, Events.ATTACK_WINDUP) >= 1, "đánh")
	var aspd := float(w.player.stats["attack_speed"])
	var fired: Array[int] = []
	for i in 400:
		for x: Dictionary in w.step(InputFrame.new()):
			if x["type"] == Events.ATTACK_FIRED:
				fired.append(i)
	t.check(fired.size() >= 3, "đủ đòn để đo")
	if fired.size() >= 3:
		var gap := float(fired[2] - fired[1]) / 60.0
		t.near(gap, 1.0 / (aspd * 1.2), 1.5 / 60.0, "nhịp đòn trong nước nông = 1 / (tốc × 1,2)")
	return true


func test_bai_trieu_nhip(t: Object) -> bool:
	var rows := open_rows()
	for y in range(10, 16):
		rows[y] = "#tttttttttttttt#"
	var w := sandbox_rows(rows, 3)
	var pr := w.props
	t.check(pr.tide_on, "phòng có bãi triều thì chạy nhịp")
	t.eq(pr.tide_state, Props.Tide.DRY, "bắt đầu khô")
	t.check(pr.tide_t >= 0 and pr.tide_t < pr.tide_dry, "lệch pha trong pha khô")
	t.eq(pr.tide_cycle, 840, "chu kỳ 14 s")
	var seen: Array[String] = []
	var at: Array[int] = []
	for i in 2 * 840:
		for x: Dictionary in w.step(InputFrame.new()):
			if x["type"] == Events.TIDE_CHANGED:
				seen.append(str(x["state"]))
				at.append(i)
	t.eq(seen.slice(0, 3), ["bao_truoc", "dang", "kho"] as Array[String], "khô → báo trước → dâng → rút")
	if at.size() >= 4:
		t.eq(at[1] - at[0], 60, "báo trước 1,0 s")
		t.eq(at[2] - at[1], 300, "dâng 5 s")
		t.eq(at[3] - at[2], 480, "khô 8 s")
	# Lệch pha tất định theo seed (luồng map) và khác nhau giữa các seed.
	var offs := {}
	for sd in range(1, 9):
		offs[sandbox_rows(rows, sd).props.tide_t] = true
	t.check(offs.size() >= 3, "lệch pha theo seed (%d giá trị khác nhau / 8 seed)" % offs.size())
	t.eq(sandbox_rows(rows, 5).props.tide_t, sandbox_rows(rows, 5).props.tide_t, "cùng seed cùng pha")
	# Đang dâng: người chơi chậm 25%; sạch phòng: rút hẳn.
	while pr.tide_state != Props.Tide.WET:
		w.step(InputFrame.new())
	t.check(w.grid.tide_wet and w.grid.is_shallow(Vector2i(5, 12)), "dâng = nước nông")
	t.near(pr.player_speed_mult(w.grid, Grid.cell_center(Vector2i(5, 12))), 0.75, 0.001, "dâng: chậm 25%")
	t.eq(w.grid.blocks_walk(Vector2i(5, 12)), false, "không bao giờ thành nước sâu")
	pr.on_room_cleared(w)
	t.check(not w.grid.tide_wet and not pr.tide_on, "sạch phòng: triều rút, dừng nhịp")
	return true


func test_so_tai_tuong(t: Object) -> bool:
	var w := sandbox_rows(rows_with({8: "#.......z......#"}))
	var c := Vector2i(8, 8)
	var lk0 := w.player.long_khi
	shoot_cell(w, c, "player")
	t.near(w.player.long_khi, lk0, 0.001, "sò khép: không nhả ngọc")
	t.eq(w.grid.tile(c), Grid.CLAM, "sò không vỡ")
	while w.props.clam_state != Props.Clam.OPEN:
		w.step(InputFrame.new())
	var ev := shoot_cell(w, c, "enemy")
	t.near(w.player.long_khi, lk0, 0.001, "đạn địch không làm nhả ngọc")
	while w.props.clam_state != Props.Clam.OPEN:
		w.step(InputFrame.new())
	ev = shoot_cell(w, c, "player")
	t.eq(count_type(ev, Events.CLAM_PEARL), 1, "sò mở trúng 1 đòn: nhả ngọc")
	t.near(w.player.long_khi, lk0 + 8.0, 0.001, "+8 Long Khí")
	while w.props.clam_state == Props.Clam.OPEN:
		w.step(InputFrame.new())
	while w.props.clam_state != Props.Clam.OPEN:
		w.step(InputFrame.new())
	ev = shoot_cell(w, c, "player")
	t.eq(count_type(ev, Events.CLAM_PEARL), 0, "mỗi sò một lần mỗi phòng")
	t.check(not w.props.is_aim_target(w.grid, c), "sò đã nhả: không còn là mục tiêu")
	return true


## Gai với quái bật mặc định (`vat_the.gai.bat_quai` = 1, 19/10: AI đi bộ của B đã tránh gai qua NavField); `bat_quai` = 0 thì tắt.
func test_gai_voi_quai_bat_mac_dinh(t: Object) -> bool:
	var w0 := sandbox_rows(rows_with({10: "#^^^^^^^^^^^^^^#"}))
	t.check(w0.props.spike_enemy_on, "vat_the.gai.bat_quai = 1: gai làm quái đi bộ mất máu (mặc định)")
	var w := sandbox_rows(rows_with({10: "#^^^^^^^^^^^^^^#"}))
	w.props.spike_enemy_on = false   # luật khi tắt (`gai.bat_quai` = 0)
	var walker := dummy(w, Grid.cell_center(Vector2i(4, 10)), 100.0)
	w.player.pos = Grid.cell_center(Vector2i(8, 24))
	w.player.cooldown = 1.0e6
	run(w, 31)
	t.near(walker.hp, 100.0, 0.001, "tắt: quái đi bộ trên gai không mất máu")
	return true


func test_gai_lam_mat_mau_quai_di_bo(t: Object) -> bool:
	var w := sandbox_rows(rows_with({10: "#^^^^^^^^^^^^^^#"}))
	w.props.spike_enemy_on = true   # mặc định (`gai.bat_quai` = 1) — gán lại cho rõ
	var walker := dummy(w, Grid.cell_center(Vector2i(4, 10)), 100.0)
	var flyer := dummy(w, Grid.cell_center(Vector2i(8, 10)), 100.0, "chau_chau_lua")
	flyer.ai.clear()
	w.player.pos = Grid.cell_center(Vector2i(8, 24))
	w.player.cooldown = 1.0e6   # không tự đánh (đo riêng gai)
	var ev: Array[Dictionary] = []
	for _i in 31:
		ev.append_array(w.step(InputFrame.new()))
	var spikes := 0
	for x in ev:
		if x["type"] == Events.ENEMY_HIT and str(x["source"]) == "gai" and int(x["uid"]) == walker.uid:
			spikes += 1
	t.eq(spikes, 2, "quái đi bộ trên gai: trúng ngay rồi mỗi 0,5 s (31 bước → 2 lần)")
	t.near(walker.hp, 84.0, 0.001, "mất 8 mỗi lần")
	t.near(flyer.hp, 100.0, 0.001, "quái bay không dính gai")
	return true


# ---------------------------------------------------------------- phòng: giới hạn cả phòng, yếu tố mở dần, cửa lệch, tất định

func test_gioi_han_ca_phong_qua_cac_dot(t: Object) -> bool:
	var rules := RulesData.get_default()
	var row := {"gioi_han": {"loc_lua": 2}}
	var kinds := PackedStringArray(["loc_lua"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var a := Spawner.plan_wave(rules, kinds, row, 10, rng)
	t.eq(a.size(), 2, "đợt 1: tối đa 2 Lốc Lửa")
	var b := Spawner.plan_wave(rules, kinds, row, 10, rng, {"loc_lua": 2})
	t.eq(b.size(), 0, "đợt 2 (đã có 2 trong phòng): không rút thêm")
	var c := Spawner.plan_wave(rules, kinds, row, 10, rng, {"loc_lua": 1})
	t.eq(c.size(), 1, "đợt 2 (đã có 1): rút thêm đúng 1")
	return true


func test_yeu_to_tu_phong(t: Object) -> bool:
	var r := RulesData.load_dir(RulesData.DATA_DIR)
	var ch: Dictionary = r.chapter(1).duplicate(true)
	var plain := open_rows()
	var oily := open_rows()
	oily[6] = "#......x.......#"
	r.rooms["thu_tron"] = {"id": "thu_tron", "loai": "chien_dau", "luoi": plain}
	r.rooms["thu_dau"] = {"id": "thu_dau", "loai": "chien_dau", "luoi": oily}
	ch["so_do_chien_dau"] = ["thu_tron", "thu_dau"]
	ch["yeu_to_tu_phong"] = {"x": 4}
	r.chapters[1] = ch
	var st := RunState.new()
	st.chapter = 1
	var rng := RandomNumberGenerator.new()
	for room: int in [2, 3]:
		st.room_index = room
		for i in 20:
			rng.seed = i
			st.recent_maps = []
			t.eq(RoomRunner.pick_map(r, st, rng), "thu_tron", "phòng %d: vò dầu chưa mở → không rút sơ đồ có x" % room)
	st.room_index = 4
	var got := {}
	for i in 30:
		rng.seed = i
		st.recent_maps = []
		got[RoomRunner.pick_map(r, st, rng)] = true
	t.check(got.has("thu_dau"), "phòng 4: đã mở → rút được")
	t.check(RoomRunner.map_unlocked(r, "thu_dau", {"x": 4}, 4) and not RoomRunner.map_unlocked(r, "thu_dau", {"x": 4}, 3), "map_unlocked")
	return true


func test_cua_lech_va_so_do_mau_chay_that(t: Object) -> bool:
	# Cửa lệch (cột 1–3) + viền `~`: World thật chạy phòng 1 trên sơ đồ, sạch phòng thì đi ra được cửa lệch.
	var r := RulesData.load_dir(RulesData.DATA_DIR)
	var rows := open_rows()
	rows[0] = "#DDD############"
	r.rooms["thu_lech"] = {"id": "thu_lech", "loai": "chien_dau", "luoi": rows}
	var ch: Dictionary = r.chapter(5).duplicate(true)
	ch["so_do_phong_1"] = "thu_lech"
	r.chapters[5] = ch
	var w := World.new()
	w.start(header(4, {"go_loi": {"bat_tu": true}}), r)
	t.eq(w.grid.door_cells, [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)] as Array[Vector2i], "cửa ở cột 1–3")
	t.eq(w.room.goal_point(w), Vector2.INF, "đang đánh: chưa có đích")
	for e in w.enemies:
		w.kill_enemy(e)
	run(w, 2)
	t.check(w.grid.door_open, "sạch phòng mở cửa")
	t.eq(w.room.goal_point(w), Grid.cell_center(Vector2i(2, 0)), "đích = giữa cửa lệch")
	# Mọi sơ đồ mẫu thiết kế màn: World chạy 20 s (DemoPilot bất tử) không lỗi, tất định.
	var samples := NAV.sample_rooms()
	for id: String in samples:
		var h1 := _run_sample(id, samples[id], 9)
		var h2 := _run_sample(id, samples[id], 9)
		t.eq(h1, h2, "%s: cùng seed cùng băm" % id)
	return true


func _run_sample(id: String, row: Dictionary, seed_v: int) -> String:
	var r := RulesData.load_dir(RulesData.DATA_DIR)
	r.rooms[id] = row
	var ch: Dictionary = r.chapter(1).duplicate(true)
	ch["so_do_phong_1"] = id
	ch["so_do_chien_dau"] = [id]
	r.chapters[1] = ch
	var w := World.new()
	w.start(header(seed_v, {"go_loi": {"bat_tu": true}}), r)
	DemoPilot.drive(w, DemoPilot.new(), 1200)
	return w.state_hash()


func test_hien_thi_hd(t: Object) -> bool:
	t.eq(str(ProjectSettings.get_setting("display/window/stretch/scale_mode", "fractional")), "fractional", "scale_mode fractional (06 §0.3)")
	t.eq(int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", 1)), 3, "lọc Linear + mipmap")
	t.eq(bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel", false)), false, "tắt snap transform")
	t.eq(bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel", false)), false, "tắt snap vertex")
	t.eq(int(ProjectSettings.get_setting("display/window/size/viewport_width", 0)), 270, "mô phỏng vẫn 270 logic")
	t.eq(int(ProjectSettings.get_setting("display/window/size/viewport_height", 0)), 480, "mô phỏng vẫn 480 logic")
	return true
