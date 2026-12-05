extends RefCounted
## Test kỹ năng, Thần khí, Lao Đồng (luồng C; docs/02 §6, §7.2, §7.5, §11; 07 §9.1 "từng kỹ năng: bắn đúng số tia, đúng hệ số").
## Hiệu ứng ở src/core/skill_effects.gd, số ở assets/data/ky_nang.json, than_khi.json, vu_khi.json.

const CORE := "res://tests/test_core.gd"
const SE := preload("res://src/core/skill_effects.gd")


# ---------------------------------------------------------------- tiện ích

## Phòng trống, không quái, đang "đánh" (chưa sạch phòng — hộ vệ, Liên Xạ, Trống Đồng chạy), có các kỹ năng / Thần khí cho sẵn.
## `no_crit`: tắt chí mạng (5% gốc) để sát thương đo được chính xác.
static func arena(skills: Array = [], relics: Array = [], seed_v: int = 1, extra: Dictionary = {}, no_crit: bool = true) -> World:
	var T: GDScript = load(CORE)
	var w: World = T.call("sandbox", seed_v, extra)
	for id: String in skills:
		w.skills.add(id)
		w.skill_effects.call("on_pick", w, id)
	w.state.skills = w.skills.to_dict()
	w._recompute_stats()
	for id: String in relics:
		w.gain_relic(id)
	w.room.cleared = false
	w.skill_effects.call("on_room_start", w)
	w.take_events()
	if no_crit:
		w.player.stats["crit_chance"] = 0.0
	return w


## Tham số kỹ năng trong data. Data phải khớp 02 §7.2 — test_so_chot_02 ghim số tài liệu (test hiệu ứng chỉ kiểm cơ chế).
static func tp(id: String, key: String) -> float:
	return float((RulesData.get_default().skills[id] as Dictionary)["tham_so"][key])


static func dummy(w: World, p: Vector2, hp: float = 100000.0) -> Enemy:
	var T: GDScript = load(CORE)
	var e: Enemy = T.call("dummy", w, p, hp)
	e.contact_damage = 0.0
	return e


## Bắn một đòn chính về phía quái gần nhất, trả các viên vừa sinh (chỉ số trong player_bullets).
static func volley(w: World) -> Array[int]:
	var before := w.player_bullets.count
	w.fire_player_volley()
	w.player.shots_fired += 1
	var out: Array[int] = []
	for i in range(before, w.player_bullets.count):
		out.append(i)
	return out


static func steps_n(w: World, n: int, f: InputFrame = null) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for i in n:
		all.append_array(w.step(f if f != null else InputFrame.new()))
	return all


static func count_type(ev: Array[Dictionary], type: String, source: String = "") -> int:
	var n := 0
	for e in ev:
		if e["type"] == type and (source == "" or str(e.get("source", "")) == source):
			n += 1
	return n


# ---------------------------------------------------------------- dữ liệu

func test_ky_nang_data_m2(t: Object) -> bool:
	var rules := RulesData.get_default()
	t.eq(rules.skills.size(), 30, "30 kỹ năng (02 §7.2)")
	var per_el := {}
	for id: String in rules.skill_order:
		var row: Dictionary = rules.skills[id]
		t.check(row.get("tham_so") is Dictionary and not (row["tham_so"] as Dictionary).is_empty(), "%s có tham_so" % id)
		var h := str(row["hanh"])
		per_el[h] = int(per_el.get(h, 0)) + 1
		t.check(float(row.get("trong_so", 10)) > 0.0, "%s (M2: đủ 30) ra thẻ được" % id)
	for h: String in ["kim", "thuy", "moc", "hoa", "tho", "trung_tinh"]:
		t.eq(int(per_el.get(h, 0)), 5, "5 kỹ năng hành %s (02 §7.2)" % h)
	var pool := Skills.pool(rules, {}, [])
	t.eq(pool.size(), 24, "hồ sơ trống: 24 kỹ năng mở sẵn (02 §7.3; 6 kỹ năng mở bằng trùm)")
	var locked := 0
	for id: String in rules.skill_order:
		if (rules.skills[id] as Dictionary).get("mo_khoa") != null:
			locked += 1
			t.check(not pool.has(id), "%s chưa mở ở hồ sơ trống" % id)
	t.eq(locked, 6, "6 kỹ năng mở khi lần đầu hạ trùm (02 §7.3)")
	var all_unlocked := Skills.pool(rules, {}, ["thuy_nuoc_xoay", "hoa_sat_nung", "hoa_lua_lan", "tr_tram_yeu", "moc_re_troi", "tho_rung_dat"])
	t.eq(all_unlocked.size(), 30, "mở hết: 30")
	# 02 §13: trong_so_bot ∈ [0,5 ; 2] × trung bình (của các kỹ năng ra thẻ được).
	var sum := 0.0
	for id in all_unlocked:
		sum += float((rules.skills[id] as Dictionary).get("trong_so_bot", 10))
	var mean := sum / float(all_unlocked.size())
	for id in all_unlocked:
		var wb := float((rules.skills[id] as Dictionary).get("trong_so_bot", 10))
		t.check(wb >= 0.5 * mean - 0.0001 and wb <= 2.0 * mean + 0.0001, "%s: trong_so_bot %.1f trong [0,5; 2] × TB %.2f" % [id, wb, mean])
	t.eq(rules.relic_order, PackedStringArray(["tk_trong_dong", "tk_vay_rong", "tk_chieng_dong", "tk_long_chim_lac", "tk_ngoc_bien"]),
		"M2: 5 Thần khí (02 §7.5)")
	t.eq(rules.twin_order, PackedStringArray(["sk_kim_thuy", "sk_thuy_moc", "sk_moc_hoa", "sk_hoa_tho", "sk_tho_kim"]), "5 Song Kỹ (02 §7.4)")
	# Song Kỹ: cặp tương sinh Kim → Thủy → Mộc → Hỏa → Thổ → Kim.
	var ring := ["kim", "thuy", "moc", "hoa", "tho"]
	for i in 5:
		var row: Dictionary = rules.twins[rules.twin_order[i]]
		t.eq(row.get("cap"), [ring[i], ring[(i + 1) % 5]], "%s: cặp %s sinh %s" % [rules.twin_order[i], ring[i], ring[(i + 1) % 5]])
	t.check(rules.weapons.has("no_dong"), "có Nỏ Đồng (M2, Lò Đúc)")
	return true


