extends RefCounted
## Test chương 2 "Long Biên (đêm)" — story 005 phần A (docs/03 §2.2, §4, §4.1; docs/02 §6, §8, §14; docs/07 §6):
## 5 quái chương 2 (Cáo Lửa `lao` theo bầy, Ma Trơi `don_tho` dịch chuyển, Dơi Đêm `bay` ve_phia, Hồ Ly Ảo Ảnh `ban_thang` + bóng giả,
## Yêu Binh Khiên `khien` có khiên), 12 sơ đồ c2_01–c2_12 + c2_phu + c2_tru (luật test_phong dùng lại cho chương 2, lối ≥ 3 ô bắt buộc),
## chuong.json chương 2 (thứ tự phòng, nhịp rút sơ đồ, giới thiệu quái), bể quái theo phòng, và vũ khí Rìu Xéo (bay ra 96 px rồi về tay,
## xuyên mọi quái, mỗi quái tối đa 2 lần, chạm tường quay về ngay, một loạt bay cùng lúc, cấp 3 tầm +24, cấp 5 nảy sang quái khác 48 px).
## Số lấy từ dữ liệu (quai.json, vu_khi.json, chuong.json); bảng tài liệu chép ở đây chỉ để đối chiếu dữ liệu với 03 §2.2.

const BT := preload("res://tests/test_ai_ban_thang.gd")
const QA := preload("res://tests/test_ai_quai.gd")
const TP := preload("res://tests/test_phong.gd")

const C2_MAPS: PackedStringArray = ["c2_01", "c2_02", "c2_03", "c2_04", "c2_05", "c2_06", "c2_07", "c2_08", "c2_09", "c2_10", "c2_11",
	"c2_12", "c2_phu", "c2_tru"]
## 03 §2.2: id → [hb, máu, chạm, đạn (null), tốc, giá, kiểu AI, bay].
## 28/10 (story 005, bao-cao/2026-10-28-can-bang-c2-story005.md): số sau cân bằng chương 2 — docs/03 §2.2 đã sửa theo.
const BANG_C2: Dictionary = {
	"cao_lua": [6, 44, 9, null, 140, 4, "lao", false],
	"ma_troi": [5, 40, 10, 8, 0, 2, "don_tho", false],
	"doi_dem": [5, 28, 7, null, 45, 1, "bay", true],
	"ho_ly": [6, 56, 10, 12, 35, 3, "ban_thang", false],
	"yeu_binh": [7, 88, 12, null, 30, 3, "khien", false],
}


func _rules() -> RulesData:
	return RulesData.get_default()


func _row(id: String) -> Dictionary:
	return _rules().enemies.get(id, {})


func _ps(id: String) -> Dictionary:
	return _row(id).get("tham_so_ai", {})


## Bia đứng yên (không AI): máu lớn, đã hiện xong.
static func dummy(w: World, p: Vector2, hp: float = 100000.0) -> Enemy:
	var e := Enemy.new()
	e.uid = w.alloc_uid()
	e.kind = "bia"
	e.pos = p
	e.radius = 6.0
	e.hp_max = hp
	e.hp = hp
	w.add_enemy(e)
	w.take_events()
	return e


static func hits_on(evs: Array[Dictionary], uid: int) -> int:
	var n := 0
	for ev in evs:
		if ev["type"] == Events.ENEMY_HIT and int(ev.get("uid", 0)) == uid:
			n += 1
	return n


# ---------------------------------------------------------------- dữ liệu

func test_quai_chuong_2_dung_bang(t: Object) -> bool:
	for id: String in BANG_C2:
		var exp: Array = BANG_C2[id]
		var row := _row(id)
		t.check(not row.is_empty(), "quai.json có %s" % id)
		if row.is_empty():
			continue
		t.eq(int(row["chuong"]), 2, "%s chương 2" % id)
		t.eq(int(row["hb"]), exp[0], "%s HB" % id)
		t.eq(int(row["mau"]), exp[1], "%s máu" % id)
		t.eq(int(row["cham"]), exp[2], "%s chạm" % id)
		t.check((row["dan"] == null) == (exp[3] == null) and (exp[3] == null or int(row["dan"]) == exp[3]), "%s đạn" % id)
		t.eq(int(row["toc"]), exp[4], "%s tốc" % id)
		t.eq(int(row["gia"]), exp[5], "%s giá" % id)
		t.eq(row["ai"], exp[6], "%s kiểu AI" % id)
		t.eq(bool(row["bay"]), exp[7], "%s bay" % id)
		t.check(EnemyAI.has_kind(str(row["ai"])), "%s có file AI" % id)
	t.eq(_row("cao_lua").get("bay_dan"), [2.0, 3.0], "Cáo Lửa theo bầy 2–3 (giá cho cả bầy)")
	var cl := _ps("cao_lua")
	t.near(float(cl["rung"]), 0.6, 0.0001, "Cáo Lửa rung 0,6 s")
	t.near(float(cl["thoi_gian_lao"]), 1.0, 0.0001, "phóng 1,0 s")
	t.near(float(cl["nghi"]), 1.4, 0.0001, "nghỉ 1,4 s (28/10 lượt 2, trước 2,5)")
	t.near(float(cl["toc_nghi"]), 25.0, 0.0001, "đi chậm 25 px/s")
	var mt := _ps("ma_troi")
	t.near(float(mt["chu_ky"]), 3.5, 0.0001, "Ma Trơi mỗi 3,5 s (28/10 lượt 2, trước 4,5)")
	t.near(float(mt["mo_di"]), 0.5, 0.0001, "mờ 0,5 s")
	t.near(float(mt["bao_truoc"]), 0.5, 0.0001, "vòng báo 0,5 s")
	t.eq(int(mt["so_vien"]), 3, "quạt 3 viên")
	t.near(float(mt["goc_quat"]), 15.0, 0.0001, "±15°")
	t.near(float(mt["toc_dan"]), 100.0, 0.0001, "100 px/s")
	var dd := _ps("doi_dem")
	t.near(float(dd["bien_do"]), 12.0, 0.0001, "Dơi lượn biên độ 12 px")
	t.near(float(dd["bat_lui"]), 16.0, 0.0001, "trúng đòn bật lùi 16 px")
	var hl := _ps("ho_ly")
	t.eq(hl["khoang_cach"], [80.0, 140.0], "Hồ Ly giữ 80–140 px")
	t.eq(int(hl["so_vien"]), 2, "2 viên liên tiếp")
	t.near(float(hl["cach_vien"]), 0.15, 0.0001, "cách 0,15 s")
	t.near(float(hl["nghi"]), 2.2, 0.0001, "nghỉ 2,2 s")
	t.near(float(hl["bong_chu_ky"]), 6.0, 0.0001, "bóng giả mỗi 6 s")
	t.eq(int(hl["bong_so"]), 2, "2 bóng")
	t.near(float(hl["bong_song"]), 4.0, 0.0001, "sống 4 s")
	t.eq(int(hl["bong_no_vien"]), 3, "nổ 3 viên lửa cáo")
	t.near(float(hl["bong_no_toc"]), 60.0, 0.0001, "60 px/s")
	t.near(float(hl["bong_no_st"]), 8.0, 0.0001, "8 sát thương")
	var yb := _ps("yeu_binh")
	t.near(float(yb["cung_khien"]), 120.0, 0.0001, "khiên cung 120°")
	t.near(float(yb["toc_quay"]), 90.0, 0.0001, "quay 90°/s")
	t.near(float(yb["tam_dam"]), 40.0, 0.0001, "đâm trong 40 px")
	t.near(float(yb["bao_dam"]), 0.5, 0.0001, "vạch 0,5 s (28/10 lượt 2, trước 0,6)")
	t.near(float(yb["dai_giao"]), 32.0, 0.0001, "giáo dài 32 px")
	t.near(float(yb["st_giao"]), 12.0, 0.0001, "sát thương 12")
	t.near(float(yb["nghi_dam"]), 1.0, 0.0001, "nghỉ 1,0 s giữa hai lần đâm (29/10 lượt 3, trước 1,1)")
	t.near(float(dd["hoi_cham"]), 1.2, 0.0001, "Dơi chạm xong 1,2 s mới chạm lại (28/10 lượt 2, trước 2,0)")
	t.near(float(dd["lui_cham"]), 1.0, 0.0001, "Dơi chạm xong bay lùi 1,0 s")
	return true


