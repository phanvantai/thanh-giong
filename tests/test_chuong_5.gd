extends RefCounted
## Trạng thái (04/11): dữ liệu chương 5, sơ đồ c5, nền c5_tru, quái, trùm (test_trum_c5), mẹo, khóa dịch, từ cấm §2 #15 XONG. CHƯA: hình thật
## quái/trùm c5 (kg_quai_c5.py / kg_trum_c5.py — giao agent hình), bot học bụi tre + cân bằng (C), view bụi tre (B).
## Test chương 5 "Vũ Ninh" — bản mở rộng 1.2 "Ngựa sắt" (docs/11 §2 #1, #6–#11, #15, §3): hàng chuong.json chương 5 (beta 1.2), 10 sơ
## đồ c5_01–c5_10 dùng lại NGUYÊN bố cục + nền nướng c1 (bỏ c1_02, c1_06), c5_phu = bố cục + nền c3_phu, c5_tru bố cục c3_tru (4 bụi tre
## `T`) nền mới; nền c5 trỏ tệp ảnh ../c1_xx/ (không chép ảnh); 5 quái + Rơm Cháy (§3) chỉ dùng AI có sẵn, đều sáng tạo; Lốc Lửa chỉ chạm khi
## lao; Mối Đất chui đất không bắn; vật thể chương 5 = luật chương 1 ×1,5 sát thương; nhịp rút sơ đồ; lượt bot tới phòng 5.

const BT := preload("res://tests/test_ai_ban_thang.gd")
const QA := preload("res://tests/test_ai_quai.gd")

## docs/11 §2 #11: sơ đồ c5 → sơ đồ gốc (bố cục + nền).
const NGUON: Dictionary = {"c5_01": "c1_01", "c5_02": "c1_03", "c5_03": "c1_04", "c5_04": "c1_05", "c5_05": "c1_07", "c5_06": "c1_08",
	"c5_07": "c1_09", "c5_08": "c1_10", "c5_09": "c1_11", "c5_10": "c1_12", "c5_phu": "c3_phu"}
## docs/11 §3: id → [máu, chạm, đạn (null), tốc, giá (null = quái phụ), kiểu AI, bay]. Số sau cân bằng bot 04/11 (khởi điểm §3 ×≈1,2 máu,
## ×≈1,15 sát thương — bao-cao/2026-11-04-can-bang-c5-1.2.md).
## Lệch §3: Mối Đất chạm 8 (§3 ghi "—") vì cú trồi `st_troi` nhân theo phòng qua tỉ lệ `cham` (don_tho.gd); cham 0 thì cú trồi không tăng.
const BANG_C5: Dictionary = {
	"loc_lua": [96, 25, null, 30, 2, "huc", false],
	"bu_nhin_rom": [100, 13, null, 22, 2, "tach", false],
	"rom_chay": [18, 7, null, 45, null, "lao", false],
	"chau_chau_lua": [23, 14, null, 70, 2, "bay", true],
	"qua_khoi": [54, 12, 17, 34, 2, ["bay", "ban_toa"], true],
	"moi_dat": [84, 10, null, 0, 3, "don_tho", false],
	"binh_khoi": [30, 8, 8, 30, 1, "ban_thang", false],
}


func _rules() -> RulesData:
	return RulesData.get_default()


func _ps(id: String) -> Dictionary:
	return (_rules().enemies.get(id, {}) as Dictionary).get("tham_so_ai", {})


# ---------------------------------------------------------------- dữ liệu chương

