class_name Grid
extends RefCounted
## Lưới ô của phòng (docs/07 §6, §8): 16 × 26 ô, mỗi ô 16 px. Tọa độ mô phỏng là px tính từ góc trên trái của phòng
## (0..256 × 0..416); lớp view tự cộng độ lệch đặt phòng trên màn (05 §1).
## Tia đường bắn bằng DDA; va chạm tròn–ô bằng đẩy ra theo pháp tuyến từ điểm gần nhất (trượt dọc tường và quanh góc).
## M1 (THIET_KE_MAN §3.3–§3.4, §6): vật tương tác `o x | n t z` — trạng thái động (máu vò, ngòi vò dầu, triều, sò) ở `Props`
## (src/core/props.gd); lưới chỉ giữ loại ô + cờ `tide_wet`. Mọi lần đổi chặn/chi phí (ô vỡ, cửa mở, triều lên/rút) tăng `version`
## → `NavField` (trường dòng) dựng lại.

const TILE: int = 16
const W: int = 16
const H: int = 26

## Loại ô (byte). Thứ tự giữ cố định vì nằm trong băm trạng thái — loại mới **thêm vào cuối**.
enum { FLOOR, WALL, DEEP, SHALLOW, SPIKE, DOOR, FORGE, DRUM, SHRINE, MARKET,
	CRATE, OIL_JAR, STAKE, NET, TIDE, CLAM, SLUICE, TRAP, ROOT, GONG }

## Ký tự → loại ô. Ký tự điểm (P, s, b, h, B) là sàn.
## `o` vò sành (chặn đi + đạn, vỡ sau 3 đòn) · `x` vò dầu rái (như `o`, 2 đòn, cháy 0,6 s rồi nổ) · `|` cọc đáy (chặn đi bộ, không chặn
## đạn, quái bay qua) · `n` lưới chài (đi được, chậm; Hóa Rồng xé) · `t` bãi triều (khô ↔ nước nông theo nhịp) · `z` sò tai tượng
## (chặn đi + đạn; mở thì trúng 1 đòn nhả ngọc +Long Khí). `,` nước nông (chậm người chơi, +tốc đánh).
## Chương 2 (THIET_KE_MAN §4.1, §4.3): `=` **cửa cống làng** (chặn đi + đạn; đạn người chơi bắn vỡ → mọi ô `t` của phòng ngập thành nước
## nông) · `k` **bẫy kẹp thú** (đi được; ai đi bộ dẫm vào bị Trói và mất máu, bẫy sập thành sàn; trường dòng coi như gai).
## Chương 3 (THIET_KE_MAN §4.1, §4.4): `G` **chiêng rừng trên giá** (như trống `T`: chặn đi, không chặn đạn; tới gần thì Long Quân đánh —
## Props) · ROOT **rễ trồi** (không có ký tự: ô `t` của phòng chương 3 đổi thành ROOT lúc rễ trồi thành tường tạm, chặn đi + đạn, rồi về `t`).
const CHAR_TILE: Dictionary = {
	".": FLOOR, "#": WALL, "~": DEEP, ",": SHALLOW, "^": SPIKE, "D": DOOR,
	"L": FORGE, "T": DRUM, "M": SHRINE, "C": MARKET,
	"o": CRATE, "x": OIL_JAR, "|": STAKE, "n": NET, "t": TIDE, "z": CLAM, "=": SLUICE, "k": TRAP, "G": GONG,
	"P": FLOOR, "s": FLOOR, "b": FLOOR, "h": FLOOR, "B": FLOOR,
}

## Tên loại ô cho sự kiện / view (chỉ số = enum).
const TILE_NAMES: PackedStringArray = ["san", "tuong", "nuoc_sau", "nuoc_nong", "gai", "cua", "lo_ren", "trong", "mieu", "cho",
	"vo", "vo_dau", "coc", "luoi", "trieu", "so", "cong", "bay_kep", "re_troi", "chieng"]

var cells: PackedByteArray = PackedByteArray()
## Cửa mở (đổi → `version` tăng: trường dòng dựng lại).
var door_open: bool = false:
	set(v):
		if v != door_open:
			door_open = v
			version += 1
