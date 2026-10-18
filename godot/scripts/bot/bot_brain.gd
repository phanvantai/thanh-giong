class_name BotBrain
extends RefCounted
## Bộ não bot tự chơi (docs/07 §9.3). Chỉ ĐỌC World (không sửa trạng thái, không dùng RNG của World) → bot không làm lệch
## mô phỏng; mọi thứ bot làm đi qua InputFrame (`think`) và RunDecision (`decide`), nên lượt bot chơi ghi/phát lại được.
## Ngẫu nhiên của bot (nhiễu hướng, chọn thẻ) dùng `rng` riêng, seed do người tạo truyền vào (BotInput suy từ seed lượt).
##
## Né đạn (mỗi lần `think`, 20 lần/giây do BotInput gọi):
##   - Thử 16 hướng + đứng yên. Với mỗi hướng, dự đoán quỹ đạo người chơi trong T giây (tầm nhìn trước của mức), lấy mẫu mỗi
##     `sample_s`, có va tường (Grid.move_circle).
##   - Mối nguy: đạn địch đã "thấy" (tuổi ≥ trễ phản xạ; dự đoán thẳng, dừng khi gặp ô chặn đạn), thân quái gây sát thương chạm
##     (dự đoán theo `vel`), vùng báo trước (Telegraph) trong khung giờ nó đánh xuống. Khoảng cách nhỏ nhất giữa hai đoạn chuyển động
##     tính kín (không lọt đạn nhanh giữa hai mẫu). Trong lúc bất tử thì mẫu không tính trúng.
##   - Điểm = −nguy hiểm − sát tường − bị chặn − gai − lệch khoảng 70–120 px với quái gần nhất + đường bắn + đứng yên (để bắn)
##     + giữ hướng + theo đường BFS (khi không có đường bắn tới mục tiêu). Chọn điểm cao nhất, cộng nhiễu ± của mức.
##   - Cắt bớt việc (lựa chọn giữ nguyên, trừ khác nhỏ do bộ đệm đường bắn theo ô `los_cache` nay được lấp theo thứ tự khác): mối nguy chia theo mẫu thời gian (chỉ giữ mối tới gần được đĩa người chơi đi tới trong khoảng
##     đó) và lọc theo hộp bao quỹ đạo từng hướng; một hướng thôi chấm khi −nguy hiểm + thưởng tối đa còn lại đã thua điểm tốt nhất.
##     Ngân sách: test_bot::test_bot_think_budget (60 đạn + 12 quái).
##   - Sạch phòng: theo BFS tới cửa. Hóa Rồng: Long Khí đầy và ≥ 3 quái trong 96 px (hoặc có trùm); khi là rồng thì lao vào quái.
## Quyết định (`decide`): thẻ theo `trong_so_bot` + thưởng cùng hành, máu < 50% thì lấy thẻ Hồi; Hồi sinh theo `profile.revive`;
## Miếu: hồi nếu máu < 50% còn lại Thần khí; Chợ: rời (M2 thêm mua); Hành Trang: thẻ 0.

var profile: BotProfiles
var rng: RandomNumberGenerator
var last_dir: Vector2 = Vector2.ZERO
var thinks: int = 0
## Điểm của từng ứng viên ở lần nghĩ gần nhất (16 hướng rồi đứng yên) — để gỡ lỗi / view vẽ.
var last_scores: PackedFloat32Array = PackedFloat32Array()
var last_choice: int = -1

