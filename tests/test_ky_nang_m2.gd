extends RefCounted
## Test kỹ năng M2 (luồng C): 10 kỹ năng Mộc/Thổ, 5 Song Kỹ, 3 Thần khí mới, Nỏ Đồng, phần chiến đấu của Mặt Trống
## (docs/02 §6, §7.2, §7.4, §7.5, §11; 04 §3). Hiệu ứng ở src/core/skill_effects.gd; tiện ích dùng chung ở test_ky_nang.gd.

const K := preload("res://tests/test_ky_nang.gd")
const SE := preload("res://src/core/skill_effects.gd")
const CORE := "res://tests/test_core.gd"

## Số chốt docs/02 (M2) — GHI CỨNG; đổi tài liệu thì sửa cùng lúc data và hằng ở đây. Hàng: [bậc, chồng tối đa, {khóa: số 02}].
const CHOT_02_M2 := {
	"moc_hoi_xuan": ["thuong", 3, {"hoi": 0.06}],
	"moc_mau_cay": ["thuong", 3, {"mau_toi_da": 0.2}],
	"moc_gai_doc": ["thuong", 2, {"he_so": [0.25, 0.35], "giay": 3}],
	"moc_hut_nhua": ["quy", 2, {"hoi": [0.015, 0.025], "tran_phong": 0.15}],
	"moc_re_troi": ["quy", 1, {"ti_le": 0.1, "giay": 1.0, "giay_trum": 0.3}],
	"tho_khien_dat": ["thuong", 2, {"hoi": [12, 8]}],
	"tho_da_dong": ["thuong", 3, {"giam": 0.1}],
	"tho_nui_vung": ["thuong", 1, {"mau": 40}],
	"tho_rua_vang": ["quy", 2, {"ban_kinh": 18, "chu_ky": 2.0, "co": 8}],
	"tho_rung_dat": ["quy", 1, {"dung_yen": 1.5, "ban_kinh": 40, "he_so": 1.0, "choang": 0.4, "noi_nghi": 4}],
}
const CHOT_02_SONG_KY := {
	"sk_kim_thuy": {"nhip": 4.0, "so_mui": 6, "he_so": 0.5, "cham": 0.3, "cham_giay": 1.0},
	"sk_thuy_moc": {"troi_giay": 0.5, "noi_nghi": 2.5, "them_st": 0.25},
	"sk_moc_hoa": {"chay_he_so": 0.1, "doc_he_so": 0.1, "nhan_dot": 2.0, "lay_ban_kinh": 32},
	"sk_hoa_tho": {"nhip": 4.0, "ban_kinh": 24, "giay": 3.0, "he_so": 0.5, "nhip_st": 0.5},
	"sk_tho_kim": {"so_manh": 8, "he_so": 1.0, "giam": 0.1},
}
const CHOT_02_THAN_KHI_M2 := {
	"tk_chieng_dong": {"choang_vao_phong": 1.5, "trum_cham": 0.25, "trum_cham_giay": 1.5, "nhip": 10.0, "cham": 0.3, "cham_giay": 2.0},
	"tk_long_chim_lac": {"toc_chay": 0.15, "nhanh": 0.5},
	"tk_ngoc_bien": {"hoi": 0.08, "vo_so": 0.2},
}
## 02 §6 Nỏ Đồng: ×0,7 sát thương, ×1,5 tốc đánh, 280 px/s; cấp 3 +5% chí mạng; cấp 5 mỗi đòn chính thứ 3 bắn 2 tên song song.
const CHOT_02_NO_DONG := {"he_so_st": 0.7, "he_so_toc": 1.5, "dan.toc": 280, "dan.xuyen": 0, "cap3.chi_mang": 0.05, "cap5.moi": 3,
	"cap5.tia_song_song": 2}


static func _tw(id: String, key: String) -> float:
	return float(((RulesData.get_default().twins[id] as Dictionary)["tham_so"] as Dictionary)[key])


static func _ho_so(mat_trong: Dictionary = {}, vu_khi: Dictionary = {"lao_dong": 1}) -> Dictionary:
	return {"ho_so": {"mat_trong": mat_trong, "vu_khi": vu_khi, "ky_nang_mo": []}}


