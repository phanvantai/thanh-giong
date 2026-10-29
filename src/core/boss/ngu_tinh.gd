class_name NguTinhAI
extends BossBase
## Trùm chương 1 — Ngư Tinh (docs/03 §3.3, §6; dữ liệu `assets/data/trum/ngu_tinh.json`). *Tương truyền*: cá thành tinh ở Biển Đông, mình dài,
## nuốt thuyền; Long Quân nung khối sắt ném vào miệng rồi chém làm ba khúc.
##
## Sơ đồ `c1_tru` (Cửa Biển): biển `~` ở trên, bờ đá dưới; 2 lò rèn `L` ở hai góc dưới. Hình học tính từ lưới lúc dựng (hàm thuần của
## sơ đồ, không vào băm): **mép nước** từng cột = mép dưới dải ô `~` liền từ mép trên xuống (`shore_y`); sơ đồ không có biển (dự phòng)
## → mép giả y = 120. Ghép mảnh (Chain.from_parts `manh`): đầu 48 × 40 (chính, ×1) + 10 đốt 24 × 24 + đuôi 32 × 24 (×0,5).
## Đầu nằm trong biển, tâm cách mép nước `bien.lui_dau` (18 px), mặt hướng người chơi; thân uốn khúc trong biển sau đầu (`_serpentine`).
## Lúc nghỉ đầu trôi dọc mép biển theo cột người chơi (`bien.toc_troi`). Vị trí đặt thẳng (`enemy.pos`, như Thuồng Luồng); lúc lặn bóng đi
## kiểu bay theo trường dòng (`AIKit.nav_dir`), đá `#` chặn.
## Chạm thân (03 §6): đầu 14 **chỉ khi nằm trên bờ** (đòn B) — ở biển đầu không gây chạm; đốt/đuôi 10 (ở biển người chơi không với tới);
## lúc há miệng (C) chạm thân của đầu = 30 (`ha_mieng`, đòn đã báo 0,8 s). Mảnh vừa trồi ngay trên người chơi: ân hạn không chạm tới khi
## người chơi ra khỏi vùng chạm của mảnh đó (như Thuồng Luồng — trồi không chạm oan).
## Điểm yếu (02 §11 V, `damage_factor`): đòn trúng **đầu** lúc miệng **há** ×3 (`mieng.he_so`; miệng ở mặt đầu hướng người chơi);
## đang **choáng** mọi mảnh ×2 (`mieng.he_so_choang`) → miệng lúc choáng ×6.
##
## Pha 1 (100–66%) A → B → A → C · pha 2 (66–33%) A → D → B → E → C · pha 3 (< 33%) A' → C' → B(+F) → C' (`chu_ky_pha`; lõi đổi pha).
## 03 §3.3 ghi chu kỳ pha 3 "A' → C' → B → F → C'" và F "Mỗi lần trồi (B): thêm vòng 16 viên" → F không chiếm chỗ riêng trong chu kỳ: là
## vòng đạn bắn đúng lúc B trồi (`don.F.gan_vao` = "B", `pha` [3]).
##   A "phun_nuoc" — miệng hé sáng `bao_truoc` (0,6 s; `mouth` = 1) + `so_vien` vạch đỏ mảnh (`rong_vach` 8 px) theo đúng đường các tia (hướng
##     chốt khi bắt đầu đòn) → `so_loat` (3) loạt cách `cach_loat` (0,4 s), mỗi loạt `so_vien` (5)
##     viên quạt `goc_quat` (60°), 110 px/s, 12 — cả 3 loạt cùng hướng vạch (vòi phun một hướng: thấy vạch là biết đường cả 3 loạt;
##     không vạch + nhắm lại từng loạt thì bot `trung_binh` trúng ~6 lần mỗi trận). A' (`A2`): 7 viên, cách 0,3 s.
##   B "truon_bo" — lặn `lan` (0,4 s: không bị ngắm, mọi mảnh tắt) → bóng đuổi người chơi `bong` (1,4 s) ở `toc_bong` (80 px/s) → vòng đỏ
##     `ban_kinh` (28) `bao_truoc` (0,8 s) đứng yên → trồi: người chơi trong vòng nhận `st` (25); đầu **nằm trên bờ** `nam_bo` (2 s, cơ hội
##     đánh đầu: chạm 14), thân bò từ mép biển tới đầu → lặn, bóng về biển (`bien.toc_ve`), thân xếp lại trong biển. Không phục kích rồng:
##     người chơi đang Hóa Rồng / rồng mới hết chưa đủ `cho_sau_rong` (1,2 s) thì bóng nằm im; `tranh_diem_dap` (2 s) sau khi rồng hết mà
##     người chơi còn trong `cach_diem_dap` (40 px) quanh chỗ đáp thì bóng nhắm điểm cách chỗ đáp đúng 40 px (như Thuồng Luồng).
##   C "ha_mieng" — lướt dọc mép biển tới cột người chơi (`toc_luot`, tối đa `luot_toi_da` s) → miệng đỏ rực + gầm (`boss_roar`) + vòng đỏ
##     quanh đầu `bao_truoc` (0,8 s) → **há** `ha` (2,5 s; `mouth` = 2): hút người chơi về phía đầu `hut` (30 px/s, có va tường), chạm đầu 30.
##     C' (`C2`): há 3,0 s, hút 40.
##   D "song_quet" (pha 2) — `bao_truoc` (1,0 s) cả sàn tô đỏ (dải `dai` từng hàng `cao_dai` 16 px, trừ **khe an toàn** `rong_khe` 32 px
##     dọc) → sóng ngang quét từ mép biển xuống `toc_song` (120 px/s): mỗi hàng đánh xuống đúng lúc dải của hàng đó hết giờ (báo trước dài
##     1,0 s + quãng sóng tới hàng), người chơi có tâm trong hàng mà ngoài khe nhận `st` (20, một lần mỗi đòn). Khe: cột rút theo seed
##     (`world.rng.ai`) trong `khe_cach_toi_thieu`–`khe_cach_toi_da` (24–64) px ngang từ người chơi, ô ở hàng người chơi đi được.
##   E "goi_ca" (pha 2) — tù và `bao_truoc` (0,6 s, `enemy_action "tu_va"`) → `so_con` (2) Cá Kiếm (quái do trùm gọi: minion, không Tinh Anh,
##     không vỏ sò) hiện ở bờ (vòng hiện 0,6 s của lõi), cách người chơi ≥ 48 px, cách đầu ≥ 40; tối đa `toi_da_song` (4) con sống.
##   F "vong_song" (pha 3, gắn vào B) — đúng bước B trồi: vòng `so_vien` (16) viên 90 px/s (12) từ chỗ trồi (tâm vòng đỏ), viên đầu nhắm
##     người chơi và bắn trước (trần đạn cắt từ viên cuối). `enemy_action "go_song"`.
##   G "chan_ret" (Ác Mộng, gắn vào B ở pha 3) — lúc đầu nằm trên bờ: mỗi đốt thân (10) nháy + vạch đỏ thẳng xuống `bao_truoc` (0,5 s) →
##     mỗi đốt bắn 1 viên thẳng xuống 70 px/s (12).
## **Khối Sắt Nung** (pha 3, 03 §3.3) — làm trọn ở đây (lõi không có `iron.gd`); tham số `sat_nung` của file data:
##   - Vào pha 3 bật 2 lò `world.grid.forge_cells` (`forge_lit`). Người chơi (không phải rồng) có tâm cách tâm ô lò ≤ `ban_kinh_nhat` (10) và
##     lò hết hồi (`forge_cd[i]` = 0) → nhặt 1 khối (`carry_iron`, mang tối đa 1; lò đó hồi `hoi_lo` 6 s). Sự kiện `iron_picked`.
##   - Đang mang + miệng **há** (`enemy.weak_open`) + đầu ngắm được + đường bắn thẳng (`grid.line_of_sight`) tới tâm đầu trong `tam` (360) px →
##     **đòn đánh kế tiếp** của người chơi là ném thay đòn vũ khí: AI chặn đúng bước cuối của 0,10 s ra tay (`player.windup_steps` = 1; hồi đòn
##     đã tính lúc bắt đầu ra tay nên nhịp đòn giữ nguyên), không có đạn vũ khí, không tính `shots_fired`. Sự kiện `iron_thrown`.
##   - Khối bay thẳng `toc` (200) px/s, bán kính `ban_kinh` (5); chỉ trúng **đầu** (miệng = cả đầu, xem điểm yếu) khi miệng còn há: **240 cố
##     định** (`st`; không nhân V / chí mạng / độ khó; nguồn "khoi_sat_nung") + **Choáng 4 s** (`choang`; `on_iron_hit`: hủy đòn đang dở,
##     `Status.apply_stun(…, true)`; miệng há suốt lúc choáng → miệng ×6, mảnh khác ×2). Sự kiện `iron_hit`.
##   - Trượt: miệng khép trước khi tới / vào ô chặn đạn / bay quá `tam` → khối rơi, tan (`iron_miss`, lý do khep | tuong | tam); phải lấy lại.
##     Mỗi lúc chỉ một khối bay.
##   - Lúc Choáng lõi bỏ `ai.tick` → cơ chế sắt **dừng** suốt 4 s: khối đang mang giữ trên đầu (không ném — choáng không gia hạn nên ném lúc
##     đó là phí khối), không nhặt; hồi lò vẫn chạy (bù số bước bị bỏ ở bước AI đầu tiên sau choáng). `on_iron_hit` lúc đang choáng: không gia hạn.
##   Hết choáng: miệng khép, nghỉ `nghi_giua_don` rồi đi tiếp chu kỳ. Không bắt buộc dùng sắt nung để thắng.
## Chết: `enemy_action "ba_khuc"` (`parts` = đầu, giữa thân, đuôi) — view tách ba khúc, chậm thời gian 1,2 s → tranh `t2_ba_khuc` (luồng F).
##
## Đọc cho view / bot (luồng F, C): `mouth` (hình: 0 khép · 1 hé sáng · 2 há — gầm mở đầu há hình nhưng điểm yếu vẫn đóng; luật đọc
## `enemy.weak_open`), `on_shore`, `submerged`, `iron_stunned` (choáng do sắt nung), `wave_gap` (tâm khe x, < 0 = không có sóng) + `wave_gap_w` +
## `wave_front_y()`, `pulling` (px/s hút, 0 = không), `iron_hits`; sắt nung: `forge_lit` / `forges_lit()`, `forge_cd` (bước hồi từng lò theo chỉ
## số `grid.forge_cells`, 0 = có sắt), `carry_iron` (người chơi đang mang), `iron_flying` + `iron_pos` + `iron_vel` (khối đang bay).
## Sự kiện `enemy_action.action`: troi, lan, he_mieng, phun, gam_mieng, ha, khep, song_quet, tu_va, go_song (vòng sóng F lúc trồi), chan_ret,
## lo_ren_bat, choang_sat, het_choang, ba_khuc. Sự kiện riêng của sắt nung: `iron_picked {uid, forge, cell, pos}`, `iron_thrown {uid, pos, dir}`,
## `iron_hit {uid, pos, amount}`, `iron_miss {uid, pos, reason}`. id đòn trong `player_hit.attack` / đạn: `ten` của đòn; chạm thân: "cham".

