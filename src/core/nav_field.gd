class_name NavField
extends RefCounted
## Trường dòng cho quái đi bộ (THIET_KE_MAN §7.3, docs/06 §0.3, docs/07 §8): khoảng cách có trọng số từ **mọi ô** tới ô đích, một lần cho cả
## phòng, quái chỉ việc bước sang ô kề có giá trị nhỏ nhất → không kẹt sau vật cản lõm (thân thuyền chéo, vòng san hô, phễu cọc).
##
## - Lưới 4 hướng, chi phí ô `Grid.walk_cost`: sàn 1, nước nông / lưới / triều đang dâng `chi_phi_cham` (2), gai `chi_phi_gai` (6), ô chặn = không đi.
##   Quái bay: mọi ô không chặn bay = 1. Thuật toán Dial (thùng theo khoảng cách nguyên) → tất định, chỉ số nguyên.
## - Bước đi: sang 1 trong 8 ô kề có giá trị nhỏ nhất (chéo chỉ khi hai ô cạnh đều không chặn), nhắm tâm ô đó; hòa thì ô xét trước thắng
##   (thứ tự cố định). Thấy thẳng (dải dày theo bán kính quái, mọi ô chi phí ≤ chậm) thì đi thẳng.
## - **Hàm thuần của lưới**: kết quả chỉ phụ thuộc nội dung `grid` (ô, cửa, triều) + ô đích + bay hay không. Đệm theo `grid.version` (tăng mỗi
##   khi vò vỡ, lưới rách, cửa mở, triều lên/rút) → vật cản đổi là trường dựng lại ngay ở lần hỏi sau. Không nằm trong băm (dẫn xuất).
## - Mỗi World có một bản (`world.nav`); dựng một trường ≈ 50–100 µs. Đệm tối đa `CACHE_MAX` trường mỗi phiên bản lưới.
##
## Dùng (luồng B, AI quái đi bộ):
##   var d := world.nav.dir_toward(world.grid, enemy.pos, target, enemy.flying, enemy.radius)   # hướng đơn vị, ZERO nếu đã tới ô đích
##   var f := world.nav.field(world.grid, Grid.cell_of(world.player.pos), false)              # PackedInt32Array, -1 = không tới được
##   var g := world.nav.field_multi(world.grid, cells, false)    # đa nguồn: vd. các ô có đường bắn tới người chơi ở 64–120 px (quái bắn)

const CACHE_MAX := 48
const DIRS8: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0),
	Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1)]

## Chi phí ô chậm / gai (đọc `vat_the.json › truong_dong` qua `configure`; mặc định = THIET_KE_MAN §7.3).
var slow_cost: int = 2
var spike_cost: int = 6

var _version: int = -1
var _grid_id: int = 0
var _cost_walk: PackedByteArray = PackedByteArray()
var _cost_fly: PackedByteArray = PackedByteArray()
var _fields: Dictionary = {}       # field_key(f, x, y) (int) → PackedInt32Array
var builds: int = 0                # số trường đã dựng (đo hiệu năng, test)


## Đọc chi phí từ dữ liệu (World gọi lúc khởi tạo).
func configure(rules: RulesData) -> void:
	if rules == null:
		return
	slow_cost = maxi(1, int(rules.prop("truong_dong/chi_phi_cham", 2.0)))
	spike_cost = maxi(1, int(rules.prop("truong_dong/chi_phi_gai", 6.0)))
	_version = -1


## Bỏ mọi trường đã đệm (đổi lưới mới: RoomRunner dựng phòng).
func invalidate() -> void:
	_version = -1
	_fields.clear()


