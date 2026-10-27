extends RefCounted
## Test hành vi 5 quái chương 1 + Ốc Con (luồng B, docs/03 §2.1, 02 §4.4, §5, §8): Cua Đá (`khien`), Sứa Lửa (`bay` + `ban_toa`),
## Cá Kiếm (`huc`), Ốc Mượn Hồn (`tach`), Ốc Con (`lao`); Chậm/Trói cho mọi AI; tất định. Tôm Binh: test_ai_ban_thang.gd.

const BT := preload("res://tests/test_ai_ban_thang.gd")


# ---------------------------------------------------------------- tiện ích

## Quái thật (có AI), đã hiện xong (cả trễ đòn đầu), máu lớn. `overrides` ghi đè tham_so_ai (bản sao riêng) trước setup.
static func spawn(w: World, kind: String, p: Vector2, elite: bool = false, overrides: Dictionary = {}) -> Enemy:
	var e := Spawner.make_enemy(w, kind, p, elite)
	if not overrides.is_empty():
		for a in e.ai:
			var ps: Dictionary = a.params.duplicate(true)
			ps.merge(overrides, true)
			a.params = ps
	w.add_enemy(e)
	e.spawn_steps = 0
	e.first_attack_steps = 0   # sẵn đòn (sandbox ở phòng 1; trễ đòn đầu: test_ai_ban_thang::test_tre_don_dau_phong_som)
	e.hp_max = 100000.0
	e.hp = e.hp_max
	w.take_events()
	return e


## World thử không bất tử (đo sát thương nhận), người chơi không bắn, máu rất lớn.
static func vulnerable(seed_v: int = 1, extra_rows: Dictionary = {}) -> World:
	var w := BT.sandbox(seed_v, {"go_loi": {}}, extra_rows)
	BT.pacify(w)
	w.player.hp_max = 100000
	w.player.hp = 100000
	return w


static func ai_of(e: Enemy, cls: Variant) -> EnemyAI:
	for a in e.ai:
		if is_instance_of(a, cls):
			return a
	return null


static func telegraphs_of(w: World, uid: int) -> Array[Telegraph]:
	var out: Array[Telegraph] = []
	for t in w.telegraphs:
		if t.owner_uid == uid:
			out.append(t)
	return out


# ---------------------------------------------------------------- dữ liệu

## Bảng 03 §2.1 (số phòng 1) + kiểu AI + neo khung khớp assets/khung_hinh.json (luồng D).
func test_quai_chuong_1_dung_bang(t: Object) -> bool:
	var rules := RulesData.get_default()
	var table := {
		"tom_binh": [6, 30, 8, 8, 30, 1, "ban_thang", false],
		"cua_da": [8, 80, 12, 10, 28, 2, "khien", false],
		"sua_lua": [6, 40, 8, 8, 20, 2, ["bay", "ban_toa"], true],
		"ca_kiem": [6, 45, 15, null, 40, 2, "huc", false],
		"oc_muon_hon": [7, 50, 10, null, 24, 2, "tach", false],
		"oc_con": [4, 12, 6, null, 50, null, "lao", false],
	}
	for id: String in table:
		var exp: Array = table[id]
		t.check(rules.enemies.has(id), "quai.json có %s" % id)
		if not rules.enemies.has(id):
			continue
		var row: Dictionary = rules.enemies[id]
		t.eq(int(row["hb"]), exp[0], "%s HB" % id)
		t.eq(int(row["mau"]), exp[1], "%s máu" % id)
		t.eq(int(row["cham"]), exp[2], "%s chạm" % id)
		t.check((row["dan"] == null) == (exp[3] == null) and (exp[3] == null or int(row["dan"]) == exp[3]), "%s đạn" % id)
		t.eq(int(row["toc"]), exp[4], "%s tốc" % id)
		t.check((row["gia"] == null) == (exp[5] == null) and (exp[5] == null or int(row["gia"]) == exp[5]), "%s giá" % id)
		t.eq(row["ai"], exp[6], "%s kiểu AI" % id)
		t.eq(bool(row["bay"]), exp[7], "%s bay" % id)
		t.eq(int(row["chuong"]), 1, "%s chương 1" % id)
	var ps_cua: Dictionary = rules.enemies["cua_da"]["tham_so_ai"]
	t.near(float(ps_cua["he_so_vo"]), 0.6, 0.0001, "Cua Đá vỏ ×0,6")
	t.near(float(ps_cua["chu_ky"]), 4.0, 0.0001, "Cua Đá mỗi 4 s")
	t.near(float(ps_cua["mo_vo"]), 1.0, 0.0001, "giơ càng 1 s")
	t.near(float(ps_cua["toc_dan"]), 80.0, 0.0001, "đạn 80 px/s")
	var ps_sua: Dictionary = rules.enemies["sua_lua"]["tham_so_ai"]
	t.near(float(ps_sua["chu_ky"]), 3.5, 0.0001, "Sứa mỗi 3,5 s")
	t.near(float(ps_sua["bao_truoc"]), 0.6, 0.0001, "sáng 0,6 s")
	t.eq(int(ps_sua["so_vien"]), 8, "8 viên")
	t.near(float(ps_sua["toc_dan"]), 70.0, 0.0001, "70 px/s")
	var ps_ca: Dictionary = rules.enemies["ca_kiem"]["tham_so_ai"]
	t.near(float(ps_ca["bao_truoc"]), 0.6, 0.0001, "Cá Kiếm vạch 0,6 s")
	t.near(float(ps_ca["toc_huc"]), 200.0, 0.0001, "húc 200 px/s")
	t.near(float(ps_ca["dai_huc"]), 120.0, 0.0001, "dài 120 px")
	t.near(float(ps_ca["choang"]), 0.8, 0.0001, "choáng 0,8 s")
	t.near(float(ps_ca["nghi"]), 1.5, 0.0001, "nghỉ 1,5 s")
	var ps_oc: Dictionary = rules.enemies["oc_muon_hon"]["tham_so_ai"]
	t.eq(str(ps_oc["con"]), "oc_con", "tách ra Ốc Con")
	t.eq(int(ps_oc["so_con"]), 2, "2 con")
	# Neo khung (khung_hinh.json là nguồn, quai.json chép lại vì lõi không đọc assets/).
	var sheet: Variant = RulesData.read_json("res://assets/khung_hinh.json")
	if sheet is Dictionary:
		for id: String in ["cua_da", "sua_lua", "ca_kiem", "oc_muon_hon", "oc_con"]:
			var meta: Dictionary = (sheet as Dictionary).get("quai/c1_%s.png" % id, {})
			var ps: Dictionary = rules.enemies[id]["tham_so_ai"]
			t.check(not meta.is_empty(), "khung_hinh.json có quai/c1_%s.png" % id)
			if meta.is_empty():
				continue
			t.eq(ps.get("tam"), meta.get("tam"), "%s tam khớp khung_hinh" % id)
			t.eq(ps.get("khung"), meta.get("khung"), "%s khung khớp khung_hinh" % id)
			if meta.has("neo_ban"):
				t.eq(ps.get("neo_ban"), meta.get("neo_ban"), "%s neo_ban khớp" % id)
			if meta.has("neo_ban_ds"):
				t.eq(ps.get("neo_ban_ds"), meta.get("neo_ban_ds"), "%s neo_ban_ds khớp" % id)
	return true