## Bãi triều `t` đang dâng (= nước nông). Props đặt theo nhịp; đổi → `version` tăng.
var tide_wet: bool = false:
	set(v):
		if v != tide_wet:
			tide_wet = v
			version += 1
## Tăng mỗi khi chặn đi / chặn đạn / chi phí trường dòng của một ô có thể đã đổi (set_tile, cửa, triều). Không vào băm (dẫn xuất).
var version: int = 0
var player_start: Vector2i = Vector2i(8, 24)
var spawn_ground: Array[Vector2i] = []
var spawn_air: Array[Vector2i] = []
var spawn_high: Array[Vector2i] = []
var boss_points: Array[Vector2i] = []
var door_cells: Array[Vector2i] = []
var shrine_cells: Array[Vector2i] = []   # `M` bàn thờ Miếu
var market_cells: Array[Vector2i] = []   # `C` thúng Chợ phiên
var forge_cells: Array[Vector2i] = []    # `L` lò rèn (Ngư Tinh pha 3)
var drum_cells: Array[Vector2i] = []     # `T` trống đồng trên giá (Mộc Tinh)
var prop_cells: Array[Vector2i] = []     # `o x z =` lúc dựng (thứ tự đọc lưới: hàng rồi cột) — Props giữ máu / ngòi / nhịp
var tide_cells: Array[Vector2i] = []     # `t`
var trap_cells: Array[Vector2i] = []     # `k` bẫy kẹp lúc dựng
var gong_cells: Array[Vector2i] = []     # `G` chiêng rừng trên giá (chương 3)
var errors: PackedStringArray = PackedStringArray()


func _init() -> void:
	cells.resize(W * H)
	cells.fill(FLOOR)


## Dựng lưới từ mảng 26 chuỗi × 16 ký tự (trường `luoi` của assets/data/phong/<id>.json).
static func from_rows(rows: Array) -> Grid:
	var g := new()
	if rows.size() != H:
		g.errors.append("lưới có %d hàng, cần %d" % [rows.size(), H])
	var player_count := 0
	for y in mini(rows.size(), H):
		var row := str(rows[y])
		if row.length() != W:
			g.errors.append("hàng %d dài %d ký tự, cần %d" % [y, row.length(), W])
		for x in mini(row.length(), W):
			var ch := row[x]
			if not CHAR_TILE.has(ch):
				g.errors.append("ký tự lạ '%s' ở (%d,%d)" % [ch, x, y])
				continue
			var c := Vector2i(x, y)
			g.cells[y * W + x] = int(CHAR_TILE[ch])
			match ch:
				"P":
					g.player_start = c
					player_count += 1
				"s":
					g.spawn_ground.append(c)
				"b":
					g.spawn_air.append(c)
				"h":
					g.spawn_high.append(c)
				"B":
					g.boss_points.append(c)
				"D":
					g.door_cells.append(c)
				"M":
					g.shrine_cells.append(c)
				"C":
					g.market_cells.append(c)
				"L":
					g.forge_cells.append(c)
				"T":
					g.drum_cells.append(c)
				"o", "x", "z", "=":
					g.prop_cells.append(c)
				"k":
					g.trap_cells.append(c)
				"G":
					g.gong_cells.append(c)
				"t":
					g.tide_cells.append(c)
	if player_count != 1:
		g.errors.append("cần đúng 1 ô P, có %d" % player_count)
	# Điểm bay `b` / điểm trùm `B` nằm giữa nước (cả 4 ô kề là `~` hoặc ký tự điểm) là ô nước sâu, không phải một ô cát giữa hồ.
	for c: Vector2i in g.spawn_air + g.boss_points:
		if _water_point(rows, c):
			g.cells[c.y * W + c.x] = DEEP
	return g


static func _water_point(rows: Array, c: Vector2i) -> bool:
	var points := "bBsh"
	var water := 0
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n := c + d
		if n.y < 0 or n.y >= rows.size():
			return false
		var row := str(rows[n.y])
		if n.x < 0 or n.x >= row.length():
			return false
		var ch := row[n.x]
		if ch == "~":
			water += 1
		elif not points.contains(ch):
			return false
	return water > 0