func test_so_chot_02_m2(t: Object) -> bool:
	var rules := RulesData.get_default()
	for id: String in CHOT_02_M2:
		var want: Array = CHOT_02_M2[id]
		var row: Dictionary = rules.skills.get(id, {})
		t.check(not row.is_empty(), "có kỹ năng " + id)
		if row.is_empty():
			continue
		t.eq(str(row.get("bac", "")), str(want[0]), "%s: bậc" % id)
		t.eq(int(row.get("chong_toi_da", 0)), int(want[1]), "%s: chồng tối đa" % id)
		for k: String in want[2]:
			K._khop(t, (row["tham_so"] as Dictionary).get(k), want[2][k], "%s.%s (02 §7.2)" % [id, k])
	for id: String in CHOT_02_SONG_KY:
		var row: Dictionary = rules.twins.get(id, {})
		t.check(not row.is_empty(), "có Song Kỹ " + id)
		for k: String in CHOT_02_SONG_KY[id]:
			K._khop(t, (row.get("tham_so", {}) as Dictionary).get(k), CHOT_02_SONG_KY[id][k], "%s.%s (02 §7.4)" % [id, k])
	for id: String in CHOT_02_THAN_KHI_M2:
		var row: Dictionary = rules.relics.get(id, {})
		t.check(not row.is_empty(), "có Thần khí " + id)
		for k: String in CHOT_02_THAN_KHI_M2[id]:
			K._khop(t, (row.get("tham_so", {}) as Dictionary).get(k), CHOT_02_THAN_KHI_M2[id][k], "%s.%s (02 §7.5)" % [id, k])
	var no: Dictionary = rules.weapons.get("no_dong", {})
	for k: String in CHOT_02_NO_DONG:
		K._khop(t, K._lay(no, k), CHOT_02_NO_DONG[k], "no_dong.%s (02 §6)" % k)
	K._khop(t, no.get("gia_nang"), (rules.weapons.get("lao_dong", {}) as Dictionary).get("gia_nang"), "Nỏ: giá nâng như Lao (04 §4)")
	return true


# ---------------------------------------------------------------- Mộc

func test_hoi_xuan(t: Object) -> bool:
	for n: int in [1, 3]:
		var ids: Array = []
		for i in n:
			ids.append("moc_hoi_xuan")
		var w := K.arena(ids)
		w.player.hp = 20
		w.skill_effects.call("on_room_clear", w)
		t.eq(w.player.hp, 20 + roundi(80.0 * 0.06 * n), "Hồi Xuân ×%d: sạch phòng hồi %d%%" % [n, 6 * n])
	return true


func test_mau_cay_va_nui_vung(t: Object) -> bool:
	var w := K.arena(["moc_mau_cay"])
	t.eq(w.player.hp_max, 96, "Máu Cây: +20% máu gốc (80 × 20% = 16)")
	t.eq(w.player.hp, 96, "hồi đúng lượng đó")
	w = K.arena(["moc_mau_cay", "moc_mau_cay", "tho_nui_vung"])
	t.eq(w.player.hp_max, 80 + 16 + 16 + 40, "Máu Cây ×2 + Núi Vững: +32 +40")
	# Máu gốc + Mặt Trống (Thân Rồng cấp 2 = +15, 28/10 lượt 2): +20% × 95 = 19.
	w = K.arena([], [], 1, _ho_so({"mt_mau": 2}))
	var before := w.player.hp_max
	w.skills.add("moc_mau_cay")
	w.skill_effects.call("on_pick", w, "moc_mau_cay")
	t.eq(w.player.hp_max - before, 19, "Máu Cây tính trên máu gốc + Mặt Trống (95 × 20%)")
	# Tải lại đầu phòng: không cộng lần nữa.
	w = K.arena(["moc_mau_cay"])
	w.state.room_index = 2
	w._enter_room(w.step_index)
	var w2 := World.new()
	w2.restore(str_to_var(var_to_str(w.room_snapshot)))
	t.eq(w2.player.hp_max, 96, "tải lại: máu tối đa 96")
	return true