enum Stage { NONE, HE, PHUN, LAN, BONG, VONG, NAM, VE, LUOT, GAM, HA, SONG, TU_VA }

const NO_WATER_Y := 120.0   # mép nước giả khi sơ đồ không có biển `~`

# ---------------------------------------------------------------- hình học (setup; hàm thuần của sơ đồ)
var shore_y: PackedFloat32Array = PackedFloat32Array()  # mép nước từng cột (px), −1 = cột không có biển
var sea_c0: int = 1
var sea_c1: int = 14
var sea_top: float = 16.0      # mép trên vùng biển
var shore_top: float = 144.0   # mép nước cao nhất (đầu sóng D)
var floor_bottom: float = 400.0
var chain_len: float = 230.0

# ---------------------------------------------------------------- tham số
var head_back: float = 18.0
var drift_speed: float = 50.0
var return_speed: float = 220.0
var return_cap: int = 180
var mouth_mult: float = 3.0
var stun_mult: float = 2.0
var stun_s: float = 4.0
var iron_pick_r: float = 10.0
var iron_cd_steps: int = 360
var iron_speed: float = 200.0
var iron_dmg: float = 240.0
var iron_range: float = 360.0
var iron_radius: float = 5.0

# ---------------------------------------------------------------- trạng thái (băm qua _hash_extra)
var stage: int = Stage.NONE
var stage_steps: int = 0
var stage_len: int = 0
var volleys: int = 0
var aim_dir: Vector2 = Vector2.DOWN   # hướng phun của đòn A (chốt lúc hết báo trước)
var mouth: int = 0
var submerged: bool = false
var home: bool = true
var on_shore: bool = false
var biting: bool = false
var bite_dmg: float = 0.0
var pulling: float = 0.0
var intro_steps: int = 0
var ret_steps: int = 0
var calm_steps: int = 1 << 20
var land_pos: Vector2 = Vector2.ZERO
var contact_base: PackedFloat32Array = PackedFloat32Array()
var grace: PackedByteArray = PackedByteArray()
var g_state: int = 0              # Ác Mộng G: 0 không · 1 chờ đầu nằm bờ · 2 đang nháy · 3 xong
var g_steps: int = 0
var wave_gap: float = -1.0
var wave_gap_w: float = 32.0
var wave_y0: float = 0.0
var wave_rows: PackedInt32Array = PackedInt32Array()   # bước đánh xuống của từng hàng (tính từ đầu đòn)
var wave_next: int = 0
var wave_hit: bool = false
var ring_on_emerge: bool = false  # đòn B đang chạy có vòng sóng F lúc trồi (pha 3)
var iron_stunned: bool = false    # đang choáng do sắt nung (lõi bỏ AI khi Choáng → bước AI đầu tiên sau đó khép miệng)
var iron_hits: int = 0
# Khối Sắt Nung (pha 3)
var forge_lit: bool = false
var forge_cd: PackedInt32Array = PackedInt32Array()   # bước hồi còn lại từng lò (chỉ số theo `grid.forge_cells`); 0 = có sắt
var carry_iron: bool = false
var iron_flying: bool = false
var iron_pos: Vector2 = Vector2.ZERO
var iron_vel: Vector2 = Vector2.ZERO
var iron_travel: float = 0.0
var iron_last_step: int = -1      # bước World của lần tính hồi lò gần nhất (bù các bước lõi bỏ AI lúc Choáng)