var _dirs: Array[Vector2] = []
# Mối nguy dạng chất điểm chuyển động thẳng (đạn, thân quái): vị trí, vận tốc, bán kính gộp (hitbox người + vật), thời gian sống.
var _tp: PackedVector2Array = PackedVector2Array()
var _tv: PackedVector2Array = PackedVector2Array()
var _tr: PackedFloat32Array = PackedFloat32Array()
var _tl: PackedFloat32Array = PackedFloat32Array()
var _tn: int = 0
# Hộp bao quỹ đạo từng mối nguy trong tầm nhìn trước, nới thêm bán kính gộp + `safety_margin`: [minx, miny, maxx, maxy] × _tn.
var _tbox: PackedFloat32Array = PackedFloat32Array()
# 1 = hộp bao của mối nguy chạm hộp bao quỹ đạo của hướng đang chấm (chỉ những mối này mới có thể gây phạt cho hướng đó).
var _in_box: PackedByteArray = PackedByteArray()
# Theo từng mẫu k (khoảng [k·dt, (k+1)·dt]): mối nguy có thể tới gần đĩa người chơi đi tới được trong khoảng đó (mọi hướng).
# Chỉ số mối nguy của mẫu k nằm ở _k_idx[_k_off[k] .. _k_off[k + 1]).
var _k_idx: PackedInt32Array = PackedInt32Array()
var _k_off: PackedInt32Array = PackedInt32Array()
var _k_count: int = 1
var _k_dt: float = 0.1
# Vùng báo trước đã thấy: đối tượng + [bắt đầu, kết thúc] khung nguy hiểm (giây tính từ bây giờ) + trọng số.
var _tels: Array[Telegraph] = []
var _tel_win: PackedVector2Array = PackedVector2Array()
var _tel_w: PackedFloat32Array = PackedFloat32Array()


func _init(p_profile: BotProfiles = null, seed_v: int = 0) -> void:
	profile = p_profile if p_profile != null else BotProfiles.make()
	rng = RandomNumberGenerator.new()
	rng.seed = seed_v
	for i in profile.directions:
		_dirs.append(Vector2.RIGHT.rotated(TAU * float(i) / float(profile.directions)))
	last_scores.resize(_dirs.size() + 1)


# =====================================================================================================
# Điều khiển trong trận
# =====================================================================================================

## Một lần quyết định điều khiển. World phải đang chạy (không chờ quyết định).
func think(world: World) -> InputFrame:
	thinks += 1
	var p := world.player
	if p.state == Player.State.DEAD:
		last_dir = Vector2.ZERO
		return InputFrame.new()
	if p.state == Player.State.DRAGON:
		return InputFrame.new(_dragon_dir(world))
	var ult := _want_ultimate(world)
	if world.room.cleared:
		last_dir = Vector2.ZERO
		if world.grid.door_open and not world.grid.door_cells.is_empty():
			var goal: Vector2i = world.grid.door_cells[int(world.grid.door_cells.size() / 2.0)]
			return InputFrame.new(_noisy(_path_dir(world, goal)), ult)
		return InputFrame.new(Vector2.ZERO, ult)
	var dir := _choose_dir(world)
	last_dir = dir
	return InputFrame.new(_noisy(dir), ult)