## Tâm trung bình của một nhóm ô (bàn thờ nhiều ô...). Vector2.INF nếu rỗng.
static func cells_center(list: Array[Vector2i]) -> Vector2:
	if list.is_empty():
		return Vector2.INF
	var s := Vector2.ZERO
	for c in list:
		s += cell_center(c)
	return s / float(list.size())


func tile(c: Vector2i) -> int:
	if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H:
		return WALL
	return cells[c.y * W + c.x]


func set_tile(c: Vector2i, t: int) -> void:
	if c.x >= 0 and c.y >= 0 and c.x < W and c.y < H:
		if cells[c.y * W + c.x] != t:
			cells[c.y * W + c.x] = t
			version += 1


## Bảng tra theo loại ô (chỉ số = enum) — ma trận "chặn gì" (THIET_KE_MAN §3.3). Bảng thay cho `match`: các hàm này chạy mỗi viên đạn /
## mỗi ô quanh mỗi quái mỗi bước (đo 19/10: `match` làm va chạm đạn địch chậm ≈ 70%). Thêm loại ô → thêm một cột ở cả ba bảng.
## Chặn đi: 0 = không, 1 = chặn cả bay, 2 = chỉ chặn đi bộ (nước sâu, cọc đáy), 3 = cửa (theo `door_open`).
##                                    FLOOR WALL DEEP SHAL SPIKE DOOR FORGE DRUM SHRINE MARKET CRATE OIL STAKE NET TIDE CLAM SLUICE TRAP ROOT GONG
const _WALK_BLOCK: Array[int] =      [0,    1,   2,   0,   0,    3,   0,    1,   1,     1,     1,    1,  2,    0,  0,   1,   1,     0,   1,   1]
const _BULLET_BLOCK: Array[int] =    [0,    1,   0,   0,   0,    3,   0,    0,   0,     0,     1,    1,  0,    0,  0,   1,   1,     0,   1,   0]
const _PROP: Array[int] =            [0,    0,   0,   0,   0,    0,   0,    0,   0,     0,     1,    1,  0,    0,  0,   1,   1,     0,   0,   0]
## `_BULLET_BLOCK` / `_WALK_BLOCK` công khai cho vòng nóng viết thẳng (World._collide_enemy_bullets, NavField._sync).
const BULLET_BLOCK: Array[int] = _BULLET_BLOCK
const WALK_BLOCK: Array[int] = _WALK_BLOCK
## Ô **không bao giờ** chặn đi bộ / bay (= `_WALK_BLOCK` 0 / (0 hoặc 2); cửa — 3 — không tính vì theo `door_open`): 1 = hình tròn đứng
## trong hộp toàn ô này thì `_push_out` không đẩy gì (đường nhanh `_box_clear`, `AIKit.move_circle_fast`). Đổi `_WALK_BLOCK` → sửa cả đây
## (test_grid_bang_tra_ro_rang kiểm khớp).
const CLEAR_WALK: Array[int] =      [1,    0,   0,   1,   1,    0,   1,    0,   0,     0,     0,    0,  0,    1,  1,   0,   0,     1,   0,   0]
const CLEAR_FLY: Array[int] =       [1,    0,   1,   1,   1,    0,   1,    0,   0,     0,     0,    0,  1,    1,  1,   0,   0,     1,   0,   0]


## Ô chặn đi bộ / bay. Cửa đóng chặn; cửa mở đi qua được (chạm cửa là sang phòng). Ngoài lưới = tường.
## Vò / vò dầu / sò chặn cả quái bay (vật cao); nước sâu và cọc đáy chỉ chặn đi bộ (ma trận "chặn gì", THIET_KE_MAN §3.3).
func blocks_walk(c: Vector2i, flying: bool = false) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H:
		return true
	var k: int = _WALK_BLOCK[cells[c.y * W + c.x]]
	if k == 0:
		return false
	if k == 1:
		return true
	if k == 2:
		return not flying
	return not door_open


