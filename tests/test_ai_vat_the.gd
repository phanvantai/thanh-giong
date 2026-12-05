extends RefCounted
## Test AI quái với vật tương tác + trường dòng (luồng B, THIET_KE_MAN §3.3–§3.4, §7.3; API §15–§16): quái đi bộ tránh gai, quái lao/húc
## lao thẳng qua gai (dụ được vào gai); vò dầu rái nổ trúng mọi quái thường (trùm miễn); lưới làm chậm quái đi bộ 40% (quái bay không);
## nước nông chương 1 không làm chậm quái biển; cọc đáy chặn đi bộ, không chặn quái bay, không chặn đạn; Cá Kiếm húc cọc thì choáng
## 0,8 s (`status_applied`) và chạm lúc húc mang id đòn "huc"; Tôm Binh bị che thì tìm tới ô có đường bắn; tất định trên sơ đồ có vật.

const BT := preload("res://tests/test_ai_ban_thang.gd")
const QA := preload("res://tests/test_ai_quai.gd")
const DH := preload("res://tests/test_ai_dieu_huong.gd")

const WALKERS: PackedStringArray = ["bu_nhin_rom", "moi_dat"]


## Quái đã hiện, máu lớn, AI giữ nguyên (QA.spawn) — Cua Đá không giơ càng, Sứa không nổ (đo đường đi).
static func walker(w: World, kind: String, p: Vector2, overrides: Dictionary = {}) -> Enemy:
	var e := QA.spawn(w, kind, p, false, overrides)
	for a in e.ai:
		if a is ShellAI:
			(a as ShellAI).timer = 100000
		elif a is BurstAI:
			(a as BurstAI).timer = 100000
		elif a is ShooterAI:
			(a as ShooterAI).timer = 100000
		elif a is ChargeAI:
			(a as ChargeAI).timer = 100000
	return e


# ---------------------------------------------------------------- gai

## Dải gai 4 × 2 chắn giữa quái và người chơi, đường vòng ngắn hai bên: quái đi bộ (Cua Đá, Ốc Mượn Hồn, Tôm Binh) tới gần người chơi mà
## **không bước lên gai**; Ốc Con (lao) lao thẳng qua gai và mất máu khi gai bật với quái (`spike_enemy_on`, nguồn "gai").
func test_quai_di_bo_tranh_gai_quai_lao_dinh_gai(t: Object) -> bool:
	var rows := BT.rows_with({12: "#....^^^^......#", 13: "#....^^^^......#"})
	var start := Grid.cell_center(Vector2i(6, 8))
	var goal := Grid.cell_center(Vector2i(6, 18))
	for kind in WALKERS:
		var w := DH.on_rows(rows)
		w.props.spike_enemy_on = true
		w.player.pos = goal
		var e := walker(w, kind, start)
		var on_spike := 0
		var reached := false
		var reach := e.radius + 14.0
		for i in 60 * 12:
			BT.run(w, 1)
			w.enemy_bullets.clear()
			if w.grid.tile(Grid.cell_of(e.pos)) == Grid.SPIKE:
				on_spike += 1
			if e.pos.distance_to(goal) <= reach and e.pos.y > 13 * 16 + 16:
				reached = true
				break
		t.check(reached, "%s vòng qua dải gai tới người chơi (dừng ở %s)" % [kind, str(e.pos)])
		t.eq(on_spike, 0, "%s không bước lên gai" % kind)
		t.near(e.hp, e.hp_max, 0.001, "%s không mất máu vì gai" % kind)
	var w2 := DH.on_rows(rows)
	w2.props.spike_enemy_on = true
	w2.player.pos = goal
	var snail := QA.spawn(w2, "rom_chay", start)
	var evs := BT.run(w2, 60 * 4)
	var spiked := 0
	for ev in BT.of_type(evs, Events.ENEMY_HIT):
		if int(ev["uid"]) == snail.uid and str(ev["source"]) == "gai":
			spiked += 1
	t.check(spiked >= 1, "Rơm Cháy lao thẳng qua gai và dính gai (%d lần)" % spiked)
	t.check(snail.hp < snail.hp_max, "Rơm Cháy mất máu vì gai")
	return true