## Neo khung (assets/khung_hinh.json của luồng mỹ thuật là nguồn; quai.json chép lại vì lõi không đọc assets/). Chưa có hình thì bỏ qua.
func test_quai_chuong_2_khop_khung_hinh(t: Object) -> bool:
	var sheet: Variant = RulesData.read_json("res://assets/khung_hinh.json")
	if not (sheet is Dictionary):
		return true
	for id: String in BANG_C2:
		var meta: Dictionary = (sheet as Dictionary).get("quai/c2_%s.png" % id, {})
		if meta.is_empty():
			continue
		var ps := _ps(id)
		t.eq(ps.get("tam"), meta.get("tam"), "%s tam khớp khung_hinh" % id)
		t.eq(ps.get("khung"), meta.get("khung"), "%s khung khớp khung_hinh" % id)
		if meta.has("neo_ban"):
			t.eq(ps.get("neo_ban"), meta.get("neo_ban"), "%s neo_ban khớp" % id)
	return true


## Luật đọc được (02 §5.1): đòn > 15 của quái thường báo ≥ 0,45 s; đạn ≤ 110 px/s.
func test_luat_doc_duoc_quai_chuong_2(t: Object) -> bool:
	t.check(float(_ps("yeu_binh")["st_giao"]) <= 15.0 or float(_ps("yeu_binh")["bao_dam"]) >= 0.45, "đâm giáo > 15 thì có vạch ≥ 0,45 s")
	t.check(float(_ps("yeu_binh")["bao_dam"]) >= 0.45, "đâm giáo vẫn có vạch ≥ 0,45 s")
	t.check(float(_ps("cao_lua")["rung"]) >= 0.45, "Cáo Lửa rung ≥ 0,45 s trước khi lao")
	for id: String in ["ma_troi", "ho_ly"]:
		t.check(float(_ps(id)["toc_dan"]) <= 110.0, "%s đạn ≤ 110 px/s" % id)
	return true


# ---------------------------------------------------------------- Cáo Lửa (lao, bầy)

func test_cao_lua_bay_2_3_chung_nhom(t: Object) -> bool:
	var seen := {}
	for seed_v in range(1, 9):
		var w := BT.sandbox(seed_v)
		var n := Spawner.spawn_unit(w, "cao_lua", Vector2(136, 120), false)
		t.check(n >= 2 and n <= 3, "bầy 2–3 con (có %d)" % n)
		seen[n] = true
		var g := w.enemies[0].group
		t.check(g != 0, "có nhóm")
		for e in w.enemies:
			t.eq(e.group, g, "chung một nhóm (rơi vỏ sò một lần)")
	t.check(seen.has(2) and seen.has(3), "rút được cả bầy 2 và 3 (%s)" % str(seen.keys()))
	return true


func test_cao_lua_rung_roi_lao_140(t: Object) -> bool:
	var w := QA.vulnerable(3)
	var e := QA.spawn(w, "cao_lua", Vector2(136, 200))
	var ai := QA.ai_of(e, RushAI) as RushAI
	ai.timer = 1
	BT.run(w, 1)
	t.eq(ai.mode, RushAI.Mode.WINDUP, "rung mình")
	var tels := QA.telegraphs_of(w, e.uid)
	t.eq(tels.size(), 1, "vạch báo hướng lao")
	var p0 := e.pos
	var evs := BT.run(w, World.steps(float(_ps("cao_lua")["rung"])))
	t.check(e.pos.distance_to(p0) < 0.01, "đứng yên lúc rung")
	t.eq(ai.mode, RushAI.Mode.DASH, "hết giờ rung (0,6 s) thì lao")
	t.eq(BT.of_type(evs, Events.ENEMY_DASH).size(), 1, "sự kiện lao")
	var a := e.pos
	BT.run(w, 10)
	t.near(e.pos.distance_to(a), 140.0 * 10.0 / 60.0, 1.0, "lao 140 px/s")
	return true


# ---------------------------------------------------------------- Ma Trơi (don_tho, dịch chuyển)