func _choose_dir(world: World) -> Vector2:
	var p := world.player
	var g := world.grid
	var prof := profile
	_collect_threats(world)
	var target := world.select_target(p.pos)
	var nearest := _nearest_enemy(world, p.pos)
	var los_now := target != null and g.line_of_sight(p.pos, target.aim_point())
	var path_dir := Vector2.ZERO
	if target != null and not los_now:
		path_dir = _path_dir(world, Grid.cell_of(target.pos))
	# Đường tắt: không có mối nguy nào trong tầm, đang có đường bắn, không đứng trên gai → đứng bắn (đỡ chấm 17 hướng).
	if _tn == 0 and _tels.is_empty() and los_now and g.tile(Grid.cell_of(p.pos)) != Grid.SPIKE:
		last_choice = _dirs.size()
		return Vector2.ZERO
	var speed: float = p.stats.get("move_speed", 72.0)
	var hbw: float = p.stats.get("hb_wall", 5.0)
	var horizon := prof.lookahead_s
	var k_count := _k_count
	var dt := _k_dt
	var invuln_s := float(p.invuln_steps) * World.DT
	var hb: float = p.stats.get("hb_bullet", 4.0)
	var expected := speed * horizon
	# Không ô chặn đi nào trong tầm đi được → quỹ đạo thẳng, khỏi kiểm tường từng mẫu (phần lớn thời gian ở phòng thoáng).
	var open_area := not g.circle_blocked(p.pos, expected + hbw + 1.0, false)
	var los_cache := {}
	var start_cell := Grid.cell_of(p.pos)
	var aim := target.aim_point() if target != null else Vector2.ZERO
	var best := -INF
	var best_i := _dirs.size()
	var best_rank := 1 << 30
	var n_dirs := _dirs.size()
	# Thứ tự chấm: đứng yên trước (để có đường tắt đứng bắn), rồi hướng vừa đi (thường vẫn tốt → điểm tốt nhất sớm, cắt được nhiều
	# hướng sau), rồi các hướng còn lại. Hòa điểm thì xử như thứ tự gốc (đứng yên, hướng 0, 1, …) nên đổi thứ tự không đổi lựa chọn.
	var first := last_choice if last_dir != Vector2.ZERO and last_choice >= 0 and last_choice < n_dirs \
		and _dirs[last_choice] == last_dir else -1
	for oi in n_dirs + 1:
		var ci := n_dirs
		if oi > 0:
			ci = first if oi == 1 and first >= 0 else oi - 1
			if first >= 0 and oi > 1 and oi - 1 <= first:
				ci = oi - 2
		var rank := 0 if ci == n_dirs else ci + 1
		var d := Vector2.ZERO if ci == n_dirs else _dirs[ci]
		var step_v := d * (speed * dt)
		var pos := p.pos
		var danger := 0.0
		var on_spike := false
		# Lọc mối nguy theo hộp bao: quỹ đạo dự đoán (kể cả trượt tường ở `_walk`) luôn nằm trong hộp p.pos → p.pos + d·speed·T.
		var reach_v := d * expected
		_select_threats(minf(p.pos.x, p.pos.x + reach_v.x), minf(p.pos.y, p.pos.y + reach_v.y),
			maxf(p.pos.x, p.pos.x + reach_v.x), maxf(p.pos.y, p.pos.y + reach_v.y))
		# Chặn trên phần thưởng của hướng này (mọi khoản còn lại đều là phạt ≥ 0): khi −danger + bonus đã thua điểm tốt nhất
		# thì hướng này không thể được chọn → thôi chấm (chỉ bớt việc ở cảnh dày đạn).
		var bonus := INF
		if d != Vector2.ZERO:
			bonus = (prof.w_los if target != null else 0.0) + (prof.w_keep_dir if d == last_dir else 0.0) \
				+ (prof.w_path * maxf(0.0, d.dot(path_dir)) if path_dir != Vector2.ZERO else 0.0)
		var pruned := false
		for k in k_count:
			var t0 := float(k) * dt
			var t1 := t0 + dt
			var npos := pos
			if d != Vector2.ZERO:
				npos = pos + step_v if open_area else _walk(g, pos, step_v, hbw)
			if t1 > invuln_s:
				var tw := 1.0 - 0.4 * float(k) / float(k_count)
				danger += _segment_danger(k, pos, npos, t0, t1, hb) * tw
				if bonus - danger < best - 0.001:
					pruned = true
					break
			if d != Vector2.ZERO and not on_spike:
				var sc := Grid.cell_of(npos)
				on_spike = sc != start_cell and g.tile(sc) == Grid.SPIKE  # đi qua ô gai mới (ô đang đứng thì xét ở cuối)
			pos = npos
		if pruned:
			last_scores[ci] = bonus - danger  # đã cắt: chỉ là chặn trên của điểm thật (< điểm được chọn)
			continue
		if ci == n_dirs and danger <= 0.0 and los_now and g.tile(Grid.cell_of(pos)) != Grid.SPIKE:
			# Đứng yên an toàn suốt tầm nhìn trước và đang có đường bắn → đứng bắn, khỏi chấm 16 hướng.
			last_choice = n_dirs
			return Vector2.ZERO
		var score := -danger
		if d != Vector2.ZERO:
			var moved := pos.distance_to(p.pos)
			if moved < 0.5 * expected:
				score -= prof.w_stuck * (1.0 - moved / maxf(1.0, expected))
		if not open_area and _near_wall(g, pos, hbw + prof.wall_clearance):
			score -= prof.w_wall
		# Gai: phạt khi đi qua ô gai khác hoặc cuối tầm vẫn trên gai (đang đứng trên gai thì hướng nào ra khỏi gai kịp sẽ không bị phạt).
		# M1: `_path_dir` dùng BFS của Grid không né gai — cho đường đi tính gai là chi phí cao khi sơ đồ c1_* có gai.
		if on_spike or g.tile(Grid.cell_of(pos)) == Grid.SPIKE:
			score -= prof.w_spike
		if nearest != null:
			var nd := pos.distance_to(nearest.pos)
			if nd < prof.keep_min:
				score -= prof.w_close * (prof.keep_min - nd) / prof.keep_min
			elif nd > prof.keep_max:
				score -= prof.w_far * minf(1.0, (nd - prof.keep_max) / prof.keep_max)
		if target != null:
			var los_end := los_now
			if d != Vector2.ZERO:
				var cell := Grid.cell_of(pos)
				if los_cache.has(cell):
					los_end = los_cache[cell]
				else:
					los_end = g.line_of_sight(pos, aim)
					los_cache[cell] = los_end
			if los_end:
				score += prof.w_los
		if d == Vector2.ZERO:
			if target != null and los_now:
				score += prof.w_stand
				if p.state == Player.State.WINDUP:
					score += prof.w_windup
			elif target == null:
				score += prof.w_stand * 0.5  # quái đang hiện: đứng chờ
		else:
			if d == last_dir:
				score += prof.w_keep_dir
			if path_dir != Vector2.ZERO:
				score += prof.w_path * d.dot(path_dir)
		last_scores[ci] = score
		if score > best or (score == best and rank < best_rank):
			best = score
			best_i = ci
			best_rank = rank
	last_choice = best_i
	return Vector2.ZERO if best_i == n_dirs else _dirs[best_i]