func test_ai_loaded(t: Object) -> bool:
	var w := BT.sandbox()
	var cls := {"cua_da": [ShellAI], "sua_lua": [FlyAI, BurstAI], "ca_kiem": [ChargeAI], "oc_muon_hon": [SplitAI], "oc_con": [RushAI]}
	for id: String in cls:
		var e := Spawner.make_enemy(w, id, Vector2(100, 100), false)
		t.eq(e.ai.size(), (cls[id] as Array).size(), "%s số AI" % id)
		for i in e.ai.size():
			t.check(is_instance_of(e.ai[i], cls[id][i]), "%s AI %d đúng lớp" % [id, i])
	var oc := Spawner.make_enemy(w, "oc_con", Vector2(100, 100), true)
	t.check(oc.minion and not oc.elite, "Ốc Con là quái phụ, không bao giờ Tinh Anh (02 §8)")
	return true


# ---------------------------------------------------------------- Cua Đá

func test_cua_da_vo_va_gio_cang(t: Object) -> bool:
	var w := vulnerable(3)
	var e := spawn(w, "cua_da", Vector2(136, 200))
	var ai := ai_of(e, ShellAI) as ShellAI
	t.near(w._target_factor(e, e.pos, 0), 0.6, 0.0001, "vỏ đóng: V = 0,6")
	ai.timer = 1
	var evs := BT.run(w, 1)
	t.check(ai.is_open(), "hết hồi → giơ càng")
	t.eq(e.anim, "windup", "khung giơ càng")
	t.near(w._target_factor(e, e.pos, 0), 1.0, 0.0001, "giơ càng: mất giáp, V = 1")
	var tels := telegraphs_of(w, e.uid)
	t.eq(tels.size(), 2, "hai vạch mờ (hai bên)")
	var dirs_x := []
	for tl in tels:
		t.check(tl.soft, "vạch ngắm mờ (đạn ≤ 15)")
		t.check(absf(tl.dir.y) < 0.0001, "vạch nằm ngang")
		dirs_x.append(signf(tl.dir.x))
	dirs_x.sort()
	t.eq(dirs_x, [-1.0, 1.0], "một vạch trái, một vạch phải")
	var start := w.step_index - 1
	var pos0 := e.pos
	evs = BT.run(w, 59)
	t.check(e.pos.distance_to(pos0) < 0.01, "đứng yên suốt lúc giơ càng")
	t.check(ai.is_open(), "còn giơ càng ở bước 59")
	evs.append_array(BT.run(w, 11))
	var shots := BT.of_type(evs, Events.BULLET_SPAWNED, "enemy")
	t.eq(shots.size(), 2, "bắn đúng 2 viên mỗi lần giơ càng")
	if shots.size() == 2:
		t.eq(int(shots[0]["step"]) - start, 30, "bắn 0,5 s sau khi giơ càng (≥ 0,45 s báo)")
	t.check(not ai.is_open(), "hạ càng sau 1 s")
	t.near(w._target_factor(e, e.pos, 0), 0.6, 0.0001, "lại có giáp")
	# Hai viên bay ngang ngược chiều 80 px/s, sát thương = dan × phòng.
	var vx := []
	for i in w.enemy_bullets.count:
		var v := w.enemy_bullets.vel[i]
		t.near(v.length(), 80.0, 0.01, "tốc đạn 80")
		t.check(absf(v.y) < 0.001, "đạn bay ngang")
		vx.append(signf(v.x))
		t.near(w.enemy_bullets.damage[i], e.bullet_damage, 0.0001, "sát thương viên = bullet_damage")
	vx.sort()
	t.eq(vx, [-1.0, 1.0], "ra hai bên")
	return true


