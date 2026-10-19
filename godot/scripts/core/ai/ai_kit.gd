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
## (vị trí đầu + cuối, nới bán kính) nằm trong lưới và là sàn / nước nông / gai (đi được với mọi quái) → `pos + motion` —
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
	for cy in range(y0, y1 + 1):
		var row := cy * Grid.W
		for cx in range(x0, x1 + 1):
			var t := cells[row + cx]
			if t != Grid.FLOOR and t != Grid.SHALLOW and t != Grid.SPIKE:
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


## Đi `px_per_s` theo một trong các hướng (đầu tiên đi được ≥ 30% quãng), có nhân `enemy.speed_mult()` (Chậm/Trói/Choáng).
## Trả hướng đã đi (ZERO nếu đứng yên / kẹt).
static func walk(enemy: Enemy, world: World, dirs: Array[Vector2], px_per_s: float, min_frac: float = 0.3) -> Vector2:
	return move_first_free(enemy, world, dirs, px_per_s * enemy.speed_mult(), min_frac)


## Một bước đuổi về `target` có tìm đường (không kẹt sau đá / hồ): hướng chính từ `chase_dir`, kẹt thì thử lệch ±45°, ±90°.
## `force_flow` = bỏ lối tắt "thấy thẳng" (AI đặt khi bước trước đi thẳng mà không tiến được). Trả hướng đã đi.
static func chase_step(enemy: Enemy, world: World, target: Vector2, px_per_s: float, force_flow: bool = false) -> Vector2:
	var d := chase_dir(world.grid, enemy.pos, target, enemy.flying, force_flow, enemy.radius)
	if d == Vector2.ZERO:
		enemy.vel = Vector2.ZERO
		return Vector2.ZERO
	return walk(enemy, world, [d, d.rotated(PI * 0.25), d.rotated(-PI * 0.25), d.rotated(PI * 0.5), d.rotated(-PI * 0.5)], px_per_s)


# ---------------------------------------------------------------- tìm đường (docs/07 §8: quái không kẹt tường)
#
# Lưới đi được (`_nav_mask`) và trường khoảng cách BFS tới ô đích (`_flow_field`) là **hàm thuần của nội dung lưới** (ô, cửa mở, bay hay
# không, ô đích) — bộ nhớ đệm tĩnh chỉ để khỏi tính lại, không mang trạng thái: cùng lưới → cùng kết quả ở mọi World / lần phát lại.
# Đệm đầy (> FLOW_CACHE_MAX) thì xóa hết. Một BFS ≈ 100 µs (M1), chỉ chạy khi đường thẳng bị chặn và người chơi sang ô mới.
# `hash(cells)` chỉ là khóa tra nhanh (32 bit, có thể trùng): mục mặt nạ luôn so lại nội dung lưới; mục trường BFS khóa theo **số hiệu mục
# mặt nạ đã xác minh** (`id`, tăng dần, mỗi lần dựng lại mặt nạ ra số mới) → hai lưới trùng băm không bao giờ dùng chung trường BFS.

const FLOW_CACHE_MAX := 512
static var _mask_cache: Dictionary = {}   # khóa lưới → {cells, door, mask, id}
static var _flow_cache: Dictionary = {}   # id mục mặt nạ + ô đích → PackedInt32Array
static var _mask_serial: int = 0


static func clear_nav_cache() -> void:
	_mask_cache.clear()
	_flow_cache.clear()


static func _grid_key(grid: Grid, flying: bool) -> String:
	return "%d|%d|%d" % [hash(grid.cells), 1 if grid.door_open else 0, 1 if flying else 0]


## Mặt nạ chặn đi (1 = chặn) theo `Grid.blocks_walk(c, flying)` cho cả lưới.
static func _nav_mask(grid: Grid, flying: bool) -> PackedByteArray:
	return _nav_entry(grid, flying)["mask"]


## Mục đệm mặt nạ của lưới (đã so lại nội dung ô + cửa): {cells, door, mask, id}.
static func _nav_entry(grid: Grid, flying: bool) -> Dictionary:
	var key := _grid_key(grid, flying)
	var hit: Variant = _mask_cache.get(key)
	if hit is Dictionary and (hit as Dictionary)["cells"] == grid.cells and bool((hit as Dictionary)["door"]) == grid.door_open:
		return hit
	var mask := PackedByteArray()
	mask.resize(Grid.W * Grid.H)
	for y in Grid.H:
		for x in Grid.W:
			mask[y * Grid.W + x] = 1 if grid.blocks_walk(Vector2i(x, y), flying) else 0
	if _mask_cache.size() > FLOW_CACHE_MAX:
		_mask_cache.clear()
	_mask_serial += 1
	var entry := {"cells": grid.cells.duplicate(), "door": grid.door_open, "mask": mask, "id": _mask_serial}
	_mask_cache[key] = entry
	return entry