## Hướng phụ (lệch ±45°/±90°, lùi, đi ngang) không đưa quái đi bộ từ sàn lên gai: Tôm Binh bị ép lùi về phía dải gai thì đứng lại / đi ngang.
func test_huong_phu_khong_buoc_len_gai(t: Object) -> bool:
	var w := DH.on_rows(BT.rows_with({9: "#^^^^^^^^^^^^^^#"}))
	w.props.spike_enemy_on = true
	var e := BT.shrimp(w, Vector2(136, 10 * 16 + 9), 100000)
	w.player.pos = Vector2(136, 10 * 16 + 9 + 40)   # gần hơn `gan` 64 px → lùi lên phía gai
	var on_spike := 0
	for i in 60 * 3:
		BT.run(w, 1)
		if w.grid.tile(Grid.cell_of(e.pos)) == Grid.SPIKE:
			on_spike += 1
	t.eq(on_spike, 0, "Tôm Binh lùi sát dải gai nhưng không bước lên")
	return true


# ---------------------------------------------------------------- vò dầu rái

## Vò dầu bị bắn vỡ (2 đòn) → 0,6 s sau nổ: mọi quái thường (5 quái + Ốc Con) trong 28 px mất 60, trùm phụ miễn (THIET_KE_MAN §3.4).
func test_vo_dau_no_trung_moi_quai(t: Object) -> bool:
	var kinds: PackedStringArray = ["loc_lua", "bu_nhin_rom", "rom_chay", "chau_chau_lua", "qua_khoi", "moi_dat"]
	for kind in kinds:
		var w := DH.on_rows(BT.rows_with({10: "#......x.......#"}))
		w.player.pos = Grid.cell_center(Vector2i(7, 22))
		var jar := Vector2i(7, 10)
		var e := QA.spawn(w, kind, Grid.cell_center(jar) + Vector2(0, -20))
		e.stun_steps = 1000   # đứng yên cạnh vò (đo nổ, không đo đường)
		w.props.on_bullet(w, jar, "player")
		w.props.on_bullet(w, jar, "player")
		var evs := BT.run(w, World.steps(0.6) + 2)
		var hit := 0
		for ev in BT.of_type(evs, Events.ENEMY_HIT):
			if int(ev["uid"]) == e.uid and str(ev["source"]) == "vo_dau":
				hit += 1
		t.eq(hit, 1, "%s dính nổ vò dầu đúng một lần" % kind)
		t.near(e.hp_max - e.hp, 90.0, 0.001, "%s mất 60 × hệ số vật thể chương 5 (1,5) = 90" % kind)
		t.eq(BT.of_type(evs, Events.PROP_EXPLODED).size(), 1, "%s: vò nổ" % kind)
	# Trùm phụ miễn nổ.
	var wb := DH.on_rows(BT.rows_with({10: "#......x.......#"}))
	var boss := Spawner.make_boss(wb, "chau_chau_chua", Grid.cell_center(Vector2i(7, 10)) + Vector2(0, -20), true)
	wb.add_enemy(boss)
	boss.spawn_steps = 0
	boss.stun_steps = 0
	var hp0 := boss.hp
	wb.props.on_bullet(wb, Vector2i(7, 10), "player")
	wb.props.on_bullet(wb, Vector2i(7, 10), "player")
	BT.run(wb, World.steps(0.6) + 2)
	t.near(boss.hp, hp0, 0.001, "Châu Chấu Chúa miễn nổ vò dầu")
	return true


## Đạn quái cũng làm mòn vò (vò dầu nổ cả hai phe): Cua Đá đứng cạnh vò dầu, đạn kìm phải bắn trúng vò 2 lần → vò vỡ, cháy 0,6 s, nổ —
## chính Cua Đá trong 28 px dính nổ (THIET_KE_MAN §3.4 "bẫy môi trường hai phía").
func test_dan_quai_lam_vo_dau_no(t: Object) -> bool:
	var w := DH.on_rows(BT.rows_with({10: "#........x.....#"}))
	w.player.pos = Grid.cell_center(Vector2i(13, 10))
	var e := QA.spawn(w, "qua_khoi", Grid.cell_center(Vector2i(8, 10)))
	e.speed = 0.0   # đứng yên cạnh vò (đo nổ)
	(QA.ai_of(e, BurstAI) as BurstAI).timer = 1
	var evs := BT.run(w, 60 * 10)
	t.check(BT.of_type(evs, Events.PROP_EXPLODED).size() == 1, "đạn Quạ Khói đánh vỡ vò dầu → nổ")
	var self_hit := 0
	for ev in BT.of_type(evs, Events.ENEMY_HIT):
		if int(ev["uid"]) == e.uid and str(ev["source"]) == "vo_dau":
			self_hit += 1
	t.eq(self_hit, 1, "Quạ Khói đứng sát vò dính chính vụ nổ")
	t.eq(w.grid.tile(Vector2i(9, 10)), Grid.FLOOR, "vò dầu thành sàn")
	return true


