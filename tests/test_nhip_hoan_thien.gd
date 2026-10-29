extends RefCounted
## Test story 007 (hoàn thiện, 29/10): nhịp phòng (chia đợt theo phòng, luật đợt kế theo phòng — ngan_sach.json) và các sửa đánh đấm từ
## chơi thử: vùng chạm cửa nới, dấu trạng thái một / quái + ẩn gần người chơi, gộp số nhỏ, dải thông báo ở dải không có đạn, câu Hóa Rồng
## theo chương, vạch báo tô thêm ở lớp trên, chỗ đáp tránh miệng Ngư Tinh, rồng lao cú cuối về trùm, Ma Trơi Tinh Anh chờ trước khi bắn,
## bẫy kẹp lóe khi gần.

const CORE := "res://tests/test_core.gd"


static func sandbox(seed_v: int = 1, extra: Dictionary = {}) -> World:
	var T: GDScript = load(CORE)
	return T.call("sandbox", seed_v, extra)


static func rules_with(budget_patch: Dictionary) -> RulesData:
	var r := RulesData.load_dir(RulesData.DATA_DIR)
	for k: String in budget_patch:
		r.budget[k] = budget_patch[k]
	return r


# ------------------------------------------------------------------ nhịp phòng

func test_chia_dot_theo_phong_chi_ap_khi_dung_so_dot(t: Object) -> bool:
	var r := rules_with({"chia_dot_theo_phong": [[2, 4, [0.7, 0.6]], [12, 18, [0.6, 0.5, 0.4]]], "chia_dot": [0.9, 0.8]})
	t.eq(Spawner.room_split(r, 3, 2), [0.7, 0.6], "phòng 3, 2 đợt: hàng 2–4")
	t.eq(Spawner.room_split(r, 3, 3), [], "phòng 3, 3 đợt: không khớp số phần → []")
	t.eq(Spawner.room_split(r, 13, 3), [0.6, 0.5, 0.4], "phòng 13, 3 đợt")
	t.eq(Spawner.room_split(r, 6, 2), [], "phòng 6 không có hàng")
	var b6 := Spawner.budget(r, 6)
	t.eq(Spawner.wave_budgets(r, 6, "chien_dau", 2), PackedInt32Array([roundi(b6 * 0.9), roundi(b6 * 0.8)]), "phòng 6 dùng chia_dot chung")
	var b13 := Spawner.budget(r, 13)
	t.eq(Spawner.wave_budgets(r, 13, "chien_dau", 3), PackedInt32Array([roundi(b13 * 0.6), roundi(b13 * 0.5), roundi(b13 * 0.4)]), "phòng 13: 3 đợt theo hàng")
	t.eq(Spawner.wave_budgets(r, 19, "tinh_anh", 2).size(), 2, "phòng Tinh Anh vẫn dùng chia_dot_tinh_anh")
	var ch := {"chia_dot_theo_phong": [[6, 9, [0.8, 0.7]]]}
	t.eq(Spawner.room_split(r, 7, 2, ch), [0.8, 0.7], "chương có bảng riêng: hàng chương thắng")
	t.eq(Spawner.room_split(r, 3, 2, ch), [0.7, 0.6], "phòng chương không có hàng: về bảng chung")
	return true


func test_luat_dot_ke_theo_phong_va_mac_dinh(t: Object) -> bool:
	var r := rules_with({"dot_ke_theo_phong": [[2, 9, 1, 8.0]], "dot2_khi_con_toi_da": 2, "dot2_sau_giay": 6.0})
	t.eq(Spawner.next_wave_rule(r, 5), Vector3(1, 8, 0), "phòng 5: hàng 2–9")
	t.eq(Spawner.next_wave_rule(r, 12), Vector3(2, 6, 0), "phòng 12: luật chung")
	return true


## Data thật: mọi hàng chia_dot_theo_phong khớp số đợt của phòng đó ở mọi chương (không thì hàng vô tác dụng, im lặng).
func test_data_chia_dot_khop_so_dot_chuong(t: Object) -> bool:
	var r := RulesData.get_default()
	for ch: int in [1, 2, 3]:
		var waves: Array = r.chapter(ch).get("so_dot", [])
		var rows: Array = (r.budget.get("chia_dot_theo_phong", []) as Array) + (r.chapter(ch).get("chia_dot_theo_phong", []) as Array)
		for row: Array in rows:
			for room in range(int(row[0]), int(row[1]) + 1):
				if int(waves[room - 1]) == 0:
					continue   # Miếu / Chợ / trùm trong dải: không rút quái
				t.eq(int(waves[room - 1]), (row[2] as Array).size(), "chương %d phòng %d: số đợt = số phần chia" % [ch, room])
	return true


