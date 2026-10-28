extends RefCounted
## Test trùm chương 2 (luồng B; docs/03 §4.2–4.3, §6; 02 §5.1 luật đọc được): Cáo Ba Đuôi (phòng 10) và Hồ Tinh chín đuôi (phòng 20:
## 9 đốt máu, hóa người 3 bóng, nước dâng, Ác Mộng G). Chương 2 / sơ đồ c2_phu, c2_tru chưa có trong assets/data thì test tự thêm vào một
## RulesData riêng (không đụng bản dùng chung) — số liệu trùm vẫn đọc từ assets/data/trum/.

const BT := preload("res://tests/test_ai_ban_thang.gd")

static var _rules: RulesData = null


# ---------------------------------------------------------------- tiện ích

## Sơ đồ thử (chỉ khi luồng G chưa có c2_phu / c2_tru): phòng 16 × 26, 4 cột đá 2 × 2, điểm trùm B, người chơi P.
static func _test_rows(with_door: bool) -> Array:
	var rows: Array = []
	for y in 26:
		if y == 0:
			rows.append("######DDD#######" if with_door else "################")
		elif y == 25:
			rows.append("################")
		else:
			rows.append("#..............#")
	for y: int in [8, 9, 16, 17]:
		var r: String = rows[y]
		rows[y] = r.substr(0, 4) + "##" + r.substr(6, 4) + "##" + r.substr(12)
	rows[6] = "#.......B......#"
	rows[22] = "#.......P......#"
	return rows


## RulesData có chương 2 (thật nếu chuong.json đã có; không thì chép chương 1 và đổi trùm / sơ đồ đặc biệt).
static func rules_c2() -> RulesData:
	if _rules != null:
		return _rules
	var r := RulesData.load_dir(RulesData.DATA_DIR)
	if r.chapter(2).is_empty():
		var ch: Dictionary = (r.chapter(1) as Dictionary).duplicate(true)
		ch["id"] = 2
		ch["trum_phu"] = "cao_ba_duoi"
		ch["trum"] = "ho_tinh"
		ch["so_do_phu"] = "c2_phu"
		ch["so_do_trum"] = "c2_tru"
		ch["tran_dan"] = 45
		r.chapters[2] = ch
	for id: String in ["c2_phu", "c2_tru"]:
		if not r.has_room(id):
			r.rooms[id] = {"id": id, "chuong": 2, "loai": "phu" if id == "c2_phu" else "trum", "luoi": _test_rows(id == "c2_phu")}
	_rules = r
	return r


static func world_at(room: int, seed_v: int = 1, nightmare: bool = false, invincible: bool = false) -> World:
	var st := RunState.new()
	st.seed_value = seed_v
	st.chapter = 2
	st.difficulty = "ac_mong" if nightmare else "thuong"
	st.debug = {"phong_dau": room}
	if invincible:
		st.debug["bat_tu"] = true
	var w := World.new()
	w.start(st.to_header(), rules_c2())
	w.take_events()
	BT.pacify(w)
	w.player.hp_max = 1000000
	w.player.hp = 1000000
	return w


static func cao_ai(w: World) -> CaoBaDuoiAI:
	var b := w.get_boss()
	return b.ai[0] as CaoBaDuoiAI if b != null and not b.ai.is_empty() else null


static func ho_ai(w: World) -> HoTinhAI:
	var b := w.get_boss()
	return b.ai[0] as HoTinhAI if b != null and not b.ai.is_empty() else null


## Chạy tới bước đòn `id` vừa bắt đầu (AI `current == id`, `attack_steps == 0`); trả sự kiện bước đó, rỗng nếu quá `limit`.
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


## Đưa Hồ Tinh sang pha `ph` bằng đòn thẳng (mỗi đòn một đốt — kẹp ở ranh đốt), chạy hết bất tử.
static func to_phase(w: World, ph: int) -> void:
	var b := w.get_boss()
	var guard := 0
	while b.phase < ph and guard < 20:
		guard += 1
		until_active(w)
		w.damage_enemy(b, b.hp_max, false, "dan", b.pos, 0)
	until_active(w)


## Bỏ mọi quái phụ (Cáo Lửa rơi khi rụng đuôi) và bất tử của người chơi — test một đòn của trùm không bị Cáo Lửa chen vào.
static func clear_minions(w: World) -> void:
	for e in w.enemies:
		if e.alive and e.minion:
			w.vanish_enemy(e)
	w.player.invuln_steps = 0


## Trước một đòn lao: trùm ở giữa mép trên, người chơi giữa mép dưới (cột giữa c2_phu / c2_tru trống), xóa đạn + quái phụ.
static func _line_up(w: World) -> void:
	clear_minions(w)
	w.enemy_bullets.clear()
	w.get_boss().pos = Vector2(128, 72)
	w.player.pos = Vector2(128, 360)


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


# ---------------------------------------------------------------- dữ liệu