# ---------------------------------------------------------------- số chốt của tài liệu

## Số chốt docs/02 §7.2 (kỹ năng M1; cân bằng 19/10 tối — bot lượt 1 rồi lượt 2, xem giao-viec), §7.5 (Thần khí M1), §6 (Lao Đồng) — GHI CỨNG ở đây, không đọc từ data.
## Các test hiệu ứng bên dưới đọc số từ data (tp(...)) để kiểm cơ chế; test này giữ cho data khớp tài liệu.
## Trưởng thiết kế đổi 02 thì sửa hằng ở đây CÙNG LÚC với assets/data/ky_nang.json, than_khi.json, vu_khi.json.
## Số C tự đặt (02 chưa nói: thuy_ran_nuoc.ban_kinh_cham, hoa_chim_lac Cháy/ban_kinh_bay/toc_lao, hoa_sat_nung Cháy...) không ghim ở đây.
## Mỗi hàng: [bậc, chồng tối đa, {khóa tham_so: số 02}].
const CHOT_02_KY_NANG := {
	"kim_da_tia": ["thuong", 3, {"them_tia": 1, "he_so_st": 0.65, "khoang_cach": 6}],
	"kim_ban_cheo": ["thuong", 2, {"goc": [30, 60], "he_so_st": 0.5}],
	"kim_ban_nguoc": ["thuong", 1, {"he_so_st": 1.2}],
	"kim_xuyen_giap": ["quy", 1, {"he_so_moi_lan": 0.7, "toi_thieu": 0.4, "xuyen_khien": true}],
	"kim_lien_xa": ["quy", 2, {"tre": 0.12, "he_so_st": 0.25}],
	"thuy_song_cham": ["thuong", 2, {"cham": [0.2, 0.35], "giay": 1.5}],
	"thuy_ne_don": ["thuong", 2, {"ti_le": [0.22, 0.35]}],
	"thuy_nay_tuong": ["quy", 2, {"so_lan": [2, 3], "he_so_moi_lan": 1.0}],
	"thuy_ran_nuoc": ["quy", 2, {"ban_kinh": 26, "chu_ky": 1.6, "he_so": 0.7, "noi_nghi": 0.4}],
	"thuy_nuoc_xoay": ["quy", 1, {"ban_kinh": 18, "giay": 1.5, "hut": 20, "he_so": 0.3, "nhip": 0.5}],
	"hoa_lua_thieu": ["thuong", 2, {"he_so": [0.24, 0.34], "giay": 2.0}],
	"hoa_hoa_khi": ["thuong", 4, {"cong": 0.12}],
	"hoa_sat_nung": ["quy", 1, {"moi": 4, "he_so_st": 2.5}],
	"hoa_chim_lac": ["quy", 2, {"nhip": 1.6, "tam": 120, "he_so": 0.5}],
	"hoa_lua_lan": ["quy", 1, {"ban_kinh": 24, "he_so": 0.8}],
	"tr_toc_danh": ["thuong", 4, {"toc_danh": 0.15}],
	"tr_chi_mang": ["thuong", 3, {"ti_le": 0.1, "st": 0.25}],
	"tr_buoc_nhanh": ["thuong", 2, {"toc_chay": 0.15}],
	"tr_hoi_rong": ["thuong", 2, {"nhanh": 0.4, "them_giay": 0.5}],
	"tr_tram_yeu": ["quy", 1, {"nguong": 0.15, "nguong_trum": 0.3, "them_trum": 0.12}],
}
const CHOT_02_THAN_KHI := {
	"tk_trong_dong": {"nhip": 6.0, "ban_kinh": 64, "he_so": 2.0, "day_lui": 16, "xoa_dan": 32},
	"tk_vay_rong": {"giam": 0.2, "mau_toi_da": 20},
}
## 02 §6 Lao Đồng: ×1,3 sát thương, ×0,85 tốc đánh, 220 px/s, xuyên 1; cấp 3 xuyên 2; cấp 5 chí mạng +50%; +8%/cấp.
const CHOT_02_LAO_DONG := {"he_so_st": 1.3, "he_so_toc": 0.85, "dan.toc": 220, "dan.xuyen": 1, "cap3.xuyen": 2, "cap5.chi_mang_them_st": 0.5}
const CHOT_02_MOI_CAP := 0.08


