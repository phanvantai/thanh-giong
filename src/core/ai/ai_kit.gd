class_name AIKit
extends RefCounted
## Hàm dùng chung cho 9 kiểu AI quái (luồng B, docs/07 §8). Thuần, tất định: không RNG riêng (RNG truyền vào là
## `world.rng.ai`), không Node, không thời gian thật. Không phải một kiểu AI (EnemyAI.create("ai_kit") rơi về lớp nền).


## Đọc tham số AI: `params[key]` nếu có, không thì `fallback`.
static func param(params: Dictionary, key: String, fallback: Variant) -> Variant:
	return params[key] if params.has(key) else fallback


## Số bước ngẫu nhiên trong [a, b] giây (rng = world.rng.ai).
static func random_steps(rng: RandomNumberGenerator, range_s: Variant, fallback_s: float) -> int:
	if range_s is Array and (range_s as Array).size() >= 2:
		var lo := World.steps(float(range_s[0]))
		var hi := World.steps(float(range_s[1]))
		return rng.randi_range(mini(lo, hi), maxi(lo, hi))
	return World.steps(fallback_s)


## Độ lệch điểm neo trong khung hình so với `Enemy.pos` theo quy ước luồng D (assets/khung_hinh.json):
## khung vẽ nhìn phải, điểm `tam` của khung trùng `pos`; nhìn trái thì lật: x_lật = khung_rộng − 1 − x.
static func frame_offset(anchor: Variant, center: Variant, frame: Variant, facing_left: bool) -> Vector2:
	if not (anchor is Array and center is Array) or (anchor as Array).size() < 2 or (center as Array).size() < 2:
		return Vector2.ZERO
	var ax := float(anchor[0])
	if facing_left:
		var w := float(frame[0]) if frame is Array and (frame as Array).size() >= 1 else 16.0
		ax = w - 1.0 - ax
	return Vector2(ax - float(center[0]), float(anchor[1]) - float(center[1]))


## Điểm sinh đạn của quái: `pos` + neo khung. Neo nằm trong tường hoặc bị tường che (quái sát tường) → dùng `pos`.
static func muzzle_point(enemy: Enemy, world: World, params: Dictionary, facing_left: bool) -> Vector2:
	var off := frame_offset(params.get("neo_ban"), params.get("tam"), params.get("khung"), facing_left)
	if off == Vector2.ZERO:
		return enemy.pos
	var p := enemy.pos + off
	if world.grid.blocks_bullet(Grid.cell_of(p)) or not world.grid.line_of_sight(enemy.pos, p):
		return enemy.pos
	return p


## Khoảng từ `from` theo `dir` tới ô chặn đạn đầu tiên (bước 2 px), tối đa `max_len`.
static func ray_length(grid: Grid, from: Vector2, dir: Vector2, max_len: float) -> float:
	var d := dir.normalized()
	var dist := 0.0
	while dist < max_len:
		var nd := minf(dist + 2.0, max_len)
		if grid.blocks_bullet(Grid.cell_of(from + d * nd)):
			return dist
		dist = nd
	return max_len


## n hướng xòe quạt quanh `dir`, cách nhau `spacing_deg` độ. n lẻ → đối xứng, viên giữa đúng `dir`.
## n chẵn: `side` = 0 → đối xứng (không viên nào trên `dir` — khe giữa rộng, người chơi đứng yên có thể lọt); `side` = ±1 →
## một viên **đúng `dir`**, phần lệch nửa khe dồn về bên `side` (+1 = góc dương, theo chiều kim đồng hồ trên màn hình y hướng xuống),
## vd. n = 2, side = +1 → góc 0 và +spacing. Quạt hướng vào người chơi nên dùng side ≠ 0 (đứng yên vẫn trúng).
static func fan_dirs(dir: Vector2, n: int, spacing_deg: float, side: int = 0) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var base := dir.normalized()
	var m := maxi(1, n)
	var shift := 0.0
	if m % 2 == 0 and side != 0:
		shift = 0.5 * float(signi(side))
	for i in m:
		var k := float(i) - float(m - 1) * 0.5 + shift
		out.append(base.rotated(deg_to_rad(spacing_deg * k)) if k != 0.0 else base)
	return out