func test_ma_troi_mo_an_hien_ban_quat(t: Object) -> bool:
	var w := QA.vulnerable(4)
	var e := QA.spawn(w, "ma_troi", Vector2(136, 160))
	var ai := QA.ai_of(e, AmbushAI) as AmbushAI
	ai.timer = 1
	BT.run(w, 1)
	t.eq(ai.mode, AmbushAI.Mode.MO, "mờ đi")
	t.check(e.is_targetable(), "đang mờ vẫn bị đánh được")
	BT.run(w, World.steps(0.5))
	t.eq(ai.mode, AmbushAI.Mode.AN, "ẩn sau 0,5 s")
	t.check(not e.is_targetable() and not e.contact_enabled, "ẩn: không bị chọn, không chạm")
	var tels := QA.telegraphs_of(w, e.uid)
	t.eq(tels.size(), 1, "vòng xanh báo chỗ mới")
	if tels.size() == 1:
		t.eq(tels[0].kind, Telegraph.RING, "vòng")
		t.check(tels[0].pos.distance_to(e.pos) < 0.01, "vòng ở đúng chỗ sẽ hiện")
	var d := e.pos.distance_to(w.player.pos)
	t.check(d >= 64.0 and d <= 128.0, "chỗ mới cách người chơi 64–128 px (%.0f)" % d)
	t.check(w.grid.line_of_sight(e.pos, w.player.pos), "chỗ mới có đường bắn tới người chơi")
	t.eq(w.grid.tile(Grid.cell_of(e.pos)), Grid.FLOOR, "chỗ mới là sàn trơn")
	var start := w.step_index
	var evs := BT.run(w, World.steps(0.5) + 1)
	var shots := BT.of_type(evs, Events.BULLET_SPAWNED, "enemy")
	t.eq(shots.size(), 3, "hiện ra bắn quạt 3 viên")
	if not shots.is_empty():
		t.eq(int(shots[0]["step"]) - start, World.steps(0.5) - 1, "bắn ngay lúc hiện (0,5 s sau khi ẩn)")
	t.check(e.is_targetable(), "hiện ra: bị đánh được")
	var to_p := (w.player.pos - e.pos).normalized()
	var angles := []
	for i in w.enemy_bullets.count:
		t.near(w.enemy_bullets.vel[i].length(), 100.0, 0.01, "100 px/s")
		angles.append(rad_to_deg(to_p.angle_to(w.enemy_bullets.vel[i])))
	angles.sort()
	if angles.size() == 3:
		t.near(float(angles[1]) - float(angles[0]), 15.0, 0.01, "quạt cách 15°")
		t.near(float(angles[2]) - float(angles[1]), 15.0, 0.01, "quạt cách 15° (±15°)")
		t.near(float(angles[1]), 0.0, 2.0, "viên giữa nhắm người chơi (từ miệng bắn lệch neo vài px)")
	return true


func test_ma_troi_chu_ky_3s_va_tinh_anh(t: Object) -> bool:
	var w := QA.vulnerable(5)
	var e := QA.spawn(w, "ma_troi", Vector2(136, 160))
	(QA.ai_of(e, AmbushAI) as AmbushAI).timer = 1
	var evs := BT.run(w, 60 * 11)
	var steps_fired := []
	for ev in BT.of_type(evs, Events.BULLET_SPAWNED, "enemy"):
		if steps_fired.is_empty() or int(steps_fired[steps_fired.size() - 1]) != int(ev["step"]):
			steps_fired.append(int(ev["step"]))
	t.check(steps_fired.size() >= 2, "bắn nhiều lần")
	for i in range(1, steps_fired.size()):
		t.eq(int(steps_fired[i]) - int(steps_fired[i - 1]), World.steps(3.5), "mỗi 3,5 s (28/10 lượt 2)")
	var w2 := QA.vulnerable(5)
	var e2 := QA.spawn(w2, "ma_troi", Vector2(136, 160), true)
	(QA.ai_of(e2, AmbushAI) as AmbushAI).timer = 1
	# Story 007: Tinh Anh hiện thân rồi chờ `tre_ban_tinh_anh` (0,25 s) mới bắn → chạy thêm ngần ấy bước.
	var evs2 := BT.run(w2, 70 + World.steps(0.25))
	t.eq(BT.of_type(evs2, Events.BULLET_SPAWNED, "enemy").size(), 4, "Tinh Anh +1 viên quạt (02 §8)")
	return true


# ---------------------------------------------------------------- Dơi Đêm (bay ve_phia)

func test_doi_dem_bay_qua_nuoc_ve_phia_nguoi_choi(t: Object) -> bool:
	var rows := {}
	for y in range(10, 15):
		rows[y] = "#~~~~~~~~~~~~~~#"
	var w := BT.sandbox(8, {}, rows)
	BT.pacify(w)
	var e := QA.spawn(w, "doi_dem", Vector2(136, 60))
	var min_d := INF
	var min_x := INF
	var max_x := -INF
	for i in 60 * 10:
		BT.run(w, 1)
		min_d = minf(min_d, e.pos.distance_to(w.player.pos))
		if e.pos.y > 140.0 and e.pos.y < 230.0:
			min_x = minf(min_x, e.pos.x)
			max_x = maxf(max_x, e.pos.x)
	t.check(min_d <= e.radius + 4.0 + 1.0, "bay thẳng tới chạm người chơi (gần nhất %.1f px)" % min_d)
	t.check(max_x - min_x > 4.0, "lượn sin (%.1f px)" % (max_x - min_x))
	return true


func test_doi_dem_trung_don_bat_lui_16(t: Object) -> bool:
	var w := BT.sandbox(9)
	BT.pacify(w)
	var e := QA.spawn(w, "doi_dem", Vector2(136, 200))
	var d0 := e.pos.distance_to(w.player.pos)
	w.damage_enemy(e, 1.0, false, "dan", e.pos)
	t.near(e.pos.distance_to(w.player.pos) - d0, 16.0, 0.5, "bật lùi 16 px ra xa người chơi")
	var e2 := QA.spawn(w, "doi_dem", Vector2(60, 200))
	var before := e2.pos
	w.damage_enemy(e2, 1.0, false, "chay", e2.pos)
	t.check(e2.pos.distance_to(before) < 0.01, "Cháy (sát thương theo thời gian) không bật lùi")
	return true


## Người chơi bất tử (gỡ lỗi / sau trúng) thì chạm không ăn — Dơi vẫn bật ra, không dính chặt vào người (bot / người chơi đứng bắn được).
func test_doi_dem_khong_dinh_vao_nguoi_choi(t: Object) -> bool:
	var w := BT.sandbox(10)
	BT.pacify(w)
	var e := QA.spawn(w, "doi_dem", Vector2(136, 340))
	var overlap := 0
	var n := 60 * 6
	for i in n:
		BT.run(w, 1)
		if e.pos.distance_to(w.player.pos) <= e.radius + 4.0:
			overlap += 1
	t.check(overlap < n / 5, "chồng lên người chơi < 20%% thời gian (%d/%d bước)" % [overlap, n])
	return true


# ---------------------------------------------------------------- Hồ Ly Ảo Ảnh (ban_thang + bóng giả)