func _setup_boss(enemy: Enemy, world: World) -> void:
	var bien: Dictionary = params.get("bien", {}) if params.get("bien") is Dictionary else {}
	head_back = float(bien.get("lui_dau", 18.0))
	drift_speed = float(bien.get("toc_troi", params.get("toc", 50.0)))
	return_speed = float(bien.get("toc_ve", 220.0))
	return_cap = World.steps(float(bien.get("ve_toi_da", 3.0)))
	var mi: Dictionary = params.get("mieng", {}) if params.get("mieng") is Dictionary else {}
	mouth_mult = float(mi.get("he_so", 3.0))
	stun_mult = float(mi.get("he_so_choang", 2.0))
	var sn: Dictionary = params.get("sat_nung", {}) if params.get("sat_nung") is Dictionary else {}
	stun_s = float(sn.get("choang", 4.0))
	iron_pick_r = float(sn.get("ban_kinh_nhat", 10.0))
	iron_cd_steps = World.steps(float(sn.get("hoi_lo", 6.0)))
	iron_speed = float(sn.get("toc", 200.0))
	iron_dmg = float(sn.get("st", 240.0))
	iron_range = float(sn.get("tam", 360.0))
	iron_radius = float(sn.get("ban_kinh", 5.0))
	forge_cd = PackedInt32Array()
	forge_cd.resize(world.grid.forge_cells.size())
	_compute_geometry(world)
	enemy.chain = Chain.from_parts(params.get("manh", []), enemy.pos, Vector2.UP, Spawner.boss_damage_scale(world))
	chain_len = enemy.chain.total_length()
	contact_base = enemy.chain.contact.duplicate()
	grace = PackedByteArray()
	grace.resize(enemy.chain.size())
	enemy.pos = _home_point(enemy.pos.x)
	enemy.facing = Vector2.DOWN
	_lay_home(enemy)
	home = true
	submerged = false
	on_shore = false
	enemy.weak_part = enemy.chain.main_index
	_set_mouth(enemy, 0)
	var intro: Dictionary = params.get("mo_dau", {}) if params.get("mo_dau") is Dictionary else {}
	intro_steps = -1 if float(intro.get("gam", 0.0)) > 0.0 else 0
	calm_steps = 0 if world.player.state == Player.State.DRAGON else 1 << 20
	_apply_contacts(enemy)


# ---------------------------------------------------------------- hình học

## Mép nước từng cột, vùng cột có biển, đáy sàn.
func _compute_geometry(world: World) -> void:
	var g := world.grid
	shore_y = PackedFloat32Array()
	shore_y.resize(Grid.W)
	sea_c0 = -1
	sea_c1 = -1
	sea_top = INF
	for x in Grid.W:
		shore_y[x] = -1.0
		var y := 0
		while y < Grid.H and g.tile(Vector2i(x, y)) != Grid.DEEP:
			y += 1
		if y >= Grid.H or y > 3:
			continue  # biển phải bắt đầu sát mép trên (03 §3.1: hàng 1–8)
		var top := y
		while y < Grid.H and g.tile(Vector2i(x, y)) == Grid.DEEP:
			y += 1
		if g.blocks_walk(Vector2i(x, y), false):
			continue  # dưới dải nước là vách (cột viền c1_tru): không phải mép bờ
		shore_y[x] = float(y * Grid.TILE)
		sea_top = minf(sea_top, float(top * Grid.TILE))
		if sea_c0 < 0:
			sea_c0 = x
		sea_c1 = x
	if sea_c0 < 0:
		sea_c0 = 1
		sea_c1 = Grid.W - 2
		sea_top = float(Grid.TILE)
		for x in range(sea_c0, sea_c1 + 1):
			shore_y[x] = NO_WATER_Y
	shore_top = INF
	for x in range(sea_c0, sea_c1 + 1):
		if shore_y[x] >= 0.0:
			shore_top = minf(shore_top, shore_y[x])
	floor_bottom = shore_top
	for y in Grid.H:
		for x in Grid.W:
			if not g.blocks_walk(Vector2i(x, y), false):
				floor_bottom = maxf(floor_bottom, float((y + 1) * Grid.TILE))


## Mép nước tại hoành độ x (cột không có biển → cột có biển gần nhất).
func water_y(x: float) -> float:
	var col := clampi(floori(x / Grid.TILE), sea_c0, sea_c1)
	if shore_y[col] >= 0.0:
		return shore_y[col]
	for k in range(1, Grid.W):
		for c: int in [col - k, col + k]:
			if c >= sea_c0 and c <= sea_c1 and shore_y[c] >= 0.0:
				return shore_y[c]
	return NO_WATER_Y


func _clamp_head_x(x: float, margin: float = 20.0) -> float:
	var lo := float(sea_c0 * Grid.TILE) + margin
	var hi := float((sea_c1 + 1) * Grid.TILE) - margin
	return clampf(x, lo, maxf(lo, hi))


## Chỗ đầu nằm ở biển theo hoành độ x: tâm đầu cách mép nước `lui_dau` về phía biển.
func _home_point(x: float) -> Vector2:
	var hx := _clamp_head_x(x)
	return Vector2(hx, maxf(sea_top + 12.0, water_y(hx) - head_back))


## Vết uốn khúc trong biển từ `h` (điểm gần, ở mép biển) vào sâu, dài ≥ `total`: lên 22 px, rồi chạy ngang hết bề rộng biển, lên 26 px,
## chạy ngược lại... Trả mảng từ **xa** tới **gần** (`h` cuối) — đúng thứ tự `Chain.trail`.
func _serpentine(h: Vector2, total: float) -> PackedVector2Array:
	var x_lo := float(sea_c0 * Grid.TILE) + 12.0
	var x_hi := float((sea_c1 + 1) * Grid.TILE) - 12.0
	var top := sea_top + 12.0
	var pts: Array[Vector2] = [h]
	var cur := h
	var length := 0.0
	var dir := 1.0 if h.x < (x_lo + x_hi) * 0.5 else -1.0
	var nxt := Vector2(cur.x, maxf(top, cur.y - 22.0))
	length += cur.distance_to(nxt)
	pts.append(nxt)
	cur = nxt
	var legs := 0
	while length < total + 4.0 and legs < 16:
		nxt = Vector2(x_hi if dir > 0.0 else x_lo, cur.y)
		length += cur.distance_to(nxt)
		pts.append(nxt)
		cur = nxt
		nxt = Vector2(cur.x, maxf(top, cur.y - 26.0))
		length += cur.distance_to(nxt)
		pts.append(nxt)
		cur = nxt
		dir = -dir
		legs += 1
	var out := PackedVector2Array()
	for i in range(pts.size() - 1, -1, -1):
		out.append(pts[i])
	return out


## Xếp thân uốn khúc trong biển sau đầu (đầu ở chỗ nghỉ).
func _lay_home(enemy: Enemy) -> void:
	if enemy.chain == null:
		return
	enemy.chain.trail = _serpentine(enemy.pos, chain_len)
	enemy.chain.move_head(enemy.pos)


## Xếp thân bò từ mép biển (cột gần đầu) lên tới đầu đang nằm trên bờ; phần còn lại uốn trong biển.
func _lay_crawl(enemy: Enemy) -> void:
	if enemy.chain == null:
		return
	var ex := _clamp_head_x(enemy.pos.x, 12.0)
	var entry := Vector2(ex, water_y(ex) - 6.0)
	var t := _serpentine(entry, maxf(0.0, chain_len - entry.distance_to(enemy.pos)))
	t.append(enemy.pos)
	enemy.chain.trail = t
	enemy.chain.move_head(enemy.pos)


## Tâm đầu = `enemy.pos` (mảnh chính là đốt 0; `chain.pos[0]` chỉ được lõi kéo theo sau khi AI chạy xong bước).
func head_pos(enemy: Enemy) -> Vector2:
	return enemy.pos


## Miệng: điểm trước đầu theo hướng mặt (gốc đạn phun).
func mouth_pos(enemy: Enemy) -> Vector2:
	return head_pos(enemy) + enemy.facing * 14.0


