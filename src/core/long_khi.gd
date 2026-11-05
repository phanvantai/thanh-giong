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
## (nước sâu) — hoặc chỗ đó không an toàn — thì Long Quân đáp xuống ô an toàn gần nhất (`land_player`, M2: ở **mọi** phòng cách mọi quái
## ≥ 40 px, không góc kẹt / hốc tường, không trong vùng đòn sắp tới; phòng trùm thêm ≥ 48 px tới hồ/mảnh trùm và ≥ 96 px tới đầu trùm). Chạm quái: 150% ATK mỗi 0,25 s mỗi quái (bán kính đốt 14 px);
## kết thúc: sóng nước ở **chỗ đáp** (bước Long Quân hiện lại) bán kính 64 px, 400% ATK, xóa đạn địch trong bán kính sóng ("Cú Đáp Rồng"). Không nhân W, không chí mạng (`ATK × hệ_số × M × V`). Bất tử; xóa đạn địch trong
## 16 px quanh đầu; +1,0 s bất tử sau khi kết thúc (`long_khi.bat_tu_sau_hoa_rong`) + 0,5 s sau khi đáp (`long_khi.bat_tu_sau_dap`). Không tự đánh bằng vũ khí; hộ vệ (SkillEffects.tick) vẫn chạy.
## "Hóa Rồng tự động" (`cai_dat_luat.hoa_rong_tu_dong`): tự kích hoạt khi đầy và có ≥ 3 quái trong 96 px hoặc đang đánh trùm.
## Số liệu: `nguoi_choi.json › long_khi {...}` (đệm vào `player.stats` ở World._recompute_stats — kỹ năng/meta sửa được).
##
## 1.1 Âu Cơ (docs/10 §7): **rẽ nhánh kiểu một chỗ** — `kieu(p)` = "rong" | "tien" (từ `player.nhan_vat`), ba hàm `*_ultimate` dưới gọi
## nhánh rồng (start/tick/end_dragon — giữ nguyên từng dòng) hoặc nhánh tiên (mục "Áo Lông Tiên" cuối file). Âu Cơ: thanh **Tiên Khí** dùng
## chỗ Long Khí (`player.long_khi`, cùng đầy / cùng chạm đúp / cùng "tự kích hoạt"), nạp +2/s khi đánh, +4 mỗi "Né!", +4 mỗi Tinh Anh;
## nội tại **Lông Vũ** (mỗi "Né!" 1 lông tự tìm 60% ATK); **Áo Lông Tiên** 3,0 s: đi bộ 100 px/s, bất tử, mỗi 0,3 s 2 lông 100% ATK (mục
## tiêu khác nhau nếu có), kết **Cánh Hạ** (r 72, phòng trùm 120, 300% ATK, đẩy lùi 24, xóa đạn) + 1,0 s bất tử. Số: `nguoi_choi.json ›
## nhan_vat.au_co` (đệm vào cùng khóa `dragon_*` / `lk_*` của `stats` ở `apply_tien_stats`, nên Hơi Rồng / Rồng Lâu cộng giây cho cả hai).

const SRC_DRAGON := "hoa_rong"
const SRC_WAVE := "song_rong"
const SRC_FEATHER := "long_vu"     # lông (nội tại "Né!" + loạt của Áo Lông Tiên)
const SRC_CANH_HA := "canh_ha"     # Cánh Hạ (kết Áo Lông Tiên)
const KIEU_RONG := "rong"
const KIEU_TIEN := "tien"


# ------------------------------------------------------------------ rẽ nhánh kiểu (1.1) — chỗ DUY NHẤT chọn rồng / tiên

## Kiểu tuyệt chiêu của người chơi: "tien" khi là Âu Cơ, không thì "rong".
static func kieu(p: Player) -> String:
	return KIEU_TIEN if p.is_au_co() else KIEU_RONG


## Kích hoạt tuyệt chiêu (đã kiểm đầy) — Player._try_ultimate.
static func start_ultimate(world: World, p: Player) -> void:
	if kieu(p) == KIEU_TIEN:
		_start_tien(world, p)
	else:
		start_dragon(world, p)


## Một bước tuyệt chiêu — Player.tick (thay cho đi + tự đánh).
static func tick_ultimate(world: World, p: Player, move: Vector2) -> void:
	if kieu(p) == KIEU_TIEN:
		_tick_tien(world, p, move)
	else:
		tick_dragon(world, p, move)


## Kết thúc tuyệt chiêu; `finish = false` khi bị cắt ngang (chuyển phòng — World._build_room).
static func end_ultimate(world: World, p: Player, finish: bool) -> void:
	if kieu(p) == KIEU_TIEN:
		_end_tien(world, p, finish)
	else:
		end_dragon(world, p, finish)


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


## Kích hoạt Hóa Rồng (đã kiểm đầy). Long Khí về 0.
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
			# Story 007 (chơi thử story 001 lượt 4: Cú Đáp Rồng chỉ trúng trùm khi trùm ở gần — chỗ đáp thường cách đầu ≈ 250 px):
			# `dragon_final_rush` giây cuối, phòng có trùm thì lao về mảnh trùm gần nhất (không theo cụm quái phụ), để chỗ đáp (≥ 96 px
			# đầu, ≥ 48 px thân) còn trong sóng 120 px.
			var boss := final_rush_boss(world, p)
			if boss != null:
				g = _rush_point(boss, p.pos)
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
	p.state = Player.State.STANDING
	var head := p.pos
	var landed := land_player(world, p)
	if wave:
		# "Cú Đáp Rồng" (đề xuất lượt 3 story 001, T1): sóng nổ ở CHỖ ĐÁP, đúng bước Long Quân hiện lại — chỗ đáp cách quái ≥ 40 px,
		# mảnh trùm ≥ 48 px nên sóng 64 px (`long_khi.song_ban_kinh`) mới chạm được; xóa đạn địch trong bán kính sóng (cùng hàm đầu rồng).
		# Lượt 4 story 001: phòng có trùm chỗ đáp cách đầu ≥ 96 px (`dap_cach_dau_trum`) nên sóng 64 px hụt 6/8 lần đáp — có trùm
		# thì dùng `long_khi.song_ban_kinh_trum` (120 px) để chạm cả đầu lẫn thân. Quái thường trong sóng bị đẩy ra
		# `long_khi.song_day_lui` (24 px, trùm 0 — như đẩy lùi đạn, 02 §12): ốc không bò sát người lúc bất tử rồi cắn đúng bước hết.
		var r := float(s.get("dragon_wave_radius", 64.0))
		for e in world.enemies:
			if e.boss and e.alive:
				r = float(s.get("dragon_wave_radius_boss", 120.0))
				break
		world.push_event(Events.DRAGON_WAVE, {"pos": p.pos, "radius": r})
		var coef := float(s.get("dragon_wave_coef", 4.0))
		var knock := float(s.get("dragon_wave_knockback", 24.0))
		for e in world.enemies:
			if not e.is_targetable():
				continue
			var part := e.overlap(p.pos, r)
			if part >= 0:
				world.damage_enemy_other(e, coef, false, SRC_WAVE, e.part_pos(part), part)
				if e.alive and not e.boss and e.chain == null and knock > 0.0:
					var d := e.pos - p.pos
					e.pos = world.grid.move_circle(e.pos, (d.normalized() if d.length() > 0.01 else Vector2.UP) * knock, e.radius, e.flying)
		_clear_bullets(world, p.pos, r, SRC_WAVE)
	p.stand_steps = 0
	p.vel = Vector2.ZERO   # bỏ đà rồng (170 px/s): không trượt thêm / chạy vượt tốc chạy sau khi hóa xong
	p.dragon_steps = 0
	p.dragon_chain = null
	p.dragon_hits = {}
	p.dragon_has_goal = false
	# 1,0 s sau Hóa Rồng + 0,5 s sau khi đáp (chơi thử M1 lượt 4: định hướng lại ở chỗ đáp mới).
	p.invuln_steps = maxi(p.invuln_steps, int(s.get("dragon_invuln_steps", 60)) + int(s.get("dragon_land_invuln_steps", 30)))
	world.push_event(Events.DRAGON_ENDED, {"pos": p.pos, "wave": wave, "head": head, "landed": landed})