func test_gai_doc(t: Object) -> bool:
	var w := K.arena(["moc_gai_doc"])
	var e := K.dummy(w, w.player.pos + Vector2(0, -40))
	K.volley(w)
	K.steps_n(w, 15, InputFrame.new(Vector2(1, 0)))
	t.near(e.poison_coef, 0.25, 0.0001, "Gai Độc ×1: Độc 25% ATK/s (20/10: từ 20%)")
	t.check(e.poison_steps > 150, "Độc 3 s")
	var hp0 := e.hp
	var ev := K.steps_n(w, 61, InputFrame.new(Vector2(1, 0)))
	t.eq(K.count_type(ev, Events.ENEMY_HIT, "doc"), 1, "Độc mỗi 1 s")
	t.near(hp0 - e.hp, float(roundi(0.25 * 10.0)), 0.01, "25% × ATK 10 = 2,5 → làm tròn")
	w = K.arena(["moc_gai_doc", "moc_gai_doc"])
	e = K.dummy(w, w.player.pos + Vector2(0, -40))
	K.volley(w)
	K.steps_n(w, 15, InputFrame.new(Vector2(1, 0)))
	t.near(e.poison_coef, 0.35, 0.0001, "Gai Độc ×2: 35%")
	return true


func test_hut_nhua(t: Object) -> bool:
	var w := K.arena(["moc_hut_nhua"])
	w.player.hp = 50
	var e := K.dummy(w, Vector2(128, 150), 1.0)
	w.kill_enemy(e)
	t.eq(w.player.hp, 50 + 1, "Hút Nhựa ×1: hạ quái hồi 1,5% của 80 = 1,2 → 1")
	for i in 20:
		w.kill_enemy(K.dummy(w, Vector2(128, 150), 1.0))
	t.eq(w.player.hp, 50 + 12, "mỗi phòng tối đa 15% (của 80 = 12)")
	w.skill_effects.call("on_room_start", w)
	w.kill_enemy(K.dummy(w, Vector2(128, 150), 1.0))
	t.eq(w.player.hp, 62 + 1, "phòng mới: trần đặt lại")
	var b := K.dummy(w, Vector2(128, 150), 1.0)
	b.boss = true
	var hp1 := w.player.hp
	w.kill_enemy(b)
	t.eq(w.player.hp, hp1, "không tính trùm")
	w = K.arena(["moc_hut_nhua", "moc_hut_nhua"])
	w.player.hp = 50
	w.kill_enemy(K.dummy(w, Vector2(128, 150), 1.0))
	t.eq(w.player.hp, 50 + 2, "Hút Nhựa ×2: 2,5% của 80 = 2")
	return true


func test_re_troi(t: Object) -> bool:
	var w := K.arena(["moc_re_troi"])
	var roots := 0
	var trials := 2000
	for i in trials:
		var e := K.dummy(w, Vector2(128, 150))
		var h := Damage.Hit.new()
		h.source = "dan"
		h.amount = 1
		w.skill_effects.call("on_hit", w, h, e)
		if e.root_steps > 0:
			roots += 1
			if roots == 1:
				t.eq(e.root_steps, World.steps(1.0), "Trói 1,0 s")
		w.enemies.clear()
	t.near(float(roots) / float(trials), 0.1, 0.02, "Rễ Trói: 10%% (đo %.1f%%)" % (100.0 * roots / trials))
	# Trùm: 0,3 s.
	var boss := K.dummy(w, Vector2(128, 150))
	boss.boss = true
	for i in 200:
		boss.root_cd_steps = 0
		var h := Damage.Hit.new()
		h.source = "dan"
		w.skill_effects.call("on_hit", w, h, boss)
		if boss.root_steps > 0:
			break
	t.eq(boss.root_steps, World.steps(0.3), "trùm bị Trói tối đa 0,3 s")
	return true


# ---------------------------------------------------------------- Thổ

