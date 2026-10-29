extends RefCounted
## Test trùm chương 1 — Ngư Tinh (luồng B; docs/03 §3.3, §6; 02 §5.1 luật đọc được; 02 §11 V miệng ×3 / choáng ×2) + quái phòng 11–20
## (phòng 12–19 hai đợt, phòng 19 tinh anh) + việc tồn M1 phần B (Thuồng Luồng không thả `boi_vong` vào chỗ vừa đáp).

const BT := preload("res://tests/test_ai_ban_thang.gd")
const TT := preload("res://tests/test_trum.gd")


# ---------------------------------------------------------------- tiện ích

## Lượt vào thẳng phòng 20 (trùm). Người chơi không bắn, máu rất lớn (đo được sát thương); `invincible` → bất tử.
static func boss_world(seed_v: int = 1, nightmare: bool = false, invincible: bool = false) -> World:
	var st := RunState.new()
	st.seed_value = seed_v
	st.difficulty = "ac_mong" if nightmare else "thuong"
	st.debug = {"phong_dau": 20}
	if invincible:
		st.debug["bat_tu"] = true
	var w := World.new()
	w.start(st.to_header())
	w.take_events()
	BT.pacify(w)
	w.player.hp_max = 1000000
	w.player.hp = 1000000
	return w


static func boss_ai(w: World) -> NguTinhAI:
	var b := w.get_boss()
	return b.ai[0] as NguTinhAI if b != null and not b.ai.is_empty() else null


## Chạy tới khi trùm hiện xong và có thể nhận đòn.
static func until_active(w: World, limit: int = 600) -> void:
	var b := w.get_boss()
	var n := 0
	while n < limit and (not b.is_active() or b.invuln_steps > 0):
		w.step(InputFrame.new())
		n += 1


## Đưa trùm sang pha `ph` (2 hoặc 3) bằng đòn thẳng qua ngưỡng, chạy hết bất tử chuyển pha.
static func to_phase(w: World, ph: int) -> void:
	var b := w.get_boss()
	while b.phase < ph:
		until_active(w)
		var th := b.phase_thresholds[b.phase - 1] * b.hp_max
		w.damage_enemy(b, b.hp - th + 1.0, false, "dan", b.pos, 0)
	until_active(w)


## Chạy tới bước đòn `id` vừa bắt đầu; trả sự kiện bước đó (rỗng nếu quá `limit`).
static func run_until_attack(w: World, id: String, limit: int = 60 * 60) -> Array[Dictionary]:
	var ai := boss_ai(w)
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


func _sequence(w: World, n_attacks: int, limit: int = 60 * 160) -> Array:
	var ai := boss_ai(w)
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


# ---------------------------------------------------------------- dữ liệu

func test_du_lieu_ngu_tinh(t: Object) -> bool:
	var row := RulesData.get_default().boss("ngu_tinh")
	t.check(not row.is_empty(), "có assets/data/trum/ngu_tinh.json")
	t.eq(int(row.get("mau", 0)), 7500, "máu 7.500 (03 §6)")
	t.eq(row.get("nguong_pha"), [0.66, 0.33], "đổi pha ở 66% / 33%")
	t.eq(int(row.get("dan_toi_da", 0)), 30, "trần đạn 30 (03 §6)")
	var manh: Array = row.get("manh", [])
	t.eq(manh.size(), 12, "đầu + 10 đốt + đuôi")
	t.eq(manh[0]["loai"], "chinh", "đầu là mảnh chính")
	t.eq(manh[0]["hinh"], [48.0, 40.0], "đầu 48 × 40")
	t.eq(int(manh[0]["cham"]), 14, "đầu chạm 14 (03 §6, khi nằm trên bờ)")
	for i in range(1, 11):
		t.eq(manh[i]["loai"], "dot", "mảnh %d là đốt" % i)
		t.eq(manh[i]["hinh"], [24.0, 24.0], "đốt 24 × 24")
		t.eq(int(manh[i]["cham"]), 10, "đốt chạm 10")
		t.near(float(manh[i]["he_so_nhan"]), 0.5, 0.0001, "đốt ×0,5")
	t.eq(manh[11]["loai"], "duoi", "mảnh cuối là đuôi")
	t.eq(manh[11]["hinh"], [32.0, 24.0], "đuôi 32 × 24")
	t.eq(int(manh[11]["cham"]), 10, "đuôi chạm 10")
	t.eq(row.get("chu_ky_pha"), [["A", "B", "A", "C"], ["A", "D", "B", "E", "C"], ["A2", "C2", "B", "C2"]],
		"chu kỳ 3 pha (03 §3.3; pha 3 'B → F' = B kèm vòng F lúc trồi)")
	t.eq(int(manh[0]["hb"]), 22, "hb đầu 22 (tờ D)")
	var d: Dictionary = row["don"]
	t.eq([int(d["A"]["so_loat"]), int(d["A"]["so_vien"]), int(d["A"]["goc_quat"]), int(d["A"]["toc_dan"]), int(d["A"]["st"])], [3, 5, 60, 110, 12],
		"A: 3 loạt × 5 viên quạt 60°, 110 px/s, 12")
	t.near(float(d["A"]["cach_loat"]), 0.4, 0.0001, "A: loạt cách 0,4 s")
	t.near(float(d["A"]["bao_truoc"]), 0.6, 0.0001, "A: miệng hé sáng 0,6 s")
	t.eq(int(d["A2"]["so_vien"]), 7, "A': 7 viên")
	t.near(float(d["A2"]["cach_loat"]), 0.3, 0.0001, "A': cách 0,3 s")
	t.eq([int(d["B"]["st"]), int(d["B"]["ban_kinh"]), int(d["B"]["toc_bong"])], [25, 28, 80], "B: 25, vòng 28 px, bóng 80 px/s")
	t.near(float(d["B"]["lan"]), 0.4, 0.0001, "B: lặn 0,4 s")
	t.near(float(d["B"]["bong"]), 1.4, 0.0001, "B: bóng đuổi 1,4 s")
	t.near(float(d["B"]["bao_truoc"]), 0.8, 0.0001, "B: vòng đỏ 0,8 s")
	t.near(float(d["B"]["nam_bo"]), 2.0, 0.0001, "B: nằm trên bờ 2 s")
	t.eq([int(d["C"]["st"]), int(d["C"]["hut"]), int(d["C2"]["hut"])], [30, 30, 40], "C: chạm miệng 30, hút 30 (C' 40)")
	t.near(float(d["C"]["ha"]), 2.5, 0.0001, "C: há 2,5 s")
	t.near(float(d["C2"]["ha"]), 3.0, 0.0001, "C': há 3,0 s")
	t.near(float(d["C"]["bao_truoc"]), 0.8, 0.0001, "C: gầm 0,8 s")
	t.eq([int(d["D"]["st"]), int(d["D"]["toc_song"]), int(d["D"]["rong_khe"])], [20, 120, 32], "D: 20, 120 px/s, khe 32 px")
	t.near(float(d["D"]["bao_truoc"]), 1.0, 0.0001, "D: báo 1,0 s")
	t.eq([int(d["E"]["so_con"]), int(d["E"]["toi_da_song"]), str(d["E"]["quai"])], [2, 4, "ca_kiem"], "E: 2 Cá Kiếm, tối đa 4")
	t.eq([int(d["F"]["so_vien"]), int(d["F"]["toc_dan"]), int(d["F"]["st"])], [16, 90, 12], "F: vòng 16 viên 90 px/s, 12")
	t.eq([str(d["F"]["gan_vao"]), d["F"]["pha"]], ["B", [3.0]], "F gắn vào lúc B trồi, pha 3 (03 §3.3 'Mỗi lần trồi (B)')")
	var am: Dictionary = row["ac_mong_them"]
	t.eq(am["gan_vao"], {"G": {"don_goc": "B", "pha": [3.0]}}, "Ác Mộng G gắn vào B ở pha 3")
	var g: Dictionary = am["don"]["G"]
	t.eq([int(g["st"]), int(g["toc_dan"])], [12, 70], "G: 12, 70 px/s")
	t.near(float(g["bao_truoc"]), 0.5, 0.0001, "G: nháy 0,5 s")
	var sn: Dictionary = row["sat_nung"]
	t.eq([int(sn["st"]), int(sn["toc"]), int(sn["ban_kinh_nhat"])], [240, 200, 10], "sắt nung 240, 200 px/s, nhặt 10 px")
	t.near(float(sn["hoi_lo"]), 6.0, 0.0001, "lò hồi 6 s")
	t.near(float(sn["choang"]), 4.0, 0.0001, "choáng 4 s")
	return true