## Hết rồng: chỗ đáp của Long Quân (M2: an toàn ở **mọi** phòng — chơi thử M1 lượt 4: đáp sát Cua Đá ở góc kẹt, đáp dải bờ hẹp sát đầu Thuồng Luồng).
## Một ô (tâm ô) là chỗ đáp **tốt** khi đủ cả:
##   (1) đứng được: không nước sâu / cọc / vật chặn, không cửa;
##   (2) cách mép mọi quái đang có (kể cả đang hiện) ≥ `stats.dragon_land_clear_enemy` (`long_khi.dap_cach_quai`, 40 px);
##   (3) phòng có trùm: cách mép ô nước sâu `~` và mọi mảnh trùm ≥ `stats.dragon_land_clear` (`long_khi.dap_cach_trum`, 48 px), và cách
##       **đầu** trùm (mảnh chính) ≥ `stats.dragon_land_clear_head` (`long_khi.dap_cach_dau_trum`, 96 px) — đầu trồi / bắn `boi_vong` từ mép hồ;
##   (4) không nằm trong vùng đòn sắp tới: mọi báo trước đang chạy (`Telegraph.contains`, nới hitbox + 6 px), đường bay 0,6 s tới của mọi đạn
##       địch (nới hitbox + bán kính đạn + 6 px), và vùng AI trùm tự báo qua móc tùy chọn `landing_unsafe(enemy, world, q) -> bool` (luồng B);
##   (5) không góc kẹt: trong 5 × 5 ô quanh có ≥ `long_khi.dap_o_thoang` (16) ô đứng được, không bị chặn cùng lúc một phía dọc + một phía ngang,
##       và không phải hốc / góc phòng: dò thẳng 4 hướng tới `long_khi.dap_goc_ban_kinh` (48 px = 3 ô), gặp ô chặn đi bộ (tường, nước sâu, ngoài
##       lưới) ở ≥ `long_khi.dap_goc_so_phia` (2) hướng là góc (story 001 chơi thử B: đáp (56, 40), (40, 56), (40, 360) ở c1_phu — cách tường 2–3 ô
##       nên luật kề ô cũ không bắt; góc đó vừa làm cao trào Hóa Rồng hụt vừa là chỗ núp gần như không bị đánh);
##   (6) không gai (gai chỉ khi không còn ô nào trong 64 px — như M1).
## Chỗ đầu rồng hết đã tốt thì giữ nguyên (không dời). Không thì đặt vào tâm ô **tốt gần nhất**; không có ô tốt thì nới dần: bỏ (5) (trong các ô góc:
## ít hướng dò gặp tường nhất trước, rồi gần nhất — đề xuất lượt 3 T6 (a)) → bỏ dư đầu trùm (`long_khi.dap_cach_dau_du`, 16 px — đầu trùm còn đi trong bước đáp, tới 900 px/s ÷ 60) nhưng giữ ≥ 96 px → bỏ (4) và
## đầu trùm → chỉ còn (1); bậc cuối cùng chọn ô **thoáng nhất** (xa vật nguy nhất). Trả true khi đã dời. Hàm thuần của lưới + quái + đạn (tất định).
## Sau khi đáp: bất tử `dragon_invuln_steps` (1,0 s) + `dragon_land_invuln_steps` (`long_khi.bat_tu_sau_dap`, 0,5 s) — `end_dragon`.
static func land_player(world: World, p: Player) -> bool:
	var g := world.grid
	var r := float(p.stats.get("hb_wall", 5.0))
	var ctx := landing_context(world, p)
	var here := Grid.cell_of(p.pos)
	if not g.circle_blocked(p.pos, r, false) and g.tile(here) != Grid.DOOR and landing_tier(ctx, p.pos, here) == 0:
		return false
	# Kết quả = ô nhỏ nhất theo thứ tự từ điển (bậc, khóa, cx, cy) với khóa = khoảng cách² tới đầu rồng (gai + 64²) — đúng bằng bản M2 đầu
	# ("xếp mọi ô gần → xa, lấy ô đầu tiên của bậc thấp nhất"), khóa vẫn qua Vector3 (float32) nên thứ tự hòa y hệt. Rẻ hơn (review chéo M2,
	# đo headless Mac: bản xếp toàn lưới trung vị 0,68 ms, cao nhất 6–12 ms ≈ 13 × World.step): danh sách ô đứng được + mặt nạ chặn đệm theo
	# lưới (`_stand_cells`, bỏ `circle_blocked` từng ô); chỉ xếp các ô sạch mặt nạ (`bad3` = `bad2` = 0); góc kẹt tính lười (đệm theo lưới)
	# và móc AI `landing_unsafe` chỉ hỏi theo thứ tự gần → xa tới ô bậc 0 đầu tiên.
	var cache := _stand_cells(g, r)
	var cells: PackedInt32Array = cache[0]
	var spikes: PackedByteArray = cache[1]
	if cells.is_empty():
		return false
	var clean: Array[Vector3] = []
	var mid: Array[Vector3] = []     # bad2 = 1 (gần đầu trùm / vùng đòn / đường đạn) — bậc 2
	var band: Array[Vector3] = []    # bad2 = 2 (chỉ trong dải dư đầu trùm) — sau bậc 1, trước bậc 2
	var any_low := false
	for idx in cells:
		if ctx.bad3[idx] != 0:
			continue
		any_low = true
		var cx := idx % Grid.W
		var cy := idx / Grid.W
		var dx := float(cx * Grid.TILE + Grid.TILE / 2) - p.pos.x
		var dy := float(cy * Grid.TILE + Grid.TILE / 2) - p.pos.y
		var key := dx * dx + dy * dy
		if spikes[idx] != 0:
			key += 64.0 * 64.0   # gai: chỉ chọn khi không còn ô nào trong 64 px
		if ctx.bad2[idx] == 2:
			band.append(Vector3(key, cx, cy))
		elif ctx.bad2[idx] != 0:
			mid.append(Vector3(key, cx, cy))
		else:
			clean.append(Vector3(key, cx, cy))
	var best := Vector2.INF
	if any_low:
		clean.sort()
		var first1 := Vector3.INF          # ô bậc 1 (góc kẹt) chọn: gần nhất không phải hốc ≥ 3 phía, rồi gần nhất
		var corners: Array[Vector3] = []   # ô bậc 1 theo thứ tự gần → xa
		var min2 := Vector3.INF            # ô bậc 2 nhỏ nhất (bad2 hoặc móc AI)
		for v in mid:
			if v < min2:
				min2 = v
		for v in clean:
			var c := Vector2i(int(v.y), int(v.z))
			var q := Grid.cell_center(c)
			if ctx.ai_unsafe(q):
				if v < min2:
					min2 = v
				continue
			if ctx.threat and _corner_at(g, cache, c, ctx.open_min, ctx.pocket_reach, ctx.pocket_sides):
				corners.append(v)
				continue
			best = q   # bậc 0 gần nhất
			break
		if not best.is_finite() and not corners.is_empty():
			# Không ô bậc 0 (đề xuất lượt 3 story 001, T6): ô góc GẦN NHẤT không phải hốc ≥ 3 phía (vd. c1_phu seed 7 ô (12, 24)); hết ô như
			# vậy thì ô góc gần nhất. Không chọn "ít hướng gặp tường nhất" tuyệt đối: seed 7 nhảy sang (1, 7) cách 215 px, sóng đáp hụt hết.
			# `corners` đã xếp gần → xa; một lần mỗi lần đáp.
			for v in corners:
				if _corner_hits(cache, Vector2i(int(v.y), int(v.z)), ctx.pocket_reach) < 3:
					first1 = v
					break
			if first1 == Vector3.INF:
				first1 = corners[0]
		if not best.is_finite() and first1 == Vector3.INF and not band.is_empty():
			# Không ô bậc 0 / 1: ô dải dư đầu trùm (vẫn ≥ need_head) — thoáng trước, góc sau; móc AI chặn thì về bậc 2.
			band.sort()
			var band1 := Vector3.INF
			for v in band:
				var c := Vector2i(int(v.y), int(v.z))
				var q := Grid.cell_center(c)
				if ctx.ai_unsafe(q):
					if v < min2:
						min2 = v
					continue
				if ctx.threat and _corner_at(g, cache, c, ctx.open_min, ctx.pocket_reach, ctx.pocket_sides):
					if band1 == Vector3.INF:
						band1 = v
					continue
				best = q
				break
			if not best.is_finite() and band1 != Vector3.INF:
				best = Grid.cell_center(Vector2i(int(band1.y), int(band1.z)))
		if not best.is_finite():
			var pick := first1 if first1 != Vector3.INF else min2
			if pick != Vector3.INF:
				best = Grid.cell_center(Vector2i(int(pick.y), int(pick.z)))
	else:
		# Mọi ô đều sát quái / hồ / trùm (bậc 3): ô thoáng nhất (hòa trong 0,001 px: ô gần đầu rồng hơn — duyệt gần → xa như cũ).
		var worst: Array[Vector3] = []
		for idx in cells:
			var q := Grid.cell_center(Vector2i(idx % Grid.W, idx / Grid.W))
			var k := q.distance_squared_to(p.pos)
			if spikes[idx] != 0:
				k += 64.0 * 64.0
			worst.append(Vector3(k, idx % Grid.W, idx / Grid.W))
		worst.sort()
		var best_clear := -INF
		for v in worst:
			var q3 := Grid.cell_center(Vector2i(int(v.y), int(v.z)))
			var cl := ctx.clearance(q3)
			if cl > best_clear + 0.001:
				best_clear = cl
				best = q3
	if not best.is_finite():
		return false
	p.pos = best
	return true