## Móc chỗ đáp Hóa Rồng (LongKhi.landing_context, story 007 — chơi thử trọn game 29/10 B lỗi 6): ô `q` nằm trong dải trước miệng
## (`mieng.tranh_dap` = [dài, nửa rộng] px theo hướng mặt) thì không an toàn — rồng đáp trước miệng đúng lúc há miệng hút. Ví dụ: đầu ở
## (128, 60) mặt xuống → (128, 150) không an toàn, (40, 150) an toàn.
func landing_unsafe(enemy: Enemy, _world: World, q: Vector2) -> bool:
	var band: Array = (params.get("mieng", {}) as Dictionary).get("tranh_dap", []) if params.get("mieng") is Dictionary else []
	if band.size() < 2 or not enemy.alive:
		return false
	var f := enemy.facing.normalized() if enemy.facing != Vector2.ZERO else Vector2.DOWN
	var v := q - mouth_pos(enemy)
	var along := v.dot(f)
	return along > -8.0 and along < float(band[0]) and absf(v.cross(f)) < float(band[1])


## Đặt trạng thái miệng (0 khép · 1 hé · 2 há) và điểm yếu của lõi: há ⇔ `enemy.weak_open` (tự ngắm ưu tiên, khối sắt nung trúng được).
func _set_mouth(enemy: Enemy, m: int) -> void:
	mouth = m
	enemy.weak_open = m == 2


func forges_lit() -> bool:
	return forge_lit


## Đầu sóng D (px) lúc này; −1 nếu không có sóng / còn báo trước.
func wave_front_y() -> float:
	if wave_gap < 0.0 or stage != Stage.SONG:
		return -1.0
	var lead := steps_of("D", "bao_truoc", 1.0)
	if stage_steps < lead:
		return -1.0
	return wave_y0 + float(stage_steps - lead) * World.DT * num("D", "toc_song", 120.0)


# ---------------------------------------------------------------- mỗi bước

func tick(enemy: Enemy, world: World) -> void:
	var p := world.player
	if p.state == Player.State.DRAGON:
		calm_steps = 0
	elif calm_steps < (1 << 20):
		if calm_steps == 0:
			land_pos = p.pos  # bước đầu tiên sau dragon_ended: chỗ đáp
		calm_steps += 1
	if iron_stunned:
		# Lõi bỏ `ai.tick` suốt lúc Choáng → đây là bước đầu tiên sau choáng: khép miệng, nghỉ rồi đi tiếp chu kỳ.
		iron_stunned = false
		_set_mouth(enemy, 0)
		enemy.anim = "idle"
		rest_steps = rest_between
		action(enemy, world, "het_choang")
	super.tick(enemy, world)
	_release_grace(enemy, world)
	_tick_iron(enemy, world)


func _ready_for_next(_enemy: Enemy, _world: World) -> bool:
	return home and not submerged and intro_steps == 0


## Nghỉ giữa đòn: gầm mở đầu; chưa về biển thì bóng về; ở biển thì trôi dọc mép theo cột người chơi, mặt hướng người chơi.
func _tick_rest(enemy: Enemy, world: World) -> void:
	if intro_steps != 0:
		_tick_intro(enemy, world)
		return
	if not home:
		ret_steps += 1
		_return_home(enemy, world, ret_steps >= return_cap)
		return
	_set_mouth(enemy, 0)
	_drift(enemy, world, drift_speed)
	enemy.anim = "walk" if enemy.vel.length_squared() > 1.0 else "idle"


func _tick_intro(enemy: Enemy, world: World) -> void:
	enemy.vel = Vector2.ZERO
	if intro_steps < 0:
		intro_steps = maxi(1, World.steps(float((params["mo_dau"] as Dictionary).get("gam", 1.2))))
		stage_steps = 0
		action(enemy, world, "troi")
		world.push_event(Events.BOSS_ROAR, {"uid": enemy.uid, "kind": enemy.kind})
	stage_steps += 1
	intro_steps -= 1
	var half := stage_steps <= World.steps(0.6)
	mouth = 2 if half else 0   # há gầm (chỉ hình) — điểm yếu (`enemy.weak_open`: damage_factor, sắt nung, tự ngắm) vẫn đóng lúc mở đầu
	enemy.anim = "attack" if half else "idle"
	_face_player(enemy, world)
	if intro_steps == 0:
		stage_steps = 0
		_set_mouth(enemy, 0)


func _face_player(enemy: Enemy, world: World) -> void:
	var d := world.player.pos - enemy.pos
	if d.length_squared() > 0.0001:
		enemy.facing = d.normalized()


## Trôi dọc mép biển về cột người chơi (một bước, tối đa `px_per_s`). Trả true khi đã tới.
func _drift(enemy: Enemy, world: World, px_per_s: float) -> bool:
	var tgt := _home_point(world.player.pos.x)
	var old := enemy.pos
	var stepd := px_per_s * enemy.speed_mult() * World.DT
	var d := tgt - enemy.pos
	if d.length() <= stepd:
		enemy.pos = tgt
	elif stepd > 0.0:
		enemy.pos += d.normalized() * stepd
	enemy.vel = (enemy.pos - old) / World.DT
	_face_player(enemy, world)
	return enemy.pos.distance_to(tgt) < 0.5


## Đi tới `target` lúc lặn: đường kiểu bay (qua nước và bờ, đá chặn). Trả true khi tới.
func _travel(enemy: Enemy, world: World, target: Vector2, px_per_s: float) -> bool:
	var d := target - enemy.pos
	var stepd := px_per_s * enemy.speed_mult() * World.DT
	var old := enemy.pos
	if d.length() <= maxf(stepd, 0.01):
		enemy.pos = target
	elif stepd > 0.0:
		var dirv := AIKit.nav_dir(world, enemy.pos, target, true, enemy.radius * 0.5)
		if dirv == Vector2.ZERO:
			dirv = d.normalized()
		enemy.pos = world.grid.move_circle(enemy.pos, dirv * stepd, enemy.radius * 0.5, true)
	enemy.vel = (enemy.pos - old) / World.DT
	if (enemy.pos - old).length_squared() > 0.0001:
		enemy.facing = (enemy.pos - old).normalized()
	return enemy.pos.distance_to(target) < 0.5


## Bóng lặn về chỗ nghỉ ở biển (cột hiện tại); tới nơi (hoặc `snap`) thì xếp thân, trồi ở biển. Trả true khi đã về.
func _return_home(enemy: Enemy, world: World, snap: bool) -> bool:
	var tgt := _home_point(enemy.pos.x)
	var arrived := _travel(enemy, world, tgt, return_speed)
	if not arrived and snap:
		enemy.pos = tgt
		arrived = true
	if arrived:
		enemy.pos = tgt
		enemy.facing = Vector2.DOWN
		_lay_home(enemy)
		home = true
		on_shore = false
		ret_steps = 0
		_set_submerged(enemy, false)
		_arm_contact(enemy, world)
		_face_player(enemy, world)
	return arrived


func _set_submerged(enemy: Enemy, on: bool) -> void:
	submerged = on
	enemy.targetable = not on
	if enemy.chain != null:
		enemy.chain.set_all_enabled(not on)
	_apply_contacts(enemy)


# ---------------------------------------------------------------- chạm thân + ân hạn

## Sát thương chạm từng mảnh theo trạng thái: đầu 0 ở biển, gốc (14) khi nằm bờ, `bite_dmg` (30) khi há; mảnh đang ân hạn 0.
func _apply_contacts(enemy: Enemy) -> void:
	var ch := enemy.chain
	if ch == null or contact_base.size() != ch.size():
		return
	for j in ch.size():
		var c := contact_base[j]
		if j == ch.main_index:
			if biting:
				c = bite_dmg
			elif not on_shore:
				c = 0.0
		ch.contact[j] = 0.0 if grace[j] != 0 else c


func _reach(enemy: Enemy, world: World, j: int) -> float:
	return enemy.chain.radius[j] + float(world.player.stats.get("hb_bullet", 4.0))


## Vừa bật mảnh từ lặn: mảnh nào nằm trên vùng chạm của người chơi → ân hạn (không chạm) tới khi người chơi ra khỏi vùng chạm đó.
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
	_apply_contacts(enemy)