# ---------------------------------------------------------------- vào trận

func test_phong_20_co_ngu_tinh(t: Object) -> bool:
	var w := boss_world()
	t.eq(w.room.room_type, "trum", "phòng 20 là trùm")
	t.check(not w.room.placeholder, "hết chạy tạm")
	var b := w.get_boss()
	t.check(b != null and b.kind == "ngu_tinh", "trùm Ngư Tinh")
	if b == null:
		return true
	t.check(not b.sub_boss, "không phải trùm phụ")
	t.eq(b.hp, 7500.0, "máu 7.500 (không nhân phòng)")
	t.eq(b.chain.size(), 12, "12 mảnh")
	for i in b.chain.size():
		t.eq(w.grid.tile(Grid.cell_of(b.chain.pos[i])), Grid.DEEP, "mảnh %d nằm trong biển lúc vào trận" % i)
	t.eq(b.chain.contact[0], 0.0, "đầu ở biển không gây chạm (03 §6: chỉ khi nằm trên bờ)")
	var nm := boss_world(1, true)
	t.eq(nm.get_boss().hp, 12000.0, "Ác Mộng ×1,6 = 12.000")
	return true


func test_chu_ky_ba_pha(t: Object) -> bool:
	t.eq(_sequence(boss_world(3, false, true), 8), ["A", "B", "A", "C", "A", "B", "A", "C"], "pha 1: A → B → A → C")
	var w := boss_world(3, false, true)
	to_phase(w, 2)
	t.eq(_sequence(w, 10), ["A", "D", "B", "E", "C", "A", "D", "B", "E", "C"], "pha 2: A → D → B → E → C")
	w = boss_world(3, false, true)
	to_phase(w, 3)
	t.eq(_sequence(w, 8), ["A2", "C2", "B", "C2", "A2", "C2", "B", "C2"], "pha 3: A' → C' → B(+F) → C'")
	var nm := boss_world(3, true, true)
	t.eq(_sequence(nm, 4), ["A", "B", "A", "C"], "Ác Mộng: chu kỳ không đổi")
	return true


# ---------------------------------------------------------------- luật đọc được lúc chạy

## Ba pha × Thường / Ác Mộng, người chơi chạy vòng: báo trước của trùm không mờ, ≥ 0,45 s; mọi lần trúng đòn > 15 (trồi B, sóng D) có báo
## trước của trùm ≥ 0,6 s hết giờ đúng bước đó; chạm miệng (30) chỉ lúc há, sau vòng gầm ≥ 0,6 s; tốc đạn ≤ 140 (Ác Mộng ≤ 160); trần 30 viên.
func test_luat_bao_truoc_luc_chay(t: Object) -> bool:
	for nightmare: bool in [false, true]:
		for ph: int in [1, 2, 3]:
			var w := boss_world(21 + ph, nightmare)
			var b := w.get_boss()
			var ai := boss_ai(w)
			to_phase(w, ph)
			var seen := {}
			var big_hits := 0
			var gape_seen := false
			var cap := 160.0 if nightmare else 140.0
			for i in 60 * 50:
				var a := float(i) * 0.009
				var before := boss_tels(w)
				var evs := w.step(InputFrame.new(Vector2(cos(a), sin(a * 1.7)) * (1.0 if (i / 100) % 3 != 2 else 0.0)))
				for x in boss_tels(w):
					if not seen.has(x.uid):
						seen[x.uid] = true
						t.check(not x.soft, "báo trước của trùm không mờ")
						t.check(x.time_total >= 0.45, "báo trước ≥ 0,45 s (%.3f)" % x.time_total)
				if ai.stage == NguTinhAI.Stage.GAM:
					gape_seen = true
				for e in BT.of_type(evs, Events.PLAYER_HIT):
					var atk := str(e.get("attack", ""))
					if atk == "truon_bo" or atk == "song_quet":
						big_hits += 1
						var ok := false
						for x in before:
							if x.time_left <= World.DT * 1.01 and x.time_total >= 0.6:
								ok = true
						t.check(ok, "%s trúng mà không có báo trước ≥ 0,6 s vừa hết giờ (pha %d, Ác Mộng %s)" % [atk, ph, str(nightmare)])
					elif atk == "ha_mieng":
						t.check(ai.biting and gape_seen, "chạm miệng chỉ lúc há, sau vòng gầm (pha %d)" % ph)
				t.check(w.enemy_bullets.count <= 30, "trần đạn chương 1")
				for k in w.enemy_bullets.count:
					if w.enemy_bullets.owner[k] == b.uid and w.enemy_bullets.vel[k].length() > cap + 0.01:
						t.check(false, "tốc đạn trùm ≤ %.0f" % cap)
			t.check(seen.size() >= 4, "đã thấy %d báo trước (pha %d)" % [seen.size(), ph])
			if big_hits == 0:
				print("    test_luat_bao_truoc_luc_chay: không trúng đòn > 15 lần nào (pha %d, Ác Mộng %s)" % [ph, str(nightmare)])
	return true


# ---------------------------------------------------------------- từng đòn