static var _st_grid: Grid = null
static var _st_version: int = -1
static var _st_r: float = -1.0
static var _st_cache: Array = []


## Ô đứng được cho chỗ đáp (không cửa, không chặn đi bộ, vòng tròn bán kính `r` ở tâm ô không chạm ô chặn) theo thứ tự chỉ số ô, cờ gai,
## mặt nạ chặn đi bộ có viền 2 ô và bảng góc kẹt lười theo `open_min` — hàm thuần của lưới, đệm theo (lưới, `grid.version`, r) như `deep_mask`
## (dẫn xuất, không vào băm; vò vỡ / cửa mở / triều đổi đều tăng `version`). [cells, spikes, blk, {open_min: PackedByteArray 0 = chưa tính,
## 1 = kẹt, 2 = thoáng}].
static func _stand_cells(g: Grid, r: float) -> Array:
	if _st_grid == g and _st_version == g.version and is_equal_approx(_st_r, r):
		return _st_cache
	var cells := PackedInt32Array()
	var spikes := PackedByteArray()
	spikes.resize(Grid.W * Grid.H)
	spikes.fill(0)
	var bw := Grid.W + 4
	var blk := PackedByteArray()
	blk.resize(bw * (Grid.H + 4))
	blk.fill(1)   # ngoài lưới = chặn (như `blocks_walk`)
	for cy in Grid.H:
		for cx in Grid.W:
			if not g.blocks_walk(Vector2i(cx, cy), false):
				blk[(cy + 2) * bw + cx + 2] = 0
	# Bán kính < nửa ô: vòng tròn ở tâm ô chỉ chạm chính ô đó → `circle_blocked` = `blocks_walk` (đã lọc), khỏi gọi.
	var need_circle := r >= float(Grid.TILE) * 0.5
	for cy in Grid.H:
		for cx in Grid.W:
			if blk[(cy + 2) * bw + cx + 2] != 0:
				continue
			var c := Vector2i(cx, cy)
			var t := g.tile(c)
			if t == Grid.DOOR:
				continue
			if need_circle and g.circle_blocked(Grid.cell_center(c), r, false):
				continue
			var idx := cy * Grid.W + cx
			cells.append(idx)
			if t == Grid.SPIKE:
				spikes[idx] = 1
	_st_grid = g
	_st_version = g.version
	_st_r = r
	_st_cache = [cells, spikes, blk, {}]
	return _st_cache