## Số viên thêm mỗi loạt (quạt) cho Tinh Anh (02 §8: "+1 viên (quạt)"). Đọc `ngan_sach.json` `tinh_anh/them_vien_quat`, mặc định 1.
static func elite_extra_fan(enemy: Enemy, world: World) -> int:
	if not enemy.elite:
		return 0
	return int(world.rules.b("tinh_anh/them_vien_quat", 1.0))


## Như `Grid.move_circle` nhưng nhanh khi quanh đường đi chắc chắn trống: bước ≤ 4 px (một phần) và mọi ô trong hộp bao
## (vị trí đầu + cuối, nới bán kính) nằm trong lưới và không bao giờ chặn loại quái này (`Grid.CLEAR_WALK` / `CLEAR_FLY`, như
## `Grid._box_clear`) → `pos + motion` —
## **đúng bằng** kết quả move_circle (nó cộng x rồi y, không có ô nào để đẩy). Gặp ô khác (kể cả ô đi được như cửa mở) thì gọi
## move_circle. (move_circle ≈ 9 µs/lần trên M1 — 12 quái × 60 bước/s là đáng kể.)
static func move_circle_fast(grid: Grid, pos: Vector2, motion: Vector2, r: float, flying: bool) -> Vector2:
	if absf(motion.x) > 4.0 or absf(motion.y) > 4.0:
		return grid.move_circle(pos, motion, r, flying)
	var dest := pos + motion
	var x0 := floori((minf(pos.x, dest.x) - r) / Grid.TILE)
	var y0 := floori((minf(pos.y, dest.y) - r) / Grid.TILE)
	var x1 := floori((maxf(pos.x, dest.x) + r) / Grid.TILE)
	var y1 := floori((maxf(pos.y, dest.y) + r) / Grid.TILE)
	if x0 < 0 or y0 < 0 or x1 >= Grid.W or y1 >= Grid.H:
		return grid.move_circle(pos, motion, r, flying)
	var cells := grid.cells
	var clear := Grid.CLEAR_FLY if flying else Grid.CLEAR_WALK
	for cy in range(y0, y1 + 1):
		var row := cy * Grid.W
		for cx in range(x0, x1 + 1):
			if clear[cells[row + cx]] == 0:
				return grid.move_circle(pos, motion, r, flying)
	return dest


## Số viên thêm mỗi loạt tỏa tròn cho Tinh Anh (02 §8: "+4 viên (tỏa tròn)"). `ngan_sach.json` `tinh_anh/them_vien_toa`, mặc định 4.
static func elite_extra_ring(enemy: Enemy, world: World) -> int:
	if not enemy.elite:
		return 0
	return int(world.rules.b("tinh_anh/them_vien_toa", 4.0))


## Nhịp đếm hồi theo Chậm/Choáng (02 §4.4): cộng `enemy.tempo_mult()` vào bộ tích `acc` (trạng thái của AI, có trong băm), trả
## [số bước đếm được trong bước này, acc mới]. Không Chậm → luôn 1 bước, acc giữ 0 (diễn biến y như đếm thẳng từng bước).
## Chỉ dùng cho **hồi / nghỉ** giữa các đòn; thời gian báo trước (ngắm, sáng lên, vạch húc) luôn theo bước thật để khớp Telegraph.
static func tempo_ticks(enemy: Enemy, acc: float) -> Array:
	var a := acc + enemy.tempo_mult()
	var n := floori(a)
	return [n, a - float(n)]


