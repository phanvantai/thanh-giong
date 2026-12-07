extends RefCounted
## Test AI `ban_thang` — Tôm Binh (luồng B, docs/03 §2.1, 02 §5, §8): giữ khoảng cách 64–120 px, ngắm 0,5 s có vạch mờ,
## bắn 1 viên 90 px/s, nghỉ 2,0 s; Tinh Anh +1 viên quạt; điểm sinh đạn khớp khung hình; tất định.


# ---------------------------------------------------------------- tiện ích

static func header(seed_v: int, extra: Dictionary = {}) -> Dictionary:
	var h := {
		"phien_ban_luat": 1, "seed": str(seed_v), "chuong": 5, "do_kho": "thuong", "thu_thach": null,
		"cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": false},
		"ho_so": {"mat_trong": {}, "vu_khi": {"lao_dong": 1}, "ky_nang_mo": []},
		"vu_khi_chon": "lao_dong", "go_loi": {"bat_tu": true},
	}
	h.merge(extra, true)
	return h


## Phòng trống 16 × 26, P ở giữa đáy (136, 392); `extra_rows` {chỉ_số_hàng: chuỗi} để đặt tường.
static func rows_with(extra_rows: Dictionary = {}) -> Array:
	var rows: Array = ["######DDD#######"]
	for y in range(1, 25):
		rows.append("#..............#" if y != 24 else "#.......P......#")
	rows.append("################")
	for k: Variant in extra_rows:
		rows[int(k)] = str(extra_rows[k])
	return rows


## World chạy được nhưng phòng trống, không quái, không đợt mới, không mời thẻ.
## Hàng Tôm Binh của LLQ (quai.json gốc) — giữ làm dữ liệu test cho AI ban_thang: fork không còn quái nào
## dùng kiểu AI này, nhưng bộ test hành vi của ShooterAI + các file mượn BT.shrimp vẫn cần đúng thân này.
const TOM_BINH_ROW: Dictionary = {"id": "tom_binh", "chuong": 1, "hinh": [16, 16], "hb": 6, "mau": 30, "cham": 8,
	"dan": 8, "toc": 30, "gia": 1, "ai": "ban_thang", "bay": false,
	"tham_so_ai": {"khoang_cach": [64.0, 120.0], "ngam": 0.5, "toc_dan": 90, "nghi": 2.0, "ban_kinh_dan": 3,
		"so_vien": 1, "cach_vien": 0, "goc_quat": 12, "loai_dan": 0, "tam_ban": 200, "hoi_dau": [1.0, 2.0],
		"di_ngang": 0.4, "ra_don": 0.2, "dai_vach_toi_da": 240, "vo_gan": 28, "ban_vo": 0.5,
		"neo_ban": [14.0, 1.0], "tam": [8.0, 9.0], "khung": [16.0, 16.0]}}

static var _rules_cache: RulesData = null


static func sandbox_rules() -> RulesData:
	if _rules_cache == null:
		_rules_cache = RulesData.load_dir(RulesData.DATA_DIR)
		(_rules_cache.enemies as Dictionary)["tom_binh"] = TOM_BINH_ROW
	return _rules_cache


static func sandbox(seed_v: int = 1, extra: Dictionary = {}, extra_rows: Dictionary = {}) -> World:
	var w := World.new()
	w.start(header(seed_v, extra), sandbox_rules())
	w.take_events()
	w.enemies.clear()
	w.enemy_bullets.clear()
	w.telegraphs.clear()
	w.grid = Grid.from_rows(rows_with(extra_rows))
	w.player.reset_for_room(Grid.cell_center(w.grid.player_start))
	w.room.wave_index = w.room.waves_total
	w.room.cleared = true
	w.room.card_delay_steps = -1
	return w


## Tôm Binh thật (có AI), đã hiện xong (cả trễ đòn đầu), máu lớn để đạn người chơi không giết. `cooldown` < 0 → giữ hồi mặc định.
## `overrides` ghi đè tham_so_ai (bản sao riêng, không đụng dữ liệu dùng chung) trước khi setup.
static func shrimp(w: World, p: Vector2, cooldown: int = 0, elite: bool = false, overrides: Dictionary = {}) -> Enemy:
	var e := Spawner.make_enemy(w, "tom_binh", p, elite)
	if not overrides.is_empty():
		var ps: Dictionary = (e.ai[0] as EnemyAI).params.duplicate(true)
		ps.merge(overrides, true)
		(e.ai[0] as EnemyAI).params = ps
	w.add_enemy(e)
	e.spawn_steps = 0
	e.first_attack_steps = 0   # đã hiện xong và sẵn đòn (sandbox ở phòng 1 — trễ đòn đầu có test riêng: test_tre_don_dau_phong_som)
	e.hp_max = 100000.0
	e.hp = e.hp_max
	if cooldown >= 0:
		ai_of(e).timer = cooldown
	w.take_events()
	return e


static func ai_of(e: Enemy) -> ShooterAI:
	return e.ai[0] as ShooterAI


## Người chơi không bắn (đạn ta không làm nhiễu phép đo): hồi đòn rất lớn → không bao giờ ra tay.
static func pacify(w: World) -> void:
	w.player.stats["attack_speed"] = 0.0001
	w.player.cooldown = 1.0e9