## `cornered(g, c, open_min, reach, sides)` tra trên mặt nạ chặn đệm sẵn, nhớ kết quả theo ô (đệm cùng `_stand_cells`, khóa (open_min, reach, sides)).
static func _corner_at(_g: Grid, cache: Array, c: Vector2i, open_min: int, reach: int = 0, sides: int = 2) -> bool:
	var memo_all: Dictionary = cache[3]
	var mk := Vector3i(open_min, reach, sides)
	var memo: PackedByteArray
	if memo_all.has(mk):
		memo = memo_all[mk]
	else:
		memo = PackedByteArray()
		memo.resize(Grid.W * Grid.H)
		memo.fill(0)
		memo_all[mk] = memo
	var idx := c.y * Grid.W + c.x
	if memo[idx] != 0:
		return memo[idx] == 1
	var blk: PackedByteArray = cache[2]
	var bw := Grid.W + 4
	var b := (c.y + 2) * bw + c.x + 2
	var kept := false
	if (blk[b - bw] != 0 or blk[b + bw] != 0) and (blk[b - 1] != 0 or blk[b + 1] != 0):
		kept = true
	else:
		var blocked := 0
		for oy in range(-2, 3):
			var row := b + oy * bw
			for ox in range(-2, 3):
				if (ox != 0 or oy != 0) and blk[row + ox] != 0:
					blocked += 1
		kept = blocked > 24 - open_min or 24 - blocked < open_min
	if not kept and reach > 0:
		var hit := 0
		for d: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			for k in range(1, reach + 1):
				var n := c + d * k
				if n.x < 0 or n.y < 0 or n.x >= Grid.W or n.y >= Grid.H or blk[(n.y + 2) * bw + n.x + 2] != 0:
					hit += 1
					break
		kept = hit >= sides
	memo[idx] = 1 if kept else 2
	memo_all[mk] = memo   # PackedByteArray chép khi gán — ghi lại bản đã sửa
	return kept


## Số hướng (trong 4 hướng thẳng) gặp ô chặn đi bộ / ngoài lưới trong `reach` ô — cùng phép dò của `_corner_at`, trên mặt nạ đệm sẵn.
## Dùng để xếp các ô góc kẹt khi phải đáp vào góc: ít hướng bị chặn = thoáng hơn (`land_player`).
static func _corner_hits(cache: Array, c: Vector2i, reach: int) -> int:
	if reach <= 0:
		return 0
	var blk: PackedByteArray = cache[2]
	var bw := Grid.W + 4
	var hit := 0
	for d: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		for k in range(1, reach + 1):
			var n := c + d * k
			if n.x < 0 or n.y < 0 or n.x >= Grid.W or n.y >= Grid.H or blk[(n.y + 2) * bw + n.x + 2] != 0:
				hit += 1
				break
	return hit