func test_du_lieu_cao_ba_duoi_dung_docs(t: Object) -> bool:
	var row := RulesData.get_default().boss("cao_ba_duoi")
	t.check(not row.is_empty(), "có assets/data/trum/cao_ba_duoi.json")
	t.eq(int(row.get("mau", 0)), 1700, "máu 1.700 (03 §6)")
	t.eq((row.get("nguong_pha", [0]) as Array).size(), 0, "một pha")
	t.eq(int(row.get("dan_toi_da", 0)), 45, "trần đạn 45")
	t.eq(row.get("chu_ky_pha"), [["A", "B", "A", "C"]], "chu kỳ A → B → A → C")
	var manh: Array = row["manh"]
	t.eq(manh.size(), 10, "thân + 3 đuôi × 3 đốt")
	t.eq(manh[0]["hinh"], [32.0, 32.0], "thân 32 × 32")
	t.eq(int(manh[0]["cham"]), 12, "thân chạm 12")
	for i in range(1, 10):
		t.eq(int(manh[i]["cham"]), 0, "đuôi không gây chạm")
		t.eq(manh[i]["hinh"], [10.0, 10.0], "đốt đuôi 10 × 10")
	var d: Dictionary = row["don"]
	t.eq(int(d["A"]["st"]), 14, "A lửa cáo 14")
	t.near(float(d["A"]["bao_truoc"]), 0.5, 0.0001, "A tụ lửa 0,5 s")
	t.eq(int(d["A"]["so_vien"]), 3, "A 3 quả")
	t.near(float(d["A"]["quay"]), 60.0, 0.0001, "A quay 60°/s (28/10, trước 90)")
	t.near(float(d["A"]["toc_dan"]), 60.0, 0.0001, "A 60 px/s")
	t.near(float(d["A"]["song"]), 4.0, 0.0001, "A sống 4 s")
	t.eq(int(d["B"]["st"]), 22, "B vồ 22")
	t.near(float(d["B"]["bao_truoc"]), 0.6, 0.0001, "B vạch 0,6 s")
	t.near(float(d["B"]["toc_lao"]), 220.0, 0.0001, "B 220 px/s")
	t.near(float(d["B"]["choang"]), 1.0, 0.0001, "B đâm tường choáng 1 s")
	t.near(float(d["C"]["khoi"]), 0.4, 0.0001, "C khói 0,4 s")
	t.near(float(d["C"]["song_gia"]), 6.0, 0.0001, "C bản giả 6 s")
	t.eq(int(d["C"]["st_no"]), 10, "C nổ 10")
	t.eq(int(d["C"]["so_vien_no"]), 4, "C nổ 4 viên")
	var dd: Dictionary = row["ac_mong_them"]["don"]["D"]
	t.eq(int(dd["so_vien"]), 8, "Ác Mộng D 8 viên")
	t.near(float(dd["toc_dan"]), 90.0, 0.0001, "D 90 px/s")
	t.eq(int(dd["st"]), 12, "D 12")
	t.eq(str(row["ac_mong_them"]["gan_vao"]["D"]["don_goc"]), "B", "D gắn vào B")
	return true


func test_du_lieu_ho_tinh_dung_docs(t: Object) -> bool:
	var row := RulesData.get_default().boss("ho_tinh")
	t.check(not row.is_empty(), "có assets/data/trum/ho_tinh.json")
	t.eq(int(row.get("mau", 0)), 5500, "máu 5.500 (03 §6; 28/10 cân bằng, trước 8.000)")
	var th: Array = row["nguong_pha"]
	t.near(float(th[0]), 6.0 / 9.0, 0.0001, "pha 2 ở 6/9 (đuôi 6)")
	t.near(float(th[1]), 3.0 / 9.0, 0.0001, "pha 3 ở 3/9 (đuôi 3)")
	t.eq(int(row["dot_mau"]["so_dot"]), 9, "9 đốt máu")
	t.eq(int(row["dot_mau"]["toi_da_song"]), 3, "tối đa 3 Cáo Lửa")
	var manh: Array = row["manh"]
	t.eq(manh.size(), 28, "thân + 9 đuôi × 3 đốt")
	t.eq(manh[0]["hinh"], [64.0, 48.0], "thân 64 × 48")
	t.eq(int(manh[0]["cham"]), 14, "thân chạm 14")
	t.eq(row.get("chu_ky_pha"), [["A", "B", "A", "C"], ["D", "A", "E", "B"], ["A", "F", "C", "B"]], "chu kỳ ba pha (03 §4.3)")
	var d: Dictionary = row["don"]
	t.eq(int(d["A"]["st"]), 16, "A 16")
	t.near(float(d["A"]["bao_truoc"]), 0.6, 0.0001, "A tụ lửa 0,6 s")
	t.eq(int(d["B"]["so_vien"]), 5, "B 5 viên")
	t.near(float(d["B"]["toc_dan"]), 100.0, 0.0001, "B 100 px/s")
	t.eq(int(d["B"]["st"]), 15, "B 15")
	t.eq(int(d["C"]["st"]), 24, "C vồ 24")
	t.near(float(d["C"]["toc_lao"]), 230.0, 0.0001, "C 230 px/s")
	t.eq(int(d["D"]["so_bong"]), 3, "D 3 bóng")
	t.near(float(d["D"]["cach_nhau"]), 96.0, 0.0001, "D cách nhau ≥ 96")
	t.near(float(d["D"]["nhip"]), 2.5, 0.0001, "D mỗi 2,5 s")
	t.eq(int(d["D"]["st"]), 10, "D quạt 10")
	t.near(float(d["D"]["hoi_mau"]), 0.01, 0.00001, "D bản giả hồi 1%")
	t.near(float(d["D"]["thoi_gian"]), 6.0, 0.0001, "D 6 s")
	t.eq(int(d["D"]["trung_toi_da"]), 3, "D tới khi bản thật trúng 3 đòn")
	t.eq(int(d["E"]["so_vong"]), 6, "E 6 vòng")
	t.eq(int(d["E"]["ban_kinh"]), 14, "E bán kính 14")
	t.eq(int(d["E"]["st"]), 20, "E 20")
	t.near(float(d["F"]["nhip"]), 0.15, 0.0001, "F mỗi 0,15 s")
	t.near(float(d["F"]["thoi_gian"]), 3.0, 0.0001, "F 3 s")
	t.eq(int(d["F"]["st"]), 14, "F 14")
	t.near(float(row["nuoc"]["chu_ky"]), 7.0, 0.0001, "nước mỗi 7 s")
	t.eq(int(row["nuoc"]["cot_toi_da"]), 3, "tối đa 3 cột mỗi bên")
	t.near(float(row["nuoc"]["he_so_nhan"]), 1.2, 0.0001, "Hồ Tinh trong nước nhận ×1,2")
	t.near(float(row["nuoc"]["cham_trum"]), 0.4, 0.0001, "Hồ Tinh trong nước chậm 40%")
	t.eq(int(row["ac_mong_them"]["don"]["G"]["so_con"]), 2, "Ác Mộng G 2 Cáo Lửa")
	t.eq(int(row["ac_mong_them"]["don"]["G"]["toi_da_song"]), 4, "Ác Mộng G tối đa 4")
	return true