func test_don_a_phun_nuoc(t: Object) -> bool:
	for ph: int in [1, 3]:
		var w := boss_world(5, false, true)
		to_phase(w, ph)
		var id := "A" if ph == 1 else "A2"
		w.player.pos = Vector2(128, 330)
		t.check(not run_until_attack(w, id).is_empty(), "tới đòn %s" % id)
		var ai := boss_ai(w)
		t.eq(ai.mouth, 1, "miệng hé sáng lúc báo trước")
		var b := w.get_boss()
		var lines := boss_tels(w)
		var per0 := 5 if ph == 1 else 7
		t.eq(lines.size(), per0, "%s: %d vạch đỏ theo đường các tia" % [id, per0])
		var dirs: Array[Vector2] = []
		for x in lines:
			t.eq(x.kind, Telegraph.LINE, "vạch")
			t.check(x.time_total >= 0.45, "vạch ≥ 0,45 s")
			dirs.append(x.dir)
		var evs := BT.run(w, 36 + 60 * 2)
		var shots := BT.of_type(evs, Events.BULLET_SPAWNED, "enemy")
		var per := 5 if ph == 1 else 7
		t.eq(shots.size(), 3 * per, "%s: 3 loạt × %d viên" % [id, per])
		var steps: Array = []
		for e in shots:
			if not steps.has(int(e["step"])):
				steps.append(int(e["step"]))
		t.eq(steps.size(), 3, "3 loạt")
		if steps.size() == 3:
			t.eq(int(steps[1]) - int(steps[0]), 24 if ph == 1 else 18, "loạt cách %.1f s" % (0.4 if ph == 1 else 0.3))
		for i in w.enemy_bullets.count:
			if w.enemy_bullets.owner[i] == b.uid:
				t.near(w.enemy_bullets.vel[i].length(), 110.0, 0.01, "110 px/s")
				t.near(w.enemy_bullets.damage[i], 12.0, 0.0001, "12")
				t.eq(w.attack_ids[w.enemy_bullets.tag[i]], "phun_nuoc", "id đòn")
				var along := false
				for dv in dirs:
					if w.enemy_bullets.vel[i].normalized().dot(dv) > 0.9999:
						along = true
				t.check(along, "cả 3 loạt bay đúng theo vạch đã báo")
	return true


func test_don_b_truon_len_bo(t: Object) -> bool:
	var w := boss_world(6)
	w.player.pos = Vector2(128, 230)
	t.check(not run_until_attack(w, "B").is_empty(), "tới đòn B")
	var b := w.get_boss()
	var ai := boss_ai(w)
	t.check(not b.is_targetable(), "lặn: không bị ngắm")
	t.check(not b.chain.any_enabled(), "lặn: mọi mảnh tắt")
	var ring: Telegraph = null
	var ring_step := -1
	var hit := false
	for i in 60 * 4:
		var s := w.step_index
		var evs := w.step(InputFrame.new())
		if ring == null:
			for x in boss_tels(w):
				if x.kind == Telegraph.RING:
					ring = x
					ring_step = s
		for e in BT.of_type(evs, Events.PLAYER_HIT):
			if str(e["attack"]) == "truon_bo":
				hit = true
				t.eq(s - ring_step, 48, "trồi đúng lúc vòng đỏ 0,8 s hết")
		if ai.stage == NguTinhAI.Stage.NAM:
			break
	t.check(ring != null, "có vòng đỏ")
	if ring != null:
		t.near(ring.radius, 28.0, 0.001, "vòng 28 px")
		t.check(ring.time_total >= 0.6, "báo trước ≥ 0,6 s (trùm chương, 25 > 15)")
		t.check(ring.pos.distance_to(Vector2(128, 230)) <= 28.0 + 4.0, "bóng đuổi tới chỗ người chơi đứng yên (cách %.1f)" % ring.pos.distance_to(Vector2(128, 230)))
	t.check(hit, "đứng yên trong vòng → trúng 25")
	t.eq(ai.stage, NguTinhAI.Stage.NAM, "đầu nằm trên bờ")
	t.check(ai.on_shore and b.is_targetable(), "nằm bờ: bị ngắm được")
	t.check(w.grid.tile(Grid.cell_of(b.pos)) != Grid.DEEP, "đầu ở trên bờ")
	BT.run(w, 1)
	t.eq(b.chain.contact[0], 0.0, "đầu vừa trồi trên người chơi: ân hạn không chạm")
	w.player.pos = Vector2(40, 380)
	BT.run(w, 2)
	t.check(b.chain.contact[0] > 13.9, "ra khỏi vùng chạm → đầu chạm lại 14 (03 §6)")
	var steps_on := 0
	while ai.stage == NguTinhAI.Stage.NAM and steps_on < 400:
		BT.run(w, 1)
		steps_on += 1
	t.near(float(steps_on), 120.0 - 2.0, 3.0, "nằm bờ 2 s")
	var back := 0
	while ai.current == "B" and back < 400:
		BT.run(w, 1)
		back += 1
	t.check(ai.home and not ai.submerged, "về biển")
	BT.run(w, 1)
	for i in b.chain.size():
		t.eq(w.grid.tile(Grid.cell_of(b.chain.pos[i])), Grid.DEEP, "về biển: mảnh %d trong nước" % i)
	return true


func test_don_b_khong_phuc_kich_rong(t: Object) -> bool:
	var w := boss_world(8)
	w.player.pos = Vector2(128, 300)
	t.check(not run_until_attack(w, "B").is_empty(), "tới đòn B")
	w.player.long_khi = 100.0
	LongKhi.start_dragon(w, w.player)
	var ai := boss_ai(w)
	var ring_while_dragon := false
	for i in 60 * 3:
		w.step(InputFrame.new())
		if w.player.state == Player.State.DRAGON:
			for x in boss_tels(w):
				if x.kind == Telegraph.RING:
					ring_while_dragon = true
	t.check(not ring_while_dragon, "không mọc vòng đỏ dưới con rồng")
	t.check(ai.stage == NguTinhAI.Stage.BONG or ai.stage == NguTinhAI.Stage.VONG or ai.stage == NguTinhAI.Stage.NAM, "đòn B vẫn tiếp tục sau rồng")
	return true


func test_don_c_ha_mieng_hut(t: Object) -> bool:
	var w := boss_world(9)
	w.player.pos = Vector2(128, 250)
	t.check(not run_until_attack(w, "C").is_empty(), "tới đòn C")
	var b := w.get_boss()
	var ai := boss_ai(w)
	var guard := 0
	while ai.stage != NguTinhAI.Stage.GAM and guard < 120:
		BT.run(w, 1)
		guard += 1
	t.eq(ai.stage, NguTinhAI.Stage.GAM, "gầm trước khi há")
	var rings := boss_tels(w)
	t.eq(rings.size(), 1, "một vòng đỏ quanh đầu")
	if not rings.is_empty():
		t.check(rings[0].time_total >= 0.6, "báo trước há miệng ≥ 0,6 s (30 > 15)")
	t.check(not b.weak_open, "chưa há: điểm yếu đóng")
	BT.run(w, 49)
	t.eq(ai.mouth, 2, "há miệng")
	t.check(b.weak_open, "há: điểm yếu mở (lõi: tự ngắm / sắt nung)")
	t.near(b.chain.contact[0], 30.0, 0.001, "chạm miệng 30 khi há")
	t.eq(b.contact_attack, "ha_mieng", "id đòn chạm miệng")
	b.last_hit_part = 0
	t.near(ai.damage_factor(b, w, b.pos), 3.0, 0.0001, "đầu lúc há ×3")
	b.last_hit_part = 3
	t.near(ai.damage_factor(b, w, b.pos), 1.0, 0.0001, "đốt không nhận ×3 của miệng")
	var d0 := w.player.pos.distance_to(b.pos)
	BT.run(w, 60)
	var d1 := w.player.pos.distance_to(b.pos)
	t.near(d0 - d1, 30.0, 3.0, "hút 30 px/s về phía đầu (đứng yên)")
	BT.run(w, 100)
	t.eq(ai.mouth, 0, "khép miệng sau 2,5 s")
	t.check(not b.weak_open, "khép: điểm yếu đóng")
	t.eq(b.chain.contact[0], 0.0, "khép miệng ở biển: đầu thôi chạm")
	t.eq(b.contact_attack, "cham", "trả id chạm thân")
	return true