func test_chuong_5_du_lieu(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(5)
	t.check(not ch.is_empty(), "chuong.json có chương 5")
	if ch.is_empty():
		return true
	t.check(not ch.has("beta"), "fork: chương 5 là nội dung phát hành — không còn khóa beta (đã gỡ §5)")
	t.eq((ch["thu_tu_phong"] as Array).size(), 20, "thứ tự 20 phòng")
	t.eq(str((ch["thu_tu_phong"] as Array)[9]), "phu", "phòng 10 = trùm phụ")
	t.eq(str((ch["thu_tu_phong"] as Array)[19]), "trum", "phòng 20 = trùm chương")
	t.eq((ch["so_dot"] as Array).size(), 20, "số đợt đủ 20 phòng")
	t.eq(str(ch["so_do_phong_1"]), "c5_01", "phòng 1 = c5_01")
	t.eq((ch["so_do_chien_dau"] as Array).size(), 10, "10 sơ đồ chiến đấu (§2 #11)")
	t.eq(str(ch["so_do_phu"]), "c5_phu", "trùm phụ c5_phu")
	t.eq(str(ch["so_do_trum"]), "c5_tru", "trùm c5_tru")
	t.eq(str(ch["trum_phu"]), "chau_chau_chua", "trùm phụ Châu Chấu Chúa (§2 #7)")
	t.eq(str(ch["trum"]), "yeu_khoi_binh", "trùm Yêu Khói Binh (§2 #8)")
	var q := PackedStringArray(ch["quai"])
	q.sort()
	t.eq(q, PackedStringArray(["bu_nhin_rom", "chau_chau_lua", "loc_lua", "moi_dat", "qua_khoi"]), "5 quái (§3)")
	t.eq(int(ch["tran_dan"]), 60, "trần đạn 60")
	t.near(float(ch["he_so_so"]), 2.4, 0.0001, "hệ số vỏ sò 2,4 (§3)")
	t.check(ch.get("ac_mong") is Dictionary, "có khối ac_mong")
	t.check(ch.get("nhuom") is Dictionary and Color.html_is_valid(str((ch["nhuom"] as Dictionary).get("nhan", ""))), "có bảng nhuộm ấm (nhuom.nhan)")
	var nh := Color.html(str((ch["nhuom"] as Dictionary)["nhan"]))
	t.check(nh.r >= nh.g and nh.g >= nh.b, "nhuộm ẤM: đỏ ≥ lục ≥ lam (%s)" % str(nh))
	t.eq(str(ch["nhac"]), "nh_c5", "nhạc nh_c5 Trâu Sơn (§2 #17)")
	for id: Variant in ch["quai_tu_phong"]:
		t.check(q.has(str(id)), "quai_tu_phong: %s là quái chương 5" % str(id))
	for id: Variant in ch["so_do_tu_phong"]:
		t.check((ch["so_do_chien_dau"] as Array).has(str(id)), "so_do_tu_phong: %s là sơ đồ chiến đấu c5" % str(id))
	# Fork: chuong.json CHỈ còn chương 5.
	t.eq(rules.chapters.size(), 1, "fork: đúng 1 chương")
	t.check(rules.chapter(1).is_empty() and rules.chapter(4).is_empty(), "chương 1–4 đã cắt")
	return true


## Sơ đồ c5 = bố cục c1 / c3_phu nguyên lưới (cấp, khuôn, yếu tố, sàn), chương 5; c5_tru = lưới c3_tru (4 bụi tre `T`).
func test_so_do_c5_dung_lai_bo_cuc(t: Object) -> bool:
	var rules := _rules()
	for id: String in NGUON:
		t.check(rules.has_room(id), "có sơ đồ %s" % id)
		if not rules.has_room(id):
			continue
		var m := rules.room(id)
		t.eq(int(m.get("chuong", 0)), 5, "%s: chương 5" % id)
		t.eq(str(m.get("nen_tu", "")), str(NGUON[id]), "%s: ghi rõ nền dùng lại (%s)" % [id, NGUON[id]])
		var g := Grid.from_rows(m.get("luoi", []))
		t.eq(g.errors.size(), 0, "%s: lưới không lỗi" % id)
	var tru := rules.room("c5_tru")
	t.check(not tru.has("nen_tu"), "c5_tru: nền MỚI (không dùng lại nền c3_tru có rễ Mộc Tinh)")
	var g2 := Grid.from_rows(tru.get("luoi", []))
	t.eq(g2.errors.size(), 0, "c5_tru: lưới không lỗi")
	t.eq(g2.drum_cells.size(), 4, "c5_tru: 4 bụi tre `T`")
	t.check(g2.boss_points.size() == 1, "c5_tru có 1 điểm B")
	return true


## Nền c5 (§2 #11): `nen_phong/c5_xx/phong.json` trỏ tệp ảnh của sơ đồ gốc (../c1_xx/…), không có ảnh chép; lưới nướng khớp lưới sơ đồ
## (WorldView.baked_matches_grid); đường dẫn có ".." nạp được (ResourceLoader rút gọn đường dẫn).
func test_nen_c5_tham_chieu_nen_cu(t: Object) -> bool:
	var rules := _rules()
	for id: String in NGUON:
		var dir := "res://assets/nen_phong/%s/" % id
		t.check(FileAccess.file_exists(dir + "phong.json"), "%s: có phong.json" % id)
		var pj: Variant = RulesData.read_json(dir + "phong.json")
		if not (pj is Dictionary):
			continue
		t.check(WorldView.baked_matches_grid(pj, rules.room(id).get("luoi", [])), "%s: lưới nướng khớp sơ đồ" % id)
		t.check(not FileAccess.file_exists(dir + "nen.png"), "%s: không chép nen.png (dùng lại %s)" % [id, NGUON[id]])
		for k: String in ["nen", "dao_cu", "truoc", "trieu", "trieu_bot"]:
			var f := str((pj as Dictionary).get(k, ""))
			if f == "":
				continue
			t.check(f.begins_with("../%s/" % NGUON[id]), "%s.%s trỏ ../%s/ (%s)" % [id, k, NGUON[id], f])
			t.check(ResourceLoader.exists(dir + f), "%s.%s nạp được: %s" % [id, k, (dir + f).simplify_path()])
	return true


# ---------------------------------------------------------------- quái

func test_quai_chuong_5_dung_bang(t: Object) -> bool:
	var rules := _rules()
	for id: String in BANG_C5:
		var row: Dictionary = rules.enemies.get(id, {})
		t.check(not row.is_empty(), "quai.json có %s" % id)
		if row.is_empty():
			continue
		var want: Array = BANG_C5[id]
		t.eq(int(row["mau"]), int(want[0]), "%s máu %d" % [id, want[0]])
		t.eq(int(row["cham"]), int(want[1]), "%s chạm %d" % [id, want[1]])
		t.eq(row["dan"] == null, want[2] == null, "%s có / không đạn" % id)
		if want[2] != null:
			t.eq(int(row["dan"]), int(want[2]), "%s đạn %d" % [id, want[2]])
		t.eq(int(row["toc"]), int(want[3]), "%s tốc %d" % [id, want[3]])
		t.eq(row["gia"] == null, want[4] == null, "%s quái phụ?" % id)
		if want[4] != null:
			t.eq(int(row["gia"]), int(want[4]), "%s giá %d" % [id, want[4]])
		t.eq(row["ai"], want[5], "%s AI %s" % [id, str(want[5])])
		t.eq(bool(row["bay"]), bool(want[6]), "%s bay" % id)
		t.eq(int(row["chuong"]), 5, "%s chương 5" % id)
		t.eq(str(row.get("nhan", "")), "sang_tao", "%s nhãn sang_tao (§3)" % id)
		var kinds: Array = row["ai"] if row["ai"] is Array else [row["ai"]]
		for k: Variant in kinds:
			t.check(EnemyAI.has_kind(str(k)), "%s: AI có sẵn %s (§3)" % [id, str(k)])
	t.eq(str(_ps("bu_nhin_rom")["con"]), "rom_chay", "Bù Nhìn Rơm bung ra Rơm Cháy")
	t.eq(int(_ps("bu_nhin_rom")["so_con"]), 2, "bung ra 2")
	t.eq(str(_ps("chau_chau_lua")["kieu_bay"]), "vong_quanh", "Châu Chấu Lửa bay vòng quanh")
	t.near(float(_ps("chau_chau_lua")["rung"]), 0.45, 0.001, "nháy báo 0,45 s")
	t.eq(str(rules.enemies["chau_chau_lua"].get("bay_dan")), str([3.0, 3.0]), "bầy 3")
	t.check(bool(rules.enemies["chau_chau_lua"].get("ngoai_tran", false)), "không tính vào trần quái sống")
	t.near(float(_ps("loc_lua")["bao_truoc"]), 0.6, 0.001, "Lốc Lửa vạch 0,6 s")
	t.check(bool(_ps("loc_lua")["chi_cham_khi_huc"]), "Lốc Lửa chỉ chạm khi lao")
	t.eq(str(_ps("qua_khoi")["kieu_bay"]), "troi", "Quạ Khói lượn rồi đậu lại (ban_toa đặt dung) bắn tỏa")
	t.eq(str(_ps("moi_dat")["kieu"]), "chui_dat", "Mối Đất: AI chui đất có sẵn (Rễ Quỷ)")
	t.check(float(_ps("moi_dat")["bao_truoc"]) >= 0.6 - 0.0001, "Mối Đất vòng đỏ ≥ 0,6 s")
	t.near(float(_ps("moi_dat")["st_troi"]), 30.0, 0.001, "trồi lên 30 (§3 khởi điểm 25, cân bằng 04/11)")
	# Fork 07/12: Binh Khói (chỉ Phòng 0) — clone đúng tham số ban_thang của Tôm Binh (không nằm trong `quai` chương 5
	# vì không rút vào phòng chiến đấu; xem test_chuong_5_du_lieu — danh sách 5 quái phòng giữ nguyên).
	t.eq(str(_ps("binh_khoi")["khoang_cach"]), str([64.0, 120.0]), "Binh Khói giữ khoảng cách như Tôm Binh")
	t.near(float(_ps("binh_khoi")["ngam"]), 0.5, 0.001, "Binh Khói ngắm 0,5 s")
	t.near(float(_ps("binh_khoi")["toc_dan"]), 90.0, 0.001, "Binh Khói đạn 90 px/s")
	t.eq(int(_ps("binh_khoi")["so_vien"]), 1, "Binh Khói bắn 1 viên (không tỏa như Quạ Khói)")
	return true


## Luật đọc được: đòn > 15 báo ≥ 0,6 s; chạm > 15 chỉ trong đòn đã báo; đạn ≤ 110 px/s.
func test_luat_doc_duoc_quai_chuong_5(t: Object) -> bool:
	for id: String in BANG_C5:
		var row: Dictionary = _rules().enemies.get(id, {})
		var ps := _ps(id)
		if float(row.get("cham", 0)) > 15.0:
			t.check(bool(ps.get("chi_cham_khi_huc", false)) and float(ps.get("bao_truoc", 0)) >= 0.6 - 0.0001,
				"%s: chạm > 15 chỉ khi lao, vạch ≥ 0,6 s" % id)
		if row.get("dan") != null and float(row["dan"]) > 15.0:
			var lead := float(ps.get("ban_sau", ps.get("bao_truoc", 0.0)))
			t.check(lead >= 0.6 - 0.0001, "%s: đạn > 15 báo ≥ 0,6 s (%.2f)" % [id, lead])
		if ps.has("toc_dan"):
			t.check(float(ps["toc_dan"]) <= 110.0, "%s: đạn ≤ 110 px/s" % id)
	return true


## Lốc Lửa: ngoài lúc lao thân không chạm; cú lao có vạch thì trúng đủ `cham` (25 sau cân bằng 04/11).
func test_loc_lua_chi_cham_khi_lao(t: Object) -> bool:
	var w := QA.vulnerable(21)
	w.player.pos = Vector2(136, 300)
	var e := QA.spawn(w, "loc_lua", Vector2(136, 304))
	var ai := QA.ai_of(e, ChargeAI) as ChargeAI
	ai.timer = 100000
	var hp0 := w.player.hp
	var evs := BT.run(w, 40)
	t.check(not e.contact_enabled, "ngoài lúc lao: tắt chạm")
	t.eq(BT.of_type(evs, Events.PLAYER_HIT).size(), 0, "nằm chồng lên người chơi 40 bước không gây chạm")
	t.eq(w.player.hp, hp0, "không mất máu")
	var w2 := QA.vulnerable(22)
	w2.player.pos = Vector2(136, 300)
	var e2 := QA.spawn(w2, "loc_lua", Vector2(136, 200))
	(QA.ai_of(e2, ChargeAI) as ChargeAI).timer = 0
	var hp1 := w2.player.hp
	var hits := BT.of_type(BT.run(w2, 80), Events.PLAYER_HIT)
	t.eq(hits.size(), 1, "đứng trên vạch thì bị lao trúng")
	if hits.size() == 1:
		t.eq(str(hits[0]["source"]), "cham:loc_lua", "nguồn chạm Lốc Lửa")
		t.eq(hp1 - w2.player.hp, int(BANG_C5["loc_lua"][1]), "chạm %d (phòng 1)" % int(BANG_C5["loc_lua"][1]))
	return true


func test_bu_nhin_rom_bung_ra_rom_chay(t: Object) -> bool:
	var w := QA.vulnerable(31)
	w.player.pos = Vector2(136, 340)
	var e := QA.spawn(w, "bu_nhin_rom", Vector2(136, 200))
	e.hp_max = 84
	e.hp = 84
	w.damage_enemy(e, 9999.0, false, "dan", e.pos)
	var kids := 0
	for x in w.enemies:
		if x.alive and x.kind == "rom_chay":
			kids += 1
			t.check(x.minion, "Rơm Cháy là quái phụ")
	t.eq(kids, 2, "Bù Nhìn Rơm chết bung ra 2 Rơm Cháy")
	return true


## Mối Đất: chui xuống, vòng đỏ dưới chân người chơi rồi trồi lên 25; không bắn viên nào (`dan` null).
func test_moi_dat_troi_len_khong_ban(t: Object) -> bool:
	var w := QA.vulnerable(41)
	w.player.pos = Vector2(136, 300)
	QA.spawn(w, "moi_dat", Vector2(136, 200))
	var evs := BT.run(w, 60 * 12)
	var bullets := 0
	for ev in BT.of_type(evs, Events.BULLET_SPAWNED):
		if str(ev.get("side", "")) == "enemy":
			bullets += int(ev.get("count", 1))
	t.eq(bullets, 0, "Mối Đất không bắn")
	var troi := 0
	for ev in BT.of_type(evs, Events.PLAYER_HIT):
		if str(ev.get("attack", "")) == "troi_len":
			troi += 1
			t.near(float(ev.get("amount", ev.get("damage", 0.0))), float(_ps("moi_dat")["st_troi"]), 0.5, "trồi lên st_troi (phòng 1)")
	t.check(troi >= 1, "đứng yên thì bị trồi lên trúng (%d lần)" % troi)
	return true


# ---------------------------------------------------------------- vật thể + nhịp

func test_vat_the_chuong_5_luat_chuong_1(t: Object) -> bool:
	var by: Dictionary = _rules().props.get("theo_chuong", {})
	t.check(by.has("5"), "vat_the.json có theo_chuong.5")
	var keys := (by.get("5", {}) as Dictionary).keys()
	keys.sort()
	t.eq(keys, ["he_so_st", "vo_chuong"], "chương 5 = luật vật chương 1, chỉ nhân sát thương (+ vo_chuong 1 cho hình — B)")
	t.eq(int(by["5"]["vo_chuong"]), 1, "vỏ hình vật = chương 1 (props_chapter, luồng B)")
	t.near(float(by["5"]["he_so_st"]), 1.5, 0.0001, "sát thương vật ×1,5")
	return true


## Chuỗi rút sơ đồ thật (RoomRunner.pick_map) phòng 1–19, 200 seed: chỉ sơ đồ c5, yếu tố đã mở, cấp trong giới hạn, so_do_tu_phong,
## không hai phòng liền cùng khuôn, phòng 19 cấp 3 và phần lớn là c5_10; dùng đủ 10 sơ đồ.
func test_chuong_5_chuoi_rut_so_do(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(5)
	if ch.is_empty():
		t.check(false, "chưa có chương 5")
		return true
	var order: Array = ch["thu_tu_phong"]
	var caps: Array = ch["cap_toi_da_theo_phong"]
	var open: Dictionary = ch["yeu_to_tu_phong"]
	var from_room: Dictionary = ch.get("so_do_tu_phong", {})
	var bad := []
	var used := {}
	var r19 := 0
	for seed_v in range(1, 201):
		var st := RunState.new()
		st.chapter = 5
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
			if not id.begins_with("c5_"):
				bad.append("seed %d phòng %d: %s không phải sơ đồ c5" % [seed_v, r, id])
			if not RoomRunner.map_unlocked(rules, id, open, r):
				bad.append("seed %d phòng %d: %s có yếu tố chưa mở" % [seed_v, r, id])
			if int(caps[r - 1]) > 0 and int(m.get("cap", 1)) > int(caps[r - 1]):
				bad.append("seed %d phòng %d: %s cấp quá" % [seed_v, r, id])
			if int(from_room.get(id, 1)) > r:
				bad.append("seed %d phòng %d: %s trước phòng %d" % [seed_v, r, id, int(from_room.get(id, 1))])
			if r > 1 and str(m.get("khuon", "")) == prev_shape:
				bad.append("seed %d phòng %d: %s cùng khuôn phòng trước" % [seed_v, r, id])
			if r == 19:
				t.check(int(m.get("cap", 1)) == 3, "seed %d phòng 19 cấp 3 (%s)" % [seed_v, id])
				if id == "c5_10":
					r19 += 1
			prev_shape = str(m.get("khuon", ""))
			st.recent_maps.append(id)
	t.eq(bad.size(), 0, "chuỗi rút sơ đồ chương 5 đúng nhịp: %s" % str(bad.slice(0, 4)))
	t.eq(used.size(), 10, "200 lượt rút đủ 10 sơ đồ (%s)" % str(used.keys()))
	t.check(r19 >= 100, "phòng 19 phần lớn là c5_10 Lò Rèn Sắt: %d/200" % r19)
	return true


func test_chuong_5_be_quai(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(5)
	var r1 := Spawner.allowed_kinds(rules, ch, rules.room("c5_01"), 1)
	r1.sort()
	t.eq(r1, PackedStringArray(["bu_nhin_rom", "loc_lua"]), "phòng 1: Lốc Lửa + Bù Nhìn Rơm")
	t.check(Spawner.allowed_kinds(rules, ch, rules.room("c5_02"), 2).has("chau_chau_lua"), "Châu Chấu Lửa từ phòng 2")
	t.check(not Spawner.allowed_kinds(rules, ch, rules.room("c5_05"), 5).has("moi_dat"), "Mối Đất chưa có ở phòng 5 (cân bằng 04/11: từ phòng 6)")
	t.check(Spawner.allowed_kinds(rules, ch, rules.room("c5_05"), 6).has("moi_dat"), "Mối Đất từ phòng 6")
	t.check(not Spawner.allowed_kinds(rules, ch, rules.room("c5_05"), 3).has("qua_khoi"), "Quạ Khói chưa có ở phòng 3")
	t.check(Spawner.allowed_kinds(rules, ch, rules.room("c5_06"), 4).has("qua_khoi"), "Quạ Khói từ phòng 4")
	t.check(not Spawner.allowed_kinds(rules, ch, rules.room("c5_06"), 4).has("rom_chay"), "Rơm Cháy (quái phụ) không vào đợt")
	return true


## Vào chương 5 thật (World.start): phòng 1 = c5_01, quái hiện là quái chương 5, chạy 20 s không lỗi; tất định (hai lần cùng băm).
func test_chuong_5_vao_phong_1_tat_dinh(t: Object) -> bool:
	var hashes: Array = []
	for k in 2:
		var st := RunState.new()
		st.seed_value = 5051
		st.chapter = 5
		st.debug = {"bat_tu": true}
		var w := World.new()
		w.start(st.to_header(), _rules())
		t.eq(w.room.map_id, "c5_01", "phòng 1 chương 5 = c5_01")
		for i in 60 * 20:
			w.step(InputFrame.new())
		for e in w.enemies:
			if e.alive:
				t.check(BANG_C5.has(e.kind), "quái phòng 1 là quái chương 5 (%s)" % e.kind)
		hashes.append(w.state_hash())
	t.eq(hashes[0], hashes[1], "chương 5 tất định")
	return true


## Lượt bot chương 5 tới phòng 5 không lỗi, không kẹt.
func test_chuong_5_bot_qua_phong_dau(t: Object) -> bool:
	for seed_v: int in [1, 2]:
		var h := BotSim.make_header({"seed": seed_v, "chuong": 5, "bat_tu": true})
		var r := BotSim.run(h, "trung_binh", 60 * 60 * 8, "no", false, BotSim.DEFAULT_ROOM_CAP_S, null, 5)
		t.eq(str(r["ket_qua"]), "dung", "seed %d: tới phòng 5 (%s %s)" % [seed_v, str(r["ket_qua"]), str(r["loi"])])
	return true




## Từ cấm 1.2 (docs/11 §2 #15): nhóm chung khớp cả từ ở mọi chữ; nhóm chỉ chương 5 chỉ áp cho mục beta 1.2 / quái chương 5 / khóa ch5.*.
func test_tu_cam_1_2(t: Object) -> bool:
	var KD: GDScript = load("res://tools/kiem_du_lieu.gd")
	var cam: PackedStringArray = KD.get("CAM")
	var c5: PackedStringArray = KD.get("CAM_C5")
	for w: String in ["người Tàu", "giặc Tàu", "bọn Tàu", "quân Tàu", "Ba Tàu", "Khựa", "Chệt", "Chink", "Gióng chết", "Gióng tử trận",
			"Gióng ngã xuống", "Gióng dies", "Gióng died", "北賊", "北兵"]:
		t.check(cam.has(w), "CAM có '%s'" % w)
	for w: String in ["Tàu", "Trung Quốc", "Trung Hoa", "China", "Chinese", "Shang", "Yin", "phương Bắc", "North", "northern", "tàn sát",
			"chết như rạ"]:
		t.check(c5.has(w), "CAM_C5 có '%s'" % w)
	t.eq(str(KD.call("_banned_in", "Bọn giặc Tàu kéo tới", cam)), "giặc Tàu", "bắt 'giặc Tàu'")
	t.eq(str(KD.call("_banned_in", "khi Gióng chết", cam)), "Gióng chết", "bắt 'Gióng chết'")
	t.eq(str(KD.call("_banned_in", "Chinky", cam)), "", "'Chink' khớp cả từ (không bắt 'Chinky')")
	t.eq(str(KD.call("_banned_in", "trang ốc tiền: thương nhân Trung Hoa", cam)), "", "'Trung Hoa' ngoài chương 5 hợp lệ")
	t.eq(str(KD.call("_banned_in", "giặc phương Bắc", c5)), "phương Bắc", "chương 5: bắt 'phương Bắc'")
	t.eq(str(KD.call("_banned_in", "Yinx and Shanghai", c5)), "", "chương 5: khớp cả từ (Yinx, Shanghai không bắt)")
	t.eq(str(KD.call("_banned_in", "con tàu", c5)), "Tàu", "chương 5: 'Tàu' đứng một mình bị bắt")
	var ids: PackedStringArray = KD.call("_c5_ids", "res://assets/data")
	for id: String in ["loc_lua", "moi_dat", "chau_chau_chua", "yeu_khoi_binh"]:
		t.check(ids.has(id), "id chương 5: %s" % id)
	t.check(not ids.has("ran_suoi"), "Rắn Suối (chương 4) không thuộc chương 5")
	t.check(bool(KD.call("la_khoa_c5", "ch5.tre_nga", ids)), "ch5.* là khóa chương 5")
	t.check(bool(KD.call("la_khoa_c5", "quai.loc_lua.ten", ids)), "quai.loc_lua.ten là khóa chương 5")
	t.check(not bool(KD.call("la_khoa_c5", "quai.ran_suoi.ten", ids)), "quai.ran_suoi.ten không phải khóa chương 5")
	t.check(bool(KD.call("_la_muc_c5", {"beta": "1.2"})) and not bool(KD.call("_la_muc_c5", {"beta": "1.1"})), "mục beta 1.2 là chữ chương 5")
	var r: Dictionary = KD.call("kiem", {"release": false})
	t.eq(int(r["loi"]), 0, "kiem_du_lieu: 0 lỗi với dữ liệu hiện tại")
	return true
