extends RefCounted
## Test trùm chương 5 (1.2 "Ngựa sắt", docs/11 §2 #7–#9; 02 §5.1 luật đọc được): Châu Chấu Chúa (phòng 10, `c5_phu`: khuôn Cáo Ba Đuôi —
## vồ 26 báo 0,8 s, gọi bầy Châu Chấu Lửa, quạt 7 viên × 14) và Yêu Khói Binh (phòng 20, `c5_tru`: pha 1 không giáp, từ pha 2 ×0,5; 4 bụi
## tre — mỗi lúc 1 bụi sáng, nhổ tre thì Tre Ngà 7 s ×1,5 + `Events.TRE_NGA_TAKEN`, bụi kế sáng sau 12 s / pha 3 8 s; bụi tre không bao
## giờ bị phá; pha 3 gọi Lốc Lửa ≤ 3; hết máu tan thành khói). Số đọc từ assets/data/trum/.

const BT := preload("res://tests/test_ai_ban_thang.gd")


static func world_at(room: int, seed_v: int = 1, nightmare: bool = false, invincible: bool = true) -> World:
	var st := RunState.new()
	st.seed_value = seed_v
	st.chapter = 5
	st.difficulty = "ac_mong" if nightmare else "thuong"
	st.debug = {"phong_dau": room}
	if invincible:
		st.debug["bat_tu"] = true
	var w := World.new()
	w.start(st.to_header(), RulesData.get_default())
	w.take_events()
	BT.pacify(w)
	w.player.hp_max = 1000000
	w.player.hp = 1000000
	return w


# ---------------------------------------------------------------- Châu Chấu Chúa

static func boss_ai(w: World) -> BossBase:
	var b := w.get_boss()
	return b.ai[0] as BossBase if b != null and not b.ai.is_empty() else null


static func owned_telegraphs(w: World, uid: int) -> Array[Telegraph]:
	var out: Array[Telegraph] = []
	for t in w.telegraphs:
		if t.owner_uid == uid:
			out.append(t)
	return out


func test_chau_chau_chua_vao_tran(t: Object) -> bool:
	var w := world_at(10)
	t.eq(w.room.room_type, "phu", "phòng 10 là trùm phụ")
	t.eq(w.room.map_id, "c5_phu", "sơ đồ Hang Châu Chấu")
	var b := w.get_boss()
	t.check(b != null, "có trùm")
	if b == null:
		return true
	t.eq(b.kind, "chau_chau_chua", "kind")
	t.check(b.sub_boss, "trùm phụ")
	t.near(b.hp_max, 2000.0, 0.001, "máu 2.000 (§2 #7)")
	t.check(b.ai[0] is ChauChauChuaAI, "AI ChauChauChuaAI (khuôn Cáo Ba Đuôi)")
	t.near(world_at(10, 1, true).get_boss().hp_max, 3200.0, 0.001, "Ác Mộng 3.200")
	var d: Dictionary = (b.ai[0] as BossBase).attacks
	t.near(float(d["A"]["st"]), 26.0, 0.001, "vồ 26")
	t.near(float(d["A"]["bao_truoc"]), 0.8, 0.001, "vồ báo 0,8 s")
	t.eq(int(d["C"]["so_vien"]), 7, "quạt 7 viên")
	t.near(float(d["C"]["st"]), 14.0, 0.001, "mỗi viên 14")
	t.eq(str(d["B"]["quai"]), "chau_chau_lua", "gọi bầy Châu Chấu Lửa")
	return true