## = `tempo_ticks(enemy, acc)[0]` không cấp phát mảng (mỗi quái mỗi bước). Dùng cặp với `tempo_frac` (gọi cả hai với acc **cũ**):
##   var tk0 := AIKit.tempo_n(enemy, tempo_acc)
##   tempo_acc = AIKit.tempo_frac(enemy, tempo_acc)
static func tempo_n(enemy: Enemy, acc: float) -> int:
	return floori(acc + enemy.tempo_mult())


## = `tempo_ticks(enemy, acc)[1]` (acc mới).
static func tempo_frac(enemy: Enemy, acc: float) -> float:
	var a := acc + enemy.tempo_mult()
	return a - float(floori(a))


## Đi `px_per_s` theo một trong các hướng (đầu tiên đi được ≥ 30% quãng), có nhân `enemy.speed_mult()` (Chậm/Trói/Choáng).
## Trả hướng đã đi (ZERO nếu đứng yên / kẹt).
## `safe_from`: như `move_first_free` (hướng phụ không bước lên gai).
static func walk(enemy: Enemy, world: World, dirs: Array[Vector2], px_per_s: float, min_frac: float = 0.3, safe_from: int = 1 << 30) -> Vector2:
	return move_first_free(enemy, world, dirs, px_per_s * enemy.speed_mult(), min_frac, safe_from)


## Một bước đuổi về `target` theo trường dòng của lõi (`world.nav`, API §15): hướng chính từ `nav_dir`, kẹt thì thử lệch ±45°, ±90°.
## `force_flow` = bỏ lối tắt "thấy thẳng" (AI đặt khi bước trước đi thẳng mà không tiến được). `rush` = quái lao/húc (Ốc Con, Cá Kiếm):
## thấy thẳng thì lao thẳng **cả qua gai / lưới** (THIET_KE_MAN §3.4, §7.3: người chơi dụ chúng vào gai, cọc). Trả hướng đã đi.
static func chase_step(enemy: Enemy, world: World, target: Vector2, px_per_s: float, force_flow: bool = false, rush: bool = false) -> Vector2:
	var d := nav_dir(world, enemy.pos, target, enemy.flying, enemy.radius, force_flow, rush)
	if d == Vector2.ZERO:
		enemy.vel = Vector2.ZERO
		return Vector2.ZERO
	return walk_fan(enemy, world, d, px_per_s, 0.3, 1 << 30 if rush else 1)


## = `walk(enemy, world, [d, d.rotated(PI * 0.25), d.rotated(-PI * 0.25), d.rotated(PI * 0.5), d.rotated(-PI * 0.5)], ...)` nhưng
## hướng lệch chỉ tính khi hướng trước không đi được (`rotated` thuần → cùng kết quả, khỏi cấp phát mảng 5 hướng mỗi quái mỗi bước).
static func walk_fan(enemy: Enemy, world: World, d: Vector2, px_per_s: float, min_frac: float = 0.3, safe_from: int = 1 << 30) -> Vector2:
	var stepd := px_per_s * enemy.speed_mult() * World.DT
	if stepd <= 0.0:
		enemy.vel = Vector2.ZERO
		return Vector2.ZERO
	var old := enemy.pos
	var g := world.grid
	var guard := not enemy.flying and safe_from < 5 and not g.is_hazard(Grid.cell_of(old))
	for i in 5:
		var di := d
		match i:
			1:
				di = d.rotated(PI * 0.25)
			2:
				di = d.rotated(-PI * 0.25)
			3:
				di = d.rotated(PI * 0.5)
			4:
				di = d.rotated(-PI * 0.5)
		if di == Vector2.ZERO:
			continue
		var n := di.normalized()
		var np := move_circle_fast(g, old, n * stepd, enemy.radius, enemy.flying)
		if guard and i >= safe_from and g.is_hazard(Grid.cell_of(np)):
			continue
		if (np - old).dot(n) >= stepd * min_frac:
			enemy.pos = np
			enemy.vel = (np - old) / World.DT
			enemy.facing = n
			return n
	enemy.vel = Vector2.ZERO
	return Vector2.ZERO


