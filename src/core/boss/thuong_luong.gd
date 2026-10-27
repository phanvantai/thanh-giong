class_name ThuongLuongAI
extends BossBase
## Trùm phụ chương 1 — Thuồng Luồng (docs/03 §3.2, §6; dữ liệu `assets/data/trum/thuong_luong.json`). *Sáng tạo của game*.
## Ghép mảnh (Chain.from_parts `manh`): đầu (chính, ×1, chạm 12) + 7 đốt + đuôi (×0,5, chạm 8). Thân ở trong hồ `~` của `c1_phu`
## (hồ chữ S hạt đậu 112 ô, hàng 4–20): bơi theo **vòng mép hồ** = đường khép kín `duong_boi` của sơ đồ (px logic, chiều kim đồng hồ, luồng G
## sinh từ mép hồ đã làm mượt như bộ nướng nền: cách mép ô nước 2,3–9,5 px, góc gãy mỗi đỉnh ≤ 33°; test_phong kiểm mọi điểm nằm trên ô `~`).
## Sơ đồ không có `duong_boi` → hình chữ nhật nối tâm các ô `~` sát bờ, lệch ra phía bờ `RING_OUT` (6 px) (cách mép nước 2 px; cách cũ).
## Thân uốn theo đường cong của hồ, không gãy 90° ở góc hộp (chơi thử M1 lượt 1, GĐMT 14). Người chơi chỉ chạm thân khi đứng sát mép (03 §6):
## tâm người chơi cách mép nước ≥ `hb_tuong` 5; chạm cần ≤ hb mảnh + `hb_dan` 4 (đầu 13, đốt 10, đuôi 9) → đứng sát bờ ở đoạn vòng gần mép
## là chạm được, lùi ra là thoát. Không pha (`nguong_pha` rỗng), không húc.
## Mở đầu trận (`mo_dau.gam`, 1,0 s): hiện xong thì trồi ở chỗ sinh, há hàm gầm (`boss_roar` + `enemy_action "troi"`), đứng yên rồi mới
## bơi ra mép hồ — người chơi thấy rõ con trùm trước khi nó vào nhịp đòn (báo cáo chơi thử 19/10: trùm phụ thiếu hiện diện).
## Khi đầu ở trên vòng và không lặn, **mọi mảnh nằm trên ô `~`** (sau đòn B dựng lại chuỗi theo vòng trước khi bật hitbox).
## Vị trí trùm đặt thẳng (`enemy.pos`), không qua `Enemy.move`: ô hồ là `DEEP` chặn quái đi bộ. Lúc lặn đi bằng `Grid.move_circle`
## kiểu bay (đá `#` chặn, nước/bờ không) theo đường tìm được (AIKit.nav_dir — trường dòng bay của lõi `world.nav`) → không kẹt sau 4 tảng đá góc phòng.
##
## Mở đầu (`mo_dau.chu_ky` ["A"], `mo_dau.giay` 20 — BossBase): 20 s đầu trận chỉ đòn A (chơi thử M1 lượt 2: người mới học bơi vòng
## trước, rồi mới gặp đòn trồi); hết giờ vào thẳng B. Ác Mộng tắt (`ac_mong_them.mo_dau.chu_ky` rỗng).
## Chu kỳ A → B → A → C, nghỉ `nghi_giua_don` (1,3 s; lượt thử 1 19/10: ≥ 1,2 s giữa hai đòn có hitbox thân) giữa các đòn. Ác Mộng: A → B → D → A → C (`ac_mong_them`).
##   A "boi_vong" — bơi quanh mép hồ `thoi_gian` (3 s) ở `di_chuyen.toc_boi`; đuôi thả 1 viên về phía người chơi mỗi `nhip` (1,0 s → 3 viên),
##     60 px/s, 8 (lượt thử 1: bơi vòng là nguồn trúng số 1 — từ 6 viên × 10). **Có báo trước** (chơi thử story 001 lượt 1, 27/10: đứng ô P
##     mất 8–24 máu không biết đòn từ đâu — 01 trụ cột 2): mỗi viên có vạch `bao_truoc` (0,6 s, như D; ≥ 0,45 s — 02 §5.1) mọc từ đuôi,
##     hướng chốt lúc mọc về phía người chơi, dài tới ô chặn đạn (≤ `dai_vach_toi_da`); vạch bám đuôi lúc bơi, viên ra theo đúng hướng vạch
##     (nhịp thả giữ nguyên 1,0 / 2,0 / 3,0 s). `bao_truoc` 0 → cách cũ. `tranh_diem_dap` (2 s) sau khi rồng hết: đầu hoặc đuôi trong
##     `cach_diem_dap` (80 px) quanh chỗ đáp thì không mọc vạch, không thả (tồn M1 lượt 4); không có vạch thì không thả.
##   B "lan_troi" — lặn (`targetable = false`, mọi đốt tắt hitbox/chạm, `enemy_action "lan"`); bóng (`enemy.pos`) đuổi **tới chỗ người
##     chơi** trong `bong − bao_truoc` (0,4 s). Người chơi đang Hóa Rồng hoặc rồng mới hết chưa đủ `cho_sau_rong` (1,2 s): bóng **không chọn
##     đích**, nằm im chờ; đủ rồi mới đuổi lại trọn 0,4 s (vòng đỏ không bao giờ mọc trên con rồng / dưới chân người vừa hiện lại).
##     **Không trồi ở điểm đáp** (chơi thử M1 lượt 2: hết rồng đứng yên là ăn −20 sau ~3 s): trong `tranh_diem_dap` (2,0 s) sau khi rồng
##     hết (`calm_steps`, cùng nghĩa "bước kể từ dragon_ended"), người chơi còn trong `cach_diem_dap` (40 px) quanh chỗ Long Quân hiện lại
##     (`land_pos`) thì bóng nhắm điểm cách chỗ đáp đúng `cach_diem_dap` về phía bóng đang tới (phía hồ) — đứng yên ở chỗ đáp không trúng
##     trồi, vòng đạn tỏa có khe hướng về người chơi. Người chơi chạy khỏi chỗ đáp thì bóng đuổi như thường.
##     Mỗi bước tốc = quãng còn lại / thời gian còn lại × 1,5, kẹp [`toc_bong` 260, `toc_bong_toi_da` 900] px/s → đứng ở góc phòng
##     xa hồ nhất (~140 px thẳng, ~210 px vòng qua đá góc) bóng vẫn tới dưới chân (B bắt đầu ở mép xa, > 360 px đường đi: đuổi thêm tối
##     đa `duoi_them_toi_da` 0,4 s ở tốc trần); rồi **đứng yên** + vòng đỏ bán kính `ban_kinh` (20)
##     `bao_truoc` (0,75 s; `bong` 1,15 s) → trồi (`enemy_action "troi"`): người chơi trong vòng nhận `st` (20); sau `tre_vien` (0,15 s) vòng `so_vien`
##     (10) viên `toc_dan` (90) `st_vien` (10) tỏa từ đầu. Trồi trúng người chơi thì đầu **không gây chạm** suốt lúc nổi (đầu đang nằm
##     dưới chân người vừa trúng — một đòn chỉ trúng một lần). Né: thấy vòng thì chạy ra ≥ 25 px (0,35 s ở 72 px/s; còn 0,4 s để phản xạ). Nổi `noi` (0,6 s,
##     cơ hội đánh đầu): chỉ đầu + mảnh còn trên ô `~` bật hitbox/chạm (thân không chạm/không bị ngắm trên bờ). Lặn lại, bóng về điểm
##     mép hồ gần nhất (`di_chuyen.toc_ve`), chuỗi xếp lại dọc vòng sau đầu, trồi ở mép.
##   C "quay_duoi" — lướt theo mép (`toc_luot`, tối đa `luot_toi_da` s) cho **đuôi** tới chỗ mép gần người chơi nhất; quạt đỏ `goc` (90°)
##     bán kính `ban_kinh` (64) từ đuôi hướng về người chơi `bao_truoc` (0,7 s) → quét (`enemy_action "quay_duoi"`) `st` (22).
##   D "phun_nuoc" (Ác Mộng) — `so_tia` (3) vạch đỏ từ đầu, xòe `goc_tia` (20°), `bao_truoc` (0,6 s) → mỗi tia `vien_moi_tia` (5) viên nối
##     nhau (cách `cach_vien` 0,08 s) `toc_dan` 140 px/s, 12 (`enemy_action "phun"`).
## Mọi báo trước không soft; vòng/quạt/vạch hết giờ đúng bước đòn đánh xuống (âm thanh E khớp theo đó).
## **Trồi không chạm oan**: mỗi lần mảnh bật lại từ lặn (trồi giữa bờ đòn B, trồi ở mép sau VE, hủy đòn) — mảnh nào hiện ra **ngay trên** vùng chạm
## của người chơi (≤ hb mảnh + `hb_bullet`) thì tạm không gây chạm (`chain.contact[j]` = 0, vẫn bị ngắm/bắn trúng) tới khi người chơi ra khỏi vùng
## chạm của chính mảnh đó, rồi mới chạm lại như thường (review chéo 19/10: bot `hoan_hao` dính "chạm thân" lúc chuỗi xếp lại dọc vòng sau VE —
## không có báo trước nên không né được). Mảnh đang bơi tới chỗ người chơi vẫn chạm bình thường (thấy được, né được).
## id đòn trong `player_hit.attack` / đạn: `ten` của đòn (boi_vong, lan_troi, quay_duoi, phun_nuoc); chạm thân: "cham".

