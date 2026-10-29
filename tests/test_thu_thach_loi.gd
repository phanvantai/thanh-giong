extends RefCounted
## Test móc lõi của 8 luật thử thách ngày (`assets/data/thu_thach.json`, `ap_dung: loi`; 02 §9; story 007 W3): lõi đọc
## `cai_dat_luat.thu_thach.he_so` qua RunState.challenge_mod — mỗi luật một test, so với lượt cùng seed không có luật.

const CORE := "res://tests/test_core.gd"


## Tiêu đề lượt có thử thách: `luat` + `he_so` (+ `hanh`); cai_dat_luat giữ khóa mặc định của test_core.
static func header(luat: Array, he_so: Dictionary, extra_tt: Dictionary = {}, extra: Dictionary = {}) -> Dictionary:
	var T: GDScript = load(CORE)
	var tt := {"luat": luat, "he_so": he_so}
	tt.merge(extra_tt, true)
	var h: Dictionary = T.call("header", 5, extra)
	(h["cai_dat_luat"] as Dictionary)["thu_thach"] = tt
	return h


static func world_with(luat: Array, he_so: Dictionary, extra_tt: Dictionary = {}, extra: Dictionary = {}) -> World:
	var w := World.new()
	w.start(header(luat, he_so, extra_tt, extra))
	w.take_events()
	return w


static func plain(extra: Dictionary = {}) -> World:
	var T: GDScript = load(CORE)
	var w := World.new()
	w.start(T.call("header", 5, extra))
	w.take_events()
	return w


static func rule_he_so(id: String) -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/thu_thach.json"))
	for r: Dictionary in d["luat"]:
		if str(r["id"]) == id:
			return r.get("he_so", {})
	return {}


func test_data_moi_luat_loi_co_hieu_luc(t: Object) -> bool:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/thu_thach.json"))
	for r: Dictionary in d["luat"]:
		if str(r.get("ap_dung", "")) == "loi":
			t.check(bool(r.get("co_hieu_luc", false)), "luật %s có móc lõi → co_hieu_luc" % r["id"])
	return true


func test_khong_thu_thach_he_so_mac_dinh(t: Object) -> bool:
	var w := plain()
	t.eq(w.state.challenge_mod("toc_dan", 1.0), 1.0, "không thử thách: mặc định")
	t.eq(w.state.challenge_element(), "", "không lọc hành")
	return true


func test_dan_nhanh_toc_dan_bo_tran(t: Object) -> bool:
	var base := plain().enemy_bullet_speed(100.0)
	var w := world_with(["dan_nhanh"], rule_he_so("dan_nhanh"))
	t.near(w.enemy_bullet_speed(100.0), base * 1.3, 0.01, "đạn quái +30%% (%.1f → %.1f), bỏ trần 110" % [base, w.enemy_bullet_speed(100.0)])
	t.check(w.enemy_bullet_speed(100.0) > 110.0, "vượt trần tran_toc_dan.quai")
	return true


func test_bay_dong_ngan_sach_va_mau_quai(t: Object) -> bool:
	var a := plain({"go_loi": {"phong_dau": 3}})
	var b := world_with(["bay_dong"], rule_he_so("bay_dong"), {}, {"go_loi": {"phong_dau": 3}})
	var sa := 0
	var sb := 0
	for v in a.room.wave_budgets:
		sa += v
	for v in b.room.wave_budgets:
		sb += v
	t.check(sb >= roundi(float(sa) * 1.4) - 1 and sb > sa, "ngân sách phòng ×1,4 (%d → %d)" % [sa, sb])
	t.near(float(Spawner.difficulty_mults(b.rules, b.state)["hp"]), 0.7, 0.0001, "quái −30% máu")
	return true


func test_tinh_anh_nhan_doi(t: Object) -> bool:
	var a := plain({"go_loi": {"phong_dau": 6}})
	var b := world_with(["tinh_anh"], rule_he_so("tinh_anh"), {}, {"go_loi": {"phong_dau": 6}})
	var ra := Spawner.wave_elite_rate(a)
	t.check(ra > 0.0, "phòng 6 có Tinh Anh")
	t.near(Spawner.wave_elite_rate(b), minf(1.0, ra * 2.0), 0.0001, "tỉ lệ Tinh Anh ×2")
	return true


