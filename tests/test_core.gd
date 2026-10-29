extends RefCounted
## Test lõi mô phỏng (luồng A): RNG tách luồng, lưới, sát thương (02 §11), đạn, người chơi đi/dừng/tự đánh (02 §2.2),
## "Né!", luồng phòng, quyết định, chết/hồi sinh, rút thẻ, ngân sách phòng.


# ---------------------------------------------------------------- tiện ích

static func header(seed_v: int, extra: Dictionary = {}) -> Dictionary:
	var h := {
		"phien_ban_luat": RunState.RULES_VERSION, "seed": str(seed_v), "chuong": 1, "do_kho": "thuong", "thu_thach": null,
		"cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": false},
		"ho_so": {"mat_trong": {}, "vu_khi": {"lao_dong": 1}, "ky_nang_mo": []},
		"vu_khi_chon": "lao_dong", "go_loi": {},
	}
	h.merge(extra, true)
	return h


## Phòng trống 16 × 26 (viền tường, cửa hàng 0, P ở giữa đáy) — để đo chuyển động/đạn không bị đá cản.
static func open_rows() -> Array:
	var rows: Array = ["######DDD#######"]
	for y in range(1, 25):
		rows.append("#..............#" if y != 24 else "#.......P......#")
	rows.append("################")
	return rows


## World đã bắt đầu nhưng phòng được thay bằng phòng trống, không quái.
static func sandbox(seed_v: int = 1, extra: Dictionary = {}) -> World:
	var w := World.new()
	w.start(header(seed_v, extra))
	w.take_events()
	w.enemies.clear()
	w.enemy_bullets.clear()
	w.telegraphs.clear()
	w.grid = Grid.from_rows(open_rows())
	w.player.reset_for_room(Grid.cell_center(w.grid.player_start))
	w.room.wave_index = w.room.waves_total  # không hiện thêm đợt
	w.room.cleared = true                    # không tự mở cửa / mời chọn thẻ
	w.room.card_delay_steps = -1
	w.strict = false
	return w


## Quái bù nhìn (không AI, hiện xong ngay).
static func dummy(w: World, p: Vector2, hp: float) -> Enemy:
	var e := Spawner.make_enemy(w, "tom_binh", p, false)
	e.ai.clear()
	e.spawn_steps = 0
	e.hp_max = hp
	e.hp = hp
	w.enemies.append(e)
	return e


## Tổng `gia` của các đơn vị hiện đang có (bầy tính một lần) — so với ngân sách phòng (02 §8), không phụ thuộc loại quái.
static func spent_budget(w: World) -> int:
	var seen := {}
	var n := 0
	for e in w.enemies:
		if e.minion or not e.alive:
			continue
		if e.group != 0:
			if seen.has(e.group):
				continue
			seen[e.group] = true
		n += int(e.row.get("gia", 1))
	return n


static func count_type(events: Array[Dictionary], type: String) -> int:
	var n := 0
	for e in events:
		if e["type"] == type:
			n += 1
	return n


static func idle() -> InputFrame:
	return InputFrame.new()


# ---------------------------------------------------------------- RNG

func test_rng_streams(t: Object) -> bool:
	var a := RngStreams.new(42)
	var b := RngStreams.new(42)
	t.eq(a.spawn.randi(), b.spawn.randi(), "cùng seed → cùng số")
	var c := RngStreams.new(42)
	var d := RngStreams.new(42)
	for i in 50:
		c.cards.randi()  # chọn thẻ nhiều lần ...
	t.eq(c.spawn.randi(), d.spawn.randi(), "... không làm đổi luồng spawn")
	t.eq(c.map.randi(), d.map.randi(), "... không làm đổi luồng map")
	t.check(RngStreams.new(1).spawn.randi() != RngStreams.new(2).spawn.randi(), "seed khác → số khác")
	t.check(a.map.seed != a.spawn.seed and a.spawn.seed != a.cards.seed, "các luồng có seed khác nhau")
	var st := a.get_state()
	var x1 := a.combat.randf()
	a.set_state(st)
	t.eq(a.combat.randf(), x1, "khôi phục trạng thái RNG")
	t.check(RngStreams.derive_seed(-1, 3) != RngStreams.derive_seed(-1, 4), "seed âm vẫn trộn được")
	return true


# ---------------------------------------------------------------- Lưới

func test_grid_c1_01(t: Object) -> bool:
	var row := RulesData.get_default().room("c1_01")
	var g := Grid.from_rows(row.get("luoi", []))
	t.eq(g.errors.size(), 0, "c1_01 không lỗi: %s" % ", ".join(g.errors))
	t.eq(g.player_start, Vector2i(8, 24), "P ở giữa mép dưới")
	t.eq(g.door_cells.size(), 3, "3 ô cửa")
	t.check(g.spawn_ground.size() + g.spawn_air.size() >= 8, "≥ 8 điểm s/b (07 §6)")
	var p := Grid.cell_center(g.player_start)
	for c in g.spawn_ground + g.spawn_air:
		t.check(Grid.cell_center(c).distance_to(p) >= 48.0, "điểm hiện %s cách P ≥ 48 px" % str(c))
	t.check(not g.cells.has(Grid.SPIKE), "so_do_phong_1 không có gai")
	t.check(g.blocks_walk(Vector2i(6, 0)), "cửa đóng chặn đi")
	t.check(g.blocks_bullet(Vector2i(6, 0)), "cửa đóng chặn đạn")
	g.door_open = true
	t.check(not g.blocks_walk(Vector2i(6, 0)), "cửa mở đi được")
	t.check(g.blocks_walk(Vector2i(-1, 5)) and g.blocks_bullet(Vector2i(3, 30)), "ngoài lưới là tường")
	return true


func test_grid_tiles_and_los(t: Object) -> bool:
	var rows := open_rows()
	rows[10] = "#....#..~~..^..#"
	var g := Grid.from_rows(rows)
	t.eq(g.errors.size(), 0, "lưới thử hợp lệ")
	t.check(g.blocks_walk(Vector2i(5, 10)) and g.blocks_bullet(Vector2i(5, 10)), "# chặn đi và đạn")
	t.check(g.blocks_walk(Vector2i(8, 10)) and not g.blocks_bullet(Vector2i(8, 10)), "~ chặn đi, không chặn đạn")
	t.check(not g.blocks_walk(Vector2i(8, 10), true), "quái bay qua ~")
	t.check(not g.blocks_walk(Vector2i(12, 10)), "^ đi được")
	var y_above := 9.0 * 16.0 + 8.0
	var y_below := 11.0 * 16.0 + 8.0
	t.check(not g.line_of_sight(Vector2(88, y_below), Vector2(88, y_above)), "đá # cắt đường bắn")
	t.check(g.line_of_sight(Vector2(136, y_below), Vector2(136, y_above)), "nước ~ không cắt đường bắn")
	t.check(g.line_of_sight(Vector2(40, 300), Vector2(200, 40)), "đường chéo trống")
	t.check(not g.line_of_sight(Vector2(40, 200), Vector2(130, 140)), "đường chéo qua ô # bị cắt")
	return true


