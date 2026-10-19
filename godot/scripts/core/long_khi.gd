class_name LongKhi
extends RefCounted
## Long Khí và Hóa Rồng (docs/02 §3, §2.3, §11, §14). Hàm tĩnh trên `World` + `Player` (trạng thái nằm ở Player để vào băm).
##
## Tích: +3/s khi đang tự đánh và còn quái sống (Player), +2 mỗi "Né!" (World._near_miss), +4 mỗi Tinh Anh bị hạ (World.kill_enemy);
## mọi nguồn × `stats.lk_mult` (= 1 + Σ%nhanh, kỹ năng/Thần khí sửa qua SkillEffects.modify_stats). **Không tích khi đang Hóa Rồng**
## (02 §14: Long Khí về 0 khi kích hoạt, cộng lại từ 0 sau khi kết thúc). Vào phòng trùm phụ/trùm: Long Khí = max(hiện tại, 50).
##
## Tiêu (Hóa Rồng, chỉ khi đầy): rồng nước 4 đốt (Chain), 170 px/s lái bằng cần; không chạm cần thì tự lao về chỗ đông quái nhất
## (tính lại mỗi 0,3 s); trượt dọc tường, không xuyên tường. Rồng **bay trên nước sâu `~` và cọc `|`** (kiểu đi "bay" của Grid —
## chỉ tường, vò, sò, trống... chặn), nên tới được trùm nằm giữa hồ (Thuồng Luồng, c1_phu); hết rồng mà đang trên ô đi bộ không được
## (nước sâu) thì Long Quân đáp xuống ô đi được gần nhất (`land_player`, không chọn cửa / gai nếu còn ô khác). Phòng có trùm: chỗ đáp còn phải cách
## mép nước sâu và mọi mảnh trùm ≥ `long_khi.dap_cach_trum` (48 px) — kéo về ô đi được gần nhất thỏa điều đó (chơi thử M1 lượt 2: hết rồng
## đáp sát mỏm đá bờ hồ, Thuồng Luồng trồi đè lên người). Chạm quái: 150% ATK mỗi 0,25 s mỗi quái (bán kính đốt 14 px);
## kết thúc: sóng nước bán kính 40 px, 300% ATK. Không nhân W, không chí mạng (`ATK × hệ_số × M × V`). Bất tử; xóa đạn địch trong
## 16 px quanh đầu; +1,0 s bất tử sau khi kết thúc (`long_khi.bat_tu_sau_hoa_rong`). Không tự đánh bằng vũ khí; hộ vệ (SkillEffects.tick) vẫn chạy.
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
	p.pos = world.grid.move_circle(p.pos, p.vel * World.DT, s.get("hb_wall", 5.0), true)
	if p.vel.length_squared() > 0.0001:
		p.facing = p.vel.normalized()
	if p.dragon_chain == null:
		p.dragon_chain = Chain.make(int(s.get("dragon_segments", 4)), p.pos, -p.facing, float(s.get("dragon_gap", 10.0)),
			float(s.get("dragon_radius", 14.0)))
	p.dragon_chain.move_head(p.pos)
	world.props.on_dragon(world, p.dragon_chain)   # lưới chài bị rồng xé (THIET_KE_MAN §3.4)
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
	var head := p.pos
	var landed := land_player(world, p)
	p.stand_steps = 0
	p.vel = Vector2.ZERO   # bỏ đà rồng (170 px/s): không trượt thêm / chạy vượt tốc chạy sau khi hóa xong
	p.dragon_steps = 0
	p.dragon_chain = null
	p.dragon_hits = {}
	p.dragon_has_goal = false
	p.invuln_steps = maxi(p.invuln_steps, int(s.get("dragon_invuln_steps", 24)))
	world.push_event(Events.DRAGON_ENDED, {"pos": p.pos, "wave": wave, "head": head, "landed": landed})