# ---------------------------------------------------------------- Cáo Ba Đuôi

func test_phong_10_chuong_2_co_cao_ba_duoi(t: Object) -> bool:
	var w := world_at(10)
	var b := w.get_boss()
	t.check(b != null and b.kind == "cao_ba_duoi", "phòng 10 chương 2 là Cáo Ba Đuôi")
	if b == null:
		return true
	t.check(b.sub_boss, "trùm phụ")
	t.near(b.hp_max, 1700.0, 0.001, "máu 1.700")
	t.check(cao_ai(w) != null, "AI CaoBaDuoiAI")
	t.eq(b.chain.size(), 10, "chuỗi 10 mảnh")
	t.check(not b.chain.auto_follow, "đuôi do AI xếp")
	var w2 := world_at(10, 1, true)
	t.near(w2.get_boss().hp_max, 2720.0, 0.001, "Ác Mộng ×1,6 = 2.720")
	return true


func test_cao_chu_ky_a_b_a_c(t: Object) -> bool:
	for nm: bool in [false, true]:
		var w := world_at(10, 3, nm)
		t.eq(sequence(w, 8), ["A", "B", "A", "C", "A", "B", "A", "C"], "chu kỳ A → B → A → C (Ác Mộng %s)" % str(nm))
	return true


func test_cao_a_lua_cao_duoi_nguoi_choi_roi_tan(t: Object) -> bool:
	var w := world_at(10, 4)
	w.player.pos = Vector2(200, 330)
	var evs := run_until_attack(w, "A")
	t.check(not actions(evs, "tu_lua").is_empty(), "tụ lửa ở 3 đuôi")
	var start := w.step_index
	var ai := cao_ai(w)
	var fired := -1
	for i in 60:
		w.step(InputFrame.new())
		if not ai.fire_ids.is_empty():
			fired = w.step_index - start
			break
	t.eq(fired, World.steps(0.5), "lửa ra đúng sau 0,5 s tụ lửa")
	t.eq(ai.fire_ids.size(), 3, "3 quả lửa")
	var eb := w.enemy_bullets
	for i in eb.count:
		if ai.fire_ids.has(eb.ids[i]):
			t.check((eb.flags[i] & BulletManager.F_HOMING) != 0, "cờ đạn lái")
			t.near(eb.damage[i], 14.0, 0.001, "mỗi quả 14")
			t.near(eb.vel[i].length(), w.enemy_bullet_speed(60.0, true), 0.01, "60 px/s")
	# Lái: người chơi đứng sang phải → hướng đạn quay dần về người chơi, không quá 90°/s.
	w.player.pos = Vector2(230, 120)
	var first := ai.fire_ids.duplicate()
	var id0 := ai.fire_ids[0]
	var a_prev := INF
	var max_turn := 0.0
	for k in 30:
		w.step(InputFrame.new())
		for i in eb.count:
			if eb.ids[i] == id0:
				var a := eb.vel[i].angle()
				if a_prev != INF:
					max_turn = maxf(max_turn, absf(wrapf(a - a_prev, -PI, PI)))
				a_prev = a
	t.check(max_turn <= deg_to_rad(90.0) * World.DT + 0.0001, "quay ≤ 90°/s (%.4f rad/bước)" % max_turn)
	t.check(max_turn > 0.0, "đạn có lái")
	for k in 60 * 4:
		w.step(InputFrame.new())
	var left := 0
	for i in eb.count:
		if first.has(eb.ids[i]):
			left += 1
	t.eq(left, 0, "hết 4 s lửa cáo tan")
	return true