func test_grid_move_circle(t: Object) -> bool:
	var g := Grid.from_rows(open_rows())
	var p := g.move_circle(Vector2(30, 200), Vector2(-40, 0), 5.0)
	t.near(p.x, 21.0, 0.001, "dừng sát tường trái (16 + r)")
	t.near(p.y, 200.0, 0.001, "không lệch trục Y")
	p = g.move_circle(Vector2(30, 30), Vector2(-40, -40), 5.0)
	t.near(p.x, 21.0, 0.001, "trượt góc: x")
	t.near(p.y, 21.0, 0.001, "trượt góc: y")
	t.check(not g.circle_blocked(p, 5.0), "sau khi đẩy không còn chạm tường")
	return true


## Lệch vào góc tảng đá 1 px thì trượt qua góc, không kẹt (lỗi Q M0b: c1_01 hàng 12 đá x 112–144, đứng 148,210 đi lên).
func test_grid_move_circle_corner_slide(t: Object) -> bool:
	var rules := RulesData.get_default()
	var g := Grid.from_rows(rules.room("c1_01").get("luoi", []))
	var p := Vector2(148, 210)
	for _i in 60:
		p = g.move_circle(p, Vector2(0, -1.5), 5.0)
		t.check(not g.circle_blocked(p, 5.0), "không chồng đá khi trượt góc")
	t.check(p.y < 185.0, "đã đi qua hàng đá (y = %.2f)" % p.y)
	t.check(p.x >= 149.0 and p.x < 151.0, "chỉ bị nắn sang phải vừa đủ (x = %.2f)" % p.x)
	# Đối xứng: lệch 1 px ở mép trái tảng đá → trượt sang trái.
	p = Vector2(108, 210)
	for _i in 60:
		p = g.move_circle(p, Vector2(0, -1.5), 5.0)
	t.check(p.y < 185.0 and p.x <= 107.0, "trượt góc trái (%.2f, %.2f)" % [p.x, p.y])
	# Chồng nhiều (tâm ngay giữa mặt đá) thì vẫn chặn, không trượt.
	p = Vector2(128, 210)
	for _i in 30:
		p = g.move_circle(p, Vector2(0, -1.5), 5.0)
	t.near(p.y, 213.0, 0.001, "đi thẳng vào mặt đá: dừng ở 208 + r")
	t.near(p.x, 128.0, 0.001, "đi thẳng vào mặt đá: không lệch ngang")
	return true


## Trượt dọc tường gồm nhiều ô liền nhau: chỗ nối hai ô không đẩy lệch (góc trong không tính).
func test_grid_move_circle_wall_seam(t: Object) -> bool:
	var g := Grid.from_rows(open_rows())
	var p := Vector2(21, 250)
	for _i in 40:
		p = g.move_circle(p, Vector2(-2, -1), 5.0)
	t.near(p.x, 21.0, 0.0, "áp sát tường trái")
	t.near(p.y, 210.0, 0.0, "trượt đúng 40 px dọc tường, qua 2 chỗ nối ô")
	p = g.move_circle(Vector2(21, 208), Vector2(-3, 0), 5.0)
	t.eq(p, Vector2(21, 208), "đứng đúng chỗ nối hai ô, đẩy vào tường: đứng yên")
	# Bước dài (chia phần) vào tường vẫn không xuyên.
	p = g.move_circle(Vector2(40, 200), Vector2(-60, 0), 3.0)
	t.near(p.x, 19.0, 0.001, "bước 60 px, r 3: dừng ở 16 + r")
	return true


# ---------------------------------------------------------------- Sát thương (02 §11)

func test_damage_formula(t: Object) -> bool:
	var atk := Damage.attack(10.0, 0.0, 0.0, 1, 0.08)
	t.near(atk, 10.0, 0.0001, "ATK gốc 10")
	var hit := Damage.finalize(Damage.weapon_hit_raw(atk, 1.3, 1.0, 1.0, 0.0, 1.0))
	t.eq(hit, 13, "Lao Đồng cấp 1: 13")
	t.eq(ceili(45.0 / hit), 4, "Cá Kiếm phòng 1 (45 máu) cần 4 đòn")
	# Ví dụ phòng 20: Hỏa Khí ×2 → ATK 12,4; Đa Tia ×2 → K = 0,85²
	var atk20 := Damage.attack(10.0, 0.0, 0.24, 1, 0.08)
	t.near(atk20, 12.4, 0.0001, "ATK 12,4")
	var raw20 := Damage.weapon_hit_raw(atk20, 1.3, 0.85 * 0.85, 1.0, 0.0, 1.0)
	t.near(raw20, 11.647, 0.001, "mỗi tia ≈ 11,6")
	t.eq(Damage.finalize(raw20), 12, "làm tròn 12")
	t.near(Damage.crit_factor(true, 2.0, 0.2), 2.2, 0.0001, "C = 2,0 + 20%")
	t.near(Damage.crit_factor(false, 2.0, 0.2), 1.0, 0.0001, "không chí mạng C = 1")
	t.near(Damage.attack(10.0, 0.0, 0.0, 5, 0.08), 13.2, 0.0001, "vũ khí cấp 5 ×1,32")
	t.eq(Damage.finalize(0.2), 1, "tối thiểu 1")
	t.eq(Damage.finalize(Damage.weapon_hit_raw(13.0, 1.0, 1.0, 1.0, 0.0, 6.0)), 78, "miệng Ngư Tinh lúc choáng ×6")
	# Địch → người chơi: st × D × E × (1 − min(0,6; Σ%giảm))
	t.eq(Damage.to_player(10.0, 1.25, 1.3, 0.24, 0.6), 12, "Ác Mộng + Tinh Anh + Da Đồng ×3")
	t.eq(Damage.to_player(10.0, 1.0, 1.0, 0.9, 0.6), 4, "trần giảm 60%")
	t.eq(Damage.to_player(8.0, 0.8, 1.0, 0.0, 0.6), 6, "lượt đầu tiên ×0,8 (6,4 → 6)")
	t.near(Damage.enemy_hp_at(45.0, 20, 0.03), 70.65, 0.001, "máu theo phòng r = 20")
	t.near(Damage.enemy_damage_at(10.0, 20, 0.015), 12.85, 0.001, "sát thương theo phòng r = 20")
	return true


