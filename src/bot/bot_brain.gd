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
##   - Gom quái (M1): phạt vị trí bị quái kẹp hai bên (`w_surround`) → bot giữ quái về một phía (dễ né, đạn xuyên trúng nhiều con).
##   - Báo trước: vòng/vạch/quạt/dải trong khung giờ đánh xuống (+ vạch húc còn nguy hiểm tới hết đường húc); mức `foresee` đọc thêm
##     `forecast` của AI (đạn sắp bắn, không cần báo trước).
##   - Vật tương tác (19/10, THIET_KE_MAN §3.4, `world.props` / `select_aim` của A): đứng chỗ bắn được vò dầu "chín" (≥ 2 quái trong tầm nổ)
##     ngoài tầm nổ; chưa chín thì dụ quái đi bộ vòng qua vò; không đứng yên khi tự ngắm sắp phí vò dầu chưa chín; tránh tầm nổ vò còn nguyên;
##     lưới / nước nông làm chậm quỹ đạo dự đoán. Vòng đỏ vò dầu đang cháy là Telegraph — né như báo trước.
##   - Sạch phòng: theo BFS tới cửa / bàn thờ. Hóa Rồng: Long Khí đầy và ≥ 3 quái trong 96 px (hoặc có trùm); khi là rồng thì thả cần
##     (lõi tự lao về chỗ đông quái nhất).
## Quyết định (`decide`): thẻ theo `card_value` (trong_so_bot × cùng hành × cộng hưởng × "→ Song Kỹ"; thẻ Song Kỹ trong_so_bot riêng),
## máu < 50% thì lấy thẻ Hồi; đổi thẻ khi cả ba kém; Hồi sinh theo `profile.revive`; Miếu: hồi nếu máu < 50% hoặc Miếu hết Thần khí, còn lại
## Thần khí; Chợ (`market_choice`): máu < 50% mua hồi máu, rồi Thần khí (Chợ Lớn) → kỹ năng Quý → hồi máu (< 70%) → đổi thẻ, hết thì rời;
## Hành Trang: thẻ tốt nhất theo `choose_card`.
## M2 — Ngư Tinh pha 3 (cơ chế ở AI trùm của B, `_iron_ai`): lò rèn đang lửa mà chưa mang sắt nung → đi lấy (`_iron_dir`, `w_iron`);
## đang mang → ngắm đầu; miệng đang / sắp há (`weak_open`, đòn C/C2) mà xa hơn `iron_throw_range` hoặc không có đường bắn → lại gần đầu;
## có đường bắn thì đứng yên ra tay — AI đổi đòn đó thành ném. Lực hút lúc há (`pulling`) cộng vào quỹ đạo dự đoán (`_update_pull`).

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
var _tm: PackedFloat32Array = PackedFloat32Array()   # lề "đi sát" riêng từng mối nguy (đạn: safety_margin, thân quái: body_margin)
var _ts: PackedFloat32Array = PackedFloat32Array()   # thời điểm mối nguy bắt đầu có (0 = đã có; > 0 = đạn sắp bắn, chỉ mức `foresee`)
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
var _crowd: PackedVector2Array = PackedVector2Array()
# Lơ đãng (mô hình lỗi người chơi, `profile.lapse_rate`): từ bước `_lapse_from` tới `_lapse_until` bot không thấy mối nguy MỚI
# (đạn/báo trước sinh sau lúc bắt đầu lơ đãng), vẫn thấy mối nguy đã biết.
var _lapse_from: int = -1
var _lapse_until: int = -1
var _last_frame: InputFrame = null
# Vật tương tác (THIET_KE_MAN §3.4): ô vò dầu còn nguyên + có ô làm chậm không — dựng lại khi lưới đổi (`Grid.version`) hoặc đổi phòng.
var _jar_cells: Array[Vector2i] = []
var _props_grid: Grid = null
var _props_version: int = -1
var _has_slow: bool = false
var _props: Object = null          # world.props (luồng A) nếu có — chỉ đọc
var _jar_r: float = 28.0
var _jar_safe: float = 48.0
# Tâm vò dầu "chín" của lần nghĩ này (INF = không có): đứng có đường bắn tới nó thì tự ngắm nổ vò trúng cả cụm quái.
var _ripe_jar: Vector2 = Vector2.INF
## Cửa cống `=` còn nguyên gần người chơi (chương 2, THIET_KE_MAN §4.3): bot tới đứng sát cống (≤ `_gate_r`) để tự ngắm bắn vỡ → ruộng ngập,
## +20% tốc đánh, quái cạn chậm 40%. INF = không có / quá xa.
var _gate: Vector2 = Vector2.INF
const GATE_SEEK_R := 120.0                 # px: chỉ tìm tới cống trong tầm này (≈ tầm nhìn trước + chỗ đứng)
var _gate_r: float = 44.0
var _gate_cells: Array[Vector2i] = []
# Vò dầu để dụ quái (chưa chín) và trọng tâm quái đi bộ đang đuổi.
var _lure_jar: Vector2 = Vector2.INF
var _lure_from: Vector2 = Vector2.ZERO
# Lực hút của trùm lần nghĩ này (AI có `pulling` > 0 — Ngư Tinh C/C' há miệng): tâm hút (đầu), px/s, giây còn hút. 0 = không hút.
var _pull_head: Vector2 = Vector2.ZERO
var _pull_speed: float = 0.0
var _pull_left: float = 0.0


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
	# Long Quân hóa rồng: thả cần cho lõi lái. Âu Cơ khoác Áo Lông Tiên vẫn đi bộ (docs/10 §7) → né / đánh như lúc thường.
	if p.state == Player.State.DRAGON and not p.is_au_co():
		return InputFrame.new(_dragon_dir(world))
	var ult := _want_ultimate(world)
	_update_lapse(world)
	if profile.lapse_freeze and _last_frame != null and world.step_index < _lapse_until and world.step_index != _lapse_from \
			and not world.room.cleared:
		return InputFrame.new(_last_frame.move)   # đang lơ đãng: tay giữ nguyên
	if world.room.cleared:
		last_dir = Vector2.ZERO
		# Bàn thờ khi Miếu chưa dâng hương, cửa khi cửa mở (RoomRunner.goal_point).
		var gp := world.room.goal_point(world)
		if gp.is_finite():
			var gc := Grid.cell_of(gp)
			if world.grid.blocks_walk(gc):   # bàn thờ chặn đi: tới ô trống kề (ưu tiên phía dưới)
				for d: Vector2i in [Vector2i(0, 1), Vector2i(0, 2), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(0, -1)]:
					if not world.grid.blocks_walk(gc + d):
						gc = gc + d
						break
			return InputFrame.new(_noisy(_path_dir(world, gc)), ult)
		return InputFrame.new(Vector2.ZERO, ult)
	var dir := _choose_dir(world)
	last_dir = dir
	_last_frame = InputFrame.new(_noisy(dir), ult)
	return _last_frame