func test_cao_b_vo_vach_lao_cham_22_choang(t: Object) -> bool:
	var w := world_at(10, 5)
	run_until_attack(w, "A")
	var ai0 := cao_ai(w)
	while ai0.current != "":
		w.step(InputFrame.new())
	_line_up(w)
	var evs := run_until_attack(w, "B")
	t.check(not evs.is_empty(), "tới đòn B")
	var tl := boss_tels(w)
	t.eq(tl.size(), 1, "một vạch đỏ")
	if tl.is_empty():
		return true
	t.eq(tl[0].kind, Telegraph.LINE, "vạch")
	t.near(tl[0].time_total, BossBase.tele_seconds(World.steps(0.6)), 0.0001, "vạch 0,6 s")
	t.check(not tl[0].soft, "không mờ")
	var b := w.get_boss()
	var ai := cao_ai(w)
	# Người chơi đứng giữa đường lao → trúng vồ 22.
	w.player.pos = b.pos + tl[0].dir * minf(60.0, tl[0].length * 0.5)
	var hit := {}
	var stunned := false
	for i in 60 * 3:
		var e2 := w.step(InputFrame.new())
		for e in BT.of_type(e2, Events.PLAYER_HIT):
			if hit.is_empty():
				hit = e
		if ai.stage == CaoChungAI.Stage.CHOANG:
			stunned = true
			t.eq(b.anim, "stun", "đâm tường: anim stun")
			break
	t.check(not hit.is_empty(), "vồ trúng người chơi đứng giữa đường")
	if not hit.is_empty():
		t.eq(int(hit["amount"]), 22, "vồ 22")
		t.eq(str(hit["attack"]), "vo_cheo", "id đòn vo_cheo")
	t.check(stunned, "đâm tường thì choáng")
	var n := 0
	while ai.stage == CaoChungAI.Stage.CHOANG and n < 200:
		w.step(InputFrame.new())
		n += 1
	t.check(absi(n - World.steps(1.0)) <= 1, "choáng 1 s (%d bước)" % n)
	t.near(b.chain.contact[0], 12.0, 0.001, "hết vồ: chạm thân về 12")
	return true


func test_cao_ac_mong_d_vong_8_vien_sau_vo(t: Object) -> bool:
	var w := world_at(10, 6, true)
	run_until_attack(w, "B")
	var ai := cao_ai(w)
	var fired := 0
	for i in 60 * 4:
		var evs := w.step(InputFrame.new())
		if not actions(evs, "vong_lua").is_empty():
			for e in BT.of_type(evs, Events.BULLET_SPAWNED, "enemy"):
				fired += int(e["count"])
			break
	t.eq(fired, 8, "Ác Mộng: 8 viên tỏa sau vồ")
	t.check(ai.stage == CaoChungAI.Stage.CHOANG, "vòng D lúc dừng lao")
	var w2 := world_at(10, 6, false)
	run_until_attack(w2, "B")
	var any := false
	for i in 60 * 4:
		if not actions(w2.step(InputFrame.new()), "vong_lua").is_empty():
			any = true
	t.check(not any, "Thường: không có D")
	return true


func test_cao_c_phan_than_ban_gia_khong_lua_no_4_vien(t: Object) -> bool:
	var w := world_at(10, 7)
	run_until_attack(w, "C")
	var ai := cao_ai(w)
	var b := w.get_boss()
	for i in World.steps(0.4) + 1:
		w.step(InputFrame.new())
	t.eq(ai.decoys.size(), 1, "1 bản giả sau 0,4 s khói")
	var fake := w.find_enemy(ai.decoys[0]) if not ai.decoys.is_empty() else null
	t.check(fake != null, "bản giả trong World")
	if fake == null:
		return true
	t.check(bool(fake.vars.get("gia", false)), "vars.gia")
	t.eq(fake.kind, "cao_ba_duoi_gia", "kind <id>_gia")
	t.near(fake.hp, 1.0, 0.0001, "máu 1")
	t.check(fake.minion and not fake.boss, "quái phụ")
	t.check(ai.tail_fire and ai.fire_points(b).size() == 3, "bản thật có lửa 3 chóp đuôi")
	BT.run(w, 3)
	t.near(fake.pos.x, float(Grid.W * Grid.TILE) - b.pos.x, 1.0, "bản giả đối xứng qua trục giữa")
	t.check(absf(b.pos.x - float(Grid.W * Grid.TILE) * 0.5) >= 47.0, "bản thật cách trục ≥ 48")
	var hit_before := BT.of_type(BT.run(w, 1), Events.PLAYER_HIT).size()
	t.eq(hit_before, 0, "bản giả không đánh")
	var n0 := w.enemy_bullets.count
	w.damage_enemy(fake, 5.0, false, "dan", fake.pos, 0)
	t.check(not fake.alive, "trúng đòn thì tan")
	t.eq(w.enemy_bullets.count - n0, 4, "nổ 4 viên lửa cáo")
	for i in range(n0, w.enemy_bullets.count):
		t.near(w.enemy_bullets.damage[i], 10.0, 0.001, "viên nổ 10")
		t.eq(w.enemy_bullets.kind[i], 1, "lửa cáo loại B")
	# Bản giả không bị bắn: tan sau 6 s.
	var w2 := world_at(10, 7)
	run_until_attack(w2, "C")
	BT.run(w2, World.steps(0.4) + 2)
	var ai2 := cao_ai(w2)
	t.eq(ai2.decoys.size(), 1, "có bản giả")
	BT.run(w2, World.steps(6.0))
	t.eq(ai2.decoys.size(), 0, "hết 6 s bản giả tan")
	return true


func test_cao_khong_ra_don_luc_hoa_rong_va_sau_dap(t: Object) -> bool:
	var w := world_at(10, 8)
	run_until_attack(w, "A")
	var ai := cao_ai(w)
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
	t.check(not began_while, "không ra đòn mới lúc người chơi là rồng")
	t.check(first_after >= World.steps(1.2), "đòn đầu sau khi đáp ≥ 1,2 s (%d bước)" % first_after)
	return true


