extends RefCounted
## Test trùm chương 3 (luồng B; docs/03 §5.2–5.3, §6; 02 §5.1 luật đọc được): Rết Tinh (phòng 10: bò ziczac bắn ở lần rẽ, chui đất,
## phun độc, Ác Mộng vệt độc) và Mộc Tinh (phòng 20: giáp vỏ ×0,5, 4 trống đồng phá giáp ×1,5 + Choáng, ba pha, pha 3 đuổi + vệt rễ gai,
## Ác Mộng Trói). Chương 3 / sơ đồ c3_phu, c3_tru chưa có trong assets/data thì test tự thêm vào một RulesData riêng (không đụng bản dùng
## chung): trống ở đúng chỗ 03 §5.1 (cột 3 và 12, hàng 12 và 21). Số liệu trùm vẫn đọc từ assets/data/trum/.

const BT := preload("res://tests/test_ai_ban_thang.gd")
const DRUMS: Array[Vector2i] = [Vector2i(3, 12), Vector2i(12, 12), Vector2i(3, 21), Vector2i(12, 21)]

static var _rules: RulesData = null


# ---------------------------------------------------------------- tiện ích

static func _test_rows(sub: bool) -> Array:
	var rows: Array = []
	for y in 26:
		if y == 0:
			rows.append("######DDD#######" if sub else "################")
		elif y == 25:
			rows.append("################")
		else:
			rows.append("#..............#")
	if sub:
		for y: int in [7, 15]:
			var r: String = rows[y]
			rows[y] = r.substr(0, 3) + "##" + r.substr(5, 6) + "##" + r.substr(13)
		var r2: String = rows[11]
		rows[11] = r2.substr(0, 7) + "##" + r2.substr(9)
		rows[5] = "#.......B......#"
		rows[22] = "#.......P......#"
	else:
		rows[5] = "#.......B......#"
		rows[16] = "#.......P......#"
		for c in DRUMS:
			var r: String = rows[c.y]
			rows[c.y] = r.substr(0, c.x) + "T" + r.substr(c.x + 1)
	return rows


## RulesData có chương 3 (thật nếu chuong.json đã có; không thì chép chương 2 và đổi trùm / sơ đồ đặc biệt).
static func rules_c3() -> RulesData:
	if _rules != null:
		return _rules
	var r := RulesData.load_dir(RulesData.DATA_DIR)
	if r.chapter(3).is_empty():
		var src: Dictionary = r.chapter(2) if not r.chapter(2).is_empty() else r.chapter(1)
		var ch: Dictionary = src.duplicate(true)
		ch["id"] = 3
		ch["trum_phu"] = "ret_tinh"
		ch["trum"] = "moc_tinh"
		ch["so_do_phu"] = "c3_phu"
		ch["so_do_trum"] = "c3_tru"
		ch["tran_dan"] = 60
		r.chapters[3] = ch
	for id: String in ["c3_phu", "c3_tru"]:
		if not r.has_room(id):
			r.rooms[id] = {"id": id, "chuong": 3, "loai": "phu" if id == "c3_phu" else "trum", "luoi": _test_rows(id == "c3_phu")}
	_rules = r
	return r


static func world_at(room: int, seed_v: int = 1, nightmare: bool = false, invincible: bool = false) -> World:
	var st := RunState.new()
	st.seed_value = seed_v
	st.chapter = 3
	st.difficulty = "ac_mong" if nightmare else "thuong"
	st.debug = {"phong_dau": room}
	if invincible:
		st.debug["bat_tu"] = true
	var w := World.new()
	w.start(st.to_header(), rules_c3())
	w.take_events()
	BT.pacify(w)
	w.player.hp_max = 1000000
	w.player.hp = 1000000
	return w


static func ret_ai(w: World) -> RetTinhAI:
	var b := w.get_boss()
	return b.ai[0] as RetTinhAI if b != null and not b.ai.is_empty() else null


static func moc_ai(w: World) -> MocTinhAI:
	var b := w.get_boss()
	return b.ai[0] as MocTinhAI if b != null and not b.ai.is_empty() else null


static func run_until_attack(w: World, id: String, limit: int = 60 * 60) -> Array[Dictionary]:
	var ai: BossBase = w.get_boss().ai[0]
	for i in limit:
		var s := w.step_index
		var evs := w.step(InputFrame.new())
		if ai.current == id and ai.attack_steps == 0:
			for e in evs:
				e["step"] = s
			if evs.is_empty():
				evs.append({"type": "_bat_dau", "step": s})
			return evs
	return []


static func until_active(w: World, limit: int = 600) -> void:
	var b := w.get_boss()
	var n := 0
	while n < limit and (not b.is_active() or b.invuln_steps > 0):
		w.step(InputFrame.new())
		n += 1


static func sequence(w: World, n_attacks: int, limit: int = 60 * 160) -> Array:
	var ai: BossBase = w.get_boss().ai[0]
	var seq: Array = []
	var prev := ""
	for i in limit:
		if seq.size() >= n_attacks:
			break
		w.step(InputFrame.new())
		if ai.current != prev and ai.current != "":
			seq.append(ai.current)
		prev = ai.current
	return seq


static func boss_tels(w: World) -> Array[Telegraph]:
	var out: Array[Telegraph] = []
	var b := w.get_boss()
	for x in w.telegraphs:
		if b != null and x.owner_uid == b.uid:
			out.append(x)
	return out