func test_cua_da_chu_ky_4s_va_bo_ve_phia_nguoi_choi(t: Object) -> bool:
	var w := BT.sandbox(4)
	BT.pacify(w)
	var e := spawn(w, "cua_da", Vector2(136, 80))
	var ai := ai_of(e, ShellAI) as ShellAI
	ai.timer = 10
	var d0 := e.pos.distance_to(w.player.pos)
	var evs := BT.run(w, 60 * 9)
	var opens: Array = []
	for ev in BT.of_type(evs, Events.TELEGRAPH_STARTED):
		if int(ev["owner"]) == e.uid:
			if opens.is_empty() or int(ev["step"]) != int(opens[opens.size() - 1]):
				opens.append(int(ev["step"]))
	t.check(opens.size() >= 2, "giơ càng nhiều lần (%d)" % opens.size())
	for i in range(1, opens.size()):
		t.eq(int(opens[i]) - int(opens[i - 1]), 240, "chu kỳ 4 s")
	t.check(e.pos.distance_to(w.player.pos) < d0 - 60.0, "bò lại gần người chơi (%.0f → %.0f)" % [d0, e.pos.distance_to(w.player.pos)])
	return true


func test_cua_da_tinh_anh_them_vien(t: Object) -> bool:
	var w := vulnerable(5)
	var e := spawn(w, "cua_da", Vector2(136, 200), true)
	(ai_of(e, ShellAI) as ShellAI).timer = 1
	var evs := BT.run(w, 40)
	t.eq(BT.of_type(evs, Events.BULLET_SPAWNED, "enemy").size(), 4, "Tinh Anh: mỗi bên +1 viên quạt (4 viên)")
	var flat := 0
	for i in w.enemy_bullets.count:
		if absf(w.enemy_bullets.vel[i].y) < 0.001:
			flat += 1
	t.eq(flat, 2, "mỗi bên vẫn có một viên đúng phương ngang")
	return true


# ---------------------------------------------------------------- Sứa Lửa

func test_sua_lua_sang_roi_no_8_vien(t: Object) -> bool:
	var w := vulnerable(6)
	var e := spawn(w, "sua_lua", Vector2(136, 300))
	var burst := ai_of(e, BurstAI) as BurstAI
	burst.timer = 1
	BT.run(w, 1)
	t.eq(e.anim, "windup", "sáng lên")
	t.check(bool(e.vars.get("dung", false)), "đứng yên khi sáng")
	var tels := telegraphs_of(w, e.uid)
	t.eq(tels.size(), 1, "một vòng báo trước")
	if tels.size() == 1:
		t.eq(tels[0].kind, Telegraph.RING, "vòng")
		t.check(tels[0].soft, "vòng mờ (đạn ≤ 15)")
	var start := w.step_index - 1
	var p0 := e.pos
	var evs := BT.run(w, 36)
	t.check(e.pos.distance_to(p0) < 0.01, "không trôi trong lúc sáng")
	var shots := BT.of_type(evs, Events.BULLET_SPAWNED, "enemy")
	t.eq(shots.size(), 8, "nổ 8 viên")
	if not shots.is_empty():
		t.eq(int(shots[0]["step"]) - start, 36, "nổ 0,6 s sau khi sáng")
	var angles := []
	for i in w.enemy_bullets.count:
		t.near(w.enemy_bullets.vel[i].length(), 70.0, 0.01, "70 px/s")
		angles.append(fposmod(w.enemy_bullets.vel[i].angle(), TAU))
	angles.sort()
	for i in range(1, angles.size()):
		t.near(float(angles[i]) - float(angles[i - 1]), TAU / 8.0, 0.001, "đều quanh vòng tròn")
	t.check(not bool(e.vars.get("dung", true)), "nổ xong lại trôi")
	return true


func test_sua_lua_chu_ky_va_tinh_anh(t: Object) -> bool:
	var w := BT.sandbox(7)
	BT.pacify(w)
	var e := spawn(w, "sua_lua", Vector2(60, 100))
	(ai_of(e, BurstAI) as BurstAI).timer = 5
	var evs := BT.run(w, 60 * 8)
	var steps_fired := []
	for ev in BT.of_type(evs, Events.BULLET_SPAWNED, "enemy"):
		if steps_fired.is_empty() or int(steps_fired[steps_fired.size() - 1]) != int(ev["step"]):
			steps_fired.append(int(ev["step"]))
	t.check(steps_fired.size() >= 2, "nổ nhiều lần")
	for i in range(1, steps_fired.size()):
		t.eq(int(steps_fired[i]) - int(steps_fired[i - 1]), 210, "mỗi 3,5 s")
	var w2 := vulnerable(7)
	var e2 := spawn(w2, "sua_lua", Vector2(136, 300), true)
	(ai_of(e2, BurstAI) as BurstAI).timer = 1
	var evs2 := BT.run(w2, 40)
	t.eq(BT.of_type(evs2, Events.BULLET_SPAWNED, "enemy").size(), 12, "Tinh Anh +4 viên tỏa tròn (02 §8)")
	return true