# ---------------------------------------------------------------- tìm đường (docs/07 §8, THIET_KE_MAN §7.3: quái không kẹt tường)
#
# Một trường dòng duy nhất: `world.nav` (NavField của luồng A — Dial có trọng số: sàn 1, nước nông / lưới / triều dâng 2, gai 6; đệm theo
# `grid.version` nên vò vỡ, lưới rách, cửa mở, triều lên/rút là trường dựng lại). AI chỉ chọn **lối tắt** và **đích**:
# - quái đi bộ thường (Tôm Binh, Cua Đá, Ốc Mượn Hồn): thấy thẳng qua ô chi phí ≤ chậm (không qua gai) → thẳng; không thì theo trường
#   → **tránh gai** (bước lên gai mất máu khi `vat_the.gai.bat_quai` = 1), chịu đi qua lưới / nước nông nếu đường vòng dài hơn.
# - quái lao/húc (`rush`): thấy thẳng qua mọi ô đi được (kể cả gai, lưới) → thẳng; bị đá/hồ/cọc che thì theo trường như quái thường.
# - quái bay (Sứa Lửa; Thuồng Luồng khi lặn): trường bay (nước, gai, cọc không chặn; đá, vò, sò chặn).
# - quái bắn không có đường bắn: `shoot_spot_dir` — trường đa nguồn tới các ô có đường bắn tới người chơi ở [gần, xa] px.

const RUSH_MAX_COST := 255

# Đệm một mục cho `shoot_spot_dir` (hàm thuần của lưới + ô người chơi + dải khoảng cách): khóa gồm id + phiên bản lưới, nên World khác /
# lưới đổi là tính lại; dùng chung cho mọi Tôm Binh trong bước. Không vào băm (dẫn xuất), không đổi diễn biến (test).
static var _spot_key: String = ""
static var _spot_field: PackedInt32Array = PackedInt32Array()
# Thành phần của `_spot_key` (so thẳng trước — khỏi dựng chuỗi "%d|...|%.2f" mỗi quái mỗi bước; cùng giá trị → cùng chuỗi → cùng nhánh).
static var _spot_valid: bool = false
static var _spot_gid: int = 0
static var _spot_ver: int = 0
static var _spot_fly: bool = false
static var _spot_tc: Vector2i = Vector2i.ZERO
static var _spot_near: float = 0.0
static var _spot_far: float = 0.0


## Hướng đơn vị để tới `target` (ZERO nếu trùng điểm). Xem đầu mục: lối tắt theo `rush`, còn lại theo `world.nav.dir_toward`.
static func nav_dir(world: World, from: Vector2, target: Vector2, flying: bool, r: float = 6.0, force_flow: bool = false,
		rush: bool = false) -> Vector2:
	var to := target - from
	if to.length_squared() < 0.0001:
		return Vector2.ZERO
	var nav := world.nav
	if rush and not force_flow:
		if NavField.clear_line(nav.costs(world.grid, flying), from, target, r, RUSH_MAX_COST):
			return to.normalized()
		# Lối tắt thường (`clear_line(..., nav.slow_cost)`) chặt hơn lối RUSH_MAX_COST (ô chi phí là byte ≤ 255) → vừa hỏng thì chắc chắn
		# hỏng: bỏ lần duyệt thứ hai (cùng kết quả).
		return nav.dir_toward(world.grid, from, target, flying, r, false)
	return nav.dir_toward(world.grid, from, target, flying, r, not force_flow)