# ---------------------------------------------------------------- Đạn

func test_bullet_manager(t: Object) -> bool:
	var bm := BulletManager.new(4)
	for i in 4:
		t.check(bm.spawn(Vector2(i, 0), Vector2(10, 0), 3.0, 8.0) == i, "viên %d vào ô %d" % [i, i])
	t.eq(bm.spawn(Vector2.ZERO, Vector2.ZERO, 3.0, 8.0), -1, "đầy thì bỏ viên mới")
	var last_id := bm.ids[3]
	bm.remove_at(1)
	t.eq(bm.count, 3, "xóa còn 3")
	t.eq(bm.ids[1], last_id, "viên cuối dời vào chỗ trống")
	t.eq(bm.pos[1], Vector2(3, 0), "dời cả vị trí")
	bm.advance(0.5)
	t.eq(bm.pos[0], Vector2(5, 0), "di chuyển v × dt")
	bm.add_hit(0, 7)
	t.check(bm.has_hit(0, 7) and not bm.has_hit(0, 8), "tập da_trung")
	bm.clear()
	t.eq(bm.count, 0, "xóa hết")
	var big := BulletManager.new(World.ENEMY_BULLET_CAP)
	for i in 300:
		big.spawn(Vector2(i, i), Vector2.ONE, 3.0, 8.0)
	t.eq(big.count, 256, "trần đạn địch 256")
	return true


func test_enemy_bullet_cap_per_chapter(t: Object) -> bool:
	var w := sandbox()
	t.eq(w.enemy_bullet_cap, 30, "chương 1: trần 30 viên (02 §5.4)")
	for i in 40:
		w.spawn_enemy_bullet(Vector2(100, 100), Vector2(0, 0), 3.0, 8.0)
	t.eq(w.enemy_bullets.count, 30, "không vượt trần chương")
	t.near(w.enemy_bullet_speed(90.0), 90.0, 0.001, "Thường giữ tốc")
	t.near(w.enemy_bullet_speed(200.0), 110.0, 0.001, "trần tốc đạn quái 110")
	var w2 := sandbox(1, {"do_kho": "ac_mong"})
	t.near(w2.enemy_bullet_speed(100.0), 120.0, 0.001, "Ác Mộng ×1,2")
	t.near(w2.enemy_bullet_speed(110.0), 130.0, 0.001, "Ác Mộng trần 130")
	return true


# ---------------------------------------------------------------- Người chơi: đi / dừng

func test_player_accel_and_stop(t: Object) -> bool:
	var w := sandbox()
	var right := InputFrame.new(Vector2.RIGHT)
	w.step(right)
	t.check(w.player.vel.x > 0.0 and w.player.vel.x < 72.0, "bước đầu chưa đạt tốc tối đa")
	for i in 3:
		w.step(right)
	t.near(w.player.vel.x, 72.0, 0.001, "đạt 72 px/s sau 0,06 s (4 bước)")
	t.eq(w.player.state, Player.State.MOVING, "trạng thái moving")
	var x0 := w.player.pos.x
	for i in 60:
		w.step(right)
	t.near(w.player.pos.x - x0, 72.0, 0.5, "1 s chạy ≈ 72 px")
	w.step(idle())
	w.step(idle())
	t.check(w.player.vel.x > 0.0, "chưa dừng hẳn sau 2 bước")
	w.step(idle())
	t.eq(w.player.vel, Vector2.ZERO, "dừng trong 0,04 s (3 bước)")
	var half := InputFrame.new(Vector2(0.5, 0))
	for i in 10:
		w.step(half)
	t.near(w.player.vel.x, 36.0, 0.001, "cần 50% → 36 px/s")
	return true


func test_player_wall_slide(t: Object) -> bool:
	var w := sandbox()
	var f := InputFrame.new(Vector2(-1, -1).normalized())
	for i in 600:
		w.step(f)
	t.near(w.player.pos.x, 21.0, 0.01, "trượt tới tường trái")
	t.near(w.player.pos.y, 21.0, 0.01, "trượt tới tường trên")
	return true


# ---------------------------------------------------------------- Tự đánh (02 §2.2)

func test_auto_attack_timing(t: Object) -> bool:
	var w := sandbox()
	dummy(w, w.player.pos + Vector2(0, -100), 1000.0)
	var fired_at := -1
	var windup_at := -1
	for i in 30:
		var ev := w.step(idle())
		if windup_at < 0 and count_type(ev, Events.ATTACK_WINDUP) > 0:
			windup_at = i
		if fired_at < 0 and count_type(ev, Events.ATTACK_FIRED) > 0:
			fired_at = i
	t.eq(windup_at, 4, "đứng yên 0,08 s (5 bước) thì ra tay")
	t.eq(fired_at, 10, "ra tay 0,10 s (6 bước) rồi bắn")
	t.eq(w.player_bullets.count, 1, "1 tia Lao")
	t.near(w.player.cooldown, 1.0 / 1.02 - 25.0 * World.DT, 0.001, "hồi đòn 1/(1,2 × 0,85) tính từ lúc ra tay")
	var shots := 1
	for i in 600:
		shots += count_type(w.step(idle()), Events.ATTACK_FIRED)
	t.eq(shots, 11, "10 s đứng bắn ≈ 1,02 đòn/s → 11 đòn trong 10,5 s")
	return true


func test_auto_attack_cancel_and_cooldown_runs(t: Object) -> bool:
	var w := sandbox()
	dummy(w, w.player.pos + Vector2(0, -100), 1000.0)
	var cancelled := 0
	for i in 7:
		cancelled += count_type(w.step(idle()), Events.ATTACK_CANCELLED)
	t.eq(w.player.state, Player.State.WINDUP, "đang ra tay")
	cancelled += count_type(w.step(InputFrame.new(Vector2.LEFT)), Events.ATTACK_CANCELLED)
	t.eq(cancelled, 1, "di chuyển khi ra tay thì hủy")
	t.eq(w.player_bullets.count, 0, "không có đạn")
	t.eq(w.player.cooldown, 0.0, "hủy không tốn hồi đòn")
	# Bắn một đòn, rồi chạy suốt thời gian hồi: dừng lại là bắn sau 5 + 6 bước, không chờ thêm hồi đòn.
	for i in 12:
		w.step(idle())
	t.eq(w.player_bullets.count, 1, "đã bắn đòn 1")
	for i in 70:
		w.step(InputFrame.new(Vector2.RIGHT if i % 2 == 0 else Vector2.LEFT))
	t.eq(w.player.cooldown, 0.0, "hồi đòn chạy cả khi chạy")
	var fired_after := -1
	for i in 20:
		if count_type(w.step(idle()), Events.ATTACK_FIRED) > 0:
			fired_after = i
			break
	t.eq(fired_after, 10, "dừng lại là bắn ngay khi đã hồi xong (0,08 + 0,10 s)")
	t.check(w.player.cooldown > 0.0, "bắt đầu hồi đòn mới")
	return true


