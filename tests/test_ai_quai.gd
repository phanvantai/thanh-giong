extends RefCounted
## Test AI quái của fork (chương 5): các lớp AI theo dữ liệu quai.json — Lốc Lửa (`huc`), Bù Nhìn Rơm (`tach`),
## Rơm Cháy (`lao`), Châu Chấu Lửa (`bay`), Quạ Khói (`bay` + `ban_toa`), Mối Đất (`don_tho`), Binh Khói (`ban_thang`,
## chỉ Phòng 0); Chậm/Trói cho mọi AI; tất định.
## (Test hành vi riêng từng loài chương 1 đã gỡ cùng nội dung bị cắt; hành vi loài chương 5 do test_chuong_5/test_trum_c5 phủ
## một phần — test_ai_quai này phủ nốt hành vi chi tiết từng loài: tỏa 8 viên, bay vòng rồi lao, lao thẳng, bắn 1 viên.)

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

func test_ai_loaded(t: Object) -> bool:
	var w := BT.sandbox()
	var cls := {"loc_lua": [ChargeAI], "bu_nhin_rom": [SplitAI], "rom_chay": [RushAI], "chau_chau_lua": [FlyAI], "qua_khoi": [FlyAI, BurstAI], "moi_dat": [AmbushAI], "binh_khoi": [ShooterAI]}
	for id: String in cls:
		var e := Spawner.make_enemy(w, id, Vector2(100, 100), false)
		t.eq(e.ai.size(), (cls[id] as Array).size(), "%s số AI" % id)
		for i in e.ai.size():
			t.check(is_instance_of(e.ai[i], cls[id][i]), "%s AI %d đúng lớp" % [id, i])
	var oc := Spawner.make_enemy(w, "rom_chay", Vector2(100, 100), true, true)
	t.check(oc.minion and not oc.elite, "quái phụ (tách từ Bù Nhìn Rơm) không bao giờ Tinh Anh (02 §8)")
	return true


# ---------------------------------------------------------------- Cua Đá

func test_cham_troi_tac_dung_len_ai(t: Object) -> bool:
	for kind: String in ["loc_lua", "rom_chay", "chau_chau_lua", "qua_khoi"]:
		var base := _moved(kind, 0.0, false)
		var slowed := _moved(kind, 0.5, false)
		var rooted := _moved(kind, 0.0, true)
		t.check(base > 5.0, "%s đi được (%.1f px)" % [kind, base])
		t.near(slowed, base * 0.5, base * 0.12 + 0.5, "%s Chậm 50%% → nửa quãng (%.1f / %.1f)" % [kind, slowed, base])
		t.near(rooted, 0.0, 0.01, "%s Trói → đứng yên" % kind)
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
	var kinds := ["loc_lua", "bu_nhin_rom", "rom_chay", "chau_chau_lua", "qua_khoi", "moi_dat"]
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
		if e.kind == "loc_lua":
			probe = e
	if probe != null:
		(ai_of(probe, ChargeAI) as ChargeAI).timer += 1
		t.check(d.state_hash() != h, "đổi hồi Lốc Lửa → băm đổi")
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

func test_hoi_cham_rieng_tung_con(t: Object) -> bool:
	var w := vulnerable(32)
	w.player.pos = Vector2(136, 300)
	var a := spawn(w, "rom_chay", Vector2(136, 280))
	var b := spawn(w, "rom_chay", Vector2(160, 300))
	var ai_a := ai_of(a, RushAI) as RushAI
	ai_a.on_contact_hit(a, w)
	t.check(not a.contact_enabled, "con vừa chạm tắt chạm")
	t.check(b.contact_enabled, "con kia vẫn chạm được")
	BT.run(w, World.steps(0.8) + 1)
	t.check(a.contact_enabled, "hết 0,8 s thì chạm lại được")
	return true


# ---------------------------------------------------------------- hành vi chi tiết từng loài c5 (fork ngày 3, 07/12)

## Binh Khói (Phòng 0) — clone ban_thang của Tôm Binh: ngắm 0,5 s có vạch mờ rồi bắn ĐÚNG 1 viên thẳng vào người
## chơi (90 px/s, sát thương 8, phòng 1); 6 s = 3 loạt, mỗi loạt 1 viên — không tỏa như Quạ Khói.
func test_binh_khoi_ban_thang_mot_vien(t: Object) -> bool:
	var w := vulnerable(51)
	var e := spawn(w, "binh_khoi", w.player.pos + Vector2(-60, -60))
	(ai_of(e, ShooterAI) as ShooterAI).timer = 0
	w.step(BT.idle())
	t.eq(w.telegraphs.size(), 1, "một vạch ngắm")
	if w.telegraphs.size() == 1:
		t.eq(w.telegraphs[0].kind, Telegraph.LINE, "vạch ngắm thẳng (không phải vòng)")
		t.check(w.telegraphs[0].soft, "vạch mờ")
	var evs := BT.run(w, 30)
	t.eq(w.enemy_bullets.count, 1, "bắn 1 viên sau 0,5 s")
	if w.enemy_bullets.count == 1:
		t.near(w.enemy_bullets.vel[0].length(), 90.0, 0.001, "90 px/s")
		t.near(w.enemy_bullets.damage[0], 8.0, 0.001, "sát thương 8")
		t.eq(w.enemy_bullets.kind[0], 0, "đạn loại A")
		t.check(w.enemy_bullets.vel[0].normalized().dot((w.player.pos - e.pos).normalized()) > 0.99, "đạn bay về phía người chơi")
	evs.append_array(BT.run(w, 60 * 6 - 31))
	var shots := BT.of_type(evs, Events.BULLET_SPAWNED, "enemy")
	t.eq(shots.size(), 3, "6 s: 3 loạt, mỗi loạt 1 viên (không tỏa)")
	return true