enum Stage { NONE, LAN, VONG, NOI, VE, LUOT, QUAT, QUET, VACH, PHUN, BOI }

const RING_FALLBACK_HALF := Vector2(40.0, 56.0)
const BONG_DU := 2.0     # hệ số dư tốc bóng đòn B (đường vòng qua đá góc phòng)
const RING_OUT := 6.0   # px: vòng lệch từ tâm ô `~` sát bờ ra phía bờ (= TILE/2 − 2: còn cách mép nước 2 px, vẫn trong ô `~`)

# Hình học (tính trong setup từ sơ đồ — hàm thuần của sơ đồ, không cần băm)
var ring_pts: PackedVector2Array = PackedVector2Array()   # đỉnh vòng mép hồ (khép kín, chiều kim đồng hồ)
var ring_cum: PackedFloat64Array = PackedFloat64Array()   # chiều dài cộng dồn tới đỉnh i (ring_cum[0] = 0, phần tử cuối = perim)
var ring_min: Vector2 = Vector2(82, 130)                  # hộp bao vòng
var ring_max: Vector2 = Vector2(174, 286)
var perim: float = 496.0
var chain_len: float = 75.0

# Tham số
var swim_speed: float = 80.0
var return_speed: float = 200.0
var return_cap: int = 180

# Trạng thái (băm qua _hash_extra)
var s: float = 0.0                # vị trí trên vòng mép hồ (px theo chu vi, chiều kim đồng hồ từ góc trên trái)
var home: bool = false            # đầu đang ở trên vòng
var submerged: bool = false
var stage: int = Stage.NONE
var stage_steps: int = 0
var stage_len: int = 0
var aim: Vector2 = Vector2.DOWN
var apex: Vector2 = Vector2.ZERO
var target_s: float = 0.0
var shots: int = 0
var jet_dirs: PackedVector2Array = PackedVector2Array()
var intro_steps: int = 0          # còn bao nhiêu bước gầm mở đầu (−1 = chưa bắt đầu)
var calm_steps: int = 1 << 20     # số bước liền người chơi KHÔNG ở dạng rồng
var land_pos: Vector2 = Vector2.ZERO  # chỗ Long Quân hiện lại khi rồng vừa hết (đòn B tránh trồi ở đây `tranh_diem_dap` s)
var tail_tele: Telegraph = null  # đòn A: vạch báo viên sắp thả (bám đuôi, hướng chốt lúc mọc); null = không viên nào đang báo
var ring_pending: bool = false    # đòn B: vòng đạn chưa tỏa (chờ `tre_vien` sau khi trồi)
var struck: bool = false          # đòn B: trồi đã trúng người chơi → đầu tắt chạm lúc nổi
var contact_base: PackedFloat32Array = PackedFloat32Array()  # sát thương chạm gốc từng mảnh (đã nhân độ khó) — để trả lại sau ân hạn
var grace: PackedByteArray = PackedByteArray()  # 1 = mảnh trồi lên ngay trên người chơi: tạm không chạm tới khi người chơi ra khỏi vùng chạm