static func actions(evs: Array[Dictionary], name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in evs:
		if e["type"] == Events.ENEMY_ACTION and str(e.get("action", "")) == name:
			out.append(e)
	return out


## Đưa Mộc Tinh sang pha `ph` bằng đòn thẳng (kẹp ở ngưỡng). Không chạy thêm: lõi vừa đổi pha (bất tử 1,5 s, AI nghỉ rồi vào chu kỳ mới).
static func to_phase(w: World, ph: int) -> void:
	var b := w.get_boss()
	var guard := 0
	while b.phase < ph and guard < 10:
		guard += 1
		until_active(w)
		w.damage_enemy(b, b.hp_max, false, "dan", b.pos, 0)


## Hết bất tử chuyển pha + nhổ gốc (pha 3).
static func settle(w: World) -> void:
	until_active(w)
	var ai := w.get_boss().ai[0] as MocTinhAI
	var g := 0
	while ai != null and ai.uprooting > 0 and g < 200:
		g += 1
		w.step(InputFrame.new())


## Đặt người chơi đứng sát trống i (tâm cách tâm ô 12 px, phía trên) và chạy 1 bước.
static func hit_drum(w: World, i: int) -> Array[Dictionary]:
	w.player.pos = Grid.cell_center(DRUMS[i]) + Vector2(0, -12)
	w.player.vel = Vector2.ZERO
	return BT.run(w, 1)


static func room_ok(p: Vector2) -> bool:
	return p.x > 24.0 and p.x < 232.0 and p.y > 24.0 and p.y < 392.0


# ---------------------------------------------------------------- dữ liệu

func test_du_lieu_ret_tinh_dung_docs(t: Object) -> bool:
	var row := RulesData.get_default().boss("ret_tinh")
	t.check(not row.is_empty(), "có assets/data/trum/ret_tinh.json")
	t.eq(int(row.get("mau", 0)), 1900, "máu 1.900 (02 §11.1 tính lại ×1,47: 31 × 60 × 1,0)")
	t.eq((row.get("nguong_pha", [0]) as Array).size(), 0, "một pha")
	t.eq(int(row.get("dan_toi_da", 0)), 60, "trần đạn 60")
	t.eq(row.get("chu_ky_pha"), [["A", "B", "A", "C"]], "chu kỳ A → B → A → C")
	var manh: Array = row["manh"]
	t.eq(manh.size(), 12, "đầu + 11 đốt")
	t.eq(manh[0]["hinh"], [24.0, 24.0], "đầu 24 × 24")
	t.eq(int(manh[0]["cham"]), 14, "đầu chạm 14")
	t.near(float(manh[0]["he_so_nhan"]), 1.0, 0.0001, "đầu ×1")
	for i in range(1, 12):
		t.eq(manh[i]["hinh"], [14.0, 14.0], "đốt 14 × 14")
		t.eq(int(manh[i]["cham"]), 8, "đốt chạm 8")
		t.near(float(manh[i]["he_so_nhan"]), 0.5, 0.0001, "đốt ×0,5")
	var d: Dictionary = row["don"]
	t.near(float(d["A"]["toc"]), 100.0, 0.0001, "A bò 100 px/s")
	t.near(float(d["A"]["doan"]) * float(d["A"]["so_doan"]) / float(d["A"]["toc"]), 3.9, 0.11, "A ≈ 4 s")
	t.near(float(d["A"]["bao_truoc"]), 0.5, 0.0001, "A nháy 0,5 s")
	t.eq(int(d["A"]["so_dot_ban"]), 3, "A 3 đốt cuối")
	t.near(float(d["A"]["toc_dan"]), 90.0, 0.0001, "A 90 px/s")
	t.eq(int(d["A"]["st"]), 14, "A 14")
	t.near(float(d["B"]["bong"]), 1.2, 0.0001, "B vết nứt 1,2 s")
	t.near(float(d["B"]["bao_truoc"]), 0.7, 0.0001, "B vòng 0,7 s")
	t.eq(int(d["B"]["ban_kinh"]), 20, "B bán kính 20")
	t.eq(int(d["B"]["st"]), 26, "B 26")
	t.eq(int(d["C"]["so_vien"]), 5, "C 5 viên")
	t.near(float(d["C"]["toc_dan"]), 100.0, 0.0001, "C 100 px/s")
	t.eq(int(d["C"]["st"]), 16, "C 16")
	var dd: Dictionary = row["ac_mong_them"]["don"]["D"]
	t.near(float(dd["song"]), 2.5, 0.0001, "D vệt 2,5 s (29/10: từ 1,5 — vệt phải lộ ra sau đuôi)")
	t.eq(int(dd["st"]), 8, "D 8")
	t.near(float(dd["nhip"]), 0.5, 0.0001, "D mỗi 0,5 s")
	t.eq(str(row["ac_mong_them"]["gan_vao"]["D"]["don_goc"]), "A", "D gắn vào A")
	return true


func test_du_lieu_moc_tinh_dung_docs(t: Object) -> bool:
	var row := RulesData.get_default().boss("moc_tinh")
	t.check(not row.is_empty(), "có assets/data/trum/moc_tinh.json")
	t.eq(int(row.get("mau", 0)), 4300, "máu 4.300 (02 §11.1 29/10: công thức 6.000, đặt theo bot đo)")
	t.near(float(row["nguong_pha"][0]), 0.66, 0.0001, "pha 2 ở 66%")
	t.near(float(row["nguong_pha"][1]), 0.33, 0.0001, "pha 3 ở 33%")
	t.near(float(row["v_tb"]), 0.71, 0.0001, "V_tb 0,71")
	t.near(float(row["giap"]["he_so"]), 0.5, 0.0001, "giáp ×0,5")
	t.near(float(row["giap"]["pha_giap"]), 1.5, 0.0001, "phá giáp ×1,5")
	var tr: Dictionary = row["trong"]
	t.near(float(tr["ban_kinh_danh"]), 18.0, 0.0001, "đánh trống ≤ 18 px")
	t.near(float(tr["sang"]), 18.0, 0.0001, "trống sáng 18 s")
	t.near(float(tr["pha_giap"]), 6.0, 0.0001, "phá giáp 6 s")
	t.near(float(tr["choang"]), 2.0, 0.0001, "choáng 2 s")
	t.near(float(tr["choang_pha_3"]), 3.0, 0.0001, "pha 3 choáng 3 s")
	t.near(float(tr["nghi"]), 10.0, 0.0001, "nghỉ 10 s")
	t.near(float(row["duoi"]["toc"]), 28.0, 0.0001, "pha 3 đuổi 28 px/s")
	t.eq(int(row["duoi"]["cham"]), 30, "pha 3 chạm 30")
	t.near(float(row["ve_re"]["song"]), 4.0, 0.0001, "vệt rễ 4 s")
	var manh: Array = row["manh"]
	t.eq(manh[0]["hinh"], [96.0, 96.0], "thân 96 × 96")
	t.eq(int(manh[0]["cham"]), 12, "thân chạm 12 (pha 1–2)")
	t.eq(manh.size(), 9, "thân + 2 cành × 4 đốt")
	for i in range(1, 9):
		t.eq(int(manh[i]["cham"]), 0, "cành chạm 0")
	t.eq(row.get("chu_ky_pha"), [["A", "B", "C"], ["A", "D", "B2", "C", "D"], ["A3", "B"]], "chu kỳ ba pha (03 §5.3)")
	var d: Dictionary = row["don"]
	t.near(float(d["A"]["bao_truoc"]), 0.8, 0.0001, "A 0,8 s")
	t.eq(int(d["A"]["rong"]), 12, "A rộng 12")
	t.eq(int(d["A"]["st"]), 24, "A 24")
	t.eq(int(d["A"]["so_vach"]), 3, "A 3 vạch")
	t.near(float(d["B"]["bao_truoc"]), 0.6, 0.0001, "B tán rung 0,6 s")
	t.eq(int(d["B"]["so_nhanh"]), 2, "B 2 nhánh")
	t.eq(int(d["B2"]["so_nhanh"]), 3, "B' 3 nhánh")
	t.near(float(d["B"]["toc_dan"]), 80.0, 0.0001, "B 80 px/s")
	t.near(float(d["B"]["thoi_gian"]), 4.0, 0.0001, "B 4 s")
	t.eq(int(d["B"]["st"]), 14, "B 14")
	t.eq(int(d["C"]["so_con"]), 2, "C 2 Mầm Gỗ")
	t.eq(int(d["C"]["toi_da_song"]), 4, "C tối đa 4")
	t.near(float(d["D"]["bao_truoc"]), 0.7, 0.0001, "D 0,7 s")
	t.eq(int(d["D"]["cao"]), 24, "D cao 24")
	t.eq(int(d["D"]["st"]), 28, "D 28")
	var e: Dictionary = row["ac_mong_them"]["don"]["E"]
	t.eq(int(e["ban_kinh"]), 12, "E bán kính 12")
	t.near(float(e["bao_truoc"]), 0.6, 0.0001, "E 0,6 s")
	t.near(float(e["troi"]), 0.6, 0.0001, "E Trói 0,6 s")
	t.eq(row["ac_mong_them"]["chu_ky_pha"][2], ["A3", "B", "E"], "Ác Mộng pha 3 A → B → E")
	return true


# ---------------------------------------------------------------- Rết Tinh

func test_phong_10_chuong_3_co_ret_tinh(t: Object) -> bool:
	var w := world_at(10)
	var b := w.get_boss()
	t.check(b != null and b.kind == "ret_tinh", "phòng 10 chương 3 là Rết Tinh")
	if b == null:
		return true
	t.check(b.sub_boss, "trùm phụ")
	t.near(b.hp_max, 1900.0, 0.001, "máu 1.900")
	t.check(ret_ai(w) != null, "AI RetTinhAI")
	t.eq(b.chain.size(), 12, "chuỗi 12 mảnh")
	t.check(b.chain.auto_follow, "thân bám vết đầu")
	t.near(world_at(10, 1, true).get_boss().hp_max, 3040.0, 0.001, "Ác Mộng ×1,6 = 3.040")
	return true


func test_ret_chu_ky_a_b_a_c(t: Object) -> bool:
	for nm: bool in [false, true]:
		var w := world_at(10, 3, nm)
		t.eq(sequence(w, 8), ["A", "B", "A", "C", "A", "B", "A", "C"], "chu kỳ (Ác Mộng %s)" % str(nm))
	return true


## A: mỗi lần rẽ có 6 vạch báo trước ≥ 0,45 s đúng chỗ 6 viên (3 đốt cuối × 2 bên, vuông góc thân), viên ra đúng bước vạch hết.
func test_ret_a_bo_ziczac_ban_o_lan_re(t: Object) -> bool:
	var w := world_at(10, 4)
	run_until_attack(w, "A")
	var ai := ret_ai(w)
	var b := w.get_boss()
	var turns := 0
	var shots_total := 0
	var guard := 0
	var start := b.pos
	var s0 := w.step_index
	var max_d := 0.0
	while ai.current == "A" and guard < 60 * 6:
		guard += 1
		var before := boss_tels(w).size()
		BT.run(w, 1)
		max_d = maxf(max_d, b.pos.distance_to(start))
		var tels := boss_tels(w)
		if tels.size() > before and tels.size() - before == 6:
			turns += 1
			t.check(tels[tels.size() - 1].time_total >= 0.45, "vạch rẽ ≥ 0,45 s")
			t.eq(ai.flash_parts.size(), 3, "3 đốt cuối nháy")
			var pos6 := ai.shot_pos.duplicate()
			var dir6: Array[Vector2] = ai.shot_dirs.duplicate()
			var lead := 0
			while ai.flash_parts.size() > 0 and lead < 60:
				lead += 1
				var e2 := BT.run(w, 1)
				var sp := BT.of_type(e2, Events.BULLET_SPAWNED, "enemy")
				if not sp.is_empty():
					shots_total += sp.size()
					t.eq(sp.size(), 6, "6 viên mỗi lần rẽ")
					break
			t.check(lead >= World.steps(0.45), "viên ra sau ≥ 0,45 s (%d bước)" % lead)
			# Viên ra đúng chỗ vạch: tìm viên gần vị trí báo.
			var found := 0
			for k in 6:
				for i in w.enemy_bullets.count:
					if w.enemy_bullets.pos[i].distance_to(pos6[k] + dir6[k] * 1.5) < 4.0:
						found += 1
						break
			t.eq(found, 6, "6 viên ra đúng chỗ 3 đốt cuối")
	t.check(turns >= 2, "≥ 2 lần rẽ có bắn (%d)" % turns)
	t.check(max_d > 100.0, "bò xa ≥ 100 px (%.0f)" % max_d)
	var dur := w.step_index - s0
	t.check(dur >= World.steps(3.6) and dur <= World.steps(4.3), "A ≈ 4 s (%.2f s)" % (float(dur) * World.DT))
	return true


func test_ret_a_khong_bo_sat_nguoi_choi(t: Object) -> bool:
	for sd in range(30, 38):
		var w := world_at(10, sd)
		run_until_attack(w, "A")
		var ai := ret_ai(w)
		var p := w.player.pos
		t.check(RetTinhAI._seg_dist(p, ai.leg_from, ai.leg_from + ai.leg_dir * ai.leg_len) >= 27.9 or ai.leg_len < 16.0,
			"đoạn đầu không đi qua sát người chơi (seed %d)" % sd)
	return true


func test_ret_b_chui_dat_nut_vong_troi_26(t: Object) -> bool:
	var w := world_at(10, 5)
	run_until_attack(w, "B")
	var ai := ret_ai(w)
	var b := w.get_boss()
	BT.run(w, 2)
	t.check(ai.submerged and not b.is_targetable(), "chui: không bị ngắm")
	var ring: Telegraph = null
	var steps := 0
	while ring == null and steps < 200:
		BT.run(w, 1)
		steps += 1
		for x in boss_tels(w):
			if x.kind == Telegraph.RING:
				ring = x
	t.check(ring != null, "có vòng đỏ")
	if ring == null:
		return true
	t.check(steps >= World.steps(1.2), "vết nứt chạy ≥ 1,2 s (%d bước)" % steps)
	t.near(ring.radius, 20.0, 0.001, "vòng 20")
	t.check(ring.time_total >= 0.69, "vòng 0,7 s")
	t.check(ring.pos.distance_to(w.player.pos) < 12.0, "vòng dưới chân người chơi (dời khỏi tường ≤ 8 px)")
	w.player.invuln_steps = 0
	var hp := w.player.hp
	var hit := false
	for i in World.steps(0.8):
		for e in BT.of_type(BT.run(w, 1), Events.PLAYER_HIT):
			if str(e.get("attack", "")) == "chui_dat":
				hit = true
	t.check(hit, "đứng yên trong vòng → trúng chui_dat")
	t.near(hp - w.player.hp, 26.0, 0.01, "trồi 26")
	t.check(not ai.submerged and b.is_targetable(), "trồi lên: bị ngắm được")
	return true


func test_ret_b_khong_chon_dich_luc_rong(t: Object) -> bool:
	var w := world_at(10, 6)
	run_until_attack(w, "B")
	var ai := ret_ai(w)
	w.player.long_khi = 100.0
	LongKhi.start_dragon(w, w.player)
	var ended_at := -1
	var ring_at := -1
	for i in 60 * 12:
		w.step(InputFrame.new())
		var dragon := w.player.state == Player.State.DRAGON
		if not dragon and ended_at < 0:
			ended_at = w.step_index
		for x in boss_tels(w):
			if x.kind == Telegraph.RING and ring_at < 0:
				ring_at = w.step_index
				t.check(not dragon, "không vòng đỏ trên con rồng")
		if ring_at >= 0:
			break
	t.check(ended_at >= 0 and ring_at >= 0, "rồng hết rồi mới có vòng")
	t.check(ring_at - ended_at >= World.steps(1.2), "vòng mọc ≥ 1,2 s sau khi đáp (%d bước)" % (ring_at - ended_at))
	t.check(ai.current == "B", "vẫn là đòn B")
	return true


func test_ret_c_phun_doc_5_vien_16(t: Object) -> bool:
	var w := world_at(10, 7)
	run_until_attack(w, "C")
	w.enemy_bullets.clear()
	var tels := boss_tels(w)
	t.eq(tels.size(), 5, "5 vạch báo")
	if tels.is_empty():
		return true
	t.check(tels[0].time_total >= 0.59, "báo ≥ 0,6 s")
	var shots := 0
	var at := 0
	for i in World.steps(0.8):
		var n := BT.of_type(BT.run(w, 1), Events.BULLET_SPAWNED, "enemy").size()
		if n > 0 and at == 0:
			at = i + 1
		shots += n
	t.eq(shots, 5, "quạt 5 viên")
	t.eq(at, World.steps(0.6), "viên ra đúng bước vạch hết")
	var spd := w.enemy_bullets.vel[0].length() if w.enemy_bullets.count > 0 else 0.0
	t.near(spd, w.enemy_bullet_speed(100.0, true), 0.5, "100 px/s (× độ khó)")
	t.near(w.enemy_bullets.damage[0] if w.enemy_bullets.count > 0 else 0.0, 16.0, 0.01, "16")
	return true


func test_ret_ac_mong_d_vet_doc(t: Object) -> bool:
	var w := world_at(10, 8, true)
	run_until_attack(w, "A")
	var ai := ret_ai(w)
	BT.run(w, World.steps(1.0))
	t.check(ai.poison_pts.size() >= 8, "bò 1 s để lại vệt độc (%d chấm)" % ai.poison_pts.size())
	var pt := ai.poison_pts[0]
	w.player.pos = pt
	w.player.invuln_steps = 0
	w.enemy_bullets.clear()
	var hits := 0
	for i in World.steps(1.0):
		for e in BT.of_type(BT.run(w, 1), Events.PLAYER_HIT):
			if str(e.get("attack", "")) == "vet_doc":
				hits += 1
				t.near(float(e["amount"]), 10.0, 0.01, "8 × 1,25 Ác Mộng")
		w.player.pos = pt
		w.enemy_bullets.clear()
	t.check(hits >= 1 and hits <= 2, "trúng vệt độc mỗi ≥ 0,5 s (%d lần / 1 s)" % hits)
	BT.run(w, World.steps(6.0))
	var w2 := world_at(10, 8, false)
	run_until_attack(w2, "A")
	BT.run(w2, World.steps(1.0))
	t.eq(ret_ai(w2).poison_pts.size(), 0, "Thường: không vệt độc")
	return true


func test_ret_tat_dinh(t: Object) -> bool:
	var hs: Array = []
	for k in 2:
		var w := world_at(10, 9, true)
		for i in 60 * 25:
			var a := float(i) * 0.01
			w.step(InputFrame.new(Vector2(cos(a), sin(a * 1.3))))
		hs.append(w.state_hash())
	t.eq(hs[0], hs[1], "cùng seed + nhập → cùng băm")
	return true


# ---------------------------------------------------------------- Mộc Tinh

func test_phong_20_chuong_3_co_moc_tinh(t: Object) -> bool:
	var w := world_at(20)
	var b := w.get_boss()
	t.check(b != null and b.kind == "moc_tinh", "phòng 20 chương 3 là Mộc Tinh")
	if b == null:
		return true
	t.check(not b.sub_boss, "trùm chương")
	t.near(b.hp_max, 4300.0, 0.001, "máu 4.300")
	var ai := moc_ai(w)
	t.check(ai != null, "AI MocTinhAI")
	t.eq(ai.drum_cells.size(), 4, "4 trống trên giá")
	t.near(world_at(20, 1, true).get_boss().hp_max, 6880.0, 0.001, "Ác Mộng ×1,6 = 6.880")
	return true


func test_moc_giap_nua_sat_thuong(t: Object) -> bool:
	var w := world_at(20, 10)
	until_active(w)
	var b := w.get_boss()
	var ai := moc_ai(w)
	t.near(ai.damage_factor(b, w, b.pos), 0.5, 0.0001, "giáp ×0,5")
	var hit := w.damage_enemy_other(b, 1.0, false, "dan", b.pos, 0)
	var raw := w.player.attack_value()
	t.near(float(hit.amount), maxf(1.0, roundf(raw * 0.5)), 1.0, "sát thương thật ×0,5")
	return true


func test_moc_bon_trong_pha_giap_choang(t: Object) -> bool:
	var w := world_at(20, 11)
	until_active(w)
	var b := w.get_boss()
	var ai := moc_ai(w)
	var evs: Array[Dictionary] = []
	for i in 3:
		evs.append_array(hit_drum(w, i))
	t.eq(ai.drums_lit_count(w), 3, "Trống 3/4")
	t.eq(actions(evs, "danh_trong").size(), 3, "3 lần đánh trống")
	t.check(ai.swing_steps > 0, "Long Quân vung dùi")
	t.check(not ai.armour_broken(w), "3/4 chưa phá giáp")
	var e4 := hit_drum(w, 3)
	t.eq(actions(e4, "pha_giap").size(), 1, "đủ 4 → phá giáp")
	t.check(ai.armour_broken(w), "đang phá giáp")
	t.near(ai.damage_factor(b, w, b.pos), 1.5, 0.0001, "×1,5")
	t.check(b.is_stunned(), "Choáng")
	t.eq(b.stun_steps, World.steps(2.0), "Choáng 2 s")
	t.eq(ai.drums_lit_count(w), 0, "4 trống tắt")
	t.check(not ai.drums_ready(w), "đang nghỉ")
	BT.run(w, World.steps(6.0))
	t.check(not ai.armour_broken(w), "hết 6 s giáp lại")
	t.near(ai.damage_factor(b, w, b.pos), 0.5, 0.0001, "giáp lại ×0,5")
	hit_drum(w, 0)
	t.eq(ai.drums_lit_count(w), 0, "chưa đủ 10 s: đánh không sáng")
	BT.run(w, World.steps(4.1))
	hit_drum(w, 0)
	t.eq(ai.drums_lit_count(w), 1, "sau 10 s đánh lại được")
	return true


func test_moc_trong_tat_sau_18_giay(t: Object) -> bool:
	var w := world_at(20, 12)
	until_active(w)
	var ai := moc_ai(w)
	hit_drum(w, 0)
	w.player.pos = Vector2(128, 300)
	BT.run(w, World.steps(17.9))
	t.check(ai.drum_lit(0, w), "còn sáng ở 17,9 s")
	var evs := BT.run(w, World.steps(0.2))
	t.check(not ai.drum_lit(0, w), "tắt sau 18 s")
	t.eq(actions(evs, "trong_tat").size(), 1, "sự kiện trống tắt")
	# Ngoài 18 px không đánh trống.
	w.player.pos = Grid.cell_center(DRUMS[1]) + Vector2(0, -19.5)
	BT.run(w, 1)
	t.eq(ai.drums_lit_count(w), 0, "cách 19,5 px: không đánh")
	return true


func test_moc_hoa_rong_dau_rong_danh_trong(t: Object) -> bool:
	var w := world_at(20, 13)
	until_active(w)
	var ai := moc_ai(w)
	w.player.long_khi = 100.0
	LongKhi.start_dragon(w, w.player)
	var got := 0
	for i in 30:
		w.player.pos = Grid.cell_center(DRUMS[2]) + Vector2(0, -22)
		got += actions(BT.run(w, 1), "danh_trong").size()
	t.check(w.player.state == Player.State.DRAGON, "đang Hóa Rồng")
	t.eq(got, 1, "đầu rồng chạm trống (≤ 26 px) cũng đánh (một lần)")
	t.eq(ai.drums_lit_count(w), 1, "trống sáng")
	return true


func test_moc_chu_ky_ba_pha(t: Object) -> bool:
	var w := world_at(20, 14)
	t.eq(sequence(w, 6), ["A", "B", "C", "A", "B", "C"], "pha 1 A → B → C")
	until_active(w)
	to_phase(w, 2)
	t.eq(sequence(w, 5), ["A", "D", "B2", "C", "D"], "pha 2 A → D → B' → C → D")
	until_active(w)
	to_phase(w, 3)
	t.eq(sequence(w, 4), ["A3", "B", "A3", "B"], "pha 3 A → B")
	var w2 := world_at(20, 14, true)
	to_phase(w2, 3)
	t.eq(sequence(w2, 6), ["A3", "B", "E", "A3", "B", "E"], "Ác Mộng pha 3 A → B → E")
	return true


func test_moc_a_re_troi_3_vach_24(t: Object) -> bool:
	var w := world_at(20, 15)
	run_until_attack(w, "A")
	var tels := boss_tels(w)
	t.eq(tels.size(), 3, "3 vạch")
	if tels.size() < 3:
		return true
	for x in tels:
		t.near(x.width, 12.0, 0.001, "rộng 12")
		t.check(x.time_total >= 0.79, "0,8 s")
	var through := 0
	for x in tels:
		through += 1 if x.contains(w.player.pos) else 0
	t.eq(through, 1, "một vạch qua người chơi")
	w.player.invuln_steps = 0
	var hp := w.player.hp
	BT.run(w, World.steps(0.85))
	t.near(hp - w.player.hp, 24.0, 0.01, "đứng yên trúng 24 một lần")
	# Bước ra 12 px khỏi vạch thì không trúng.
	var w2 := world_at(20, 15)
	run_until_attack(w2, "A")
	var t2 := boss_tels(w2)
	var mine: Telegraph = t2[0]
	for x in t2:
		if x.contains(w2.player.pos):
			mine = x
	var off := mine.dir.orthogonal() * 16.0
	if not (room_ok(w2.player.pos + off)):
		off = -off
	w2.player.pos += off
	w2.player.invuln_steps = 0
	var hp2 := w2.player.hp
	BT.run(w2, World.steps(0.85))
	t.near(hp2, w2.player.hp, 0.01, "ra khỏi vạch 16 px: không trúng")
	return true


func test_moc_b_mua_la_xoan_tran_60(t: Object) -> bool:
	var w := world_at(20, 16)
	run_until_attack(w, "B")
	var ai := moc_ai(w)
	t.check(ai.canopy_shake, "tán lá rung")
	var first := -1
	var total := 0
	for i in World.steps(4.8):
		var n := BT.of_type(BT.run(w, 1), Events.BULLET_SPAWNED, "enemy").size()
		if n > 0 and first < 0:
			first = i + 1
		total += n
		t.check(w.enemy_bullets.count <= 60, "≤ 60 viên")
	t.eq(first, World.steps(0.6), "viên đầu sau 0,6 s tán rung")
	t.check(total >= 36 and total <= 44, "2 nhánh × 4 s / 0,2 s ≈ 40 viên (%d)" % total)
	return true


func test_moc_c_moc_mam_go(t: Object) -> bool:
	var w := world_at(20, 17)
	var has := w.rules.enemies.has("mam_go")
	run_until_attack(w, "C")
	var n := 0
	for e in w.enemies:
		if e.alive and e.minion and e.kind == "mam_go":
			n += 1
			t.check(e.pos.distance_to(w.player.pos) >= 47.9, "Mầm Gỗ cách người chơi ≥ 48")
	t.eq(n, 2 if has else 0, "mọc 2 Mầm Gỗ (có dữ liệu quái: %s)" % str(has))
	return true


func test_moc_d_canh_quet_dai_24_nua_phong(t: Object) -> bool:
	var w := world_at(20, 18)
	to_phase(w, 2)
	settle(w)
	run_until_attack(w, "D")
	var tels := boss_tels(w)
	t.eq(tels.size(), 1, "1 dải")
	if tels.is_empty():
		return true
	var x := tels[0]
	t.eq(x.kind, Telegraph.BAND, "dải chữ nhật")
	t.near(x.width, 24.0, 0.001, "cao 24")
	t.check(x.time_total >= 0.69, "0,7 s")
	t.near(x.length, 120.0, 0.01, "nửa phòng (112) + lấn giữa 8")
	t.check(x.contains(w.player.pos), "ở hàng người chơi")
	w.player.invuln_steps = 0
	var hp := w.player.hp
	BT.run(w, World.steps(0.75))
	t.near(hp - w.player.hp, 28.0, 0.01, "cành quét 28")
	return true


func test_moc_pha_3_nho_goc_duoi_vet_re(t: Object) -> bool:
	var w := world_at(20, 19)
	var b := w.get_boss()
	var ai := moc_ai(w)
	var start := b.pos
	until_active(w)
	w.damage_enemy(b, b.hp_max, false, "dan", b.pos, 0)
	until_active(w)
	w.damage_enemy(b, b.hp_max, false, "dan", b.pos, 0)
	t.eq(b.phase, 3, "pha 3")
	t.check(ai.uprooting > 0, "nhổ gốc")
	BT.run(w, World.steps(1.0))
	t.check(b.pos.distance_to(start) < 0.5, "đang nhổ gốc: đứng yên")
	BT.run(w, World.steps(0.7))
	t.check(ai.chasing, "hết 1,5 s: đuổi")
	t.near(b.chain.contact[0], 30.0, 0.01, "chạm thân 30")
	w.player.pos = Vector2(128, 380)
	var p0 := b.pos
	BT.run(w, World.steps(4.0))
	var spd := b.pos.distance_to(p0) / 4.0
	t.check(spd > 18.0 and spd <= 28.5, "đuổi ≈ 28 px/s (%.1f)" % spd)
	t.check(ai.root_cells.size() >= 3, "để lại vệt rễ (%d ô)" % ai.root_cells.size())
	for c: Vector2i in ai.root_cells:
		t.eq(w.grid.tile(c), Grid.SPIKE, "ô vệt rễ là gai")
		t.check(not ai.drum_ban.has(c), "vệt rễ không phủ ô kề trống")
	var c0: Vector2i = ai.root_cells[0]
	BT.run(w, World.steps(4.2))
	t.eq(w.grid.tile(c0), Grid.FLOOR, "4 s sau gai rút về sàn")
	return true


func test_moc_pha_3_ve_re_khong_phu_o_ke_trong(t: Object) -> bool:
	for sd in range(40, 44):
		var w := world_at(20, sd)
		to_phase(w, 3)
		settle(w)
		var ai := moc_ai(w)
		for i in 60 * 20:
			var dc := DRUMS[(i / 240) % 4]
			w.player.pos = Grid.cell_center(dc) + Vector2(0, 24 if dc.y == 12 else -24)
			w.player.invuln_steps = 30
			w.step(InputFrame.new())
			for c: Vector2i in ai.root_cells:
				if ai.drum_ban.has(c):
					t.check(false, "seed %d: vệt rễ ở ô kề trống %s" % [sd, str(c)])
					return true
	return true


func test_moc_pha_3_trong_choang_3_giay(t: Object) -> bool:
	var w := world_at(20, 20)
	to_phase(w, 3)
	settle(w)
	var b := w.get_boss()
	var ai := moc_ai(w)
	for i in 4:
		hit_drum(w, i)
	t.check(ai.armour_broken(w), "pha 3 vẫn phá giáp")
	t.eq(b.stun_steps, World.steps(3.0) - 0, "Choáng 3 s")
	return true


func test_moc_ac_mong_e_troi_chan(t: Object) -> bool:
	var w := world_at(20, 21, true)
	to_phase(w, 3)
	settle(w)
	run_until_attack(w, "E")
	w.get_boss().pos = Vector2(128, 60)
	w.player.pos = Vector2(128, 380)
	w.enemy_bullets.clear()
	for x in boss_tels(w):
		x.pos = w.player.pos
	var tels := boss_tels(w)
	t.eq(tels.size(), 1, "vòng xanh dưới chân")
	if tels.is_empty():
		return true
	t.near(tels[0].radius, 12.0, 0.001, "bán kính 12")
	t.check(tels[0].time_total >= 0.59, "0,6 s")
	w.player.invuln_steps = 0
	var hp := w.player.hp
	var evs := BT.run(w, World.steps(0.65))
	t.eq(actions(evs, "troi_chan").size(), 1, "đứng yên → Trói")
	t.check(w.props.player_root > 0, "người chơi bị Trói")
	t.near(hp, w.player.hp, 0.01, "Trói không mất máu (chưa tính đòn khác)")
	BT.run(w, World.steps(0.7))
	t.eq(w.props.player_root, 0, "hết 0,6 s thì đi lại được")
	return true


func test_moc_khong_ra_don_luc_rong_va_sau_dap(t: Object) -> bool:
	for room: int in [20, 10]:
		var w := world_at(room, 22)
		run_until_attack(w, "B" if room == 20 else "C")
		var ai: BossBase = w.get_boss().ai[0]
		while ai.current != "":
			w.step(InputFrame.new())
		w.player.long_khi = 100.0
		LongKhi.start_dragon(w, w.player)
		var began_while := false
		var ended_at := -1
		var first_after := -1
		for i in 60 * 10:
			var prev := ai.current
			w.step(InputFrame.new())
			var dragon := w.player.state == Player.State.DRAGON
			if not dragon and ended_at < 0:
				ended_at = w.step_index
			if prev == "" and ai.current != "":
				if dragon:
					began_while = true
				elif ended_at >= 0 and first_after < 0:
					first_after = w.step_index - ended_at
					break
		t.check(not began_while, "phòng %d: không ra đòn mới lúc người chơi là rồng" % room)
		t.check(first_after >= World.steps(1.2), "phòng %d: đòn đầu sau khi đáp ≥ 1,2 s (%d bước)" % [room, first_after])
	return true


func test_moc_bot_goal_ve_trong(t: Object) -> bool:
	var w := world_at(20, 23)
	until_active(w)
	var b := w.get_boss()
	var ai := moc_ai(w)
	var g := ai.bot_goal(b, w)
	t.check(g.is_finite(), "còn giáp: gợi ý đi đánh trống")
	var near := INF
	for c in DRUMS:
		near = minf(near, g.distance_to(Grid.cell_center(c)))
	t.check(near <= 18.0, "gợi ý trong tầm đánh trống (%.1f px)" % near)
	t.check(not w.grid.circle_blocked(g, 5.0, false), "chỗ gợi ý đứng được")
	for i in 4:
		hit_drum(w, i)
	t.check(not ai.bot_goal(b, w).is_finite(), "phá giáp: không gợi ý (đứng đánh)")
	return true


func test_moc_chet_bo_chay_tra_gai(t: Object) -> bool:
	var w := world_at(20, 24)
	to_phase(w, 3)
	settle(w)
	var ai := moc_ai(w)
	w.player.pos = Vector2(128, 380)
	BT.run(w, World.steps(3.0))
	t.check(ai.root_cells.size() > 0, "có vệt rễ")
	var cells := ai.root_cells.duplicate()
	var b := w.get_boss()
	var evs: Array[Dictionary] = []
	until_active(w)
	var g := 0
	while b.alive and g < 20:
		g += 1
		w.damage_enemy(b, b.hp_max, false, "dan", b.pos, 0)
		evs.append_array(w.take_events())
	t.check(not b.alive, "hạ được")
	t.eq(actions(evs, "bo_chay").size(), 1, "bỏ chạy về tây nam")
	for c: Vector2i in cells:
		t.eq(w.grid.tile(c), Grid.FLOOR, "gai trả về sàn")
	return true


func test_luat_bao_truoc_luc_chay_c3(t: Object) -> bool:
	for room: int in [10, 20]:
		for nm: bool in [false, true]:
			var w := world_at(room, 25, nm)
			var b := w.get_boss()
			var seen := {}
			for i in 60 * 70:
				if room == 20 and (i == 60 * 25 or i == 60 * 45):
					w.damage_enemy(b, b.hp_max * 0.35, false, "dan", b.pos, 0)
				var a := float(i) * 0.008
				var before: Array[Telegraph] = boss_tels(w)
				var evs := w.step(InputFrame.new(Vector2(cos(a), sin(a * 1.6)) * (1.0 if (i / 120) % 2 == 0 else 0.0)))
				for x in boss_tels(w):
					if not seen.has(x.uid):
						seen[x.uid] = true
						t.check(not x.soft, "không mờ")
						t.check(x.time_total >= 0.45, "báo ≥ 0,45 s (%.3f)" % x.time_total)
				for e in BT.of_type(evs, Events.PLAYER_HIT):
					if str(e["source"]) in ["chui_dat", "re_troi", "canh_quet"]:
						var ok := false
						for x in before:
							if x.time_left <= World.DT * 1.01:
								ok = true
						t.check(ok, "phòng %d: %s trúng mà không có báo trước vừa hết giờ" % [room, str(e["source"])])
				if not b.alive:
					break
			t.check(seen.size() >= 5, "phòng %d: thấy %d báo trước" % [room, seen.size()])
			t.check(w.enemy_bullets.count <= 60, "trần đạn 60")
	return true


func test_moc_tat_dinh_va_tai_lai(t: Object) -> bool:
	var hs: Array = []
	for k in 2:
		var w := world_at(20, 26, true)
		for i in 60 * 40:
			if i == 60 * 8 or i == 60 * 20:
				w.damage_enemy(w.get_boss(), 1600.0, false, "dan", w.get_boss().pos, 0)
			var a := float(i) * 0.01
			w.step(InputFrame.new(Vector2(cos(a), sin(a * 1.3))))
		hs.append(w.state_hash())
	t.eq(hs[0], hs[1], "cùng seed + nhập → cùng băm")
	var w2 := world_at(20, 27)
	var snap := w2.room_snapshot.duplicate(true)
	for i in 60 * 20:
		w2.step(InputFrame.new(Vector2(sin(i * 0.01), 0.3)))
	var r := World.new()
	r.restore(str_to_var(var_to_str(snap)), rules_c3())
	r.take_events()
	BT.pacify(r)
	r.player.hp_max = 1000000
	r.player.hp = 1000000
	for i in 60 * 20:
		r.step(InputFrame.new(Vector2(sin(i * 0.01), 0.3)))
	t.eq(r.state_hash(), w2.state_hash(), "tải lại đầu phòng trùm → cùng băm")
	return true


## Tên đòn `don.<ten>` (vi + en), tên trùm `quai.<id>.ten`, mẹo riêng (meo.json › trum.<id>.don.<ten>) cho mọi đòn có sát thương + "cham",
## gợi ý HUD `goi_y_trum.<id>` (05 §4.8, §7.3) — như test_bi_ha cho chương 1–2, số đòn rút từ dữ liệu trùm.
func test_ten_don_meo_goi_y_c3(t: Object) -> bool:
	var BH := load("res://tests/test_bi_ha.gd")
	var keys: Dictionary = BH._csv_keys()
	var meo: Dictionary = BH._json(BH.TIPS)
	var old := TranslationServer.get_locale()
	for boss: String in ["ret_tinh", "moc_tinh"]:
		t.check(keys.has("quai.%s.ten" % boss), "quai.%s.ten" % boss)
		var atks: Dictionary = BH._boss_attacks(boss)
		var tk: Dictionary = (meo.get("trum", {}) as Dictionary).get(boss, {})
		for atk: String in atks:
			t.check(keys.has("don." + atk), "don.%s (vi + en)" % atk)
			if not bool(atks[atk]):
				continue
			var row: Dictionary = (tk.get("don", {}) as Dictionary).get(atk, {})
			t.check(not (row.get("vi", []) as Array).is_empty() and not (row.get("en", []) as Array).is_empty(), "mẹo trum.%s.don.%s" % [boss, atk])
			TranslationServer.set_locale("vi")
			var tip := RunOverlay.tip_for({"source": "dan", "owner_kind": boss, "attack": atk}, 0)
			t.check(not row.is_empty() and (row["vi"] as Array).has(tip), "%s/%s → mẹo riêng (%s)" % [boss, atk, tip])
			t.check(RunOverlay.killer_text({"source": atk, "owner_kind": boss, "attack": atk}).find(atk) < 0, "%s/%s: không in id thô" % [boss, atk])
		t.check(Hud.boss_hint_id(boss, "mo_dau") != "", "gợi ý HUD khi %s hiện" % boss)
	t.eq(Hud.boss_hint_id("moc_tinh", "pha_3"), "trum_moc_tinh_pha_3", "Mộc Tinh pha 3")
	TranslationServer.set_locale(old)
	return true


## HUD: "Trống n/4" và "Phá giáp N s" (03 §5.3).
func test_hud_bo_dem_trong(t: Object) -> bool:
	var w := world_at(20, 28)
	until_active(w)
	var b := w.get_boss()
	var old := TranslationServer.get_locale()
	TranslationServer.set_locale("vi")
	t.eq(Hud.boss_drum_text(b, w), "Trống 0/4", "đầu trận")
	hit_drum(w, 0)
	hit_drum(w, 1)
	t.eq(Hud.boss_drum_text(b, w), "Trống 2/4", "2 trống")
	hit_drum(w, 2)
	hit_drum(w, 3)
	t.eq(Hud.boss_drum_text(b, w), "Phá giáp 6 s", "phá giáp")
	t.check(Hud.boss_armour_broken(b, w), "đang phá giáp")
	var w2 := world_at(10, 28)
	until_active(w2)
	t.eq(Hud.boss_drum_text(w2.get_boss(), w2), "", "trùm khác: không bộ đếm")
	TranslationServer.set_locale(old)
	return true