## Hết rồng: chỗ đáp của Long Quân. Hai điều kiện:
##   (1) đứng được (không nước sâu / cọc / vật chặn);
##   (2) phòng có trùm (`world.boss_uid`): cách mép ô nước sâu `~` và mọi mảnh trùm đang hiện (trừ bán kính mảnh) ≥ `dragon_land_clear`
##       (48 px, `long_khi.dap_cach_trum`) — Thuồng Luồng bơi vòng mép hồ, trồi ở mép, quét đuôi từ mép.
## Thỏa cả hai thì giữ nguyên. Không thì đặt vào tâm ô đi được gần nhất thỏa (2) (không cửa, gai chỉ khi không còn ô nào trong 64 px);
## không ô nào thỏa (2) thì ô thoáng nhất. Trả true khi đã dời. Hàm thuần của lưới + vị trí trùm (tất định).
static func land_player(world: World, p: Player) -> bool:
	var g := world.grid
	var r := float(p.stats.get("hb_wall", 5.0))
	var need := float(p.stats.get("dragon_land_clear", 48.0))
	var hz := _landing_hazards(world)
	var stand := not g.circle_blocked(p.pos, r, false)
	if stand and (hz.is_empty() or _clearance(hz, p.pos) >= need):
		return false
	var best := Vector2.INF
	var best_d := INF
	var best_tier := 2
	var best_clear := -INF
	for cy in Grid.H:
		for cx in Grid.W:
			var c := Vector2i(cx, cy)
			var t := g.tile(c)
			if t == Grid.DOOR or g.blocks_walk(c, false):
				continue
			var q := Grid.cell_center(c)
			if g.circle_blocked(q, r, false):
				continue
			var d := q.distance_squared_to(p.pos)
			if t == Grid.SPIKE:
				d += 64.0 * 64.0   # gai: chỉ chọn khi không còn ô nào trong 64 px
			var tier := 0
			var cl := INF
			if not hz.is_empty():
				cl = _clearance(hz, q)
				tier = 0 if cl >= need else 1
			# Bậc 0 (đủ xa trùm/mép nước): gần nhất. Bậc 1 (không còn ô nào đủ xa): thoáng nhất, hòa thì gần nhất.
			var better := false
			if tier != best_tier:
				better = tier < best_tier
			elif tier == 0:
				better = d < best_d
			else:
				better = cl > best_clear + 0.001 or (absf(cl - best_clear) <= 0.001 and d < best_d)
			if better:
				best_tier = tier
				best_d = d
				best_clear = cl
				best = q
	if not best.is_finite():
		return false
	p.pos = best
	return true


## Vật nguy cho chỗ đáp (chỉ phòng có trùm): mỗi phần tử Vector4 — ô nước sâu (x, y, -1, 0) = góc trên trái ô; mảnh trùm (x, y, r, 1).
static func _landing_hazards(world: World) -> Array[Vector4]:
	var out: Array[Vector4] = []
	if world.boss_uid == 0:
		return out
	var boss := world.find_enemy(world.boss_uid)
	if boss == null or boss.hp <= 0.0:
		return out
	var g := world.grid
	for cy in Grid.H:
		for cx in Grid.W:
			if g.tile(Vector2i(cx, cy)) == Grid.DEEP:
				out.append(Vector4(cx * Grid.TILE, cy * Grid.TILE, -1.0, 0.0))
	var ch := boss.chain
	if ch != null and ch.size() > 0:
		for i in ch.size():
			out.append(Vector4(ch.pos[i].x, ch.pos[i].y, ch.radius[i], 1.0))
	else:
		out.append(Vector4(boss.pos.x, boss.pos.y, boss.radius, 1.0))
	return out


## Khoảng cách nhỏ nhất từ `q` tới vật nguy (mép ô nước sâu; mép mảnh trùm).
static func _clearance(hz: Array[Vector4], q: Vector2) -> float:
	var best := INF
	for h in hz:
		var d: float
		if h.w == 0.0:
			var dx := maxf(maxf(h.x - q.x, q.x - (h.x + Grid.TILE)), 0.0)
			var dy := maxf(maxf(h.y - q.y, q.y - (h.y + Grid.TILE)), 0.0)
			d = sqrt(dx * dx + dy * dy)
		else:
			d = Vector2(h.x, h.y).distance_to(q) - h.z
		best = minf(best, d)
	return best


## Chỗ đông quái nhất: điểm lao tới của quái có nhiều quái khác trong `radius` nhất (hòa: gần `from` nhất). Không có → Vector2.INF.
## Trùm ghép mảnh: lao tới mảnh chính (đầu, V ×1) nếu đang bật hitbox, không thì mảnh đang bật gần rồng nhất (đầu Thuồng Luồng đang
## lặn mà đốt còn nổi trên `~`).
static func densest_point(world: World, from: Vector2, radius: float) -> Vector2:
	var pts: Array[Vector2] = []
	for e in world.enemies:
		if e.is_targetable():
			pts.append(_rush_point(e, from))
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


static func _rush_point(e: Enemy, from: Vector2) -> Vector2:
	var ch := e.chain
	if ch == null or ch.size() == 0:
		return e.pos
	var best := ch.pos[ch.main_index]
	if ch.enabled[ch.main_index] != 0:
		return best
	var best_d := INF
	for i in ch.size():
		if ch.enabled[i] == 0:
			continue
		var d := from.distance_squared_to(ch.pos[i])
		if d < best_d:
			best_d = d
			best = ch.pos[i]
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