## Phòng có đợt sau: đợt kế chờ tới khi còn ≤ N quái (hoặc S giây) theo dot_ke_theo_phong — cùng seed, N nhỏ hơn thì đợt 2 hiện muộn hơn.
func test_dot_ke_cho_theo_so_quai_con(t: Object) -> bool:
	var at := {}
	for n: int in [3, 0]:
		var r := rules_with({"dot_ke_theo_phong": [[2, 2, n, 30.0]], "chia_dot_theo_phong": [[2, 2, [0.6, 0.6]]]})
		(r.chapters[1] as Dictionary)["so_dot"] = [1, 2, 1, 1, 0, 1, 1, 1, 1, 0, 0, 2, 2, 2, 0, 2, 2, 2, 2, 0]
		var w := World.new()
		w.start(CoreT.header(5, {"go_loi": {"phong_dau": 2}}), r)
		var spawned := -1
		for i in 3600:
			var ev := w.step(InputFrame.new())
			for e in ev:
				if e["type"] == Events.WAVE_SPAWNED and int(e.get("wave", 0)) == 2:
					spawned = i
			if spawned >= 0 or w.is_over():
				break
		at[n] = spawned
	t.check(int(at[3]) >= 0 and int(at[0]) >= 0, "đợt 2 có hiện (%s)" % str(at))
	t.check(int(at[0]) > int(at[3]), "chờ hết quái (N = 0) muộn hơn N = 3: %s" % str(at))
	return true


## Nghỉ G giây giữa hai đợt (dot_ke_theo_phong cột 5): hết quái đợt 1 → đợt 2 hiện sau đúng G giây, phòng chưa "sạch" trong lúc nghỉ.
func test_nghi_giua_hai_dot(t: Object) -> bool:
	var r := rules_with({"dot_ke_theo_phong": [[2, 2, 0, 60.0, 2.0]], "chia_dot_theo_phong": [[2, 2, [0.6, 0.6]]]})
	(r.chapters[1] as Dictionary)["so_dot"] = [1, 2, 1, 1, 0, 1, 1, 1, 1, 0, 0, 2, 2, 2, 0, 2, 2, 2, 2, 0]
	var w := World.new()
	w.start(CoreT.header(5, {"go_loi": {"phong_dau": 2}}), r)
	var empty_at := -1
	var spawned := -1
	var cleared_early := false
	for i in 5400:
		var ev := w.step(InputFrame.new())
		if empty_at < 0 and w.room.wave_index == 1 and w.alive_enemy_count(false) == 0:
			empty_at = i
		for e in ev:
			if e["type"] == Events.WAVE_SPAWNED and int(e.get("wave", 0)) == 2:
				spawned = i
			if e["type"] == Events.ROOM_CLEARED and spawned < 0:
				cleared_early = true
		if spawned >= 0 or w.is_over():
			break
	t.check(empty_at >= 0 and spawned >= 0, "đợt 1 hết, đợt 2 hiện (%d → %d)" % [empty_at, spawned])
	t.near(float(spawned - empty_at), float(World.steps(2.0)), 2.0, "đợt 2 sau 2 s nghỉ")
	t.check(not cleared_early, "không 'sạch phòng' lúc nghỉ")
	return true


# ------------------------------------------------------------------ cửa, hướng dẫn

func test_cua_nhan_khi_dung_trong_khung(t: Object) -> bool:
	var g := Grid.from_rows(CoreT.open_rows())
	t.check(RoomRunner.in_door_reach(g, Vector2(7.5 * 16, 8)), "giữa ô cửa")
	t.check(RoomRunner.in_door_reach(g, Vector2(7.5 * 16, 20)), "dưới ô cửa 4 px (khung cửa) — trước đây phải đẩy tiếp")
	t.check(not RoomRunner.in_door_reach(g, Vector2(7.5 * 16, 24)), "dưới 8 px: chưa")
	t.check(not RoomRunner.in_door_reach(g, Vector2(3.5 * 16, 8)), "ô tường xa cửa: không")
	return true