func test_mau_mong_mau_va_cong(t: Object) -> bool:
	var a := plain()
	var b := world_with(["mau_mong"], rule_he_so("mau_mong"))
	t.eq(b.player.hp_max, roundi(float(a.player.hp_max) * 0.7), "máu tối đa −30%")
	t.eq(b.player.hp, b.player.hp_max, "bắt đầu đầy máu")
	t.near(b.player.attack_value() / a.player.attack_value(), 1.3, 0.02, "công +30%")
	return true


func test_rong_gian_long_khi_nhan_doi(t: Object) -> bool:
	var a := plain()
	var b := world_with(["rong_gian"], rule_he_so("rong_gian"))
	a.player.add_long_khi(a, 10.0)
	b.player.add_long_khi(b, 10.0)
	t.near(b.player.long_khi, a.player.long_khi * 2.0, 0.001, "Long Khí nạp ×2")
	return true


func test_khong_hoi_chan_hoi_tu_ky_nang(t: Object) -> bool:
	var w := world_with(["khong_hoi"], rule_he_so("khong_hoi"))
	w.player.hp = 40
	w.heal_from_skill(20)
	t.eq(w.player.hp, 40, "kỹ năng không hồi")
	w.heal_player(20)
	t.eq(w.player.hp, 60, "nguồn khác (Miếu, Chợ, thẻ hồi) vẫn hồi")
	var p := plain()
	p.player.hp = 40
	p.heal_from_skill(20)
	t.eq(p.player.hp, 60, "không thử thách: kỹ năng hồi bình thường")
	return true


func test_mot_hanh_chi_mot_hanh_va_trung_tinh(t: Object) -> bool:
	var w := world_with(["mot_hanh"], {}, {"hanh": "kim"})
	t.eq(w.state.challenge_element(), "kim", "hành của ngày")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seen_kim := false
	for i in 200:
		for id in Skills.draw_offer(w.rules, {}, w.rules.skill_order, rng, 3, {"hanh": "kim"}):
			if id == Skills.HEAL_CARD:
				continue
			var h := str((w.rules.skills[id] as Dictionary).get("hanh", ""))
			t.check(h == "kim" or h == "trung_tinh", "thẻ %s (%s) thuộc Kim / trung tính" % [id, h])
			seen_kim = seen_kim or h == "kim"
	t.check(seen_kim, "có ra thẻ Kim")
	var full := {}
	for id in w.rules.skill_order:
		var row: Dictionary = w.rules.skills[id]
		if str(row.get("hanh", "")) in ["kim", "trung_tinh"]:
			full[id] = int(row.get("chong_toi_da", 1))
	var pad := Skills.draw_offer(w.rules, full, w.rules.skill_order, rng, 3, {"hanh": "kim"})
	t.eq(pad, PackedStringArray([Skills.HEAL_CARD, Skills.HEAL_CARD, Skills.HEAL_CARD]), "hết thẻ Kim / trung tính → bù thẻ Hồi 15% máu")
	return true


func test_no_chet_quai_chet_ban_vong(t: Object) -> bool:
	for on: bool in [false, true]:
		var w := world_with(["no_chet"], rule_he_so("no_chet")) if on else plain()
		w.enemies.clear()
		w.enemy_bullets.clear()
		var e := Spawner.make_enemy(w, "tom_binh", Vector2(128, 120), false)
		e.spawn_steps = 0
		w.enemies.append(e)
		w.kill_enemy(e)
		t.eq(w.enemy_bullets.count, 4 if on else 0, "quái chết: %s" % ("4 viên chậm" if on else "không đạn"))
		if on and w.enemy_bullets.count > 0:
			t.near(w.enemy_bullets.vel[0].length(), 60.0, 0.01, "60 px/s")
	return true