## Khoảng cách BFS (4 hướng, số ô) từ mọi ô tới `target`; -1 = không tới được / ô chặn.
static func _flow_field(grid: Grid, mask: PackedByteArray, target: Vector2i, flying: bool) -> PackedInt32Array:
	var key := "%d|%d|%d" % [int(_nav_entry(grid, flying)["id"]), target.x, target.y]
	var hit: Variant = _flow_cache.get(key)
	if hit is PackedInt32Array:
		return hit
	var w := Grid.W
	var n := w * Grid.H
	var dist := PackedInt32Array()
	dist.resize(n)
	dist.fill(-1)
	if target.x >= 0 and target.y >= 0 and target.x < w and target.y < Grid.H:
		var q := PackedInt32Array()
		q.resize(n)
		var start := target.y * w + target.x
		dist[start] = 0
		q[0] = start
		var head := 0
		var tail := 1
		while head < tail:
			var cur := q[head]
			head += 1
			var d := dist[cur] + 1
			var x := cur % w
			if x > 0 and dist[cur - 1] < 0 and mask[cur - 1] == 0:
				dist[cur - 1] = d
				q[tail] = cur - 1
				tail += 1
			if x < w - 1 and dist[cur + 1] < 0 and mask[cur + 1] == 0:
				dist[cur + 1] = d
				q[tail] = cur + 1
				tail += 1
			if cur >= w and dist[cur - w] < 0 and mask[cur - w] == 0:
				dist[cur - w] = d
				q[tail] = cur - w
				tail += 1
			if cur + w < n and dist[cur + w] < 0 and mask[cur + w] == 0:
				dist[cur + w] = d
				q[tail] = cur + w
				tail += 1
	if _flow_cache.size() > FLOW_CACHE_MAX:
		_flow_cache.clear()
	_flow_cache[key] = dist
	return dist


static func _blocked_at(mask: PackedByteArray, p: Vector2) -> bool:
	var c := Grid.cell_of(p)
	if c.x < 0 or c.y < 0 or c.x >= Grid.W or c.y >= Grid.H:
		return true
	return mask[c.y * Grid.W + c.x] != 0


## Đoạn a → b không qua ô chặn đi (DDA theo ô, dày `r` sang hai bên — ba tia song song). Dùng để chọn lối tắt "đi thẳng".
static func walk_clear(grid: Grid, a: Vector2, b: Vector2, r: float, flying: bool) -> bool:
	var mask := _nav_mask(grid, flying)
	var d := b - a
	var l := d.length()
	if l < 0.001:
		return not _blocked_at(mask, a)
	var side := Vector2(-d.y, d.x) / l * maxf(0.0, r - 0.5)
	for off: Vector2 in [Vector2.ZERO, side, -side]:
		if not _segment_clear(mask, a + off, b + off):
			return false
	return true


## DDA phủ ô (supercover): mọi ô đoạn thẳng đi qua, kể cả lướt góc.
static func _segment_clear(mask: PackedByteArray, a: Vector2, b: Vector2) -> bool:
	var t := float(Grid.TILE)
	var cx := floori(a.x / t)
	var cy := floori(a.y / t)
	var ex := floori(b.x / t)
	var ey := floori(b.y / t)
	var dx := b.x - a.x
	var dy := b.y - a.y
	var sx := 1 if dx > 0.0 else -1
	var sy := 1 if dy > 0.0 else -1
	var tdx := absf(t / dx) if absf(dx) > 0.000001 else INF
	var tdy := absf(t / dy) if absf(dy) > 0.000001 else INF
	var tmx := ((float(cx + 1) * t - a.x) / dx if dx > 0.0 else (a.x - float(cx) * t) / -dx) if absf(dx) > 0.000001 else INF
	var tmy := ((float(cy + 1) * t - a.y) / dy if dy > 0.0 else (a.y - float(cy) * t) / -dy) if absf(dy) > 0.000001 else INF
	for _guard in 64:
		if cx < 0 or cy < 0 or cx >= Grid.W or cy >= Grid.H or mask[cy * Grid.W + cx] != 0:
			return false
		if (cx == ex and cy == ey) or minf(tmx, tmy) > 1.0:
			return true
		if absf(tmx - tmy) < 0.000001:
			# Qua đúng góc ô: hai ô cạnh góc đều phải trống.
			var nx := cx + sx
			var ny := cy + sy
			if nx < 0 or ny < 0 or nx >= Grid.W or ny >= Grid.H:
				return false
			if mask[cy * Grid.W + nx] != 0 or mask[ny * Grid.W + cx] != 0:
				return false
			cx = nx
			cy = ny
			tmx += tdx
			tmy += tdy
		elif tmx < tmy:
			cx += sx
			tmx += tdx
		else:
			cy += sy
			tmy += tdy
	return true