## Ô chặn đạn (cả hai phe): tường, cửa đóng, vò, vò dầu, sò. Nước sâu, cọc đáy, trống, gai, lưới không chặn. Ngoài lưới = tường.
func blocks_bullet(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H:
		return true
	var k: int = _BULLET_BLOCK[cells[c.y * W + c.x]]
	if k == 0:
		return false
	return k == 1 or not door_open


## Ô là vật bắn được (vò, vò dầu, sò, cửa cống) — đạn chặn ở đây báo `Props.on_bullet`.
func is_prop(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H:
		return false
	return _PROP[cells[c.y * W + c.x]] != 0


## Ô nước nông lúc này: `,` hoặc bãi triều đang dâng (người chơi chậm, +tốc đánh — THIET_KE_MAN §3.4).
func is_shallow(c: Vector2i) -> bool:
	var t := tile(c)
	return t == SHALLOW or (t == TIDE and tide_wet)


## Chi phí trường dòng của ô cho quái đi bộ / bay (THIET_KE_MAN §7.3): 0 = chặn; sàn 1; nước nông, lưới, triều dâng `slow_cost`;
## gai `spike_cost` (quái bay: mọi ô không chặn = 1).
func walk_cost(c: Vector2i, flying: bool, slow_cost: int = 2, spike_cost: int = 6) -> int:
	if blocks_walk(c, flying):
		return 0
	if flying:
		return 1
	var t := tile(c)
	match t:
		SHALLOW, NET:
			return slow_cost
		TIDE:
			return slow_cost if tide_wet else 1
		SPIKE, TRAP:
			return spike_cost
	return 1


## Ô gây hại khi bước lên (gai `^`, bẫy kẹp `k` còn giương): quái đi bộ tránh (AIKit), bot tránh. Ví dụ: `if g.is_hazard(c): continue`.
func is_hazard(c: Vector2i) -> bool:
	var t := tile(c)
	return t == SPIKE or t == TRAP


static func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.y / TILE))


static func cell_center(c: Vector2i) -> Vector2:
	return Vector2(c.x * TILE + TILE * 0.5, c.y * TILE + TILE * 0.5)


## Đường bắn thẳng từ a tới b không cắt ô chặn đạn (DDA trên lưới). Ô chứa a không tính; `ignore_end` = ô chứa b cũng không tính
## (ngắm một vật chặn đạn: vò, vò dầu, sò).
func line_of_sight(a: Vector2, b: Vector2, ignore_end: bool = false) -> bool:
	# Ô hiện tại / ô cuối giữ ở biến int (= `cell_of(a)`, `cell_of(b)`) — cùng phép tính, khỏi dựng Vector2i mỗi ô.
	var cx := floori(a.x / TILE)
	var cy := floori(a.y / TILE)
	var ex := floori(b.x / TILE)
	var ey := floori(b.y / TILE)
	var d := b - a
	var step_x := 1 if d.x > 0.0 else -1
	var step_y := 1 if d.y > 0.0 else -1
	var t_max_x := INF
	var t_max_y := INF
	var t_delta_x := INF
	var t_delta_y := INF
	if d.x != 0.0:
		var next_x := float((cx + (1 if d.x > 0.0 else 0)) * TILE)
		t_max_x = (next_x - a.x) / d.x
		t_delta_x = absf(TILE / d.x)
	if d.y != 0.0:
		var next_y := float((cy + (1 if d.y > 0.0 else 0)) * TILE)
		t_max_y = (next_y - a.y) / d.y
		t_delta_y = absf(TILE / d.y)
	for _i in W + H + 4:
		if cx == ex and cy == ey:
			return true
		if t_max_x < t_max_y:
			if t_max_x > 1.0:
				return true
			cx += step_x
			t_max_x += t_delta_x
		else:
			if t_max_y > 1.0:
				return true
			cy += step_y
			t_max_y += t_delta_y
		if ignore_end and cx == ex and cy == ey:
			return true
		# = `blocks_bullet(Vector2i(cx, cy))` viết thẳng (tia này chạy hàng trăm lần mỗi lần dựng ô bắn của Tôm Binh).
		if cx < 0 or cy < 0 or cx >= W or cy >= H:
			return false
		var k: int = _BULLET_BLOCK[cells[cy * W + cx]]
		if k != 0 and (k == 1 or not door_open):
			return false
	return true


