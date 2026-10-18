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