func _sync(grid: Grid) -> void:
	var gid := grid.get_instance_id()
	if gid == _grid_id and grid.version == _version:
		return
	_grid_id = gid
	_version = grid.version
	_fields.clear()
	var n := Grid.W * Grid.H
	_cost_walk.resize(n)
	_cost_fly.resize(n)
	# = `grid.walk_cost(c, false / true, slow_cost, spike_cost)` từng ô, viết thẳng theo bảng `Grid.WALK_BLOCK` (một lần dựng lại mỗi
	# phiên bản lưới — triều lên/rút, vò vỡ, cửa mở; bản gọi hàm ≈ 0,5 ms). test_chi_phi_truong_dong_khop_walk_cost kiểm khớp.
	var cells := grid.cells
	var door := grid.door_open
	var wet := grid.tide_wet
	for i in n:
		var t: int = cells[i]
		var k: int = Grid.WALK_BLOCK[t]
		var shut := k == 3 and not door
		if k == 1 or shut:
			_cost_walk[i] = 0
			_cost_fly[i] = 0
			continue
		_cost_fly[i] = 1
		if k == 2:
			_cost_walk[i] = 0
		elif t == Grid.SHALLOW or t == Grid.NET:
			_cost_walk[i] = slow_cost
		elif t == Grid.TIDE:
			_cost_walk[i] = slow_cost if wet else 1
		elif t == Grid.SPIKE or t == Grid.TRAP:
			_cost_walk[i] = spike_cost
		else:
			_cost_walk[i] = 1


## Mảng chi phí ô hiện tại (0 = chặn) — chỉ đọc.
func costs(grid: Grid, flying: bool) -> PackedByteArray:
	_sync(grid)
	return _cost_fly if flying else _cost_walk


## Trường khoảng cách có trọng số từ mọi ô tới `target` (−1 = không tới được / ô chặn). Đệm theo phiên bản lưới.
func field(grid: Grid, target: Vector2i, flying: bool) -> PackedInt32Array:
	_sync(grid)
	var key := field_key(flying, target)
	var hit: Variant = _fields.get(key)
	if hit is PackedInt32Array:
		return hit
	var srcs: Array[Vector2i] = [target]
	var f := _build(_cost_fly if flying else _cost_walk, srcs)
	if _fields.size() >= CACHE_MAX:
		_fields.clear()
	_fields[key] = f
	return f


## Khóa đệm trường (thay chuỗi "f|x|y" — khỏi cấp phát chuỗi mỗi lần hỏi): một int duy nhất cho mỗi (bay, x, y) với |x|, |y| < 2^19.
static func field_key(flying: bool, target: Vector2i) -> int:
	return ((1 if flying else 0) << 40) | ((target.y + (1 << 19)) << 20) | (target.x + (1 << 19))


## Trường đa nguồn: khoảng cách tới ô gần nhất trong `targets` (không đệm — bên gọi tự giữ nếu cần).
func field_multi(grid: Grid, targets: Array[Vector2i], flying: bool) -> PackedInt32Array:
	_sync(grid)
	return _build(_cost_fly if flying else _cost_walk, targets)