func test_don_c_cham_mieng_khi_bi_hut_sat(t: Object) -> bool:
	var w := boss_world(10)
	w.player.pos = Vector2(128, 200)
	t.check(not run_until_attack(w, "C").is_empty(), "tới đòn C")
	var hit := false
	for i in 60 * 5:
		for e in BT.of_type(w.step(InputFrame.new()), Events.PLAYER_HIT):
			if str(e["attack"]) == "ha_mieng":
				hit = true
				t.near(float(e["amount"]), 30.0, 0.5, "chạm miệng 30")
	t.check(hit, "đứng yên gần mép biển bị hút vào miệng → trúng 30")
	return true


func test_don_d_song_quet(t: Object) -> bool:
	for seed_v: int in [11, 12, 13, 14]:
		var w := boss_world(seed_v)
		to_phase(w, 2)
		w.player.pos = Vector2(64 + 30 * (seed_v - 11), 300)
		var start := w.player.pos
		t.check(not run_until_attack(w, "D").is_empty(), "tới đòn D (seed %d)" % seed_v)
		var ai := boss_ai(w)
		var gap := ai.wave_gap
		var dx := absf(gap - start.x)
		t.check(dx >= 24.0 - 0.01 and dx <= 64.0 + 0.01, "khe cách người chơi 24–64 px (seed %d: %.1f)" % [seed_v, dx])
		var bands := 0
		for x in boss_tels(w):
			if x.kind == Telegraph.BAND:
				bands += 1
				t.check(x.time_total >= 1.0 - 0.001, "dải báo ≥ 1,0 s")
				t.check(not x.soft, "dải không mờ")
		t.check(bands >= 30, "cả sàn tô đỏ theo hàng (%d dải)" % bands)
		t.eq(ai.bot_goal(w.get_boss(), w), Vector2(gap, w.player.pos.y), "gợi ý cho bot: tâm khe ở hàng người chơi")
		# Đứng yên ngoài khe: trúng đúng 1 lần, đúng lúc dải hàng của mình hết giờ.
		var hits := 0
		var row_ok := true
		for i in 60 * 4:
			var before := boss_tels(w)
			var evs := w.step(InputFrame.new())
			for e in BT.of_type(evs, Events.PLAYER_HIT):
				if str(e["attack"]) == "song_quet":
					hits += 1
					var ok := false
					for x in before:
						if x.kind == Telegraph.BAND and x.time_left <= World.DT * 1.01 and absf(x.pos.y - w.player.pos.y) <= 8.0:
							ok = true
					row_ok = row_ok and ok
		t.eq(hits, 1, "ngoài khe: trúng sóng 1 lần (seed %d)" % seed_v)
		t.check(row_ok, "trúng đúng bước dải của hàng mình hết giờ")
		# Đứng trong khe: không trúng.
		var w2 := boss_world(seed_v)
		to_phase(w2, 2)
		w2.player.pos = start
		run_until_attack(w2, "D")
		w2.player.pos = Vector2(boss_ai(w2).wave_gap, 300)
		var hits2 := 0
		for e in BT.of_type(BT.run(w2, 60 * 4), Events.PLAYER_HIT):
			if str(e["attack"]) == "song_quet":
				hits2 += 1
		t.eq(hits2, 0, "trong khe: không trúng (seed %d)" % seed_v)
	return true


func test_don_d_di_toi_khe_kip(t: Object) -> bool:
	# Người chơi đứng sát mép biển (hàng sóng tới sớm nhất), đi thẳng tới khe ngay khi thấy báo trước: tới kịp.
	for seed_v: int in [15, 16, 17]:
		var w := boss_world(seed_v)
		to_phase(w, 2)
		w.player.pos = Vector2(128, 152)
		t.check(not run_until_attack(w, "D").is_empty(), "tới đòn D")
		var gap := boss_ai(w).wave_gap
		var hits := 0
		for i in 60 * 4:
			var dx := gap - w.player.pos.x
			var mv := Vector2(signf(dx), 0.0) if absf(dx) > 2.0 else Vector2.ZERO
			for e in BT.of_type(w.step(InputFrame.new(mv)), Events.PLAYER_HIT):
				if str(e["attack"]) == "song_quet":
					hits += 1
		t.eq(hits, 0, "sát mép biển vẫn tới khe kịp (seed %d)" % seed_v)
	return true


func test_don_e_goi_ca(t: Object) -> bool:
	var w := boss_world(18, false, true)
	to_phase(w, 2)
	w.player.pos = Vector2(128, 300)
	var evs := run_until_attack(w, "E")
	t.check(not evs.is_empty(), "tới đòn E")
	var spawned := BT.of_type(BT.run(w, 40), Events.ENEMY_SPAWN_STARTED)
	t.eq(spawned.size(), 2, "2 Cá Kiếm")
	for e in spawned:
		t.eq(str(e["kind"]), "ca_kiem", "Cá Kiếm")
		t.check(not bool(e["elite"]), "không Tinh Anh")
		t.check((e["pos"] as Vector2).distance_to(Vector2(128, 300)) >= 48.0, "cách người chơi ≥ 48 px")
		var f := w.find_enemy(int(e["uid"]))
		t.check(f != null and f.minion, "quái do trùm gọi (minion)")
		t.check(w.grid.tile(Grid.cell_of(f.pos)) == Grid.FLOOR, "hiện trên bờ")
	# Tối đa 4 con sống.
	for k in 3:
		run_until_attack(w, "E")
		BT.run(w, 40)
	var alive := 0
	for e in w.enemies:
		if e.alive and e.kind == "ca_kiem":
			alive += 1
	t.check(alive <= 4, "tối đa 4 Cá Kiếm sống (%d)" % alive)
	return true


