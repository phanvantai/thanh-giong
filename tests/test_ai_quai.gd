extends RefCounted
## Test AI quái của fork (chương 5): các lớp AI theo dữ liệu quai.json — Lốc Lửa (`huc`), Bù Nhìn Rơm (`tach`),
## Rơm Cháy (`lao`), Châu Chấu Lửa (`bay`), Quạ Khói (`bay` + `ban_toa`), Mối Đất (`don_tho`); Chậm/Trói cho mọi AI; tất định.
## (Test hành vi riêng từng loài chương 1 đã gỡ cùng nội dung bị cắt; hành vi loài chương 5 do test_chuong_5/test_trum_c5 phủ.)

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
	var cls := {"loc_lua": [ChargeAI], "bu_nhin_rom": [SplitAI], "rom_chay": [RushAI], "chau_chau_lua": [FlyAI], "qua_khoi": [FlyAI, BurstAI], "moi_dat": [AmbushAI]}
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