func _setup_boss(enemy: Enemy, world: World) -> void:
	var mv: Dictionary = params.get("di_chuyen", {}) if params.get("di_chuyen") is Dictionary else {}
	swim_speed = float(mv.get("toc_boi", params.get("toc", 80.0)))
	return_speed = float(mv.get("toc_ve", 200.0))
	return_cap = World.steps(float(mv.get("ve_toi_da", 3.0)))
	enemy.chain = Chain.from_parts(params.get("manh", []), enemy.pos, Vector2.DOWN, Spawner.boss_damage_scale(world))
	chain_len = enemy.chain.total_length()
	contact_base = enemy.chain.contact.duplicate()
	grace = PackedByteArray()
	grace.resize(enemy.chain.size())
	_compute_ring(enemy, world)
	s = _ring_nearest(enemy.pos)
	home = enemy.pos.distance_to(_ring_point(s)) < 0.5
	submerged = false
	enemy.anim = "idle"
	var intro: Dictionary = params.get("mo_dau", {}) if params.get("mo_dau") is Dictionary else {}
	intro_steps = -1 if float(intro.get("gam", 0.0)) > 0.0 else 0
	calm_steps = 0 if world.player.state == Player.State.DRAGON else 1 << 20


## Mỗi bước: đếm số bước người chơi không ở dạng rồng (đòn B đọc để không phục kích con rồng) rồi chạy hàng đợi đòn BossBase.
func tick(enemy: Enemy, world: World) -> void:
	if world.player.state == Player.State.DRAGON:
		calm_steps = 0
	elif calm_steps < (1 << 20):
		if calm_steps == 0:
			land_pos = world.player.pos  # bước đầu tiên sau dragon_ended: chỗ đáp
		calm_steps += 1
	super.tick(enemy, world)
	_release_grace(enemy, world)


## Bán kính chạm của mảnh j với người chơi (như `World._contact_damage`).
func _reach(enemy: Enemy, world: World, j: int) -> float:
	return enemy.chain.radius[j] + float(world.player.stats["hb_bullet"])


## Vừa bật mảnh từ lặn: mảnh đang bật mà người chơi nằm trong vùng chạm → ân hạn (không chạm). Gọi ngay sau mọi chỗ bật hitbox.
func _arm_contact(enemy: Enemy, world: World) -> void:
	var ch := enemy.chain
	if ch == null or grace.size() != ch.size():
		return
	for j in ch.size():
		if ch.enabled[j] == 0:
			continue
		var r := _reach(enemy, world, j)
		if ch.pos[j].distance_squared_to(world.player.pos) <= r * r:
			grace[j] = 1
			ch.contact[j] = 0.0