# ---------------------------------------------------------------- lưới, nước nông

## Quãng đi trong `n` bước của quái đuổi thẳng xuống trên lưới `rows` (người chơi ở xa phía dưới).
static func _dist(kind: String, rows: Array, steps: int) -> float:
	var w := DH.on_rows(rows)
	w.player.pos = Vector2(136, 380)
	var e := walker(w, kind, Vector2(136, 8 * 16 + 8))
	var y0 := e.pos.y
	BT.run(w, steps)
	return e.pos.y - y0


## Lưới chài: quái đi bộ (bò, lao) chậm 40% (×0,6), quái bay không chậm. Nước nông chương 1: quái biển không chậm (`nuoc_nong.quai_cham` = 0).
func test_luoi_va_nuoc_nong_lam_cham(t: Object) -> bool:
	var floor_rows := BT.rows_with()
	var net_rows := BT.rows_with()
	var shallow_rows := BT.rows_with()
	for y in range(6, 20):
		net_rows[y] = "#nnnnnnnnnnnnnn#"
		shallow_rows[y] = "#,,,,,,,,,,,,,,#"
	var shallow_mult := 1.0 - float(RulesData.get_default().prop("nuoc_nong/quai_cham", 0.0))
	for kind: String in ["loc_lua", "bu_nhin_rom", "rom_chay", "chau_chau_lua"]:
		var base := _dist(kind, floor_rows, 60)
		var on_net := _dist(kind, net_rows, 60)
		var on_shallow := _dist(kind, shallow_rows, 60)
		t.check(base > 10.0, "%s đi được (%.1f px)" % [kind, base])
		if kind == "chau_chau_lua":
			t.near(on_net / base, 1.0, 0.03, "Châu Chấu Lửa (bay) không chậm trên lưới")
		else:
			t.near(on_net / base, 0.6, 0.03, "%s chậm 40%% trên lưới (%.1f / %.1f)" % [kind, on_net, base])
		t.near(on_shallow / base, shallow_mult if kind != "chau_chau_lua" else 1.0, 0.03, "%s trên nước nông × %.2f" % [kind, shallow_mult])
	return true


# ---------------------------------------------------------------- cọc đáy

## Hàng cọc đáy chắn ngang có khe: quái đi bộ vòng qua khe, không lấn vào cọc; Sứa Lửa bay thẳng qua; đạn Tôm Binh bay qua cọc.
func test_coc_day_chan_di_bo_khong_chan_bay_va_dan(t: Object) -> bool:
	var rows := BT.rows_with({13: "#||||||||||||..#"})
	var goal := Vector2(60, 300)
	for kind: String in ["bu_nhin_rom", "rom_chay"]:
		var w := DH.on_rows(rows)
		w.player.pos = goal
		var e := walker(w, kind, Vector2(60, 120))
		var reached := false
		var overlap := false
		for i in 60 * 30:
			BT.run(w, 1)
			if w.grid.circle_blocked(e.pos, e.radius - 0.05, false):
				overlap = true
			if e.pos.distance_to(goal) < e.radius + 8.0:
				reached = true
				break
		t.check(reached, "%s vòng qua khe hàng cọc (dừng ở %s)" % [kind, str(e.pos)])
		t.check(not overlap, "%s không lấn vào cọc" % kind)
	var wf := DH.on_rows(rows)
	wf.player.pos = goal
	var jelly := walker(wf, "chau_chau_lua", Vector2(60, 120))
	var max_x := 0.0
	for i in 60 * 12:
		BT.run(wf, 1)
		max_x = maxf(max_x, jelly.pos.x)
		if jelly.pos.y > 14 * 16 + 8:
			break
	t.check(jelly.pos.y > 14 * 16 + 8, "Châu Chấu Lửa bay qua hàng cọc")
	t.check(max_x < 13 * 16, "Châu Chấu Lửa không vòng qua khe (x tối đa %.0f)" % max_x)
	# Tôm Binh trên hàng cọc bắn người chơi dưới hàng cọc: có đường bắn, viên đạn qua được ô cọc.
	var ws := DH.on_rows(rows)
	ws.player.pos = Vector2(60, 13 * 16 + 8 + 60)
	BT.shrimp(ws, Vector2(60, 13 * 16 + 8 - 40), 0)
	var crossed := false
	for i in 60 * 3:
		BT.run(ws, 1)
		var eb := ws.enemy_bullets
		for k in eb.count:
			if eb.pos[k].y > 14 * 16:
				crossed = true
	t.check(crossed, "đạn quái bắn (fixture Tôm Binh) bay qua hàng cọc")
	return true