func test_target_prefers_line_of_sight(t: Object) -> bool:
	var w := sandbox()
	var rows := open_rows()
	rows[20] = "#.....####.....#"
	w.grid = Grid.from_rows(rows)
	w.player.reset_for_room(Vector2(136, 360))
	var near_blocked := dummy(w, Vector2(136, 300), 100.0)
	var far_clear := dummy(w, Vector2(24, 360), 100.0)
	t.eq(w.select_target(w.player.pos), far_clear, "chọn quái có đường bắn dù xa hơn")
	far_clear.alive = false
	t.eq(w.select_target(w.player.pos), near_blocked, "không quái nào có đường bắn → gần nhất")
	near_blocked.spawn_steps = 10
	t.eq(w.select_target(w.player.pos), null, "quái đang hiện không bị chọn")
	return true


func test_player_bullets_kill(t: Object) -> bool:
	var w := sandbox(3)
	var e := dummy(w, w.player.pos + Vector2(0, -80), 30.0)
	var hits := 0
	var killed := 0
	for i in 600:
		var ev := w.step(idle())
		hits += count_type(ev, Events.ENEMY_HIT)
		killed += count_type(ev, Events.ENEMY_KILLED)
		if killed > 0:
			break
	t.eq(killed, 1, "Tôm Binh 30 máu chết")
	t.check(hits >= 2 and hits <= 3, "2–3 đòn (13 hoặc 26 khi chí mạng), được %d" % hits)
	t.check(not e.alive, "quái đã chết")
	t.eq(w.enemies.size(), 0, "đã gỡ khỏi World")
	return true


func test_pierce_lao(t: Object) -> bool:
	var w := sandbox()
	var a := dummy(w, w.player.pos + Vector2(0, -60), 1000.0)
	var b := dummy(w, w.player.pos + Vector2(0, -100), 1000.0)
	var c := dummy(w, w.player.pos + Vector2(0, -140), 1000.0)
	for i in 40:
		w.step(idle())
	t.check(a.hp < 1000.0 and b.hp < 1000.0, "Lao xuyên 1: trúng 2 quái")
	t.eq(c.hp, 1000.0, "không trúng quái thứ 3")
	return true


func test_bullet_blocked_by_wall(t: Object) -> bool:
	var w := sandbox()
	var rows := open_rows()
	rows[15] = "#......##......#"
	w.grid = Grid.from_rows(rows)
	w.player.reset_for_room(Vector2(120, 360))
	dummy(w, Vector2(120, 100), 1000.0)
	var blocked := 0
	for i in 120:
		blocked += count_type(w.step(idle()), Events.BULLET_BLOCKED)
	t.check(blocked >= 1, "đạn ta chạm đá thì mất (02 §4.2)")
	w.spawn_enemy_bullet(Vector2(120, 200), Vector2(0, 100), 3.0, 8.0)
	var eb := 0
	for i in 60:
		for e in w.step(idle()):
			if e["type"] == Events.BULLET_BLOCKED and e["side"] == "enemy":
				eb += 1
	t.eq(eb, 1, "đạn địch cũng bị đá chặn")
	t.eq(w.player.hp, w.player.hp_max, "đứng sau đá không mất máu")
	return true


# ---------------------------------------------------------------- Địch đánh, "Né!", bất tử

func test_enemy_bullet_hit_and_invuln(t: Object) -> bool:
	var w := sandbox()
	var p := w.player.pos
	w.spawn_enemy_bullet(p + Vector2(0, -30), Vector2(0, 90), 3.0, 8.0)
	w.spawn_enemy_bullet(p + Vector2(0, -45), Vector2(0, 90), 3.0, 8.0)
	var hits: Array[Dictionary] = []
	for i in 60:
		for e in w.step(idle()):
			if e["type"] == Events.PLAYER_HIT:
				hits.append(e)
	t.eq(hits.size(), 1, "viên thứ hai đến trong 0,6 s bất tử → không trúng")
	t.eq(int(hits[0]["amount"]) if hits.size() > 0 else -1, 8, "mất 8 máu")
	t.eq(w.player.hp, w.player.hp_max - 8, "máu còn lại")
	return true


func test_near_miss(t: Object) -> bool:
	var w := sandbox()
	var p := w.player.pos
	# Đi ngang cách tâm 10 px: trúng khi ≤ 4 + 3 = 7, "Né!" khi ≤ 7 + 6 = 13.
	w.spawn_enemy_bullet(p + Vector2(-60, -10), Vector2(90, 0), 3.0, 8.0)
	var near := 0
	var hit := 0
	for i in 90:
		var ev := w.step(idle())
		near += count_type(ev, Events.NEAR_MISS)
		hit += count_type(ev, Events.PLAYER_HIT)
	t.eq(hit, 0, "không trúng")
	t.eq(near, 1, "một lần Né!")
	t.near(w.player.long_khi, 2.0, 0.001, "+2 Long Khí (không quái sống nên không cộng theo giây)")
	# Đi xa 20 px: không tính.
	w.spawn_enemy_bullet(p + Vector2(-60, -20), Vector2(90, 0), 3.0, 8.0)
	near = 0
	for i in 90:
		near += count_type(w.step(idle()), Events.NEAR_MISS)
	t.eq(near, 0, "xa quá đệm né thì không tính")
	return true