## Người chơi đã ra khỏi vùng chạm của mảnh đang ân hạn (hoặc mảnh lặn lại) → mảnh chạm lại như thường.
func _release_grace(enemy: Enemy, world: World) -> void:
	var ch := enemy.chain
	if ch == null or grace.size() != ch.size():
		return
	for j in ch.size():
		if grace[j] == 0:
			continue
		var r := _reach(enemy, world, j)
		if ch.enabled[j] == 0 or ch.pos[j].distance_squared_to(world.player.pos) > r * r:
			grace[j] = 0
			ch.contact[j] = contact_base[j]


## Vòng mép hồ: (1) `duong_boi` của sơ đồ (mảng [x, y] px logic, ≥ 3 đỉnh, chiều kim đồng hồ — luồng G); (2) không có thì hộp bao tâm các ô
## DEEP nới ra `RING_OUT` (4 đỉnh: trên trái → trên phải → dưới phải → dưới trái); (3) không có hồ (sơ đồ dự phòng) → hộp quanh điểm hiện,
## kẹp trong phòng.
func _compute_ring(enemy: Enemy, world: World) -> void:
	var grid := world.grid
	ring_pts = _map_path(world)
	if ring_pts.size() < 3:
		var lo := Vector2i(Grid.W, Grid.H)
		var hi := Vector2i(-1, -1)
		for y in Grid.H:
			for x in Grid.W:
				if grid.tile(Vector2i(x, y)) == Grid.DEEP:
					lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
					hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
		var a: Vector2
		var b: Vector2
		if hi.x >= lo.x + 1 and hi.y >= lo.y + 1:
			a = Grid.cell_center(lo) - Vector2(RING_OUT, RING_OUT)
			b = Grid.cell_center(hi) + Vector2(RING_OUT, RING_OUT)
		else:
			var room_lo := Vector2(Grid.TILE * 1.5, Grid.TILE * 1.5)
			var room_hi := Vector2(Grid.W * Grid.TILE - Grid.TILE * 1.5, Grid.H * Grid.TILE - Grid.TILE * 1.5)
			a = (enemy.pos - RING_FALLBACK_HALF).clamp(room_lo, room_hi)
			b = (enemy.pos + RING_FALLBACK_HALF).clamp(room_lo, room_hi)
		ring_pts = PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	ring_min = ring_pts[0]
	ring_max = ring_pts[0]
	ring_cum = PackedFloat64Array([0.0])
	var n := ring_pts.size()
	for i in n:
		ring_min = ring_min.min(ring_pts[i])
		ring_max = ring_max.max(ring_pts[i])
		ring_cum.append(ring_cum[i] + ring_pts[i].distance_to(ring_pts[(i + 1) % n]))
	perim = ring_cum[n]


## `duong_boi` của sơ đồ đang chơi (rỗng nếu không có / sai dạng).
func _map_path(world: World) -> PackedVector2Array:
	var out := PackedVector2Array()
	if world.rules == null or world.room == null:
		return out
	var raw: Variant = world.rules.room(world.room.map_id).get("duong_boi", [])
	if not (raw is Array):
		return out
	for p: Variant in raw:
		if p is Array and (p as Array).size() >= 2:
			out.append(Vector2(float(p[0]), float(p[1])))
	return out


## Đoạn i của vòng chứa vị trí `a` ∈ [0, perim) (tìm nhị phân trên `ring_cum`).
func _seg_of(a: float) -> int:
	var lo := 0
	var hi := ring_pts.size() - 1
	while lo < hi:
		var mid := (lo + hi + 1) >> 1
		if ring_cum[mid] <= a:
			lo = mid
		else:
			hi = mid - 1
	return lo


func _ring_point(arc: float) -> Vector2:
	var a := fposmod(arc, perim)
	var i := _seg_of(a)
	var n := ring_pts.size()
	var len_i := ring_cum[i + 1] - ring_cum[i]
	if len_i <= 0.000001:
		return ring_pts[i]
	return ring_pts[i].lerp(ring_pts[(i + 1) % n], (a - ring_cum[i]) / len_i)


## Vị trí trên vòng gần điểm p nhất (hòa thì đoạn đứng trước theo chiều bơi thắng — tất định).
func _ring_nearest(p: Vector2) -> float:
	var n := ring_pts.size()
	var best := INF
	var best_s := 0.0
	for i in n:
		var a := ring_pts[i]
		var ab := ring_pts[(i + 1) % n] - a
		var l2 := ab.length_squared()
		var t := 0.0 if l2 <= 0.000001 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
		var d := p.distance_squared_to(a + ab * t)
		if d < best - 0.000001:
			best = d
			best_s = ring_cum[i] + (ring_cum[i + 1] - ring_cum[i]) * t
	return fposmod(best_s, perim)


## Bơi một bước theo vòng (chiều kim đồng hồ) quãng `ds` px.
func _swim(enemy: Enemy, ds: float) -> void:
	var old := enemy.pos
	s = fposmod(s + ds, perim)
	enemy.pos = _ring_point(s)
	enemy.vel = (enemy.pos - old) / World.DT
	if (enemy.pos - old).length_squared() > 0.0001:
		enemy.facing = (enemy.pos - old).normalized()


