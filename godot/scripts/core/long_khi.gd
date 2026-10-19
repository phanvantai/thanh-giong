class_name LongKhi
extends RefCounted
## Long Khí và Hóa Rồng (docs/02 §3, §2.3, §11, §14). Hàm tĩnh trên `World` + `Player` (trạng thái nằm ở Player để vào băm).
##
## Tích: +3/s khi đang tự đánh và còn quái sống (Player), +2 mỗi "Né!" (World._near_miss), +4 mỗi Tinh Anh bị hạ (World.kill_enemy);
## mọi nguồn × `stats.lk_mult` (= 1 + Σ%nhanh, kỹ năng/Thần khí sửa qua SkillEffects.modify_stats). **Không tích khi đang Hóa Rồng**
## (02 §14: Long Khí về 0 khi kích hoạt, cộng lại từ 0 sau khi kết thúc). Vào phòng trùm phụ/trùm: Long Khí = max(hiện tại, 50).
##
## Tiêu (Hóa Rồng, chỉ khi đầy): rồng nước 4 đốt (Chain), 170 px/s lái bằng cần; không chạm cần thì tự lao về chỗ đông quái nhất
## (tính lại mỗi 0,3 s); trượt dọc tường, không xuyên tường. Chạm quái: 150% ATK mỗi 0,25 s mỗi quái (bán kính đốt 14 px);
## kết thúc: sóng nước bán kính 40 px, 300% ATK. Không nhân W, không chí mạng (`ATK × hệ_số × M × V`). Bất tử; xóa đạn địch trong
## 16 px quanh đầu; +0,4 s bất tử sau khi kết thúc. Không tự đánh bằng vũ khí; hộ vệ (SkillEffects.tick) vẫn chạy.
## "Hóa Rồng tự động" (`cai_dat_luat.hoa_rong_tu_dong`): tự kích hoạt khi đầy và có ≥ 3 quái trong 96 px hoặc đang đánh trùm.
## Số liệu: `nguoi_choi.json › long_khi {...}` (đệm vào `player.stats` ở World._recompute_stats — kỹ năng/meta sửa được).

const SRC_DRAGON := "hoa_rong"
const SRC_WAVE := "song_rong"


static func is_full(p: Player) -> bool:
	return p.long_khi >= float(p.stats.get("lk_max", 100.0)) - 0.0001


## Vào phòng trùm phụ / trùm (RoomRunner gọi khi đã hiện trùm thật).
static func on_boss_room(world: World) -> void:
	var p := world.player
	var floor_v := world.rules.p("long_khi/vao_trum_toi_thieu", 50.0)
	if p.long_khi < floor_v:
		p.long_khi = minf(floor_v, float(p.stats.get("lk_max", 100.0)))


## Cài đặt "Hóa Rồng tự động": nên kích hoạt ở bước này không.
static func wants_auto(world: World) -> bool:
	if not bool(world.state.rule_settings.get("hoa_rong_tu_dong", false)):
		return false
	var p := world.player
	if p.state == Player.State.DRAGON or p.state == Player.State.DEAD or not is_full(p):
		return false
	var r: float = p.stats.get("dragon_auto_radius", 96.0)
	var need := int(p.stats.get("dragon_auto_count", 3))
	var n := 0
	for e in world.enemies:
		if not e.is_active():
			continue
		if e.boss:
			return true
		if e.pos.distance_squared_to(p.pos) <= r * r:
			n += 1
	return n >= need


## Kích hoạt (đã kiểm đầy). Long Khí về 0.
static func start_dragon(world: World, p: Player) -> void:
	var s := p.stats
	p.long_khi = 0.0
	p.state = Player.State.DRAGON
	p.windup_steps = 0
	p.dragon_steps = int(s["dragon_steps"])
	p.dragon_hits = {}
	p.dragon_retarget = 0
	p.dragon_has_goal = false
	p.dragon_goal = p.pos
	p.dragon_chain = Chain.make(int(s.get("dragon_segments", 4)), p.pos, -p.facing, float(s.get("dragon_gap", 10.0)),
		float(s.get("dragon_radius", 14.0)))
	for i in p.dragon_chain.size():
		p.dragon_chain.role[i] = "rong"
	world.push_event(Events.DRAGON_STARTED, {"pos": p.pos, "seconds": float(p.dragon_steps) * World.DT})


