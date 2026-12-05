extends RefCounted
## Test tìm đường + va tường của AI quái (luồng B, docs/07 §8, 02 §4.2, THIET_KE_MAN §7.3): AI đi theo trường dòng của lõi (`world.nav`),
## quái không kẹt sau đá/hồ/cọc, không lấn vào tường, đạn quái không
## sinh trong tường và không lọt qua tường (kể cả khe chéo giữa hai ô đá chạm góc) — trên mọi sơ đồ chiến đấu chương 1 + c1_phu.

const BT := preload("res://tests/test_ai_ban_thang.gd")
const QA := preload("res://tests/test_ai_quai.gd")

const CHASERS: PackedStringArray = ["oc_con", "oc_muon_hon", "cua_da", "ca_kiem", "sua_lua"]


static func map_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for id: Variant in RulesData.get_default().chapter(5).get("so_do_chien_dau", []):
		out.append(str(id))
	return out


## World có lưới của sơ đồ `map_id` (không quái; vật tương tác dựng theo sơ đồ — lưới chậm, triều…), người chơi ở `P`, bất tử, không bắn.
static func on_map(map_id: String, seed_v: int = 1) -> World:
	var row := RulesData.get_default().room(map_id)
	return on_rows(row.get("luoi", []), seed_v, row)


# ---------------------------------------------------------------- AIKit

## World thử trên lưới `rows` (Props dựng lại cho lưới mới — lưới chậm, gai…), không quái, người chơi bất tử không bắn.
static func on_rows(rows: Array, seed_v: int = 1, room_row: Dictionary = {}) -> World:
	var w := BT.sandbox(seed_v)
	w.grid = Grid.from_rows(rows)
	w.nav.invalidate()
	w.props = Props.new()
	w.props.setup(w, room_row)
	w.player.reset_for_room(Grid.cell_center(w.grid.player_start))
	BT.pacify(w)   # sau reset_for_room (nó đặt lại hồi đòn → người chơi tự bắn, đẩy lùi quái)
	return w


## AIKit.nav_dir đi qua trường dòng của lõi (world.nav): thấy thẳng → thẳng; sau tường dài → hướng ra khe; nước chặn đi bộ, không chặn bay.
func test_nav_dir_dung_truong_dong_loi(t: Object) -> bool:
	var w := on_rows(BT.rows_with({10: "#.############.#", 14: "#~~~~~~~~~~~~~~#"}))
	var d := AIKit.nav_dir(w, Vector2(136, 60), Vector2(136, 140), false)
	t.check(d.is_equal_approx(Vector2.DOWN), "cùng phía tường: đi thẳng (%s)" % str(d))
	d = AIKit.nav_dir(w, Vector2(100, 140), Vector2(100, 200), false)
	t.check(d != Vector2.ZERO and d.y <= 0.75, "sau tường dài: không lao thẳng vào tường (%s)" % str(d))
	t.eq(d, w.nav.dir_toward(w.grid, Vector2(100, 140), Vector2(100, 200), false, 6.0), "đúng hướng của world.nav.dir_toward")
	d = AIKit.nav_dir(w, Vector2(136, 200), Vector2(136, 300), true)
	t.check(d.is_equal_approx(Vector2.DOWN), "quái bay: thẳng qua nước sâu")
	t.check(AIKit.nav_dir(w, Vector2(50, 50), Vector2(50, 50), false) == Vector2.ZERO, "trùng điểm → ZERO")
	# Dải gai 4 × 2 giữa đường: quái thường đi vòng (đường vòng rẻ hơn 2 ô gai ×6), quái lao (`rush`) lao thẳng qua.
	var g := on_rows(BT.rows_with({12: "#....^^^^......#", 13: "#....^^^^......#"}))
	var a := Grid.cell_center(Vector2i(6, 8))
	var b := Grid.cell_center(Vector2i(6, 17))
	d = AIKit.nav_dir(g, a, b, false, 6.0)
	t.check(absf(d.x) > 0.3, "quái đi bộ: không đi thẳng qua gai (%s)" % str(d))
	d = AIKit.nav_dir(g, a, b, false, 6.0, false, true)
	t.check(d.is_equal_approx(Vector2.DOWN), "quái lao: thẳng qua gai (%s)" % str(d))
	d = AIKit.nav_dir(g, a, b, false, 6.0, true, true)
	t.check(absf(d.x) > 0.3, "quái lao đang kẹt (force_flow): theo trường như quái thường")
	# Trường của world.nav là hàm thuần của lưới: một NavField mới trên cùng lưới cho cùng hướng.
	var gw := on_rows(BT.rows_with({10: "#.############.#"}))
	gw.nav.invalidate()
	t.eq(AIKit.nav_dir(gw, Vector2(100, 140), Vector2(100, 200), false),
		NavField.new().dir_toward(gw.grid, Vector2(100, 140), Vector2(100, 200), false, 6.0), "nav_dir = NavField mới .dir_toward")
	return true