## Mô hình lỗi "lơ đãng" (07 §9.3 không có — C thêm ở M1 để bot `trung_binh` giống người chơi trung bình, không né hoàn hảo):
## mỗi lần nghĩ khi đang đánh, xác suất `lapse_rate × thời_gian_giữa_hai_lần_nghĩ` bắt đầu một quãng `lapse_s` giây không thấy mối nguy mới.
func _update_lapse(world: World) -> void:
	var prof := profile
	if prof.lapse_rate <= 0.0 or prof.lapse_s <= 0.0 or world.step_index < _lapse_until:
		return
	if world.room.cleared or not world.has_live_enemies():
		return
	if rng.randf() < prof.lapse_rate * float(maxi(1, prof.think_every_steps)) * World.DT:
		_lapse_from = world.step_index
		_lapse_until = world.step_index + World.steps(prof.lapse_s)


## Giây "mù" thêm vào trễ phản xạ: đang lơ đãng thì mối nguy sinh sau lúc bắt đầu lơ đãng chưa được thấy.
func _blind_s(world: World) -> float:
	if world.step_index >= _lapse_until or _lapse_from < 0:
		return 0.0
	return float(world.step_index - _lapse_from) * World.DT


func _choose_dir(world: World) -> Vector2:
	var p := world.player
	var g := world.grid
	var prof := profile
	_collect_threats(world)
	var target := world.select_target(p.pos)
	var nearest := _nearest_enemy(world, p.pos)
	_collect_crowd(world, p.pos)
	_update_props(world)
	# Ngư Tinh pha 3 (03 §3.3, cơ chế ở AI trùm): mang sắt nung thì ngắm đầu để đòn kế là ném; lò đang lửa mà chưa mang thì đi lấy
	# (đường BFS tới ô lò, trọng số `w_iron`) — không đứng bắn tắt.
	var aim_pt := target.aim_point() if target != null else Vector2.ZERO
	var iron_dir := Vector2.ZERO
	var iron_ai: Object = _iron_ai(world) if prof.use_iron else null
	# Đang mang sắt và miệng đang / sắp há: hướng lại gần đầu cho tới khi trong tầm ném có đường bắn (rồi đứng yên ra tay là ném).
	var throw_dir := Vector2.ZERO
	if iron_ai != null:
		var boss := world.get_boss()
		if iron_ai.get("carry_iron") == true:
			var head: Vector2 = iron_ai.call("head_pos", boss) if iron_ai.has_method("head_pos") else boss.pos
			aim_pt = head
			target = boss
			var cur := str(iron_ai.get("current"))
			if (boss.weak_open or cur in ["C", "C2"]) and not boss.is_stunned() and \
					(p.pos.distance_to(head) > prof.iron_throw_range or not g.line_of_sight(p.pos, head)):
				throw_dir = (head - p.pos).normalized()
		else:
			iron_dir = _iron_dir(world, iron_ai)
	var los_now := target != null and _shot_clear(world, p.pos, aim_pt, target.radius)
	var path_dir := Vector2.ZERO
	var path_w := prof.w_path
	# Gợi ý chỗ đứng của AI trùm (móc tùy chọn `bot_goal(enemy, world) -> Vector2`, luồng B — vd. khe an toàn của sóng quét Ngư Tinh):
	# bot "biết cơ chế trùm" (07 §9.3) đi thẳng tới đó với trọng số `w_goal`, tới nơi (≤ 4 px) thì đứng đánh như thường.
	var goal_pt := _boss_goal(world) if prof.use_boss_goal else Vector2.INF
	if goal_pt.is_finite() and goal_pt.distance_to(p.pos) > 4.0:
		path_dir = (goal_pt - p.pos).normalized()
		path_w = prof.w_goal
		los_now = false
	elif iron_dir != Vector2.ZERO:
		path_dir = iron_dir
		path_w = prof.w_iron
		los_now = false
	elif throw_dir != Vector2.ZERO:
		path_dir = throw_dir
		path_w = prof.w_iron
		los_now = false
	elif target != null and not los_now:
		path_dir = _path_dir(world, Grid.cell_of(target.pos))
	var jar_now := _ripe_jar.is_finite() and _jar_spot(g, p.pos)
	# Tự ngắm của lõi (World.select_aim, luồng A) sẽ bắn một vò dầu CHƯA chín (không quái nào có đường bắn) → đứng yên là phí vò:
	# bỏ thưởng đứng bắn, phạt đứng yên (đi tìm đường bắn tới quái / để dành vò cho lúc quái tụ lại).
	var waste_jar := false
	if profile.use_jars and not _jar_cells.is_empty() and world.has_method("select_aim"):
		var aim: Variant = world.call("select_aim", p.pos)
		if aim != null and bool(aim.call("is_prop")):
			var ac: Vector2i = aim.get("cell")
			waste_jar = g.tile(ac) == Grid.OIL_JAR and Grid.cell_center(ac) != _ripe_jar
	if waste_jar:
		los_now = false
	# Có vò dầu chín mà chỗ đứng chưa bắn được nó → chấm đủ hướng (không đi đường tắt đứng bắn quái).
	var jar_wait := _ripe_jar.is_finite() and not jar_now
	if _gate.is_finite() and not _gate_spot(g, p.pos):
		jar_wait = true   # cống: chấm đủ hướng để tới chỗ đứng sát cống
	# Đường tắt: không có mối nguy nào trong tầm, đang có đường bắn, không đứng trên gai → đứng bắn (đỡ chấm 17 hướng).
	if _tn == 0 and _tels.is_empty() and los_now and not jar_wait and not g.is_hazard(Grid.cell_of(p.pos)) \
			and _jar_near_count(p.pos) == 0:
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
	# Lực hút của trùm (Ngư Tinh há miệng C/C', M2): người chơi cảm thấy mình bị kéo → quỹ đạo dự đoán cộng thêm trôi về phía đầu
	# (`_pull_head`, `_pull_speed`, còn `_pull_left` giây) — không có thì 0.
	var pull_reach := _pull_speed * minf(_pull_left, horizon)
	# Không ô chặn đi nào trong tầm đi được → quỹ đạo thẳng, khỏi kiểm tường từng mẫu (phần lớn thời gian ở phòng thoáng).
	var open_area := pull_reach <= 0.0 and not g.circle_blocked(p.pos, expected + hbw + 1.0, false)
	var los_cache := {}
	var start_cell := Grid.cell_of(p.pos)
	var aim := aim_pt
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
		_select_threats(minf(p.pos.x, p.pos.x + reach_v.x) - pull_reach, minf(p.pos.y, p.pos.y + reach_v.y) - pull_reach,
			maxf(p.pos.x, p.pos.x + reach_v.x) + pull_reach, maxf(p.pos.y, p.pos.y + reach_v.y) + pull_reach)
		# Chặn trên phần thưởng của hướng này (mọi khoản còn lại đều là phạt ≥ 0): khi −danger + bonus đã thua điểm tốt nhất
		# thì hướng này không thể được chọn → thôi chấm (chỉ bớt việc ở cảnh dày đạn).
		var bonus := INF
		if d != Vector2.ZERO:
			bonus = (prof.w_los if target != null else 0.0) + (prof.w_keep_dir if d == last_dir else 0.0) \
				+ (path_w * maxf(0.0, d.dot(path_dir)) if path_dir != Vector2.ZERO else 0.0) \
				+ (prof.w_jar if _ripe_jar.is_finite() or _gate.is_finite() else 0.0) + (prof.w_jar_lure if _lure_jar.is_finite() else 0.0)
		var pruned := false
		for k in k_count:
			var t0 := float(k) * dt
			var t1 := t0 + dt
			var npos := pos
			if d != Vector2.ZERO:
				var sv := step_v * _slow_mult(g, pos) if _has_slow else step_v
				npos = pos + sv if open_area else _walk(g, pos, sv, hbw)
			if pull_reach > 0.0 and t0 < _pull_left:
				var to_head := _pull_head - npos
				if to_head.length() > 1.0:
					npos = _walk(g, npos, to_head.normalized() * (_pull_speed * minf(dt, _pull_left - t0)), hbw)
			if t1 > invuln_s:
				var tw := 1.0 - 0.4 * float(k) / float(k_count)
				danger += _segment_danger(k, pos, npos, t0, t1, hb) * tw
				if bonus - danger < best - 0.001:
					pruned = true
					break
			if d != Vector2.ZERO and not on_spike:
				var sc := Grid.cell_of(npos)
				on_spike = sc != start_cell and g.is_hazard(sc)  # đi qua ô gai mới (ô đang đứng thì xét ở cuối)
			pos = npos
		if pruned:
			last_scores[ci] = bonus - danger  # đã cắt: chỉ là chặn trên của điểm thật (< điểm được chọn)
			continue
		if ci == n_dirs and danger <= 0.0 and los_now and not jar_wait and not g.is_hazard(Grid.cell_of(pos)) \
				and _jar_near_count(pos) == 0:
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
		if on_spike or g.is_hazard(Grid.cell_of(pos)):
			score -= prof.w_spike
		if prof.w_surround > 0.0 and _crowd.size() >= 2:
			score -= prof.w_surround * _surround(pos)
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
					los_end = _shot_clear(world, pos, aim, target.radius)
					los_cache[cell] = los_end
			if los_end:
				score += prof.w_los
		# Vò dầu (THIET_KE_MAN §3.4): đứng chỗ bắn được vò chín (ngoài tầm nổ) → tự ngắm nổ vò; tránh đứng sát vò dầu còn nguyên.
		if _ripe_jar.is_finite() and _jar_spot(g, pos):
			score += prof.w_jar
			if d == Vector2.ZERO:
				score += prof.w_stand
		elif _lure_jar.is_finite():
			score += prof.w_jar_lure * _lure_score(pos)
		elif _gate.is_finite() and _gate_spot(g, pos):
			score += prof.w_jar
			if d == Vector2.ZERO:
				score += prof.w_stand
		if not _jar_cells.is_empty():
			score -= prof.w_jar_near * float(_jar_near_count(pos))
		if _has_slow and g.tile(Grid.cell_of(pos)) == Grid.NET:
			score -= prof.w_slow
		if d == Vector2.ZERO:
			if target != null and los_now:
				score += prof.w_stand
				if p.state == Player.State.WINDUP:
					score += prof.w_windup
			elif waste_jar:
				score -= prof.w_jar_near   # đứng yên = tự ngắm bắn vỡ vò dầu chưa chín
			elif target == null:
				score += prof.w_stand * 0.5  # quái đang hiện: đứng chờ
		else:
			if d == last_dir:
				score += prof.w_keep_dir
			if path_dir != Vector2.ZERO:
				score += path_w * d.dot(path_dir)
		last_scores[ci] = score
		if score > best or (score == best and rank < best_rank):
			best = score
			best_i = ci
			best_rank = rank
	last_choice = best_i
	return Vector2.ZERO if best_i == n_dirs else _dirs[best_i]