## Ngữ cảnh chỗ đáp (dựng một lần mỗi lần đáp, mảng có kiểu để duyệt nhanh): quái, vật nguy hồ/trùm, đầu trùm, báo trước, đạn địch, ngưỡng.
class LandContext:
	var world: World
	var grid: Grid
	var foes: PackedVector3Array = PackedVector3Array()   # (x, y, bán kính) quái thường
	var parts: PackedVector3Array = PackedVector3Array()  # (x, y, bán kính) mảnh trùm
	var deep: PackedVector2Array = PackedVector2Array()   # góc trên trái các ô nước sâu ở mép hồ (phòng trùm) — dựng lười (`edges()`)
	var has_deep: bool = false
	var _deep_built: bool = false
	var head: Vector2 = Vector2.INF
	var boss: Enemy = null
	var unsafe_ai: Array[EnemyAI] = []                     # AI trùm có móc `landing_unsafe`
	var shots_a: PackedVector2Array = PackedVector2Array() # đạn địch: đầu / cuối đoạn bay 0,6 s, bán kính nới
	var shots_b: PackedVector2Array = PackedVector2Array()
	var shots_r: PackedFloat32Array = PackedFloat32Array()
	var need_foe: float = 40.0
	var need_hz: float = 48.0
	var need_head: float = 96.0
	var head_margin: float = 16.0  # dư khoảng cách đầu trùm (`long_khi.dap_cach_dau_du`): đầu trùm còn đi trong chính bước đáp (`_tick_enemies` chạy sau `player.tick`)
	var open_min: int = 16
	var pocket_reach: int = 3      # ô dò thẳng mỗi hướng tìm tường (`long_khi.dap_goc_ban_kinh` / 16)
	var pocket_sides: int = 2      # số hướng gặp tường thì là hốc / góc (`long_khi.dap_goc_so_phia`)
	var hb: float = 4.0
	var threat: bool = false
	## Mặt nạ theo ô (tâm ô), tô một lần từ từng vật nguy thay vì hỏi mọi vật nguy ở mọi ô (Mac: 56 → vài ms lúc không còn ô bậc 0):
	## `bad3` = sát quái / hồ / mảnh trùm; `bad2` = 1: gần đầu trùm (< need_head) / trong báo trước / trên đường đạn;
	## 2: chỉ nằm trong dải dư `need_head ≤ d < need_head + head_margin` (vẫn đúng luật cứng ≥ need_head, chọn trước mọi ô `bad2` = 1).
	var bad3: PackedByteArray = PackedByteArray()
	var bad2: PackedByteArray = PackedByteArray()

	## Tô `val` vào các ô có tâm cách (x, y) < `rad` trong `mask` (tâm ô = (cx·16 + 8, cy·16 + 8)).
	func paint_disc(mask: PackedByteArray, x: float, y: float, rad: float, val: int = 1) -> void:
		var r2 := rad * rad
		var y0 := maxi(0, floori((y - rad) / 16.0))
		var y1 := mini(Grid.H - 1, floori((y + rad) / 16.0))
		var x0 := maxi(0, floori((x - rad) / 16.0))
		var x1 := mini(Grid.W - 1, floori((x + rad) / 16.0))
		for cy in range(y0, y1 + 1):
			var dy := float(cy * 16 + 8) - y
			var row := cy * Grid.W
			for cx in range(x0, x1 + 1):
				var dx := float(cx * 16 + 8) - x
				if dx * dx + dy * dy < r2:
					mask[row + cx] = val

	func build_masks() -> void:
		bad2.resize(Grid.W * Grid.H)
		bad2.fill(0)
		if has_hazards() and has_deep:
			bad3 = LongKhi.deep_mask(grid, need_hz).duplicate()   # nước sâu: đệm theo lưới (tĩnh trong phòng)
		else:
			bad3.resize(Grid.W * Grid.H)
			bad3.fill(0)
		for f in foes:
			paint_disc(bad3, f.x, f.y, need_foe + f.z)
		for f in parts:
			paint_disc(bad3, f.x, f.y, need_hz + f.z)
		if head.is_finite():
			paint_disc(bad2, head.x, head.y, need_head + head_margin, 2)
			paint_disc(bad2, head.x, head.y, need_head, 1)
		var m := hb + 6.0
		for t in world.telegraphs:
			var reach := maxf(maxf(t.radius, t.length), t.width) + m
			var c0 := t.pos
			if t.kind == Telegraph.LINE:
				c0 = t.pos + t.dir * t.length * 0.5
				reach = t.length * 0.5 + t.width * 0.5 + m
			elif t.kind == Telegraph.BAND:
				reach = Vector2(t.length, t.width).length() * 0.5 + m
			for cy in range(maxi(0, floori((c0.y - reach) / 16.0)), mini(Grid.H - 1, floori((c0.y + reach) / 16.0)) + 1):
				for cx in range(maxi(0, floori((c0.x - reach) / 16.0)), mini(Grid.W - 1, floori((c0.x + reach) / 16.0)) + 1):
					var i := cy * Grid.W + cx
					if bad2[i] != 1 and t.contains(Vector2(cx * 16 + 8, cy * 16 + 8), m):
						bad2[i] = 1
		for i in shots_a.size():
			var a := shots_a[i]
			var b := shots_b[i]
			var rr := shots_r[i]
			var r2 := rr * rr
			var abx := b.x - a.x
			var aby := b.y - a.y
			var l2 := abx * abx + aby * aby
			for cy in range(maxi(0, floori((minf(a.y, b.y) - rr) / 16.0)), mini(Grid.H - 1, floori((maxf(a.y, b.y) + rr) / 16.0)) + 1):
				var qy := float(cy * 16 + 8)
				for cx in range(maxi(0, floori((minf(a.x, b.x) - rr) / 16.0)), mini(Grid.W - 1, floori((maxf(a.x, b.x) + rr) / 16.0)) + 1):
					var qx := float(cx * 16 + 8)
					var k := 0.0
					if l2 > 0.0001:
						k = clampf(((qx - a.x) * abx + (qy - a.y) * aby) / l2, 0.0, 1.0)
					var ex := a.x + abx * k - qx
					var ey := a.y + aby * k - qy
					if ex * ex + ey * ey <= r2:
						bad2[cy * Grid.W + cx] = 1

	## Còn vật nguy hồ / trùm (chỉ phòng có trùm).
	func has_hazards() -> bool:
		return not parts.is_empty()

	## Ô nước sâu ở mép (có ô kề 4 hướng không phải nước sâu) — ô nước sâu gần một điểm trên bờ nhất luôn là ô mép. Chỉ cho đường chính xác
	## (điểm không phải tâm ô, bậc cuối); tâm ô đọc `LongKhi.deep_mask`.
	func edges() -> PackedVector2Array:
		if _deep_built or not has_deep or parts.is_empty():
			return deep
		_deep_built = true
		var g := grid
		for cy in Grid.H:
			for cx in Grid.W:
				if g.cells[cy * Grid.W + cx] != Grid.DEEP:
					continue
				var edge := false
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n := Vector2i(cx, cy) + d
					if n.x >= 0 and n.y >= 0 and n.x < Grid.W and n.y < Grid.H and g.cells[n.y * Grid.W + n.x] != Grid.DEEP:
						edge = true
						break
				if edge:
					deep.append(Vector2(cx * Grid.TILE, cy * Grid.TILE))
		return deep

	## Có quái nào cách mép < `need_foe` không (thoát sớm).
	func near_foe(q: Vector2) -> bool:
		for f in foes:
			var rr := need_foe + f.z
			if Vector2(f.x, f.y).distance_squared_to(q) < rr * rr:
				return true
		return false

	## Có mảnh trùm / mép nước sâu nào cách < `need_hz` không (thoát sớm).
	func near_hazard(q: Vector2) -> bool:
		for f in parts:
			var rr := need_hz + f.z
			if Vector2(f.x, f.y).distance_squared_to(q) < rr * rr:
				return true
		var n2 := need_hz * need_hz
		for d in edges():
			var dx := maxf(maxf(d.x - q.x, q.x - (d.x + Grid.TILE)), 0.0)
			var dy := maxf(maxf(d.y - q.y, q.y - (d.y + Grid.TILE)), 0.0)
			if dx * dx + dy * dy < n2:
				return true
		return false

	## Khoảng cách nhỏ nhất tới mép nước sâu + mảnh trùm (INF nếu không có).
	func hazard_clearance(q: Vector2) -> float:
		var best := INF
		for f in parts:
			best = minf(best, Vector2(f.x, f.y).distance_to(q) - f.z)
		for d in edges():
			var dx := maxf(maxf(d.x - q.x, q.x - (d.x + Grid.TILE)), 0.0)
			var dy := maxf(maxf(d.y - q.y, q.y - (d.y + Grid.TILE)), 0.0)
			best = minf(best, sqrt(dx * dx + dy * dy))
		return best

	## Độ thoáng cho bậc cuối: nhỏ nhất của khoảng cách tới quái, tới hồ/trùm và nửa khoảng cách tới đầu trùm.
	func clearance(q: Vector2) -> float:
		var d := INF
		for f in foes:
			d = minf(d, Vector2(f.x, f.y).distance_to(q) - f.z)
		d = minf(d, hazard_clearance(q))
		if head.is_finite():
			d = minf(d, head.distance_to(q) * 0.5)
		return d

	## Trong vùng đòn sắp tới: báo trước đang chạy, đường bay 0,6 s của đạn địch, móc AI `landing_unsafe`.
	func in_attack(q: Vector2) -> bool:
		for t in world.telegraphs:
			if t.contains(q, hb + 6.0):
				return true
		for i in shots_a.size():
			var a := shots_a[i]
			var ab := shots_b[i] - a
			var l2 := ab.length_squared()
			var k := clampf((q - a).dot(ab) / l2, 0.0, 1.0) if l2 > 0.0001 else 0.0
			if (a + ab * k).distance_squared_to(q) <= shots_r[i] * shots_r[i]:
				return true
		return ai_unsafe(q)

	func ai_unsafe(q: Vector2) -> bool:
		for ai in unsafe_ai:
			if bool(ai.call("landing_unsafe", boss, world, q)):
				return true
		return false


static var _deep_grid: Grid = null
static var _deep_version: int = -1
static var _deep_need: float = -1.0
static var _deep_cached: PackedByteArray = PackedByteArray()