## Dial: thùng theo khoảng cách (chi phí ô 1..spike_cost), mỗi thùng là danh sách móc nối trong hai mảng phẳng (`head` theo khoảng cách,
## `node_cell / node_next` theo mục, cấp sẵn đủ chỗ) — không mảng con nào phải chép. Nguồn nằm trên ô chặn vẫn được nhận (người chơi đứng
## sát tường). Kết quả là khoảng cách ngắn nhất (duy nhất) nên không phụ thuộc thứ tự duyệt trong thùng: duyệt thẳng ngăn xếp móc nối,
## bốn ô kề viết thẳng (đo: ≈ 2× nhanh hơn bản `match` + mảng `order`; test_truong_dong_khop_ban_goc so với bản gốc).
func _build(cost: PackedByteArray, targets: Array[Vector2i]) -> PackedInt32Array:
	builds += 1
	var w := Grid.W
	var n := w * Grid.H
	var dist := PackedInt32Array()
	dist.resize(n)
	dist.fill(-1)
	var head := PackedInt32Array()
	head.resize(n * maxi(slow_cost, spike_cost) + 2)
	head.fill(-1)
	# Mỗi lần đẩy là một lần giảm dist của ô, qua một trong ≤ 4 cạnh vào → ≤ 4n + số nguồn.
	var cap := 4 * n + targets.size() + 1
	var node_cell := PackedInt32Array()
	node_cell.resize(cap)
	var node_next := PackedInt32Array()
	node_next.resize(cap)
	var nc := 0
	var max_d := 0
	for t in targets:
		if t.x < 0 or t.y < 0 or t.x >= w or t.y >= Grid.H:
			continue
		var i := t.y * w + t.x
		if dist[i] == 0:
			continue
		dist[i] = 0
		node_cell[nc] = i
		node_next[nc] = head[0]
		head[0] = nc
		nc += 1
	var d := 0
	while d <= max_d:
		var k := head[d]
		# Thùng d không nhận thêm mục trong lúc duyệt: chi phí ≥ 1 nên mục mới luôn vào thùng > d.
		while k >= 0:
			var cur := node_cell[k]
			k = node_next[k]
			if dist[cur] != d:
				continue
			var x := cur % w
			var ni := 0
			var c := 0
			var nd := 0
			var od := 0
			if x > 0:
				ni = cur - 1
				c = cost[ni]
				if c != 0:
					nd = d + c
					od = dist[ni]
					if od < 0 or od > nd:
						dist[ni] = nd
						node_cell[nc] = ni
						node_next[nc] = head[nd]
						head[nd] = nc
						nc += 1
						if nd > max_d:
							max_d = nd
			if x < w - 1:
				ni = cur + 1
				c = cost[ni]
				if c != 0:
					nd = d + c
					od = dist[ni]
					if od < 0 or od > nd:
						dist[ni] = nd
						node_cell[nc] = ni
						node_next[nc] = head[nd]
						head[nd] = nc
						nc += 1
						if nd > max_d:
							max_d = nd
			if cur >= w:
				ni = cur - w
				c = cost[ni]
				if c != 0:
					nd = d + c
					od = dist[ni]
					if od < 0 or od > nd:
						dist[ni] = nd
						node_cell[nc] = ni
						node_next[nc] = head[nd]
						head[nd] = nc
						nc += 1
						if nd > max_d:
							max_d = nd
			if cur + w < n:
				ni = cur + w
				c = cost[ni]
				if c != 0:
					nd = d + c
					od = dist[ni]
					if od < 0 or od > nd:
						dist[ni] = nd
						node_cell[nc] = ni
						node_next[nc] = head[nd]
						head[nd] = nc
						nc += 1
						if nd > max_d:
							max_d = nd
		d += 1
	return dist


## Hướng đi (đơn vị) từ `from` để tới `target` theo trường dòng; ZERO nếu đã ở ô đích hoặc trùng điểm.
## `allow_direct`: thấy thẳng (dải dày `r`, không ô chặn, không ô chi phí > chậm) → đi thẳng. Ô đích không tới được → đi thẳng
## (lực đẩy tường của `move_circle` lo phần còn lại — quái bị nhốt đứng sát mép thay vì đứng đờ).
func dir_toward(grid: Grid, from: Vector2, target: Vector2, flying: bool, r: float = 6.0, allow_direct: bool = true) -> Vector2:
	var to := target - from
	if to.length_squared() < 0.0001:
		return Vector2.ZERO
	var direct := to.normalized()
	var cost := costs(grid, flying)
	if allow_direct and clear_line(cost, from, target, r, slow_cost):
		return direct
	var tc := Grid.cell_of(target)
	var f := field(grid, tc, flying)
	var c := Grid.cell_of(from)
	if c.x < 0 or c.y < 0 or c.x >= Grid.W or c.y >= Grid.H:
		return direct
	var d0 := f[c.y * Grid.W + c.x]
	if d0 == 0:
		return direct
	if d0 < 0:
		# Ô hiện tại chặn (bị đẩy lấn vào mép) hoặc không nối với đích: chọn ô kề tới được nhỏ nhất, không có thì đi thẳng.
		d0 = 1 << 30
	var best := next_cell(f, cost, c, d0, slow_cost)
	if best.x < 0:
		return direct
	var aim := Grid.cell_center(best) - from
	if aim.length_squared() < 0.0001:
		return direct
	return aim.normalized()


