extends RefCounted
## Test chương 4 "Phong Châu" — bản mở rộng 1.1 "Bọc trăm trứng" (docs/10 §4 #1, #5–#8, #14, §6): hàng chuong.json chương 4, 10 sơ đồ
## c4_01–c4_10 dùng lại NGUYÊN bố cục + nền nướng c3 (bỏ c3_06, c3_08), c4_phu = bố cục + nền hồ c1_phu, c4_tru Bến Nước mới; nền c4 trỏ
## tệp ảnh ../c3_xx/ (không chép ảnh, §4 #14); 5 quái nước + Đỉa Con (§6) chỉ dùng AI có sẵn; Rắn Suối chỉ gây chạm khi đang lao
## (`huc.chi_cham_khi_huc`); vật thể chương 4 = luật chương 3 (vat_the.json › theo_chuong.4); nhịp rút sơ đồ; lượt bot tới phòng 5.
## Số lấy từ dữ liệu; bảng §6 chép ở đây chỉ để đối chiếu.

const BT := preload("res://tests/test_ai_ban_thang.gd")
const QA := preload("res://tests/test_ai_quai.gd")

## docs/10 §4 #14: sơ đồ c4 → sơ đồ c3 gốc (bố cục + nền).
const NGUON: Dictionary = {"c4_01": "c3_01", "c4_02": "c3_02", "c4_03": "c3_03", "c4_04": "c3_04", "c4_05": "c3_05", "c4_06": "c3_07",
	"c4_07": "c3_09", "c4_08": "c3_10", "c4_09": "c3_11", "c4_10": "c3_12", "c4_phu": "c1_phu"}
## docs/10 §6: id → [máu, chạm, đạn (null), tốc, giá (null = quái phụ), kiểu AI, bay].
## Máu / chạm / đạn sau cân bằng bot 04/11/2026 (bao-cao/2026-11-04-can-bang-c4-1.1.md; docs/10 §6 là số khởi điểm
## 60/16, 70/12, 14/6, 100/12/16, 65/10/15, 16/10).
const BANG_C4: Dictionary = {
	"ran_suoi": [72, 20, null, 30, 2, "huc", false],
	"dia_trau": [84, 13, null, 22, 2, "tach", false],
	"dia_con": [17, 7, null, 45, null, "lao", false],
	"cua_suoi": [140, 15, 22, 26, 3, "khien", false],
	"ca_tre_gai": [85, 12, 20, 20, 2, ["lao", "ban_toa"], false],
	"chuon_chuon_ot": [19, 12, null, 70, 2, "bay", true],
}


func _rules() -> RulesData:
	return RulesData.get_default()


func _ps(id: String) -> Dictionary:
	return (_rules().enemies.get(id, {}) as Dictionary).get("tham_so_ai", {})


# ---------------------------------------------------------------- dữ liệu chương