## Quái đang hoạt động trong `crowd_radius` quanh người chơi (cho phạt "bị kẹp").
func _collect_crowd(world: World, from: Vector2) -> void:
	_crowd.resize(0)
	var r2 := profile.crowd_radius * profile.crowd_radius
	for e in world.enemies:
		if e.is_active() and e.pos.distance_squared_to(from) <= r2:
			_crowd.append(e.pos)


## "Gom quái" (giữ quái về một phía): 0 = mọi quái cùng một hướng nhìn từ `at`, 1 = quái tỏa đều quanh (bị kẹp).
## = 1 − |Σ vectơ đơn vị tới quái| / n.
func _surround(at: Vector2) -> float:
	var sum := Vector2.ZERO
	var n := 0
	for q in _crowd:
		var d := q - at
		if d.length_squared() > 1.0:
			sum += d.normalized()
			n += 1
	if n < 2:
		return 0.0
	return 1.0 - sum.length() / float(n)


## Dựng lại danh sách vò dầu / cờ ô chậm khi lưới đổi (vò vỡ, triều — `Grid.version`) rồi tìm vò dầu "chín" của lần nghĩ này.
func _update_props(world: World) -> void:
	var g := world.grid
	if g != _props_grid or g.version != _props_version:
		_props_grid = g
		_props_version = g.version
		_jar_cells.clear()
		_gate_cells.clear()
		_has_slow = false
		for y in Grid.H:
			for x in Grid.W:
				var t := g.cells[y * Grid.W + x]
				if t == Grid.OIL_JAR:
					_jar_cells.append(Vector2i(x, y))
				elif t == Grid.SLUICE:
					_gate_cells.append(Vector2i(x, y))
				elif t == Grid.NET or t == Grid.SHALLOW or t == Grid.TIDE:
					_has_slow = true
		# Số của lõi (luồng A: Props.oil_radius, data `tu_ngam`) nếu có — bot ngắm đúng luật tự ngắm thật; không có thì số của mức.
		_props = world.get("props")
		_jar_r = profile.jar_blast_r
		_jar_safe = profile.jar_safe_r
		if _props != null and _props.get("oil_radius") != null:
			_jar_r = float(_props.get("oil_radius"))
		if world.rules.has_method("prop"):
			_jar_safe = maxf(profile.jar_safe_r, float(world.rules.call("prop", "tu_ngam/vo_dau_cach_nguoi_choi", 40.0)) + 8.0)
	# Xóa cả hai mục tiêu trước mọi lệnh return: vò cuối vỡ / phòng không vò thì không còn "vò ma" kéo chỗ đứng.
	_ripe_jar = Vector2.INF
	_gate = Vector2.INF
	if profile.use_jars and not _gate_cells.is_empty():
		if world.rules.has_method("prop"):
			_gate_r = float(world.rules.call("prop", "tu_ngam/cong_cach", 48.0)) - 4.0
		var gd := INF
		for c in _gate_cells:
			var gc := Grid.cell_center(c)
			var dd := world.player.pos.distance_squared_to(gc)
			if dd < gd and dd <= GATE_SEEK_R * GATE_SEEK_R:   # xa hơn tầm nhìn trước: không kéo chỗ đứng
				gd = dd
				_gate = gc
	_lure_jar = Vector2.INF
	if not profile.use_jars or _jar_cells.is_empty():
		return
	var best := 0
	var best_d := INF
	var r2 := _jar_r * _jar_r
	var pp := world.player.pos
	for c in _jar_cells:
		var jc := Grid.cell_center(c)
		var n := 0
		for e in world.enemies:
			if e.is_active() and e.targetable and not e.boss and e.pos.distance_squared_to(jc) <= r2:
				n += 1
		if n < profile.jar_min_enemies:
			continue
		var dd := pp.distance_squared_to(jc)
		if n > best or (n == best and dd < best_d):
			best = n
			best_d = dd
			_ripe_jar = jc
	if _ripe_jar.is_finite() and best_d > profile.jar_range * profile.jar_range * 4.0:
		_ripe_jar = Vector2.INF   # quá xa: chạy tới thì cụm quái đã tan
	if _ripe_jar.is_finite() or profile.w_jar_lure <= 0.0:
		return
	# Dụ quái: trọng tâm quái đi bộ đang hoạt động trong crowd_radius (≥ jar_min_enemies con).
	var cr2 := profile.crowd_radius * profile.crowd_radius
	var sum := Vector2.ZERO
	var nw := 0
	for e in world.enemies:
		if e.is_active() and not e.flying and not e.boss and e.speed > 0.0 and e.pos.distance_squared_to(pp) <= cr2:
			sum += e.pos
			nw += 1
	if nw < profile.jar_min_enemies:
		return
	var cen := sum / float(nw)
	var lim := profile.jar_lure_max + 32.0
	var bd := INF
	for c in _jar_cells:
		var jc := Grid.cell_center(c)
		var dj := pp.distance_to(jc)
		if dj > lim or cen.distance_to(jc) >= cen.distance_to(pp):
			continue   # vò phải nằm về phía quái
		if dj < bd:
			bd = dj
			_lure_jar = jc
	_lure_from = cen