func test_khien_dat(t: Object) -> bool:
	var w := K.arena(["tho_khien_dat"])
	t.check(not w.damage_player(10.0, "dan", w.player.pos), "khiên chặn trọn đòn đầu")
	t.eq(w.player.hp, 80, "không mất máu (đầy 80)")
	w.player.invuln_steps = 0
	t.check(w.damage_player(10.0, "dan", w.player.pos), "khiên đã vỡ: đòn sau trúng")
	K.dummy(w, Vector2(128, 60))   # còn quái → khiên hồi theo giờ
	w.player.stats["stand_steps"] = 1 << 30
	K.steps_n(w, World.steps(12.0))
	w.player.invuln_steps = 0
	var hp := w.player.hp
	w.damage_player(10.0, "dan", w.player.pos)
	t.eq(w.player.hp, hp, "khiên hồi sau 12 s")
	w = K.arena(["tho_khien_dat", "tho_khien_dat"])
	K.dummy(w, Vector2(128, 60))
	w.player.stats["stand_steps"] = 1 << 30
	w.damage_player(10.0, "dan", w.player.pos)
	K.steps_n(w, World.steps(8.0))
	w.player.invuln_steps = 0
	t.check(not w.damage_player(10.0, "dan", w.player.pos), "Khiên Đất ×2: hồi sau 8 s")
	return true


func test_da_dong(t: Object) -> bool:
	var w := K.arena(["tho_da_dong", "tho_da_dong", "tho_da_dong"])
	t.near(float(w.player.stats["reduce_pct"]), 0.3, 0.0001, "Da Đồng ×3: giảm 30% (20/10: 10% mỗi lần, từ 8%)")
	w.damage_player(50.0, "dan", w.player.pos)
	t.eq(w.player.hp, 80 - 35, "50 × 0,70 = 35")
	return true


func test_rua_vang(t: Object) -> bool:
	var w := K.arena(["tho_rua_vang"])
	K.dummy(w, Vector2(128, 60))
	w.player.stats["stand_steps"] = 1 << 30
	var se: Object = w.skill_effects
	var p0: Vector2 = se.call("turtle_pos", w, 0)
	t.near(p0.distance_to(w.player.pos), 18.0, 0.01, "mai rùa bán kính 18 px")
	# Đạn đứng yên ngay chỗ mai sẽ tới ở bước kế.
	var nxt := w.player.pos + Vector2.RIGHT.rotated(TAU * 1.0 / float(World.steps(2.0))) * 18.0
	w.spawn_enemy_bullet(nxt, Vector2.ZERO, 3.0, 8.0)
	w.spawn_enemy_bullet(w.player.pos + Vector2(0, -60), Vector2.ZERO, 3.0, 8.0)
	var ev := w.step(InputFrame.new())
	t.eq(w.enemy_bullets.count, 1, "mai chặn đạn chạm vào, giữ đạn xa")
	t.eq(K.count_type(ev, Events.BULLET_BLOCKED), 1, "bullet_blocked")
	w = K.arena(["tho_rua_vang", "tho_rua_vang"])
	se = w.skill_effects
	t.near((se.call("turtle_pos", w, 0) as Vector2).distance_to(se.call("turtle_pos", w, 1)), 36.0, 0.01, "mai thứ hai đối xứng")
	var vis: Array = se.call("visuals", w)
	t.eq(vis.filter(func(v: Dictionary) -> bool: return v["id"] == "tho_rua_vang").size(), 2, "visuals: 2 mai")
	return true