## Đi tới `target` (lặn / vào vòng): đường tìm được kiểu bay (qua nước và bờ, đá chặn). Trả true khi tới.
func _travel(enemy: Enemy, world: World, target: Vector2, px_per_s: float) -> bool:
	var d := target - enemy.pos
	var stepd := px_per_s * enemy.speed_mult() * World.DT
	var old := enemy.pos
	if d.length() <= maxf(stepd, 0.01):
		enemy.pos = target
	elif stepd > 0.0:
		var dirv := AIKit.nav_dir(world, enemy.pos, target, true, enemy.radius)
		if dirv == Vector2.ZERO:
			dirv = d.normalized()
		enemy.pos = world.grid.move_circle(enemy.pos, dirv * stepd, enemy.radius, true)
	enemy.vel = (enemy.pos - old) / World.DT
	if (enemy.pos - old).length_squared() > 0.0001:
		enemy.facing = (enemy.pos - old).normalized()
	return enemy.pos.distance_to(target) < 0.5


func _set_submerged(enemy: Enemy, on: bool) -> void:
	submerged = on
	enemy.targetable = not on
	if enemy.chain != null:
		enemy.chain.set_all_enabled(not on)


## Xếp chuỗi dọc vòng mép hồ sau đầu (ngược chiều bơi): vết = các điểm vòng từ `s − (chain_len + 1)` tới `s`, kèm mọi đỉnh vòng ở giữa
## (đi đúng đường cong, không cắt chéo lên bờ). Mọi mảnh rơi vào ô `~`.
func _lay_on_ring(enemy: Enemy) -> void:
	if enemy.chain == null or enemy.chain.size() == 0:
		return
	var a0 := s - (chain_len + 1.0)
	var pts := PackedVector2Array([_ring_point(a0)])
	var base := floorf(a0 / perim) * perim
	for k in 3:
		for i in ring_pts.size():
			var cu := base + perim * float(k) + ring_cum[i]
			if cu > a0 + 0.001 and cu < s - 0.001:
				pts.append(ring_pts[i])
	pts.append(_ring_point(s))
	enemy.chain.trail = pts
	enemy.chain.move_head(enemy.pos)


## Trồi giữa bờ (đòn B): đầu bật hitbox/chạm; các mảnh khác chỉ bật nếu đang trên ô `~` (03 §6: thân trên bờ không chạm, không bị ngắm).
func _surface_head(enemy: Enemy, world: World) -> void:
	_set_submerged(enemy, false)
	if enemy.chain == null:
		return
	for i in enemy.chain.size():
		var wet := world.grid.tile(Grid.cell_of(enemy.chain.pos[i])) == Grid.DEEP
		enemy.chain.enabled[i] = 1 if (i == enemy.chain.main_index or wet) else 0
	_arm_contact(enemy, world)


func _ready_for_next(_enemy: Enemy, _world: World) -> bool:
	return home and not submerged and intro_steps == 0


## Nghỉ giữa đòn: nằm yên trên vòng; chưa ở vòng (lúc vào trận) thì bơi ra mép gần nhất.
func _tick_rest(enemy: Enemy, world: World) -> void:
	if intro_steps != 0:
		_tick_intro(enemy, world)
		return
	if not home:
		var tgt := _ring_point(_ring_nearest(enemy.pos))
		if _travel(enemy, world, tgt, swim_speed):
			s = _ring_nearest(enemy.pos)
			enemy.pos = _ring_point(s)
			home = true
		enemy.anim = "walk"
		return
	enemy.vel = Vector2.ZERO
	enemy.anim = "idle"


## Gầm mở đầu: bước đầu tiên AI chạy (đã hiện xong) trồi + gầm, há hàm nửa đầu, đứng yên tới hết `mo_dau.gam`.
func _tick_intro(enemy: Enemy, world: World) -> void:
	enemy.vel = Vector2.ZERO
	if intro_steps < 0:
		var intro: Dictionary = params["mo_dau"]
		intro_steps = maxi(1, World.steps(float(intro.get("gam", 1.0))))
		stage_steps = 0
		action(enemy, world, "troi")
		world.push_event(Events.BOSS_ROAR, {"uid": enemy.uid, "kind": enemy.kind})
	stage_steps += 1
	intro_steps -= 1
	enemy.anim = "attack" if stage_steps <= 40 else "idle"
	if intro_steps == 0:
		stage_steps = 0


func _name(id: String) -> String:
	return str(don(id).get("ten", id))