## Mặt nạ ô có tâm cách mép ô nước sâu `~` < `need` px — hàm thuần của lưới, đệm theo (lưới, `grid.version`, need) vì nước sâu không đổi
## trong phòng (dẫn xuất, không vào băm). Chỉ dùng cho chỗ đáp ở phòng có trùm.
static func deep_mask(g: Grid, need: float) -> PackedByteArray:
	if _deep_grid == g and _deep_version == g.version and is_equal_approx(_deep_need, need):
		return _deep_cached
	var mask := PackedByteArray()
	mask.resize(Grid.W * Grid.H)
	mask.fill(0)
	var n2 := need * need
	var reach := ceili(need / 16.0)
	for cy in Grid.H:
		for cx in Grid.W:
			if g.cells[cy * Grid.W + cx] != Grid.DEEP:
				continue
			var x0 := float(cx * 16)
			var y0 := float(cy * 16)
			for qy_i in range(maxi(0, cy - reach), mini(Grid.H - 1, cy + reach) + 1):
				var qy := float(qy_i * 16 + 8)
				var dy := maxf(maxf(y0 - qy, qy - (y0 + 16.0)), 0.0)
				for qx_i in range(maxi(0, cx - reach), mini(Grid.W - 1, cx + reach) + 1):
					var i := qy_i * Grid.W + qx_i
					if mask[i] != 0:
						continue
					var qx := float(qx_i * 16 + 8)
					var dx := maxf(maxf(x0 - qx, qx - (x0 + 16.0)), 0.0)
					if dx * dx + dy * dy < n2:
						mask[i] = 1
	_deep_grid = g
	_deep_version = g.version
	_deep_need = need
	_deep_cached = mask
	return mask


static func landing_context(world: World, p: Player) -> LandContext:
	var s := p.stats
	var ctx := LandContext.new()
	ctx.world = world
	ctx.grid = world.grid
	ctx.need_foe = float(s.get("dragon_land_clear_enemy", 40.0))
	ctx.need_hz = float(s.get("dragon_land_clear", 48.0))
	ctx.need_head = float(s.get("dragon_land_clear_head", 96.0))
	ctx.head_margin = maxf(0.0, float(s.get("dragon_land_clear_head_margin", 16.0)))
	ctx.open_min = int(s.get("dragon_land_open", 16))
	ctx.pocket_reach = maxi(0, floori(float(s.get("dragon_land_pocket", 48.0)) / float(Grid.TILE)))
	ctx.pocket_sides = int(s.get("dragon_land_pocket_sides", 2))
	ctx.hb = float(s.get("hb_bullet", 4.0))
	for e in world.enemies:
		if not e.alive:
			continue
		if e.boss and e.uid == world.boss_uid:
			ctx.boss = e
			continue
		ctx.foes.append(Vector3(e.pos.x, e.pos.y, e.radius))
	var boss := ctx.boss
	if boss != null and boss.hp > 0.0:
		var ch := boss.chain
		if ch != null and ch.size() > 0:
			ctx.head = ch.pos[ch.main_index]
			for i in ch.size():
				ctx.parts.append(Vector3(ch.pos[i].x, ch.pos[i].y, ch.radius[i]))
		else:
			ctx.head = boss.pos
			ctx.parts.append(Vector3(boss.pos.x, boss.pos.y, boss.radius))
		ctx.has_deep = world.grid.cells.has(Grid.DEEP)
		for ai in boss.ai:
			if ai.has_method("landing_unsafe"):
				ctx.unsafe_ai.append(ai)
	else:
		ctx.boss = null
	var horizon := float(World.steps(0.6)) * World.DT
	var eb := world.enemy_bullets
	for i in eb.count:
		ctx.shots_a.append(eb.pos[i])
		ctx.shots_b.append(eb.pos[i] + eb.vel[i] * horizon)
		ctx.shots_r.append(ctx.hb + eb.radius[i] + 6.0)
	ctx.threat = not ctx.foes.is_empty() or ctx.boss != null
	ctx.build_masks()
	return ctx


## Bậc của chỗ đáp `q` (ô `c`): 0 = tốt (đủ 1–6); 1 = chỉ góc kẹt; 2 = trong vùng đòn / gần đầu trùm nhưng còn cách quái + hồ; 3 = sát quái / hồ / trùm.
static func landing_tier(ctx: LandContext, q: Vector2, c: Vector2i) -> int:
	if q == Grid.cell_center(c) and c.x >= 0 and c.y >= 0 and c.x < Grid.W and c.y < Grid.H:
		# Tâm ô: đọc mặt nạ đã tô (cùng điều kiện với các hàm chính xác dưới); móc AI hỏi riêng.
		var i := c.y * Grid.W + c.x
		if ctx.bad3[i] != 0:
			return 3
		if ctx.bad2[i] != 0 or ctx.ai_unsafe(q):
			return 2
	else:
		if ctx.near_foe(q) or ctx.near_hazard(q):
			return 3
		var nh := ctx.need_head + ctx.head_margin
		if (ctx.head.is_finite() and ctx.head.distance_squared_to(q) < nh * nh) or ctx.in_attack(q):
			return 2
	if ctx.threat and cornered(ctx.grid, c, ctx.open_min, ctx.pocket_reach, ctx.pocket_sides):
		return 1   # góc kẹt chỉ đáng kể khi còn quái / trùm (phòng trống đứng sát hồ / tường vẫn an toàn)
	return 0


## Góc kẹt: ít ô đứng được quanh (5 × 5, trừ chính nó), bị chặn cùng lúc một phía dọc và một phía ngang (góc chữ L), hoặc — khi
## `reach` > 0 — hốc / góc phòng: dò thẳng 4 hướng tới `reach` ô, gặp ô chặn đi bộ ở ≥ `sides` hướng (`long_khi.dap_goc_*`).
## Ví dụ: `LongKhi.cornered(world.grid, Vector2i(3, 2), 16, 3, 2)` → true ở c1_phu (tường trên cách 2 ô, tường trái cách 3 ô).
static func cornered(g: Grid, c: Vector2i, open_min: int, reach: int = 0, sides: int = 2) -> bool:
	var v := g.blocks_walk(c + Vector2i(0, -1), false) or g.blocks_walk(c + Vector2i(0, 1), false)
	var h := g.blocks_walk(c + Vector2i(-1, 0), false) or g.blocks_walk(c + Vector2i(1, 0), false)
	if v and h:
		return true
	if reach > 0:
		var hit := 0
		for d: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			for k in range(1, reach + 1):
				if g.blocks_walk(c + d * k, false):
					hit += 1
					break
		if hit >= sides:
			return true
	var n := 0
	var blocked := 0
	var max_blocked := 24 - open_min
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if dx == 0 and dy == 0:
				continue
			if g.blocks_walk(c + Vector2i(dx, dy), false):
				blocked += 1
				if blocked > max_blocked:
					return true
			else:
				n += 1
	return n < open_min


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