## So một giá trị data với số chốt (số / mảng số / bool).
static func _khop(t: Object, got: Variant, want: Variant, msg: String) -> void:
	if want is Array:
		t.check(got is Array and (got as Array).size() == (want as Array).size(), msg + " (mảng %s, data %s)" % [str(want), str(got)])
		if got is Array and (got as Array).size() == (want as Array).size():
			for i in (want as Array).size():
				t.near(float(got[i]), float(want[i]), 0.00001, msg + "[%d]" % i)
	elif want is bool:
		t.eq(got, want, msg)
	else:
		t.check(got != null, msg + " (thiếu khóa)")
		if got != null:
			t.near(float(got), float(want), 0.00001, msg)


static func _lay(row: Dictionary, path: String) -> Variant:
	var cur: Variant = row
	for k in path.split("."):
		if not (cur is Dictionary) or not (cur as Dictionary).has(k):
			return null
		cur = cur[k]
	return cur


func test_so_chot_02(t: Object) -> bool:
	var rules := RulesData.get_default()
	for id: String in CHOT_02_KY_NANG:
		var want: Array = CHOT_02_KY_NANG[id]
		t.check(rules.skills.has(id), "có kỹ năng " + id)
		if not rules.skills.has(id):
			continue
		var row: Dictionary = rules.skills[id]
		t.eq(str(row.get("bac", "")), str(want[0]), "%s: bậc (02 §7.2)" % id)
		t.eq(int(row.get("chong_toi_da", 0)), int(want[1]), "%s: chồng tối đa (02 §7.2)" % id)
		var tp_row: Dictionary = row.get("tham_so", {})
		var keys: Dictionary = want[2]
		for k: String in keys:
			_khop(t, tp_row.get(k), keys[k], "%s.%s (02 §7.2)" % [id, k])
	for id: String in CHOT_02_THAN_KHI:
		t.check(rules.relics.has(id), "có Thần khí " + id)
		if not rules.relics.has(id):
			continue
		var tp_row: Dictionary = (rules.relics[id] as Dictionary).get("tham_so", {})
		var keys: Dictionary = CHOT_02_THAN_KHI[id]
		for k: String in keys:
			_khop(t, tp_row.get(k), keys[k], "%s.%s (02 §7.5)" % [id, k])
	t.check(rules.weapons.has("lao_dong"), "có Lao Đồng")
	if rules.weapons.has("lao_dong"):
		var w: Dictionary = rules.weapons["lao_dong"]
		for k: String in CHOT_02_LAO_DONG:
			_khop(t, _lay(w, k), CHOT_02_LAO_DONG[k], "lao_dong.%s (02 §6)" % k)
	_khop(t, rules.weapon_meta.get("he_so_moi_cap"), CHOT_02_MOI_CAP, "vu_khi.he_so_moi_cap +8%/cấp (02 §6)")
	return true


# ---------------------------------------------------------------- chỉ số

func test_stat_skills(t: Object) -> bool:
	var w := arena([], [], 1, {}, false)
	var s0 := w.player.stats.duplicate()
	t.near(w.player.attack_value(), 10.0, 0.0001, "ATK gốc 10")
	w = arena(["hoa_hoa_khi", "hoa_hoa_khi"])
	t.near(w.player.attack_value(), 12.4, 0.0001, "Hỏa Khí ×2 → ATK 12,4 (02 §11 ví dụ)")
	w = arena(["tr_toc_danh", "tr_toc_danh"])
	t.near(float(w.player.stats["attack_speed"]), 1.2 * 0.85 * 1.3, 0.0001, "Tốc Đánh ×2: 1,2 × 0,85 × 1,30 = 1,326 đòn/s")
	w = arena(["tr_buoc_nhanh"])
	t.near(float(w.player.stats["move_speed"]), 84.0 * 1.15, 0.0001, "Bước Nhanh +15% (Gióng 84)")
	w = arena(["tr_chi_mang"], [], 1, {}, false)
	t.near(float(w.player.stats["crit_chance"]), 0.15, 0.0001, "Chí Mạng: 5% + 10%")
	t.near(float(w.player.stats["crit_bonus"]), 0.25, 0.0001, "Chí Mạng: +25% sát thương chí mạng")
	w = arena(["tr_hoi_rong", "tr_hoi_rong"])
	t.near(float(w.player.stats["lk_mult"]), 1.8, 0.0001, "Hơi Rồng ×2: Long Khí ×1,8")
	t.eq(int(w.player.stats["dragon_steps"]), int(s0["dragon_steps"]) + 60, "Hơi Rồng ×2: Hóa Rồng +1,0 s")
	return true