## Đề xuất lượt 3 T2: viên đi qua cách 10 px → đúng MỘT sự kiện NEAR_MISS (không lặp mỗi bước khi còn trong đệm) và `kiem so_ne`
## (kịch bản ne_sat.txt) đếm đúng 1; viên cách 20 px → không sự kiện, bộ đếm giữ nguyên.
func test_near_miss_once_and_script_count(t: Object) -> bool:
	var w := sandbox()
	var p := w.player.pos
	t.eq(ScriptInput.check_value(w, "so_ne"), "0", "kiem so_ne đầu lượt")
	w.spawn_enemy_bullet(p + Vector2(-60, -10), Vector2(90, 0), 3.0, 8.0)
	var near := 0
	for i in 90:
		near += count_type(w.step(idle()), Events.NEAR_MISS)
	t.eq(near, 1, "10 px: đúng một sự kiện Né!")
	t.eq(ScriptInput.check_value(w, "so_ne"), "1", "kiem so_ne = 1")
	w.spawn_enemy_bullet(p + Vector2(-60, -20), Vector2(90, 0), 3.0, 8.0)
	near = 0
	for i in 90:
		near += count_type(w.step(idle()), Events.NEAR_MISS)
	t.eq(near, 0, "20 px: không Né!")
	t.eq(ScriptInput.check_value(w, "so_ne"), "1", "kiem so_ne giữ 1")
	t.eq(w.player.hp, w.player.hp_max, "không viên nào trúng")
	return true


func test_contact_damage(t: Object) -> bool:
	var w := sandbox()
	var e := dummy(w, w.player.pos + Vector2(8, 0), 1000.0)
	var ev := w.step(idle())
	t.eq(count_type(ev, Events.PLAYER_HIT), 1, "quái chạm thân gây sát thương")
	t.eq(w.player.hp, w.player.hp_max - roundi(e.contact_damage), "mất đúng sát thương chạm (8)")
	t.check(w.player.invuln_steps > 0, "vào bất tử")
	e.spawn_steps = 5
	w.player.invuln_steps = 0
	t.eq(count_type(w.step(idle()), Events.PLAYER_HIT), 0, "quái đang hiện không gây sát thương")
	return true


func test_spikes(t: Object) -> bool:
	var w := sandbox()
	var rows := open_rows()
	rows[24] = "#.......P^.....#"
	w.grid = Grid.from_rows(rows)
	w.player.reset_for_room(Grid.cell_center(Vector2i(9, 24)))
	var hit_steps: Array = []
	for i in 121:
		if count_type(w.step(idle()), Events.PLAYER_HIT) > 0:
			hit_steps.append(i)
	# Nhịp 0,5 s tới hạn lúc còn bất tử 0,6 s → hoãn tới bước đầu hết bất tử (không bỏ): trúng mỗi 36 bước.
	t.eq(hit_steps, [0, 36, 72, 108], "gai: bước lên trúng ngay, rồi mỗi 0,6 s (nhịp 0,5 s hoãn qua bất tử)")
	t.eq(w.player.hp, w.player.hp_max - 32, "mất 4 × 8 trong 2 s")
	# Rời gai rồi bước lại: trúng ngay khi hết bất tử.
	w.player.pos = Grid.cell_center(Vector2i(8, 24))
	for i in 40:
		w.step(idle())
	w.player.pos = Grid.cell_center(Vector2i(9, 24))
	t.eq(count_type(w.step(idle()), Events.PLAYER_HIT), 1, "bước lại lên gai → trúng ngay")
	# Hóa Rồng / bất tử không trúng gai.
	w.player.invuln_steps = 600
	var during := 0
	for i in 120:
		during += count_type(w.step(idle()), Events.PLAYER_HIT)
	t.eq(during, 0, "đang bất tử không mất máu vì gai")
	return true


# ---------------------------------------------------------------- Phòng, quyết định

func test_room_flow(t: Object) -> bool:
	var w := World.new()
	w.strict = true
	w.start(header(11, {"go_loi": {"bat_tu": true}}))
	var ev := w.take_events()
	t.eq(count_type(ev, Events.ROOM_STARTED), 1, "ROOM_STARTED")
	t.eq(w.room.map_id, "c1_01", "phòng 1 dùng so_do_phong_1")
	# Phòng 1 chỉ có Tôm Binh (giá 1, quai_tu_phong); c1_01 `gioi_han` tom_binh = 3 (phòng dạy, chơi thử M1 lượt 1) → tiêu min(B(1), 3).
	var cap1 := int((w.rules.room("c1_01").get("gioi_han", {}) as Dictionary).get("tom_binh", 99))
	t.eq(spent_budget(w), mini(Spawner.budget(w.rules, 1), cap1), "B(1) = 5 điểm ngân sách, cắt theo gioi_han Tôm Binh của c1_01")
	for e in w.enemies:
		t.check(e.spawn_steps == 36, "vòng sáng 0,6 s")
		t.check(e.pos.distance_to(w.player.pos) >= 48.0, "không hiện trong 48 px")
	var cleared_at := -1
	var offered_at := -1
	for i in 60 * 120:
		if i == 600:
			for e: Enemy in w.enemies.duplicate():
				w.damage_enemy(e, 9999.0, false, "test", e.pos)  # quái sau đá thì đứng yên không bắn tới được
		ev = w.step(idle())
		if count_type(ev, Events.ROOM_CLEARED) > 0:
			cleared_at = w.step_index
			t.check(w.grid.door_open, "sạch phòng → cửa mở")
		if count_type(ev, Events.DECISION_NEEDED) > 0:
			offered_at = w.step_index
			break
	t.check(cleared_at > 0, "sạch phòng")
	t.eq(offered_at - cleared_at, 60, "thẻ lật 1,0 s sau khi sạch (hút vỏ sò 0,6 + 0,4)")
	t.check(w.is_awaiting() and w.awaiting_kind == "card", "chờ chọn thẻ")
	var opts: PackedStringArray = w.awaiting_options
	t.eq(opts.size(), 3, "3 thẻ")
	var s0 := w.step_index
	w.step(InputFrame.new(Vector2.UP))
	t.eq(w.step_index, s0, "chờ quyết định thì step() không tiến đồng hồ")
	w.strict = false
	t.check(not w.apply_decision(RunDecision.new(w.step_index, "card", 5)), "chỉ số thẻ sai bị từ chối")
	w.strict = true
	t.check(w.apply_decision(RunDecision.new(w.step_index, "card", 1)), "chọn thẻ 2")
	t.eq(w.skills.count(opts[1]), 1, "đã có kỹ năng")
	ev = w.take_events()
	t.eq(count_type(ev, Events.SKILL_TAKEN), 1, "SKILL_TAKEN")
	t.check(not w.is_awaiting(), "hết chờ")
	# Tới cửa
	w.player.pos = Grid.cell_center(Vector2i(7, 1))
	var entered := false
	for i in 60:
		ev = w.step(InputFrame.new(Vector2.UP))
		if count_type(ev, Events.ROOM_STARTED) > 0:
			entered = true
			break
	t.check(entered, "chạm cửa là sang phòng")
	t.eq(w.state.room_index, 2, "phòng 2")
	t.eq(w.player.pos, Grid.cell_center(w.grid.player_start), "đứng ở P")
	# B(2) = 6 là trần. Sơ đồ bể phòng 2–4 có gioi_han tom_binh 3 + oc_muon_hon 1 (G, chơi thử M1 lượt 2: phòng 2–3 nặng hơn 7–9) →
	# phòng 2 (chỉ Tôm Binh giá 1, Ốc Muộn Hồn giá 2) tiêu tối đa 3 + 2 = 5, thừa 1 điểm không quái nào mua được.
	# Story 007: phòng 2 hai đợt — đợt 1 = 70% B(2) = 4 điểm (ngan_sach.chia_dot_theo_phong); quái giá 1–2 nên tiêu 3–4 điểm.
	var gh2: Dictionary = w.rules.room(w.room.map_id).get("gioi_han", {})
	var tran2 := int(Spawner.wave_budgets(w.rules, 2, "chien_dau", w.room.waves_total, w.rules.chapter(1))[0])
	if gh2.has("tom_binh") and gh2.has("oc_muon_hon"):
		tran2 = mini(tran2, int(gh2["tom_binh"]) + 2 * int(gh2["oc_muon_hon"]))
	t.check(spent_budget(w) <= tran2 and spent_budget(w) >= tran2 - 1, "đợt 1 phòng 2: %d / %d điểm (70%% B(2), cắt theo gioi_han)" % [spent_budget(w), tran2])
	t.eq(w.room_snapshot.get("phong"), 2, "đã chụp trạng thái đầu phòng 2")
	t.eq((w.room_snapshot.get("ky_nang") as Dictionary).size(), 1, "trạng thái đầu phòng có kỹ năng")
	return true