## Bay qua nước sâu (người đi bộ không qua được), lượn sin, dừng tiến khi còn ~40 px.
func test_sua_lua_bay_qua_nuoc_va_luon(t: Object) -> bool:
	var rows := {}
	for y in range(10, 15):
		rows[y] = "#~~~~~~~~~~~~~~#"
	var w := BT.sandbox(8, {}, rows)
	BT.pacify(w)
	var e := spawn(w, "sua_lua", Vector2(136, 60))
	(ai_of(e, BurstAI) as BurstAI).timer = 100000
	var min_x := INF
	var max_x := -INF
	var crossed := false
	for i in 60 * 22:
		BT.run(w, 1)
		if e.pos.y > 240.0:
			crossed = true
		if e.pos.y > 140.0 and e.pos.y < 230.0:
			min_x = minf(min_x, e.pos.x)
			max_x = maxf(max_x, e.pos.x)
		if i % 30 == 0 and w.grid.circle_blocked(e.pos, e.radius - 0.01, true):
			t.check(false, "lấn tường ở %s" % str(e.pos))
	t.check(crossed, "bay qua dải nước tới người chơi")
	t.check(max_x - min_x > 4.0, "lượn sin ngang (%.1f px)" % (max_x - min_x))
	var d := e.pos.distance_to(w.player.pos)
	t.check(d <= 40.0 + 12.0 and d >= 20.0, "lơ lửng cách người chơi ~40 px (%.1f)" % d)
	return true


# ---------------------------------------------------------------- Cá Kiếm

func test_ca_kiem_vach_huc_dung_so(t: Object) -> bool:
	var w := vulnerable(9)
	w.player.pos = Vector2(136, 300)
	var e := spawn(w, "ca_kiem", Vector2(136, 200))
	var ai := ai_of(e, ChargeAI) as ChargeAI
	ai.timer = 0
	var evs := BT.run(w, 1)
	t.eq(ai.mode, ChargeAI.Mode.NGAM, "trong 120 px, có đường bắn → ngắm")
	var tels := telegraphs_of(w, e.uid)
	t.eq(tels.size(), 1, "một vạch đỏ")
	if tels.size() == 1:
		t.eq(tels[0].kind, Telegraph.LINE, "vạch")
		t.check(not tels[0].soft, "vạch đỏ (không mờ)")
		t.near(tels[0].time_total, 36.5 / 60.0, 0.0001, "0,6 s (+½ bước)")
		t.check(tels[0].dir.is_equal_approx(Vector2.DOWN), "chỉ đúng hướng người chơi")
		t.near(tels[0].length, 120.0 + e.radius, 0.01, "dài = quãng húc + thân")
	var start := w.step_index - 1
	var p_at := w.player.pos
	w.player.pos = Vector2(40, 300)  # người chơi né sang ngang ngay khi thấy vạch
	evs = BT.run(w, 36 + 35)
	var dash := BT.of_type(evs, Events.ENEMY_DASH)
	t.eq(dash.size(), 1, "phát ENEMY_DASH (âm sfx_huc)")
	if dash.size() == 1:
		t.eq(int(dash[0]["step"]) - start, 36, "húc sau 0,6 s")
	t.near(e.pos.y - 200.0, 120.0, 0.5, "húc đúng 120 px theo hướng đã khóa (36 bước × 200 px/s)")
	t.near(e.pos.x, 136.0, 0.01, "không bẻ lái theo người chơi")
	t.eq(ai.mode, ChargeAI.Mode.TIEN, "húc xong → nghỉ")
	t.eq(ai.timer, 90, "nghỉ 1,5 s")
	evs.append_array(BT.run(w, 10))
	t.check(BT.of_type(evs, Events.PLAYER_HIT).is_empty(), "né sang ngang là thoát (%s)" % str(p_at))
	t.eq(e.stun_steps, 0, "không va tường → không choáng")
	return true


## Người chơi đứng trước một cột đá: cá húc xuyên qua chỗ người chơi rồi đâm đá (98 px < 120) → choáng 0,8 s; vạch dừng ở mặt đá.
func test_ca_kiem_dam_tuong_thi_choang(t: Object) -> bool:
	var w := BT.sandbox(10, {}, {11: "#........#.....#", 12: "#........#.....#", 13: "#........#.....#"})
	BT.pacify(w)
	w.player.pos = Vector2(110, 200)
	var e := spawn(w, "ca_kiem", Vector2(40, 200))
	var ai := ai_of(e, ChargeAI) as ChargeAI
	ai.timer = 0
	BT.run(w, 1)
	t.eq(ai.mode, ChargeAI.Mode.NGAM, "ngắm sang phải")
	var tels := telegraphs_of(w, e.uid)
	t.eq(tels.size(), 1, "một vạch")
	if tels.size() == 1:
		t.near(tels[0].length, 144.0 - e.radius - 40.0 + e.radius, 2.01, "vạch dừng ở mặt đá (x = 144)")
	var evs: Array[Dictionary] = []
	var guard := 0
	while e.stun_steps == 0 and guard < 120:
		evs.append_array(BT.run(w, 1))
		guard += 1
	t.eq(BT.of_type(evs, Events.ENEMY_DASH).size(), 1, "đã húc")
	t.near(e.pos.x, 144.0 - e.radius, 0.5, "dừng ở mặt đá (%.1f)" % e.pos.x)
	t.eq(e.stun_steps, 48, "đâm đá → choáng 0,8 s")
	t.eq(e.anim, "stun", "khung choáng")
	var stunned_at := e.pos
	var n := 0
	while e.stun_steps > 0 and n < 200:
		BT.run(w, 1)
		n += 1
		if e.stun_steps > 0 and e.pos.distance_to(stunned_at) > 0.01:
			t.check(false, "choáng mà vẫn dời")
			break
	t.eq(n, 48, "đứng yên đúng 48 bước")
	return true