## Thưởng dụ quái vào vò (0..1): vò nằm giữa `at` và trọng tâm quái, `at` cách vò trong [jar_safe, jar_lure_max].
func _lure_score(at: Vector2) -> float:
	var dj := at.distance_to(_lure_jar)
	if dj < _jar_safe or dj > profile.jar_lure_max:
		return 0.0
	var a := (_lure_jar - at).normalized().dot((_lure_from - at).normalized())
	return a * a if a > 0.0 else 0.0


## Từ `at` đứng đủ sát cửa cống để tự ngắm chọn cống (≤ `_gate_r`) và có đường bắn không.
func _gate_spot(g: Grid, at: Vector2) -> bool:
	return at.distance_to(_gate) <= _gate_r and g.line_of_sight(at, _gate, true)


## Từ `at` bắn được vò dầu chín mà vẫn ngoài tầm nổ không.
func _jar_spot(g: Grid, at: Vector2) -> bool:
	var dist := at.distance_to(_ripe_jar)
	return dist >= _jar_safe and dist <= profile.jar_range and g.line_of_sight(at, _ripe_jar, true)


## Số vò dầu còn nguyên mà `at` nằm trong bán kính nổ + hitbox + lề.
func _jar_near_count(at: Vector2) -> int:
	if _jar_cells.is_empty():
		return 0
	var lim := _jar_r + 4.0 + profile.safety_margin
	var n := 0
	for c in _jar_cells:
		if at.distance_squared_to(Grid.cell_center(c)) <= lim * lim:
			n += 1
	return n