func _begin_attack(enemy: Enemy, world: World, id: String) -> void:
	stage_steps = 0
	shots = 0
	match id:
		"A":
			stage = Stage.BOI
			stage_len = maxi(1, steps_of(id, "thoi_gian", 3.0))
			enemy.anim = "walk"
		"B":
			_set_submerged(enemy, true)
			home = false
			action(enemy, world, "lan")
			stage = Stage.LAN
			stage_len = maxi(1, steps_of(id, "bong", 1.0) - steps_of(id, "bao_truoc", 0.6))
			enemy.anim = "idle"
		"C":
			stage = Stage.LUOT
			stage_len = maxi(1, steps_of(id, "luot_toi_da", 1.2))
			target_s = fposmod(_ring_nearest(world.player.pos) + chain_len, perim)
			enemy.anim = "walk"
		"D":
			_begin_jets(enemy, world, id)
		_:
			stage = Stage.NONE
			stage_len = 1


func _tick_attack(enemy: Enemy, world: World, id: String, _step: int) -> bool:
	stage_steps += 1
	match stage:
		Stage.BOI:
			_swim(enemy, swim_speed * enemy.speed_mult() * World.DT)
			var every := maxi(1, steps_of(id, "nhip", 0.5))
			var lead := mini(steps_of(id, "bao_truoc", 0.0), every - 1)
			if lead > 0 and (stage_steps + lead) % every == 0 and stage_steps + lead <= stage_len:
				_tail_warn(enemy, world, id, lead)
			_tail_follow(enemy, world, id)
			if stage_steps % every == 0:
				_tail_drop(enemy, world, id)
			return stage_steps >= stage_len
		Stage.LAN:
			if calm_steps <= steps_of(id, "cho_sau_rong", 1.2):
				# Người chơi đang là rồng / rồng vừa hết: không chọn đích, bóng nằm im; đủ chờ thì đuổi lại trọn `bong − bao_truoc`.
				stage_steps = 0
				enemy.vel = Vector2.ZERO
				return false
			# Tốc bóng đủ để tới chỗ người chơi trước lúc vòng đỏ hiện: quãng thẳng còn lại / thời gian còn lại × BONG_DU (đường vòng qua đá
			# dài hơn đường thẳng), kẹp [toc_bong, toc_bong_toi_da]. Tới sớm thì bám theo người chơi (travel chốt khi trong một bước).
			var left := maxi(1, stage_len - stage_steps + 1)
			var goal := _shadow_goal(enemy, world, id)
			var need := enemy.pos.distance_to(goal) / (float(left) * World.DT) * BONG_DU
			var arrived := _travel(enemy, world, goal, clampf(need, num(id, "toc_bong", 260.0), num(id, "toc_bong_toi_da", 900.0)))
			# Hết 0,4 s mà bóng còn xa đích (B bắt đầu ở mép hồ phía xa, người chơi ở góc đối diện > 360 px đường đi): đuổi thêm tối đa
			# `duoi_them_toi_da` s ở tốc trần rồi mới mọc vòng — vòng không mọc hụt cạnh người chơi.
			var far := not arrived and enemy.pos.distance_to(goal) > num(id, "ban_kinh", 20.0) * 0.25
			if stage_steps >= stage_len and (not far or stage_steps >= stage_len + steps_of(id, "duoi_them_toi_da", 0.0)):
				_begin_ring(enemy, world, id)
			return false
		Stage.VONG:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				_emerge(enemy, world, id)
			return false
		Stage.NOI:
			enemy.vel = Vector2.ZERO
			enemy.anim = "attack" if stage_steps < 12 else "idle"
			if ring_pending and (stage_steps >= steps_of(id, "tre_vien", 0.15) or stage_steps >= stage_len):
				_fire_ring(enemy, world, id)
			if stage_steps >= stage_len:
				enemy.contact_enabled = true
				_set_submerged(enemy, true)
				action(enemy, world, "lan")
				stage = Stage.VE
				stage_steps = 0
				stage_len = return_cap
			return false
		Stage.VE:
			var tgt := _ring_point(_ring_nearest(enemy.pos))
			var arrived := _travel(enemy, world, tgt, return_speed)
			if not arrived and stage_steps >= stage_len:
				enemy.pos = tgt  # lưới an toàn: không về được trong `ve_toi_da` (không nên xảy ra) → đặt thẳng
				arrived = true
			if arrived:
				s = _ring_nearest(enemy.pos)
				enemy.pos = _ring_point(s)  # khớp đúng vòng (travel coi < 0,5 px là tới)
				home = true
				_lay_on_ring(enemy)  # thân còn vắt trên bờ theo vết lặn về → xếp lại dọc vòng trước khi bật hitbox
				_set_submerged(enemy, false)
				_arm_contact(enemy, world)  # mảnh xếp lại ngay trên người đứng sát mép: không chạm oan (không có báo trước)
				return true
			return false
		Stage.LUOT:
			# Tới chỗ (hoặc hết thời gian lướt) → bước sau mới mở quạt: chuỗi đã kéo theo đầu, đuôi đứng đúng chỗ quạt mọc.
			var remain := fposmod(target_s - s, perim)
			if remain <= 0.001 or stage_steps > stage_len:
				_begin_fan(enemy, world, id)
			else:
				_swim(enemy, minf(remain, num(id, "toc_luot", 160.0) * enemy.speed_mult() * World.DT))
			return false
		Stage.QUAT:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				var half := deg_to_rad(num(id, "goc", 90.0) * 0.5)
				action(enemy, world, "quay_duoi")
				strike_fan(enemy, world, apex, aim, half, num(id, "ban_kinh", 64.0), dmg(world, id), _name(id))
				enemy.anim = "attack"
				stage = Stage.QUET
				stage_steps = 0
				stage_len = 12
			return false
		Stage.QUET:
			return stage_steps >= stage_len
		Stage.VACH:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				action(enemy, world, "phun")
				stage = Stage.PHUN
				stage_steps = 0
				shots = 0
				_fire_jets(enemy, world, id)
			return false
		Stage.PHUN:
			enemy.vel = Vector2.ZERO
			var gap := maxi(1, steps_of(id, "cach_vien", 0.08))
			if stage_steps % gap == 0:
				_fire_jets(enemy, world, id)
			return shots >= int(num(id, "vien_moi_tia", 5.0))
	return true