## Bộ đệm tìm đường là hàm thuần của lưới: đệm giữ qua bước (đệm ô bắn của AIKit, trường của world.nav) cho cùng diễn biến (băm) như
## dựng mới. World `a` chạy trọn N bước một mình với đệm bình thường; rồi World `b` chạy riêng, xóa đệm ô bắn **trước mỗi bước** và
## `b.nav.invalidate()` mỗi 11 bước. (Không chạy xen kẽ a/b: đệm ô bắn khóa theo id lưới, đổi World là dựng lại — review chéo 19/10.)
func test_bo_dem_tim_duong_khong_doi_dien_bien(t: Object) -> bool:
	var a := _chase_world()
	AIKit.clear_spot_cache()
	for i in 60 * 12:
		a.step(InputFrame.new(Vector2(sin(i * 0.02), cos(i * 0.017))))
	var b := _chase_world()
	for i in 60 * 12:
		AIKit.clear_spot_cache()
		if i % 11 == 0:
			b.nav.invalidate()
		b.step(InputFrame.new(Vector2(sin(i * 0.02), cos(i * 0.017))))
	t.eq(a.state_hash(), b.state_hash(), "đệm giữ qua bước = đệm dựng mới mỗi bước (cùng băm)")
	return true


static func _chase_world() -> World:
	var w := on_map("c1_08", 3)
	for i in CHASERS.size():
		var e := QA.spawn(w, CHASERS[i], Grid.cell_center(w.grid.spawn_ground[i % w.grid.spawn_ground.size()]))
		e.hp = 50.0
	var s := BT.shrimp(w, Grid.cell_center(w.grid.spawn_ground[w.grid.spawn_ground.size() - 1]), 30)
	s.hp = 50.0
	return w


# ---------------------------------------------------------------- không kẹt, không lấn tường

## Mỗi sơ đồ chiến đấu: mỗi quái đuổi (bò/húc/bay) từ 3 điểm hiện tới được người chơi đứng ở `P` và ở một góc trên — không kẹt sau đá,
## hồ, hành lang; suốt đường đi thân không lấn vào ô chặn.
func test_quai_khong_ket_moi_so_do(t: Object) -> bool:
	var fails := 0
	var runs := 0
	for map_id in map_ids():
		var w0 := on_map(map_id)
		var goals: Array[Vector2] = [Grid.cell_center(w0.grid.player_start)]
		# Góc trên đối diện: ô sàn gần (2, 2) nhất.
		for c: Vector2i in [Vector2i(2, 2), Vector2i(13, 2), Vector2i(2, 3), Vector2i(13, 3)]:
			if not w0.grid.blocks_walk(c, false):
				goals.append(Grid.cell_center(c))
				break
		for kind in CHASERS:
			var flying := bool(RulesData.get_default().enemies[kind].get("bay", false))
			var pts: Array[Vector2i] = w0.grid.spawn_air if flying and not w0.grid.spawn_air.is_empty() else w0.grid.spawn_ground
			var picks: Array[Vector2i] = [pts[0], pts[pts.size() / 2], pts[pts.size() - 1]]
			for gi in goals.size():
				for c in picks:
					runs += 1
					var res := _chase(map_id, kind, Grid.cell_center(c), goals[gi])
					if res != "":
						fails += 1
						t.check(false, "%s %s từ %s tới %s: %s" % [map_id, kind, str(c), str(goals[gi]), res])
	t.check(runs >= 200, "đã thử %d lượt đuổi" % runs)
	t.eq(fails, 0, "mọi quái đuổi tới được người chơi")
	return true