## Trùm để lao cú cuối (`tick_dragon`): rồng còn ≤ `dragon_final_rush` s và phòng có trùm sống, nhắm được → trùm đó; không thì null.
static func final_rush_boss(world: World, p: Player) -> Enemy:
	if p.dragon_steps > World.steps(float(p.stats.get("dragon_final_rush", 0.0))):
		return null
	for e in world.enemies:
		if e.boss and e.alive and e.is_targetable():
			return e
	return null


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


## Xóa đạn địch chạm vòng tròn (`head`, `r`): đầu rồng mỗi bước (`reason` = SRC_DRAGON) và sóng chỗ đáp (SRC_WAVE).
static func _clear_bullets(world: World, head: Vector2, r: float, reason: String = SRC_DRAGON) -> void:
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
		world.push_event(Events.BULLETS_CLEARED, {"side": "enemy", "count": n, "reason": reason})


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


# =====================================================================================================
# Áo Lông Tiên + Lông Vũ (1.1 Âu Cơ, docs/10 §7) — chỉ chạy khi `kieu(p) == KIEU_TIEN`
# =====================================================================================================

## Bảng số của Âu Cơ (`nguoi_choi.json › nhan_vat.au_co`); {} nếu thiếu.
static func tien_table(rules: RulesData) -> Dictionary:
	var nv: Variant = rules.player.get("nhan_vat", {})
	var t: Variant = (nv as Dictionary).get(RunState.AU_CO, {}) if nv is Dictionary else {}
	return t if t is Dictionary else {}


## Ghi đè chỉ số tuyệt chiêu / thanh nạp cho Âu Cơ (World._recompute_stats gọi TRƯỚC Mặt Trống + kỹ năng, nên Hơi Rồng / Rồng Lâu cộng
## vào `dragon_steps` = thời gian Áo Lông Tiên, Nước Lách / Lông Chim Lạc sửa `lk_*` như với Long Khí). Khóa mới: `ult_kind`, `lk_per_elite`,
## `tien_*` (loạt lông), `feather_*` (lông tự tìm).
static func apply_tien_stats(world: World, s: Dictionary) -> void:
	var t := tien_table(world.rules)
	s["ult_kind"] = KIEU_TIEN
	s["lk_max"] = RulesData.num(t, "tien_khi/toi_da", float(s.get("lk_max", 100.0)))
	s["lk_per_s"] = RulesData.num(t, "tien_khi/moi_giay_danh", 2.0)
	s["lk_per_near"] = RulesData.num(t, "tien_khi/moi_ne", 4.0)
	s["lk_per_elite"] = RulesData.num(t, "tien_khi/moi_tinh_anh", 4.0)
	s["dragon_steps"] = World.steps(RulesData.num(t, "ao_long_tien/thoi_gian", 3.0))
	s["dragon_speed"] = RulesData.num(t, "ao_long_tien/toc", 100.0)
	s["dragon_invuln_steps"] = World.steps(RulesData.num(t, "ao_long_tien/bat_tu_sau", 1.0))
	s["dragon_land_invuln_steps"] = 0
	s["dragon_wave_radius"] = RulesData.num(t, "ao_long_tien/canh_ha_ban_kinh", 72.0)
	s["dragon_wave_radius_boss"] = RulesData.num(t, "ao_long_tien/canh_ha_ban_kinh_trum", 120.0)
	s["dragon_wave_coef"] = RulesData.num(t, "ao_long_tien/canh_ha_he_so", 3.0)
	s["dragon_wave_knockback"] = RulesData.num(t, "ao_long_tien/canh_ha_day_lui", 24.0)
	s["tien_volley_steps"] = maxi(1, World.steps(RulesData.num(t, "ao_long_tien/nhip_long", 0.3)))
	s["tien_volley_count"] = maxi(1, int(RulesData.num(t, "ao_long_tien/so_long", 2.0)))
	s["tien_feather_coef"] = RulesData.num(t, "ao_long_tien/he_so_long", 1.0)
	s["feather_near_coef"] = RulesData.num(t, "long_vu/he_so_ne", 0.6)
	s["feather_speed"] = RulesData.num(t, "long_vu/toc", 200.0)
	s["feather_radius"] = RulesData.num(t, "long_vu/ban_kinh", 3.0)
	s["feather_turn"] = deg_to_rad(RulesData.num(t, "long_vu/quay", 360.0))
	s["feather_seek"] = RulesData.num(t, "long_vu/tam_tim", 220.0)
	s["feather_life"] = RulesData.num(t, "long_vu/song_toi_da", 2.5)
	s["feather_kind"] = int(RulesData.num(t, "long_vu/hinh", 4.0))
	s["feather_spread"] = RulesData.num(t, "long_vu/lech_cung_dich", 0.3)


## Kích hoạt Áo Lông Tiên (đã kiểm đầy). Tiên Khí về 0; loạt lông đầu bắn ngay bước kích hoạt kế (`feather_cd` = 0).
static func _start_tien(world: World, p: Player) -> void:
	var s := p.stats
	p.long_khi = 0.0
	p.state = Player.State.DRAGON
	p.windup_steps = 0
	p.vel = Vector2.ZERO
	p.dragon_steps = int(s["dragon_steps"])
	p.feather_cd = 0
	world.push_event(Events.DRAGON_STARTED, {"pos": p.pos, "seconds": float(p.dragon_steps) * World.DT, "kieu": KIEU_TIEN})


## Một bước Áo Lông Tiên: đi bộ theo cần ở `dragon_speed` (không tăng tốc; va tường như đi bộ — không qua nước sâu), mỗi `tien_volley_steps`
## một loạt `tien_volley_count` lông. Thả cần thì đứng yên (lông vẫn tự bắn).
static func _tick_tien(world: World, p: Player, move: Vector2) -> void:
	var s := p.stats
	p.vel = move * float(s.get("dragon_speed", 100.0))
	if p.vel != Vector2.ZERO:
		p.pos = world.grid.move_circle(p.pos, p.vel * World.DT, float(s.get("hb_wall", 5.0)), false)
		p.facing = move.normalized()
	if p.feather_cd <= 0:
		p.feather_cd = int(s.get("tien_volley_steps", 18))
		fire_feathers(world, p, int(s.get("tien_volley_count", 2)), float(s.get("tien_feather_coef", 1.0)))
	p.feather_cd -= 1
	p.dragon_steps -= 1
	if p.dragon_steps <= 0:
		_end_tien(world, p, true)