## Cá Kiếm húc vào cọc đáy (thân chạm cọc trước khi đủ 120 px) → choáng 0,8 s qua `Status.apply_stun` (phát `status_applied` "choang").
## Chạm lúc đang húc mang id đòn "huc" (05 §4.8 "Bị hạ bởi: Cá Kiếm (húc)"); ngoài lúc húc là "cham".
func test_loc_lua_huc_coc_choang_va_id_don(t: Object) -> bool:
	var w := DH.on_rows(BT.rows_with({13: "#.....||||.....#"}))
	w.player.pos = Vector2(136, 13 * 16 + 8 + 30)   # ngay dưới hàng cọc
	var e := QA.spawn(w, "loc_lua", Vector2(136, 13 * 16 - 50))
	var ai := QA.ai_of(e, ChargeAI) as ChargeAI
	ai.timer = 0
	var evs: Array[Dictionary] = []
	var saw_huc := false
	for i in 120:
		evs.append_array(BT.run(w, 1))
		if ai.mode == ChargeAI.Mode.HUC and e.contact_attack == "huc":
			saw_huc = true
		if e.stun_steps > 0:
			break
	t.eq(BT.of_type(evs, Events.ENEMY_DASH).size(), 1, "đã húc")
	t.check(saw_huc, "đang húc: contact_attack = \"huc\"")
	t.eq(e.stun_steps, World.steps(0.8), "đâm cọc → choáng 0,8 s")
	t.eq(e.contact_attack, "cham", "hết húc trả \"cham\"")
	var st := BT.of_type(evs, Events.STATUS_APPLIED)
	t.eq(st.size(), 1, "phát status_applied")
	if st.size() == 1:
		t.eq(str(st[0]["status"]), Status.STUN, "trạng thái choáng")
		t.eq(int(st[0]["uid"]), e.uid, "đúng Lốc Lửa")
	t.check(e.pos.y < 13 * 16, "dừng trước hàng cọc (%s)" % str(e.pos))
	var acts := BT.of_type(evs, Events.ENEMY_ACTION)
	t.eq(acts.size(), 1, "phát enemy_action khi đâm (âm E)")
	if acts.size() == 1:
		t.eq(str(acts[0]["action"]), "dam", "action = dam")
		t.eq(str(acts[0]["tile"]), "coc", "ô chặn = cọc")
	# Húc trúng người chơi: player_hit.attack = "huc".
	var w2 := QA.vulnerable(31)
	w2.player.pos = Vector2(136, 300)
	var e2 := QA.spawn(w2, "loc_lua", Vector2(136, 200))
	(QA.ai_of(e2, ChargeAI) as ChargeAI).timer = 0
	var hits := BT.of_type(BT.run(w2, 80), Events.PLAYER_HIT)
	t.eq(hits.size(), 1, "bị húc trúng")
	if hits.size() == 1:
		t.eq(str(hits[0]["attack"]), "huc", "id đòn \"huc\"")
	# Ngoài lúc húc: id đòn chạm là "cham". (Lốc Lửa ở cự ly gần đứng ngắm thay vì đi vào như Cá Kiếm —
	# kiểm ở mức trạng thái AI: mode ≠ HUC ⇒ contact_attack = "cham"; ca húc thật ở scenario 2 phía trên.)
	var w3 := QA.vulnerable(32)
	var e3 := QA.spawn(w3, "loc_lua", Vector2(136, 200))
	var ai3 := QA.ai_of(e3, ChargeAI) as ChargeAI
	t.check(ai3.mode != ChargeAI.Mode.HUC, "mới hiện: chưa húc")
	t.eq(e3.contact_attack, "cham", "id đòn \"cham\" ngoài lúc húc")
	return true


# ---------------------------------------------------------------- Tôm Binh tìm chỗ bắn