func test_chuong_4_du_lieu(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(4)
	t.check(not ch.is_empty(), "chuong.json có chương 4")
	if ch.is_empty():
		return true
	var c3 := rules.chapter(3)
	t.eq(ch["thu_tu_phong"], c3["thu_tu_phong"], "thứ tự 20 phòng như mọi chương")
	t.eq(ch["so_dot"], c3["so_dot"], "số đợt như chương 3")
	t.eq(str(ch["so_do_phong_1"]), "c4_01", "phòng 1 = c4_01")
	t.eq((ch["so_do_chien_dau"] as Array).size(), 10, "10 sơ đồ chiến đấu (§4 #14)")
	t.eq(str(ch["so_do_phu"]), "c4_phu", "trùm phụ c4_phu")
	t.eq(str(ch["so_do_trum"]), "c4_tru", "trùm c4_tru")
	t.eq(str(ch["trum_phu"]), "ngac_ngu", "trùm phụ Ngạc Ngư (§4 #5)")
	t.eq(str(ch["trum"]), "giao_long", "trùm Giao Long (§4 #6)")
	var q := PackedStringArray(ch["quai"])
	q.sort()
	t.eq(q, PackedStringArray(["ca_tre_gai", "chuon_chuon_ot", "cua_suoi", "dia_trau", "ran_suoi"]), "5 quái nước (§6)")
	t.eq(int(ch["tran_dan"]), 60, "trần đạn 60 (§6)")
	t.near(float(ch["he_so_so"]), 2.2, 0.0001, "hệ số vỏ sò 2,2 (§6)")
	t.check(ch.get("ac_mong") is Dictionary, "có khối ac_mong")
	t.check(ch.get("nhuom") is Dictionary and Color.html_is_valid(str((ch["nhuom"] as Dictionary).get("nhan", ""))), "có bảng nhuộm c4 (nhuom.nhan)")
	t.eq(str(ch["bang_mau"]), "c4", "bảng màu c4")
	for id: Variant in ch["quai_tu_phong"]:
		t.check(q.has(str(id)), "quai_tu_phong: %s là quái chương 4" % str(id))
	for id: Variant in ch["so_do_tu_phong"]:
		t.check((ch["so_do_chien_dau"] as Array).has(str(id)), "so_do_tu_phong: %s là sơ đồ chiến đấu c4" % str(id))
	# Chương 1–3 giữ nguyên (§10 #1–2): chương 4 chỉ THÊM.
	t.eq(str(rules.chapter(3).get("trum", "")), "moc_tinh", "chương 3 không đổi")
	t.eq((rules.chapter(3)["so_do_chien_dau"] as Array).size(), 12, "chương 3 vẫn 12 sơ đồ")
	return true


## Sơ đồ c4 = bố cục c3 / c1_phu nguyên lưới (cấp, khuôn, yếu tố, sàn), chương 4; mọi sơ đồ nạp được và dựng được lưới không lỗi.
func test_so_do_c4_dung_lai_bo_cuc(t: Object) -> bool:
	var rules := _rules()
	for id: String in NGUON:
		t.check(rules.has_room(id), "có sơ đồ %s" % id)
		if not rules.has_room(id):
			continue
		var m := rules.room(id)
		var src := rules.room(str(NGUON[id]))
		t.eq(int(m.get("chuong", 0)), 4, "%s: chương 4" % id)
		t.eq(m.get("luoi"), src.get("luoi"), "%s: lưới = %s" % [id, NGUON[id]])
		for k: String in ["cap", "khuon", "yeu_to", "san", "loai"]:
			t.eq(m.get(k), src.get(k), "%s: %s = %s" % [id, k, NGUON[id]])
		t.eq(str(m.get("nen_tu", "")), str(NGUON[id]), "%s: ghi rõ nền dùng lại" % id)
		var g := Grid.from_rows(m.get("luoi", []))
		t.eq(g.errors.size(), 0, "%s: lưới không lỗi" % id)
	t.eq(rules.room("c4_phu").get("duong_boi"), rules.room("c1_phu").get("duong_boi"), "c4_phu: đường bơi = c1_phu")
	var tru := rules.room("c4_tru")
	var g2 := Grid.from_rows(tru.get("luoi", []))
	t.eq(g2.errors.size(), 0, "c4_tru: lưới không lỗi")
	t.eq(g2.drum_cells.size(), 3, "c4_tru: 3 chum mực `T` (§5)")
	for c in g2.drum_cells:
		t.check(c.y >= 13, "chum %s ở nửa dưới (bờ)" % str(c))
	var deep_low := -1
	for y in Grid.H:
		for x in Grid.W:
			if g2.tile(Vector2i(x, y)) == Grid.DEEP:
				deep_low = maxi(deep_low, y)
	t.check(deep_low >= 0 and deep_low < 13, "khe nước ở nửa trên (hàng thấp nhất %d)" % deep_low)
	for p: Variant in tru.get("duong_boi", []):
		var c := Grid.cell_of(Vector2(float(p[0]), float(p[1])))
		t.eq(g2.tile(c), Grid.DEEP, "duong_boi c4_tru: điểm %s trên ô `~`" % str(p))
	t.check(g2.boss_points.size() == 1, "c4_tru có 1 điểm B")
	return true


## Nền c4 (§4 #14): `nen_phong/c4_xx/phong.json` trỏ tệp ảnh của sơ đồ gốc (../c3_xx/…), không có ảnh chép; lưới nướng khớp lưới sơ đồ
## (WorldView.baked_matches_grid); đường dẫn có ".." nạp được (ResourceLoader rút gọn đường dẫn).
func test_nen_c4_tham_chieu_nen_cu(t: Object) -> bool:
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

func test_quai_chuong_4_dung_bang(t: Object) -> bool:
	var rules := _rules()
	for id: String in BANG_C4:
		var row: Dictionary = rules.enemies.get(id, {})
		t.check(not row.is_empty(), "quai.json có %s" % id)
		if row.is_empty():
			continue
		var want: Array = BANG_C4[id]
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
		t.eq(int(row["chuong"]), 4, "%s chương 4" % id)
		t.eq(str(row.get("nhan", "")), "sang_tao", "%s nhãn sang_tao (§4 #8)" % id)
		var kinds: Array = row["ai"] if row["ai"] is Array else [row["ai"]]
		for k: Variant in kinds:
			t.check(EnemyAI.has_kind(str(k)), "%s: AI có sẵn %s (§4 #8)" % [id, str(k)])
	t.eq(str(_ps("dia_trau")["con"]), "dia_con", "Đỉa Trâu đứt thành Đỉa Con")
	t.eq(int(_ps("dia_trau")["so_con"]), 2, "đứt làm 2")
	t.eq(str(_ps("chuon_chuon_ot")["kieu_bay"]), "vong_quanh", "Chuồn Chuồn Ớt lượn vòng")
	t.near(float(_ps("chuon_chuon_ot")["ban_kinh_vong"]), 60.0, 0.001, "vòng 60 px")
	t.near(float(_ps("chuon_chuon_ot")["rung"]), 0.45, 0.001, "nháy báo 0,45 s")
	t.near(float(_ps("chuon_chuon_ot")["toc_lao"]), 130.0, 0.001, "lao 130 px/s")
	t.eq(str(rules.enemies["chuon_chuon_ot"].get("bay_dan")), str([3.0, 3.0]), "bầy 3")
	t.check(bool(rules.enemies["chuon_chuon_ot"].get("ngoai_tran", false)), "không tính vào trần quái sống")
	t.near(float(_ps("ran_suoi")["toc_huc"]), 170.0, 0.001, "Rắn Suối lao 170 px/s")
	t.near(float(_ps("ran_suoi")["dai_huc"]), 120.0, 0.001, "lao dài 120 px")
	t.near(float(_ps("ran_suoi")["bao_truoc"]), 0.6, 0.001, "vạch 0,6 s")
	t.check(bool(_ps("ran_suoi")["chi_cham_khi_huc"]), "Rắn Suối chỉ chạm khi lao")
	t.near(float(_ps("cua_suoi")["he_so_vo"]), 0.6, 0.001, "vỏ Cua Suối ×0,6")
	t.eq(int(_ps("cua_suoi")["so_vien"]), 3, "Cua Suối quạt 3 viên mỗi bên")
	t.near(float(_ps("cua_suoi")["toc_dan"]), 90.0, 0.001, "90 px/s")
	t.eq(int(_ps("ca_tre_gai")["so_vien"]), 8, "Cá Trê Gai 8 gai")
	t.near(float(_ps("ca_tre_gai")["chu_ky"]), 3.5, 0.001, "mỗi 3,5 s")
	t.near(float(_ps("ca_tre_gai")["toc_dan"]), 85.0, 0.001, "85 px/s")
	return true


## Luật đọc được: đòn > 15 báo ≥ 0,6 s (yêu cầu 1.1); chạm > 15 chỉ trong đòn đã báo; đạn ≤ 110 px/s.
func test_luat_doc_duoc_quai_chuong_4(t: Object) -> bool:
	for id: String in BANG_C4:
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


## Rắn Suối: ngoài lúc lao thân không chạm (đứng sát người chơi không mất máu); cú lao có vạch thì trúng 16.
func test_ran_suoi_chi_cham_khi_lao(t: Object) -> bool:
	var w := QA.vulnerable(21)
	w.player.pos = Vector2(136, 300)
	var e := QA.spawn(w, "ran_suoi", Vector2(136, 304))
	var ai := QA.ai_of(e, ChargeAI) as ChargeAI
	ai.timer = 100000
	var hp0 := w.player.hp
	var evs := BT.run(w, 40)
	t.check(not e.contact_enabled, "ngoài lúc lao: tắt chạm")
	t.eq(BT.of_type(evs, Events.PLAYER_HIT).size(), 0, "nằm chồng lên người chơi 40 bước không gây chạm")
	t.eq(w.player.hp, hp0, "không mất máu")
	var w2 := QA.vulnerable(22)
	w2.player.pos = Vector2(136, 300)
	var e2 := QA.spawn(w2, "ran_suoi", Vector2(136, 200))
	(QA.ai_of(e2, ChargeAI) as ChargeAI).timer = 0
	var hp1 := w2.player.hp
	var evs2 := BT.run(w2, 80)
	var hits := BT.of_type(evs2, Events.PLAYER_HIT)
	t.eq(hits.size(), 1, "đứng trên vạch thì bị lao trúng")
	if hits.size() == 1:
		t.eq(str(hits[0]["source"]), "cham:ran_suoi", "nguồn chạm Rắn Suối")
		t.eq(hp1 - w2.player.hp, 20, "chạm 20 (phòng 1, sau cân bằng)")
	# Cá Kiếm (mặc định) vẫn chạm như cũ ngoài lúc húc.
	var w3 := QA.vulnerable(23)
	var e3 := QA.spawn(w3, "ca_kiem", Vector2(136, 300))
	BT.run(w3, 5)
	t.check(e3.contact_enabled, "Cá Kiếm: chi_cham_khi_huc mặc định tắt → giữ chạm thân như cũ")
	return true


func test_dia_trau_dut_lam_hai(t: Object) -> bool:
	var w := QA.vulnerable(31)
	w.player.pos = Vector2(136, 340)
	var e := QA.spawn(w, "dia_trau", Vector2(136, 200))
	e.hp_max = 70
	e.hp = 70
	w.damage_enemy(e, 9999.0, false, "dan", e.pos)
	var kids := 0
	for x in w.enemies:
		if x.alive and x.kind == "dia_con":
			kids += 1
			t.check(x.minion, "Đỉa Con là quái phụ")
	t.eq(kids, 2, "Đỉa Trâu chết đứt làm 2 Đỉa Con")
	return true


# ---------------------------------------------------------------- vật thể + nhịp

func test_vat_the_chuong_4_bang_chuong_3(t: Object) -> bool:
	var by: Dictionary = _rules().props.get("theo_chuong", {})
	t.check(by.has("4"), "vat_the.json có theo_chuong.4")
	t.eq(by.get("4"), by.get("3"), "chương 4 dùng luật vật chương 3 (sơ đồ dùng lại bố cục c3)")
	return true


## Chuỗi rút sơ đồ thật (RoomRunner.pick_map) phòng 1–19, 200 seed: chỉ sơ đồ c4, yếu tố đã mở, cấp trong giới hạn, so_do_tu_phong,
## không hai phòng liền cùng khuôn, phòng 19 cấp 3 và phần lớn là c4_08; dùng đủ 10 sơ đồ.
func test_chuong_4_chuoi_rut_so_do(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(4)
	if ch.is_empty():
		t.check(false, "chưa có chương 4")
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
		st.chapter = 4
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
			if not id.begins_with("c4_"):
				bad.append("seed %d phòng %d: %s không phải sơ đồ c4" % [seed_v, r, id])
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
				if id == "c4_08":
					r19 += 1
			prev_shape = str(m.get("khuon", ""))
			st.recent_maps.append(id)
	t.eq(bad.size(), 0, "chuỗi rút sơ đồ chương 4 đúng nhịp: %s" % str(bad.slice(0, 4)))
	t.eq(used.size(), 10, "200 lượt rút đủ 10 sơ đồ (%s)" % str(used.keys()))
	t.check(r19 >= 100, "phòng 19 phần lớn là c4_08 Vòng Đa Làng: %d/200" % r19)
	return true


func test_chuong_4_be_quai(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(4)
	var r1 := Spawner.allowed_kinds(rules, ch, rules.room("c4_01"), 1)
	r1.sort()
	t.eq(r1, PackedStringArray(["dia_trau", "ran_suoi"]), "phòng 1: Rắn Suối + Đỉa Trâu")
	t.check(Spawner.allowed_kinds(rules, ch, rules.room("c4_02"), 2).has("chuon_chuon_ot"), "Chuồn Chuồn Ớt từ phòng 2")
	t.check(Spawner.allowed_kinds(rules, ch, rules.room("c4_03"), 3).has("ca_tre_gai"), "Cá Trê Gai từ phòng 3")
	t.check(not Spawner.allowed_kinds(rules, ch, rules.room("c4_03"), 3).has("cua_suoi"), "Cua Suối chưa có ở phòng 3")
	t.check(Spawner.allowed_kinds(rules, ch, rules.room("c4_04"), 4).has("cua_suoi"), "Cua Suối từ phòng 4")
	t.check(not Spawner.allowed_kinds(rules, ch, rules.room("c4_04"), 4).has("dia_con"), "Đỉa Con (quái phụ) không vào đợt")
	return true


## Vào chương 4 thật (World.start): phòng 1 = c4_01, quái hiện là quái chương 4, chạy 20 s không lỗi; tất định (hai lần cùng băm).
func test_chuong_4_vao_phong_1_tat_dinh(t: Object) -> bool:
	var hashes: Array = []
	for k in 2:
		var st := RunState.new()
		st.seed_value = 4041
		st.chapter = 4
		st.debug = {"bat_tu": true}
		var w := World.new()
		w.start(st.to_header(), _rules())
		t.eq(w.room.map_id, "c4_01", "phòng 1 chương 4 = c4_01")
		for i in 60 * 20:
			w.step(InputFrame.new())
		for e in w.enemies:
			if e.alive:
				t.check(BANG_C4.has(e.kind), "quái phòng 1 là quái chương 4 (%s)" % e.kind)
		hashes.append(w.state_hash())
	t.eq(hashes[0], hashes[1], "chương 4 tất định")
	return true


## Lượt bot chương 4 tới phòng 5 không lỗi, không kẹt.
func test_chuong_4_bot_qua_phong_dau(t: Object) -> bool:
	for seed_v: int in [1, 2]:
		var h := BotSim.make_header({"seed": seed_v, "chuong": 4, "bat_tu": true})
		var r := BotSim.run(h, "trung_binh", 60 * 60 * 8, "no", false, BotSim.DEFAULT_ROOM_CAP_S, null, 5)
		t.eq(str(r["ket_qua"]), "dung", "seed %d: tới phòng 5 (%s %s)" % [seed_v, str(r["ket_qua"]), str(r["loi"])])
	return true


## Từ cấm 1.1 (docs/10 §4 #12): 山蠻, "man di", "mọi rợ", "người man" bị bắt (không phân biệt hoa thường); "mọi" / "man" đứng một mình
## và "người mang" không bị bắt nhầm. Dữ liệu + chuoi.csv hiện tại sạch.
func test_tu_cam_1_1(t: Object) -> bool:
	var KD: GDScript = load("res://tools/kiem_du_lieu.gd")
	var cam: PackedStringArray = KD.get("CAM")
	for w: String in ["山蠻", "man di", "mọi rợ", "người man"]:
		t.check(cam.has(w), "CAM có '%s'" % w)
	t.eq(str(KD.call("_banned_in", "giao long và 山蠻", cam)), "山蠻", "bắt 山蠻")
	t.eq(str(KD.call("_banned_in", "Bọn Man Di ở đâu", cam)), "man di", "bắt 'Man Di' (hoa thường)")
	t.eq(str(KD.call("_banned_in", "lũ mọi rợ", cam)), "mọi rợ", "bắt 'mọi rợ'")
	t.eq(str(KD.call("_banned_in", "người man, ", cam)), "người man", "bắt 'người man,'")
	t.eq(str(KD.call("_banned_in", "mọi nơi đều yên", cam)), "", "'mọi' đứng một mình không cấm")
	t.eq(str(KD.call("_banned_in", "a man and a dragon", cam)), "", "'man' tiếng Anh không cấm")
	t.eq(str(KD.call("_banned_in", "người mang Hình Rồng", cam)), "", "'người mang' không bắt nhầm")
	var r: Dictionary = KD.call("kiem", {"release": false})
	t.eq(int(r["loi"]), 0, "kiem_du_lieu: 0 lỗi với dữ liệu hiện tại")
	return true