## Di chuyển hình tròn bán kính r một đoạn `motion`, trượt dọc tường và trượt quanh góc ô.
## Đoạn dài được chia nhỏ (≤ 4 px mỗi phần) để không xuyên tường. Mỗi phần: cộng cả bước rồi đẩy hình tròn ra khỏi ô chặn
## theo pháp tuyến từ điểm gần nhất trên ô (`_push_out`): chạm mặt ô → đẩy vuông góc mặt (trượt dọc tường), chạm góc ô →
## đẩy xuyên tâm từ góc (lệch vào góc vài px thì trượt qua góc thay vì kẹt).
## Đường nhanh: bước ≤ 4 px mà hộp bao đường đi chỉ gồm ô không chặn loại này (`_box_clear`) → `pos + motion` (đúng bằng đường chậm, vì
## không có ô nào để đẩy). `AIKit.move_circle_fast` giữ cùng điều kiện nên vẫn cho đúng bằng.
func move_circle(pos: Vector2, motion: Vector2, r: float, flying: bool = false) -> Vector2:
	if absf(motion.x) <= 4.0 and absf(motion.y) <= 4.0 and _box_clear(pos, pos + motion, r, flying):
		return pos + motion
	var p := pos
	var parts := maxi(1, ceili(maxf(absf(motion.x), absf(motion.y)) / 4.0))
	var m := motion / float(parts)
	for _i in parts:
		p += m
		p = _push_out(p, r, flying, m)
	return p


## Hình tròn có chạm ô chặn đi không.
func circle_blocked(pos: Vector2, r: float, flying: bool = false) -> bool:
	var c0 := cell_of(pos - Vector2(r, r))
	var c1 := cell_of(pos + Vector2(r, r))
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var c := Vector2i(cx, cy)
			if not blocks_walk(c, flying):
				continue
			var q := Vector2(clampf(pos.x, cx * TILE, cx * TILE + TILE), clampf(pos.y, cy * TILE, cy * TILE + TILE))
			if pos.distance_squared_to(q) < r * r:
				return true
	return false


## Đường đi ngắn nhất theo ô (BFS 4 hướng) từ ô `from` tới ô `to`, gồm cả hai đầu; rỗng nếu không tới được.
## Dùng cho bot / máy tự chơi (không dùng trong luật).
func find_path(from: Vector2i, to: Vector2i, flying: bool = false) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if blocks_walk(to, flying):
		return out
	var prev := PackedInt32Array()
	prev.resize(W * H)
	prev.fill(-2)
	var start := from.y * W + from.x
	if from.x < 0 or from.y < 0 or from.x >= W or from.y >= H:
		return out
	prev[start] = -1
	var queue := PackedInt32Array([start])
	var head := 0
	var goal := to.y * W + to.x
	var dirs: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	while head < queue.size():
		var cur := queue[head]
		head += 1
		if cur == goal:
			break
		var c := Vector2i(cur % W, cur / W)
		for d in dirs:
			var n := c + d
			if n.x < 0 or n.y < 0 or n.x >= W or n.y >= H:
				continue
			var ni := n.y * W + n.x
			if prev[ni] != -2 or blocks_walk(n, flying):
				continue
			prev[ni] = cur
			queue.append(ni)
	if prev[goal] == -2:
		return out
	var k := goal
	while k != -1:
		out.push_front(Vector2i(k % W, k / W))
		k = prev[k]
	return out


## Hộp bao (a, b) nới bán kính r nằm trong lưới và chỉ gồm ô không bao giờ chặn loại quái này (`CLEAR_WALK` / `CLEAR_FLY`: sàn, nước
## nông, gai, lưới, bãi triều, lò rèn, bẫy kẹp; quái bay thêm nước sâu, cọc đáy) → `_push_out` không có ô nào để đẩy.
func _box_clear(a: Vector2, b: Vector2, r: float, flying: bool = false) -> bool:
	var x0 := floori((minf(a.x, b.x) - r) / TILE)
	var y0 := floori((minf(a.y, b.y) - r) / TILE)
	var x1 := floori((maxf(a.x, b.x) + r) / TILE)
	var y1 := floori((maxf(a.y, b.y) + r) / TILE)
	if x0 < 0 or y0 < 0 or x1 >= W or y1 >= H:
		return false
	var clear := CLEAR_FLY if flying else CLEAR_WALK
	for cy in range(y0, y1 + 1):
		var row := cy * W
		for cx in range(x0, x1 + 1):
			if clear[cells[row + cx]] == 0:
				return false
	return true