## 60 s: đủ A / B / C; vồ có vạch ≥ 0,6 s; quạt đúng 7 viên; bầy gọi ra là quái phụ, tối đa 6 sống; không đứng yên quá 6 s.
func test_chau_chau_chua_ba_don(t: Object) -> bool:
	var w := world_at(10, 3)
	var b := w.get_boss()
	var ai := b.ai[0] as ChauChauChuaAI
	var seen := {}
	var tele_ok := false
	var fan_ok := false
	var swarm := 0
	var still := 0
	var max_still := 0
	var last := b.pos
	for i in 60 * 60:
		var a := float(i) * 0.013
		w.player.pos = Vector2(128.0 + 70.0 * cos(a), 330.0 + 30.0 * sin(a * 1.3))
		var evs := w.step(InputFrame.new())
		if ai.current != "":
			seen[ai.current] = true
		if ai.current == "A" and ai.stage == CaoChungAI.Stage.VACH and ai.stage_steps == 0:
			for tl in owned_telegraphs(w, b.uid):
				if tl.time_left + World.DT >= 0.6 - 0.02:
					tele_ok = true
		for ev in evs:
			if ev["type"] == Events.ENEMY_ACTION and str(ev.get("action", "")) == "quat_lua":
				fan_ok = ai.fan_dirs_cache.size() == 7
		var n := 0
		for e in w.enemies:
			if e.alive and e.kind == "chau_chau_lua":
				n += 1
				if not e.minion:
					t.check(false, "Châu Chấu Lửa gọi ra phải là quái phụ")
		swarm = maxi(swarm, n)
		still = still + 1 if b.pos.distance_to(last) < 0.01 else 0
		max_still = maxi(max_still, still)
		last = b.pos
	for id: String in ["A", "B", "C"]:
		t.check(seen.has(id), "Châu Chấu Chúa ra đòn %s trong 60 s" % id)
	t.check(tele_ok, "vồ: vạch đỏ ≥ 0,6 s")
	t.check(fan_ok, "quạt lửa 7 viên")
	t.check(swarm > 0 and swarm <= 6, "gọi bầy, tối đa 6 sống (%d)" % swarm)
	t.check(max_still < 60 * 6, "không đứng yên quá 6 s (%d bước)" % max_still)
	return true


func test_chau_chau_chua_het_mau(t: Object) -> bool:
	var w := world_at(10, 12)
	var b := w.get_boss()
	for i in 120:
		w.step(InputFrame.new())
	b.hp = 1.0
	b.invuln_steps = 0
	w.damage_enemy(b, 99999.0, false, "dan", b.pos)
	var evs: Array[Dictionary] = w.take_events()
	evs.append_array(w.step(InputFrame.new()))
	var ok := false
	for ev in evs:
		if ev["type"] == Events.BOSS_DEFEATED and str(ev.get("kind", "")) == "chau_chau_chua" and bool(ev.get("sub_boss", false)):
			ok = true
	t.check(ok, "BOSS_DEFEATED kind chau_chau_chua, sub_boss")
	return true


# ---------------------------------------------------------------- Yêu Khói Binh

func test_yeu_khoi_binh_vao_tran(t: Object) -> bool:
	var w := world_at(20)
	t.eq(w.room.map_id, "c5_tru", "sơ đồ Chân Núi Trâu Sơn")
	var b := w.get_boss()
	t.check(b != null, "có trùm")
	if b == null:
		return true
	t.eq(b.kind, "yeu_khoi_binh", "kind")
	t.check(not b.sub_boss, "trùm chương")
	t.near(b.hp_max, 7000.0, 0.001, "máu 7.000 (§2 #8 khởi điểm 6.000, cân bằng bot 04/11)")
	t.check(b.ai[0] is YeuKhoiBinhAI, "AI YeuKhoiBinhAI")
	var ai := b.ai[0] as YeuKhoiBinhAI
	t.eq(ai.drum_cells.size(), 4, "4 bụi tre `T`")
	t.near(world_at(20, 1, true).get_boss().hp_max, 11200.0, 0.001, "Ác Mộng 11.200")
	return true


## Giáp: pha 1 ×1,0 (không giáp, 'Gươm sắt'); pha 2–3 ×0,5; Tre Ngà ×1,5 ở mọi pha.
func test_yeu_khoi_binh_giap_theo_pha(t: Object) -> bool:
	var w := world_at(20, 2)
	var b := w.get_boss()
	var ai := b.ai[0] as YeuKhoiBinhAI
	b.phase = 1
	t.near(ai.damage_factor(b, w, b.pos), 1.0, 0.0001, "pha 1 không giáp")
	b.phase = 2
	t.near(ai.damage_factor(b, w, b.pos), 0.5, 0.0001, "pha 2 khói dày ×0,5")
	b.phase = 3
	t.near(ai.damage_factor(b, w, b.pos), 0.5, 0.0001, "pha 3 ×0,5")
	ai.tre_nga_until = w.step_index + 60
	t.near(ai.damage_factor(b, w, b.pos), 1.5, 0.0001, "Tre Ngà ×1,5 (pha 3)")
	b.phase = 1
	t.near(ai.damage_factor(b, w, b.pos), 1.5, 0.0001, "Tre Ngà ×1,5 (pha 1)")
	t.eq(str(w.rules.bosses["yeu_khoi_binh"]["ten_pha"][2]), "pha.yeu_khoi_binh.3", "pha 3 có câu riêng (Ta là Thiên Tướng!)")
	return true