## Quạ Khói: sáng 0,6 s (vòng mờ quanh thân) rồi nổ đúng 8 viên đều quanh vòng tròn (khe 45°), tốc 80 px/s,
## sát thương 17 (phòng 1).
func test_qua_khoi_ban_toa_tam_vien(t: Object) -> bool:
	var w := vulnerable(52)
	var e := spawn(w, "qua_khoi", w.player.pos + Vector2(0, -90))
	(ai_of(e, BurstAI) as BurstAI).timer = 0
	var evs := BT.run(w, 40)
	var tel := BT.of_type(evs, Events.TELEGRAPH_STARTED)
	t.check(tel.size() >= 1, "có báo trước khi nổ")
	if tel.size() >= 1:
		t.eq(str(tel[0].get("kind", "")), Telegraph.RING, "vòng mờ quanh thân")
		t.eq(int(tel[0].get("owner", -1)), e.uid, "chủ là Quạ Khói")
		t.eq(int(tel[0].get("step", -1)), 0, "sáng ngay khi hồi xong")
	t.eq(w.enemy_bullets.count, 8, "nổ 8 viên sau 0,6 s sáng")
	if w.enemy_bullets.count == 8:
		var angs: Array[float] = []
		for i in 8:
			t.near(w.enemy_bullets.vel[i].length(), 80.0, 0.001, "viên %d: 80 px/s" % i)
			t.near(w.enemy_bullets.damage[i], 17.0, 0.001, "viên %d: sát thương 17" % i)
			angs.append(w.enemy_bullets.vel[i].angle())
		angs.sort()
		for i in 8:
			var gap := rad_to_deg(fposmod(angs[(i + 1) % 8] - angs[i], TAU))
			t.near(gap, 45.0, 0.5, "khe giữa viên %d và %d là 45° (được %.1f°)" % [i, (i + 1) % 8, gap])
	return true


## Châu Chấu Lửa: bay vòng quanh người chơi bán kính 60 px (tốc 70), rồi nháy 0,45 s (vạch dài) và lao 120 px/s
## theo hướng đã khóa — tốc lao gấp ~1,7 lần tốc bay vòng.
func test_chau_chau_lua_bay_vong_roi_lao(t: Object) -> bool:
	var w := vulnerable(53)
	var e := spawn(w, "chau_chau_lua", w.player.pos + Vector2(0, -100))
	var ai := ai_of(e, FlyAI) as FlyAI
	var vmax := 0.0
	var saw_dash := false
	var saw_line := false
	for i in 60 * 15:
		var evs := w.step(BT.idle())
		vmax = maxf(vmax, e.vel.length())
		if ai.orbit_mode == FlyAI.Orbit.LAO:
			saw_dash = true
		for ev in evs:
			if ev["type"] == Events.TELEGRAPH_STARTED and int(ev.get("owner", -1)) == e.uid:
				saw_line = true
	t.check(saw_line, "có vạch báo trước cú lao")
	t.check(saw_dash, "vào pha lao (LAO)")
	t.check(vmax >= 115.0, "tốc lao ~120 px/s (đạt %.1f)" % vmax)
	return true


## Rơm Cháy: lao thẳng về người chơi ở tốc 45 px/s, chạm 7 — đứng yên thì bị chạm trúng trong ~2–3 s.
func test_rom_chay_lao_thang_ve_nguoi_choi(t: Object) -> bool:
	var w := vulnerable(54)
	w.player.pos = Vector2(136, 300)
	var e := spawn(w, "rom_chay", Vector2(136, 200))
	var d0 := e.pos.distance_to(w.player.pos)
	var evs := BT.run(w, 60 * 4)
	var hits := BT.of_type(evs, Events.PLAYER_HIT)
	t.check(e.pos.distance_to(w.player.pos) < d0, "tiến về người chơi (%.1f → %.1f)" % [d0, e.pos.distance_to(w.player.pos)])
	t.check(hits.size() >= 1, "đứng yên thì bị chạm trúng (%d lần)" % hits.size())
	if hits.size() >= 1:
		t.eq(str(hits[0].get("source", "")), "cham:rom_chay", "nguồn chạm Rơm Cháy")
		t.eq(int(hits[0].get("amount", 0)), 7, "chạm 7 (phòng 1)")
	return true