func _release_grace(enemy: Enemy, world: World) -> void:
	var ch := enemy.chain
	if ch == null or grace.size() != ch.size():
		return
	var changed := false
	for j in ch.size():
		if grace[j] == 0:
			continue
		var r := _reach(enemy, world, j)
		if ch.enabled[j] == 0 or ch.pos[j].distance_squared_to(world.player.pos) > r * r:
			grace[j] = 0
			changed = true
	if changed:
		_apply_contacts(enemy)


# ---------------------------------------------------------------- đòn

func _name(id: String) -> String:
	return str(don(id).get("ten", id))


func _begin_attack(enemy: Enemy, world: World, id: String) -> void:
	stage_steps = 0
	volleys = 0
	match id:
		"A", "A2":
			stage = Stage.HE
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
			_set_mouth(enemy, 1)
			enemy.anim = "windup"
			enemy.vel = Vector2.ZERO
			_face_player(enemy, world)
			var d := world.player.pos - mouth_pos(enemy)
			aim_dir = d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
			enemy.facing = aim_dir
			var at := mouth_pos(enemy)
			var w := num(id, "rong_vach", 8.0)
			for dv in _fan(id):
				world.add_telegraph(Telegraph.line(at, dv, AIKit.ray_length(world.grid, at, dv, num(id, "dai_vach_toi_da", 320.0)), w,
					tele_seconds(stage_len), enemy.uid, dmg(world, id)))
			action(enemy, world, "he_mieng")
		"B":
			_set_mouth(enemy, 0)
			ring_on_emerge = _ring_active(enemy)
			home = false
			on_shore = false
			_set_submerged(enemy, true)
			action(enemy, world, "lan")
			stage = Stage.LAN
			stage_len = maxi(1, steps_of(id, "lan", 0.4))
			enemy.anim = "idle"
			enemy.vel = Vector2.ZERO
		"C", "C2":
			stage = Stage.LUOT
			stage_len = maxi(1, steps_of(id, "luot_toi_da", 1.0))
			enemy.anim = "walk"
		"D":
			_begin_wave(enemy, world, id)
		"E":
			stage = Stage.TU_VA
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
			enemy.anim = "windup"
			enemy.vel = Vector2.ZERO
			action(enemy, world, "tu_va")
		_:
			stage = Stage.NONE
			stage_len = 1


func _begin_attached(_enemy: Enemy, _world: World, id: String, _base: String) -> void:
	if id == "G":
		g_state = 1
		g_steps = 0


func _tick_attack(enemy: Enemy, world: World, id: String, _step: int) -> bool:
	stage_steps += 1
	match stage:
		Stage.HE:
			enemy.facing = aim_dir
			if stage_steps >= stage_len:
				stage = Stage.PHUN
				stage_steps = 0
				action(enemy, world, "phun")
				enemy.anim = "attack"
				_fire_volley(enemy, world, id)
			return false
		Stage.PHUN:
			var gap := maxi(1, steps_of(id, "cach_loat", 0.4))
			if stage_steps >= gap:
				stage_steps = 0
				if volleys < int(num(id, "so_loat", 3.0)):
					_fire_volley(enemy, world, id)
				else:
					_set_mouth(enemy, 0)
					enemy.anim = "idle"
					return true
			return false
		Stage.LAN:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				stage = Stage.BONG
				stage_steps = 0
				stage_len = maxi(1, steps_of(id, "bong", 1.4))
			return false
		Stage.BONG:
			if calm_steps <= steps_of(id, "cho_sau_rong", 1.2):
				stage_steps = 0  # người chơi đang là rồng / rồng vừa hết: bóng nằm im, đủ chờ thì đuổi lại trọn `bong`
				enemy.vel = Vector2.ZERO
				return false
			_travel(enemy, world, _shadow_goal(enemy, world, id), num(id, "toc_bong", 80.0))
			if stage_steps >= stage_len:
				_begin_ring(enemy, world, id)
			return false
		Stage.VONG:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				_emerge(enemy, world, id)
			return false
		Stage.NAM:
			enemy.vel = Vector2.ZERO
			enemy.anim = "attack" if stage_steps < 12 else "idle"
			_tick_legs(enemy, world)
			if stage_steps >= stage_len:
				on_shore = false
				_set_submerged(enemy, true)
				action(enemy, world, "lan")
				stage = Stage.VE
				stage_steps = 0
				stage_len = return_cap
			return false
		Stage.VE:
			return _return_home(enemy, world, stage_steps >= stage_len)
		Stage.LUOT:
			var there := _drift(enemy, world, num(id, "toc_luot", 120.0))
			if there or stage_steps >= stage_len:
				_begin_gape(enemy, world, id)
			return false
		Stage.GAM:
			enemy.vel = Vector2.ZERO
			_face_player(enemy, world)
			if stage_steps >= stage_len:
				stage = Stage.HA
				stage_steps = 0
				stage_len = maxi(1, steps_of(id, "ha", 2.5))
				_set_mouth(enemy, 2)
				biting = true
				bite_dmg = dmg(world, id)
				pulling = num(id, "hut", 30.0)
				enemy.contact_attack = _name(id)
				enemy.anim = "attack"
				_apply_contacts(enemy)
				action(enemy, world, "ha")
			return false
		Stage.HA:
			enemy.vel = Vector2.ZERO
			_face_player(enemy, world)
			_pull_player(enemy, world)
			if stage_steps >= stage_len:
				_close_mouth(enemy, world)
				return true
			return false
		Stage.SONG:
			return _tick_wave(enemy, world, id)
		Stage.TU_VA:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				_call_fish(enemy, world, id)
				enemy.anim = "idle"
				return true
			return false
	return true


func _abort_attack(enemy: Enemy, world: World, _id: String) -> void:
	_drop_telegraphs(enemy, world)
	biting = false
	pulling = 0.0
	enemy.contact_attack = "cham"
	_set_mouth(enemy, 0)
	wave_gap = -1.0
	wave_rows = PackedInt32Array()
	g_state = 0
	ring_on_emerge = false
	if submerged or on_shore:
		# Đang lặn / nằm trên bờ: lặn về biển ở lúc nghỉ (`_tick_rest` → `_return_home`).
		on_shore = false
		home = false
		ret_steps = 0
		_set_submerged(enemy, true)
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"
	enemy.vel = Vector2.ZERO
	_apply_contacts(enemy)


func _finish_attack(enemy: Enemy, _world: World, _id: String) -> void:
	stage = Stage.NONE
	stage_steps = 0
	g_state = 0
	ring_on_emerge = false
	enemy.anim = "idle"


## Xóa báo trước của trùm (hủy đòn giữa chừng: choáng sắt nung — lõi đổi pha tự xóa).
func _drop_telegraphs(enemy: Enemy, world: World) -> void:
	var keep: Array[Telegraph] = []
	for t in world.telegraphs:
		if t.owner_uid != enemy.uid:
			keep.append(t)
	world.telegraphs = keep


## Pha 3: bật 2 lò rèn (mọi lò có sắt ngay).
func _on_phase(enemy: Enemy, world: World, phase: int) -> void:
	if phase >= 3 and not forge_lit and not world.grid.forge_cells.is_empty():
		forge_lit = true
		forge_cd = PackedInt32Array()
		forge_cd.resize(world.grid.forge_cells.size())
		iron_last_step = world.step_index
		action(enemy, world, "lo_ren_bat")