## Một mẫu quỹ đạo gần đúng (rẻ hơn Grid.move_circle): đi thẳng nếu điểm trước mặt (mép hitbox) còn trống, không thì thử trượt
## theo từng trục, không được thì đứng lại. Chỉ để chấm điểm — chuyển động thật do World làm.
static func _walk(g: Grid, pos: Vector2, v: Vector2, r: float) -> Vector2:
	var n := pos + v
	if _free_at(g, n, v, r):
		return n
	var nx := pos + Vector2(v.x, 0.0)
	if absf(v.x) > 0.01 and _free_at(g, nx, Vector2(v.x, 0.0), r):
		return nx
	var ny := pos + Vector2(0.0, v.y)
	if absf(v.y) > 0.01 and _free_at(g, ny, Vector2(0.0, v.y), r):
		return ny
	return pos


static func _free_at(g: Grid, p: Vector2, v: Vector2, r: float) -> bool:
	var d := v.normalized()
	var side := d.orthogonal() * (r * 0.7)
	return not (g.blocks_walk(Grid.cell_of(p + d * r)) or g.blocks_walk(Grid.cell_of(p + d * (r * 0.7) + side))
		or g.blocks_walk(Grid.cell_of(p + d * (r * 0.7) - side)))


## Có ô chặn đi trong khoảng `r` theo 4 trục không (đứng sát tường thì ít đường né).
static func _near_wall(g: Grid, p: Vector2, r: float) -> bool:
	return g.blocks_walk(Grid.cell_of(p + Vector2(r, 0.0))) or g.blocks_walk(Grid.cell_of(p - Vector2(r, 0.0))) \
		or g.blocks_walk(Grid.cell_of(p + Vector2(0.0, r))) or g.blocks_walk(Grid.cell_of(p - Vector2(0.0, r)))