## F (03 §3.3 "Mỗi lần trồi (B): thêm vòng 16 viên 90 px/s (12)"): pha 3, đúng bước B trồi, từ chỗ trồi, một viên nhắm người chơi;
## pha 1–2 B không có vòng. Bot "biết trước" thấy vòng trong lúc vòng đỏ.
func test_don_f_vong_song(t: Object) -> bool:
	for ph: int in [1, 3]:
		var w := boss_world(19, false, true)
		to_phase(w, ph)
		w.player.pos = Vector2(128, 300)
		t.check(not run_until_attack(w, "B").is_empty(), "tới đòn B (pha %d)" % ph)
		var ai := boss_ai(w)
		var b := w.get_boss()
		t.eq(ai.ring_on_emerge, ph == 3, "pha %d: B %s vòng sóng" % [ph, "có" if ph == 3 else "không"])
		var guard := 0
		var fc_n := -1
		while ai.stage != NguTinhAI.Stage.VONG and guard < 400:
			BT.run(w, 1)
			guard += 1
		w.player.pos = b.pos + Vector2(60, 40)   # né ra khỏi vòng đỏ (bóng dừng ngay dưới chân người đứng yên)
		if ph == 3:
			fc_n = 0
			for f: Dictionary in ai.forecast(b, w, 1.0):
				if (f["pos"] as Vector2).distance_to(b.pos) < 0.01 and absf((f["vel"] as Vector2).length() - 90.0) < 0.01:
					fc_n += 1
			t.eq(fc_n, 16, "forecast: vòng 16 viên lúc vòng đỏ")
		var evs: Array[Dictionary] = []
		while ai.stage != NguTinhAI.Stage.NAM and guard < 800:
			evs = BT.run(w, 1)
			guard += 1
		var at := b.pos
		var ring := 0
		var aimed := false
		var to_p := (w.player.pos - at).normalized()
		for i in w.enemy_bullets.count:
			if w.enemy_bullets.owner[i] == b.uid and w.attack_ids[w.enemy_bullets.tag[i]] == "vong_song":
				ring += 1
				var v := w.enemy_bullets.vel[i]
				t.near(v.length(), 90.0, 0.01, "90 px/s")
				t.near(w.enemy_bullets.damage[i], 12.0, 0.0001, "12")
				t.check((w.enemy_bullets.pos[i] - v * World.DT).distance_to(at) < 0.01, "bắn từ chỗ trồi")
				if v.normalized().dot(to_p) > 0.9999:
					aimed = true
		var acts := []
		for e in BT.of_type(evs, Events.ENEMY_ACTION):
			acts.append(str(e["action"]))
		if ph == 3:
			t.eq(ring, 16, "pha 3: trồi kèm vòng 16 viên ngay bước trồi")
			t.check(aimed, "một viên nhắm người chơi")
			t.check(acts.has("go_song"), "enemy_action go_song lúc trồi")
		else:
			t.eq(ring, 0, "pha 1: B không có vòng sóng")
	return true


## Trần đạn 30 của trùm (03 §6): trên màn đã 28 viên → loạt A' (7) / vòng F (16) chỉ thêm 2 viên, viên nhắm người chơi vẫn còn.
func test_tran_dan_cat_dung(t: Object) -> bool:
	for id: String in ["A2", "F"]:
		var w := boss_world(33, false, true)
		to_phase(w, 3)
		w.player.pos = Vector2(128, 300)
		var ai := boss_ai(w)
		var b := w.get_boss()
		t.check(not run_until_attack(w, "A2" if id == "A2" else "B").is_empty(), "tới đòn %s" % id)
		var want_stage := NguTinhAI.Stage.HE if id == "A2" else NguTinhAI.Stage.VONG
		var guard := 0
		while not (ai.stage == want_stage and ai.stage_steps == ai.stage_len - 1) and guard < 600:
			BT.run(w, 1)
			guard += 1
		t.eq(ai.stage, want_stage, "%s: ngay trước bước bắn" % id)
		if id == "F":
			w.player.pos = b.pos + Vector2(60, 40)   # ra khỏi vòng đỏ để "nhắm người chơi" có hướng
		var k := 0
		while w.enemy_bullets.count < 28 and k < 200:
			w.spawn_enemy_bullet(Vector2(24.0 + float(k % 14) * 16.0, 392.0), Vector2.ZERO, 2.0, 1.0)
			k += 1
		t.eq(w.enemy_bullets.count, 28, "dựng sẵn 28 viên")
		var origin := ai.mouth_pos(b) if id == "A2" else b.pos
		var aim := ai.aim_dir if id == "A2" else (w.player.pos - b.pos).normalized()
		var name := "phun_nuoc" if id == "A2" else "vong_song"
		BT.run(w, 1)
		t.check(w.enemy_bullets.count <= 30, "%s: đạn địch ≤ 30 (%d)" % [id, w.enemy_bullets.count])
		var mine := 0
		var aimed := false
		for i in w.enemy_bullets.count:
			if w.enemy_bullets.owner[i] == b.uid and w.attack_ids[w.enemy_bullets.tag[i]] == name:
				mine += 1
				if w.enemy_bullets.vel[i].normalized().dot(aim) > 0.9999:
					aimed = true
				t.check((w.enemy_bullets.pos[i] - w.enemy_bullets.vel[i] * World.DT).distance_to(origin) < 0.01, "%s: đúng gốc bắn" % id)
		t.eq(mine, 2, "%s: chỉ thêm 2 viên tới trần" % id)
		t.check(aimed, "%s: viên nhắm người chơi không bị cắt" % id)
	return true


func test_ac_mong_g_chan_ret(t: Object) -> bool:
	var w := boss_world(20, true, true)
	to_phase(w, 3)
	w.player.pos = Vector2(128, 330)
	t.check(not run_until_attack(w, "B").is_empty(), "tới đòn B pha 3")
	var ai := boss_ai(w)
	t.eq(ai.g_state, 1, "G gắn vào B")
	var guard := 0
	while ai.stage != NguTinhAI.Stage.NAM and guard < 400:
		BT.run(w, 1)
		guard += 1
	var lines := 0
	for x in boss_tels(w):
		if x.kind == Telegraph.LINE:
			lines += 1
			t.check(x.dir.dot(Vector2.DOWN) > 0.999, "vạch thẳng xuống")
			t.check(x.time_total >= 0.45, "nháy ≥ 0,45 s")
	t.eq(lines, 10, "10 đốt nháy")
	var shots := BT.of_type(BT.run(w, 40), Events.BULLET_SPAWNED, "enemy")
	t.eq(shots.size(), 10, "mỗi đốt 1 viên")
	var b := w.get_boss()
	for i in w.enemy_bullets.count:
		if w.enemy_bullets.owner[i] == b.uid and w.attack_ids[w.enemy_bullets.tag[i]] == "chan_ret":
			t.check(w.enemy_bullets.vel[i].normalized().dot(Vector2.DOWN) > 0.999, "bắn thẳng xuống")
	var wt := boss_world(20, false, true)
	to_phase(wt, 3)
	run_until_attack(wt, "B")
	t.eq(boss_ai(wt).g_state, 0, "Thường không có G")
	return true


# ---------------------------------------------------------------- sắt nung / choáng / điểm yếu

## Cho người chơi tự đánh lại (boss_world tắt đòn bằng BT.pacify): tốc đánh thật, hết hồi.
static func arm(w: World) -> void:
	w.player.stats["attack_speed"] = 1.02
	w.player.cooldown = 0.0


static func forge_at(w: World, i: int) -> Vector2:
	return Grid.cell_center(w.grid.forge_cells[i])