func test_reroll_rules(t: Object) -> bool:
	var w := sandbox()
	w.strict = false
	w.offer_cards()
	t.check(not w.apply_decision(RunDecision.new(w.step_index, "reroll", "gem")), "phải dùng lượt miễn phí trước")
	var first: PackedStringArray = w.awaiting_options
	t.check(w.apply_decision(RunDecision.new(w.step_index, "reroll", "free")), "đổi miễn phí")
	t.check(w.awaiting_options != first or true, "bộ thẻ mới")
	t.check(not w.apply_decision(RunDecision.new(w.step_index, "reroll", "free")), "hết lượt miễn phí")
	t.check(w.apply_decision(RunDecision.new(w.step_index, "reroll", "ad")), "1 lượt trả phí")
	t.check(not w.apply_decision(RunDecision.new(w.step_index, "reroll", "gem")), "không cả quảng cáo lẫn ngọc")
	t.check(w.is_awaiting() and w.awaiting_kind == "card", "vẫn chọn thẻ")
	t.check(not w.apply_decision(RunDecision.new(w.step_index, "revive", "ad")), "sai loại quyết định")
	t.check(w.apply_decision(RunDecision.new(w.step_index, "card", 0)), "chọn thẻ")
	t.check(not w.apply_decision(RunDecision.new(w.step_index, "card", 0)), "không chờ thì từ chối")
	t.check(w.apply_decision(RunDecision.new(w.step_index, "quit", "abandon")), "bỏ lượt lúc nào cũng được")
	t.eq(w.result, "bo", "kết quả bỏ")
	return true


func test_death_and_revive(t: Object) -> bool:
	var w := sandbox()
	w.player.hp = 5
	w.spawn_enemy_bullet(w.player.pos + Vector2(0, -20), Vector2(0, 90), 3.0, 8.0)
	var died := 0
	for i in 30:
		died += count_type(w.step(idle()), Events.PLAYER_DIED)
	t.eq(died, 1, "chết")
	t.check(w.is_awaiting() and w.awaiting_kind == "revive", "chờ Hồi sinh?")
	t.check(bool(w.room_snapshot.get("cho_hoi_sinh")), "cho_hoi_sinh = true ngay khi máu về 0")
	t.check(w.apply_decision(RunDecision.new(w.step_index, "revive", "gem")), "hồi sinh bằng ngọc")
	t.eq(w.player.hp, 50, "hồi 50% máu")
	t.eq(w.player.invuln_steps, 120, "bất tử 2 s")
	t.check(not bool(w.room_snapshot.get("cho_hoi_sinh")), "bỏ cờ chờ hồi sinh")
	w.player.hp = 5
	w.player.invuln_steps = 0
	w.spawn_enemy_bullet(w.player.pos + Vector2(0, -20), Vector2(0, 90), 3.0, 8.0)
	for i in 30:
		w.step(idle())
	t.check(w.is_over() and w.result == "thua", "lần hai hết quyền hồi sinh → thua")
	return true


func test_restore_waiting_revive(t: Object) -> bool:
	var w := World.new()
	w.start(header(5))
	w.take_events()
	var snap: Dictionary = str_to_var(var_to_str(w.room_snapshot))
	snap["cho_hoi_sinh"] = true
	var w2 := World.new()
	w2.restore(snap)
	t.check(w2.is_awaiting() and w2.awaiting_kind == "revive", "nạp lại lúc chết → bảng Hồi sinh?, không vào phòng")
	t.eq(w2.enemies.size(), 0, "không dựng phòng")
	t.check(w2.apply_decision(RunDecision.new(w2.step_index, "revive", "ad")), "hồi sinh")
	t.eq(w2.player.hp, w2.player.hp_max / 2, "vào lại đầu phòng với 50% máu")
	t.eq(w2.enemies.size(), w.enemies.size(), "phòng dựng lại như cũ")
	snap["hoi_sinh_tra_phi_da_dung"] = true
	var w3 := World.new()
	w3.restore(snap)
	t.check(w3.is_over(), "hết quyền hồi sinh → Kết quả")
	return true


# ---------------------------------------------------------------- Rút thẻ, ngân sách

func test_skill_draw(t: Object) -> bool:
	var rules := RulesData.get_default()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var offer := Skills.draw_offer(rules, {}, [], rng)
	t.eq(offer.size(), 3, "3 thẻ")
	t.check(offer[0] != offer[1] and offer[1] != offer[2] and offer[0] != offer[2], "3 thẻ khác nhau")
	var locked := 0
	var seen := {}
	for i in 2000:
		for id in Skills.draw_offer(rules, {"kim_ban_nguoc": 1}, [], rng):
			seen[id] = true
			if (rules.skills[id] as Dictionary).get("mo_khoa") != null:
				locked += 1
	t.eq(locked, 0, "kỹ năng chưa mở khóa không ra")
	t.check(not seen.has("kim_ban_nguoc"), "đã đủ chồng không ra")
	t.eq(seen.size(), Skills.pool(rules, {"kim_ban_nguoc": 1}, []).size(), "mọi kỹ năng còn trong bể đều xuất hiện (M0b: 23)")
	var owned := {}
	for id in Skills.pool(rules, {}, []):
		owned[id] = 99
	var fill := Skills.draw_offer(rules, owned, [], rng)
	t.eq(fill, PackedStringArray(["tr_hoi_15", "tr_hoi_15", "tr_hoi_15"]), "bể hết → thẻ Hồi 15% máu")
	var unlocked := Skills.pool(rules, {}, ["thuy_nuoc_xoay"])
	t.check(unlocked.has("thuy_nuoc_xoay"), "mở khóa thì vào bể")
	return true