func test_ho_ly_ban_2_vien_cach_015(t: Object) -> bool:
	var w := QA.vulnerable(11)
	var e := QA.spawn(w, "ho_ly", Vector2(136, 282))
	var ai := QA.ai_of(e, ShooterAI) as ShooterAI
	ai.timer = 0
	ai.shadow_timer = 100000
	var evs := BT.run(w, 60)
	var shots := BT.of_type(evs, Events.BULLET_SPAWNED, "enemy")
	t.eq(shots.size(), 2, "2 viên một loạt")
	if shots.size() == 2:
		t.eq(int(shots[1]["step"]) - int(shots[0]["step"]), World.steps(0.15), "cách 0,15 s")
	for i in w.enemy_bullets.count:
		t.near(w.enemy_bullets.vel[i].length(), 100.0, 0.01, "100 px/s")
	return true


func test_ho_ly_tao_2_bong_gia_song_4s(t: Object) -> bool:
	var w := QA.vulnerable(12)
	var e := QA.spawn(w, "ho_ly", Vector2(136, 200))
	var ai := QA.ai_of(e, ShooterAI) as ShooterAI
	ai.timer = 100000
	ai.shadow_timer = 1
	BT.run(w, 1)
	var bong: Array[Enemy] = []
	for o in w.enemies:
		if o.alive and bool(o.vars.get("bong_gia", false)):
			bong.append(o)
	t.eq(bong.size(), 2, "tạo 2 bóng giả")
	for b in bong:
		t.eq(b.kind, "ho_ly", "bóng cùng hình Hồ Ly")
		t.eq(int(b.vars.get("chu", 0)), e.uid, "bóng nhớ bản thật")
		t.eq(b.hp, 1.0, "bóng máu 1")
		t.check(b.minion, "bóng là quái phụ (không rơi vỏ sò)")
		t.check(not b.contact_enabled, "bóng không chạm")
		t.check(b.is_targetable(), "bóng được tự ngắm như quái thường (02 §14)")
	t.check(not bool(e.vars.get("bong_gia", false)), "bản thật không có cờ bóng (view vẽ đốm lửa cáo ở chóp đuôi bản thật)")
	var evs := BT.run(w, World.steps(4.0) + 2)
	t.eq(BT.of_type(evs, Events.BULLET_SPAWNED, "enemy").size(), 0, "bóng không bắn")
	t.eq(BT.of_type(evs, Events.ENEMY_VANISHED).size(), 2, "bóng tan sau 4 s")
	for b in bong:
		t.check(not b.alive, "bóng đã tan")
	# Bóng thứ hai tới đúng 6 s sau lần đầu.
	var evs2 := BT.run(w, World.steps(6.0) - World.steps(4.0) - 2)
	var made := 0
	for ev in evs2:
		if ev["type"] == Events.ENEMY_ACTION and str(ev.get("action", "")) == "tao_bong":
			made += 1
	t.eq(made, 1, "lần tạo bóng kế tiếp sau 6 s")
	return true


func test_ho_ly_bong_trung_don_tan_no_3_vien(t: Object) -> bool:
	var w := QA.vulnerable(13)
	var e := QA.spawn(w, "ho_ly", Vector2(136, 200))
	var ai := QA.ai_of(e, ShooterAI) as ShooterAI
	ai.timer = 100000
	ai.shadow_timer = 1
	BT.run(w, 1)
	var b: Enemy = null
	for o in w.enemies:
		if bool(o.vars.get("bong_gia", false)):
			b = o
			break
	t.check(b != null, "có bóng")
	if b == null:
		return true
	w.take_events()
	w.enemy_bullets.clear()
	w.damage_enemy(b, 50.0, false, "dan", b.pos)
	var evs := w.take_events()
	t.eq(BT.of_type(evs, Events.ENEMY_KILLED).size(), 0, "bóng không bị 'hạ' (không rơi, không tính hạ)")
	t.check(b.alive and not b.is_targetable(), "đang tan 0,2 s: tự ngắm bỏ qua")
	t.eq(w.enemy_bullets.count, 3, "nổ 3 viên lửa cáo")
	for i in w.enemy_bullets.count:
		t.near(w.enemy_bullets.vel[i].length(), 60.0, 0.01, "60 px/s")
		t.eq(w.enemy_bullets.kind[i], 1, "loại B")
		t.near(w.enemy_bullets.damage[i], 8.0, 0.01, "8 sát thương (phòng 1)")
	BT.run(w, World.steps(0.2) + 1)
	t.check(not b.alive, "tan hẳn")
	t.check(e.alive, "bản thật còn")
	return true


func test_ho_ly_chet_thi_bong_tan(t: Object) -> bool:
	var w := QA.vulnerable(14)
	var e := QA.spawn(w, "ho_ly", Vector2(136, 200))
	var ai := QA.ai_of(e, ShooterAI) as ShooterAI
	ai.timer = 100000
	ai.shadow_timer = 1
	BT.run(w, 1)
	w.kill_enemy(e)
	var alive := 0
	for o in w.enemies:
		if o.alive and bool(o.vars.get("bong_gia", false)):
			alive += 1
	t.eq(alive, 0, "bản thật chết → bóng tan")
	return true


# ---------------------------------------------------------------- Yêu Binh Khiên (khien có khiên)

func _shoot_at(w: World, e: Enemy, from: Vector2, flags: int) -> int:
	w.player_bullets.clear()
	w.take_events()
	var dir := (e.pos - from).normalized()
	w.player_bullets.spawn(from, dir * 200.0, 3.0, 1.0, 0, 0, flags)
	var evs := BT.run(w, 20)
	return hits_on(evs, e.uid)


func test_yeu_binh_khien_chan_dan_phia_truoc(t: Object) -> bool:
	var w := BT.sandbox(15)
	BT.pacify(w)
	var e := QA.spawn(w, "yeu_binh", Vector2(136, 250))
	var ai := QA.ai_of(e, ShellAI) as ShellAI
	e.speed = 0.0
	ai.thrust_cd = 100000
	ai.shield_dir = Vector2.DOWN
	ai.turn_rate = 0.0
	t.eq(_shoot_at(w, e, Vector2(136, 300), 0), 0, "đạn từ phía trước bị khiên chặn")
	t.eq(_shoot_at(w, e, Vector2(136, 200), 0), 1, "đạn từ sau lưng trúng")
	t.eq(_shoot_at(w, e, Vector2(186, 250), 0), 1, "đạn ngang hông (ngoài cung 120°) trúng")
	t.eq(_shoot_at(w, e, Vector2(136, 300), SkillEffects.F_XUYEN_GIAP), 1, "Xuyên Giáp xuyên khiên")
	t.eq(_shoot_at(w, e, Vector2(136, 300), BulletManager.F_AXE), 1, "Rìu xuyên khiên")
	t.eq(_shoot_at(w, e, Vector2(136, 300), BulletManager.F_HOMING), 1, "Long Châu (đạn lái) xuyên khiên")
	t.eq(_shoot_at(w, e, Vector2(136, 300), BulletManager.F_BOUNCE), 1, "đạn nảy xuyên khiên")
	return true