## Hệ số tốc dự đoán ở ô đang đứng: lưới chài / nước nông (gồm bãi triều đang dâng) chậm người chơi (THIET_KE_MAN §3.4).
func _slow_mult(g: Grid, at: Vector2) -> float:
	if _props != null and _props.has_method("player_speed_mult"):
		return float(_props.call("player_speed_mult", g, at))
	var c := Grid.cell_of(at)
	if g.tile(c) == Grid.NET:
		return profile.slow_net
	if g.is_shallow(c):
		return profile.slow_shallow
	return 1.0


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
	var tm := _tm
	var w_hit := prof.w_hit
	var w_near := prof.w_near
	var danger := 0.0
	# Bản sao cục bộ (mảng Packed dùng chung dữ liệu, không chép) — đọc nhanh hơn biến thành viên trong vòng nóng.
	var tp := _tp
	var tv := _tv
	var tr := _tr
	var tl := _tl
	var ts := _ts
	var idx := _k_idx
	var in_box := _in_box
	var ab := b - a
	for n in range(_k_off[k], _k_off[k + 1]):
		var i := idx[n]
		if in_box[i] == 0:
			continue
		var life := tl[i]
		if t0 >= life or t1 <= ts[i]:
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
		elif clr < tm[i]:
			var q := 1.0 - clr / tm[i]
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
	_ts.resize(0)
	_tm.resize(0)
	_tbox.resize(0)
	var eb := world.enemy_bullets
	var see_after := prof.reaction_s + _blind_s(world)
	for i in eb.count:
		if not prof.foresee and eb.age[i] < see_after:
			continue  # chưa kịp thấy (trễ phản xạ; đang lơ đãng thì viên mới chưa thấy)
		var bp := eb.pos[i]
		var bv := eb.vel[i]
		var rr := hb + eb.radius[i]
		# Lọc chặt: đường bay của viên trong T giây có tới gần vùng người chơi đi tới được không.
		var reach := speed * horizon + rr + prof.safety_margin + 2.0
		var q := Geometry2D.get_closest_point_to_segment(p.pos, bp, bp + bv * horizon)
		if q.distance_squared_to(p.pos) > reach * reach:
			continue
		_push_threat(bp, bv, rr, _bullet_life(g, bp, bv, horizon))
	# Thân quái: chỉ dự đoán `body_horizon` giây (quái thường chậm hơn người — đứng bắn một đòn rồi bước đi kịp; dự đoán cả tầm nhìn
	# thì bot thả diều mãi quái đuổi theo như Ốc Con mà không bao giờ đứng lại bắn). Trùm ghép mảnh: từng đốt có sát thương chạm.
	# Đã đứng / đang ra tay thì tầm dự đoán thân quái co lại theo thời gian còn tới lúc đạn rời tay (+ đệm) → bot đứng nốt đòn rồi mới chạy.
	var bh := minf(horizon, minf(prof.body_horizon, _time_to_fire(p) + prof.body_fire_pad))
	_update_pull(world)
	for e in world.enemies:
		if not e.is_active() or not e.contact_enabled:
			continue
		if e.chain != null:
			var ch := e.chain
			# Miệng đang há + hút (Ngư Tinh C/C'): cái miệng là thứ người chơi nhìn thấy rõ nhất → dự đoán mảnh chính suốt tầm nhìn,
			# không co theo lúc ra đòn (đứng nốt một đòn trong lúc bị kéo vào miệng là chết).
			var biting := _pull_speed > 0.0 and e == world.get_boss()
			for j in ch.size():
				if ch.enabled[j] == 0 or ch.contact[j] <= 0.0:
					continue
				var rj := hb + ch.radius[j]
				var reach_j := (e.vel.length() + speed) * horizon + rj + prof.safety_margin + 4.0
				if ch.pos[j].distance_squared_to(p.pos) <= reach_j * reach_j:
					var life_j := horizon if biting and j == ch.main_index else bh
					_push_threat(ch.pos[j], e.vel, rj, life_j, 0.0, prof.safety_margin if biting and j == ch.main_index else prof.body_margin)
			continue
		if e.contact_damage <= 0.0:
			continue
		var rr := hb + e.radius
		var reach := (e.vel.length() + speed) * horizon + rr + prof.safety_margin + 4.0
		if e.pos.distance_squared_to(p.pos) > reach * reach:
			continue
		_push_threat(e.pos, e.vel, rr, bh, 0.0, prof.body_margin)
	if prof.foresee:
		_collect_forecast(world, p, hb, horizon, speed)
	_bucket_threats(p.pos, speed)
	_tels.clear()
	_tel_win.resize(0)
	_tel_w.resize(0)
	for t in world.telegraphs:
		var elapsed := t.time_total - t.time_left
		if not prof.foresee and elapsed < see_after:
			continue
		var start := t.time_left - 0.05
		if start > horizon:
			continue
		var linger := prof.telegraph_linger_s
		if t.soft and t.kind == Telegraph.LINE:
			linger = maxf(linger, t.length / 110.0)  # đạn bay dọc vạch ngắm sau khi hết giờ ngắm
		elif t.kind == Telegraph.LINE:
			linger = maxf(linger, t.length / 200.0)  # húc dọc vạch (Cá Kiếm 120 px ở 200 px/s): vạch còn nguy hiểm tới hết đường húc
		_tels.append(t)
		_tel_win.append(Vector2(start, t.time_left + linger))
		_tel_w.append(prof.w_telegraph_soft if t.soft else prof.w_telegraph)


## Lực hút của trùm đang ở phòng: AI có thuộc tính `pulling` (px/s) > 0 (Ngư Tinh C/C' lúc há; hợp đồng B — giao-viec M2) → tâm hút
## = `head_pos(enemy)` (không có thì vị trí trùm), giây còn hút = `stage_len − stage_steps` (bước) nếu AI có, không thì cả tầm nhìn.
## Người chơi thấy miệng há và cảm thấy bị kéo, nên mọi mức đều tính (không cần `foresee`). Chỉ đọc World.
func _update_pull(world: World) -> void:
	_pull_speed = 0.0
	_pull_left = 0.0
	var b := world.get_boss()
	if b == null or not b.alive or world.player.state == Player.State.DRAGON:
		return
	for a in b.ai:
		var s: Variant = a.get("pulling")
		if s == null or float(s) <= 0.0:
			continue
		_pull_speed = float(s)
		_pull_head = a.call("head_pos", b) if a.has_method("head_pos") else b.pos
		var sl: Variant = a.get("stage_len")
		var ss: Variant = a.get("stage_steps")
		_pull_left = float(int(sl) - int(ss)) * World.DT if sl != null and ss != null else profile.lookahead_s
		_pull_left = clampf(_pull_left, 0.0, profile.lookahead_s)
		return


## `start` > 0: mối nguy chỉ có từ giây `start` (đạn sắp bắn); `pos` khi đó là vị trí ngoại suy về t = 0 (pos_sinh − vel × start).
## Giây còn lại tới khi đòn chính rời tay nếu đứng yên từ giờ (02 §2.2: đứng 0,08 s → ra tay 0,10 s; hồi đòn vẫn chạy khi chạy).
static func _time_to_fire(p: Player) -> float:
	var stand := int(p.stats.get("stand_steps", 5))
	var windup := int(p.stats.get("windup_steps", 6))
	match p.state:
		Player.State.WINDUP:
			return float(p.windup_steps) * World.DT
		Player.State.ATTACKING:
			return maxf(p.cooldown, 0.0) + float(windup) * World.DT
		Player.State.STANDING:
			return maxf(float(maxi(0, stand - p.stand_steps)) * World.DT, p.cooldown) + float(windup) * World.DT
	return maxf(float(stand) * World.DT, p.cooldown) + float(windup) * World.DT


## `margin` < 0: lề đi sát = `safety_margin`.
func _push_threat(pos: Vector2, vel: Vector2, r: float, life: float, start: float = 0.0, margin: float = -1.0) -> void:
	_tm.append(maxf(0.01, margin if margin >= 0.0 else profile.safety_margin))
	_tp.append(pos)
	_tv.append(vel)
	_tr.append(r)
	_tl.append(life)
	_ts.append(start)
	var e := pos + vel * minf(life, profile.lookahead_s)
	var m := r + profile.safety_margin + 0.5
	_tbox.append(minf(pos.x, e.x) - m)
	_tbox.append(minf(pos.y, e.y) - m)
	_tbox.append(maxf(pos.x, e.x) + m)
	_tbox.append(maxf(pos.y, e.y) + m)
	_tn += 1