## Bụi tre: bụi đầu sáng trong 10 s; mỗi lúc ≤ 1 bụi sáng; tới ≤ 18 px → nhổ tre: Tre Ngà 7 s + TRE_NGA_TAKEN (kind yeu_khoi_binh);
## bụi KHÁC sáng sau 12 s; bụi tre vẫn là ô chặn đi (không bị phá); bot_goal trỏ cạnh bụi đang sáng.
func test_yeu_khoi_binh_bui_tre_tre_nga(t: Object) -> bool:
	var w := world_at(20, 2)
	var b := w.get_boss()
	var ai := b.ai[0] as YeuKhoiBinhAI
	var far := Vector2(128, 380)
	for i in 60 * 10:
		w.player.pos = far
		w.step(InputFrame.new())
		var n := 0
		for k in ai.drum_cells.size():
			if ai.drum_lit(k, w):
				n += 1
		if n > 1:
			t.check(false, "mỗi lúc ≤ 1 bụi sáng")
		if ai.tre_lit >= 0:
			break
	t.check(ai.tre_lit >= 0, "bụi tre đầu tiên sáng trong 10 s")
	if ai.tre_lit < 0:
		return true
	var goal := ai.bot_goal(b, w)
	t.check(goal != Vector2.INF and goal.distance_to(ai.tre_pos(ai.tre_lit)) <= 18.0, "bot_goal cạnh bụi đang sáng")
	var used := ai.tre_lit
	w.player.pos = ai.tre_pos(used) + Vector2(0, -14)
	var evs := w.step(InputFrame.new())
	var taken := 0
	for ev in evs:
		if ev["type"] == Events.TRE_NGA_TAKEN:
			taken += 1
			t.eq(str(ev.get("kind", "")), "yeu_khoi_binh", "TRE_NGA_TAKEN: kind yeu_khoi_binh")
			t.eq(int(ev.get("count", 0)), 1, "TRE_NGA_TAKEN: lần 1")
			t.near(float(ev.get("seconds", 0)), 7.0, 0.001, "TRE_NGA_TAKEN: 7 s")
	t.eq(taken, 1, "nhổ tre → đúng 1 TRE_NGA_TAKEN")
	t.check(ai.tre_nga_active(w), "đang có Tre Ngà")
	t.eq(ai.tre_lit, -1, "bụi vừa nhổ tắt")
	t.eq(ai.bot_goal(b, w), Vector2.INF, "đang có Tre Ngà → bot không cần tới bụi")
	for c in ai.drum_cells:
		t.check(w.grid.blocks_walk(c), "bụi tre %s vẫn chặn đi (không bị phá)" % str(c))
	var t_used := w.step_index
	var ended := -1
	var next_lit := -1
	for i in 60 * 14:
		w.player.pos = far
		w.step(InputFrame.new())
		if ended < 0 and not ai.tre_nga_active(w):
			ended = w.step_index
		if ai.tre_lit >= 0:
			next_lit = w.step_index
			break
	t.near(float(ended - t_used) * World.DT, 7.0, 0.05, "Tre Ngà kéo dài 7 s")
	t.near(float(next_lit - t_used) * World.DT, 12.0, 0.05, "bụi khác sáng sau 12 s")
	t.check(ai.tre_lit != used, "bụi sáng lại là bụi khác")
	return true


## Mọi đòn > 15 có báo trước ≥ 0,6 s (trùm chương); 90 s đủ A / B / C ở pha 1.
func test_yeu_khoi_binh_don_co_bao_truoc(t: Object) -> bool:
	var d: Dictionary = RulesData.get_default().bosses["yeu_khoi_binh"]["don"]
	for id: String in d:
		if float(d[id].get("st", 0)) > 15.0:
			t.check(float(d[id].get("bao_truoc", 0)) >= 0.6 - 0.0001, "đòn %s > 15 báo ≥ 0,6 s" % id)
	var w := world_at(20, 3)
	var ai := boss_ai(w)
	var seen := {}
	for i in 60 * 90:
		var a := float(i) * 0.013
		w.player.pos = Vector2(128.0 + 70.0 * cos(a), 330.0 + 30.0 * sin(a * 1.3))
		w.step(InputFrame.new())
		if ai.current != "":
			seen[ai.current] = true
	for id: String in ["A", "B", "C"]:
		t.check(seen.has(id), "Yêu Khói Binh ra đòn %s" % id)
	return true