func test_rung_dat(t: Object) -> bool:
	var w := K.arena(["tho_rung_dat"])
	var e := K.dummy(w, w.player.pos + Vector2(0, -30))
	var far := K.dummy(w, w.player.pos + Vector2(0, -120))
	w.player.stats["stand_steps"] = 1 << 30   # không tự đánh: chỉ đo sóng
	var ev := K.steps_n(w, World.steps(1.5) - 1)
	t.eq(K.count_type(ev, Events.ENEMY_HIT, "tho_rung_dat"), 0, "chưa đứng yên đủ 1,5 s")
	ev = K.steps_n(w, 2)
	t.eq(K.count_type(ev, Events.ENEMY_HIT, "tho_rung_dat"), 1, "đứng yên 1,5 s → sóng trúng quái trong 40 px")
	t.near(e.hp_max - e.hp, 10.0, 0.01, "100% ATK")
	t.check(e.stun_steps > 0, "Choáng quái thường 0,4 s")
	t.eq(far.hp, far.hp_max, "quái ngoài 40 px không bị")
	ev = K.steps_n(w, World.steps(4.0) - 3)
	t.eq(K.count_type(ev, Events.ENEMY_HIT, "tho_rung_dat"), 0, "nội nghỉ 4 s")
	ev = K.steps_n(w, 3)
	t.eq(K.count_type(ev, Events.ENEMY_HIT, "tho_rung_dat"), 1, "hết nội nghỉ mà vẫn đứng yên → sóng lần 2")
	# Đi lại thì không có sóng.
	w = K.arena(["tho_rung_dat"])
	K.dummy(w, w.player.pos + Vector2(0, -30))
	ev = K.steps_n(w, World.steps(2.0), InputFrame.new(Vector2(0.3, 0)))
	t.eq(K.count_type(ev, Events.ENEMY_HIT, "tho_rung_dat"), 0, "đang chạy: không sóng")
	return true


# ---------------------------------------------------------------- Song Kỹ

func test_song_ky_dieu_kien(t: Object) -> bool:
	var rules := RulesData.get_default()
	t.eq(Skills.eligible_twins(rules, {"kim_da_tia": 1}), PackedStringArray(), "1 hành: chưa có Song Kỹ")
	t.eq(Skills.eligible_twins(rules, {"kim_da_tia": 1, "thuy_song_cham": 1}), PackedStringArray(["sk_kim_thuy"]), "Kim + Thủy → Mưa Bạc")
	t.eq(Skills.eligible_twins(rules, {"kim_da_tia": 1, "hoa_hoa_khi": 1}), PackedStringArray(), "Kim + Hỏa không tương sinh")
	t.eq(Skills.completes_twin(rules, {"moc_gai_doc": 1}, "hoa_lua_thieu"), "sk_moc_hoa", "thẻ Hỏa với Mộc có sẵn → \"→ Song Kỹ\"")
	var all := Skills.eligible_twins(rules, {"kim_da_tia": 1, "thuy_song_cham": 1, "moc_gai_doc": 1, "hoa_hoa_khi": 1, "tho_da_dong": 1})
	t.eq(all.size(), 5, "đủ 5 hành → 5 Song Kỹ")
	t.eq(Skills.eligible_twins(rules, {"kim_da_tia": 1, "thuy_song_cham": 1, "sk_kim_thuy": 1}), PackedStringArray(), "mỗi Song Kỹ lấy 1 lần")
	# Rút thẻ: đủ điều kiện thì bậc Thần ra được (8%).
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var than := 0
	for i in 2000:
		for id in Skills.draw_offer(rules, {"kim_da_tia": 1, "thuy_song_cham": 1}, [], rng):
			if id == "sk_kim_thuy":
				than += 1
	t.check(than > 300 and than < 700, "Mưa Bạc ra ở ~8%% mỗi ô (2000 × 3 ô → %d)" % than)
	return true