## Tôm Binh sau bức vách dài (không đường bắn): đi theo trường đa nguồn tới ô có đường bắn ở 64–120 px rồi ngắm + bắn (THIET_KE_MAN §7.3).
func test_tom_binh_bi_che_tim_cho_ban(t: Object) -> bool:
	var w := DH.on_rows(BT.rows_with({12: "#...##########.#", 13: "#...##########.#"}))
	w.player.pos = Vector2(200, 300)
	var e := BT.shrimp(w, Vector2(150, 120), 0)
	t.check(not w.grid.line_of_sight(e.pos, w.player.pos), "lúc đầu bị vách che")
	var evs: Array[Dictionary] = []
	var fired_at := -1
	for i in 60 * 12:
		evs.append_array(BT.run(w, 1))
		if not BT.of_type(evs, Events.TELEGRAPH_STARTED).is_empty():
			fired_at = i
			break
	t.check(fired_at >= 0, "tìm được chỗ có đường bắn và ngắm trong 12 s (dừng ở %s)" % str(e.pos))
	if fired_at >= 0:
		t.check(w.grid.line_of_sight(e.pos, w.player.pos), "ngắm khi có đường bắn")
	# Đích đa nguồn: ô có đường bắn ở [gần, xa] — hướng đi đầu tiên dẫn ra khe phải (cột 14) hay trái (cột 1–3), không đâm vào vách.
	var w2 := DH.on_rows(BT.rows_with({12: "#...##########.#", 13: "#...##########.#"}))
	w2.player.pos = Vector2(200, 300)
	var s2 := BT.shrimp(w2, Vector2(150, 120), 100000)
	var d := AIKit.shoot_spot_dir(w2, s2, Grid.cell_of(w2.player.pos), 64.0, 120.0)
	t.check(d != Vector2.ZERO and d.y < 0.75, "hướng tới ô bắn không đâm thẳng vào vách (%s)" % str(d))
	return true


## Mọi sơ đồ chiến đấu chương 1: Tôm Binh từ 3 điểm hiện (người chơi ở `P` và góc trên) có đường bắn và ngắm được trong 15 s —
## không đứng mãi sau đá / thuyền / cọc (THIET_KE_MAN §7.2 cột "AI hiện tại: không bắn được").
func test_qua_khoi_ban_duoc_moi_so_do(t: Object) -> bool:
	var fails := 0
	var runs := 0
	for map_id in DH.map_ids():
		var w0 := DH.on_map(map_id)
		var goals: Array[Vector2] = [Grid.cell_center(w0.grid.player_start)]
		for c: Vector2i in [Vector2i(2, 2), Vector2i(13, 2), Vector2i(2, 3), Vector2i(13, 3)]:
			if not w0.grid.blocks_walk(c, false):
				goals.append(Grid.cell_center(c))
				break
		var pts := w0.grid.spawn_ground
		var picks: Array[Vector2i] = [pts[0], pts[pts.size() / 2], pts[pts.size() - 1]]
		for goal in goals:
			for c in picks:
				runs += 1
				var w := DH.on_map(map_id)
				w.player.pos = goal
				var e := QA.spawn(w, "qua_khoi", Grid.cell_center(c))
				var ok := false
				for i in 60 * 15:
					var evs := BT.run(w, 1)
					w.enemy_bullets.clear()
					if not BT.of_type(evs, Events.TELEGRAPH_STARTED).is_empty():
						ok = true
						break
				if not ok:
					fails += 1
					t.check(false, "%s Quạ Khói từ %s tới %s: không ngắm được (dừng ở %s)" % [map_id, str(c), str(goal), str(e.pos)])
	t.check(runs >= 40, "đã thử %d lượt" % runs)
	t.eq(fails, 0, "Tôm Binh luôn tìm được đường bắn")
	return true


# ---------------------------------------------------------------- tất định