func test_cao_tat_dinh(t: Object) -> bool:
	var hs: Array = []
	for k in 2:
		var w := world_at(10, 9, false)
		for i in 60 * 30:
			var a := float(i) * 0.01
			w.step(InputFrame.new(Vector2(cos(a), sin(a * 1.3))))
		hs.append(w.state_hash())
	t.eq(hs[0], hs[1], "cùng seed + nhập → cùng băm")
	var w2 := world_at(10, 9)
	BT.run(w2, 200)
	var h := w2.state_hash()
	cao_ai(w2).stage_steps += 1
	t.check(w2.state_hash() != h, "trạng thái AI có trong băm")
	return true


# ---------------------------------------------------------------- Hồ Tinh: 9 đốt, pha

func test_phong_20_chuong_2_co_ho_tinh(t: Object) -> bool:
	var w := world_at(20)
	var b := w.get_boss()
	t.check(b != null and b.kind == "ho_tinh", "phòng 20 chương 2 là Hồ Tinh")
	if b == null:
		return true
	t.check(not b.sub_boss, "trùm chương")
	t.near(b.hp_max, 5500.0, 0.001, "máu 5.500")
	t.eq(b.chain.size(), 28, "thân + 27 đốt đuôi")
	var ai := ho_ai(w)
	t.eq(ai.tails_left, 9, "9 đuôi")
	t.eq(ai.seg_bounds.size(), 10, "10 ranh đốt")
	t.eq(ai.bar_marks().size(), 8, "HUD: 8 vạch chia")
	t.near(ai.bar_marks()[0], 8.0 / 9.0, 0.001, "vạch đầu ở 8/9")
	var w2 := world_at(20, 1, true)
	t.near(w2.get_boss().hp_max, 8800.0, 0.001, "Ác Mộng 8.800")
	return true


func test_ho_tinh_mat_dot_rung_duoi_bat_tu_cao_lua(t: Object) -> bool:
	var w := world_at(20, 2)
	var b := w.get_boss()
	var ai := ho_ai(w)
	until_active(w)
	var one := b.hp_max / 9.0
	w.damage_enemy(b, one * 0.5, false, "dan", b.pos, 0)
	t.eq(ai.tails_left, 9, "nửa đốt: chưa rụng")
	var evs: Array[Dictionary] = []
	w.damage_enemy(b, one * 3.0, false, "dan", b.pos, 0)
	evs.append_array(w.take_events())
	t.eq(ai.tails_left, 8, "đòn to vẫn chỉ mất một đốt (kẹp ở ranh)")
	t.near(b.hp, ai.seg_bounds[8], 0.001, "máu dừng đúng ranh 8/9")
	t.check(b.invuln_steps >= World.steps(1.0), "bất tử 1 s khi rụng đuôi")
	w.step(InputFrame.new())
	t.eq(actions(evs, "rung_duoi").size(), 1, "sự kiện rụng đuôi")
	t.eq(int(actions(evs, "rung_duoi")[0]["duoi"]), 8, "còn 8 đuôi")
	var foxes := 0
	for e in w.enemies:
		if e.alive and e.kind == "cao_lua" and e.minion:
			foxes += 1
	if w.rules.enemies.has("cao_lua"):
		t.eq(foxes, 1, "rơi 1 Cáo Lửa")
	var hidden := 0
	for k in range(1, b.chain.size()):
		if b.chain.enabled[k] == 0:
			hidden += 1
	t.eq(hidden, 3, "một đuôi (3 đốt) ẩn")
	# Tối đa 3 Cáo Lửa sống.
	if w.rules.enemies.has("cao_lua"):
		for k in 4:
			until_active(w)
			w.damage_enemy(b, one * 1.01, false, "dan", b.pos, 0)
		foxes = 0
		for e in w.enemies:
			if e.alive and e.kind == "cao_lua":
				foxes += 1
		t.check(foxes <= 3, "tối đa 3 Cáo Lửa (có %d)" % foxes)
	return true


func test_ho_tinh_doi_pha_dung_luc_rung_duoi_3_va_6(t: Object) -> bool:
	var w := world_at(20, 3)
	var b := w.get_boss()
	var ai := ho_ai(w)
	var one := b.hp_max / 9.0
	for k in 3:
		until_active(w)
		w.damage_enemy(b, one * 1.5, false, "dan", b.pos, 0)
	t.eq(ai.tails_left, 6, "mất 3 đốt → 6 đuôi")
	t.eq(b.phase, 2, "pha 2 khi còn 6 đuôi")
	for k in 3:
		until_active(w)
		w.damage_enemy(b, one * 1.5, false, "dan", b.pos, 0)
	t.eq(ai.tails_left, 3, "3 đuôi")
	t.eq(b.phase, 3, "pha 3 khi còn 3 đuôi")
	for k in 3:
		until_active(w)
		w.damage_enemy(b, one * 1.5, false, "dan", b.pos, 0)
	t.check(not b.alive, "đốt cuối hết là chết")
	return true