## "Biết trước đạn sắp bắn" (07 §9.3, mức `foresee`): AI quái/trùm có hàm tùy chọn `forecast(enemy, world, horizon) -> Array` (luồng B)
## trả các viên sẽ sinh trong `horizon` giây tới: `{pos, vel, radius, t}` (t = số giây tới lúc sinh). Không có hàm thì mức này chỉ dựa vào
## báo trước + không trễ phản xạ như các mức khác.
func _collect_forecast(world: World, p: Player, hb: float, horizon: float, speed: float) -> void:
	var g := world.grid
	for e in world.enemies:
		if not e.alive:
			continue
		for a in e.ai:
			if not a.has_method("forecast"):
				continue
			var list: Variant = a.call("forecast", e, world, horizon)
			if not (list is Array):
				continue
			for f: Variant in list:
				if not (f is Dictionary):
					continue
				var d: Dictionary = f
				var t0 := maxf(0.0, float(d.get("t", 0.0)))
				if t0 > horizon:
					continue
				var bp: Vector2 = d.get("pos", e.pos)
				var bv: Vector2 = d.get("vel", Vector2.ZERO)
				var rr := hb + float(d.get("radius", 3.0))
				var reach := speed * horizon + rr + profile.safety_margin + 2.0
				var q := Geometry2D.get_closest_point_to_segment(p.pos, bp, bp + bv * (horizon - t0))
				if q.distance_squared_to(p.pos) > reach * reach:
					continue
				_push_threat(bp - bv * t0, bv, rr, t0 + _bullet_life(g, bp, bv, horizon - t0), t0)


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
			if t0 >= life or t1 <= _ts[i]:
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


## Đường bắn THẬT của loạt đạn (29/10, story 006 AC6): Đa Tia bắn các tia song song lệch ±khoảng_cách/2 so với đường ngắm, không có tia
## giữa khi số tia chẵn — đường ngắm trống mà mọi tia lệch đều vướng cột (Rừng Trúc c3_08: thân trúc 1 ô) thì bot đứng bắn vào cột mãi
## (2 lượt Ác Mộng kẹt 180 s). Có ít nhất một tia của loạt tới được điểm ngắm mới tính là có đường bắn — chỉ tính tia lệch không quá
## `target_r` − 1 px (tia lệch xa hơn bay sượt qua thân quái: Đa Tia 2–3 chồng có tia ±6 / ±9 px, Nấm Độc hb 6 → kẹt 180 s ở c3_05, c3_06).
func _shot_clear(world: World, from: Vector2, to: Vector2, target_r: float = 6.0) -> bool:
	var g := world.grid
	var n_da := world.skills.count("kim_da_tia")
	if n_da <= 0:
		return g.line_of_sight(from, to)
	var tp := SkillEffects.params(world, "kim_da_tia")
	var rays := 1 + n_da * int(SkillEffects.pv(tp, "them_tia", n_da, 1))
	var gap := SkillEffects.pv(tp, "khoang_cach", n_da, 6.0)
	var d := to - from
	if d.length_squared() < 0.0001:
		return true
	var perp := d.normalized().orthogonal()
	var reach := target_r - 1.0   # tia phải đi vào trong thân (lệch ±6 với hb 6 vẫn trượt: c3_06 seed 272 Ác Mộng)
	for i in rays:
		var off := perp * ((float(i) - float(rays - 1) * 0.5) * gap)
		if off.length() <= reach and g.line_of_sight(from + off, to + off):
			return true
	return false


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
	var path := _safe_path(g, Grid.cell_of(pos), goal)
	var target := Grid.cell_center(goal)
	if path.size() >= 3:
		# Nhìn xa hai ô nếu thẳng đường được (và không cắt qua gai), đỡ đi zíc zắc theo tâm ô.
		var far := Grid.cell_center(path[2])
		var mid := pos.lerp(far, 0.5)
		target = far if g.line_of_sight(pos, far) and not g.circle_blocked(mid, 5.0) and not g.is_hazard(Grid.cell_of(mid)) \
			else Grid.cell_center(path[1])
	elif path.size() == 2:
		target = Grid.cell_center(path[1])
	var d := target - pos
	if d.length() < 0.5:
		return Vector2.UP
	return d.normalized()


## Điểm gợi ý của AI trùm đang sống (`EnemyAI.bot_goal`, luồng B); INF nếu không có.
func _boss_goal(world: World) -> Vector2:
	var b := world.get_boss()
	if b == null or not b.alive:
		return Vector2.INF
	for a in b.ai:
		if a.has_method("bot_goal"):
			var v: Variant = a.call("bot_goal", b, world)
			if v is Vector2 and (v as Vector2).is_finite():
				return v
	return Vector2.INF


## AI trùm giữ cơ chế Khối Sắt Nung (Ngư Tinh, luồng B — giao-viec M2 "→ C (bot)"): phần tử `ai` của trùm có thuộc tính `carry_iron`
## (người chơi đang mang), `forge_lit` / `forges_lit()`, `forge_cd` (bước hồi từng lò theo chỉ số `grid.forge_cells`), `head_pos(enemy)`.
## null nếu không có trùm / trùm không có cơ chế này.
static func _iron_ai(world: World) -> Object:
	var b := world.get_boss()
	if b == null or not b.alive:
		return null
	for a in b.ai:
		if a.get("carry_iron") != null:
			return a
	return null