func _abort_attack(enemy: Enemy, world: World, _id: String) -> void:
	# (Thuồng Luồng không có pha; để đúng hợp đồng BossBase khi dữ liệu thêm pha: nổi lên, về vòng ở lúc nghỉ.)
	if submerged:
		_set_submerged(enemy, false)
		_arm_contact(enemy, world)
	_tail_unwarn(world)
	ring_pending = false
	struck = false
	enemy.contact_enabled = true
	home = enemy.pos.distance_to(_ring_point(_ring_nearest(enemy.pos))) < 0.5
	stage = Stage.NONE
	enemy.anim = "idle"
	enemy.vel = Vector2.ZERO


func _finish_attack(enemy: Enemy, world: World, _id: String) -> void:
	_tail_unwarn(world)
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"


# ---------------------------------------------------------------- A: đuôi thả đạn

func _tail_pos(enemy: Enemy) -> Vector2:
	return enemy.chain.pos[enemy.chain.size() - 1] if enemy.chain != null and enemy.chain.size() > 0 else enemy.pos


## Không bắn vào chỗ người chơi vừa đáp (tồn M1 lượt 4, người chơi 1: hết rồng ở dải bờ hẹp, `boi_vong` từ thân cách 1–2 ô tới người
## dưới 0,3 s): `tranh_diem_dap` s (2,0) đầu sau khi rồng hết, đầu **hoặc** đuôi (gốc viên) trong `cach_diem_dap` (80 px) quanh chỗ đáp
## (`land_pos`).
func _near_landing(enemy: Enemy, id: String, tail: Vector2) -> bool:
	var keep := num(id, "cach_diem_dap", 0.0)
	return keep > 0.0 and calm_steps <= steps_of(id, "tranh_diem_dap", 0.0) \
			and (tail.distance_to(land_pos) <= keep or enemy.pos.distance_to(land_pos) <= keep)


## Mọc vạch báo viên kế tiếp `lead` bước trước nhịp thả: từ đuôi, hướng chốt về người chơi lúc này, rộng = đường kính viên.
## Gần chỗ đáp (`_near_landing`) thì không mọc → nhịp đó không thả.
func _tail_warn(enemy: Enemy, world: World, id: String, lead: int) -> void:
	_tail_unwarn(world)
	var tail := _tail_pos(enemy)
	if _near_landing(enemy, id, tail):
		return
	var d := world.player.pos - tail
	if d.length_squared() < 0.0001:
		d = Vector2.DOWN
	var dv := d.normalized()
	var length := AIKit.ray_length(world.grid, tail, dv, num(id, "dai_vach_toi_da", 320.0))
	tail_tele = world.add_telegraph(Telegraph.line(tail, dv, length, num(id, "ban_kinh_dan", 4.0) * 2.0, tele_seconds(lead), enemy.uid,
		dmg(world, id)))


## Vạch bám đuôi đang bơi (hướng giữ nguyên), dài lại tới ô chặn đạn từ chỗ mới.
func _tail_follow(enemy: Enemy, world: World, id: String) -> void:
	if tail_tele == null:
		return
	var tail := _tail_pos(enemy)
	tail_tele.pos = tail
	tail_tele.length = AIKit.ray_length(world.grid, tail, tail_tele.dir, num(id, "dai_vach_toi_da", 320.0))


## Gỡ vạch đang báo (đòn hủy / bỏ nhịp thả). Vạch đã hết giờ thì world đã tự xóa — `erase` không làm gì.
func _tail_unwarn(world: World) -> void:
	if tail_tele != null:
		world.telegraphs.erase(tail_tele)
		tail_tele = null


## Thả một viên từ đuôi (mỗi `nhip`; vẫn tính nhịp khi bỏ qua — không dồn viên). Có `bao_truoc`: chỉ thả khi vạch báo của nhịp này
## đã mọc, theo đúng hướng vạch; gần chỗ đáp lúc thả thì gỡ vạch, không thả. `bao_truoc` 0: ngắm người chơi lúc thả (cách cũ).
func _tail_drop(enemy: Enemy, world: World, id: String) -> void:
	shots += 1
	var tail := _tail_pos(enemy)
	var warned := steps_of(id, "bao_truoc", 0.0) > 0
	if (warned and tail_tele == null) or _near_landing(enemy, id, tail):
		_tail_unwarn(world)
		return
	var d := world.player.pos - tail
	if warned:
		d = tail_tele.dir
		tail_tele = null  # vạch hết giờ đúng bước này (world xóa sau lượt quái)
	if d.length_squared() < 0.0001:
		d = Vector2.DOWN
	shoot(enemy, world, tail, d, num(id, "toc_dan", 60.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id), int(num(id, "loai_dan", 1.0)), _name(id))