func test_ho_tinh_chu_ky_ba_pha(t: Object) -> bool:
	for nm: bool in [false, true]:
		var w := world_at(20, 4, nm, true)
		t.eq(sequence(w, 4), ["A", "B", "A", "C"], "pha 1 (Ác Mộng %s)" % str(nm))
		to_phase(w, 2)
		t.eq(sequence(w, 4, 60 * 60), ["D", "A", "E", "B"], "pha 2")
		to_phase(w, 3)
		t.eq(sequence(w, 4, 60 * 60), ["A", "F", "C", "B"], "pha 3")
	return true


# ---------------------------------------------------------------- Hồ Tinh: đòn

func test_ho_tinh_b_mong_vuot_quat_5_vien(t: Object) -> bool:
	var w := world_at(20, 5)
	t.check(not run_until_attack(w, "B").is_empty(), "tới B")
	var tl := boss_tels(w)
	t.eq(tl.size(), 5, "5 vạch theo đường viên")
	t.near(tl[0].time_total, BossBase.tele_seconds(World.steps(0.5)), 0.0001, "giơ vuốt 0,5 s")
	var n0 := w.enemy_bullets.count
	var spawned := 0
	for e in BT.of_type(BT.run(w, World.steps(0.5)), Events.BULLET_SPAWNED, "enemy"):
		spawned += int(e["count"])
	t.eq(spawned, 5, "quạt 5 viên")
	if w.enemy_bullets.count > n0:
		t.near(w.enemy_bullets.vel[n0].length(), w.enemy_bullet_speed(100.0, true), 0.01, "100 px/s")
		t.near(w.enemy_bullets.damage[n0], 15.0, 0.001, "15")
	return true


func test_ho_tinh_c_vo_24(t: Object) -> bool:
	var w := world_at(20, 6)
	run_until_attack(w, "A")
	run_until_attack(w, "A")
	var ai := ho_ai(w)
	while ai.current != "":
		w.step(InputFrame.new())
	_line_up(w)
	t.check(not run_until_attack(w, "C").is_empty(), "tới C")
	var tl := boss_tels(w)
	t.eq(tl.size(), 1, "một vạch")
	if tl.is_empty():
		return true
	t.near(tl[0].time_total, BossBase.tele_seconds(World.steps(0.6)), 0.0001, "vạch 0,6 s")
	var b := w.get_boss()
	w.player.pos = b.pos + tl[0].dir * minf(60.0, tl[0].length * 0.5)
	var hit := {}
	for i in 60 * 3:
		for e in BT.of_type(w.step(InputFrame.new()), Events.PLAYER_HIT):
			if hit.is_empty():
				hit = e
	t.check(not hit.is_empty(), "vồ trúng")
	if not hit.is_empty():
		t.eq(int(hit["amount"]), 24, "vồ 24")
		t.eq(str(hit["attack"]), "vo", "id đòn vo")
	return true


func test_ho_tinh_d_ba_bong_ban_that_co_lua(t: Object) -> bool:
	var w := world_at(20, 7, false, true)
	to_phase(w, 2)
	t.check(not run_until_attack(w, "D").is_empty(), "tới D")
	var ai := ho_ai(w)
	var b := w.get_boss()
	BT.run(w, World.steps(0.6))
	t.check(ai.human, "hóa người sau 0,6 s khói")
	var cs := ai.copies(b, w)
	t.eq(cs.size(), 3, "3 bóng người")
	for i in cs.size():
		for j in range(i + 1, cs.size()):
			t.check(cs[i].pos.distance_to(cs[j].pos) >= 96.0 - 0.01, "cách nhau ≥ 96 px")
	t.check(ai.tail_fire and ai.tails_hidden, "bản thật: đuôi ẩn, lộ lửa cáo")
	t.eq(ai.fire_points(b).size(), 1, "một chỗ lửa sau lưng")
	t.near(b.chain.contact[0], 0.0, 0.0001, "bóng người chạm 0")
	t.eq(ai.hinh, "nguoi", "tư thế nguoi cho view")
	for k in range(1, cs.size()):
		t.check(bool(cs[k].vars.get("gia", false)), "bản giả vars.gia")
		t.eq(cs[k].kind, "ho_tinh_gia", "kind ho_tinh_gia")
		t.near(cs[k].radius, b.chain.radius[0], 0.001, "bản giả cùng hb bản thật")
	# Loạt quạt đầu: sau 1 s, mỗi bản 3 viên.
	var n0 := w.enemy_bullets.count
	var got := 0
	for i in World.steps(1.0) + 1:
		for e in BT.of_type(w.step(InputFrame.new()), Events.BULLET_SPAWNED, "enemy"):
			got += int(e["count"])
	t.eq(got, 9, "3 bản × 3 viên")
	t.check(w.enemy_bullets.count >= n0, "đạn còn trên màn")
	return true