## Phạt nguy hiểm khi người chơi đi đoạn a→b trong [t0, t1] (giây tính từ bây giờ).
## `k`: chỉ số mẫu — chỉ xét mối nguy của mẫu đó (lọc theo đĩa đi tới được) có hộp bao chạm hướng đang chấm (`_in_box`).
func _segment_danger(k: int, a: Vector2, b: Vector2, t0: float, t1: float, hb: float) -> float:
	var prof := profile
	var margin := prof.safety_margin
	var w_hit := prof.w_hit
	var w_near := prof.w_near
	var danger := 0.0
	# Bản sao cục bộ (mảng Packed dùng chung dữ liệu, không chép) — đọc nhanh hơn biến thành viên trong vòng nóng.
	var tp := _tp
	var tv := _tv
	var tr := _tr
	var tl := _tl
	var idx := _k_idx
	var in_box := _in_box
	var ab := b - a
	for n in range(_k_off[k], _k_off[k + 1]):
		var i := idx[n]
		if in_box[i] == 0:
			continue
		var life := tl[i]
		if t0 >= life:
			continue
		var te := minf(t1, life)
		var c0 := tp[i] + tv[i] * t0
		var c1 := tp[i] + tv[i] * te
		var bb := b if te >= t1 else a.lerp(b, (te - t0) / maxf(0.0001, t1 - t0))
		# = _seg_min_dist(a, bb, c0, c1), viết thẳng ở đây cho đỡ gọi hàm.
		var r0 := a - c0
		var dr := ((ab if te >= t1 else bb - a)) - (c1 - c0)
		var dd := dr.length_squared()
		var s := 0.0
		if dd > 0.000001:
			s = clampf(-r0.dot(dr) / dd, 0.0, 1.0)
		var clr := (r0 + dr * s).length() - tr[i]
		if clr < 0.0:
			danger += w_hit
		elif clr < margin:
			var q := 1.0 - clr / margin
			danger += w_near * q * q
	for j in _tels.size():
		var win := _tel_win[j]
		if t1 < win.x or t0 > win.y:
			continue
		var clr := _telegraph_clearance(_tels[j], b, hb)
		if clr < 0.0:
			danger += prof.w_hit * _tel_w[j]
		elif clr < margin:
			var q := 1.0 - clr / margin
			danger += prof.w_near * q * q * _tel_w[j]
	return danger


## Gom mối nguy trong tầm của lần nghĩ này.
func _collect_threats(world: World) -> void:
	var p := world.player
	var prof := profile
	var g := world.grid
	var horizon := prof.lookahead_s
	var speed: float = p.stats.get("move_speed", 72.0)
	var hb: float = p.stats.get("hb_bullet", 4.0)
	_tn = 0
	_tp.resize(0)
	_tv.resize(0)
	_tr.resize(0)
	_tl.resize(0)
	_tbox.resize(0)
	var eb := world.enemy_bullets
	for i in eb.count:
		if not prof.foresee and eb.age[i] < prof.reaction_s:
			continue  # chưa kịp thấy (trễ phản xạ)
		var bp := eb.pos[i]
		var bv := eb.vel[i]
		var rr := hb + eb.radius[i]
		# Lọc chặt: đường bay của viên trong T giây có tới gần vùng người chơi đi tới được không.
		var reach := speed * horizon + rr + prof.safety_margin + 2.0
		var q := Geometry2D.get_closest_point_to_segment(p.pos, bp, bp + bv * horizon)
		if q.distance_squared_to(p.pos) > reach * reach:
			continue
		_push_threat(bp, bv, rr, _bullet_life(g, bp, bv, horizon))
	for e in world.enemies:
		if not e.is_active() or not e.contact_enabled or e.contact_damage <= 0.0:
			continue
		var rr := hb + e.radius
		var reach := (e.vel.length() + speed) * horizon + rr + prof.safety_margin + 4.0
		if e.pos.distance_squared_to(p.pos) > reach * reach:
			continue
		_push_threat(e.pos, e.vel, rr, INF)
	_bucket_threats(p.pos, speed)
	_tels.clear()
	_tel_win.resize(0)
	_tel_w.resize(0)
	for t in world.telegraphs:
		var elapsed := t.time_total - t.time_left
		if not prof.foresee and elapsed < prof.reaction_s:
			continue
		var start := t.time_left - 0.05
		if start > horizon:
			continue
		var linger := prof.telegraph_linger_s
		if t.soft and t.kind == Telegraph.LINE:
			linger = maxf(linger, t.length / 110.0)  # đạn bay dọc vạch ngắm sau khi hết giờ ngắm
		_tels.append(t)
		_tel_win.append(Vector2(start, t.time_left + linger))
		_tel_w.append(prof.w_telegraph_soft if t.soft else prof.w_telegraph)