func test_cua_mo_sang_phong_khi_dung_sat_khung(t: Object) -> bool:
	var w := sandbox(5)
	w.grid.door_open = true
	w.player.pos = Vector2(7.5 * 16, 20)
	w.step(InputFrame.new())
	t.eq(w.state.room_index, 2, "đứng mép dưới khung cửa → sang phòng 2")
	return true


# ------------------------------------------------------------------ hình (hàm thuần)

func test_dau_trang_thai_mot_dau_manh_nhat_an_gan_nguoi(t: Object) -> bool:
	var e := Enemy.new()
	e.pos = Vector2(100, 100)
	e.burn_steps = 30
	e.slow_steps = 30
	t.eq(WorldView.status_mark(e, Vector2(100, 200)), "chay", "Cháy + Chậm → một dấu Cháy")
	e.stun_steps = 10
	t.eq(WorldView.status_mark(e, Vector2(100, 200)), "choang", "thêm Choáng → Choáng")
	t.eq(WorldView.status_mark(e, Vector2(110, 110)), "", "cách 14 px người chơi → ẩn")
	t.eq(WorldView.status_mark(e, Vector2(100, 124)), "choang", "cách 24 px → hiện")
	var clean := Enemy.new()
	t.eq(WorldView.status_mark(clean, Vector2(0, 0)), "", "không trạng thái → không dấu")
	return true


func test_gop_so_nho_lau_hon(t: Object) -> bool:
	t.near(WorldView.merge_window(4), WorldView.POPUP_MERGE_SMALL_S, 0.0001, "số 4: gộp 0,3 s")
	t.near(WorldView.merge_window(25), WorldView.POPUP_MERGE_S, 0.0001, "số 25: gộp 0,1 s như cũ")
	t.check(WorldView.POPUP_MERGE_SMALL_S > WorldView.POPUP_MERGE_S, "cửa sổ số nhỏ dài hơn")
	return true


func test_dai_thong_bao_o_dai_day_khong_dan(t: Object) -> bool:
	var vp := Vector2(270, 540)
	var top := 40.0
	var y := Hud.banner_y(false, vp, top, 20.0)
	t.check(y >= top + WorldView.ROOM_H - Grid.TILE, "mép trên ≥ hàng tường đáy phòng (y %.0f)" % y)
	t.check(y + 20.0 <= vp.y, "nằm trong màn")
	var y480 := Hud.banner_y(false, Vector2(270, 480), top, 30.0)
	t.check(y480 + 30.0 <= 480.0, "màn 480: đẩy lên cho vừa (y %.0f)" % y480)
	t.check(Hud.banner_y(false, vp, top, 20.0, 470.0) + 20.0 <= 470.0, "băng HÓA RỒNG đang hiện: nằm trên băng")
	t.near(Hud.banner_y(true, vp, top, 40.0), roundf(540.0 * 0.3), 0.01, "tên trùm (to) giữ 30% chiều cao")
	return true


func test_cau_hoa_rong_theo_chuong(t: Object) -> bool:
	t.eq(Hud.subtitle_key(1, true), "ui.hoa_rong.phu_trum", "chương 1: giữa sóng")
	t.eq(Hud.subtitle_key(3, true), "ui.hoa_rong.phu_trum_c3", "chương 3: câu riêng")
	t.eq(Hud.subtitle_key(2, false), "ui.hoa_rong.phu_c2", "chương 2 không trùm")
	var f := FileAccess.open("res://localization/chuoi.csv", FileAccess.READ)
	var keys := {}
	while f != null and not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() >= 3:
			keys[row[0]] = row[1]
	for ch: int in [2, 3]:
		for boss: bool in [true, false]:
			var k := Hud.subtitle_key(ch, boss)
			t.check(keys.has(k), "có khóa %s" % k)
			t.check(str(keys.get(k, "")).find("sóng") < 0, "%s không nói 'sóng'" % k)
	return true