func test_ca_kiem_cham_khi_huc_trung(t: Object) -> bool:
	var w := vulnerable(11)
	w.player.pos = Vector2(136, 300)
	var e := spawn(w, "ca_kiem", Vector2(136, 200))
	(ai_of(e, ChargeAI) as ChargeAI).timer = 0
	var hp0 := w.player.hp
	var evs := BT.run(w, 80)
	var hits := BT.of_type(evs, Events.PLAYER_HIT)
	t.eq(hits.size(), 1, "đứng yên trên vạch thì bị húc trúng")
	if hits.size() == 1:
		t.eq(str(hits[0]["source"]), "cham:ca_kiem", "nguồn chạm Cá Kiếm")
		t.eq(hp0 - w.player.hp, 15, "chạm 15 (phòng 1)")
	return true


## Choáng do kỹ năng giữa lúc húc (review chéo B): World bỏ lượt AI suốt lúc choáng; hết choáng thì cá **không húc tiếp** phần còn lại
## (vạch đã hết hạn) — về TIEN, nghỉ 1,5 s, `contact_attack` = "cham", không ENEMY_DASH mới, chỉ đi tiến 40 px/s.
func test_ca_kiem_bi_choang_giua_luc_huc_thi_dung_huc(t: Object) -> bool:
	var w := vulnerable(13)
	w.player.pos = Vector2(136, 290)   # ngoài quãng húc 120 px: lượt húc này không trúng
	var e := spawn(w, "ca_kiem", Vector2(136, 150))
	var ai := ai_of(e, ChargeAI) as ChargeAI
	ai.timer = 0
	ai.trigger_range = 200.0
	BT.run(w, 1)
	t.eq(ai.mode, ChargeAI.Mode.NGAM, "ngắm")
	var evs := BT.run(w, 36 + 5)
	t.eq(BT.of_type(evs, Events.ENEMY_DASH).size(), 1, "đã húc")
	t.eq(ai.mode, ChargeAI.Mode.HUC, "đang húc")
	t.eq(e.contact_attack, "huc", "id đòn lúc húc")
	t.check(ai.dash_left > 30.0, "còn quãng húc (%.1f px)" % ai.dash_left)
	t.check(Status.apply_stun(w, e, 0.5), "choáng do kỹ năng")
	var at := e.pos
	var n := 0
	while e.stun_steps > 0 and n < 100:
		BT.run(w, 1)
		n += 1
	t.near(e.pos.distance_to(at), 0.0, 0.01, "choáng thì đứng yên")
	var y0 := e.pos.y
	evs = BT.run(w, 1)
	t.eq(ai.mode, ChargeAI.Mode.TIEN, "hết choáng → về tiến, không húc tiếp")
	t.eq(ai.dash_left, 0.0, "bỏ quãng húc còn lại")
	t.eq(e.contact_attack, "cham", "id đòn trở lại chạm")
	t.eq(ai.timer, ai.rest_steps, "nghỉ 1,5 s trước lần húc sau")
	evs.append_array(BT.run(w, 30))
	t.check(BT.of_type(evs, Events.ENEMY_DASH).is_empty(), "không ENEMY_DASH mới khi chưa có vạch")
	t.check(e.pos.y - y0 <= 31.0 * 40.0 * World.DT + 0.5, "chỉ đi tiến 40 px/s (%.1f px)" % (e.pos.y - y0))
	return true


func test_ca_kiem_nghi_va_khong_huc_khi_bi_che(t: Object) -> bool:
	var w := BT.sandbox(12, {}, {14: "#.....####.....#"})
	BT.pacify(w)
	w.player.pos = Vector2(136, 300)
	var e := spawn(w, "ca_kiem", Vector2(136, 180))
	(ai_of(e, ChargeAI) as ChargeAI).timer = 0
	var evs := BT.run(w, 20)
	t.check(BT.of_type(evs, Events.TELEGRAPH_STARTED).is_empty(), "bị đá che → không ngắm")
	evs = BT.run(w, 60 * 10)
	var dashes := BT.of_type(evs, Events.ENEMY_DASH)
	t.check(dashes.size() >= 2, "đi vòng qua đá rồi húc (%d lần)" % dashes.size())
	return true


# ---------------------------------------------------------------- Ốc Mượn Hồn, Ốc Con

func test_oc_muon_hon_tach_hai_oc_con(t: Object) -> bool:
	var w := BT.sandbox(13)
	BT.pacify(w)
	var e := spawn(w, "oc_muon_hon", Vector2(136, 200))
	e.hp_max = 50
	e.hp = 50
	w.damage_enemy(e, 9999.0, false, "dan", e.pos)
	var evs := w.take_events()
	var kids: Array[Enemy] = []
	for o in w.enemies:
		if o.alive and o.kind == "oc_con":
			kids.append(o)
	t.eq(kids.size(), 2, "vỡ vỏ thành 2 Ốc Con")
	for k in kids:
		t.check(k.minion and not k.elite, "Ốc Con: quái phụ, không Tinh Anh")
		t.check(k.spawn_steps > 0, "có vòng sáng hiện (không gây sát thương ngay, 02 §5.5)")
		t.check(k.pos.distance_to(e.pos) <= 6.5, "hiện sát xác")
		t.check(not w.grid.circle_blocked(k.pos, k.radius - 0.01), "không kẹt trong tường")
	var drops := BT.of_type(evs, Events.PICKUP_SPAWNED)
	t.eq(drops.size(), 1, "Ốc Mượn Hồn rơi 1 đống vỏ sò")
	t.check(BT.of_type(evs, Events.ENEMY_SPAWN_STARTED).size() == 2, "phát enemy_spawn_started cho 2 con")
	for k in kids:
		k.spawn_steps = 0
		w.damage_enemy(k, 9999.0, false, "dan", k.pos)
	t.eq(BT.of_type(w.take_events(), Events.PICKUP_SPAWNED).size(), 0, "Ốc Con không rơi vỏ sò")
	return true