## Lò bật ở pha 3; nhặt trong bán kính 10 px; mang tối đa 1; lò hồi 6 s (03 §3.3).
func test_sat_nung_nhat_lo_hoi(t: Object) -> bool:
	var w := boss_world(30, false, true)
	var ai := boss_ai(w)
	t.eq(w.grid.forge_cells.size(), 2, "c1_tru có 2 lò L")
	to_phase(w, 2)
	t.check(not ai.forges_lit(), "pha 2: lò chưa bật")
	w.player.pos = forge_at(w, 0)
	BT.run(w, 2)
	t.check(not ai.carry_iron, "pha 2: đứng ở lò nguội không nhặt")
	w.player.pos = Vector2(128, 300)
	to_phase(w, 3)
	t.check(ai.forges_lit(), "pha 3: lò rèn bật lửa")
	t.eq(Array(ai.forge_cd), [0, 0], "vào pha 3 cả hai lò có sắt")
	w.player.pos = forge_at(w, 0) + Vector2(10.5, 0)
	BT.run(w, 1)
	t.check(not ai.carry_iron, "ngoài 10 px: không nhặt")
	w.player.pos = forge_at(w, 0) + Vector2(9.5, 0)
	var evs := BT.run(w, 1)
	var picked := BT.of_type(evs, "iron_picked")
	t.eq(picked.size(), 1, "trong 10 px: nhặt 1 khối (iron_picked)")
	if not picked.is_empty():
		t.eq(int(picked[0]["forge"]), 0, "lò 0")
	t.check(ai.carry_iron, "đang mang")
	t.eq(ai.forge_cd[0], 360, "lò vừa lấy hồi 6 s (360 bước)")
	w.player.pos = forge_at(w, 1)
	BT.run(w, 2)
	t.eq(ai.forge_cd[1], 0, "đang mang thì đi qua lò 2 không lấy thêm (tối đa 1)")
	# Giả lập đã ném: đứng lì ở lò 0 — chỉ nhặt lại khi lò hết hồi (360 bước kể từ lúc lấy; 2 bước đã qua).
	ai.carry_iron = false
	var n := 0
	while not ai.carry_iron and n < 600:
		w.player.pos = forge_at(w, 0)
		BT.run(w, 1)
		n += 1
	t.eq(n, 358, "lò hồi đúng 6 s rồi mới nhặt lại được")
	return true


## Đầu-cuối (03 §3.3): nhặt ở lò → tự đánh khi C' há → đòn kế là ném (không có đạn vũ khí) → bay 200 px/s → trúng miệng: 240 cố định +
## Choáng 4 s; lúc choáng cơ chế sắt dừng (không nhặt), trúng thêm không gia hạn; hết choáng: khép miệng, hồi lò đã chạy, đi tiếp chu kỳ.
func test_sat_nung_nem_trung_choang(t: Object) -> bool:
	var w := boss_world(31, false, true)
	var ai := boss_ai(w)
	var b := w.get_boss()
	to_phase(w, 3)
	w.player.pos = forge_at(w, 0)
	BT.run(w, 1)
	t.check(ai.carry_iron, "nhặt ở lò")
	var pick_step := w.step_index
	w.player.pos = Vector2(128, 250)
	arm(w)
	var thrown_step := -1
	var hit_ev: Dictionary = {}
	var hit_amount := -1
	var fired_near_throw := false
	var fired_before := 0
	var flight := 0
	for i in 60 * 30:
		var s := w.step_index
		var step_evs := w.step(InputFrame.new())
		var types: Array = []
		for e in step_evs:
			types.append(str(e["type"]))
		if thrown_step < 0 and types.has(Events.ATTACK_FIRED):
			fired_before += 1
		if types.has("iron_thrown"):
			thrown_step = s
			t.check(b.weak_open and ai.mouth == 2 and ai.stage == NguTinhAI.Stage.HA, "ném lúc miệng đang há (C')")
			t.check(not ai.carry_iron and ai.iron_flying, "khối rời tay, đang bay")
			t.near(ai.iron_vel.length(), 200.0, 0.001, "bay 200 px/s")
			t.eq(w.player.state, Player.State.ATTACKING, "đòn ném thay đòn vũ khí (không còn ra tay)")
		if thrown_step >= 0 and s <= thrown_step + 1 and types.has(Events.ATTACK_FIRED):
			fired_near_throw = true
		if thrown_step >= 0 and hit_ev.is_empty():
			flight += 1
		for e in step_evs:
			if str(e["type"]) == "iron_hit":
				hit_ev = e
			if str(e["type"]) == Events.ENEMY_HIT and str(e.get("source", "")) == "khoi_sat_nung":
				hit_amount = int(e["amount"])
		if not hit_ev.is_empty():
			break
	t.check(fired_before > 0, "trước lúc há: đòn vũ khí bình thường (%d đòn)" % fired_before)
	t.check(thrown_step >= 0, "có ném")
	t.check(not fired_near_throw, "bước ném và bước sau không bắn đạn vũ khí")
	t.check(not hit_ev.is_empty(), "trúng miệng (iron_hit)")
	if hit_ev.is_empty():
		return true
	t.eq(hit_amount, 240, "240 sát thương cố định (không nhân ×3 miệng)")
	t.eq(int(hit_ev["amount"]), 240, "iron_hit.amount 240")
	t.check(flight > 10, "khối bay một quãng (%d bước), không trúng ngay" % flight)
	t.eq(ai.iron_hits, 1, "đếm trúng")
	t.check(b.is_stunned(), "Choáng")
	t.eq(b.stun_steps, 240, "Choáng 4 s")
	t.eq(ai.current, "", "hủy đòn đang dở")
	t.eq(ai.pulling, 0.0, "thôi hút")
	t.check(boss_tels(w).is_empty(), "xóa báo trước của trùm")
	t.check(b.weak_open and ai.mouth == 2, "choáng: miệng há")
	t.check(not ai.iron_flying and not ai.carry_iron, "khối đã dùng")
	b.last_hit_part = 0
	t.near(ai.damage_factor(b, w, b.pos), 6.0, 0.0001, "miệng lúc choáng ×6 (02 §11)")
	b.last_hit_part = 5
	t.near(ai.damage_factor(b, w, b.pos), 2.0, 0.0001, "đốt lúc choáng ×2 (× 0,5 mảnh ở lõi)")
	# Lúc choáng: đứng ở lò 1 không nhặt (lõi bỏ AI) — trúng thêm không gia hạn.
	BT.pacify(w)
	var evs: Array[Dictionary] = []
	for i in 60:
		w.player.pos = forge_at(w, 1)
		evs.append_array(BT.run(w, 1))
	t.eq(BT.of_type(evs, "iron_picked").size(), 0, "đang choáng: cơ chế sắt dừng, không nhặt")
	ai.on_iron_hit(b, w)
	t.eq(b.stun_steps, 180, "trúng lúc đang choáng: không gia hạn")
	evs = []
	for i in 200:
		w.player.pos = forge_at(w, 1)
		evs.append_array(BT.run(w, 1))
	t.check(not b.is_stunned(), "hết choáng")
	t.eq(ai.mouth, 0, "hết choáng: khép miệng")
	t.check(not b.weak_open, "điểm yếu đóng")
	var acts := []
	for e in BT.of_type(evs, Events.ENEMY_ACTION):
		acts.append(str(e["action"]))
	t.check(acts.has("het_choang"), "sự kiện het_choang")
	t.check(ai.carry_iron and BT.of_type(evs, "iron_picked").size() == 1, "hết choáng: đứng ở lò 1 thì nhặt được")
	t.eq(ai.forge_cd[0], maxi(0, 360 - (w.step_index - pick_step)), "hồi lò 0 vẫn chạy suốt lúc choáng (bù bước)")
	var resumed := _sequence(w, 1)
	t.eq(resumed, ["B"], "đi tiếp chu kỳ sau C' (A' → C' → B)")
	return true