## Hướng đi lấy Khối Sắt Nung (Ngư Tinh pha 3, 03 §3.3): lò `L` đang lửa (`src.forge_lit` / `forges_lit()`) và hết hồi (`forge_cd[i] == 0`)
## → BFS tới ô lò gần nhất (ô chặn đi thì ô kề), tới ô thì đi vào tâm (nhặt trong `ban_kinh_nhat` 10 px). ZERO nếu lò chưa lửa / đang hồi cả hai.
## Chỉ đọc World.
func _iron_dir(world: World, src: Object) -> Vector2:
	var lit: bool = src.get("forge_lit") == true or (src.has_method("forges_lit") and bool(src.call("forges_lit")))
	if not lit:
		return Vector2.ZERO
	var cells: Array[Vector2i] = world.grid.forge_cells
	var cds: Variant = src.get("forge_cd")
	var pp := world.player.pos
	var best := Vector2i(-1, -1)
	var best_d := INF
	for i in cells.size():
		if cds is PackedInt32Array and i < (cds as PackedInt32Array).size() and (cds as PackedInt32Array)[i] > 0:
			continue
		var d := pp.distance_squared_to(Grid.cell_center(cells[i]))
		if d < best_d:
			best_d = d
			best = cells[i]
	if best.x < 0:
		return Vector2.ZERO
	var goal := best
	if world.grid.blocks_walk(goal):
		var gd := INF
		for dv: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			var c := best + dv
			if c.x < 0 or c.y < 0 or c.x >= Grid.W or c.y >= Grid.H or world.grid.blocks_walk(c):
				continue
			var dd := pp.distance_squared_to(Grid.cell_center(c))
			if dd < gd:
				gd = dd
				goal = c
	if Grid.cell_of(pp) == goal:
		var to := Grid.cell_center(best) - pp
		return to.normalized() if to.length() > 1.0 else Vector2.ZERO
	return _path_dir(world, goal)