func test_lao_dong_levels(t: Object) -> bool:
	for lvl: int in [1, 2, 3, 5]:
		var w := arena([], [], 1, {"ho_so": {"mat_trong": {}, "vu_khi": {"lao_dong": lvl}, "ky_nang_mo": []}})
		var s := w.player.stats
		t.near(float(s["w_dmg"]), 1.3, 0.0001, "Lao Đồng ×1,3")
		t.near(float(s["attack_speed"]), 1.02, 0.0001, "Lao Đồng 1,2 × 0,85 = 1,02 đòn/s")
		t.near(w.player.attack_value(), 10.0 * (1.0 + 0.08 * float(lvl - 1)), 0.0001, "cấp %d: +8%%/cấp" % lvl)
		t.eq(int(s["bullet_pierce"]), 2 if lvl >= 3 else 1, "cấp %d: xuyên %d" % [lvl, 2 if lvl >= 3 else 1])
		t.near(float(s.get("crit_bonus_weapon", 0.0)), 0.5 if lvl >= 5 else 0.0, 0.0001, "cấp %d: chí mạng +50%% (chỉ đòn vũ khí) từ cấp 5" % lvl)
		t.near(float(s["crit_bonus"]), 0.0, 0.0001, "cấp %d: không cộng vào chí mạng chung (hộ vệ)" % lvl)
	# Xuyên 1 = trúng tối đa 2 quái, không giảm sát thương.
	var w := arena()
	var a := dummy(w, w.player.pos + Vector2(0, -40))
	var b := dummy(w, w.player.pos + Vector2(0, -60))
	var c := dummy(w, w.player.pos + Vector2(0, -80))
	volley(w)
	steps_n(w, 40, InputFrame.new(Vector2(1, 0)))   # chạy ngang để không tự đánh thêm
	t.near(a.hp_max - a.hp, 13.0, 0.5, "trúng quái 1: 13")
	t.near(b.hp_max - b.hp, 13.0, 0.5, "xuyên sang quái 2, không giảm: 13")
	t.eq(c.hp, c.hp_max, "quái 3 không bị trúng (xuyên 1)")
	return true


# ---------------------------------------------------------------- Kim

func test_da_tia(t: Object) -> bool:
	for n: int in [1, 2, 3]:
		var ids: Array = []
		for i in n:
			ids.append("kim_da_tia")
		var w := arena(ids)
		dummy(w, w.player.pos + Vector2(0, -100))
		var shots := volley(w)
		t.eq(shots.size(), 1 + n, "Đa Tia ×%d → %d tia" % [n, 1 + n])
		var pb := w.player_bullets
		var xs: Array = []
		for i in shots:
			t.near(pb.damage[i], 1.3 * pow(tp("kim_da_tia", "he_so_st"), n), 0.0001, "mọi tia × he_so_st^%d (02 §7.2: 0,85; data)" % n)
			t.check(pb.vel[i].normalized().distance_to(Vector2.UP) < 0.001, "tia song song phía trước")
			xs.append(pb.pos[i].x)
		xs.sort()
		for i in range(1, xs.size()):
			t.near(float(xs[i]) - float(xs[i - 1]), 6.0, 0.001, "cách nhau 6 px")
	return true


func test_ban_cheo_va_ban_nguoc(t: Object) -> bool:
	var w := arena(["kim_ban_cheo"])
	dummy(w, w.player.pos + Vector2(0, -100))
	var shots := volley(w)
	t.eq(shots.size(), 3, "Bắn Chéo ×1: 1 + 2 tia ±30°")
	var angles: Array = []
	for i in shots:
		var ang := rad_to_deg(Vector2.UP.angle_to(w.player_bullets.vel[i]))
		angles.append(roundi(ang))
		t.near(w.player_bullets.damage[i], 1.3 * (1.0 if absf(ang) < 1.0 else tp("kim_ban_cheo", "he_so_st")), 0.0001, "tia chéo × he_so_st (02 §7.2: 50%)")
	angles.sort()
	t.eq(angles, [-30, 0, 30], "góc ±30°")
	w = arena(["kim_ban_cheo", "kim_ban_cheo", "kim_ban_nguoc", "kim_da_tia"])
	dummy(w, w.player.pos + Vector2(0, -100))
	shots = volley(w)
	t.eq(shots.size(), 2 + 4 + 1, "Đa Tia 2 + chéo 4 + ngược 1")
	angles.clear()
	for i in shots:
		var ang := rad_to_deg(Vector2.UP.angle_to(w.player_bullets.vel[i]))
		angles.append(absi(roundi(ang)))
		var expect := 1.3 * tp("kim_da_tia", "he_so_st") * (tp("kim_ban_cheo", "he_so_st") if absi(roundi(ang)) in [30, 60] else (1.2 if absi(roundi(ang)) == 180 else 1.0))
		t.near(w.player_bullets.damage[i], expect, 0.0001, "hệ số tia góc %d°" % roundi(ang))
	angles.sort()
	t.eq(angles, [0, 0, 30, 30, 60, 60, 180], "±30°, ±60°, sau lưng")
	return true