func test_yeu_khoi_binh_pha_3_goi_loc_lua(t: Object) -> bool:
	var w := world_at(20, 8)
	var b := w.get_boss()
	var ai := b.ai[0] as YeuKhoiBinhAI
	var names: Array = []
	for i in 60 * 30:
		w.player.pos = Vector2(128, 390)
		if b.phase < 3 and b.invuln_steps == 0 and b.is_active():
			w.damage_enemy(b, 600.0, false, "dan", b.pos)
		for ev in w.step(InputFrame.new()):
			if ev["type"] == Events.PHASE_CHANGED:
				names.append(str(ev.get("name", "")))
		if b.phase >= 3:
			break
	t.eq(b.phase, 3, "vào pha 3")
	t.check(names.has("pha.yeu_khoi_binh.3"), "pha 3 phát câu pha.yeu_khoi_binh.3 (%s)" % str(names))
	var max_alive := 0
	for i in 60 * 30:
		w.player.pos = Vector2(128, 390)
		w.step(InputFrame.new())
		var n := 0
		for e in w.enemies:
			if e.alive and e.kind == "loc_lua" and e.minion:
				n += 1
		max_alive = maxi(max_alive, n)
	t.check(max_alive > 0 and max_alive <= 3, "pha 3 gọi Lốc Lửa, tối đa 3 (%d)" % max_alive)
	# pha 3: bụi sáng lại sau 8 s
	var waited := 0
	while ai.tre_lit < 0 and waited < 60 * 20:
		w.step(InputFrame.new())
		waited += 1
	if ai.tre_lit >= 0:
		w.player.pos = ai.tre_pos(ai.tre_lit) + Vector2(0, -14)
		w.step(InputFrame.new())
		var t0 := w.step_index
		while ai.tre_lit < 0 and w.step_index - t0 < 60 * 20:
			w.player.pos = Vector2(128, 390)
			w.step(InputFrame.new())
		t.near(float(w.step_index - t0) * World.DT, 8.0, 0.05, "pha 3: bụi sáng lại sau 8 s")
	return true


## Hết máu: tan thành khói (enemy_action tan_khoi), BOSS_DEFEATED kind yeu_khoi_binh, không còn bụi sáng.
func test_yeu_khoi_binh_het_mau_tan_khoi(t: Object) -> bool:
	var w := world_at(20, 9)
	var b := w.get_boss()
	for i in 200:
		w.step(InputFrame.new())
	b.phase = 3
	b.hp = 1.0
	b.invuln_steps = 0
	w.damage_enemy(b, 99999.0, false, "dan", b.pos)
	var evs: Array[Dictionary] = w.take_events()
	evs.append_array(w.step(InputFrame.new()))
	var smoke := false
	var defeated := false
	for ev in evs:
		if ev["type"] == Events.ENEMY_ACTION and str(ev.get("action", "")) == "tan_khoi":
			smoke = true
		if ev["type"] == Events.BOSS_DEFEATED and str(ev.get("kind", "")) == "yeu_khoi_binh":
			defeated = true
	t.check(defeated, "BOSS_DEFEATED kind yeu_khoi_binh")
	t.check(smoke, "tan thành khói (tan_khoi)")
	t.eq((b.ai[0] as YeuKhoiBinhAI).tre_lit, -1, "không còn bụi sáng")
	return true


func test_trum_c5_tat_dinh(t: Object) -> bool:
	for room: int in [10, 20]:
		for nm: bool in [false, true]:
			var hs: Array = []
			for k in 2:
				var w := world_at(room, 11, nm)
				for i in 60 * 40:
					var a := float(i) * 0.02
					w.player.pos = Vector2(128.0 + 60.0 * cos(a), 330.0 + 40.0 * sin(a))
					w.step(InputFrame.new())
				hs.append(w.state_hash())
			t.eq(hs[0], hs[1], "phòng %d %s tất định" % [room, "Ác Mộng" if nm else "Thường"])
	return true