## Đẩy hình tròn (tâm p, bán kính r) ra khỏi mọi ô chặn quanh nó. `m` là bước vừa đi (chỉ dùng khi tâm đã lọt vào ô).
## Mỗi vòng: lượt "mặt" trước (tâm nằm trong dải ngang / dọc của ô → đẩy theo một trục, như tường phẳng), rồi lượt "góc"
## (tâm nằm chéo ô → đẩy xuyên tâm từ góc). Mặt trước góc để chỗ nối hai ô tường liền nhau không bị góc trong đẩy lệch dọc
## tường. Lặp tới khi đứng yên (tối đa 4 vòng, đủ cho góc lõm). Thứ tự duyệt ô cố định → tất định.
func _push_out(pos: Vector2, r: float, flying: bool, m: Vector2) -> Vector2:
	var p := pos
	var r2 := r * r
	for _iter in 4:
		var before := p
		# Lượt mặt (và trường hợp tâm đã lọt vào ô).
		var c0 := cell_of(p - Vector2(r, r))
		var c1 := cell_of(p + Vector2(r, r))
		for cy in range(c0.y, c1.y + 1):
			for cx in range(c0.x, c1.x + 1):
				if not blocks_walk(Vector2i(cx, cy), flying):
					continue
				var rx0 := float(cx * TILE)
				var rx1 := rx0 + TILE
				var ry0 := float(cy * TILE)
				var ry1 := ry0 + TILE
				var in_x := p.x >= rx0 and p.x <= rx1
				var in_y := p.y >= ry0 and p.y <= ry1
				if in_x and in_y:
					p = _push_from_inside(p, r, m, rx0, rx1, ry0, ry1)
				elif in_y:
					if p.x < rx0 and rx0 - p.x < r:
						p.x = rx0 - r
					elif p.x > rx1 and p.x - rx1 < r:
						p.x = rx1 + r
				elif in_x:
					if p.y < ry0 and ry0 - p.y < r:
						p.y = ry0 - r
					elif p.y > ry1 and p.y - ry1 < r:
						p.y = ry1 + r
		# Lượt góc.
		c0 = cell_of(p - Vector2(r, r))
		c1 = cell_of(p + Vector2(r, r))
		for cy in range(c0.y, c1.y + 1):
			for cx in range(c0.x, c1.x + 1):
				if not blocks_walk(Vector2i(cx, cy), flying):
					continue
				var rx0 := float(cx * TILE)
				var ry0 := float(cy * TILE)
				if (p.x >= rx0 and p.x <= rx0 + TILE) or (p.y >= ry0 and p.y <= ry0 + TILE):
					continue
				var q := Vector2(clampf(p.x, rx0, rx0 + TILE), clampf(p.y, ry0, ry0 + TILE))
				var d := p - q
				var d2 := d.length_squared()
				if d2 < r2:
					p = q + d * (r / sqrt(d2))
		if p == before:
			break
	return p


## Tâm đã lọt vào ô [rx0, rx1] × [ry0, ry1] (bước dài hơn bán kính, hoặc bị đẩy chồng): đẩy ra mặt gần nhất trong các mặt
## mà bước `m` đi xuyên vào (m = 0 thì xét cả bốn mặt), cách mặt đúng r.
func _push_from_inside(p: Vector2, r: float, m: Vector2, rx0: float, rx1: float, ry0: float, ry1: float) -> Vector2:
	var any := m == Vector2.ZERO
	var best := INF
	var out := p
	if any or m.x > 0.0:
		if p.x - rx0 < best:
			best = p.x - rx0
			out = Vector2(rx0 - r, p.y)
	if any or m.x < 0.0:
		if rx1 - p.x < best:
			best = rx1 - p.x
			out = Vector2(rx1 + r, p.y)
	if any or m.y > 0.0:
		if p.y - ry0 < best:
			best = p.y - ry0
			out = Vector2(p.x, ry0 - r)
	if any or m.y < 0.0:
		if ry1 - p.y < best:
			best = ry1 - p.y
			out = Vector2(p.x, ry1 + r)
	return out