func _push_threat(pos: Vector2, vel: Vector2, r: float, life: float) -> void:
	_tp.append(pos)
	_tv.append(vel)
	_tr.append(r)
	_tl.append(life)
	var e := pos + vel * minf(life, profile.lookahead_s)
	var m := r + profile.safety_margin + 0.5
	_tbox.append(minf(pos.x, e.x) - m)
	_tbox.append(minf(pos.y, e.y) - m)
	_tbox.append(maxf(pos.x, e.x) + m)
	_tbox.append(maxf(pos.y, e.y) + m)
	_tn += 1


## Đánh dấu `_in_box` các mối nguy có hộp bao chạm hộp [x0, x1] × [y0, y1] (quỹ đạo của người chơi theo một hướng).
func _select_threats(x0: float, y0: float, x1: float, y1: float) -> void:
	var b := _tbox
	for i in _tn:
		var j := i * 4
		_in_box[i] = 1 if b[j] <= x1 and b[j + 2] >= x0 and b[j + 1] <= y1 and b[j + 3] >= y0 else 0


## Chia mối nguy theo mẫu thời gian: mẫu k giữ mối nguy mà đoạn bay trong [t0, t1] tới gần vị trí hiện tại của người chơi trong
## tầm speed·t1 + bán kính gộp + lề (người chơi không đi xa hơn thế) — lọc bảo thủ, không đổi điểm chấm.
func _bucket_threats(origin: Vector2, speed: float) -> void:
	var prof := profile
	_k_count = maxi(1, ceili(prof.lookahead_s / prof.sample_s - 0.001))
	_k_dt = prof.lookahead_s / float(_k_count)
	_k_idx.resize(0)
	_k_off.resize(_k_count + 1)
	_k_off[0] = 0
	_in_box.resize(_tn)
	for k in _k_count:
		var t0 := float(k) * _k_dt
		var t1 := t0 + _k_dt
		for i in _tn:
			var life := _tl[i]
			if t0 >= life:
				continue
			var c0 := _tp[i] + _tv[i] * t0
			var c1 := _tp[i] + _tv[i] * minf(t1, life)
			var lim := speed * t1 + _tr[i] + prof.safety_margin + 1.0
			if Geometry2D.get_closest_point_to_segment(origin, c0, c1).distance_squared_to(origin) <= lim * lim:
				_k_idx.append(i)
		_k_off[k + 1] = _k_idx.size()


## Thời gian (giây) tới khi đạn bay vào ô chặn đạn (INF nếu không trong tầm nhìn trước).
static func _bullet_life(g: Grid, pos: Vector2, vel: Vector2, horizon: float) -> float:
	var spd := vel.length()
	if spd < 0.001 or g.line_of_sight(pos, pos + vel * horizon):
		return INF
	var dt := 4.0 / spd  # mỗi 4 px
	var t := dt
	while t <= horizon + dt:
		if g.blocks_bullet(Grid.cell_of(pos + vel * t)):
			return t
		t += dt
	return INF