func test_mua_bac(t: Object) -> bool:
	var w := K.arena(["kim_da_tia", "thuy_song_cham", "sk_kim_thuy"])
	var a := K.dummy(w, w.player.pos + Vector2(-40, -80))
	var b := K.dummy(w, w.player.pos + Vector2(40, -120))
	w.player.stats["stand_steps"] = 1 << 30
	var ev := K.steps_n(w, World.steps(4.0) - 1)
	t.eq(K.count_type(ev, Events.ENEMY_HIT, "sk_kim_thuy"), 0, "chưa tới 4 s")
	ev = K.steps_n(w, 1)
	t.eq(K.count_type(ev, Events.ENEMY_HIT, "sk_kim_thuy"), 6, "6 mũi (2 quái → lặp)")
	t.near(a.hp_max - a.hp, 3.0 * roundi(10.0 * _tw("sk_kim_thuy", "he_so")), 0.01, "quái gần nhận 3 mũi × he_so ATK (02 §7.4)")
	t.check(b.slow > 0.29, "Chậm 30%")
	# Ngũ Hành Tương Sinh ×1,25.
	w = K.arena(["sk_kim_thuy"])
	w.player.stats["twin_mult"] = 1.25   # MetaEffects (luồng A) đặt khi có ô Ngũ Hành Tương Sinh
	var c := K.dummy(w, w.player.pos + Vector2(0, -80))
	w.player.stats["stand_steps"] = 1 << 30
	K.steps_n(w, World.steps(4.0))
	t.near(c.hp_max - c.hp, 6.0 * roundi(10.0 * _tw("sk_kim_thuy", "he_so") * 1.25), 0.01, "Ngũ Hành: mỗi mũi × 1,25")
	return true


func test_rung_ngap_man(t: Object) -> bool:
	var w := K.arena(["sk_thuy_moc"])
	var e := K.dummy(w, Vector2(128, 150))
	w.damage_enemy(e, 1.0, false, "dan", e.pos)
	t.eq(e.root_steps, 0, "quái không Chậm: không Trói")
	Status.apply_slow(w, e, 0.2, 1.5)
	w.damage_enemy(e, 1.0, false, "dan", e.pos)
	t.eq(e.root_steps, World.steps(0.5), "quái đang Chậm trúng đòn → Trói 0,5 s")
	t.near(float(w.skill_effects.call("target_bonus", w, e, "dan")), 0.25, 0.0001, "quái bị Trói nhận +25%")
	e.root_steps = 0
	w.damage_enemy(e, 1.0, false, "dan", e.pos)
	t.eq(e.root_steps, 0, "nội nghỉ 2,5 s")
	return true


func test_duoc_rung(t: Object) -> bool:
	var w := K.arena(["sk_moc_hoa"])
	var e := K.dummy(w, w.player.pos + Vector2(0, -40))
	K.volley(w)
	K.steps_n(w, 15, InputFrame.new(Vector2(1, 0)))
	t.near(e.burn_coef, 0.1, 0.0001, "đòn chính gây Cháy 10%")
	t.near(e.poison_coef, 0.1, 0.0001, "và Độc 10%")
	t.near(float(w.skill_effects.call("dot_mult", w, e, "chay")), 2.0, 0.0001, "vừa Cháy vừa Độc: T = 2")
	# Lây khi chết.
	var o := K.dummy(w, e.pos + Vector2(20, 0))
	w.kill_enemy(e)
	t.check(o.burn_steps > 0 and o.poison_steps > 0, "chết thì lây cả hai sang quái trong 32 px")
	# Ngũ Hành: T = 2,5.
	w = K.arena(["sk_moc_hoa"])
	w.player.stats["twin_mult"] = 1.25
	e = K.dummy(w, Vector2(128, 150))
	Status.apply_burn(w, e, 0.1, 2.0)
	Status.apply_poison(w, e, 0.1, 3.0)
	t.near(float(w.skill_effects.call("dot_mult", w, e, "doc")), 2.5, 0.0001, "Ngũ Hành: T = 2,5")
	return true


func test_dung_nham(t: Object) -> bool:
	var w := K.arena(["sk_hoa_tho"])
	var e := K.dummy(w, w.player.pos + Vector2(0, -10))
	w.player.stats["stand_steps"] = 1 << 30
	var ev := K.steps_n(w, World.steps(_tw("sk_hoa_tho", "nhip")) + 1)
	t.check(K.count_type(ev, Events.ENEMY_HIT, "sk_hoa_tho") >= 1, "mỗi 4 s để lại vũng dung nham dưới chân (20/10: từ 5 s)")
	ev = K.steps_n(w, World.steps(3.0))
	var n := K.count_type(ev, Events.ENEMY_HIT, "sk_hoa_tho")
	t.check(n >= 5 and n <= 6, "50%% ATK mỗi 0,5 s trong 3 s (được %d)" % n)
	t.check(e.burn_steps > 0 or K.count_type(ev, Events.ENEMY_HIT, "chay") > 0, "+ Cháy")
	# Rung Đất cũng để lại dung nham.
	w = K.arena(["sk_hoa_tho", "tho_rung_dat"])
	K.dummy(w, w.player.pos + Vector2(0, -30))
	w.player.stats["stand_steps"] = 1 << 30
	ev = K.steps_n(w, World.steps(1.5) + 1)
	var lava := 0
	for x in ev:
		if x["type"] == Events.SKILL_PROC and str(x["id"]) == "sk_hoa_tho":
			lava += 1
	t.eq(lava, 1, "sóng Rung Đất để lại dung nham")
	return true