func test_oc_muon_hon_sat_tuong_con_khong_ket(t: Object) -> bool:
	var w := BT.sandbox(14)
	var e := spawn(w, "oc_muon_hon", Vector2(16 + 7.01, 16 + 7.01))  # góc trên trái, sát hai tường
	w.damage_enemy(e, 1.0e9, false, "dan", e.pos)
	for o in w.enemies:
		if o.kind == "oc_con":
			t.check(not w.grid.circle_blocked(o.pos, o.radius - 0.01), "Ốc Con ở góc vẫn ngoài tường (%s)" % str(o.pos))
	return true


func test_oc_con_lao_thang(t: Object) -> bool:
	var w := vulnerable(15)
	w.player.pos = Vector2(136, 300)
	var e := spawn(w, "oc_con", Vector2(136, 100))
	var y0 := e.pos.y
	BT.run(w, 60)
	t.near(e.pos.y - y0, 50.0, 1.0, "lao 50 px/s thẳng về người chơi")
	var hp0 := w.player.hp
	var evs := BT.run(w, 60 * 5)
	var hits := BT.of_type(evs, Events.PLAYER_HIT)
	t.check(not hits.is_empty(), "chạm người chơi")
	if not hits.is_empty():
		t.eq(int(hits[0]["amount"]), 6, "chạm 6")
		t.eq(str(hits[0]["source"]), "cham:oc_con", "nguồn chạm Ốc Con")
	t.check(w.player.hp < hp0, "mất máu")
	return true


## Ốc Mượn Hồn bò vòng qua bức tường dài (tìm đường), không đứng ì sau đá.
func test_oc_bo_vong_qua_tuong(t: Object) -> bool:
	var w := BT.sandbox(16, {}, {12: "#.##########...#"})
	BT.pacify(w)
	w.player.pos = Vector2(60, 300)
	var e := spawn(w, "oc_muon_hon", Vector2(60, 120))
	var reached := false
	for i in 60 * 30:
		BT.run(w, 1)
		if e.pos.distance_to(w.player.pos) < e.radius + 8.0:
			reached = true
			break
	t.check(reached, "tới người chơi qua khe bên phải (%s)" % str(e.pos))
	return true


# ---------------------------------------------------------------- trạng thái (02 §4.4)

func test_cham_troi_tac_dung_len_ai(t: Object) -> bool:
	for kind: String in ["cua_da", "oc_muon_hon", "oc_con", "ca_kiem", "sua_lua", "tom_binh"]:
		var base := _moved(kind, 0.0, false)
		var slowed := _moved(kind, 0.5, false)
		var rooted := _moved(kind, 0.0, true)
		t.check(base > 5.0, "%s đi được (%.1f px)" % [kind, base])
		t.near(slowed, base * 0.5, base * 0.12 + 0.5, "%s Chậm 50%% → nửa quãng (%.1f / %.1f)" % [kind, slowed, base])
		t.near(rooted, 0.0, 0.01, "%s Trói → đứng yên" % kind)
	# Hồi giữa hai lần giơ càng (nhịp) chậm theo tempo: Cua Đá hồi 60 bước, Chậm 50% → ~120 bước.
	var w := BT.sandbox(17)
	BT.pacify(w)
	var e := spawn(w, "cua_da", Vector2(136, 100))
	var ai := ai_of(e, ShellAI) as ShellAI
	ai.timer = 60
	Status.apply_slow(w, e, 0.5, 10.0)
	var n := 0
	while not ai.is_open() and n < 400:
		BT.run(w, 1)
		n += 1
	t.near(float(n), 120.0, 2.0, "Chậm 50%%: hồi 1 s thành 2 s (%d bước)" % n)
	return true


func _moved(kind: String, slow: float, root: bool) -> float:
	var w := BT.sandbox(18)
	BT.pacify(w)
	w.player.pos = Vector2(136, 380)
	var e := spawn(w, kind, Vector2(136, 60))
	for a in e.ai:
		if a is ChargeAI:
			(a as ChargeAI).timer = 100000
		elif a is ShellAI:
			(a as ShellAI).timer = 100000
		elif a is BurstAI:
			(a as BurstAI).timer = 100000
		elif a is ShooterAI:
			(a as ShooterAI).timer = 100000
	if slow > 0.0:
		Status.apply_slow(w, e, slow, 10.0)
	if root:
		Status.apply_root(w, e, 5.0)
	var p0 := e.pos
	BT.run(w, 60)
	return e.pos.distance_to(p0)


# ---------------------------------------------------------------- tất định

static func _mixed_room(seed_v: int) -> World:
	var w := BT.sandbox(seed_v, {}, {8: "#...##....##...#", 16: "#~~~~...~~~~~..#"})
	var kinds := ["tom_binh", "cua_da", "sua_lua", "ca_kiem", "oc_muon_hon", "oc_con"]
	for i in kinds.size():
		var e := Spawner.make_enemy(w, kinds[i], Vector2(40 + 36 * i, 60 + 20 * (i % 2)), i == 2)
		w.add_enemy(e)
		e.hp_max = 400.0
		e.hp = 400.0
	return w