## Trượt (03 §3.3): miệng khép trước khi khối tới → khối rơi, tan (`iron_miss` "khep"), không sát thương, không choáng; phải lấy lại.
func test_sat_nung_truot_khi_mieng_khep(t: Object) -> bool:
	var w := boss_world(32, false, true)
	var ai := boss_ai(w)
	var b := w.get_boss()
	to_phase(w, 3)
	w.player.pos = forge_at(w, 0)
	BT.run(w, 1)
	t.check(ai.carry_iron, "nhặt ở lò")
	w.player.pos = Vector2(128, 376)   # xa đầu ~250 px: bay ~1,2 s
	t.check(not run_until_attack(w, "C2").is_empty(), "tới C'")
	var guard := 0
	while not (ai.stage == NguTinhAI.Stage.HA and ai.stage_len - ai.stage_steps <= 40) and guard < 600:
		w.player.pos.y = 376.0
		BT.run(w, 1)
		guard += 1
	t.check(ai.carry_iron, "chưa ném khi chưa tới lượt đòn")
	arm(w)
	var evs := BT.run(w, 150)
	t.eq(BT.of_type(evs, "iron_thrown").size(), 1, "ném lúc miệng còn há")
	var miss := BT.of_type(evs, "iron_miss")
	t.eq(miss.size(), 1, "miệng khép trước khi tới: khối tan")
	if not miss.is_empty():
		t.eq(str(miss[0]["reason"]), "khep", "lý do: miệng khép")
	t.eq(BT.of_type(evs, "iron_hit").size(), 0, "không trúng")
	for e in BT.of_type(evs, Events.ENEMY_HIT):
		t.check(str(e.get("source", "")) != "khoi_sat_nung", "trượt: không sát thương sắt nung")
	t.check(not b.is_stunned(), "không choáng")
	t.check(not ai.carry_iron and not ai.iron_flying, "mất khối: phải lấy lại")
	return true


## Gầm mở đầu: miệng há (hình) nhưng điểm yếu đóng — đạn trúng đầu không ×3, tự ngắm không ưu tiên (review chéo 20/10).
func test_mo_dau_mieng_ha_khong_mo_diem_yeu(t: Object) -> bool:
	var w := boss_world(39, false, true)
	var ai := boss_ai(w)
	var b := w.get_boss()
	var guard := 0
	while ai.mouth != 2 and guard < 600:
		BT.run(w, 1)
		guard += 1
	t.eq(ai.mouth, 2, "gầm mở đầu: hình há miệng")
	t.check(ai.intro_steps > 0, "đang gầm mở đầu")
	t.check(not b.weak_open, "điểm yếu vẫn đóng")
	b.last_hit_part = b.chain.main_index
	t.near(ai.damage_factor(b, w, b.pos), 1.0, 0.0001, "đạn trúng đầu lúc gầm: không ×3")
	return true


func test_tu_ngam_uu_tien_mieng(t: Object) -> bool:
	var w := boss_world(31, false, true)
	w.player.pos = Vector2(128, 250)
	t.check(not run_until_attack(w, "C").is_empty(), "tới đòn C")
	var b := w.get_boss()
	var ai := boss_ai(w)
	var guard := 0
	while ai.stage != NguTinhAI.Stage.HA and guard < 300:
		BT.run(w, 1)
		guard += 1
	t.eq(b.weak_part, b.chain.main_index, "điểm yếu = đầu")
	t.eq(b.aim_point_from(w.grid, w.player.pos), b.chain.pos[b.weak_part], "tự ngắm nhắm miệng đang há")
	return true


# ---------------------------------------------------------------- hạ trùm, tất định, lưu

func test_ha_trum_thang_luot(t: Object) -> bool:
	var w := boss_world(32, false, true)
	to_phase(w, 3)
	var b := w.get_boss()
	until_active(w)
	var killed := w.damage_enemy(b, b.hp + 10.0, false, "dan", b.pos, 0)
	t.check(killed != null and not b.alive, "hạ được ở pha 3")
	BT.run(w, 120)
	t.check(w.is_over() and w.result == "thang", "thắng lượt sau khi hạ Ngư Tinh")
	return true


func test_chet_ba_khuc(t: Object) -> bool:
	var w := boss_world(33, false, true)
	to_phase(w, 3)
	var b := w.get_boss()
	until_active(w)
	b.hp = 1.0
	var hit := w.damage_enemy(b, 50.0, false, "dan", b.pos, 0)
	t.check(hit != null and not b.alive, "hạ")
	var found := false
	for e in w.take_events():
		if e["type"] == Events.ENEMY_ACTION and str(e["action"]) == "ba_khuc":
			found = true
			t.eq((e["parts"] as Array).size(), 3, "ba khúc: đầu, thân, đuôi")
	t.check(found, "sự kiện ba_khuc lúc chết")
	return true


func test_tat_dinh(t: Object) -> bool:
	var hs: Array = []
	for k in 2:
		var w := boss_world(34, k == 0)
		for i in 60 * 40:
			var a := float(i) * 0.01
			w.step(InputFrame.new(Vector2(cos(a), sin(a * 1.3))))
		hs.append(w.state_hash())
	var again := boss_world(34, true)
	for i in 60 * 40:
		var a := float(i) * 0.01
		again.step(InputFrame.new(Vector2(cos(a), sin(a * 1.3))))
	t.eq(again.state_hash(), hs[0], "cùng tiêu đề + nhập → cùng băm")
	t.check(hs[0] != hs[1], "Ác Mộng khác Thường")
	var w2 := boss_world(35)
	BT.run(w2, 200)
	var h := w2.state_hash()
	boss_ai(w2).stage_steps += 1
	t.check(w2.state_hash() != h, "đổi trạng thái AI trùm → băm đổi")
	# Khe sóng D theo seed (03 §3.3 "Vị trí khe theo seed"): cùng seed thì cùng khe; các seed khác nhau cho khe khác nhau.
	var gaps: Array = []
	for k in 2:
		gaps.append(_first_gap(36))
	t.eq(gaps[0], gaps[1], "cùng seed → cùng khe")
	var seen := {}
	for seed_v: int in [36, 37, 38, 39, 40, 41]:
		seen[_first_gap(seed_v)] = true
	t.check(seen.size() >= 2, "6 seed → %d vị trí khe khác nhau (khe đổi theo seed)" % seen.size())
	return true


## Tâm khe sóng D đầu tiên của trận (pha 2, người chơi đứng yên ở (128, 300)).
func _first_gap(seed_v: int) -> float:
	var w := boss_world(seed_v)
	to_phase(w, 2)
	w.player.pos = Vector2(128, 300)
	run_until_attack(w, "D")
	return boss_ai(w).wave_gap