func test_giap_dong(t: Object) -> bool:
	var w := K.arena(["sk_tho_kim"])
	t.near(float(w.player.stats["reduce_pct"]), 0.1, 0.0001, "giảm thêm 10% sát thương nhận")
	var before := w.player_bullets.count
	w.damage_player(10.0, "dan", w.player.pos)
	t.eq(w.player_bullets.count - before, 8, "trúng đòn → 8 mảnh đồng tỏa tròn")
	t.near(w.player_bullets.damage[before] * w.player.attack_value(), 10.0, 0.0001, "mỗi mảnh 100% ATK (không nhân hệ số vũ khí)")
	t.check((w.player_bullets.flags[before] & SE.F_MANH) != 0, "cờ F_MANH")
	# Khiên chặn cũng tỏa.
	w = K.arena(["sk_tho_kim", "tho_khien_dat"])
	before = w.player_bullets.count
	w.damage_player(10.0, "dan", w.player.pos)
	t.eq(w.player.hp, 80, "khiên chặn (đầy 80)")
	t.eq(w.player_bullets.count - before, 8, "khiên chặn đòn → vẫn tỏa mảnh")
	return true


# ---------------------------------------------------------------- Thần khí M2

func test_chieng_dong(t: Object) -> bool:
	var w := K.arena()
	var e := K.dummy(w, w.player.pos + Vector2(0, -60))
	var b := K.dummy(w, w.player.pos + Vector2(0, -120))
	b.boss = true
	w.gain_relic("tk_chieng_dong")
	w.skill_effects.call("on_room_start", w)
	t.eq(e.stun_steps, World.steps(1.5), "vào phòng: quái Choáng 1,5 s")
	t.eq(b.stun_steps, 0, "trùm không Choáng")
	t.near(b.slow, 0.25, 0.0001, "trùm Chậm 25%")
	w.player.stats["stand_steps"] = 1 << 30
	K.steps_n(w, World.steps(10.0))
	t.near(e.slow, 0.3, 0.0001, "mỗi 10 s tiếng chiêng: Chậm 30%")
	t.near(b.slow, 0.25, 0.0001, "trùm: trần Chậm 25%")
	return true


func test_long_chim_lac_ngoc_bien(t: Object) -> bool:
	var w := K.arena(["tr_buoc_nhanh", "tr_hoi_rong"], ["tk_long_chim_lac"])
	t.near(float(w.player.stats["move_speed"]), 84.0 * (1.0 + 0.15 + 0.15), 0.0001, "Bước Nhanh + Lông Chim Lạc cộng (Σ%tốc_chạy)")
	t.near(float(w.player.stats["lk_mult"]), 1.0 + 0.4 + 0.5, 0.0001, "Hơi Rồng + Lông Chim Lạc: Long Khí ×1,9")
	w = K.arena([], ["tk_ngoc_bien"])
	t.near(float(w.player.stats["shell_pct"]), 0.2, 0.0001, "Ngọc Biển Đông: vỏ sò +20%")
	w.player.hp = 50
	w.room.room_type = "chien_dau"
	w.skill_effects.call("on_room_clear", w)
	t.eq(w.player.hp, 56, "sạch phòng chiến đấu hồi 8% (của 80 = 6,4 → 6)")
	w.room.room_type = "phu"
	w.skill_effects.call("on_room_clear", w)
	t.eq(w.player.hp, 56, "phòng trùm phụ: không hồi")
	return true