## Hết Áo Lông Tiên: `blast` = true thì nổ **Cánh Hạ** ở chỗ đứng (bán kính `dragon_wave_radius`, có trùm sống thì `dragon_wave_radius_boss`;
## `dragon_wave_coef` × ATK, không chí mạng; đẩy lùi quái thường `dragon_wave_knockback`; xóa đạn địch trong bán kính). Không có luật chỗ
## đáp (nàng đi bộ). Sau đó bất tử `dragon_invuln_steps` (1,0 s). `blast` = false khi bị cắt ngang (chuyển phòng).
static func _end_tien(world: World, p: Player, blast: bool) -> void:
	var s := p.stats
	p.state = Player.State.STANDING
	if blast:
		var r := float(s.get("dragon_wave_radius", 72.0))
		for e in world.enemies:
			if e.boss and e.alive:
				r = float(s.get("dragon_wave_radius_boss", 120.0))
				break
		world.push_event(Events.DRAGON_WAVE, {"pos": p.pos, "radius": r, "kieu": KIEU_TIEN})
		var coef := float(s.get("dragon_wave_coef", 3.0))
		var knock := float(s.get("dragon_wave_knockback", 24.0))
		for e in world.enemies:
			if not e.is_targetable():
				continue
			var part := e.overlap(p.pos, r)
			if part >= 0:
				world.damage_enemy_other(e, coef, false, SRC_CANH_HA, e.part_pos(part), part)
				if e.alive and not e.boss and e.chain == null and knock > 0.0:
					var d := e.pos - p.pos
					e.pos = world.grid.move_circle(e.pos, (d.normalized() if d.length() > 0.01 else Vector2.UP) * knock, e.radius, e.flying)
		_clear_bullets(world, p.pos, r, SRC_CANH_HA)
	p.stand_steps = 0
	p.vel = Vector2.ZERO
	p.dragon_steps = 0
	p.feather_cd = 0
	p.invuln_steps = maxi(p.invuln_steps, int(s.get("dragon_invuln_steps", 60)))
	world.push_event(Events.DRAGON_ENDED, {"pos": p.pos, "wave": blast, "head": p.pos, "landed": false, "kieu": KIEU_TIEN})


## Nội tại Lông Vũ: mỗi "Né!" (World._near_miss) bắn 1 lông `feather_near_coef` × ATK. Long Quân: không làm gì.
static func on_near_miss(world: World, p: Player) -> void:
	if kieu(p) != KIEU_TIEN:
		return
	fire_feathers(world, p, 1, float(p.stats.get("feather_near_coef", 0.6)))


## Bắn `n` lông tự tìm từ người chơi, hệ số `coef` × ATK mỗi lông (cờ BulletManager.F_LONG_VU; `damage` = hệ số, `owner` = uid mục tiêu).
## Mục tiêu: các quái nhắm được gần nhất (hòa: uid nhỏ trước), mỗi lông một quái khác nhau; ít quái hơn số lông thì quay vòng và lệch
## góc ±`feather_spread` rad cho khỏi chồng hình. Không còn quái nhắm được thì không bắn. Tất định, không rút RNG. Trả số lông đã bắn.
## Ví dụ: `LongKhi.fire_feathers(world, world.player, 2, 1.0)` → 2 (hai quái gần nhất mỗi con một lông).
static func fire_feathers(world: World, p: Player, n: int, coef: float) -> int:
	var cand: Array[Enemy] = []
	for e in world.enemies:
		if e.is_targetable():
			cand.append(e)
	if cand.is_empty() or n <= 0:
		return 0
	var from := p.pos
	cand.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		var da := a.aim_point().distance_squared_to(from)
		var db := b.aim_point().distance_squared_to(from)
		return da < db or (da == db and a.uid < b.uid))
	var s := p.stats
	var spd := float(s.get("feather_speed", 200.0))
	var rad := float(s.get("feather_radius", 3.0))
	var kind := int(s.get("feather_kind", 4))
	var spread := float(s.get("feather_spread", 0.3))
	var pb := world.player_bullets
	var fired := 0
	for k in n:
		var t: Enemy = cand[k % cand.size()]
		var to := t.aim_point_from(world.grid, from) - from
		var dir := to.normalized() if to.length_squared() > 0.0001 else p.facing
		var lap := k / cand.size()
		if lap > 0:
			dir = dir.rotated(spread * float((lap + 1) / 2) * (1.0 if lap % 2 == 1 else -1.0))
		var i := pb.spawn(from, dir * spd, rad, coef, kind, 0, BulletManager.F_LONG_VU, t.uid)
		if i >= 0:
			fired += 1
	if fired > 0:
		world.push_event(Events.BULLET_SPAWNED, {"side": "player", "count": fired, "long_vu": true})
	return fired


## Mỗi bước (World.step, chỉ khi là Âu Cơ): lông lái về mục tiêu (`owner`; mất / đã trúng → quái nhắm được gần nhất trong `feather_seek` px
## có tầm nhìn), quay tối đa `feather_turn` rad/s (gần mục tiêu ×3 như Long Châu); sống quá `feather_life` s thì tan.
static func steer_feathers(world: World) -> void:
	var pb := world.player_bullets
	var s := world.player.stats
	var turn := float(s.get("feather_turn", TAU)) * World.DT
	var life := float(s.get("feather_life", 2.5))
	var i := pb.count - 1
	while i >= 0:
		if (pb.flags[i] & BulletManager.F_LONG_VU) == 0:
			i -= 1
			continue
		if pb.age[i] > life:
			pb.remove_at(i)
			i -= 1
			continue
		var t := world.find_enemy(pb.owner[i])
		if t == null or not t.is_targetable() or pb.has_hit(i, t.uid):
			t = _feather_target(world, pb, i, float(s.get("feather_seek", 220.0)))
			pb.owner[i] = t.uid if t != null else 0
		if t != null:
			var v := pb.vel[i]
			var want := t.aim_point_from(world.grid, pb.pos[i]) - pb.pos[i]
			if want.length_squared() > 0.0001 and v.length_squared() > 0.0001:
				var lim := turn * (3.0 if want.length() < v.length() * World.DT / maxf(turn, 0.0001) * 1.2 else 1.0)
				pb.vel[i] = v.rotated(clampf(v.angle_to(want), -lim, lim))
		i -= 1


static func _feather_target(world: World, pb: BulletManager, i: int, seek: float) -> Enemy:
	var best: Enemy = null
	var best_d := seek
	for e in world.enemies:
		if not e.is_targetable() or pb.has_hit(i, e.uid):
			continue
		var d := e.aim_point().distance_to(pb.pos[i])
		if d <= best_d and world.grid.line_of_sight(pb.pos[i], e.aim_point()):
			best_d = d
			best = e
	return best