func test_xuyen_giap(t: Object) -> bool:
	var w := arena(["kim_xuyen_giap"])
	var es: Array[Enemy] = []
	for i in 4:
		es.append(dummy(w, w.player.pos + Vector2(0, -40 - 20 * i)))
	var shots := volley(w)
	t.check((w.player_bullets.flags[shots[0]] & SE.F_XUYEN_GIAP) != 0, "cờ F_XUYEN_GIAP")
	steps_n(w, 50, InputFrame.new(Vector2(1, 0)))
	var expect := [13.0, 13.0 * 0.7, 13.0 * 0.49, 13.0 * 0.4]
	for i in 4:
		t.near(es[i].hp_max - es[i].hp, float(roundi(expect[i])), 0.01, "xuyên lần %d: ×0,7 mỗi lần, sàn 40%%" % i)
	return true


func test_lien_xa(t: Object) -> bool:
	for n: int in [1, 2]:
		var ids: Array = []
		for i in n:
			ids.append("kim_lien_xa")
		var w := arena(ids)
		dummy(w, w.player.pos + Vector2(0, -150))
		var first := volley(w)
		t.eq(first.size(), 1, "loạt chính 1 tia")
		var counts: Array = []
		var ks: Array = []
		for s in World.steps(0.12) * n + 1:
			var before := w.player_bullets.count
			w.step(InputFrame.new(Vector2(1, 0)))
			if w.player_bullets.count > before:
				counts.append(s + 1)
				ks.append(w.player_bullets.damage[w.player_bullets.count - 1])
		t.eq(counts.size(), n, "Liên Xạ ×%d: %d loạt thêm" % [n, n])
		if counts.size() == n:
			t.eq(int(counts[0]), World.steps(0.12), "loạt thêm sau 0,12 s")
			for k: float in ks:
				t.near(k, 1.3 * tp("kim_lien_xa", "he_so_st"), 0.0001, "loạt thêm × he_so_st (02 §7.2: 25%; data)")
	return true


func test_nay_tuong(t: Object) -> bool:
	for n: int in [1, 2]:
		var ids: Array = []
		for i in n:
			ids.append("thuy_nay_tuong")
		var w := arena(ids)
		dummy(w, w.player.pos + Vector2(0, -150))
		var shots := volley(w)
		t.eq(w.player_bullets.bounces[shots[0]], 2 if n == 1 else 3, "Nảy Tường ×%d: nảy %d lần" % [n, 2 if n == 1 else 3])
		t.near(w.player_bullets.bounce_k[shots[0]], 1.0, 0.0001, "mỗi lần nảy ×1,0 (không giảm)")
	return true


# ---------------------------------------------------------------- Thủy

func test_song_cham_va_lua_thieu(t: Object) -> bool:
	var w := arena(["thuy_song_cham", "hoa_lua_thieu"])
	var e := dummy(w, w.player.pos + Vector2(0, -40))
	volley(w)
	steps_n(w, 15, InputFrame.new(Vector2(1, 0)))
	t.near(e.slow, 0.2, 0.0001, "Sóng Chậm ×1: Chậm 20%")
	t.check(e.slow_steps > 60, "Chậm 1,5 s")
	t.near(e.burn_coef, 0.24, 0.0001, "Lửa Thiêu ×1: Cháy 24% ATK / 0,5 s")
	t.check(e.burn_steps > 90, "Cháy 2 s")
	w = arena(["thuy_song_cham", "thuy_song_cham", "hoa_lua_thieu", "hoa_lua_thieu"])
	e = dummy(w, w.player.pos + Vector2(0, -40))
	volley(w)
	steps_n(w, 15, InputFrame.new(Vector2(1, 0)))
	t.near(e.slow, 0.35, 0.0001, "Sóng Chậm ×2: 35%")
	t.near(e.burn_coef, 0.34, 0.0001, "Lửa Thiêu ×2: 34%")
	# Hộ vệ trúng không gây Sóng Chậm (chỉ tia vũ khí).
	w = arena(["thuy_song_cham"])
	e = dummy(w, w.player.pos + Vector2(0, -40))
	w.damage_enemy_other(e, 0.45, false, "thuy_ran_nuoc", e.pos)
	t.eq(e.slow_steps, 0, "đòn hộ vệ không gây Chậm")
	return true


func test_thuy_don(t: Object) -> bool:
	for n: int in [1, 2]:
		var ids: Array = []
		for i in n:
			ids.append("thuy_ne_don")
		var w := arena(ids)
		var dodged := 0
		var trials := 3000
		for i in trials:
			w.player.invuln_steps = 0
			w.player.hp = w.player.hp_max
			if not w.damage_player(10.0, "dan", w.player.pos):
				dodged += 1
		var rate := float(dodged) / float(trials)
		var expect := float((RulesData.get_default().skills["thuy_ne_don"] as Dictionary)["tham_so"]["ti_le"][n - 1])
		t.near(rate, expect, 0.02, "Thủy Độn ×%d: né %.0f%% (đo %.1f%%)" % [n, expect * 100.0, rate * 100.0])
		var ev := w.take_events()
		t.check(count_type(ev, Events.PLAYER_DODGED) == dodged, "mỗi lần né có player_dodged (\"Độn!\")")
	return true