## Khối sắt nung vừa trúng miệng đang há (240 đã trừ ở `_fly_iron`). Hủy đòn đang dở, Choáng `sat_nung.choang` (4 s); đang choáng thì
## không gia hạn.
func on_iron_hit(enemy: Enemy, world: World) -> void:
	if not enemy.alive or enemy.is_stunned():
		return
	if current != "":
		_abort_attack(enemy, world, current)
		current = ""
		attack_steps = 0
	if Status.apply_stun(world, enemy, stun_s, true):
		iron_stunned = true
		_set_mouth(enemy, 2)   # miệng há suốt lúc choáng: miệng ×3 × choáng ×2 = ×6 (02 §11)
		enemy.vel = Vector2.ZERO
		action(enemy, world, "choang_sat")


func on_death(enemy: Enemy, world: World) -> void:
	pulling = 0.0
	_set_mouth(enemy, 0)
	forge_lit = false
	carry_iron = false
	iron_flying = false
	var ch := enemy.chain
	var parts: Array = []
	if ch != null and ch.size() > 0:
		parts = [ch.pos[0], ch.pos[ch.size() / 2], ch.pos[ch.size() - 1]]
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "ba_khuc", "parts": parts})


## Hệ số V (02 §11): đầu lúc miệng há (điểm yếu mở `enemy.weak_open` — không xét hình `mouth`) ×3; đang choáng mọi mảnh ×2.
func damage_factor(enemy: Enemy, _world: World, _hit_pos: Vector2) -> float:
	var v := 1.0
	if enemy.is_stunned():
		v *= stun_mult
	if enemy.weak_open and enemy.chain != null and enemy.last_hit_part == enemy.chain.main_index:
		v *= mouth_mult
	return v


# ---------------------------------------------------------------- A, F: đạn

## Hướng các tia của đòn A (quạt `goc_quat` quanh `aim_dir`, `so_vien` tia), tia gần `aim_dir` nhất trước — trần đạn cắt thì cắt tia rìa,
## tia nhắm người chơi vẫn còn.
func _fan(id: String) -> Array[Vector2]:
	var n := maxi(1, int(num(id, "so_vien", 5.0)))
	var dirs := AIKit.fan_dirs(aim_dir, n, num(id, "goc_quat", 60.0) / float(maxi(1, n - 1)), 1)
	var out: Array[Vector2] = []
	var used := PackedByteArray()
	used.resize(dirs.size())
	for k in dirs.size():
		var best := -1
		for i in dirs.size():
			if used[i] == 0 and (best < 0 or dirs[i].dot(aim_dir) > dirs[best].dot(aim_dir) + 1e-6):
				best = i
		used[best] = 1
		out.append(dirs[best])
	return out


func _fire_volley(enemy: Enemy, world: World, id: String) -> void:
	enemy.facing = aim_dir
	var at := mouth_pos(enemy)
	for dv in _fan(id):
		shoot(enemy, world, at, dv, num(id, "toc_dan", 110.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id),
			int(num(id, "loai_dan", 1.0)), _name(id))
	volleys += 1


## Vòng sóng F từ `at`: viên 0 nhắm người chơi, bắn trước (trần đạn cắt từ viên cuối).
func _fire_ring(enemy: Enemy, world: World, id: String, at: Vector2) -> void:
	var n := maxi(1, int(num(id, "so_vien", 16.0)))
	var a0 := (world.player.pos - at).angle()
	for i in n:
		shoot(enemy, world, at, Vector2.RIGHT.rotated(a0 + TAU * float(i) / float(n)), num(id, "toc_dan", 90.0),
			num(id, "ban_kinh_dan", 4.0), dmg(world, id), int(num(id, "loai_dan", 0.0)), _name(id))


# ---------------------------------------------------------------- B: trườn lên bờ

## Đích bóng: người chơi; riêng `tranh_diem_dap` s đầu sau khi rồng hết mà người chơi còn quanh chỗ đáp → điểm cách chỗ đáp `cach_diem_dap`.
func _shadow_goal(enemy: Enemy, world: World, id: String) -> Vector2:
	var p := world.player.pos
	var keep := num(id, "cach_diem_dap", 0.0)
	if keep <= 0.0 or calm_steps > steps_of(id, "tranh_diem_dap", 0.0) or p.distance_to(land_pos) > keep:
		return p
	var away := enemy.pos - land_pos
	if away.length_squared() < 1.0:
		away = Vector2.UP
	return land_pos + away.normalized() * keep


## Đòn F gắn vào B ở pha hiện tại? (`don.F.gan_vao` = "B" và `pha` chứa pha của trùm; `pha` rỗng = mọi pha.)
func _ring_active(enemy: Enemy) -> bool:
	var f := don("F")
	if f.is_empty() or str(f.get("gan_vao", "")) != "B":
		return false
	var ph := _int_list(f.get("pha", []))
	return ph.is_empty() or ph.has(enemy.phase)


func _begin_ring(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.VONG
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.8))
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	world.add_telegraph(Telegraph.ring(enemy.pos, num(id, "ban_kinh", 28.0), tele_seconds(stage_len), enemy.uid, dmg(world, id)))


func _emerge(enemy: Enemy, world: World, id: String) -> void:
	on_shore = true
	_lay_crawl(enemy)
	_set_submerged(enemy, false)
	_arm_contact(enemy, world)
	action(enemy, world, "troi")
	enemy.anim = "attack"
	_face_player(enemy, world)
	strike_ring(enemy, world, enemy.pos, num(id, "ban_kinh", 28.0), dmg(world, id), _name(id))
	if ring_on_emerge:
		ring_on_emerge = false
		action(enemy, world, "go_song")
		_fire_ring(enemy, world, "F", enemy.pos)
	stage = Stage.NAM
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "nam_bo", 2.0))
	if g_state == 1:
		_begin_legs(enemy, world)


## Ác Mộng G: vạch đỏ thẳng xuống từ mỗi đốt thân (không đầu, không đuôi) `bao_truoc` s.
func _begin_legs(enemy: Enemy, world: World) -> void:
	g_state = 2
	g_steps = 0
	action(enemy, world, "chan_ret")
	var n := maxi(1, steps_of("G", "bao_truoc", 0.5))
	var w := num("G", "ban_kinh_dan", 4.0) * 2.0
	for j in _leg_parts(enemy):
		var at := enemy.chain.pos[j]
		var length := AIKit.ray_length(world.grid, at, Vector2.DOWN, num("G", "dai_vach_toi_da", 320.0))
		world.add_telegraph(Telegraph.line(at, Vector2.DOWN, length, w, tele_seconds(n), enemy.uid, dmg(world, "G")))


func _leg_parts(enemy: Enemy) -> PackedInt32Array:
	var out := PackedInt32Array()
	if enemy.chain == null:
		return out
	for j in enemy.chain.size():
		if enemy.chain.role[j] == "dot":
			out.append(j)
	return out


func _tick_legs(enemy: Enemy, world: World) -> void:
	if g_state != 2:
		return
	g_steps += 1
	if g_steps < maxi(1, steps_of("G", "bao_truoc", 0.5)):
		return
	g_state = 3
	for j in _leg_parts(enemy):
		shoot(enemy, world, enemy.chain.pos[j], Vector2.DOWN, num("G", "toc_dan", 70.0), num("G", "ban_kinh_dan", 4.0), dmg(world, "G"),
			int(num("G", "loai_dan", 1.0)), _name("G"))


# ---------------------------------------------------------------- C: há miệng

func _begin_gape(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.GAM
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.8))
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	_set_mouth(enemy, 1)
	_face_player(enemy, world)
	action(enemy, world, "gam_mieng")
	world.push_event(Events.BOSS_ROAR, {"uid": enemy.uid, "kind": enemy.kind})
	world.add_telegraph(Telegraph.ring(head_pos(enemy), enemy.chain.radius[enemy.chain.main_index], tele_seconds(stage_len), enemy.uid,
		dmg(world, id)))