func _drive(w: World, n: int) -> void:
	for i in n:
		var a := float(i) * 0.013
		w.step(InputFrame.new(Vector2(cos(a), sin(a * 1.7)) * (0.0 if (i / 90) % 3 == 0 else 1.0)))


func test_tat_dinh(t: Object) -> bool:
	var a := _mixed_room(21)
	var b := _mixed_room(21)
	_drive(a, 60 * 25)
	_drive(b, 60 * 25)
	t.eq(a.state_hash(), b.state_hash(), "cùng seed + cùng nhập → cùng băm")
	var c := _mixed_room(22)
	_drive(c, 60 * 25)
	t.check(c.state_hash() != a.state_hash(), "seed khác → diễn biến khác (luồng ai)")
	# Trạng thái AI có trong băm.
	var d := _mixed_room(21)
	_drive(d, 100)
	var h := d.state_hash()
	var probe: Enemy = null
	for e in d.enemies:
		if e.kind == "cua_da":
			probe = e
	if probe != null:
		(ai_of(probe, ShellAI) as ShellAI).timer += 1
		t.check(d.state_hash() != h, "đổi hồi Cua Đá → băm đổi")
	return true


## Nguồn AI thuần (07 §3.1): không RNG toàn cục / luồng khác, không thời gian thật, không Node — cả thư mục boss/.
func test_nguon_boss_thuan(t: Object) -> bool:
	var banned := RegEx.new()
	banned.compile("(?<![\\w.])(randf|randi|randf_range|randi_range|randomize|seed|rand_from_seed)\\s*\\(|\\brng\\.(map|spawn|cards|combat|fx)\\b|\\bget_stream\\s*\\(|\\bTime\\.|\\bOS\\.|extends\\s+Node|RandomNumberGenerator\\.new")
	var n := 0
	for d: String in ["res://src/core/boss", "res://src/core/ai"]:
		var dir := DirAccess.open(d)
		t.check(dir != null, "có %s" % d)
		if dir == null:
			continue
		for f in dir.get_files():
			if not f.ends_with(".gd"):
				continue
			n += 1
			var lines := FileAccess.get_file_as_string(d + "/" + f).split("\n")
			for li in lines.size():
				var code := lines[li].split("#")[0]
				if banned.search(code) != null:
					t.check(false, "%s/%s:%d dùng RNG/thời gian/Node ngoài luật" % [d, f, li + 1])
	t.check(n >= 9, "đã quét %d file" % n)
	return true


# ---------------------------------------------------------------- chạm có báo (lượt thử 1, 19/10)

## Cua Đá: thân không chạm; tới sát thì giơ càng (vòng đỏ 0,5 s, `gio_cang`, mất giáp) rồi kẹp 12 (`kep`, nguồn `cham:cua_da`).
func test_cua_da_kep_co_bao(t: Object) -> bool:
	var w := vulnerable(21)
	w.player.pos = Vector2(136, 300)
	var e := spawn(w, "cua_da", Vector2(136, 250))
	var ai := ai_of(e, ShellAI) as ShellAI
	ai.timer = 100000   # không giơ càng bắn trong lúc thử
	t.check(not e.contact_enabled, "thân Cua không gây chạm")
	var hp0 := w.player.hp
	var start_step := -1
	var evs: Array[Dictionary] = []
	for i in 60 * 5:
		evs.append_array(BT.run(w, 1))
		if ai.is_pinching():
			start_step = w.step_index - 1
			break
	t.check(start_step >= 0, "bò tới sát người chơi thì giơ càng kẹp")
	if start_step < 0:
		return true
	var hb := float(w.player.stats["hb_bullet"])
	t.check(e.pos.distance_to(w.player.pos) <= e.radius + hb + 8.0 + 0.6,
		"giơ càng khi mép cách mép ≤ 8 px (%.1f)" % e.pos.distance_to(w.player.pos))
	t.eq(BT.of_type(evs, Events.PLAYER_HIT).size(), 0, "bò tới không gây chạm")
	var gio := 0
	for a in BT.of_type(evs, Events.ENEMY_ACTION):
		if str(a["action"]) == "gio_cang":
			gio += 1
	t.eq(gio, 1, "enemy_action gio_cang")
	t.eq(e.anim, "windup", "khung giơ càng")
	t.near(w._target_factor(e, e.pos, 0), 1.0, 0.0001, "giơ càng kẹp: mất giáp")
	var ring: Telegraph = null
	for x in telegraphs_of(w, e.uid):
		if x.kind == Telegraph.RING:
			ring = x
	t.check(ring != null and not ring.soft, "vòng đỏ không mờ quanh cua")
	if ring != null:
		t.near(ring.radius, e.radius + 12.0, 0.001, "vòng = HB + với càng 12")
		t.check(ring.time_total >= 0.45, "báo ≥ 0,45 s (02 §5.1)")
	evs = BT.run(w, 30)
	var hits := BT.of_type(evs, Events.PLAYER_HIT)
	t.eq(hits.size(), 1, "đứng yên trong vòng → bị kẹp một lần")
	if hits.size() == 1:
		t.eq(int(hits[0]["step"]) - start_step, 30, "kẹp đúng lúc vòng hết (0,5 s)")
		t.eq(str(hits[0]["attack"]), "kep", "id đòn kẹp")
		t.eq(str(hits[0]["source"]), "cham:cua_da", "nguồn chạm Cua Đá (mẹo chạm thân)")
		t.eq(hp0 - w.player.hp, 12, "kẹp 12 (phòng 1)")
	# Nghỉ kẹp 1 s: đứng chồng lên thân cua không mất máu.
	w.player.invuln_steps = 0
	hp0 = w.player.hp
	w.player.pos = e.pos
	BT.run(w, 50)
	t.eq(w.player.hp, hp0, "nghỉ kẹp: đứng chồng lên thân cua không mất máu")
	return true