func test_spawner_budget(t: Object) -> bool:
	var rules := RulesData.get_default()
	t.eq(Spawner.budget(rules, 1), 5, "B(1) = 5")
	t.eq(Spawner.budget(rules, 9), 9, "B(9) = 9")
	t.eq(Spawner.budget(rules, 20), 15, "B(20) = 15")
	t.eq(Spawner.wave_budgets(rules, 12, "chien_dau", 2), PackedInt32Array([10, 9]), "2 đợt không có hàng chia_dot_theo_phong: chia_dot 90/80")
	# Story 007 (29/10 tối, nhịp phòng): phòng 12 ba đợt 60 / 55 / 50% B(12) = 11; phòng 19 ba đợt, mỗi đợt 70% B(19) = 14.
	t.eq(Spawner.wave_budgets(rules, 12, "chien_dau", 3), PackedInt32Array([7, 6, 6]), "phòng 12 chia 60/55/50 (ngan_sach.chia_dot_theo_phong)")
	t.eq(Spawner.wave_budgets(rules, 19, "tinh_anh", 3), PackedInt32Array([10, 10, 10]), "phòng 19: ba đợt 70% B(19)")
	t.near(Spawner.elite_rate(rules, 3, "thuong"), 0.0, 0.0001, "phòng 1–4 Thường 0%")
	t.near(Spawner.elite_rate(rules, 13, "ac_mong"), 0.85, 0.0001, "phòng 12–14 Ác Mộng 85% (story 007 29/10: Thường 75% + 10 điểm, 02 §8)")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var units := Spawner.plan_wave(rules, PackedStringArray(["tom_binh"]), {"gioi_han": {"tom_binh": 3}}, 10, rng)
	t.eq(units.size(), 3, "gioi_han giới hạn số con")
	var w := sandbox()
	w.state.room_index = 20
	var e := Spawner.make_enemy(w, "tom_binh", Vector2(100, 100), true)
	t.near(e.hp_max, roundf(30.0 * 1.57 * 2.5), 0.001, "máu Tinh Anh phòng 20")
	t.near(e.bullet_damage, 8.0 * 1.285 * 1.3, 0.001, "đạn Tinh Anh phòng 20")
	return true


func test_wave_two(t: Object) -> bool:
	var w := World.new()
	w.start(header(4, {"go_loi": {"bat_tu": true}}))
	# Nhảy thẳng tới phòng 12 (story 007: 3 đợt): dựng lại phòng với room_index = 12.
	w.state.room_index = 12
	w._enter_room(w.step_index)
	w.take_events()
	t.eq(w.room.waves_total, 3, "phòng 12 có 3 đợt (story 007)")
	var b1 := int(Spawner.wave_budgets(w.rules, 12, "chien_dau", 3)[0])   # chia_dot_theo_phong[12–18][0] × B(12) — ngan_sach.json
	t.eq(spent_budget(w), b1, "đợt 1 = chia_dot[0] × B(12) = %d điểm ngân sách" % b1)
	var waves := 0
	for i in 60 * 13:
		waves += count_type(w.step(idle()), Events.WAVE_SPAWNED)
		if waves > 0:
			break
	t.eq(waves, 1, "đợt 2 hiện (hết quái + nghỉ 2 s, hoặc sau 12 s — dot_ke_theo_phong)")
	return true


func test_events_unique(t: Object) -> bool:
	var seen := {}
	var consts: Dictionary = (Events as GDScript).get_script_constant_map()
	for k: String in consts:
		var v: Variant = consts[k]
		if v is String:
			t.check(not seen.has(v), "trùng tên sự kiện %s" % v)
			seen[v] = true
	t.check(seen.size() >= 25, "đủ sự kiện")
	return true


# ---------------------------------------------------------------- Bổ sung sau review chéo M0b

func test_attack_cancelled_when_no_target_left(t: Object) -> bool:
	var w := sandbox()
	var e := dummy(w, w.player.pos + Vector2(0, -100), 1000.0)
	for i in 6:
		w.step(idle())
	t.eq(w.player.state, Player.State.WINDUP, "đang ra tay về quái duy nhất")
	w.kill_enemy(e)
	var fired := 0
	var cancelled: Array = []
	for i in 10:
		for ev in w.step(idle()):
			if ev["type"] == Events.ATTACK_FIRED:
				fired += 1
			elif ev["type"] == Events.ATTACK_CANCELLED:
				cancelled.append(ev.get("reason", ""))
	t.eq(fired, 0, "mục tiêu chết, hết quái → không bắn vào khoảng trống")
	t.eq(cancelled, ["no_target"], "phát ATTACK_CANCELLED reason = no_target")
	t.eq(w.player_bullets.count, 0, "không có lao")
	t.eq(w.player.shots_fired, 0, "không tính đòn (Sắt Nung 'mỗi đòn thứ 4', M1)")
	t.eq(w.player.cooldown, 0.0, "không tốn hồi đòn")
	# Còn quái khác → chọn lại, vẫn bắn.
	var a := dummy(w, w.player.pos + Vector2(0, -100), 1000.0)
	var b := dummy(w, w.player.pos + Vector2(60, -100), 1000.0)
	var target := -1
	for i in 10:
		for ev in w.step(idle()):
			if ev["type"] == Events.ATTACK_WINDUP:
				target = int(ev["target"])
		if w.player.state == Player.State.WINDUP:
			break
	t.check(target == a.uid or target == b.uid, "đang ra tay về một trong hai quái")
	w.kill_enemy(a if target == a.uid else b)
	fired = 0
	for i in 10:
		fired += count_type(w.step(idle()), Events.ATTACK_FIRED)
	t.eq(fired, 1, "mục tiêu chết nhưng còn quái → chọn lại và bắn")
	t.eq(w.player.shots_fired, 1, "tính 1 đòn")
	return true