## Hạ khiên khi giơ giáo / đâm và `ha_khien_sau_dam` (0,6 s) sau đó — cửa sổ đánh trả (xem khien.gd).
func test_yeu_binh_ha_khien_khi_dam(t: Object) -> bool:
	var w := BT.sandbox(18)
	BT.pacify(w)
	w.player.pos = Vector2(136, 300)
	var e := QA.spawn(w, "yeu_binh", Vector2(136, 270))
	var ai := QA.ai_of(e, ShellAI) as ShellAI
	e.speed = 0.0
	ai.thrust_cd = 0
	BT.run(w, 1)
	t.eq(ai.mode, ShellAI.Mode.DAM, "giơ giáo")
	t.check(ai.shield_lowered() and bool(e.vars.get("ha_khien", false)), "giơ giáo: hạ khiên")
	BT.run(w, World.steps(float(_ps("yeu_binh")["bao_dam"])) + 12)
	t.eq(ai.mode, ShellAI.Mode.BO, "đâm xong")
	t.check(ai.shield_lowered(), "ngay sau cú đâm vẫn hạ khiên")
	BT.run(w, World.steps(0.6))
	t.check(not ai.shield_lowered(), "hết 0,6 s: khiên lên lại")
	return true


func test_yeu_binh_quay_khien_90_do_moi_giay(t: Object) -> bool:
	var w := BT.sandbox(16)
	BT.pacify(w)
	var e := QA.spawn(w, "yeu_binh", Vector2(136, 250))
	var ai := QA.ai_of(e, ShellAI) as ShellAI
	e.speed = 0.0
	ai.thrust_cd = 100000
	ai.shield_dir = Vector2.UP          # người chơi ở dưới: khiên phải quay 180°
	BT.run(w, 30)
	t.near(rad_to_deg(Vector2.UP.angle_to(ai.shield_dir)) * signf(Vector2.UP.angle_to(ai.shield_dir)), 45.0, 1.0, "0,5 s quay 45°")
	BT.run(w, 90)
	t.check(ai.shield_dir.dot(Vector2.DOWN) > 0.999, "2 s quay xong về phía người chơi")
	return true


func test_yeu_binh_dam_giao_co_vach(t: Object) -> bool:
	var w := QA.vulnerable(17)
	w.player.pos = Vector2(136, 300)
	var e := QA.spawn(w, "yeu_binh", Vector2(136, 270))
	var ai := QA.ai_of(e, ShellAI) as ShellAI
	ai.thrust_cd = 0
	var hp0 := w.player.hp
	BT.run(w, 1)
	t.eq(ai.mode, ShellAI.Mode.DAM, "trong 40 px → giơ giáo")
	var tels := QA.telegraphs_of(w, e.uid)
	t.eq(tels.size(), 1, "vạch đỏ")
	if tels.size() == 1:
		t.eq(tels[0].kind, Telegraph.LINE, "vạch")
		t.check(not tels[0].soft, "vạch đỏ (không mờ): đòn > 15")
		t.near(tels[0].length, e.radius + 32.0, 0.01, "dài hb + 32 px")
		t.check(tels[0].time_total >= 0.45, "báo ≥ 0,45 s")
	BT.run(w, World.steps(float(_ps("yeu_binh")["bao_dam"])))
	t.near(float(hp0 - w.player.hp), 12.0, 0.6, "đâm trúng 12 (phòng 1; 28/10, trước 20)")
	# Né ra khỏi vạch thì không trúng.
	var w2 := QA.vulnerable(17)
	w2.player.pos = Vector2(136, 300)
	var e2 := QA.spawn(w2, "yeu_binh", Vector2(136, 270))
	(QA.ai_of(e2, ShellAI) as ShellAI).thrust_cd = 0
	BT.run(w2, 1)
	var hp1 := w2.player.hp
	w2.player.pos = Vector2(170, 300)
	BT.run(w2, World.steps(float(_ps("yeu_binh")["bao_dam"])))
	t.eq(w2.player.hp, hp1, "đứng ngoài vạch: không trúng")
	return true


# ---------------------------------------------------------------- Sơ đồ chương 2

func test_so_do_chuong_2_dung_luat(t: Object) -> bool:
	var rules := _rules()
	var tp: Object = TP.new()
	for id in C2_MAPS:
		t.check(rules.has_room(id), "có assets/data/phong/%s.json" % id)
		var m := rules.room(id)
		t.eq(int(m.get("chuong", 0)), 2, "%s chương 2" % id)
		# test_phong::test_moi_so_do_dung_luat đã kiểm luật 07 §6 cho mọi sơ đồ (gồm c2_*); ở đây kiểm thêm lối ≥ 3 ô cho MỌI sơ đồ chương 2.
		var hep: Array = tp.call("loi_hep_cua", id)
		t.check(hep.is_empty(), "%s: mọi lối có quái đi qua rộng ≥ 3 ô (lối hẹp: %s)" % [id, str(hep)])
	tp.call("kiem_thiet_ke_man", t, 2)
	tp.call("kiem_be_da_dang", t, 2)
	# Ghi chú quái 03 §4.1.
	t.eq(int((rules.room("c2_05").get("gioi_han", {}) as Dictionary).get("yeu_binh", -1)), 0, "c2_05: không Yêu Binh")
	t.eq(int((rules.room("c2_11").get("gioi_han", {}) as Dictionary).get("ma_troi", -1)), 2, "c2_11: không quá 2 Ma Trơi")
	t.check((rules.room("c2_06").get("uu_tien", {}) as Dictionary).has("doi_dem"), "c2_06: Dơi ưu tiên")
	var g6 := Grid.from_rows(rules.room("c2_06").get("luoi", []))
	var dam := 0
	var seen := {}
	for y in Grid.H:
		for x in Grid.W:
			if g6.tile(Vector2i(x, y)) == Grid.DEEP and not seen.has(Vector2i(x, y)):
				dam += 1
				var q: Array[Vector2i] = [Vector2i(x, y)]
				seen[Vector2i(x, y)] = true
				while not q.is_empty():
					var c: Vector2i = q.pop_back()
					for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var n := c + d
						if n.x >= 0 and n.y >= 0 and n.x < Grid.W and n.y < Grid.H and g6.tile(n) == Grid.DEEP and not seen.has(n):
							seen[n] = true
							q.append(n)
	t.eq(dam, 3, "c2_06 Đầm Sương: 3 đầm")
	# Trùm: c2_phu 4 cột đá (khối # rời viền), c2_tru 4 cột, không cửa, mép cột 1–3 và 12–14 là sàn khô cho nước dâng pha 3.
	for id: String in ["c2_phu", "c2_tru"]:
		var rows: Array = rules.room(id).get("luoi", [])
		var g := Grid.from_rows(rows)
		var cot := 0
		var mark := {}
		for y in range(1, Grid.H - 1):
			for x in range(1, Grid.W - 1):
				var c := Vector2i(x, y)
				if g.tile(c) != Grid.WALL or mark.has(c):
					continue
				var block: Array[Vector2i] = [c]
				mark[c] = true
				var touches := false
				var i := 0
				while i < block.size():
					var cc := block[i]
					i += 1
					for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var n := cc + d
						if n.x <= 0 or n.y <= 0 or n.x >= Grid.W - 1 or n.y >= Grid.H - 1:
							if g.tile(n) == Grid.WALL:
								touches = true
							continue
						if g.tile(n) == Grid.WALL and not mark.has(n):
							mark[n] = true
							block.append(n)
				if not touches:
					cot += 1
		t.eq(cot, 4, "%s: 4 cột đá giữa phòng" % id)
	var gt := Grid.from_rows(rules.room("c2_tru").get("luoi", []))
	t.eq(gt.door_cells.size(), 0, "c2_tru: không cửa")
	var kho := 0
	for y in range(5, 21):
		for x: int in [1, 2, 3, 12, 13, 14]:
			if gt.tile(Vector2i(x, y)) == Grid.FLOOR:
				kho += 1
	t.check(kho >= 80, "c2_tru: mép trái/phải hàng 5–20 phần lớn là sàn khô để nước dâng (%d/96 ô)" % kho)
	return true