## Sơ đồ có vật (gai c1_06, cọc/lưới c1_09, vò dầu c1_03, triều/nước nông c1_04/c1_07) + gai bật với quái: cùng seed cùng băm, và đệm dẫn
## xuất không đổi diễn biến. World `a` chạy **trọn** N bước một mình (đệm ô bắn AIKit trúng từ bước trước sang bước sau như khi chơi thật),
## rồi World `b` chạy riêng với đệm ô bắn xóa **trước mỗi bước** (luôn dựng mới) + `b.nav.invalidate()` mỗi 13 bước. Đệm cũ giữa các bước
## (vd. vò vỡ / lưới rách / triều đổi mà `grid.version` không tăng) làm `a` lệch `b` → test đỏ. (Bản trước cho a/b chạy xen kẽ từng bước: đệm
## khóa theo id lưới nên mỗi lần đổi World đều dựng lại — không World nào trúng đệm cũ, test không bắt được gì; review chéo 19/10.)
func test_tat_dinh_tren_so_do_co_vat(t: Object) -> bool:
	var changed := 0
	for map_id: String in ["c1_06", "c1_09", "c1_03", "c1_04", "c1_07"]:
		if not RulesData.get_default().has_room(map_id):
			continue
		var a := _prop_world(map_id, 5)
		var v0 := a.grid.version
		AIKit.clear_spot_cache()
		for i in 60 * 15:
			a.step(InputFrame.new(Vector2(sin(i * 0.013), cos(i * 0.021))))
		if a.grid.version != v0:
			changed += 1
		var b := _prop_world(map_id, 5)
		for i in 60 * 15:
			AIKit.clear_spot_cache()
			if i % 13 == 0:
				b.nav.invalidate()
			b.step(InputFrame.new(Vector2(sin(i * 0.013), cos(i * 0.021))))
		t.eq(a.state_hash(), b.state_hash(), "%s: cùng seed → cùng băm (đệm giữ qua bước = đệm dựng mới mỗi bước)" % map_id)
	t.check(changed >= 1, "ít nhất một sơ đồ đổi lưới giữa chừng (vò vỡ / triều / lưới) — %d" % changed)
	return true


## Đệm ô bắn `AIKit.shoot_spot_dir` theo phiên bản lưới: vò vỡ **qua đường thật** (`Props.on_bullet` tới hết máu) giữa hai lần gọi → lần
## gọi sau (không xóa đệm) cho đúng kết quả dựng mới, và kết quả đó khác lúc vò còn (vò mở lối bắn thẳng qua vách).
func test_dem_o_ban_theo_lan_vo_vo(t: Object) -> bool:
	var w := DH.on_rows(BT.rows_with({12: "#.####o#########"}))
	w.player.pos = Grid.cell_center(Vector2i(6, 17))
	var s := BT.shrimp(w, Grid.cell_center(Vector2i(6, 5)), 100000)
	var tc := Grid.cell_of(w.player.pos)
	var jar := Vector2i(6, 12)
	t.eq(w.grid.tile(jar), Grid.CRATE, "có vò chắn giữa vách")
	AIKit.clear_spot_cache()
	var before := AIKit.shoot_spot_dir(w, s, tc, 64.0, 120.0)
	var v0 := w.grid.version
	for k in 20:
		if w.grid.tile(jar) != Grid.CRATE:
			break
		w.props.on_bullet(w, jar, "player")
	t.eq(w.grid.tile(jar), Grid.FLOOR, "vò vỡ thành sàn")
	t.check(w.grid.version > v0, "vò vỡ → grid.version tăng (%d → %d)" % [v0, w.grid.version])
	var cached := AIKit.shoot_spot_dir(w, s, tc, 64.0, 120.0)
	AIKit.clear_spot_cache()
	var fresh := AIKit.shoot_spot_dir(w, s, tc, 64.0, 120.0)
	t.check(not fresh.is_equal_approx(before), "vò vỡ đổi hướng tới ô bắn (%s → %s)" % [str(before), str(fresh)])
	t.check(cached.is_equal_approx(fresh), "không xóa đệm vẫn ra kết quả dựng mới (%s = %s)" % [str(cached), str(fresh)])
	return true


static func _prop_world(map_id: String, seed_v: int) -> World:
	var w := DH.on_map(map_id, seed_v)
	w.props.spike_enemy_on = true
	var kinds := ["tom_binh", "cua_da", "sua_lua", "ca_kiem", "oc_muon_hon", "tom_binh"]
	for i in kinds.size():
		var flying: bool = kinds[i] == "sua_lua"
		var src: Array[Vector2i] = w.grid.spawn_air if flying and not w.grid.spawn_air.is_empty() else w.grid.spawn_ground
		var e := QA.spawn(w, kinds[i], Grid.cell_center(src[(i * 2) % src.size()]))
		e.hp = 400.0
		e.hp_max = 400.0
	return w