## Quái bắn bị che (THIET_KE_MAN §7.3): hướng tới ô gần nhất (theo trường dòng) có **đường bắn** tới tâm ô `tc` (ô người chơi) và cách
## tâm đó trong [`near`, `far`] px, ô đứng được và không đắt hơn ô chậm (không đứng trên gai). Không có ô nào như thế / đã đứng ở ô như
## thế → ZERO (bên gọi tự đuổi theo trường / đi ngang). Một lần dựng ≈ 0,3–0,7 ms (đường bắn ~100 ô + trường đa nguồn) → bên gọi nên giữ
## `tc` cố định một nhịp (ShooterAI: lấy ô người chơi mỗi `SPOT_RETARGET_STEPS` bước, mọi Tôm Binh cùng nhịp → dùng chung một mục đệm).
static func shoot_spot_dir(world: World, enemy: Enemy, tc: Vector2i, near: float, far: float) -> Vector2:
	var grid := world.grid
	var nav := world.nav
	var cost := nav.costs(grid, enemy.flying)
	var gid := grid.get_instance_id()
	var same := _spot_valid and gid == _spot_gid and grid.version == _spot_ver and enemy.flying == _spot_fly and tc == _spot_tc \
		and near == _spot_near and far == _spot_far
	var key := ""
	if not same:
		key = "%d|%d|%d|%d|%d|%.2f|%.2f" % [gid, grid.version, 1 if enemy.flying else 0, tc.x, tc.y, near, far]
		same = key == _spot_key
		_spot_valid = true
		_spot_gid = gid
		_spot_ver = grid.version
		_spot_fly = enemy.flying
		_spot_tc = tc
		_spot_near = near
		_spot_far = far
	if not same:
		var spots: Array[Vector2i] = []
		var tcen := Grid.cell_center(tc)
		var lo2 := maxf(0.0, near) * maxf(0.0, near)
		var hi2 := far * far
		var reach := ceili(far / Grid.TILE) + 1   # chỉ duyệt hộp bao vòng `far` quanh ô đích
		for y in range(maxi(0, tc.y - reach), mini(Grid.H, tc.y + reach + 1)):
			var dy := float((y - tc.y) * Grid.TILE)
			for x in range(maxi(0, tc.x - reach), mini(Grid.W, tc.x + reach + 1)):
				var v := cost[y * Grid.W + x]
				if v == 0 or v > nav.slow_cost:
					continue
				var dx := float((x - tc.x) * Grid.TILE)
				var d2 := dx * dx + dy * dy
				if d2 < lo2 or d2 > hi2:
					continue
				if grid.line_of_sight(Vector2(tcen.x + dx, tcen.y + dy), tcen):
					spots.append(Vector2i(x, y))
		_spot_field = nav.field_multi(grid, spots, enemy.flying) if not spots.is_empty() else PackedInt32Array()
		_spot_key = key
	if _spot_field.is_empty():
		return Vector2.ZERO
	var c0 := Grid.cell_of(enemy.pos)
	if c0.x < 0 or c0.y < 0 or c0.x >= Grid.W or c0.y >= Grid.H:
		return Vector2.ZERO
	var d0 := _spot_field[c0.y * Grid.W + c0.x]
	if d0 == 0:
		return Vector2.ZERO
	if d0 < 0:
		d0 = 1 << 30
	var best := NavField.next_cell(_spot_field, cost, c0, d0, nav.slow_cost)
	if best.x < 0:
		return Vector2.ZERO
	var aim := Grid.cell_center(best) - enemy.pos
	return aim.normalized() if aim.length_squared() > 0.0001 else Vector2.ZERO


## Bỏ đệm ô bắn của `shoot_spot_dir` (dẫn xuất, không vào băm). Trường dòng nằm ở `world.nav` (bỏ bằng `world.nav.invalidate()`).
## Không đổi diễn biến (test_bo_dem_tim_duong_khong_doi_dien_bien, test_tat_dinh_tren_so_do_co_vat).
static func clear_spot_cache() -> void:
	_spot_key = ""
	_spot_field = PackedInt32Array()
	_spot_valid = false