## Hướng đi để tới `target`: thấy thẳng (walk_clear dày theo HB) → thẳng; không thì theo trường BFS tới ô của `target`: sang ô kề
## (8 hướng; chéo chỉ khi hai ô cạnh đều trống) có khoảng cách nhỏ nhất, nhắm tâm ô đó. Ô đích không tới được → thẳng (lực đẩy tường lo).
static func chase_dir(grid: Grid, from: Vector2, target: Vector2, flying: bool, force_flow: bool = false, r: float = 6.0) -> Vector2:
	var to := target - from
	if to.length_squared() < 0.0001:
		return Vector2.ZERO
	var direct := to.normalized()
	if not force_flow and walk_clear(grid, from, target, r, flying):
		return direct
	var mask := _nav_mask(grid, flying)
	var tc := Grid.cell_of(target)
	var field := _flow_field(grid, mask, tc, flying)
	var c := Grid.cell_of(from)
	if c.x < 0 or c.y < 0 or c.x >= Grid.W or c.y >= Grid.H:
		return direct
	var d0 := field[c.y * Grid.W + c.x]
	if d0 <= 0:
		return direct
	var best := Vector2i(-1, -1)
	var best_d := d0
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			if ox == 0 and oy == 0:
				continue
			var n := Vector2i(c.x + ox, c.y + oy)
			if n.x < 0 or n.y < 0 or n.x >= Grid.W or n.y >= Grid.H:
				continue
			var nd := field[n.y * Grid.W + n.x]
			if nd < 0:
				continue
			if ox != 0 and oy != 0 and (mask[c.y * Grid.W + n.x] != 0 or mask[n.y * Grid.W + c.x] != 0):
				continue
			# Khoảng nhỏ nhất thắng (ô chéo thường nhỏ hơn ô thẳng 1 → đi tắt); hòa thì giữ ô xét trước (thứ tự cố định).
			if nd < best_d:
				best_d = nd
				best = n
	if best.x < 0:
		return direct
	var aim := Grid.cell_center(best) - from
	if aim.length_squared() < 0.0001:
		return direct
	return aim.normalized()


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


# ---------------------------------------------------------------- báo trước (Telegraph chỉ có sẵn ring/line)

## Quạt: đỉnh `p_pos`, hướng `p_dir`, **nửa góc** `half_angle` (rad), bán kính `p_length`.
static func fan_telegraph(p_pos: Vector2, p_dir: Vector2, half_angle: float, p_length: float, seconds: float, owner: int, dmg: float) -> Telegraph:
	var t := Telegraph.new()
	t.kind = Telegraph.FAN
	t.pos = p_pos
	t.dir = p_dir.normalized() if p_dir.length_squared() > 0.0001 else Vector2.DOWN
	t.angle = half_angle
	t.length = p_length
	t.radius = p_length
	t.time_total = seconds
	t.time_left = seconds
	t.owner_uid = owner
	t.damage = dmg
	return t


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
static func move_first_free(enemy: Enemy, world: World, dirs: Array[Vector2], px_per_s: float, min_frac: float = 0.5) -> Vector2:
	var stepd := px_per_s * World.DT
	if stepd <= 0.0:
		enemy.vel = Vector2.ZERO
		return Vector2.ZERO
	var old := enemy.pos
	for d in dirs:
		if d == Vector2.ZERO:
			continue
		var n := d.normalized()
		var np := move_circle_fast(world.grid, old, n * stepd, enemy.radius, enemy.flying)
		if (np - old).dot(n) >= stepd * min_frac:
			enemy.pos = np
			enemy.vel = (np - old) / World.DT
			enemy.facing = n
			return n
	enemy.vel = Vector2.ZERO
	return Vector2.ZERO