func test_vach_bao_to_them_lop_tren(t: Object) -> bool:
	var w := sandbox(1)
	var e := Spawner.make_enemy(w, "tom_binh", Vector2(120, 100), false)
	w.enemies.append(e)
	t.check(TelegraphView.top_fill(Telegraph.line(e.pos, Vector2.DOWN, 40, 8, 0.5, e.uid, 12), w), "làn có chủ (giáo / vồ): tô lớp trên")
	var soft := Telegraph.line(e.pos, Vector2.DOWN, 40, 8, 0.5, e.uid, 12)
	soft.soft = true
	t.check(not TelegraphView.top_fill(soft, w), "vạch ngắm mềm: không")
	t.check(TelegraphView.top_fill(Telegraph.ring(e.pos, 24, 0.8, e.uid, 20), w), "vòng ở thân chủ đòn (gồng F): tô lớp trên")
	t.check(not TelegraphView.top_fill(Telegraph.ring(e.pos + Vector2(60, 0), 24, 0.8, e.uid, 20), w), "vòng xa thân: không")
	t.check(not TelegraphView.top_fill(Telegraph.ring(e.pos, 24, 0.8, 0, 20), w), "vòng vò dầu (không chủ): không")
	return true


func test_bay_kep_loe_khi_gan(t: Object) -> bool:
	t.eq(WorldView.trap_flash(true, 40.0, 0.04), Color.WHITE, "xa: không lóe")
	t.check(WorldView.trap_flash(true, 20.0, 1.0 / 12.0).r > 1.2, "gần, giữa nhịp: sáng")
	t.eq(WorldView.trap_flash(false, 10.0, 0.04), Color.WHITE, "bẫy đã sập: không lóe")
	return true


# ------------------------------------------------------------------ lõi đánh đấm

func test_cho_dap_tranh_mieng_ngu_tinh(t: Object) -> bool:
	var w := sandbox(1)
	var ai := NguTinhAI.new()
	ai.params = RulesData.get_default().boss("ngu_tinh")
	var e := Enemy.new()
	e.alive = true
	e.pos = Vector2(128, 60)
	e.facing = Vector2.DOWN
	t.check(ai.landing_unsafe(e, w, Vector2(128, 150)), "ngay trước miệng 76 px: không an toàn")
	t.check(not ai.landing_unsafe(e, w, Vector2(40, 150)), "lệch 88 px ngang: an toàn")
	t.check(not ai.landing_unsafe(e, w, Vector2(128, 260)), "xa 186 px: an toàn")
	t.check(not ai.landing_unsafe(e, w, Vector2(128, 20)), "sau đầu: an toàn")
	return true


func test_rong_lao_cu_cuoi_ve_trum(t: Object) -> bool:
	var w := sandbox(1)
	var p := w.player
	var b := Spawner.make_enemy(w, "tom_binh", Vector2(128, 80), false)
	b.boss = true
	b.spawn_steps = 0
	w.enemies.append(b)
	p.dragon_steps = World.steps(2.0)
	t.check(LongKhi.final_rush_boss(w, p) == null, "còn 2 s: chưa lao cú cuối")
	p.dragon_steps = World.steps(0.3)
	t.check(LongKhi.final_rush_boss(w, p) == b, "còn 0,3 s, có trùm: lao về trùm")
	b.boss = false
	t.check(LongKhi.final_rush_boss(w, p) == null, "không có trùm: theo cụm quái như cũ")
	return true


func test_ma_troi_tinh_anh_cho_truoc_khi_ban(t: Object) -> bool:
	var res := {}
	for elite: bool in [false, true]:
		var w := sandbox(3, {"chuong": 2})
		var e := Spawner.make_enemy(w, "ma_troi", Vector2(128, 120), elite)
		w.add_enemy(e)
		var appear := -1
		var shot := -1
		for i in 900:
			var before := w.enemy_bullets.count
			var ev := w.step(InputFrame.new())
			for x in ev:
				if x["type"] == Events.ENEMY_ACTION and str(x.get("action", "")) == "hien" and appear < 0:
					appear = i
			if appear >= 0 and w.enemy_bullets.count > before and shot < 0:
				shot = i
			if shot >= 0:
				break
		res[elite] = shot - appear if appear >= 0 and shot >= 0 else -1
	t.eq(int(res[false]), 0, "quái thường: bắn ngay bước hiện")
	t.eq(int(res[true]), World.steps(0.25), "Tinh Anh: bắn sau 0,25 s (15 bước)")
	return true


class CoreT:
	static func header(seed_v: int, extra: Dictionary = {}) -> Dictionary:
		var T: GDScript = load("res://tests/test_core.gd")
		return T.call("header", seed_v, extra)

	static func open_rows() -> Array:
		var T: GDScript = load("res://tests/test_core.gd")
		return T.call("open_rows")