## Hút người chơi về phía đầu (va tường như đi bộ; rồng / đã chết thì thôi). Lõi có `world.pull_player(motion)` (luồng A) thì dùng.
func _pull_player(enemy: Enemy, world: World) -> void:
	var p := world.player
	if pulling <= 0.0 or p.state == Player.State.DRAGON or p.state == Player.State.DEAD:
		return
	var d := head_pos(enemy) - p.pos
	if d.length() < 1.0:
		return
	var motion := d.normalized() * pulling * World.DT
	if world.has_method("pull_player"):
		world.call("pull_player", motion)
	else:
		p.pos = world.grid.move_circle(p.pos, motion, float(p.stats.get("hb_wall", 5.0)), false)


func _close_mouth(enemy: Enemy, world: World) -> void:
	biting = false
	pulling = 0.0
	_set_mouth(enemy, 0)
	enemy.contact_attack = "cham"
	enemy.anim = "idle"
	_apply_contacts(enemy)
	action(enemy, world, "khep")


# ---------------------------------------------------------------- D: sóng quét

func _begin_wave(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.SONG
	stage_steps = 0
	enemy.anim = "windup"
	enemy.vel = Vector2.ZERO
	wave_hit = false
	wave_next = 0
	wave_gap_w = num(id, "rong_khe", 32.0)
	wave_y0 = shore_top
	var p := world.player.pos
	var half := wave_gap_w * 0.5
	var lo := float(Grid.TILE) + half
	var hi := float((Grid.W - 1) * Grid.TILE) - half
	var dmin := num(id, "khe_cach_toi_thieu", 24.0)
	var dmax := num(id, "khe_cach_toi_da", 64.0)
	var cands := PackedFloat32Array()
	var relaxed := PackedFloat32Array()
	var x := lo
	while x <= hi + 0.001:
		var dx := absf(x - p.x)
		if dx <= dmax and not world.grid.blocks_walk(Grid.cell_of(Vector2(x, p.y)), false):
			relaxed.append(x)
			if dx >= dmin:
				cands.append(x)
		x += 4.0
	if cands.is_empty():
		cands = relaxed
	if cands.is_empty():
		wave_gap = clampf(p.x, lo, hi)
	else:
		wave_gap = cands[world.rng.ai.randi() % cands.size()]
	var row_h := maxf(4.0, num(id, "cao_dai", 16.0))
	var rows := maxi(1, ceili((floor_bottom - wave_y0) / row_h))
	var lead := steps_of(id, "bao_truoc", 1.0)
	var spd := maxf(1.0, num(id, "toc_song", 120.0))
	wave_rows = PackedInt32Array()
	var gl := wave_gap - half
	var gr := wave_gap + half
	var x0 := float(Grid.TILE)
	var x1 := float((Grid.W - 1) * Grid.TILE)
	var dmg_v := dmg(world, id)
	for k in rows:
		var yc := wave_y0 + row_h * (float(k) + 0.5)
		var n := lead + maxi(0, World.steps(row_h * (float(k) + 0.5) / spd))
		wave_rows.append(n)
		var secs := tele_seconds(n)
		if gl - x0 >= 1.0:
			world.add_telegraph(Telegraph.band(Vector2((x0 + gl) * 0.5, yc), Vector2.RIGHT, gl - x0, row_h, secs, enemy.uid, dmg_v))
		if x1 - gr >= 1.0:
			world.add_telegraph(Telegraph.band(Vector2((gr + x1) * 0.5, yc), Vector2.RIGHT, x1 - gr, row_h, secs, enemy.uid, dmg_v))
	action(enemy, world, "song_quet")


## Mỗi hàng đánh xuống đúng bước dải của nó hết giờ: người chơi có tâm trong hàng, ngoài khe → trúng (một lần mỗi đòn).
func _tick_wave(enemy: Enemy, world: World, id: String) -> bool:
	enemy.vel = Vector2.ZERO
	var row_h := maxf(4.0, num(id, "cao_dai", 16.0))
	while wave_next < wave_rows.size() and stage_steps >= wave_rows[wave_next]:
		var k := wave_next
		wave_next += 1
		if k == 0:
			enemy.anim = "attack"
		var y0 := wave_y0 + row_h * float(k)
		var p := world.player
		if not wave_hit and p.pos.y >= y0 and p.pos.y < y0 + row_h and absf(p.pos.x - wave_gap) > wave_gap_w * 0.5:
			if world.damage_player(dmg(world, id), _name(id), Vector2(p.pos.x, y0 + row_h * 0.5), enemy.uid, _name(id)):
				wave_hit = true
	if wave_next >= wave_rows.size():
		wave_gap = -1.0
		enemy.anim = "idle"
		return true
	return false


# ---------------------------------------------------------------- E: gọi cá

func _call_fish(enemy: Enemy, world: World, id: String) -> void:
	var kind := str(don(id).get("quai", "ca_kiem"))
	if not world.rules.enemies.has(kind):
		return
	var alive := 0
	for e in world.enemies:
		if e.alive and e.minion and e.kind == kind:
			alive += 1
	var n := mini(int(num(id, "so_con", 2.0)), int(num(id, "toi_da_song", 4.0)) - alive)
	if n <= 0:
		return
	var away_p := num(id, "cach_nguoi_choi", 48.0)
	var away_h := num(id, "cach_dau", 40.0)
	var g := world.grid
	var pool: Array[Vector2i] = []
	for c in g.spawn_ground:
		pool.append(c)
	var fallback: Array[Vector2i] = []
	for y in Grid.H:
		for x in Grid.W:
			var c := Vector2i(x, y)
			if Grid.cell_center(c).y >= shore_top + float(Grid.TILE) and g.tile(c) == Grid.FLOOR:
				fallback.append(c)
	var picked: Array[Vector2] = []
	for source_v: Variant in [pool, fallback]:
		var source: Array[Vector2i] = source_v
		var ok: Array[Vector2i] = []
		for c in source:
			var at := Grid.cell_center(c)
			if at.distance_to(world.player.pos) < away_p or at.distance_to(head_pos(enemy)) < away_h:
				continue
			if g.tile(c) != Grid.FLOOR and g.tile(c) != Grid.SHALLOW:
				continue
			ok.append(c)
		while picked.size() < n and not ok.is_empty():
			var i := world.rng.ai.randi() % ok.size()
			var at := Grid.cell_center(ok[i])
			ok.remove_at(i)
			var near := false
			for q in picked:
				if q.distance_to(at) < 24.0:
					near = true
			if not near:
				picked.append(at)
		if picked.size() >= n:
			break
	for at in picked:
		world.add_enemy(Spawner.make_enemy(world, kind, at, false, true))


# ---------------------------------------------------------------- Khối Sắt Nung (pha 3)

## Mỗi bước AI (sau đòn): hồi lò (bù bước bị bỏ lúc Choáng) → nhặt → khối đang bay → ném (chặn đòn vũ khí sắp ra).
func _tick_iron(enemy: Enemy, world: World) -> void:
	if not forge_lit or not enemy.alive:
		return
	var elapsed := 1 if iron_last_step < 0 else maxi(1, world.step_index - iron_last_step)
	iron_last_step = world.step_index
	for i in forge_cd.size():
		if forge_cd[i] > 0:
			forge_cd[i] = maxi(0, forge_cd[i] - elapsed)
	var p := world.player
	if not carry_iron and p.state != Player.State.DRAGON and p.state != Player.State.DEAD:
		var cells := world.grid.forge_cells
		for i in mini(cells.size(), forge_cd.size()):
			var at := Grid.cell_center(cells[i])
			if forge_cd[i] == 0 and p.pos.distance_squared_to(at) <= iron_pick_r * iron_pick_r:
				carry_iron = true
				forge_cd[i] = iron_cd_steps
				world.push_event("iron_picked", {"uid": enemy.uid, "forge": i, "cell": cells[i], "pos": at})
				break
	if iron_flying:
		_fly_iron(enemy, world)
	if carry_iron and not iron_flying and enemy.alive and _can_throw(enemy, world):
		_throw_iron(enemy, world)


## Đòn kế của người chơi thành ném sắt nung? Đúng bước cuối của ra tay (đòn vũ khí sẽ bắn ở bước sau), miệng há, đầu ngắm được, không
## choáng, trong tầm, đường bắn thẳng tới tâm đầu.
func _can_throw(enemy: Enemy, world: World) -> bool:
	var p := world.player
	if p.state != Player.State.WINDUP or p.windup_steps > 1:
		return false
	if not enemy.weak_open or not enemy.is_targetable() or enemy.is_stunned() or submerged:
		return false
	var head := head_pos(enemy)
	if p.pos.distance_to(head) > iron_range:
		return false
	return world.grid.line_of_sight(p.pos, head)


## Ném thay đòn vũ khí: người chơi về ATTACKING (hồi đòn đã tính lúc bắt đầu ra tay), khối bay thẳng về tâm đầu.
func _throw_iron(enemy: Enemy, world: World) -> void:
	var p := world.player
	var d := head_pos(enemy) - p.pos
	var dir := d.normalized() if d.length_squared() > 0.0001 else Vector2.UP
	carry_iron = false
	iron_flying = true
	iron_pos = p.pos
	iron_vel = dir * iron_speed
	iron_travel = 0.0
	p.facing = dir
	p.state = Player.State.ATTACKING
	p.windup_steps = 0
	world.push_event("iron_thrown", {"uid": enemy.uid, "pos": iron_pos, "dir": dir})


## Một bước của khối đang bay: miệng khép → tan; trúng đầu → 240 + Choáng; ô chặn đạn / quá tầm → tan.
func _fly_iron(enemy: Enemy, world: World) -> void:
	if not enemy.weak_open or submerged:
		_iron_miss(enemy, world, "khep")
		return
	var stepv := iron_vel * World.DT
	iron_pos += stepv
	iron_travel += stepv.length()
	var main := enemy.chain.main_index if enemy.chain != null else 0
	var hr := (enemy.chain.radius[main] if enemy.chain != null else enemy.radius) + iron_radius
	if iron_pos.distance_squared_to(head_pos(enemy)) <= hr * hr:
		var hit := world.damage_enemy(enemy, iron_dmg, false, "khoi_sat_nung", iron_pos, main)
		if hit == null:
			_iron_miss(enemy, world, "khep")   # trùm không nhận đòn lúc này (bất tử): khối tan
			return
		iron_flying = false
		iron_hits += 1
		world.push_event("iron_hit", {"uid": enemy.uid, "pos": iron_pos, "amount": hit.amount})
		if enemy.alive:
			on_iron_hit(enemy, world)
		return
	if world.grid.blocks_bullet(Grid.cell_of(iron_pos)):
		_iron_miss(enemy, world, "tuong")
	elif iron_travel >= iron_range:
		_iron_miss(enemy, world, "tam")


func _iron_miss(enemy: Enemy, world: World, reason: String) -> void:
	iron_flying = false
	world.push_event("iron_miss", {"uid": enemy.uid, "pos": iron_pos, "reason": reason})


# ---------------------------------------------------------------- bot: biết trước đạn sắp bắn (07 §9.3 `foresee`)

## Gợi ý chỗ đứng cho bot "biết cơ chế trùm" (07 §9.3, luồng C đọc nếu muốn): đang có sóng D → tâm khe ở hàng người chơi; còn lại INF.
## (Bot chỉ nhìn trước ≤ 1 s nên không tự thấy khe khi hàng mình còn > 1 s mới bị quét — chẩn đoán 20/10: hoan_hao lùi xuống thay vì
## sang khe 45 px.)
func bot_goal(_enemy: Enemy, world: World) -> Vector2:
	if stage == Stage.SONG and wave_gap >= 0.0:
		return Vector2(wave_gap, world.player.pos.y)
	return Vector2.INF


## Đạn sẽ sinh trong `horizon` giây tới: `{pos, vel, radius, t}` — loạt phun A/A' còn lại, vòng sóng F, đạn chân rết G.
func forecast(enemy: Enemy, world: World, horizon: float) -> Array:
	var out: Array = []
	var id := current
	if id == "":
		return out
	var p := world.player.pos
	match stage:
		Stage.HE, Stage.PHUN:
			var gap := float(maxi(1, steps_of(id, "cach_loat", 0.4))) * World.DT
			var t0 := float(stage_len - stage_steps) * World.DT if stage == Stage.HE else gap - float(stage_steps) * World.DT
			var left := int(num(id, "so_loat", 3.0)) - volleys
			var at := head_pos(enemy) + aim_dir * 14.0
			var spd := world.enemy_bullet_speed(num(id, "toc_dan", 110.0), true)
			for k in left:
				var t := t0 + gap * float(k)
				if t > horizon:
					break
				for dv in _fan(id):
					out.append({"pos": at, "vel": dv * spd, "radius": num(id, "ban_kinh_dan", 4.0), "t": maxf(0.0, t)})
		Stage.VONG:
			# Vòng sóng F lúc trồi (pha 3): từ tâm vòng đỏ (đầu đứng yên trong VONG), viên 0 nhắm người chơi.
			var t := float(stage_len - stage_steps) * World.DT
			if ring_on_emerge and t >= 0.0 and t <= horizon:
				var at := enemy.pos
				var n := maxi(1, int(num("F", "so_vien", 16.0)))
				var a0 := (p - at).angle()
				var spd := world.enemy_bullet_speed(num("F", "toc_dan", 90.0), true)
				for i in n:
					out.append({"pos": at, "vel": Vector2.RIGHT.rotated(a0 + TAU * float(i) / float(n)) * spd,
						"radius": num("F", "ban_kinh_dan", 4.0), "t": t})
	if stage == Stage.GAM or stage == Stage.HA:
		# Miệng há + hút (C): bot không tự mô phỏng lực hút → một "vùng" đứng yên quanh đầu, bán kính = tầm cắn + quãng bị hút trong phần
		# còn lại của lúc há (tối đa `horizon`), từ lúc há tới hết tầm nhìn.
		var t0 := float(stage_len - stage_steps) * World.DT if stage == Stage.GAM else 0.0
		var ha_left := float(steps_of(id, "ha", 2.5)) * World.DT if stage == Stage.GAM else float(stage_len - stage_steps) * World.DT
		if t0 <= horizon:
			var r := enemy.chain.radius[enemy.chain.main_index] + num(id, "hut", 30.0) * minf(ha_left, horizon)
			out.append({"pos": head_pos(enemy), "vel": Vector2.ZERO, "radius": r, "t": t0})
	if g_state == 2:
		var t := float(maxi(1, steps_of("G", "bao_truoc", 0.5)) - g_steps) * World.DT
		if t <= horizon:
			var spd := world.enemy_bullet_speed(num("G", "toc_dan", 70.0), true)
			for j in _leg_parts(enemy):
				out.append({"pos": enemy.chain.pos[j], "vel": Vector2.DOWN * spd, "radius": num("G", "ban_kinh_dan", 4.0), "t": maxf(0.0, t)})
	return out


func _hash_extra() -> Array:
	return [stage, stage_steps, stage_len, volleys, aim_dir, mouth, submerged, home, on_shore, biting, bite_dmg, pulling, intro_steps, ret_steps,
		calm_steps, land_pos, grace, g_state, g_steps, wave_gap, wave_gap_w, wave_y0, wave_rows, wave_next, wave_hit, ring_on_emerge,
		iron_stunned, iron_hits, forge_lit, forge_cd, carry_iron, iron_flying, iron_pos, iron_vel, iron_travel, iron_last_step]