# ---------------------------------------------------------------- B: lặn – trồi

## Đích của bóng đòn B: chỗ người chơi; riêng `tranh_diem_dap` s đầu sau khi rồng hết mà người chơi còn quanh chỗ đáp (≤ `cach_diem_dap`)
## thì nhắm điểm cách chỗ đáp đúng `cach_diem_dap`, về phía bóng (bóng trùng chỗ đáp → về phía tâm hồ).
func _shadow_goal(enemy: Enemy, world: World, id: String) -> Vector2:
	var p := world.player.pos
	var keep := num(id, "cach_diem_dap", 0.0)
	if keep <= 0.0 or calm_steps > steps_of(id, "tranh_diem_dap", 0.0) or p.distance_to(land_pos) > keep:
		return p
	var away := enemy.pos - land_pos
	if away.length_squared() < 1.0:
		away = (ring_min + ring_max) * 0.5 - land_pos
	if away.length_squared() < 0.0001:
		away = Vector2.UP
	return land_pos + away.normalized() * keep


func _begin_ring(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.VONG
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	world.add_telegraph(Telegraph.ring(enemy.pos, num(id, "ban_kinh", 20.0), tele_seconds(stage_len), enemy.uid, dmg(world, id)))


func _emerge(enemy: Enemy, world: World, id: String) -> void:
	_surface_head(enemy, world)
	action(enemy, world, "troi")
	enemy.anim = "attack"
	struck = strike_ring(enemy, world, enemy.pos, num(id, "ban_kinh", 20.0), dmg(world, id), _name(id))
	if struck:
		enemy.contact_enabled = false  # đầu nằm dưới chân người vừa trúng: không chạm thêm lúc nổi
	ring_pending = true
	stage = Stage.NOI
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "noi", 0.6))


## Vòng đạn tỏa từ đầu (`tre_vien` sau khi trồi): khe giữa hai viên hướng về người chơi vừa né ra.
func _fire_ring(enemy: Enemy, world: World, id: String) -> void:
	ring_pending = false
	var at := enemy.chain.pos[enemy.chain.main_index] if enemy.chain != null and enemy.chain.size() > 0 else enemy.pos
	var n := maxi(1, int(num(id, "so_vien", 10.0)))
	var a0 := (world.player.pos - at).angle() + PI / float(n)
	for i in n:
		shoot(enemy, world, at, Vector2.RIGHT.rotated(a0 + TAU * float(i) / float(n)), num(id, "toc_dan", 90.0),
			num(id, "ban_kinh_dan", 4.0), dmg(world, id, "st_vien"), int(num(id, "loai_dan", 0.0)), _name(id))


# ---------------------------------------------------------------- C: quẫy đuôi

func _begin_fan(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.QUAT
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.7))
	apex = enemy.chain.pos[enemy.chain.size() - 1] if enemy.chain != null and enemy.chain.size() > 0 else enemy.pos
	var d := world.player.pos - apex
	aim = d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	var half := deg_to_rad(num(id, "goc", 90.0) * 0.5)
	world.add_telegraph(Telegraph.fan(apex, aim, half, num(id, "ban_kinh", 64.0), tele_seconds(stage_len), enemy.uid, dmg(world, id)))


# ---------------------------------------------------------------- D (Ác Mộng): phun 3 tia nước

func _begin_jets(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.VACH
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	var d := world.player.pos - enemy.pos
	var base := d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
	jet_dirs = PackedVector2Array(AIKit.fan_dirs(base, maxi(1, int(num(id, "so_tia", 3.0))), num(id, "goc_tia", 20.0)))
	var width := num(id, "ban_kinh_dan", 4.0) * 2.0
	for dv in jet_dirs:
		var length := AIKit.ray_length(world.grid, enemy.pos, dv, num(id, "dai_vach_toi_da", 320.0))
		world.add_telegraph(Telegraph.line(enemy.pos, dv, length, width, tele_seconds(stage_len), enemy.uid, dmg(world, id)))


func _fire_jets(enemy: Enemy, world: World, id: String) -> void:
	enemy.anim = "attack"
	for dv in jet_dirs:
		shoot(enemy, world, enemy.pos, dv, num(id, "toc_dan", 140.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id),
			int(num(id, "loai_dan", 0.0)), _name(id))
	shots += 1


func _hash_extra() -> Array:
	return [s, home, submerged, stage, stage_steps, stage_len, aim, apex, target_s, shots, jet_dirs, intro_steps, calm_steps, ring_pending,
		struck, grace, land_pos, tail_tele.uid if tail_tele != null else 0]