func test_luu_dau_phong_tai_lai(t: Object) -> bool:
	var w := boss_world(37)
	var snap := w.room_snapshot.duplicate(true)
	for i in 60 * 30:
		w.step(InputFrame.new(Vector2(sin(i * 0.01), 0.3)))
	var r := World.new()
	r.restore(str_to_var(var_to_str(snap)))
	r.take_events()
	BT.pacify(r)
	r.player.hp_max = 1000000
	r.player.hp = 1000000
	for i in 60 * 30:
		r.step(InputFrame.new(Vector2(sin(i * 0.01), 0.3)))
	t.eq(r.state_hash(), w.state_hash(), "tải lại đầu phòng trùm → cùng băm")
	return true


## Bot "biết trước" (07 §9.3): `forecast` trả đúng các viên loạt A sắp bắn (vị trí, tốc, thời điểm).
func test_forecast_khop_dan_that(t: Object) -> bool:
	var w := boss_world(38, false, true)
	w.player.pos = Vector2(128, 330)
	t.check(not run_until_attack(w, "A").is_empty(), "tới đòn A")
	var b := w.get_boss()
	var ai := boss_ai(w)
	var fc: Array = ai.forecast(b, w, 1.0)
	t.eq(fc.size(), 10, "trong 1,0 s: loạt 1 (0,6 s) + loạt 2 (1,0 s)")
	var first: Array = []
	for f: Dictionary in fc:
		if float(f["t"]) < 0.7:
			first.append(f)
	BT.run(w, 37)
	var got := 0
	for f: Dictionary in first:
		for i in w.enemy_bullets.count:
			if w.enemy_bullets.owner[i] == b.uid and w.enemy_bullets.vel[i].distance_to(f["vel"]) < 0.5:
				got += 1
				break
	t.eq(got, 5, "5 viên loạt đầu khớp hướng / tốc dự báo")
	return true


# ---------------------------------------------------------------- quái phòng 11–20

## Phòng 12–19: 2 đợt (02 §1.1), chỉ 5 quái chương 1, AI có file thật; đợt 2 hiện khi còn ≤ 2 quái / sau 6 s (data); phòng sạch được.
func test_quai_phong_12_19(t: Object) -> bool:
	var kinds := ["tom_binh", "oc_muon_hon", "ca_kiem", "cua_da", "sua_lua", "oc_con"]
	for r in range(12, 20):
		if r == 15:
			continue
		var st := RunState.new()
		st.seed_value = 40 + r
		st.debug = {"phong_dau": r, "bat_tu": true}
		var w := World.new()
		w.start(st.to_header())
		w.take_events()
		t.eq(w.room.room_type, "tinh_anh" if r == 19 else "chien_dau", "phòng %d đúng loại" % r)
		t.eq(w.room.waves_total, 3, "phòng %d: 3 đợt (story 007 nhịp phòng; trước 2)" % r)
		for e in w.enemies:
			t.check(kinds.has(e.kind), "phòng %d: quái chương 1 (%s)" % [r, e.kind])
			for a in e.ai:
				t.check(a.get_script() != EnemyAI, "phòng %d: %s có AI thật" % [r, e.kind])
		# Diệt sạch nhiều lần → đợt 2 hiện → sạch phòng.
		var cleared := false
		var cap := int(w.rules.chapter(1).get("tran_dan", 30))
		var max_b := 0
		for i in 60 * 40:
			var evs := w.step(InputFrame.new())
			max_b = maxi(max_b, w.enemy_bullets.count)
			if i % 30 == 0:
				for e in w.enemies:
					if e.is_active():
						w.damage_enemy(e, e.hp + 1.0, false, "dan", e.pos)
			if not BT.of_type(evs, Events.ROOM_CLEARED).is_empty():
				cleared = true
				break
			if w.is_awaiting():
				break
		t.check(cleared, "phòng %d sạch được (3 đợt)" % r)
		t.check(w.room.wave_index >= 3, "phòng %d: đợt 3 đã hiện" % r)
		t.check(max_b <= cap, "phòng %d: đạn địch ≤ trần chương %d (%d)" % [r, cap, max_b])
	return true


## Phòng 19 (tinh anh): tỉ lệ Tinh Anh đo được khớp `ngan_sach.tinh_anh.ti_le` phòng 19 (02 §8: 50%; ≥ 50%).
func test_phong_19_tinh_anh(t: Object) -> bool:
	var n := 0
	var elite := 0
	for seed_v in range(1, 31):
		var st := RunState.new()
		st.seed_value = 500 + seed_v
		st.debug = {"phong_dau": 19, "bat_tu": true}
		var w := World.new()
		w.start(st.to_header())
		w.take_events()
		for i in 60 * 12:
			w.step(InputFrame.new())
		for e in w.enemies:
			if not e.minion:
				n += 1
				if e.elite:
					elite += 1
	var rate := float(elite) / float(maxi(1, n))
	var want := Spawner.elite_rate(RulesData.get_default(), 19, "thuong")   # 02 §8: 50% (C chỉnh trong ngan_sach.json — đọc từ data)
	t.check(n >= 100, "đủ mẫu (%d quái)" % n)
	t.check(want >= 0.5, "phòng 19 ≥ 50%% Tinh Anh theo data (%.2f)" % want)
	t.check(absf(rate - want) <= 0.1, "phòng 19: tỉ lệ Tinh Anh đo được %.2f ≈ %.2f" % [rate, want])
	return true


# ---------------------------------------------------------------- tồn M1 phần B: Thuồng Luồng

## Tồn M1 lượt 4 (người chơi 1): hết rồng ở dải bờ hẹp, `boi_vong` từ thân cách 1–2 ô. `tranh_diem_dap` (2 s) sau khi rồng hết: đầu hoặc
## đuôi trong 80 px quanh chỗ đáp thì đòn A không thả viên; hết 2 s thì thả lại.
func test_thuong_luong_khong_ban_cho_dap(t: Object) -> bool:
	for landed: bool in [false, true]:
		var w := TT.boss_world(41)
		var ai := TT.boss_ai(w)
		t.check(not TT.run_until_attack(w, "A").is_empty(), "tới đòn A")
		var b := w.get_boss()
		# Chạy tới ngay trước nhịp thả đầu (mỗi 1,0 s).
		while ai.stage_steps < 59:
			w.step(InputFrame.new())
		if landed:
			# Giả lập: rồng vừa hết sát đuôi (chỗ đáp cách đuôi 20 px), người chơi đứng ở chỗ đáp.
			ai.calm_steps = 1
			ai.land_pos = b.chain.pos[b.chain.size() - 1] + Vector2(20, 0)
			w.player.pos = ai.land_pos
		var n := BT.of_type(BT.run(w, 2), Events.BULLET_SPAWNED, "enemy").size()
		if landed:
			t.eq(n, 0, "2 s sau khi đáp, đuôi trong 80 px quanh chỗ đáp: nhịp đó không thả viên")
			ai.calm_steps = 1 << 19
			var m := BT.of_type(BT.run(w, 62), Events.BULLET_SPAWNED, "enemy").size()
			t.eq(m, 1, "hết thời gian tránh: nhịp kế thả lại")
		else:
			t.eq(n, 1, "đối chứng (không vừa đáp): nhịp đó thả 1 viên")
	return true