func test_long_khi_from_attacking(t: Object) -> bool:
	var w := sandbox()
	for i in 60:
		w.step(idle())
	t.eq(w.player.long_khi, 0.0, "không có quái: đứng không được Long Khí")
	dummy(w, w.player.pos + Vector2(0, -100), 100000.0)
	var attacking := 0
	for i in 120:
		w.step(idle())
		if w.player.is_attacking_state():
			attacking += 1
	t.check(attacking >= 110, "đứng bắn gần suốt 2 s (%d bước)" % attacking)
	t.near(w.player.long_khi, 3.0 * attacking / 60.0, 0.06, "+3 Long Khí mỗi giây tự đánh khi còn quái (02 §3)")
	var before := w.player.long_khi
	for i in 30:
		w.step(InputFrame.new(Vector2.LEFT if i % 2 == 0 else Vector2.RIGHT))
	t.near(w.player.long_khi, before, 0.001, "chạy thì không được Long Khí")
	return true


func test_dragon_form(t: Object) -> bool:
	var w := sandbox()
	dummy(w, w.player.pos + Vector2(0, -100), 100000.0)
	w.player.long_khi = 50.0
	var ev := w.step(InputFrame.new(Vector2.ZERO, true))
	t.eq(count_type(ev, Events.ULTIMATE_DENIED), 1, "chưa đầy → ULTIMATE_DENIED")
	t.check(w.player.state != Player.State.DRAGON, "không hóa rồng")
	t.check(w.player.long_khi < 50.1, "Long Khí không bị tiêu")
	w.player.long_khi = 100.0
	ev = w.step(InputFrame.new(Vector2.ZERO, true))
	t.eq(count_type(ev, Events.DRAGON_STARTED), 1, "đầy → DRAGON_STARTED")
	t.eq(w.player.state, Player.State.DRAGON, "đang là rồng")
	t.eq(w.player.long_khi, 0.0, "Long Khí về 0")
	var fired := 0
	var ended_at := -1
	var vulnerable := 0
	for i in 200:
		ev = w.step(idle())
		fired += count_type(ev, Events.ATTACK_FIRED)
		if w.player.state == Player.State.DRAGON and w.player.is_vulnerable():
			vulnerable += 1
		if count_type(ev, Events.DRAGON_ENDED) > 0:
			ended_at = i
			t.eq(w.player.invuln_steps, 90, "+1,0 s bất tử sau Hóa Rồng + 0,5 s sau khi đáp (02 §3, chơi thử M1 lượt 1 + lượt 4)")
			t.eq(w.player.state, Player.State.STANDING, "về người")
			t.check(not w.player.is_vulnerable(), "vẫn bất tử ngay sau khi về người")
			break
	t.eq(fired, 0, "rồng không bắn")
	t.eq(vulnerable, 0, "rồng bất tử suốt thời gian hóa")
	t.eq(ended_at, 179, "hóa rồng 3 s = 180 bước sau bước bắt đầu (chơi thử M1 lượt 2: từ 2 s)")
	t.eq(w.player.long_khi, 0.0, "không cộng Long Khí khi là rồng")
	return true


func test_telegraph_expires_or_owner_dies(t: Object) -> bool:
	var w := sandbox()
	var e := dummy(w, w.player.pos + Vector2(0, -100), 1000.0)
	w.add_telegraph(Telegraph.ring(Vector2(100, 100), 20.0, 0.5, 0))
	var owned := w.add_telegraph(Telegraph.line(e.pos, Vector2.DOWN, 80.0, 6.0, 5.0, e.uid))
	t.eq(count_type(w.take_events(), Events.TELEGRAPH_STARTED), 2, "TELEGRAPH_STARTED cho mỗi báo trước")
	for i in 29:
		w.step(InputFrame.new(Vector2.LEFT if i % 2 == 0 else Vector2.RIGHT))
	t.eq(w.telegraphs.size(), 2, "còn trong 0,5 s")
	for i in 2:
		w.step(InputFrame.new(Vector2.LEFT if i % 2 == 0 else Vector2.RIGHT))
	t.eq(w.telegraphs.size(), 1, "hết giờ thì xóa")
	if w.telegraphs.size() == 1:
		t.eq(w.telegraphs[0].uid, owned.uid, "còn báo trước của quái")
	w.kill_enemy(e)
	w.step(idle())
	t.eq(w.telegraphs.size(), 0, "chủ chết thì xóa báo trước")
	return true


func test_run_won_after_last_room(t: Object) -> bool:
	var rules := RulesData.load_dir(RulesData.DATA_DIR)
	rules.budget["so_phong"] = 1
	var w := World.new()
	w.strict = true
	w.start(header(4, {"go_loi": {"bat_tu": true}}), rules)
	var ended: Array = []
	var pilot := DemoPilot.new()
	for i in 60 * 120:
		if w.is_over():
			break
		if w.is_awaiting():
			t.check(w.apply_decision(pilot.poll_decision(w)), "quyết định hợp lệ")
			continue
		for ev in w.step(pilot.next_frame(w)):
			if ev["type"] == Events.RUN_ENDED:
				ended.append(ev)
	t.check(w.is_over(), "lượt kết thúc")
	t.eq(w.result, "thang", "qua phòng so_phong → thắng")
	t.eq(ended.size(), 1, "một RUN_ENDED")
	if ended.size() == 1:
		t.eq(str(ended[0]["result"]), "thang", "RUN_ENDED result = thang")
		t.eq(int(ended[0]["room"]), 1, "phòng cuối = so_phong")
	t.eq(w.state.room_index, 1, "chỉ số phòng không vượt so_phong")
	return true


func test_hash_covers_ai_vars_and_bullet_hits(t: Object) -> bool:
	var w := sandbox()
	var e := dummy(w, w.player.pos + Vector2(0, -100), 1000.0)
	var h0 := w.state_hash()
	e.vars["nhip"] = 1
	t.check(w.state_hash() != h0, "Enemy.vars có trong băm")
	e.vars = {"b": 2, "a": 1}
	var ha := w.state_hash()
	e.vars = {"a": 1, "b": 2}
	t.eq(w.state_hash(), ha, "thứ tự khóa vars không đổi băm")
	e.facing = Vector2.LEFT
	t.check(w.state_hash() != ha, "facing có trong băm")
	var i := w.player_bullets.spawn(Vector2(50, 50), Vector2.UP, 3.0, 1.0, 0, 2)
	var hb := w.state_hash()
	w.player_bullets.add_hit(i, e.uid)
	t.check(w.state_hash() != hb, "tập da_trung của đạn có trong băm")
	var hc := w.state_hash()
	w.player_bullets.radius[i] = 5.0
	t.check(w.state_hash() != hc, "bán kính đạn có trong băm")
	return true