func test_ho_tinh_d_ban_gia_hoi_1_phan_tram_khong_qua_dot(t: Object) -> bool:
	var w := world_at(20, 8, false, true)
	to_phase(w, 2)
	run_until_attack(w, "D")
	BT.run(w, World.steps(0.6) + 1)
	var ai := ho_ai(w)
	var b := w.get_boss()
	var cs := ai.copies(b, w)
	t.eq(cs.size(), 3, "có 3 bản")
	if cs.size() < 3:
		return true
	# Máu đang ở ranh trên đốt 6 (vừa đổi pha) → hồi 0 (không vượt ranh).
	var top := ai.seg_bounds[ai.tails_left]
	t.near(b.hp, top, 0.5, "đầu pha 2: máu ở ranh trên đốt")
	var n0 := w.enemy_bullets.count
	w.damage_enemy(cs[1], 5.0, false, "dan", cs[1].pos, 0)
	t.check(not cs[1].alive, "bản giả tan")
	t.check(w.enemy_bullets.count - n0 >= 4, "nổ 4 viên")
	t.near(b.hp, top, 0.001, "không hồi quá ranh trên đốt")
	# Trừ 500 máu rồi bắn bản giả kia → hồi đúng 1% = 55.
	b.hp -= 500.0
	var before := b.hp
	w.take_events()
	w.damage_enemy(cs[2], 5.0, false, "dan", cs[2].pos, 0)
	var evs := w.take_events()
	t.near(b.hp - before, 55.0, 0.001, "hồi 1% máu tối đa")
	t.eq(actions(evs, "hoi_mau").size(), 1, "sự kiện hoi_mau")
	return true


func test_ho_tinh_d_ban_that_trung_3_don_thi_het(t: Object) -> bool:
	var w := world_at(20, 9, false, true)
	to_phase(w, 2)
	run_until_attack(w, "D")
	BT.run(w, World.steps(0.6) + 1)
	var ai := ho_ai(w)
	var b := w.get_boss()
	t.check(ai.human, "đang hóa người")
	for k in 3:
		w.damage_enemy(b, 1.0, false, "dan", b.pos, 0)
	BT.run(w, 2)
	t.check(ai.human, "3 viên cùng một loạt = 1 đòn: vẫn hóa người")
	for k in 2:
		BT.run(w, World.steps(0.3))
		w.damage_enemy(b, 1.0, false, "dan", b.pos, 0)
	BT.run(w, 2)
	t.check(not ai.human, "bản thật trúng 3 đòn → hiện hình")
	t.eq(ai.decoys.size(), 0, "bản giả tan")
	t.near(b.chain.contact[0], 14.0, 0.001, "chạm thân về 14")
	# Không bị bắn: hết 6 s.
	var w2 := world_at(20, 9, false, true)
	to_phase(w2, 2)
	run_until_attack(w2, "D")
	var ai2 := ho_ai(w2)
	var n := 0
	BT.run(w2, World.steps(0.6) + 1)
	while ai2.human and n < 60 * 12:
		w2.step(InputFrame.new())
		n += 1
	t.check(absi(n - World.steps(6.0)) <= 2, "hóa người 6 s (%d bước)" % n)
	return true


func test_ho_tinh_e_mua_lua_6_vong(t: Object) -> bool:
	var w := world_at(20, 10, false)
	to_phase(w, 2)
	run_until_attack(w, "A")
	clear_minions(w)
	w.player.pos = Vector2(128, 330)
	t.check(not run_until_attack(w, "E").is_empty(), "tới E")
	clear_minions(w)
	var tl := boss_tels(w)
	t.eq(tl.size(), 6, "6 vòng")
	var on_player := 0
	for x in tl:
		t.eq(x.kind, Telegraph.RING, "vòng")
		t.near(x.radius, 14.0, 0.001, "bán kính 14")
		t.near(x.time_total, BossBase.tele_seconds(World.steps(0.8)), 0.0001, "0,8 s")
		if x.pos.distance_to(w.player.pos) < 0.5:
			on_player += 1
	t.eq(on_player, 1, "một vòng ngay chỗ người chơi")
	var hits: Array[Dictionary] = []
	for i in World.steps(0.8) + 2:
		hits.append_array(BT.of_type(w.step(InputFrame.new()), Events.PLAYER_HIT))
	t.eq(hits.size(), 1, "đứng yên trúng một lần")
	if not hits.is_empty():
		t.eq(int(hits[0]["amount"]), 20, "lửa rơi 20")
	return true


func test_ho_tinh_pha_3_nuoc_dang_va_bao_lua(t: Object) -> bool:
	var w := world_at(20, 11, false, true)
	to_phase(w, 3)
	var ai := ho_ai(w)
	var b := w.get_boss()
	t.check(ai.flood_on, "pha 3: nước dâng")
	t.eq(ai.flood_cols, 1, "cột 1 ngập ngay")
	var g := w.grid
	var wet := 0
	for y in Grid.H:
		if g.tile(Vector2i(1, y)) == Grid.SHALLOW:
			wet += 1
	t.check(wet >= 10, "cột 1 bên trái thành nước nông (%d ô)" % wet)
	t.check(g.tile(Vector2i(Grid.W - 2, 12)) == Grid.SHALLOW or g.tile(Vector2i(Grid.W - 2, 12)) == Grid.WALL, "cột 1 bên phải")
	BT.run(w, World.steps(7.0))
	t.eq(ai.flood_cols, 2, "7 s sau: cột 2")
	BT.run(w, World.steps(7.0) * 2)
	t.eq(ai.flood_cols, 3, "tối đa 3 cột")
	t.check(g.tile(Vector2i(4, 12)) != Grid.SHALLOW, "cột 4 vẫn khô (sàn khô 8/14)")
	# Hồ Tinh trong nước nhận ×1,2.
	b.pos = Grid.cell_center(Vector2i(2, 12))
	t.near(ai.damage_factor(b, w, b.pos), 1.2, 0.0001, "trong nước ×1,2")
	b.pos = Grid.cell_center(Vector2i(7, 12))
	t.near(ai.damage_factor(b, w, b.pos), 1.0, 0.0001, "trên cạn ×1")
	# Bão lửa: tụ 0,8 s rồi 2 nhánh × 20 viên trong 3 s.
	var w2 := world_at(20, 12, false, true)
	to_phase(w2, 3)
	t.check(not run_until_attack(w2, "F").is_empty(), "tới F")
	var tl := boss_tels(w2)
	t.eq(tl.size(), 1, "vòng tụ lửa")
	t.near(tl[0].time_total, BossBase.tele_seconds(World.steps(0.8)), 0.0001, "tụ 0,8 s")
	var shots := 0
	var ai2 := ho_ai(w2)
	var guard := 0
	while ai2.current == "F" and guard < 60 * 6:
		for e in BT.of_type(w2.step(InputFrame.new()), Events.BULLET_SPAWNED, "enemy"):
			shots += int(e["count"])
		guard += 1
	t.check(shots >= 38 and shots <= 45, "bão lửa ~40 viên (%d), trần 45" % shots)
	return true