## BFS né gai (02 §4.2: gai 8 sát thương mỗi 0,5 s): ô `^` coi như chặn trừ ô đích; không có đường thì dùng `Grid.find_path` thường.
static func _safe_path(g: Grid, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if from.x < 0 or from.y < 0 or from.x >= Grid.W or from.y >= Grid.H or g.blocks_walk(to):
		return g.find_path(from, to)
	var prev := PackedInt32Array()
	prev.resize(Grid.W * Grid.H)
	prev.fill(-2)
	var start := from.y * Grid.W + from.x
	var goal := to.y * Grid.W + to.x
	prev[start] = -1
	var queue := PackedInt32Array([start])
	var head := 0
	var dirs: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	while head < queue.size():
		var cur := queue[head]
		head += 1
		if cur == goal:
			break
		var c := Vector2i(cur % Grid.W, cur / Grid.W)
		for d in dirs:
			var n := c + d
			if n.x < 0 or n.y < 0 or n.x >= Grid.W or n.y >= Grid.H:
				continue
			var ni := n.y * Grid.W + n.x
			if prev[ni] != -2 or g.blocks_walk(n) or (g.is_hazard(n) and ni != goal):
				continue
			prev[ni] = cur
			queue.append(ni)
	if prev[goal] == -2:
		return g.find_path(from, to)
	var k := goal
	while k != -1:
		out.push_front(Vector2i(k % Grid.W, k / Grid.W))
		k = prev[k]
	return out


## Đang là rồng: thả cần (lõi tự lao về chỗ đông quái nhất, LongKhi.densest_point) cho tới `dragon_exit_s` giây cuối; lúc đó lái ra khỏi
## đám quái (ngược trọng tâm quái trong `crowd_radius`) để hết rồng (+1,0 s bất tử) không đứng giữa bầy ăn sát thương chạm.
func _dragon_dir(world: World) -> Vector2:
	var p := world.player
	if float(p.dragon_steps) * World.DT > profile.dragon_exit_s:
		return Vector2.ZERO
	var away := Vector2.ZERO
	var r2 := profile.crowd_radius * profile.crowd_radius
	for e in world.enemies:
		if not e.is_active():
			continue
		var d := p.pos - e.pos
		var l2 := d.length_squared()
		if l2 <= r2 and l2 > 0.01:
			away += d / l2   # gần thì đẩy mạnh hơn
	if away == Vector2.ZERO:
		return Vector2.ZERO
	# Tránh lao vào tường: thêm lực kéo về giữa phòng.
	var center := Vector2(Grid.W * Grid.TILE * 0.5, Grid.H * Grid.TILE * 0.5)
	return (away.normalized() + (center - p.pos).normalized() * 0.35).normalized()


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
			# Thần khí chỉ khi Miếu còn Thần khí (options có 2 phần tử) — hết thì World strict từ chối "relic".
			var sopts: Variant = world.awaiting_options
			var has_relic := sopts is PackedStringArray and (sopts as PackedStringArray).size() >= 2
			return RunDecision.new(s, RunDecision.SHRINE, "relic" if has_relic and _hp_ratio(world) >= profile.heal_below else "heal")
		RunDecision.MARKET:
			return RunDecision.new(s, RunDecision.MARKET, market_choice(world))
		RunDecision.START_BONUS:
			var bopts: Variant = world.awaiting_options
			var bi := 0
			if bopts is PackedStringArray and not (bopts as PackedStringArray).is_empty():
				bi = choose_card(world, bopts)
			return RunDecision.new(s, RunDecision.START_BONUS, bi)
	return null


## Cờ thử `--the-tu-dong[=mức]` (main.gd, kèm `--phong=N`): `so_lan` lần chọn thẻ tự động trước khi vào thẳng phòng N (N−2: người chơi
## thật tới phòng 10 đã chọn ≈ 8 thẻ, 02 §11.1). Chạy một World nháp từ chính `header` (cùng seed + cùng tiêu đề → tất định); mỗi lần:
## `offer_cards()` như lúc sạch phòng, bot mức `level` `decide` (đổi thẻ miễn phí nếu bot muốn) rồi `World.apply_decision` — luật rút,
## chồng tối đa, Song Kỹ y như lượt thật. Trả mảng id đã chọn theo thứ tự (thẻ Hồi bỏ qua: vào phòng máu đầy) để main.gd ghi vào
## `go_loi.ky_nang`; bản phát lại mang sẵn danh sách nên không chạy lại hàm này. World nháp bị bỏ, lượt thật giữ nguyên lượt đổi thẻ.
static func auto_picks(header: Dictionary, so_lan: int, level: String = "") -> PackedStringArray:
	var out := PackedStringArray()
	if so_lan <= 0:
		return out
	var w := World.new()
	w.strict = true
	w.start(header)
	var lv := level if BotProfiles.has_level(level) else BotProfiles.DEFAULT
	var brain := BotBrain.new(BotProfiles.make(lv), RngStreams.derive_seed(int(w.state.seed_value), 0x7E7D))
	if w.awaiting_kind == RunDecision.START_BONUS:   # Hành Trang (Mặt Trống) của hồ sơ: chọn trước để phòng được dựng
		w.apply_decision(brain.decide(w))
	for _i in so_lan:
		if w.is_over() or w.room == null:
			break
		w.offer_cards()
		var guard := 0
		while w.awaiting_kind == RunDecision.CARD and guard < 8:
			guard += 1
			var offer: PackedStringArray = w.awaiting_options
			var d := brain.decide(w)
			if d == null or not w.apply_decision(d):
				break
			if d.kind == RunDecision.CARD and offer[int(d.value)] != Skills.HEAL_CARD:
				out.append(offer[int(d.value)])
	return out


## Chợ phiên (02 §1.3, 07 §9.3): máu < 50% → mua hồi máu; còn lại mua Thần khí (Chợ Lớn) → kỹ năng Quý → hồi máu nếu đang mất ≥ 30%
## → lượt đổi thẻ; hết thứ đáng mua / không đủ tiền thì rời. `awaiting_options` = mảng id món còn mua được (lõi đã lọc theo giá và
## "mỗi món 1 lần") + giá trị rời (`"leave"` / `"roi"`); id món nhận diện theo chuỗi (`hoi`, `than_khi`, `ky_nang`/`quy`, `doi_the`).
## Giá: `world.market_price(id)` nếu lõi có, so với `state.shells`.
func market_choice(world: World) -> Variant:
	var opts: Variant = world.awaiting_options
	var items: Array = []
	var leave: Variant = "leave"
	if opts is PackedStringArray or opts is Array:
		for o: Variant in opts:
			var id := str(o)
			if id in ["leave", "roi", "thoi", "no"]:
				leave = o
			else:
				items.append(o)
	var hp := _hp_ratio(world)
	var order: Array[String] = []
	if hp < profile.heal_below:
		order.append("hoi")
	order.append_array(["than_khi", "ky_nang", "quy"])
	if hp < 0.7:
		order.append("hoi")
	order.append("doi_the")
	for key in order:
		for o: Variant in items:
			var id := str(o)
			if id.find(key) < 0 or not _affordable(world, id):
				continue
			return o
	return leave


func _affordable(world: World, id: String) -> bool:
	if not world.has_method("market_price"):
		return true
	return int(world.call("market_price", id)) <= int(world.state.shells)


## Chỉ số thẻ bot chọn (07 §9.3): máu < 50% và có thẻ Hồi → Hồi; không thì rút ngẫu nhiên theo **giá trị thẻ** (`card_value`) mũ
## `profile.card_greed` (de 1 = gần như theo `trong_so_bot`; trung_binh/hoan_hao 2 = nghiêng về thẻ hợp build hơn, vẫn ngẫu nhiên để mọi
## kỹ năng đều được thử — 02 §13 đo tỉ lệ thắng theo kỹ năng).
func choose_card(world: World, opts: PackedStringArray) -> int:
	if opts.is_empty():
		return 0
	var low := _hp_ratio(world) < profile.heal_below
	var heal_i := opts.find(Skills.HEAL_CARD)
	if low and heal_i >= 0:
		return heal_i
	var weights := PackedFloat32Array()
	var total := 0.0
	for id in opts:
		var w := pow(card_value(world, id), profile.card_greed) if id != Skills.HEAL_CARD else 0.0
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


## Giá trị một thẻ với build hiện tại: `trong_so_bot` × (1 + thưởng cùng hành mỗi chồng, tối đa 3) × cộng hưởng đã biết
## (Lửa Lan cần nguồn Cháy, Liên Xạ/Bắn Chéo nhân số tia của Đa Tia, Thủy Độn quý hơn khi máu thấp). Đây là mô hình người chơi của bot,
## không phải luật game.
func card_value(world: World, id: String) -> float:
	if id == Skills.HEAL_CARD:
		return 0.0
	var rules := world.rules
	var row: Dictionary = rules.skills.get(id, rules.twins.get(id, {}))
	var v := maxf(0.0, float(row.get("trong_so_bot", row.get("trong_so", 10))))
	var st := world.skills.stacks
	var h := str(row.get("hanh", ""))
	var same := 0
	if h != "" and h != "trung_tinh":
		for k: String in st:
			if Skills.element_of(rules, k) == h:
				same += int(st[k])
	v *= 1.0 + profile.synergy_bonus * float(mini(same, 3))
	# Tương sinh (02 §7.4): thẻ làm đủ một cặp Song Kỹ (dấu "→ Song Kỹ" trên thẻ) đáng hơn; thẻ Song Kỹ (bậc Thần) có trong_so_bot riêng.
	if profile.twin_bonus > 0.0 and rules.skills.has(id) and Skills.completes_twin(rules, st, id) != "":
		v *= 1.0 + profile.twin_bonus
	match id:
		"hoa_lua_lan":
			if not (st.has("hoa_lua_thieu") or st.has("hoa_chim_lac") or st.has("hoa_sat_nung") or st.has("sk_moc_hoa") or st.has("sk_hoa_tho")):
				v *= 0.5
		"sk_thuy_moc":
			if not (st.has("thuy_song_cham") or st.has("sk_kim_thuy") or world.has_relic("tk_chieng_dong")):
				v *= 0.6   # Rừng Ngập Mặn cần nguồn Chậm
		"moc_hoi_xuan", "moc_hut_nhua", "moc_mau_cay", "tho_nui_vung":
			v *= 1.0 + 0.5 * (1.0 - _hp_ratio(world))
		"kim_lien_xa", "kim_ban_cheo":
			if st.has("kim_da_tia"):
				v *= 1.2
		"thuy_ne_don":
			v *= 1.0 + 0.5 * (1.0 - _hp_ratio(world))
	return v


## Đổi thẻ miễn phí: cả ba ô là thẻ Hồi mà máu còn nhiều, hoặc (mức có `reroll_below` > 0) thẻ tốt nhất kém hơn
## `reroll_below` × giá trị trung bình của bể còn lại. Lượt trả phí (quảng cáo/ngọc) bot không dùng.
func _should_reroll(world: World, opts: PackedStringArray) -> bool:
	if world.state.rerolls_free <= 0:
		return false
	if world.state.rerolls_used >= int(RulesData.num(world.rules.player, "doi_the/toi_da", 4.0)):
		return false
	if _hp_ratio(world) < profile.heal_below and opts.has(Skills.HEAL_CARD):
		return false
	var all_heal := true
	var best := 0.0
	for id in opts:
		if id != Skills.HEAL_CARD:
			all_heal = false
			best = maxf(best, card_value(world, id))
	if all_heal:
		return _hp_ratio(world) >= profile.heal_below
	if profile.reroll_below <= 0.0:
		return false
	var pool := Skills.pool(world.rules, world.skills.stacks, world.state.unlocked_skills())
	if pool.size() <= 3:
		return false
	var sum := 0.0
	for id in pool:
		sum += card_value(world, id)
	return best < profile.reroll_below * sum / float(pool.size())


func _hp_ratio(world: World) -> float:
	return float(world.player.hp) / float(maxi(1, world.player.hp_max))