## Khoảng đi được từ `from` theo `dir` (bước 2 px, hình tròn bán kính r va như `Enemy.move`), tối đa `max_len` — vạch húc Cá Kiếm.
static func walk_ray_length(grid: Grid, from: Vector2, dir: Vector2, max_len: float, r: float, flying: bool) -> float:
	var d := dir.normalized()
	var dist := 0.0
	while dist < max_len:
		var nd := minf(dist + 2.0, max_len)
		if grid.circle_blocked(from + d * nd, r, flying):
			return dist
		dist = nd
	return max_len


# ---------------------------------------------------------------- báo trước (tạo: `Telegraph.ring/line/fan/band` của lõi)

## Điểm p (hitbox hb) có nằm trong vòng / quạt không — cùng hình học với `BotBrain._telegraph_clearance` (bot né đúng vùng bị đánh).
static func in_ring(p: Vector2, hb: float, center: Vector2, r: float) -> bool:
	return p.distance_to(center) <= r + hb


static func in_fan(p: Vector2, hb: float, apex: Vector2, dir: Vector2, half_angle: float, length: float) -> bool:
	var local := p - apex
	var dist := local.length()
	if dist > length + hb:
		return false
	if dist <= hb:
		return true
	var ang := absf(dir.angle_to(local))
	return ang <= half_angle or (ang - half_angle) * dist <= hb


## Thử đi một bước theo lần lượt các hướng; nhận hướng đầu tiên đi được ≥ `min_frac` quãng dự kiến. Trả hướng đã đi
## (Vector2.ZERO nếu kẹt hết — khi đó quái đứng yên). Hướng thử không đi được không làm đổi trạng thái quái.
## Mỗi hướng thử tốn một `move_circle`; hướng nhận thì ghi thẳng kết quả (như `Enemy.move`, không tính lại).
## `safe_from`: hướng thứ `safe_from` trở đi (hướng phụ: lệch, đi ngang, lùi) bị bỏ nếu đưa tâm quái đi bộ **từ ô không gai lên ô gai**
## (THIET_KE_MAN §3.4: quái đi bộ tránh gai; hướng chính từ trường dòng đã tính chi phí gai nên không lọc). Mặc định: không lọc.
static func move_first_free(enemy: Enemy, world: World, dirs: Array[Vector2], px_per_s: float, min_frac: float = 0.5,
		safe_from: int = 1 << 30) -> Vector2:
	var stepd := px_per_s * World.DT
	if stepd <= 0.0:
		enemy.vel = Vector2.ZERO
		return Vector2.ZERO
	var old := enemy.pos
	var g := world.grid
	var guard := not enemy.flying and safe_from < dirs.size() and not g.is_hazard(Grid.cell_of(old))
	for i in dirs.size():
		var d := dirs[i]
		if d == Vector2.ZERO:
			continue
		var n := d.normalized()
		var np := move_circle_fast(g, old, n * stepd, enemy.radius, enemy.flying)
		if guard and i >= safe_from and g.is_hazard(Grid.cell_of(np)):
			continue
		if (np - old).dot(n) >= stepd * min_frac:
			enemy.pos = np
			enemy.vel = (np - old) / World.DT
			enemy.facing = n
			return n
	enemy.vel = Vector2.ZERO
	return Vector2.ZERO