func test_ho_tinh_ac_mong_g_2_cao_lua_moi_duoi(t: Object) -> bool:
	var w := world_at(20, 13, true)
	if not w.rules.enemies.has("cao_lua"):
		print("    test_ho_tinh_ac_mong_g: chưa có quái cao_lua — bỏ qua")
		return true
	var b := w.get_boss()
	until_active(w)
	w.damage_enemy(b, b.hp_max / 9.0 * 1.2, false, "dan", b.pos, 0)
	var foxes := 0
	for e in w.enemies:
		if e.alive and e.kind == "cao_lua":
			foxes += 1
	t.eq(foxes, 2, "Ác Mộng: mỗi đuôi rụng 2 Cáo Lửa")
	for k in 3:
		until_active(w)
		w.damage_enemy(b, b.hp_max / 9.0 * 1.2, false, "dan", b.pos, 0)
	foxes = 0
	for e in w.enemies:
		if e.alive and e.kind == "cao_lua":
			foxes += 1
	t.check(foxes <= 4, "tối đa 4 (%d)" % foxes)
	return true


## Luật đọc được lúc chạy (02 §5.1): mọi báo trước của trùm không mờ, ≥ 0,45 s; đòn > 15 trúng người chơi thì có báo trước vừa hết giờ.
func test_luat_bao_truoc_luc_chay_c2(t: Object) -> bool:
	for room: int in [10, 20]:
		for nm: bool in [false, true]:
			var w := world_at(room, 21, nm)
			var b := w.get_boss()
			var seen := {}
			for i in 60 * 70:
				if room == 20 and i == 60 * 25:
					w.damage_enemy(b, b.hp_max * 0.35, false, "dan", b.pos, 0)
				if room == 20 and i == 60 * 45:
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
					if str(e["source"]) in ["vo_cheo", "vo", "mua_lua"]:
						var ok := false
						for x in before:
							if x.time_left <= World.DT * 1.01:
								ok = true
						t.check(ok, "phòng %d: %s %d trúng mà không có báo trước vừa hết giờ" % [room, str(e["source"]), int(e["amount"])])
				if not b.alive:
					break
			t.check(seen.size() >= 5, "phòng %d: thấy %d báo trước" % [room, seen.size()])
			t.check(w.enemy_bullets.count <= 45, "trần đạn 45")
	return true


func test_ho_tinh_bot_goal_ve_ban_that(t: Object) -> bool:
	var w := world_at(20, 14, false, true)
	to_phase(w, 2)
	run_until_attack(w, "D")
	BT.run(w, World.steps(0.6) + 1)
	var ai := ho_ai(w)
	var b := w.get_boss()
	var g := ai.bot_goal(b, w)
	t.check(g.is_finite(), "lúc hóa người có gợi ý chỗ đứng")
	var cs := ai.copies(b, w)
	for k in range(1, cs.size()):
		t.check(g.distance_to(b.pos) < g.distance_to(cs[k].pos), "gợi ý gần bản thật hơn bản giả")
	ai._end_human(b, w)
	t.check(not ai.bot_goal(b, w).is_finite(), "ngoài lúc hóa người: không gợi ý")
	return true


func test_ho_tinh_tat_dinh_va_tai_lai(t: Object) -> bool:
	var hs: Array = []
	for k in 2:
		var w := world_at(20, 15, false)
		for i in 60 * 30:
			if i == 60 * 10:
				w.damage_enemy(w.get_boss(), 3000.0, false, "dan", w.get_boss().pos, 0)
			var a := float(i) * 0.01
			w.step(InputFrame.new(Vector2(cos(a), sin(a * 1.3))))
		hs.append(w.state_hash())
	t.eq(hs[0], hs[1], "cùng seed + nhập → cùng băm")
	var w2 := world_at(20, 16)
	var snap := w2.room_snapshot.duplicate(true)
	for i in 60 * 20:
		w2.step(InputFrame.new(Vector2(sin(i * 0.01), 0.3)))
	var r := World.new()
	r.restore(str_to_var(var_to_str(snap)), rules_c2())
	r.take_events()
	BT.pacify(r)
	r.player.hp_max = 1000000
	r.player.hp = 1000000
	for i in 60 * 20:
		r.step(InputFrame.new(Vector2(sin(i * 0.01), 0.3)))
	t.eq(r.state_hash(), w2.state_hash(), "tải lại đầu phòng trùm → cùng băm")
	return true