# ---------------------------------------------------------------- chuong.json chương 2

func test_chuong_2_du_lieu(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(2)
	t.check(not ch.is_empty(), "chuong.json có chương 2")
	if ch.is_empty():
		return true
	var c1 := rules.chapter(1)
	t.eq(ch["thu_tu_phong"], c1["thu_tu_phong"], "thứ tự 20 phòng như mọi chương (02 §1.1)")
	t.eq(ch["so_dot"], c1["so_dot"], "số đợt như chương 1")
	t.eq(str(ch["so_do_phong_1"]), "c2_01", "phòng 1 = c2_01")
	t.eq((ch["so_do_chien_dau"] as Array).size(), 12, "12 sơ đồ chiến đấu")
	t.check((ch["so_do_chien_dau"] as Array).has("c2_01"), "so_do_phong_1 vẫn trong bể (03 §3.1)")
	t.eq(str(ch["so_do_phu"]), "c2_phu", "trùm phụ c2_phu")
	t.eq(str(ch["so_do_trum"]), "c2_tru", "trùm c2_tru")
	t.eq(str(ch["trum_phu"]), "cao_ba_duoi", "trùm phụ Cáo Ba Đuôi")
	t.eq(str(ch["trum"]), "ho_tinh", "trùm Hồ Tinh")
	t.eq(PackedStringArray(ch["quai"]), PackedStringArray(["doi_dem", "cao_lua", "ma_troi", "ho_ly", "yeu_binh"]), "5 quái chương 2")
	t.eq(int(ch["tran_dan"]), 45, "trần đạn chương 2 = 45 (02 §5.4)")
	t.near(float(ch["he_so_so"]), 1.4, 0.0001, "hệ số vỏ sò chương 2 ×1,4 (04 §2.1)")
	t.eq(str(ch["nhac"]), "nh_c2", "nhạc nh_c2")
	t.eq(Unlocks.chapter_state({"chuong_thang": [1]}, 2), "mo", "thắng chương 1 → chương 2 chơi được")
	return true


## Mô phỏng chuỗi rút sơ đồ (RoomRunner.pick_map thật) cho phòng chiến đấu 1–19, nhiều seed: mỗi sơ đồ đã mở mọi yếu tố, cấp trong giới hạn
## của phòng, đúng so_do_tu_phong, không hai phòng chiến đấu liền nhau cùng khuôn, không trùng 5 sơ đồ gần nhất.
func test_chuong_2_chuoi_rut_so_do(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(2)
	var order: Array = ch["thu_tu_phong"]
	var caps: Array = ch["cap_toi_da_theo_phong"]
	var open: Dictionary = ch["yeu_to_tu_phong"]
	var from_room: Dictionary = ch.get("so_do_tu_phong", {})
	var bad := []
	var used := {}
	for seed_v in range(1, 201):
		var st := RunState.new()
		st.chapter = 2
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_v
		var prev_shape := ""
		for r in range(1, 20):
			if not (str(order[r - 1]) in ["chien_dau", "tinh_anh"]):
				continue
			st.room_index = r
			var id := RoomRunner.pick_map(rules, st, rng)
			used[id] = true
			var m := rules.room(id)
			if not RoomRunner.map_unlocked(rules, id, open, r):
				bad.append("seed %d phòng %d: %s có yếu tố chưa mở" % [seed_v, r, id])
			if int(caps[r - 1]) > 0 and int(m.get("cap", 1)) > int(caps[r - 1]):
				bad.append("seed %d phòng %d: %s cấp %d > %d" % [seed_v, r, id, int(m.get("cap", 1)), int(caps[r - 1])])
			if int(from_room.get(id, 1)) > r:
				bad.append("seed %d phòng %d: %s trước phòng %d" % [seed_v, r, id, int(from_room.get(id, 1))])
			if r > 1 and str(m.get("khuon", "")) == prev_shape:
				bad.append("seed %d phòng %d: %s cùng khuôn với phòng trước" % [seed_v, r, id])
			var tail: Array = st.recent_maps.slice(maxi(0, st.recent_maps.size() - 5))
			if tail.has(id):
				bad.append("seed %d phòng %d: %s trùng 5 sơ đồ gần nhất" % [seed_v, r, id])
			prev_shape = str(m.get("khuon", ""))
			st.recent_maps.append(id)
	t.eq(bad.size(), 0, "chuỗi rút sơ đồ chương 2 đúng nhịp: %s" % str(bad.slice(0, 4)))
	t.eq(used.size(), 12, "200 lượt rút đủ 12 sơ đồ (%s)" % str(used.keys()))
	return true


## Bể quái theo phòng (Spawner.allowed_kinds + quai_tu_phong) và giới hạn sơ đồ (Spawner.plan_wave + gioi_han).
func test_chuong_2_be_quai(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(2)
	var r1 := Spawner.allowed_kinds(rules, ch, rules.room("c2_01"), 1)
	r1.sort()
	t.eq(r1, PackedStringArray(["cao_lua", "doi_dem"]), "phòng 1: Dơi + Cáo Lửa")
	var r4 := Spawner.allowed_kinds(rules, ch, rules.room("c2_02"), 4)
	t.eq(r4.size(), 5, "phòng 4: đủ 5 quái")
	t.check(not Spawner.allowed_kinds(rules, ch, rules.room("c2_02"), 2).has("ho_ly"), "Hồ Ly từ phòng 3")
	t.check(not Spawner.allowed_kinds(rules, ch, rules.room("c2_02"), 3).has("yeu_binh"), "Yêu Binh từ phòng 4")
	for id: String in r4:
		t.eq(int((rules.enemies[id] as Dictionary).get("chuong", 0)), 2, "%s là quái chương 2" % id)
	var rng := RandomNumberGenerator.new()
	var yb := 0
	var mt_max := 0
	for seed_v in range(1, 301):
		rng.seed = seed_v
		var k5 := Spawner.allowed_kinds(rules, ch, rules.room("c2_05"), 16)
		for id in Spawner.plan_wave(rules, k5, rules.room("c2_05"), 15, rng):
			if id == "yeu_binh":
				yb += 1
		var k11 := Spawner.allowed_kinds(rules, ch, rules.room("c2_11"), 16)
		var w1 := Spawner.plan_wave(rules, k11, rules.room("c2_11"), 15, rng)
		var prior := {}
		for id in w1:
			prior[id] = int(prior.get(id, 0)) + 1
		var w2 := Spawner.plan_wave(rules, k11, rules.room("c2_11"), 12, rng, prior)
		var n_mt := 0
		for id in w1 + w2:
			if id == "ma_troi":
				n_mt += 1
		mt_max = maxi(mt_max, n_mt)
	t.eq(yb, 0, "c2_05: 300 đợt không có Yêu Binh")
	t.check(mt_max <= 2 and mt_max > 0, "c2_11: tối đa 2 Ma Trơi cả phòng (cao nhất %d)" % mt_max)
	return true


## Lượt bot chương 2 tới phòng 5 không lỗi, không kẹt (mọi phòng sạch được).
func test_chuong_2_bot_qua_phong_dau(t: Object) -> bool:
	for seed_v: int in [1, 2]:
		var h := BotSim.make_header({"seed": seed_v, "chuong": 2, "bat_tu": true})
		var r := BotSim.run(h, "trung_binh", 60 * 60 * 8, "no", false, BotSim.DEFAULT_ROOM_CAP_S, null, 5)
		t.eq(str(r["ket_qua"]), "dung", "seed %d: tới phòng 5 (%s %s)" % [seed_v, str(r["ket_qua"]), str(r["loi"])])
	return true


# ---------------------------------------------------------------- Rìu Xéo (02 §6, §14)

func _axe_world(seed_v: int, level: int = 1, extra_rows: Dictionary = {}) -> World:
	var w := BT.sandbox(seed_v, {"vu_khi_chon": "riu_xeo", "ho_so": {"mat_trong": {}, "vu_khi": {"lao_dong": 1, "riu_xeo": level},
		"ky_nang_mo": []}}, extra_rows)
	BT.pacify(w)
	w.player.stats["knockback"] = 0.0
	return w


func test_riu_du_lieu(t: Object) -> bool:
	var row: Dictionary = _rules().weapons.get("riu_xeo", {})
	t.check(not row.is_empty(), "vu_khi.json có riu_xeo")
	t.near(float(row["he_so_st"]), 1.1, 0.0001, "×1,1 sát thương")
	t.near(float(row["he_so_toc"]), 0.9, 0.0001, "×0,9 tốc đánh")
	t.near(float(row["dan"]["toc"]), 150.0, 0.0001, "150 px/s")
	t.near(float(row["dan"]["tam"]), 96.0, 0.0001, "ra 96 px")
	t.near(float(row["cap3"]["tam_them"]), 24.0, 0.0001, "cấp 3 tầm +24")
	t.near(float(row["cap5"]["nay_ban_kinh"]), 48.0, 0.0001, "cấp 5 nảy trong 48 px")
	t.eq(row["mo_khoa"], {"thang_chuong": 2.0, "do_kho": "thuong"}, "mở khi thắng chương 2 (Thường)")
	var w := _axe_world(1)
	t.near(float(w.player.stats["w_dmg"]), 1.1, 0.0001, "stats w_dmg")
	t.near(float(w.player.stats["axe_range"]), 96.0, 0.0001, "cấp 1 tầm 96")
	t.near(float(_axe_world(1, 3).player.stats["axe_range"]), 120.0, 0.0001, "cấp 3 tầm 120")
	t.near(float(_axe_world(1, 4).player.stats["axe_hop"]), 0.0, 0.0001, "cấp 4 chưa nảy")
	t.near(float(_axe_world(1, 5).player.stats["axe_hop"]), 48.0, 0.0001, "cấp 5 nảy 48 px")
	t.check(not BT.sandbox(1).player.stats.has("axe_range"), "Lao Đồng không có khóa rìu")
	return true


## Bay ra đúng tầm rồi về tay; thời gian bay ≈ 2 × 96 / 150 = 1,28 s.
func test_riu_bay_ra_96_roi_ve_tay(t: Object) -> bool:
	var w := _axe_world(2)
	var target := dummy(w, Vector2(136, 150))
	t.check(w.fire_player_volley(), "ném rìu")
	t.eq(w.axes_in_flight(), 1, "một rìu đang bay")
	var far := 0.0
	var steps := 0
	while w.axes_in_flight() > 0 and steps < 300:
		BT.run(w, 1)
		steps += 1
		if w.player_bullets.count > 0:
			far = maxf(far, w.player_bullets.pos[0].distance_to(w.player.pos))
	t.near(far, 96.0, 3.0, "xa nhất ≈ 96 px (%.1f)" % far)
	t.eq(w.axes_in_flight(), 0, "rìu về tay")
	t.near(float(steps) / 60.0, 1.28, 0.08, "bay đi–về ≈ 1,28 s (%.2f s)" % (float(steps) / 60.0))
	t.eq(target.hp, target.hp_max, "bia ngoài tầm không trúng")
	return true


## Xuyên mọi quái, mỗi quái trúng 2 lần (đi, về).
func test_riu_xuyen_moi_quai_moi_quai_2_lan(t: Object) -> bool:
	var w := _axe_world(3)
	var a := dummy(w, Vector2(136, 350))
	var b := dummy(w, Vector2(136, 320))
	var evs: Array[Dictionary] = []
	w.fire_player_volley()
	for i in 200:
		evs.append_array(BT.run(w, 1))
		if w.axes_in_flight() == 0:
			break
	t.eq(hits_on(evs, a.uid), 2, "quái gần trúng 2 lần (đi, về)")
	t.eq(hits_on(evs, b.uid), 2, "quái xa trúng 2 lần — rìu xuyên")
	return true


## Chạm tường thì quay về ngay.
func test_riu_cham_tuong_quay_ve(t: Object) -> bool:
	var w := _axe_world(4, 1, {21: "################"})
	dummy(w, Vector2(136, 150))
	w.fire_player_volley()
	var far := 0.0
	var steps := 0
	while w.axes_in_flight() > 0 and steps < 300:
		BT.run(w, 1)
		steps += 1
		if w.player_bullets.count > 0:
			far = maxf(far, w.player_bullets.pos[0].distance_to(w.player.pos))
	t.check(far < 60.0, "dừng ở tường (xa nhất %.1f px < 96)" % far)
	t.check(steps < 50, "về tay sớm (%d bước)" % steps)
	t.eq(w.axes_in_flight(), 0, "không mất rìu")
	return true


## Chỉ một loạt rìu bay cùng lúc: hồi đòn (1 / (1,2 × 0,9) ≈ 0,93 s) ngắn hơn đường bay ≈ 1,28 s → nhịp ném = đường bay (02 §14).
func test_riu_mot_loat_bay_cung_luc(t: Object) -> bool:
	var w := BT.sandbox(5, {"vu_khi_chon": "riu_xeo", "ho_so": {"mat_trong": {}, "vu_khi": {"lao_dong": 1, "riu_xeo": 1}, "ky_nang_mo": []}})
	dummy(w, Vector2(136, 150))
	var fired := []
	var max_air := 0
	for i in 60 * 6:
		for ev in w.step(BT.idle()):
			if ev["type"] == Events.ATTACK_FIRED:
				fired.append(w.step_index)
		max_air = maxi(max_air, w.axes_in_flight())
	t.check(fired.size() >= 3, "ném nhiều lần (%d)" % fired.size())
	t.eq(max_air, 1, "không bao giờ quá 1 rìu bay")
	for i in range(1, fired.size()):
		t.check(int(fired[i]) - int(fired[i - 1]) >= 74, "ném lại sau khi rìu về (%d bước)" % (int(fired[i]) - int(fired[i - 1])))
	return true


## Cấp 3: tầm 120 px.
func test_riu_cap_3_tam_120(t: Object) -> bool:
	var w := _axe_world(6, 3)
	dummy(w, Vector2(136, 100))
	w.fire_player_volley()
	var far := 0.0
	for i in 300:
		BT.run(w, 1)
		if w.player_bullets.count > 0:
			far = maxf(far, w.player_bullets.pos[0].distance_to(w.player.pos))
		if w.axes_in_flight() == 0:
			break
	t.near(far, 120.0, 3.0, "cấp 3 xa nhất ≈ 120 px (%.1f)" % far)
	return true


## Cấp 5: lúc quay đầu nảy sang 1 quái khác trong 48 px (quái không nằm trên đường đi–về).
func test_riu_cap_5_nay_sang_quai_khac(t: Object) -> bool:
	for lv: int in [1, 5]:
		var w := _axe_world(7, lv)
		var a := dummy(w, Vector2(136, 300))
		var b := dummy(w, Vector2(176, 296))
		var evs: Array[Dictionary] = []
		w.fire_player_volley()
		for i in 400:
			evs.append_array(BT.run(w, 1))
			if w.axes_in_flight() == 0:
				break
		t.eq(w.axes_in_flight(), 0, "cấp %d: rìu về tay" % lv)
		t.check(hits_on(evs, a.uid) >= 1, "cấp %d: trúng quái đầu" % lv)
		if lv == 5:
			t.eq(hits_on(evs, b.uid), 1, "cấp 5: nảy trúng quái bên cạnh (40 px)")
		else:
			t.eq(hits_on(evs, b.uid), 0, "cấp 1: không nảy")
	return true


## Nảy Tường với Rìu → +16 px tầm mỗi chồng; Xuyên Giáp → +15% sát thương, không giảm theo lần xuyên (02 §6).
func test_riu_tuong_tac_ky_nang(t: Object) -> bool:
	var w := _axe_world(8)
	w.skills.add("thuy_nay_tuong")
	t.near(w.axe_range(), 112.0, 0.0001, "Nảy Tường 1 chồng: tầm 112")
	w.skills.add("thuy_nay_tuong")
	t.near(w.axe_range(), 128.0, 0.0001, "2 chồng: tầm 128")
	var w2 := _axe_world(8)
	dummy(w2, Vector2(136, 150))
	w2.fire_player_volley()
	var base := w2.player_bullets.damage[0]
	var w3 := _axe_world(8)
	w3.skills.add("kim_xuyen_giap")
	dummy(w3, Vector2(136, 150))
	w3.fire_player_volley()
	t.near(w3.player_bullets.damage[0] / base, 1.15, 0.0001, "Xuyên Giáp: +15% sát thương")
	t.near(w3.player_bullets.pierce_k[0], 1.0, 0.0001, "không giảm theo lần xuyên")
	t.eq(w3.player_bullets.bounces[0], 0, "rìu không nảy tường")
	return true


## Thanh tên trùm / Thư Tịch dùng `quai.<id>.ten` (UiKit.monster_name): mọi quái và trùm khai ở chuong.json phải có khóa trong
## localization/chuoi.csv — thiếu thì thanh trùm hiện mã thô "HO_TINH" (lỗi thấy trên Pixel 3, 28/10). Đọc thẳng CSV vì test headless
## có thể chưa nạp bản dịch.
func test_moi_quai_trum_co_ten_dich(t: Object) -> bool:
	var keys := {}
	var f := FileAccess.open("res://localization/chuoi.csv", FileAccess.READ)
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() >= 3 and row[1] != "" and row[2] != "":
			keys[row[0]] = true
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chuong.json"))
	for c: Dictionary in data["chuong"]:
		var ids: Array = (c.get("quai", []) as Array).duplicate()
		for k: String in ["trum_phu", "trum"]:
			if c.has(k):
				ids.append(c[k])
		for id: Variant in ids:
			t.check(keys.has("quai.%s.ten" % str(id)), "chương %d: thiếu quai.%s.ten (vi + en) trong chuoi.csv" % [int(c["id"]), str(id)])
	return true