## Một bước Hóa Rồng (Player.tick gọi thay cho đi + tự đánh).
static func tick_dragon(world: World, p: Player, move: Vector2) -> void:
	var s := p.stats
	var speed: float = s["dragon_speed"]
	if move != Vector2.ZERO:
		p.vel = move * speed
		p.dragon_has_goal = false
		p.dragon_retarget = 0
	else:
		if p.dragon_retarget <= 0:
			p.dragon_retarget = maxi(1, World.steps(float(s.get("dragon_retarget", 0.3))))
			var g := densest_point(world, p.pos, float(s.get("dragon_cluster_radius", 48.0)))
			p.dragon_has_goal = g.is_finite()
			if p.dragon_has_goal:
				p.dragon_goal = g
		p.dragon_retarget -= 1
		p.vel = Vector2.ZERO
		if p.dragon_has_goal:
			var d := p.dragon_goal - p.pos
			var dl := d.length()
			if dl > 1.0:
				p.vel = d / dl * minf(speed, dl / World.DT)
	p.pos = world.grid.move_circle(p.pos, p.vel * World.DT, s.get("hb_wall", 5.0), false)
	if p.vel.length_squared() > 0.0001:
		p.facing = p.vel.normalized()
	if p.dragon_chain == null:
		p.dragon_chain = Chain.make(int(s.get("dragon_segments", 4)), p.pos, -p.facing, float(s.get("dragon_gap", 10.0)),
			float(s.get("dragon_radius", 14.0)))
	p.dragon_chain.move_head(p.pos)
	_clear_bullets(world, p.pos, float(s.get("dragon_clear_radius", 16.0)))
	_hit_enemies(world, p)
	p.dragon_steps -= 1
	if p.dragon_steps <= 0:
		end_dragon(world, p, true)


## Kết thúc: `wave = true` thì nổ sóng nước (hết giờ); false khi bị cắt ngang (chuyển phòng).
static func end_dragon(world: World, p: Player, wave: bool) -> void:
	var s := p.stats
	if wave:
		var r := float(s.get("dragon_wave_radius", 40.0))
		world.push_event(Events.DRAGON_WAVE, {"pos": p.pos, "radius": r})
		var coef := float(s.get("dragon_wave_coef", 3.0))
		for e in world.enemies:
			if not e.is_targetable():
				continue
			var part := e.overlap(p.pos, r)
			if part >= 0:
				world.damage_enemy_other(e, coef, false, SRC_WAVE, e.part_pos(part), part)
	p.state = Player.State.STANDING
	p.stand_steps = 0
	p.vel = Vector2.ZERO   # bỏ đà rồng (170 px/s): không trượt thêm / chạy vượt tốc chạy sau khi hóa xong
	p.dragon_steps = 0
	p.dragon_chain = null
	p.dragon_hits = {}
	p.dragon_has_goal = false
	p.invuln_steps = maxi(p.invuln_steps, int(s.get("dragon_invuln_steps", 24)))
	world.push_event(Events.DRAGON_ENDED, {"pos": p.pos, "wave": wave})


## Chỗ đông quái nhất: điểm ngắm của quái có nhiều quái khác trong `radius` nhất (hòa: gần `from` nhất). Không có → Vector2.INF.
static func densest_point(world: World, from: Vector2, radius: float) -> Vector2:
	var pts: Array[Vector2] = []
	for e in world.enemies:
		if e.is_targetable():
			pts.append(e.aim_point())
	if pts.is_empty():
		return Vector2.INF
	var r2 := radius * radius
	var best := Vector2.INF
	var best_n := -1
	var best_d := INF
	for a in pts:
		var n := 0
		for b in pts:
			if a.distance_squared_to(b) <= r2:
				n += 1
		var d := a.distance_squared_to(from)
		if n > best_n or (n == best_n and d < best_d):
			best_n = n
			best_d = d
			best = a
	return best


static func _clear_bullets(world: World, head: Vector2, r: float) -> void:
	var eb := world.enemy_bullets
	var n := 0
	var i := eb.count - 1
	while i >= 0:
		var rr := r + eb.radius[i]
		if eb.pos[i].distance_squared_to(head) <= rr * rr:
			eb.remove_at(i)
			n += 1
		i -= 1
	if n > 0:
		world.push_event(Events.BULLETS_CLEARED, {"side": "enemy", "count": n, "reason": SRC_DRAGON})


## Chạm quái: mỗi quái (một trùm = một mục tiêu) nhận 150% ATK mỗi 0,25 s; hệ số V theo mảnh chạm đầu tiên (đầu rồng trước).
static func _hit_enemies(world: World, p: Player) -> void:
	var hits := p.dragon_hits
	for uid: int in hits.keys():
		var left := int(hits[uid]) - 1
		if left <= 0:
			hits.erase(uid)
		else:
			hits[uid] = left
	var ch := p.dragon_chain
	var coef := float(p.stats.get("dragon_coef", 1.5))
	var every := maxi(1, int(p.stats.get("dragon_tick_steps", 15)))
	for e in world.enemies:
		if not e.is_targetable() or hits.has(e.uid):
			continue
		var part := -1
		var at := Vector2.ZERO
		for j in ch.size():
			var k := e.overlap(ch.pos[j], ch.radius[j])
			if k >= 0:
				part = k
				at = ch.pos[j]
				break
		if part < 0:
			continue
		hits[e.uid] = every
		world.damage_enemy_other(e, coef, false, SRC_DRAGON, at, part)