## Ô kề (8 hướng) có giá trị trường nhỏ hơn `d0` nhỏ nhất; (-1, -1) nếu không có. Chéo chỉ khi hai ô cạnh đều không chặn **và** không đắt
## hơn max(ô đích chéo, `slow_cost`) — không cắt góc qua ô gai (quái đi bộ tránh gai, THIET_KE_MAN §3.4).
static func next_cell(f: PackedInt32Array, cost: PackedByteArray, c: Vector2i, d0: int, slow_cost: int = 2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := d0
	for o in DIRS8:
		var nx := c.x + o.x
		var ny := c.y + o.y
		if nx < 0 or ny < 0 or nx >= Grid.W or ny >= Grid.H:
			continue
		var nd := f[ny * Grid.W + nx]
		if nd < 0:
			continue
		if o.x != 0 and o.y != 0:
			var lim := maxi(int(cost[ny * Grid.W + nx]), slow_cost)
			var a := int(cost[c.y * Grid.W + nx])
			var b := int(cost[ny * Grid.W + c.x])
			if a == 0 or b == 0 or a > lim or b > lim:
				continue
		if nd < best_d:
			best_d = nd
			best = Vector2i(nx, ny)
	return best


## Đoạn a → b dày `r` (ba tia song song) chỉ qua ô không chặn có chi phí ≤ `max_cost`.
static func clear_line(cost: PackedByteArray, a: Vector2, b: Vector2, r: float, max_cost: int) -> bool:
	var d := b - a
	var l := d.length()
	if l < 0.001:
		var c := Grid.cell_of(a)
		return _ok(cost, c.x, c.y, max_cost)
	var side := Vector2(-d.y, d.x) / l * maxf(0.0, r - 0.5)
	# Ba tia theo đúng thứ tự cũ (giữa, +side, −side), dừng ở tia hỏng đầu tiên — không cấp phát mảng mỗi lần gọi.
	if not _segment_ok(cost, a, b, max_cost):
		return false
	if not _segment_ok(cost, a + side, b + side, max_cost):
		return false
	var ns := -side
	return _segment_ok(cost, a + ns, b + ns, max_cost)


static func _ok(cost: PackedByteArray, x: int, y: int, max_cost: int) -> bool:
	if x < 0 or y < 0 or x >= Grid.W or y >= Grid.H:
		return false
	var v := int(cost[y * Grid.W + x])
	return v != 0 and v <= max_cost


## DDA phủ ô (mọi ô đoạn thẳng đi qua; qua đúng góc thì cả hai ô cạnh góc cũng phải qua được).
static func _segment_ok(cost: PackedByteArray, a: Vector2, b: Vector2, max_cost: int) -> bool:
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
	var tmx := INF
	var tmy := INF
	if absf(dx) > 0.000001:
		tmx = (float(cx + 1) * t - a.x) / dx if dx > 0.0 else (a.x - float(cx) * t) / -dx
	if absf(dy) > 0.000001:
		tmy = (float(cy + 1) * t - a.y) / dy if dy > 0.0 else (a.y - float(cy) * t) / -dy
	for _guard in 64:
		# Vòng nóng (mỗi quái mỗi bước): `_ok(cost, cx, cy, max_cost)`, `minf(tmx, tmy)` (= tmx < tmy ? tmx : tmy) và
		# `absf(tmx - tmy) < ε` (= −ε < hiệu < ε, NaN → false như cũ) viết thẳng — cùng phép so, khỏi gọi hàm.
		if cx < 0 or cy < 0 or cx >= Grid.W or cy >= Grid.H:
			return false
		var v: int = cost[cy * Grid.W + cx]
		if v == 0 or v > max_cost:
			return false
		if cx == ex and cy == ey:
			return true
		if (tmx if tmx < tmy else tmy) > 1.0:
			return true
		var dtm := tmx - tmy
		if dtm < 0.000001 and dtm > -0.000001:
			if not _ok(cost, cx + sx, cy, max_cost) or not _ok(cost, cx, cy + sy, max_cost):
				return false
			cx += sx
			cy += sy
			tmx += tdx
			tmy += tdy
		elif tmx < tmy:
			cx += sx
			tmx += tdx
		else:
			cy += sy
			tmy += tdy
	return true