## Khoảng cách nhỏ nhất giữa hai điểm cùng chuyển động thẳng đều: a0→a1 và c0→c1 trong cùng khoảng thời gian.
static func _seg_min_dist(a0: Vector2, a1: Vector2, c0: Vector2, c1: Vector2) -> float:
	var r0 := a0 - c0
	var dr := (a1 - a0) - (c1 - c0)
	var dd := dr.length_squared()
	var s := 0.0
	if dd > 0.000001:
		s = clampf(-r0.dot(dr) / dd, 0.0, 1.0)
	return (r0 + dr * s).length()


## Khoảng hở từ điểm p (hitbox hb) tới vùng báo trước; âm = đang ở trong vùng.
static func _telegraph_clearance(t: Telegraph, p: Vector2, hb: float) -> float:
	match t.kind:
		Telegraph.RING:
			return p.distance_to(t.pos) - (t.radius + hb)
		Telegraph.LINE:
			var a := t.pos
			var b := t.pos + t.dir * t.length
			var q := Geometry2D.get_closest_point_to_segment(p, a, b)
			return p.distance_to(q) - (t.width * 0.5 + hb)
		Telegraph.FAN:
			var local := p - t.pos
			var dist := local.length()
			var ang := absf(t.dir.angle_to(local)) if dist > 0.001 else 0.0
			if dist <= t.length + hb and ang <= t.angle:
				return -1.0
			return maxf(dist - t.length - hb, (ang - t.angle) * dist - hb)
		Telegraph.BAND:
			var rel := p - t.pos
			var u := absf(rel.dot(t.dir)) - t.length * 0.5 - hb
			var v := absf(rel.dot(t.dir.orthogonal())) - t.width * 0.5 - hb
			if u < 0.0 and v < 0.0:
				return maxf(u, v)
			return Vector2(maxf(u, 0.0), maxf(v, 0.0)).length()
	return INF


func _nearest_enemy(world: World, from: Vector2) -> Enemy:
	var best: Enemy = null
	var best_d := INF
	for e in world.enemies:
		if not e.alive:
			continue
		var d := from.distance_squared_to(e.pos)
		if d < best_d:
			best_d = d
			best = e
	return best


## Hướng đi theo BFS từ ô người chơi tới ô `goal` (hướng tới tâm ô kế trên đường).
func _path_dir(world: World, goal: Vector2i) -> Vector2:
	var g := world.grid
	var pos := world.player.pos
	var path := g.find_path(Grid.cell_of(pos), goal)
	var target := Grid.cell_center(goal)
	if path.size() >= 3:
		# Nhìn xa hai ô nếu thẳng đường được, đỡ đi zíc zắc theo tâm ô.
		var far := Grid.cell_center(path[2])
		target = far if g.line_of_sight(pos, far) and not g.circle_blocked(pos.lerp(far, 0.5), 5.0) else Grid.cell_center(path[1])
	elif path.size() == 2:
		target = Grid.cell_center(path[1])
	var d := target - pos
	if d.length() < 0.5:
		return Vector2.UP
	return d.normalized()


func _noisy(d: Vector2) -> Vector2:
	if d == Vector2.ZERO or profile.noise_deg <= 0.0:
		return d
	return d.rotated(deg_to_rad(rng.randf_range(-profile.noise_deg, profile.noise_deg)))


func _want_ultimate(world: World) -> bool:
	var p := world.player
	if p.long_khi < float(p.stats.get("lk_max", 100.0)):
		return false
	var near := 0
	var r2 := profile.dragon_radius * profile.dragon_radius
	for e in world.enemies:
		if not e.is_active():
			continue
		if e.boss:
			return true
		if e.pos.distance_squared_to(p.pos) <= r2:
			near += 1
	return near >= profile.dragon_min_enemies