## "" nếu đạt; mô tả lỗi nếu kẹt / lấn tường.
static func _chase(map_id: String, kind: String, from: Vector2, goal: Vector2) -> String:
	var w := on_map(map_id)
	w.player.pos = goal
	var e := QA.spawn(w, kind, from)
	var reach := e.radius + 4.0 + 3.0
	if kind == "sua_lua":
		reach = 40.0 + 14.0  # lơ lửng cách ~40 px (bay.gd `gan`)
	var limit := 60 * 40
	for a in e.ai:
		if a is ShellAI:
			(a as ShellAI).timer = 100000  # đo đường đi, không đứng giơ càng
		elif a is BurstAI:
			(a as BurstAI).timer = 100000
	for i in limit:
		w.step(InputFrame.new())
		if w.grid.circle_blocked(e.pos, e.radius - 0.05, e.flying):
			return "lấn tường ở %s (bước %d)" % [str(e.pos), i]
		if e.pos.distance_to(goal) <= reach:
			return ""
		w.enemy_bullets.clear()
	return "không tới sau %d s, dừng ở %s (cách %.0f px)" % [limit / 60, str(e.pos), e.pos.distance_to(goal)]


# ---------------------------------------------------------------- đạn không xuyên tường

## Mọi sơ đồ chương 1 (+ c1_phu với Thuồng Luồng): quái bắn thật trong 40 s, người chơi chạy vòng (bất tử). Mỗi viên đạn địch:
## (a) sinh ở ô không chặn đạn và có đường thẳng từ tâm chủ (không bắn từ sau tường); (b) mỗi bước, ô cũ → ô mới là cùng ô hoặc kề
## cạnh, hoặc kề chéo mà ít nhất một ô cạnh góc trống (không lọt khe chéo giữa hai ô đá); (c) không bao giờ đứng trong ô chặn đạn sau va chạm.
func test_dan_khong_xuyen_tuong(t: Object) -> bool:
	var bad := 0
	var bullets := 0
	var maps := map_ids()
	maps.append("c1_phu")
	for map_id in maps:
		var w := on_map(map_id, 7)
		w.state.debug = {"bat_tu": true}
		if map_id == "c1_phu":
			w.room.map_id = map_id   # Thuồng Luồng đọc vòng bơi `duong_boi` của sơ đồ đang chơi (hồ chữ S, 19/10)
			var b := Spawner.make_boss(w, "thuong_luong", Grid.cell_center(w.grid.boss_points[0]), true)
			w.add_enemy(b)
			b.spawn_steps = 0
			b.hp = 1.0e7
			b.hp_max = 1.0e7
		else:
			var pts := w.grid.spawn_ground
			var kinds := ["tom_binh", "cua_da", "sua_lua", "tom_binh", "cua_da", "sua_lua"]
			for i in kinds.size():
				var flying: bool = kinds[i] == "sua_lua"
				var src: Array[Vector2i] = w.grid.spawn_air if flying and not w.grid.spawn_air.is_empty() else pts
				var e := QA.spawn(w, kinds[i], Grid.cell_center(src[(i * 3) % src.size()]), i >= 3)
				e.hp = 1.0e6
		var last := {}   # id viên → ô
		for step in 60 * 40:
			var a := float(step) * 0.011
			w.step(InputFrame.new(Vector2(cos(a), sin(a * 1.3))))
			var eb := w.enemy_bullets
			var seen := {}
			for i in eb.count:
				var id := eb.ids[i]
				var c := Grid.cell_of(eb.pos[i])
				seen[id] = true
				if w.grid.blocks_bullet(c):
					bad += 1
					t.check(false, "%s: đạn %d nằm trong ô chặn %s" % [map_id, id, str(c)])
					continue
				if not last.has(id):
					bullets += 1
					var owner := w.find_enemy(eb.owner[i])
					var spawn_at := eb.pos[i] - eb.vel[i] * World.DT
					if owner != null and not w.grid.line_of_sight(owner.pos, spawn_at):
						bad += 1
						t.check(false, "%s: đạn của %s sinh sau tường (%s → %s)" % [map_id, owner.kind, str(owner.pos), str(spawn_at)])
				else:
					var pc: Vector2i = last[id]
					var dc := c - pc
					if absi(dc.x) > 1 or absi(dc.y) > 1:
						bad += 1
						t.check(false, "%s: đạn %d nhảy ô %s → %s" % [map_id, id, str(pc), str(c)])
					elif dc.x != 0 and dc.y != 0 and w.grid.blocks_bullet(Vector2i(c.x, pc.y)) and w.grid.blocks_bullet(Vector2i(pc.x, c.y)):
						bad += 1
						t.check(false, "%s: đạn %d lọt khe chéo %s → %s" % [map_id, id, str(pc), str(c)])
				last[id] = c
			for id: int in last.keys():
				if not seen.has(id):
					last.erase(id)
	t.check(bullets > 200, "đã theo dõi %d viên" % bullets)
	t.eq(bad, 0, "không viên nào xuyên tường")
	return true