func test_ran_nuoc(t: Object) -> bool:
	var w := arena(["thuy_ran_nuoc"])
	var se: Object = w.skill_effects
	# Quái đứng trên quỹ đạo bán kính 26 px: rắn đi qua mỗi vòng 1,6 s.
	var e := dummy(w, w.player.pos + Vector2(26, 0))
	var ev := steps_n(w, World.steps(3.2) + 2, InputFrame.new(Vector2.ZERO))
	var hits := count_type(ev, Events.ENEMY_HIT, "thuy_ran_nuoc")
	t.check(hits >= 2 and hits <= 4, "rắn quét qua quái mỗi vòng (3,2 s → %d lần)" % hits)
	var one := 0
	for x in ev:
		if x["type"] == Events.ENEMY_HIT and str(x["source"]) == "thuy_ran_nuoc":
			one = int(x["amount"])
			if not bool(x["crit"]):
				break
	t.eq(one, roundi(10.0 * 0.7), "70% ATK mỗi lần chạm (không chí mạng)")
	t.check(se.call("snake_pos", w, 0).distance_to(w.player.pos) > 25.9, "rắn ở bán kính 26 px")
	t.check(se.call("snake_pos", w, 1).distance_to(se.call("snake_pos", w, 0)) > 51.0, "rắn thứ hai đối xứng")
	# Nội nghỉ 0,4 s: quái to luôn chạm rắn chỉ nhận 1 lần mỗi 0,4 s.
	w = arena(["thuy_ran_nuoc", "thuy_ran_nuoc"])
	e = dummy(w, w.player.pos + Vector2(0, -1))
	e.radius = 40.0
	ev = steps_n(w, 60, InputFrame.new(Vector2.ZERO))
	var n := count_type(ev, Events.ENEMY_HIT, "thuy_ran_nuoc")
	t.check(n >= 4 and n <= 6, "2 rắn × mỗi 0,4 s trong 1 s ≈ 5 lần (được %d)" % n)
	var vis: Array = se.call("visuals", w)
	t.eq(vis.size(), 2, "visuals: 2 rắn")
	return true


func test_chim_lac(t: Object) -> bool:
	var w := arena(["hoa_chim_lac"])
	var e := dummy(w, w.player.pos + Vector2(0, -100))
	var far := dummy(w, w.player.pos + Vector2(0, 200))
	var ev := steps_n(w, World.steps(3.0), InputFrame.new(Vector2.ZERO))
	var hits := count_type(ev, Events.ENEMY_HIT, "hoa_chim_lac")
	t.check(hits >= 1 and hits <= 3, "chim lao mỗi 1,4 s (3 s → %d lần)" % hits)
	t.check(e.burn_steps > 0, "chim gây Cháy")
	var got_far := false
	for x in ev:
		if x["type"] == Events.ENEMY_HIT and int(x["uid"]) == far.uid and str(x["source"]) == "hoa_chim_lac":
			got_far = true
	t.check(not got_far, "không lao vào quái ngoài 120 px")
	w = arena(["hoa_chim_lac", "hoa_chim_lac"])
	dummy(w, w.player.pos + Vector2(0, -60))
	ev = steps_n(w, World.steps(3.0), InputFrame.new(Vector2.ZERO))
	var hits2 := count_type(ev, Events.ENEMY_HIT, "hoa_chim_lac")
	t.check(hits2 > hits, "2 chim lao nhiều hơn 1 chim (%d > %d)" % [hits2, hits])
	return true


func test_nuoc_xoay(t: Object) -> bool:
	var w := arena(["thuy_nuoc_xoay"])
	var victim := dummy(w, Vector2(128, 150), 1.0)
	var near := dummy(w, Vector2(140, 150))
	w.kill_enemy(victim)
	var ev := steps_n(w, World.steps(1.6), InputFrame.new(Vector2.ZERO))
	var n := count_type(ev, Events.ENEMY_HIT, "thuy_nuoc_xoay")
	t.eq(n, 3, "xoáy 1,5 s, 30% ATK mỗi 0,5 s → 3 lần")
	t.check(near.pos.x < 140.0 - 5.0, "xoáy hút quái về tâm 20 px/s (x %.1f)" % near.pos.x)
	return true


# ---------------------------------------------------------------- Hỏa