# ---------------------------------------------------------------- Nỏ Đồng

func test_no_dong(t: Object) -> bool:
	for lvl: int in [1, 3, 5]:
		var w := K.arena([], [], 1, {"vu_khi_chon": "no_dong", "ho_so": {"mat_trong": {}, "vu_khi": {"no_dong": lvl}, "ky_nang_mo": []}}, false)
		var s := w.player.stats
		t.near(float(s["w_dmg"]), 0.7, 0.0001, "Nỏ ×0,7")
		t.near(float(s["attack_speed"]), 1.8, 0.0001, "Nỏ 1,2 × 1,5 = 1,8 đòn/s")
		t.near(float(s["bullet_speed"]), 280.0, 0.0001, "tên 280 px/s")
		t.near(float(s["crit_chance"]), 0.05 + (0.05 if lvl >= 3 else 0.0), 0.0001, "cấp %d: chí mạng" % lvl)
	var w := K.arena([], [], 1, {"vu_khi_chon": "no_dong", "ho_so": {"mat_trong": {}, "vu_khi": {"no_dong": 5}, "ky_nang_mo": []}})
	K.dummy(w, w.player.pos + Vector2(0, -150))
	var sizes: Array = []
	for i in 6:
		sizes.append(K.volley(w).size())
	t.eq(sizes, [1, 1, 2, 1, 1, 2], "cấp 5: mỗi đòn chính thứ 3 bắn 2 tên song song")
	w = K.arena([], [], 1, {"vu_khi_chon": "no_dong", "ho_so": {"mat_trong": {}, "vu_khi": {"no_dong": 4}, "ky_nang_mo": []}})
	K.dummy(w, w.player.pos + Vector2(0, -150))
	sizes.clear()
	for i in 3:
		sizes.append(K.volley(w).size())
	t.eq(sizes, [1, 1, 1], "cấp 4: chưa có")
	return true


# ---------------------------------------------------------------- Mặt Trống (phần của luồng C)

## Mặt Trống áp ở lõi (MetaEffects, luồng A); luồng C chỉ dùng `stats.twin_mult` (Ngũ Hành) và máu gốc + Mặt Trống cho Máu Cây.
func test_ngu_hanh_giap_dong(t: Object) -> bool:
	var w := K.arena(["sk_tho_kim"])
	w.player.stats["twin_mult"] = 1.25
	var before := w.player_bullets.count
	w.damage_player(10.0, "dan", w.player.pos)
	t.near(w.player_bullets.damage[before] * w.player.attack_value(), 12.5, 0.0001, "Ngũ Hành: mảnh đồng 100% × 1,25")
	return true


# ---------------------------------------------------------------- tất định

## Lượt bot có đủ 30 kỹ năng + 5 Song Kỹ + 5 Thần khí (go_loi) chạy 2 lần cùng băm và phát lại cùng băm.
func test_m2_deterministic(t: Object) -> bool:
	var T: GDScript = load(CORE)
	var rules := RulesData.get_default()
	var all: Array = []
	for id in rules.skill_order:
		all.append(id)
	for id in rules.twin_order:
		all.append(id)
	var h: Dictionary = T.call("header", 13)
	h["go_loi"] = {"ky_nang": all, "than_khi": Array(rules.relic_order), "phong_dau": 3}
	var r1 := BotSim.run(h, "trung_binh", World.steps(60.0), "no", true)
	var r2 := BotSim.run(h, "trung_binh", World.steps(60.0), "no", false)
	t.eq(str(r1["bam_cuoi"]), str(r2["bam_cuoi"]), "cùng tiêu đề + bot → cùng băm")
	t.check((r1["loi"] as Array).is_empty(), "không lỗi: %s" % str(r1["loi"]))
	var rp := RunRecorder.replay(r1["ban_ghi"])
	t.eq(str(rp["hash"]), str(r1["bam_cuoi"]), "phát lại cùng băm")
	t.check(int(r1["ha_quai"]) > 0, "hạ được quái (%d)" % int(r1["ha_quai"]))
	return true