## = `move_first_free(enemy, world, [fwd, fwd.rotated(tilt), fwd.rotated(-tilt), side, -side], px_per_s, min_frac, safe_from)`, hướng
## lệch chỉ tính khi cần (Tôm Binh tiến theo trường dòng mỗi bước).
static func move_fwd_tilt_side(enemy: Enemy, world: World, fwd: Vector2, tilt: float, side: Vector2, px_per_s: float,
		min_frac: float = 0.5, safe_from: int = 1 << 30) -> Vector2:
	var stepd := px_per_s * World.DT
	if stepd <= 0.0:
		enemy.vel = Vector2.ZERO
		return Vector2.ZERO
	var old := enemy.pos
	var g := world.grid
	var guard := not enemy.flying and safe_from < 5 and not g.is_hazard(Grid.cell_of(old))
	for i in 5:
		var di := fwd
		match i:
			1:
				di = fwd.rotated(tilt)
			2:
				di = fwd.rotated(-tilt)
			3:
				di = side
			4:
				di = -side
		if di == Vector2.ZERO:
			continue
		var n := di.normalized()
		var np := move_circle_fast(g, old, n * stepd, enemy.radius, enemy.flying)
		if guard and i >= safe_from and g.is_hazard(Grid.cell_of(np)):
			continue
		if (np - old).dot(n) >= stepd * min_frac:
			enemy.pos = np
			enemy.vel = (np - old) / World.DT
			enemy.facing = n
			return n
	enemy.vel = Vector2.ZERO
	return Vector2.ZERO


# ---------------------------------------------------------------- hồi chạm thân + lùi lại (lượt thử 3, 19/10)
#
# Báo cáo người chơi thử 2 lượt 3: bot `de` bị `oc_con:cham` 46 lần, `oc_muon_hon:cham` 39 lần (kết liễu 4 lượt) — quái bò dính vào
# người, hết bất tử 0,6 s là chạm tiếp, người mới không thấy mình làm sai gì. Cách sửa (như Cua kẹp xong thì nghỉ): chạm trúng một lần
# → quái **tắt chạm** `hoi_cham` giây (0,8 s) và **lùi lại** `lui_cham` giây ở `toc_lui` px/s (ra xa người chơi, quay mặt về người
# chơi), rồi đuổi tiếp. Người chơi thấy rõ "bị cắn một cái, nó bật ra" và có khoảng trống để chạy / bắn.
# Mỗi quái một đối tượng (thành viên của AI), đếm theo bước thật (không theo tempo). `hoi_cham` = 0 → tắt cơ chế.

class ContactRecoil extends RefCounted:
	var cd_steps: int = 0                 # > 0: đang tắt chạm
	var recoil_steps: int = 0             # > 0: đang lùi
	var recoil_dir: Vector2 = Vector2.ZERO
	var cd_total: int = 48
	var recoil_total: int = 18
	var recoil_speed: float = 60.0

	## Đọc `hoi_cham` s, `lui_cham` s, `toc_lui` px/s từ tham số AI (mặc định 0,8 / 0,3 / 60).
	func configure(params: Dictionary) -> void:
		cd_total = World.steps(float(AIKit.param(params, "hoi_cham", 0.8)))
		recoil_total = World.steps(float(AIKit.param(params, "lui_cham", 0.3)))
		recoil_speed = float(AIKit.param(params, "toc_lui", 60.0))

	## Gọi từ `EnemyAI.on_contact_hit`.
	func on_hit(enemy: Enemy, world: World) -> void:
		if cd_total <= 0:
			return
		cd_steps = cd_total
		enemy.contact_enabled = false
		recoil_steps = recoil_total
		var away := enemy.pos - world.player.pos
		recoil_dir = away.normalized() if away.length_squared() > 0.0001 else -enemy.facing.normalized()

	func is_recoiling() -> bool:
		return recoil_steps > 0

	## Mỗi bước AI (đầu `tick`). Trả true nếu bước này quái đang lùi (AI bỏ phần di chuyển của mình).
	func tick(enemy: Enemy, world: World) -> bool:
		if cd_steps > 0:
			cd_steps -= 1
			if cd_steps == 0:
				enemy.contact_enabled = true
		if recoil_steps <= 0:
			return false
		recoil_steps -= 1
		var d := recoil_dir
		AIKit.walk_fan(enemy, world, d, recoil_speed, 0.3, 1)
		var to_p := world.player.pos - enemy.pos
		if to_p.length_squared() > 0.0001:
			enemy.facing = to_p.normalized()
		enemy.anim = "walk"
		return true

	func hash_parts() -> Array:
		return [cd_steps, recoil_steps, recoil_dir]