func test_sat_nung(t: Object) -> bool:
	var w := arena(["hoa_sat_nung", "kim_lien_xa"])
	dummy(w, w.player.pos + Vector2(0, -200))
	var ks: Array = []
	for i in 8:
		var shots := volley(w)
		ks.append(snappedf(w.player_bullets.damage[shots[0]], 0.0001))
		var hot := (w.player_bullets.flags[shots[0]] & SE.F_SAT_NUNG) != 0
		t.eq(hot, i % 4 == 3, "đòn %d: sắt nung = đòn thứ 4" % (i + 1))
	t.near(float(ks[3]), 1.3 * 2.5, 0.0001, "sắt nung ×2,5")
	t.near(float(ks[0]), 1.3, 0.0001, "đòn thường ×1")
	# Trúng sắt nung → Cháy (không cần Lửa Thiêu); loạt Liên Xạ của đòn sắt nung không ×2,5.
	w = arena(["hoa_sat_nung"])
	var e := dummy(w, w.player.pos + Vector2(0, -40))
	w.player.shots_fired = 3
	volley(w)
	steps_n(w, 15, InputFrame.new(Vector2(1, 0)))
	t.check(e.burn_steps > 0, "sắt nung gây Cháy")
	t.eq(int(e.hp_max - e.hp), roundi(10.0 * 1.3 * 2.5), "sát thương sắt nung 33")
	# Loạt Liên Xạ của đòn sắt nung: chia lại ×2,5 (75% đòn thường) và bỏ cờ F_SAT_NUNG (skill_effects.gd › on_fire).
	w = arena(["hoa_sat_nung", "kim_lien_xa"])
	dummy(w, w.player.pos + Vector2(0, -200))
	w.player.shots_fired = 3
	var main := volley(w)
	t.check((w.player_bullets.flags[main[0]] & SE.F_SAT_NUNG) != 0, "đòn thứ 4 là sắt nung")
	t.near(w.player_bullets.damage[main[0]], 1.3 * 2.5, 0.0001, "loạt chính ×2,5")
	var got := -1
	for s in World.steps(0.12) + 1:
		var before := w.player_bullets.count
		w.step(InputFrame.new(Vector2(1, 0)))
		if w.player_bullets.count > before:
			got = w.player_bullets.count - 1
			break
	t.check(got >= 0, "có loạt Liên Xạ sau 0,12 s")
	if got >= 0:
		t.near(w.player_bullets.damage[got], 1.3 * tp("kim_lien_xa", "he_so_st"), 0.0001, "viên Liên Xạ = 1,3 × 0,75 (không ×2,5)")
		t.eq(w.player_bullets.flags[got] & SE.F_SAT_NUNG, 0, "viên Liên Xạ không mang cờ F_SAT_NUNG")
		t.check((w.player_bullets.flags[got] & SE.F_LIEN_XA) != 0, "viên Liên Xạ mang cờ F_LIEN_XA")
	return true


func test_lua_lan(t: Object) -> bool:
	var w := arena(["hoa_lua_lan"])
	var a := dummy(w, Vector2(128, 150), 50.0)
	var b := dummy(w, Vector2(148, 150))
	var c := dummy(w, Vector2(128, 210))
	# Chết khi không cháy: không nổ.
	w.kill_enemy(a)
	t.eq(b.hp, b.hp_max, "quái không Cháy mà chết: không nổ")
	a = dummy(w, Vector2(128, 150), 50.0)
	Status.apply_burn(w, a, 0.18, 2.0)
	w.take_events()
	w.kill_enemy(a)
	var ev := w.take_events()
	t.eq(count_type(ev, Events.ENEMY_HIT, "hoa_lua_lan"), 1, "nổ trúng 1 quái trong 24 px")
	t.check(b.hp < b.hp_max and b.burn_steps > 0, "quái kề bị 80% ATK + lan Cháy")
	t.eq(c.hp, c.hp_max, "quái xa 60 px không bị")
	# Đòn kết liễu kèm Lửa Thiêu không tự làm nổ (quái phải Cháy từ trước).
	w = arena(["hoa_lua_lan", "hoa_lua_thieu"])
	var d := dummy(w, w.player.pos + Vector2(0, -40), 5.0)
	var nb := dummy(w, w.player.pos + Vector2(14, -40))
	volley(w)
	ev = steps_n(w, 15, InputFrame.new(Vector2(1, 0)))
	t.check(not d.alive, "quái 5 máu chết bởi đòn đầu")
	t.eq(count_type(ev, Events.ENEMY_HIT, "hoa_lua_lan"), 0, "chết bởi đòn đầu (chưa Cháy) → không nổ")
	return true


func test_tram_yeu(t: Object) -> bool:
	var w := arena(["tr_tram_yeu"])
	var e := dummy(w, Vector2(128, 150), 100.0)
	w.damage_enemy(e, 86.0, false, "dan", e.pos)
	t.check(not e.alive, "quái thường dưới 15% máu sau đòn trúng → chết ngay")
	var e2 := dummy(w, Vector2(128, 150), 100.0)
	w.damage_enemy(e2, 80.0, false, "dan", e2.pos)
	t.check(e2.alive, "còn 20% → sống")
	e2.boss = true
	e2.hp = 25.0
	t.near(float(w.skill_effects.call("target_bonus", w, e2, "dan")), 0.12, 0.0001, "trùm < 30% máu: +12% (M)")
	e2.hp = 40.0
	t.near(float(w.skill_effects.call("target_bonus", w, e2, "dan")), 0.0, 0.0001, "trùm ≥ 30%: 0")
	return true