## Đang là rồng (bất tử): lao về trọng tâm quái đang hiện.
func _dragon_dir(world: World) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for e in world.enemies:
		if e.is_active():
			sum += e.pos
			n += 1
	if n == 0:
		return Vector2.ZERO
	var d := sum / float(n) - world.player.pos
	return d.normalized() if d.length() > 4.0 else Vector2.ZERO


# =====================================================================================================
# Quyết định ngoài trận (RunDecision)
# =====================================================================================================

## Quyết định cho trạng thái chờ hiện tại của World; null nếu không có gì để quyết.
func decide(world: World) -> RunDecision:
	var s := world.step_index
	match world.awaiting_kind:
		RunDecision.CARD:
			var opts: PackedStringArray = world.awaiting_options
			if _should_reroll(world, opts):
				return RunDecision.new(s, RunDecision.REROLL, "free")
			return RunDecision.new(s, RunDecision.CARD, choose_card(world, opts))
		RunDecision.REVIVE:
			var opts: Variant = world.awaiting_options
			var v := profile.revive
			if not (opts is PackedStringArray and (opts as PackedStringArray).has(v)):
				v = "no"
			return RunDecision.new(s, RunDecision.REVIVE, v)
		RunDecision.SHRINE:
			return RunDecision.new(s, RunDecision.SHRINE, "heal" if _hp_ratio(world) < profile.heal_below else "relic")
		RunDecision.MARKET:
			return RunDecision.new(s, RunDecision.MARKET, "leave")  # M2: mua hồi máu nếu máu < 50%, còn lại mua kỹ năng
		RunDecision.START_BONUS:
			return RunDecision.new(s, RunDecision.START_BONUS, 0)
	return null


## Chỉ số thẻ bot chọn: máu < 50% và có thẻ Hồi → Hồi; không thì rút theo `trong_so_bot` × (1 + thưởng mỗi kỹ năng cùng hành đã có).
func choose_card(world: World, opts: PackedStringArray) -> int:
	if opts.is_empty():
		return 0
	var low := _hp_ratio(world) < profile.heal_below
	var heal_i := opts.find(Skills.HEAL_CARD)
	if low and heal_i >= 0:
		return heal_i
	var owned_hanh := {}
	for id: String in world.skills.stacks:
		var row: Dictionary = world.rules.skills.get(id, {})
		var h := str(row.get("hanh", ""))
		owned_hanh[h] = int(owned_hanh.get(h, 0)) + int(world.skills.stacks[id])
	var weights := PackedFloat32Array()
	var total := 0.0
	for id in opts:
		var w := 0.0
		if id != Skills.HEAL_CARD:
			var row: Dictionary = world.rules.skills.get(id, {})
			w = maxf(0.0, float(row.get("trong_so_bot", row.get("trong_so", 10))))
			w *= 1.0 + profile.synergy_bonus * float(owned_hanh.get(str(row.get("hanh", "")), 0))
		weights.append(w)
		total += w
	if total <= 0.0:
		return heal_i if heal_i >= 0 else 0
	var roll := rng.randf() * total
	var acc := 0.0
	for i in weights.size():
		acc += weights[i]
		if roll < acc:
			return i
	return weights.size() - 1


## Đổi thẻ miễn phí khi cả ba ô chỉ là thẻ Hồi mà máu còn nhiều (M1: thêm luật đổi theo điểm thẻ).
func _should_reroll(world: World, opts: PackedStringArray) -> bool:
	if world.state.rerolls_free <= 0:
		return false
	if world.state.rerolls_used >= int(RulesData.num(world.rules.player, "doi_the/toi_da", 4.0)):
		return false
	if _hp_ratio(world) < profile.heal_below:
		return false
	for id in opts:
		if id != Skills.HEAL_CARD:
			return false
	return true


func _hp_ratio(world: World) -> float:
	return float(world.player.hp) / float(maxi(1, world.player.hp_max))