## Thấy càng giơ thì lùi ra là thoát.
func test_cua_da_kep_ne_duoc(t: Object) -> bool:
	var w := vulnerable(22)
	w.player.pos = Vector2(136, 300)
	var e := spawn(w, "cua_da", Vector2(136, 250))
	var ai := ai_of(e, ShellAI) as ShellAI
	ai.timer = 100000
	for i in 60 * 5:
		BT.run(w, 1)
		if ai.is_pinching():
			break
	t.check(ai.is_pinching(), "giơ càng")
	var away := (w.player.pos - e.pos).normalized()
	var evs: Array[Dictionary] = []
	for i in 40:
		evs.append_array(w.step(InputFrame.new(away)))
	t.eq(BT.of_type(evs, Events.PLAYER_HIT).size(), 0, "lùi ra khỏi vòng trong 0,5 s → không bị kẹp")
	return true


## Cá Kiếm lúc tiến thôi áp sát khi mép cách mép ≤ `giu_khoang` (24 px): không chạm thân người đứng bắn khi chưa húc.
func test_ca_kiem_giu_khoang_khi_tien(t: Object) -> bool:
	var w := vulnerable(23)
	w.player.pos = Vector2(136, 300)
	var e := spawn(w, "ca_kiem", Vector2(136, 200))
	var ai := ai_of(e, ChargeAI) as ChargeAI
	ai.timer = 100000   # không húc
	var hb := float(w.player.stats["hb_bullet"])
	var evs := BT.run(w, 60 * 6)
	var d := e.pos.distance_to(w.player.pos)
	t.check(d <= e.radius + hb + 24.0 + 1.0, "tiến tới sát khoảng giữ (%.1f px)" % d)
	t.check(d >= e.radius + hb + 24.0 - 1.0, "không áp sát hơn khoảng giữ (%.1f px)" % d)
	t.eq(BT.of_type(evs, Events.PLAYER_HIT).size(), 0, "đứng bắn: cá chưa húc thì không chạm")
	return true


## Lượt thử 3 (19/10): chạm thân là nguồn mất máu lớn (`oc_con:cham` 46, `oc_muon_hon:cham` 39 lần ở bot `de`). Ốc chạm trúng một lần →
## tắt chạm 0,8 s và lùi ra (`AIKit.ContactRecoil`): người chơi đứng yên không bị cắn liên tục mỗi 0,6 s (hết bất tử), giữa hai lần
## chạm ≥ 0,8 s, ngay sau chạm ốc cách xa hơn và mặt vẫn hướng về người chơi.
func test_oc_cham_xong_bat_ra(t: Object) -> bool:
	for kind: String in ["oc_con", "oc_muon_hon"]:
		var w := vulnerable(31)
		w.player.pos = Vector2(136, 300)
		var e := spawn(w, kind, Vector2(136, 260))
		var hit_steps: Array[int] = []
		var d_at_hit := -1.0
		var d_after := -1.0
		var facing_ok := true
		for i in 60 * 6:
			var evs := BT.run(w, 1)
			if not BT.of_type(evs, Events.PLAYER_HIT).is_empty():
				hit_steps.append(i)
				if hit_steps.size() == 1:
					d_at_hit = e.pos.distance_to(w.player.pos)
			if hit_steps.size() == 1 and i == hit_steps[0] + 18:
				d_after = e.pos.distance_to(w.player.pos)
				facing_ok = e.facing.dot((w.player.pos - e.pos).normalized()) > 0.9
		t.check(hit_steps.size() >= 2, "%s vẫn chạm lại sau khi hồi (%d lần)" % [kind, hit_steps.size()])
		var min_gap := 1 << 30
		for k in range(1, hit_steps.size()):
			min_gap = mini(min_gap, hit_steps[k] - hit_steps[k - 1])
		t.check(min_gap >= World.steps(0.8), "%s: giữa hai lần chạm ≥ 0,8 s (%d bước)" % [kind, min_gap])
		t.check(hit_steps.size() <= 6, "%s: 6 s đứng yên không bị chạm mỗi 0,6 s (%d lần, trước sửa ~10)" % [kind, hit_steps.size()])
		t.check(d_after > d_at_hit + 6.0, "%s lùi ra sau khi chạm (%.1f → %.1f px)" % [kind, d_at_hit, d_after])
		t.check(facing_ok, "%s lùi mà mặt vẫn hướng về người chơi" % kind)
	return true


## Hồi chạm chỉ của con ốc vừa chạm: con khác chạm được ngay; hồi xong `contact_enabled` bật lại.
func test_hoi_cham_rieng_tung_con(t: Object) -> bool:
	var w := vulnerable(32)
	w.player.pos = Vector2(136, 300)
	var a := spawn(w, "oc_con", Vector2(136, 280))
	var b := spawn(w, "oc_con", Vector2(160, 300))
	var ai_a := ai_of(a, RushAI) as RushAI
	ai_a.on_contact_hit(a, w)
	t.check(not a.contact_enabled, "con vừa chạm tắt chạm")
	t.check(b.contact_enabled, "con kia vẫn chạm được")
	BT.run(w, World.steps(0.8) + 1)
	t.check(a.contact_enabled, "hết 0,8 s thì chạm lại được")
	return true