# ---------------------------------------------------------------- Thần khí

func test_vay_rong(t: Object) -> bool:
	var w := arena([], ["tk_vay_rong"])
	t.eq(w.player.hp_max, 100, "Vảy Rồng Mẹ: +20 máu tối đa (80 + 20)")
	t.eq(w.player.hp, 100, "phần máu mới đầy")
	w.damage_player(10.0, "dan", w.player.pos)
	t.eq(w.player.hp, 92, "giảm 20% sát thương nhận: 10 → 8")
	# Qua lưu đầu phòng: máu tối đa giữ, không cộng lần nữa.
	w.state.room_index = 2
	w._enter_room(w.step_index)
	var w2 := World.new()
	w2.restore(str_to_var(var_to_str(w.room_snapshot)))
	t.eq(w2.player.hp_max, 100, "tải lại: máu tối đa 100 (không cộng đôi)")
	t.near(float(w2.player.stats["reduce_pct"]), 0.2, 0.0001, "tải lại: giảm 20%")
	return true


func test_trong_dong(t: Object) -> bool:
	var w := arena([], ["tk_trong_dong"])
	var e := dummy(w, w.player.pos + Vector2(0, -50))
	var far := dummy(w, w.player.pos + Vector2(0, -150))
	w.spawn_enemy_bullet(w.player.pos + Vector2(20, 0), Vector2.ZERO, 3.0, 8.0)
	w.spawn_enemy_bullet(w.player.pos + Vector2(60, 0), Vector2.ZERO, 3.0, 8.0)
	var y0 := e.pos.y
	w.player.stats["stand_steps"] = 1 << 30   # không tự đánh: chỉ đo sóng trống
	var ev := steps_n(w, World.steps(6.0) - 1)
	t.eq(count_type(ev, Events.SKILL_PROC), 0, "chưa tới 6 s")
	ev = steps_n(w, 1)
	var proc := 0
	for x in ev:
		if x["type"] == Events.SKILL_PROC and str(x["id"]) == "tk_trong_dong":
			proc += 1
	t.eq(proc, 1, "sóng Trống Đồng ở giây thứ 6 (skill_proc)")
	t.check(e.hp_max - e.hp >= 20.0 - 0.01, "200% ATK lên quái trong 64 px")
	t.eq(far.hp, far.hp_max, "quái ngoài 64 px không bị")
	t.check(e.pos.y < y0 - 15.0, "đẩy lùi 16 px")
	t.eq(w.enemy_bullets.count, 1, "xóa đạn địch trong 32 px, giữ đạn xa")
	return true


func test_shrine_offers_m1_relic(t: Object) -> bool:
	var T: GDScript = load(CORE)
	var h: Dictionary = T.call("header", 5)
	h["go_loi"] = {"phong_dau": 5}
	var w := World.new()
	w.strict = true
	w.start(h)
	w.begin_shrine()
	var opts: PackedStringArray = w.awaiting_options
	t.check(opts.size() == 2 and RulesData.get_default().relics.has(opts[1]), "Miếu phòng 5: hồi máu hoặc 1 Thần khí (%s)" % str(opts))
	return true


# ---------------------------------------------------------------- tất định

## Lượt bot có đủ kỹ năng M1 (qua go_loi) chạy 2 lần cùng băm, và phát lại bản ghi cùng băm.
func test_skills_deterministic(t: Object) -> bool:
	var T: GDScript = load(CORE)
	var all: Array = ["kim_da_tia", "kim_ban_cheo", "kim_ban_nguoc", "kim_xuyen_giap", "kim_lien_xa", "thuy_song_cham", "thuy_ne_don",
		"thuy_nay_tuong", "thuy_ran_nuoc", "thuy_nuoc_xoay", "hoa_lua_thieu", "hoa_hoa_khi", "hoa_sat_nung", "hoa_chim_lac", "hoa_lua_lan",
		"tr_toc_danh", "tr_chi_mang", "tr_tram_yeu", "tr_hoi_rong"]
	var h: Dictionary = T.call("header", 11)
	h["go_loi"] = {"ky_nang": all, "than_khi": ["tk_trong_dong", "tk_vay_rong"], "phong_dau": 3}
	var r1 := BotSim.run(h, "trung_binh", World.steps(60.0), "no", true)
	var r2 := BotSim.run(h, "trung_binh", World.steps(60.0), "no", false)
	t.eq(str(r1["bam_cuoi"]), str(r2["bam_cuoi"]), "cùng tiêu đề + bot → cùng băm")
	t.check((r1["loi"] as Array).is_empty(), "không lỗi: %s" % str(r1["loi"]))
	var rp := RunRecorder.replay(r1["ban_ghi"])
	t.eq(str(rp["hash"]), str(r1["bam_cuoi"]), "phát lại cùng băm")
	t.check(int(r1["ha_quai"]) > 0, "hạ được quái (%d)" % int(r1["ha_quai"]))
	return true