static func idle() -> InputFrame:
	return InputFrame.new()


## Chạy n bước, trả mọi sự kiện kèm `step` (bước World lúc phát).
static func run(w: World, n: int, f: InputFrame = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in n:
		var s := w.step_index
		for ev in w.step(f if f != null else idle()):
			ev["step"] = s
			out.append(ev)
	return out


static func of_type(evs: Array[Dictionary], type: String, side: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in evs:
		if e["type"] == type and (side == "" or str(e.get("side", "")) == side):
			out.append(e)
	return out


# ---------------------------------------------------------------- nạp, dữ liệu

func test_ai_loaded_for_tom_binh(t: Object) -> bool:
	t.check(EnemyAI.has_kind("ban_thang"), "có src/core/ai/ban_thang.gd")
	var w := sandbox()
	var e := Spawner.make_enemy(w, "tom_binh", Vector2(100, 100), false)
	t.eq(e.ai.size(), 1, "Tôm Binh một kiểu AI")
	t.check(e.ai[0] is ShooterAI, "kiểu ban_thang → ShooterAI")
	var row: Dictionary = w.rules.enemies["tom_binh"]
	t.eq(int(row["hb"]), 6, "HB 6")
	t.eq(int(row["mau"]), 30, "máu 30")
	t.eq(int(row["cham"]), 8, "chạm 8")
	t.eq(int(row["dan"]), 8, "đạn 8")
	t.eq(int(row["toc"]), 30, "tốc 30")
	t.eq(int(row["gia"]), 1, "giá 1")
	var ps: Dictionary = row["tham_so_ai"]
	t.eq(ps["khoang_cach"], [64.0, 120.0], "khoảng cách 64–120")
	t.near(float(ps["ngam"]), 0.5, 0.0001, "ngắm 0,5 s")
	t.near(float(ps["toc_dan"]), 90.0, 0.0001, "đạn 90 px/s")
	t.near(float(ps["nghi"]), 2.0, 0.0001, "nghỉ 2,0 s")
	t.eq(int(ps["so_vien"]), 1, "1 viên")
	return true


## Điểm sinh đạn trong tham_so_ai phải khớp assets/khung_hinh.json của luồng D (không viết cứng hai nơi lệch nhau).
func test_muzzle_matches_frame_sheet(t: Object) -> bool:
	var sheet: Variant = RulesData.read_json("res://assets/khung_hinh.json")
	t.check(sheet is Dictionary, "đọc được assets/khung_hinh.json")
	if not (sheet is Dictionary):
		return true
	# Fork 07/12: có hàng thật dùng ban_thang (Binh Khói, Phòng 0) — Tôm Binh đã cắt, Quạ Khói bắn tỏa không dùng neo_ban này.
	var fr: Dictionary = (sheet as Dictionary).get("quai/binh_khoi.png", {})
	var ps: Dictionary = (RulesData.get_default().enemies["binh_khoi"] as Dictionary)["tham_so_ai"]
	t.eq(ps.get("neo_ban"), fr.get("neo_ban"), "neo_ban khớp khung_hinh.json")
	t.eq(ps.get("tam"), fr.get("tam"), "tam khớp khung_hinh.json")
	t.eq(ps.get("khung"), fr.get("khung"), "khung khớp khung_hinh.json")
	t.eq(str(fr.get("huong_ve", "")), "phai", "khung vẽ nhìn phải")
	t.eq(AIKit.frame_offset([8, 8], [8, 8], [16, 16], false), Vector2(0, 0), "nhìn phải: (8,8) − (8,8)")
	t.eq(AIKit.frame_offset([8, 8], [8, 8], [16, 16], true), Vector2(-1, 0), "nhìn trái: x_lật = 15 − 8 = 7")
	return true


# ---------------------------------------------------------------- nhịp ngắm / bắn

func test_aim_then_fire_timing(t: Object) -> bool:
	var w := sandbox()
	pacify(w)
	var e := shrimp(w, w.player.pos + Vector2(0, -90))
	var evs := run(w, 60 * 6)
	var tel := of_type(evs, Events.TELEGRAPH_STARTED)
	var shots := of_type(evs, Events.BULLET_SPAWNED, "enemy")
	t.check(tel.size() >= 2 and shots.size() >= 2, "ngắm và bắn nhiều lần trong 6 s (%d vạch, %d viên)" % [tel.size(), shots.size()])
	if tel.size() < 2 or shots.size() < 2:
		return true
	t.eq(tel[0]["step"], 0, "hồi = 0 → ngắm ngay bước đầu")
	t.eq(int(shots[0]["step"]) - int(tel[0]["step"]), 30, "ngắm 0,5 s = 30 bước rồi mới bắn")
	t.check(int(shots[0]["step"]) - int(tel[0]["step"]) >= World.steps(0.45), "báo trước ≥ 0,45 s (02 §5.1)")
	t.eq(int(tel[1]["step"]) - int(shots[0]["step"]), 120, "nghỉ 2,0 s sau khi bắn rồi ngắm lại")
	t.eq(int(shots[1]["step"]) - int(shots[0]["step"]), 150, "chu kỳ 2,5 s")
	t.eq(of_type(evs, Events.BULLET_SPAWNED, "enemy").size(), 3, "6 s: bắn ở 0,5 / 3,0 / 5,5 s")
	return true


func test_telegraph_shape_and_bullet(t: Object) -> bool:
	var w := sandbox()
	pacify(w)
	var e := shrimp(w, w.player.pos + Vector2(-60, -60))
	w.step(idle())
	t.eq(w.telegraphs.size(), 1, "một vạch ngắm")
	if w.telegraphs.size() != 1:
		return true
	var tg := w.telegraphs[0]
	var ai := ai_of(e)
	t.eq(tg.kind, Telegraph.LINE, "kiểu vạch")
	t.check(tg.soft, "vạch mờ (soft)")
	t.eq(tg.owner_uid, e.uid, "chủ là Tôm Binh")
	t.near(tg.damage, 8.0, 0.001, "sát thương dự kiến 8 (phòng 1)")
	t.near(tg.width, 6.0, 0.001, "rộng = 2 × bán kính đạn")
	t.eq(tg.pos, e.pos + Vector2(6, -8), "gốc vạch ở mũi kìm (nhìn phải)")
	t.check(tg.dir.dot((w.player.pos - tg.pos).normalized()) > 0.9999, "vạch chỉ thẳng vào người chơi")
	t.check(tg.length > tg.pos.distance_to(w.player.pos), "vạch dài tới tường (qua người chơi)")
	t.eq(e.anim, "windup", "tư thế ngắm")
	t.eq(ai.mode, ShooterAI.Mode.AIM, "đang ngắm")
	run(w, 30)
	t.eq(w.enemy_bullets.count, 1, "bắn 1 viên sau 0,5 s")
	if w.enemy_bullets.count == 1:
		t.near(w.enemy_bullets.vel[0].length(), 90.0, 0.001, "90 px/s")
		t.near(w.enemy_bullets.radius[0], 3.0, 0.001, "bán kính 3")
		t.near(w.enemy_bullets.damage[0], 8.0, 0.001, "sát thương 8")
		t.eq(w.enemy_bullets.kind[0], 0, "đạn loại A (hồng)")
		t.check(w.enemy_bullets.vel[0].normalized().dot(tg.dir) > 0.9999, "đạn bay đúng vạch")
	t.eq(e.anim, "attack", "tư thế ra đòn ngay sau khi bắn")
	return true


## Tư thế ra đòn giữ `ra_don` = 0,2 s (12 bước) dù quái đi ngang ngay sau khi bắn, rồi mới về walk/idle.
func test_attack_anim_held_while_moving(t: Object) -> bool:
	var w := sandbox()
	pacify(w)
	var e := shrimp(w, w.player.pos + Vector2(0, -90))
	var evs := run(w, 31)
	t.eq(of_type(evs, Events.BULLET_SPAWNED, "enemy").size(), 1, "đã bắn ở bước 30")
	run(w, 6)
	t.check(e.vel.length() > 0.1, "đang đi ngang sau khi bắn")
	t.eq(e.anim, "attack", "6 bước sau khi bắn vẫn tư thế ra đòn")
	run(w, 6)
	t.eq(e.anim, "walk", "hết 0,2 s → walk")
	return true


## Vạch ngắm còn tới hết bước ngay trước khi bắn và mất đúng ở bước bắn, với nhiều giá trị `ngam` (không dựa vào phần dư số thực).
func test_telegraph_lasts_until_fire_step(t: Object) -> bool:
	for ngam: float in [0.2, 0.3, 0.45, 0.5, 0.55, 0.7, 0.9, 1.0, 1.3]:
		var w := sandbox()
		pacify(w)
		shrimp(w, w.player.pos + Vector2(0, -90), 0, false, {"ngam": ngam})
		var aim := World.steps(ngam)
		var tel_step := -1
		var fire_step := -1
		var last_before := -1.0
		var after_fire := -1
		for s in aim + 5:
			var evs := w.step(idle())
			if tel_step < 0 and not of_type(evs, Events.TELEGRAPH_STARTED).is_empty():
				tel_step = s
			if fire_step < 0 and not of_type(evs, Events.BULLET_SPAWNED, "enemy").is_empty():
				fire_step = s
				after_fire = w.telegraphs.size()
				break
			last_before = w.telegraphs[0].time_left if w.telegraphs.size() == 1 else -1.0
		t.eq(fire_step - tel_step, aim, "ngam %.2f: bắn sau đúng %d bước" % [ngam, aim])
		t.check(last_before > 0.0 and last_before <= World.DT, "ngam %.2f: vạch còn ở bước ngay trước khi bắn (time_left %.5f ≤ 1 bước)" % [ngam, last_before])
		t.eq(after_fire, 0, "ngam %.2f: vạch mất ở bước bắn" % ngam)
	return true


## Người chơi ở gần như thẳng trên/dưới (|dx| nhỏ): sprite lật về đúng bên mũi kìm — vạch và đạn không ra từ lưng con tôm.
func test_aim_facing_matches_muzzle_side(t: Object) -> bool:
	for dx: float in [0.0, 3.0, -3.0, 5.5, -6.5, 20.0, -20.0]:
		for dy: float in [-90.0, -70.0]:
			var w := sandbox()
			pacify(w)
			var e := shrimp(w, w.player.pos + Vector2(dx, dy))
			w.step(idle())
			var ai := ai_of(e)
			t.eq(ai.mode, ShooterAI.Mode.AIM, "dx %.1f: đang ngắm" % dx)
			t.check(ai.muzzle.x != e.pos.x, "dx %.1f: mũi kìm lệch khỏi tâm" % dx)
			t.eq(ai.muzzle.x < e.pos.x, e.facing.x < 0.0, "dx %.1f dy %.0f: lật trái ⇔ mũi kìm bên trái" % [dx, dy])
			t.check(absf(e.facing.x) >= ShooterAI.FACING_MIN_X, "dx %.1f: |facing.x| đủ lớn để view lật chắc chắn" % dx)
			t.check(e.facing.dot(ai.aim_dir) > 0.98, "dx %.1f: mặt vẫn gần hướng bắn" % dx)
	return true


## Hướng bắn khóa lúc bắt đầu ngắm: người chơi chạy trong 0,5 s thì đạn vẫn bay theo vạch cũ (né được).
func test_aim_locks_direction_and_is_dodgeable(t: Object) -> bool:
	var w := sandbox(2, {"go_loi": {}})
	pacify(w)
	var e := shrimp(w, w.player.pos + Vector2(0, -100))
	w.step(idle())
	var d0 := w.telegraphs[0].dir if w.telegraphs.size() > 0 else Vector2.ZERO
	var evs := run(w, 90, InputFrame.new(Vector2.RIGHT))
	t.eq(of_type(evs, Events.BULLET_SPAWNED, "enemy").size(), 1, "bắn một viên")
	if w.enemy_bullets.count > 0:
		t.check(w.enemy_bullets.vel[0].normalized().dot(d0) > 0.9999, "đạn theo hướng đã khóa")
	t.eq(of_type(evs, Events.PLAYER_HIT).size(), 0, "chạy ngang thì né được")
	t.eq(w.player.hp, w.player.hp_max, "không mất máu")
	# Đứng yên thì trúng 8.
	var w2 := sandbox(2, {"go_loi": {}})
	pacify(w2)
	shrimp(w2, w2.player.pos + Vector2(0, -100))
	var evs2 := run(w2, 120)
	var hits := of_type(evs2, Events.PLAYER_HIT)
	t.eq(hits.size(), 1, "đứng yên thì trúng")
	if hits.size() == 1:
		t.eq(int(hits[0]["amount"]), 8, "mất 8")
		t.eq(str(hits[0]["source"]), "dan", "nguồn: đạn")
	return true


func test_no_shot_while_spawning(t: Object) -> bool:
	var w := sandbox()
	pacify(w)
	var e := Spawner.make_enemy(w, "tom_binh", w.player.pos + Vector2(0, -90), false)
	e.hp_max = 100000.0
	e.hp = e.hp_max
	w.add_enemy(e)
	var spawn := e.spawn_steps
	t.eq(spawn, 36, "vòng sáng 0,6 s")
	var first := ai_of(e).timer
	t.check(first >= World.steps(0.5) and first <= World.steps(1.5), "hồi lần đầu trong [0,5; 1,5] s (%d bước)" % first)
	var evs := run(w, 60 * 5)
	var tel := of_type(evs, Events.TELEGRAPH_STARTED)
	t.check(tel.size() >= 1, "có ngắm sau khi hiện")
	if tel.size() >= 1:
		t.check(int(tel[0]["step"]) >= spawn + World.steps(0.5) - 1, "không ngắm khi đang hiện / ngay khi vừa hiện")
	return true


## Trễ đòn đầu (ngan_sach hien_quai.tre_don_dau 1,0 s, phòng 1..tre_don_dau_den_phong 4; đề xuất lượt 3 T5): Tôm Binh phòng 2 không
## ngắm, không bắn trước 0,6 s (vòng sáng) + 1,0 s; phòng 6 như cũ. Cùng seed → phát đầu phòng 2 trễ đúng 60 bước so với phòng 6.
func test_tre_don_dau_phong_som(t: Object) -> bool:
	var first_shot := {}
	var first_tel := {}
	for room: int in [2, 6]:
		var w := sandbox(3)
		w.state.room_index = room
		pacify(w)
		var e := Spawner.make_enemy(w, "tom_binh", w.player.pos + Vector2(0, -90), false)
		e.hp_max = 100000.0
		e.hp = e.hp_max
		w.add_enemy(e)
		t.eq(e.first_attack_steps, World.steps(1.0) if room == 2 else 0, "phòng %d: trễ đòn đầu" % room)
		var start := w.step_index
		first_shot[room] = -1
		for i in 60 * 5:
			var evs := w.step(idle())
			if int(first_tel.get(room, -1)) < 0 and not of_type(evs, Events.TELEGRAPH_STARTED).is_empty():
				first_tel[room] = w.step_index - start
			if w.enemy_bullets.count > 0:
				first_shot[room] = w.step_index - start
				break
	var gate := World.steps(0.6) + World.steps(1.0)
	t.check(int(first_shot[2]) > gate, "phòng 2: phát đầu sau 0,6 + 1,0 s (bước %d > %d)" % [first_shot[2], gate])
	t.check(int(first_tel.get(2, -1)) > gate, "phòng 2: vạch ngắm đầu sau 0,6 + 1,0 s (bước %d)" % int(first_tel.get(2, -1)))
	t.check(int(first_shot[6]) > 0 and int(first_shot[6]) <= World.steps(0.6) + World.steps(2.0) + World.steps(0.5) + 1,
		"phòng 6: bắn như cũ (bước %d; chặn trên = vòng sáng + hoi_dau tối đa 2,0 s + ngắm)" % first_shot[6])
	t.eq(int(first_shot[2]) - int(first_shot[6]), World.steps(1.0), "phòng 2 trễ đúng 1,0 s so với phòng 6")
	return true


# ---------------------------------------------------------------- di chuyển

func test_keeps_distance_band(t: Object) -> bool:
	# Quá gần → lùi ra ≥ 64; quá xa → tiến vào ≤ 120. Hồi rất dài để không ngắm.
	var w := sandbox()
	pacify(w)
	var near := shrimp(w, w.player.pos + Vector2(0, -30), 100000)
	run(w, 60 * 4)
	var dn := near.pos.distance_to(w.player.pos)
	t.check(dn >= 63.0 and dn <= 121.0, "quá gần thì lùi vào khoảng 64–120 (được %.1f)" % dn)
	t.check(near.pos.y < w.player.pos.y, "lùi ra xa (lên trên)")
	var w2 := sandbox()
	pacify(w2)
	var far := shrimp(w2, Vector2(136, 40), 100000)
	run(w2, 60 * 10)
	var df := far.pos.distance_to(w2.player.pos)
	t.check(df >= 63.0 and df <= 121.0, "quá xa thì tiến vào khoảng 64–120 (được %.1f)" % df)
	t.check(far.pos.y > 40.0 + 100.0, "đã đi về phía người chơi")
	# Tốc chạy 30 px/s: 1 s đi ≤ 30 px.
	var w3 := sandbox()
	pacify(w3)
	var s3 := shrimp(w3, Vector2(136, 40), 100000)
	var p0 := s3.pos
	run(w3, 60)
	t.check(s3.pos.distance_to(p0) <= 30.0 + 0.01, "đi ≤ 30 px/s (được %.2f px)" % s3.pos.distance_to(p0))
	t.check(s3.pos.distance_to(p0) >= 25.0, "đi gần đủ tốc 30 px/s")
	return true


## Trong khoảng 64–120 px: đi ngang vuông góc với hướng tới người chơi, tốc 0,4 × 30 = 12 px/s; chạm tường thì đổi chiều.
func test_strafe_speed_and_reverse_at_wall(t: Object) -> bool:
	var w := sandbox()
	pacify(w)
	var e := shrimp(w, w.player.pos + Vector2(0, -90), 100000)
	run(w, 2)
	var dir_p := (w.player.pos - e.pos).normalized()
	t.near(e.vel.length(), 0.4 * 30.0, 0.01, "đi ngang 12 px/s")
	t.check(absf(e.vel.normalized().dot(dir_p)) < 0.02, "vuông góc với hướng tới người chơi")
	t.eq(e.anim, "walk", "anim walk")
	# Sát tường đáy, cùng hàng người chơi: chiều +1 đi xuống → kẹt → đổi chiều, đi lên.
	var w2 := sandbox()
	pacify(w2)
	var e2 := shrimp(w2, w2.player.pos + Vector2(-90, 0), 100000)
	ai_of(e2).strafe_sign = 1
	run(w2, 1)
	t.check(e2.vel.y > 0.0, "ban đầu đi xuống (về phía tường)")
	run(w2, 59)
	t.eq(ai_of(e2).strafe_sign, -1, "chạm tường thì đổi chiều")
	t.check(e2.pos.y < w2.player.pos.y - 5.0, "đã đi lên sau khi đổi chiều (y %.1f)" % e2.pos.y)
	t.check(e2.vel.y < 0.0, "đang đi lên")
	t.near(e2.vel.length(), 12.0, 0.01, "vẫn 12 px/s")
	t.check(not w2.grid.circle_blocked(e2.pos, e2.radius), "không chồng lên tường")
	return true


## Loạt liên tiếp (`cach_vien` > 0, M3 Hồ Ly dùng lại): so_vien 2, cach_vien 0,15 → 2 viên cùng hướng, cách 9 bước, một vạch ngắm.
func test_burst_mode(t: Object) -> bool:
	var w := sandbox()
	pacify(w)
	var e := shrimp(w, w.player.pos + Vector2(-50, -80), 0, false, {"so_vien": 2, "cach_vien": 0.15})
	var ai := ai_of(e)
	t.eq(ai.burst, 2, "2 phát mỗi loạt")
	t.eq(ai.fan, 1, "1 viên mỗi phát")
	t.eq(ai.burst_gap_steps, 9, "cách 0,15 s = 9 bước")
	var evs := run(w, 45)
	t.eq(of_type(evs, Events.TELEGRAPH_STARTED).size(), 1, "một vạch ngắm cho cả loạt")
	var shots := of_type(evs, Events.BULLET_SPAWNED, "enemy")
	t.eq(shots.size(), 2, "2 viên trong 0,75 s")
	if shots.size() == 2:
		t.eq(int(shots[0]["step"]), 30, "phát 1 sau 0,5 s ngắm")
		t.eq(int(shots[1]["step"]) - int(shots[0]["step"]), 9, "phát 2 cách 9 bước")
	t.eq(w.enemy_bullets.count, 2, "2 viên đang bay")
	if w.enemy_bullets.count == 2:
		t.check(w.enemy_bullets.vel[0].normalized().dot(w.enemy_bullets.vel[1].normalized()) > 0.99999, "cùng hướng (đã khóa)")
		t.check(w.enemy_bullets.vel[0].normalized().dot(ai.aim_dir) > 0.99999, "theo hướng ngắm")
	t.eq(ai.mode, ShooterAI.Mode.MOVE, "bắn xong loạt → MOVE")
	var evs2 := run(w, 120)
	var tel2 := of_type(evs2, Events.TELEGRAPH_STARTED)
	t.eq(tel2.size(), 1, "ngắm lại sau khi nghỉ")
	if shots.size() == 2 and tel2.size() == 1:
		t.eq(int(tel2[0]["step"]) - int(shots[1]["step"]), 120, "nghỉ 2,0 s tính từ phát cuối của loạt")
	return true


## Bị dồn vào góc vẫn không kẹt trong tường, không đi xuyên tường.
func test_retreat_into_corner_stays_valid(t: Object) -> bool:
	var w := sandbox()
	pacify(w)
	w.player.pos = Vector2(60, 60)
	var e := shrimp(w, Vector2(30, 30), 100000)
	run(w, 60 * 3)
	t.check(not w.grid.circle_blocked(e.pos, e.radius), "không chồng lên tường")
	t.check(e.pos.distance_to(w.player.pos) > 30.0, "lách ra khỏi góc (được %.1f)" % e.pos.distance_to(w.player.pos))
	return true


## Đá che đường bắn: không ngắm; tự đi vòng tới khi có đường bắn rồi mới bắn.
func test_no_aim_without_line_of_sight(t: Object) -> bool:
	var w := sandbox(5, {}, {16: "#.....####.....#"})
	pacify(w)
	var e := shrimp(w, Vector2(136, 230), 0)
	t.check(not w.grid.line_of_sight(e.pos, w.player.pos), "ban đầu bị đá che")
	var evs := run(w, 60 * 8)
	var tel := of_type(evs, Events.TELEGRAPH_STARTED)
	t.check(tel.size() >= 1, "đi vòng rồi ngắm được")
	t.check(not tel.is_empty() and int(tel[0]["step"]) > 0, "không ngắm khi bị che")
	var blocked := 0
	for ev in of_type(evs, Events.BULLET_BLOCKED, "enemy"):
		if Grid.cell_of(ev["pos"]).y == 16:
			blocked += 1  # (bất tử: đạn xuyên qua người chơi rồi chạm tường đáy — không tính)
	t.eq(blocked, 0, "không bắn vào đá")
	return true


## Sát tường phía trên: mũi kìm lọt vào ô tường → đạn sinh ở tâm, không bị tường nuốt ngay.
func test_muzzle_falls_back_near_wall(t: Object) -> bool:
	var w := sandbox(1, {}, {10: "################"})
	pacify(w)
	w.player.pos = Vector2(136, 280)
	var e := shrimp(w, Vector2(136, 16 * 11 + 6), 0)
	var p0 := e.pos
	t.check(w.grid.blocks_bullet(Grid.cell_of(e.pos + Vector2(6, -8))), "mũi kìm nằm trong tường")
	var evs := run(w, 31)
	t.eq(of_type(evs, Events.BULLET_SPAWNED, "enemy").size(), 1, "vẫn bắn")
	t.eq(of_type(evs, Events.BULLET_BLOCKED, "enemy").size(), 0, "đạn không bị tường nuốt ngay")
	t.eq(ai_of(e).muzzle, p0, "điểm sinh = tâm")
	return true


# ---------------------------------------------------------------- Tinh Anh, độ khó, phòng

func test_elite_adds_fan_bullet(t: Object) -> bool:
	var w := sandbox()
	pacify(w)
	var e := shrimp(w, w.player.pos + Vector2(0, -90), 0, true)
	t.check(e.elite, "Tinh Anh")
	var side_before := ai_of(e).fan_side
	w.step(idle())
	t.eq(w.telegraphs.size(), 2, "2 vạch ngắm")
	run(w, 30)
	t.eq(w.enemy_bullets.count, 2, "+1 viên (quạt) — 2 viên")
	if w.enemy_bullets.count == 2:
		var a := w.enemy_bullets.vel[0]
		var b := w.enemy_bullets.vel[1]
		t.near(rad_to_deg(absf(a.angle_to(b))), 12.0, 0.01, "xòe 12°")
		var aim := ai_of(e).aim_dir
		var on_line := 0
		var off_side := 0
		for v: Vector2 in [a, b]:
			if v.normalized().dot(aim) > 0.99999:
				on_line += 1
			else:
				off_side = 1 if aim.angle_to(v) > 0.0 else -1
		t.eq(on_line, 1, "một viên đúng đường ngắm, viên kia lệch 12° (đứng yên vẫn trúng)")
		t.eq(off_side, side_before, "viên lệch về bên fan_side")
		t.near(w.enemy_bullets.damage[0], 8.0 * 1.3, 0.001, "sát thương ×1,3")
	t.eq(ai_of(e).fan_side, -side_before, "loạt sau dồn viên lệch sang bên kia")
	t.near(e.speed, 33.0, 0.001, "tốc ×1,1")
	return true


## Tinh Anh (2 viên xòe 12°): người chơi đứng yên ở mọi khoảng 64–120 px vẫn trúng — không dễ né hơn quái thường (02 §8).
func test_elite_hits_standing_player(t: Object) -> bool:
	for dist: float in [50.0, 64.0, 70.0, 90.0, 105.0, 120.0]:
		for ang: float in [-90.0, -135.0, -45.0]:
			for side: int in [1, -1]:
				var w := sandbox(3, {"go_loi": {}})
				pacify(w)
				var e := shrimp(w, w.player.pos + Vector2.from_angle(deg_to_rad(ang)) * dist, 0, true)
				ai_of(e).fan_side = side
				var evs := run(w, 30 + 110)
				t.check(of_type(evs, Events.PLAYER_HIT).size() >= 1, "Tinh Anh %.0f px, góc %.0f°, bên %d: đứng yên thì trúng" % [dist, ang, side])
	return true


func test_nightmare_bullet_speed_and_room_scaling(t: Object) -> bool:
	var w := sandbox(1, {"do_kho": "ac_mong"})
	pacify(w)
	shrimp(w, w.player.pos + Vector2(0, -90))
	run(w, 31)
	t.eq(w.enemy_bullets.count, 1, "bắn")
	if w.enemy_bullets.count == 1:
		t.near(w.enemy_bullets.vel[0].length(), 108.0, 0.001, "Ác Mộng: 90 × 1,2 = 108 (trần 130)")
	t.near(w.enemy_bullet_speed(200.0), 130.0, 0.001, "trần Ác Mộng quái thường 130")
	var w2 := sandbox()
	w2.state.room_index = 10
	pacify(w2)
	var e2 := shrimp(w2, w2.player.pos + Vector2(0, -90))
	t.near(e2.bullet_damage, 8.0 * (1.0 + 0.015 * 9.0), 0.0001, "đạn phòng 10 = 8 × 1,135")
	run(w2, 31)
	if w2.enemy_bullets.count == 1:
		t.near(w2.enemy_bullets.damage[0], e2.bullet_damage, 0.0001, "viên mang sát thương đã nhân")
	return true


## Trần đạn chương (30): đạn không vượt trần, AI không lỗi khi spawn_enemy_bullet trả −1.
func test_respects_bullet_cap(t: Object) -> bool:
	var w := sandbox()
	pacify(w)
	for i in 30:
		w.spawn_enemy_bullet(Vector2(20, 20), Vector2.ZERO, 3.0, 1.0)
	shrimp(w, w.player.pos + Vector2(0, -90))
	run(w, 31)
	t.check(w.enemy_bullets.count <= w.enemy_bullet_cap, "không vượt trần %d" % w.enemy_bullet_cap)
	return true


## Quái chết giữa lúc ngắm: vạch biến mất, không bắn.
func test_death_cancels_aim(t: Object) -> bool:
	var w := sandbox()
	pacify(w)
	var e := shrimp(w, w.player.pos + Vector2(0, -90))
	run(w, 10)
	t.eq(w.telegraphs.size(), 1, "đang ngắm")
	w.kill_enemy(e)
	var evs := run(w, 40)
	t.eq(w.telegraphs.size(), 0, "vạch xóa khi chủ chết")
	t.eq(of_type(evs, Events.BULLET_SPAWNED, "enemy").size(), 0, "không bắn")
	return true


# ---------------------------------------------------------------- tất định

func test_ai_state_in_hash(t: Object) -> bool:
	var w := sandbox()
	var e := shrimp(w, w.player.pos + Vector2(0, -90), 50)
	var h0 := w.state_hash()
	ai_of(e).timer = 49
	t.check(w.state_hash() != h0, "hồi của AI có trong băm")
	ai_of(e).timer = 50
	t.eq(w.state_hash(), h0, "trả lại thì băm như cũ")
	ai_of(e).strafe_sign = -ai_of(e).strafe_sign
	t.check(w.state_hash() != h0, "chiều đi ngang có trong băm")
	return true


## Phòng thật c5_01 của fork: quái hiện theo ngân sách; 2 lần chạy cùng seed → cùng băm; seed khác → khác.
func test_real_room_deterministic(t: Object) -> bool:
	var hashes := PackedStringArray()
	var shots := 0
	var seeds := [11, 11, 12]
	for i in seeds.size():
		var w := World.new()
		w.strict = true
		w.start(header(int(seeds[i])), sandbox_rules())
		var pilot := DemoPilot.new()
		var n := 0
		for s in 60 * 40:
			if w.is_over():
				break
			if w.is_awaiting():
				w.apply_decision(pilot.poll_decision(w))
				continue
			for ev in w.step(pilot.next_frame(w)):
				if ev["type"] == Events.BULLET_SPAWNED and ev["side"] == "enemy":
					n += 1
		if i == 0:
			shots = n
		hashes.append(w.state_hash())
	t.check(shots >= 0, "phòng thật chạy được (%d viên đạn địch / 40 s)" % shots)
	t.eq(hashes[0], hashes[1], "cùng seed → cùng băm")
	t.check(hashes[0] != hashes[2], "seed khác → băm khác")
	return true


## Thứ tự rút RNG: AI chỉ rút từ `world.rng.ai` — các luồng khác không đổi trạng thái vì AI.
func test_ai_uses_only_ai_stream(t: Object) -> bool:
	var w := sandbox()
	pacify(w)
	var before := {}
	for nm: String in ["map", "spawn", "cards", "combat", "fx"]:
		before[nm] = w.rng.get_stream(nm).state
	var ai_before := w.rng.ai.state
	for i in 4:
		shrimp(w, Vector2(40 + 50 * i, 120), -1)
	run(w, 60 * 5)
	for nm: String in before:
		if nm == "combat":
			continue  # chí mạng của người chơi (đã tắt bắn, nhưng giữ an toàn)
		t.eq(w.rng.get_stream(nm).state, before[nm], "AI không rút luồng %s" % nm)
	t.check(w.rng.ai.state != ai_before, "AI rút luồng ai (hồi đầu, chiều đi ngang)")
	return true


## Kiểm nguồn: file AI không dùng RNG toàn cục / thời gian thật / Node (07 §3.1).
func test_ai_sources_are_pure(t: Object) -> bool:
	var dir := DirAccess.open("res://src/core/ai")
	t.check(dir != null, "có thư mục src/core/ai")
	if dir == null:
		return true
	var banned := RegEx.new()
	# Hàm RNG toàn cục (không qua đối tượng) · luồng RNG khác `ai` (gọi qua đối tượng như world.rng.spawn.randf() cũng bị bắt) ·
	# thời gian thật · Node.
	banned.compile("(?<![\\w.])(randf|randi|randf_range|randi_range|randomize|seed|rand_from_seed)\\s*\\(|\\brng\\.(map|spawn|cards|combat|fx)\\b|\\bget_stream\\s*\\(|\\bTime\\.|\\bOS\\.|extends\\s+Node|RandomNumberGenerator\\.new")
	var n := 0
	for f in dir.get_files():
		if not f.ends_with(".gd"):
			continue
		n += 1
		var text := FileAccess.get_file_as_string("res://src/core/ai/" + f)
		var lines := text.split("\n")
		for li in lines.size():
			var line := lines[li]
			var code := line.split("#")[0]
			if banned.search(code) != null:
				t.check(false, "%s:%d dùng RNG/thời gian/Node ngoài luật: %s" % [f, li + 1, line.strip_edges()])
	t.check(n >= 2, "đã quét %d file AI" % n)
	t.check(banned.search("var x := world.rng.spawn.randf()") != null, "mẫu cấm bắt được world.rng.spawn")
	t.check(banned.search("var x := world.rng.ai.randf()") == null, "mẫu cấm cho phép world.rng.ai")
	return true


## Lượt thử 1 (19/10): vò dầu cạnh người chơi (≤ `vo_gan` 24 px) + có đường bắn → Tôm Binh ngắm vò với xác suất `ban_vo`; vạch chỉ vào
## vò, đạn làm vỡ vò → vò cháy (vòng đỏ) rồi nổ trúng người đứng yên. `ban_vo` = 0 → ngắm người như cũ.
func test_ban_vo_dau_canh_nguoi_choi(t: Object) -> bool:
	for chance: float in [1.0, 0.0]:
		var w := sandbox(31, {"go_loi": {}}, {23: "#........x.....#"})
		w.props.setup(w, {})
		pacify(w)
		w.player.hp_max = 100000
		w.player.hp = 100000
		var jar := Grid.cell_center(Vector2i(9, 23))
		t.check(jar.distance_to(w.player.pos) <= 24.0, "vò cách người chơi %.1f px" % jar.distance_to(w.player.pos))
		var e := shrimp(w, Vector2(136, 300), 0, false, {"ban_vo": chance})
		var evs := run(w, 1)
		var ai := ai_of(e)
		t.eq(ai.mode, ShooterAI.Mode.AIM, "ngắm")
		if chance > 0.5:
			t.check(ai.aim_dir.dot((jar - ai.muzzle).normalized()) > 0.9999, "ban_vo 1: vạch chỉ vào vò dầu")
			# Hai phát (vò dầu 2 đòn; đạn bay ~0,9 s mỗi phát) → vỡ → cháy 0,6 s → nổ trúng người đứng yên (trong 5 s).
			ai.rest_steps = 40
			evs.append_array(run(w, 60 * 5))
			var cracked := false
			for ev in of_type(evs, Events.PROP_HIT):
				if str(ev.get("side", "")) == "enemy":
					cracked = true
			t.check(cracked, "đạn quái trúng vò")
			var boom := of_type(evs, Events.PROP_EXPLODED)
			t.eq(boom.size(), 1, "vò dầu nổ")
			if boom.size() == 1:
				t.check(bool(boom[0]["hit_player"]), "nổ trúng người chơi đứng cạnh (vò nổ cả hai phe)")
		else:
			t.check(ai.aim_dir.dot((w.player.pos - ai.muzzle).normalized()) > 0.9999, "ban_vo 0: ngắm người như cũ")
	return true
