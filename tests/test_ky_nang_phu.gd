extends RefCounted
## Test phủ bổ sung story 003 (Ngũ hành, tiêu chí 1, 2, 4, 5 — production/epics/lac-long-quan-tru-yeu/story-003-ngu-hanh-ky-nang.md).
## Bảng id → test: bao-cao/2026-10-28-story003-phu-test.md. Ở đây là các hiệu ứng mà test_ky_nang / test_ky_nang_m2 chỉ kiểm một phần
## (Bắn Ngược một mình, Nảy Tường nảy thật, Chim Lạc đúng số, Chí Mạng trên đòn thật, Xuyên Giáp xuyên vỏ Cua Đá, Ngọc Biển Đông vỏ sò,
## số chính xác của Nước Xoáy / Lửa Lan / Rung Đất / Chiêng Đồng), cả 5 Song Kỹ tương sinh, rút thẻ theo bậc + đổi thẻ + trùm phụ, và Miếu.
## Số đọc từ data (assets/data/*.json); chỗ nào ghim số tài liệu (02 §1.1, §7.1, §14) thì ghi rõ.

const K := preload("res://tests/test_ky_nang.gd")
const M1 := preload("res://tests/test_core_m1.gd")

## Vòng tương sinh docs/01 §4, docs/02 §7.4: Kim → Thủy → Mộc → Hỏa → Thổ → Kim.
const SINH: Array[String] = ["kim", "thuy", "moc", "hoa", "tho"]


# ---------------------------------------------------------------- tiện ích

static func _tp(id: String) -> Dictionary:
	return (RulesData.get_default().skills[id] as Dictionary)["tham_so"]


static func _ttk(id: String) -> Dictionary:
	return (RulesData.get_default().relics[id] as Dictionary)["tham_so"]


## Kỹ năng mở sẵn đầu tiên (thứ tự file) của một hành — đại diện cho "có ≥ 1 kỹ năng hành đó".
static func _ky_nang_cua(rules: RulesData, hanh: String, bo_qua: int = 0) -> String:
	var gap := 0
	for id in rules.skill_order:
		var row: Dictionary = rules.skills[id]
		if str(row["hanh"]) == hanh and row.get("mo_khoa") == null:
			if gap == bo_qua:
				return id
			gap += 1
	return ""


## Song Kỹ trong data có cặp đúng {a, b} (không kể thứ tự); "" nếu không có.
static func _song_ky_cua(rules: RulesData, a: String, b: String) -> String:
	for id in rules.twin_order:
		var cap: Array = (rules.twins[id] as Dictionary)["cap"]
		if cap.size() == 2 and ((str(cap[0]) == a and str(cap[1]) == b) or (str(cap[0]) == b and str(cap[1]) == a)):
			return id
	return ""


static func _hit_events(ev: Array[Dictionary], source: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for x in ev:
		if x["type"] == Events.ENEMY_HIT and str(x.get("source", "")) == source:
			out.append(x)
	return out


## Đủ 5 hành → cả 5 Song Kỹ đủ điều kiện: bậc Thần không bao giờ cạn trong 3 ô (đo tỉ lệ bậc không bị luật bù làm lệch).
static func _du_5_hanh(rules: RulesData) -> Dictionary:
	var owned := {}
	for h in SINH:
		owned[_ky_nang_cua(rules, h)] = 1
	return owned


# ================================================================ Tiêu chí 1: hiệu ứng từng id (phần còn thiếu)

## Bắn Ngược một mình: đúng 2 tia (trước + sau lưng), tia sau × he_so_st, và trúng thật quái phía sau.
func test_ban_nguoc_mot_minh_ban_sau_lung_120(t: Object) -> bool:
	var w := K.arena(["kim_ban_nguoc"])
	w.player.pos = Vector2(128, 200)
	w.player.stats["stand_steps"] = 1 << 30
	var truoc := K.dummy(w, w.player.pos + Vector2(-30, 0))
	var sau := K.dummy(w, w.player.pos + Vector2(60, 0))
	var shots := K.volley(w)
	t.eq(shots.size(), 2, "Bắn Ngược: 1 tia chính + 1 tia sau lưng")
	var k := float(_tp("kim_ban_nguoc")["he_so_st"])
	var co_sau := false
	for i in shots:
		var v: Vector2 = w.player_bullets.vel[i]
		if v.normalized().distance_to(Vector2.RIGHT) < 0.001:
			co_sau = true
			t.near(w.player_bullets.damage[i], 1.3 * k, 0.0001, "tia sau lưng × he_so_st (%.2f)" % k)
		else:
			t.near(w.player_bullets.damage[i], 1.3, 0.0001, "tia chính ×1")
	t.check(co_sau, "có tia bay ngược hướng ngắm")
	K.steps_n(w, 30)
	t.eq(int(truoc.hp_max - truoc.hp), roundi(10.0 * 1.3), "quái phía trước nhận 13")
	t.eq(int(sau.hp_max - sau.hp), roundi(10.0 * 1.3 * k), "quái sau lưng nhận 10 × 1,3 × %.2f" % k)
	return true


## Nảy Tường: viên đạn chạm tường bật lại đúng `so_lan` lần rồi mới mất; sau khi nảy vẫn trúng quái, không giảm sát thương.
func test_nay_tuong_nay_that_dung_so_lan_khong_giam(t: Object) -> bool:
	var so_lan: Array = _tp("thuy_nay_tuong")["so_lan"]
	for n: int in [1, 2]:
		var ids: Array = []
		for i in n:
			ids.append("thuy_nay_tuong")
		var w := K.arena(ids)
		w.player.pos = Vector2(128, 200)
		w.player.stats["stand_steps"] = 1 << 30
		K.dummy(w, w.player.pos + Vector2(40, 0))   # chỉ để ngắm sang phải
		var shots := K.volley(w)
		t.eq(shots.size(), 1, "1 tia")
		w.enemies.clear()
		# Quái phía trái, ngoài đường bay đầu (sang phải): chỉ trúng được sau khi đạn nảy về.
		var trai := K.dummy(w, Vector2(60, 200))
		var ev := K.steps_n(w, World.steps(8.0))
		var nay := 0
		var mat := 0
		for x in ev:
			if x["type"] == Events.BULLET_BLOCKED and str(x.get("side", "")) == "player":
				if bool(x.get("bounced", false)):
					nay += 1
				else:
					mat += 1
		t.eq(nay, int(so_lan[n - 1]), "Nảy Tường ×%d: nảy %d lần" % [n, int(so_lan[n - 1])])
		t.eq(mat, 1, "lần chạm tường kế tiếp thì đạn mất")
		t.eq(w.player_bullets.count, 0, "không còn đạn")
		t.eq(int(trai.hp_max - trai.hp), roundi(10.0 * 1.3 * float(_tp("thuy_nay_tuong")["he_so_moi_lan"])), "đạn nảy về trúng quái, ×he_so_moi_lan (1,0: không giảm)")
	return true


## Chim Lạc Lửa: mỗi lần lao 50% ATK + Cháy 18% trong 2 s; hai lần lao cách nhau `nhip` (1,6 s).
func test_chim_lac_dung_he_so_chay_va_nhip(t: Object) -> bool:
	var tp := _tp("hoa_chim_lac")
	var w := K.arena(["hoa_chim_lac"])
	w.player.stats["stand_steps"] = 1 << 30
	var e := K.dummy(w, w.player.pos + Vector2(0, -60))
	var buoc_trung: Array = []
	var buoc_lao: Array = []
	var dang_lao := false
	var so_dau := -1
	var chay_sau_lan_dau := -1
	var chay_giay_sau_lan_dau := -1
	for s in World.steps(5.0):
		var ev := w.step(InputFrame.new())
		var lao := false
		for v: Dictionary in w.skill_effects.call("visuals", w):
			if v["id"] == "hoa_chim_lac" and bool(v["lao"]):
				lao = true
		if lao and not dang_lao:
			buoc_lao.append(s)
		dang_lao = lao
		for x in _hit_events(ev, "hoa_chim_lac"):
			buoc_trung.append(s)
			if so_dau < 0:
				so_dau = int(x["amount"])
				chay_sau_lan_dau = roundi(e.burn_coef * 100.0)
				chay_giay_sau_lan_dau = e.burn_steps
	t.check(buoc_trung.size() >= 2, "lao trúng ít nhất 2 lần trong 5 s (%d)" % buoc_trung.size())
	t.eq(so_dau, roundi(10.0 * float(tp["he_so"])), "mỗi lần lao he_so × ATK = %d" % roundi(10.0 * float(tp["he_so"])))
	t.eq(chay_sau_lan_dau, roundi(float(tp["chay_he_so"]) * 100.0), "gây Cháy chay_he_so (18%)")
	t.eq(chay_giay_sau_lan_dau, World.steps(float(tp["chay_giay"])), "Cháy chay_giay (2 s)")
	t.check(buoc_lao.size() >= 3, "lao ít nhất 3 lần trong 5 s (%d)" % buoc_lao.size())
	for i in range(1, buoc_lao.size()):
		t.eq(int(buoc_lao[i]) - int(buoc_lao[i - 1]), World.steps(float(tp["nhip"])), "hai lần lao cách nhau đúng nhip (1,6 s)")
	return true


## Chí Mạng trên đòn thật: chí mạng = ATK × W × (st_chi_mang gốc + n × st); không có Chí Mạng thì chỉ × gốc.
func test_chi_mang_tang_sat_thuong_don_chi_mang_that(t: Object) -> bool:
	var st := float(_tp("tr_chi_mang")["st"])
	for n: int in [0, 1, 3]:
		var ids: Array = []
		for i in n:
			ids.append("tr_chi_mang")
		var w := K.arena(ids, [], 1, {}, false)
		var goc := float(w.player.stats["crit_mult"])
		t.near(goc, RulesData.get_default().p("st_chi_mang", -1.0), 0.0001, "hệ số chí mạng gốc đọc từ data")
		w.player.stats["crit_chance"] = 1.0   # ép chí mạng để đo hệ số
		w.player.stats["stand_steps"] = 1 << 30
		var e := K.dummy(w, w.player.pos + Vector2(0, -40))
		K.volley(w)
		K.steps_n(w, 15, InputFrame.new(Vector2(1, 0)))
		t.eq(int(e.hp_max - e.hp), roundi(10.0 * 1.3 * (goc + float(n) * st)), "Chí Mạng ×%d: đòn chí mạng × (%.2f + %d × %.2f)" % [n, goc, n, st])
	return true


## Xuyên Giáp `xuyen_khien`: xuyên vỏ Cua Đá (02 §7.2) — vỏ đóng không còn ×0,6 với người có Xuyên Giáp.
func test_xuyen_giap_xuyen_vo_cua_da(t: Object) -> bool:
	t.check(bool(_tp("kim_xuyen_giap")["xuyen_khien"]), "data: xuyen_khien = true")
	var vo := float(((RulesData.get_default().enemies["cua_da"] as Dictionary)["tham_so_ai"] as Dictionary).get("he_so_vo", 0.6))
	for co: bool in [false, true]:
		var w := K.arena(["kim_xuyen_giap"] if co else [])
		w.player.pos = Vector2(128, 300)
		w.player.stats["stand_steps"] = 1 << 30
		var cua := Spawner.make_enemy(w, "cua_da", Vector2(128, 260), false)
		cua.spawn_steps = 0
		cua.hp_max = 100000.0
		cua.hp = 100000.0
		cua.contact_damage = 0.0
		w.enemies.append(cua)
		var shell := cua.ai[0] as ShellAI
		shell.mode = ShellAI.Mode.BO
		shell.timer = 1 << 20      # giữ vỏ đóng (không giơ càng) suốt test
		shell.pinch_cd = 1 << 20
		t.near(w._target_factor(cua, cua.pos, 0), 1.0 if co else vo, 0.0001, "vỏ đóng: V = %s" % ("1 (Xuyên Giáp)" if co else str(vo)))
		K.volley(w)
		for i in 15:
			shell.timer = 1 << 20
			w.step(InputFrame.new())
			if cua.hp < cua.hp_max:
				break
		t.eq(shell.mode, ShellAI.Mode.BO, "lúc trúng vỏ vẫn đóng")
		t.eq(int(cua.hp_max - cua.hp), roundi(10.0 * 1.3 * (1.0 if co else vo)), "đạn trúng Cua Đá vỏ đóng: %s" % ("13 (xuyên vỏ)" if co else "13 × vỏ"))
	return true


## Ngọc Biển Đông `vo_so`: vỏ sò nhặt × (1 + 20%).
func test_ngoc_bien_vo_so_nhan_them_20(t: Object) -> bool:
	var w0 := K.arena()
	var w1 := K.arena([], ["tk_ngoc_bien"])
	t.near(w1.shell_mult() / w0.shell_mult(), 1.0 + float(_ttk("tk_ngoc_bien")["vo_so"]), 0.0001, "hệ số vỏ sò lúc nhặt × 1,2")
	return true


## Số chính xác: Nước Xoáy mỗi nhịp he_so ATK; Lửa Lan nổ he_so ATK + lan Cháy chay_giay; Rung Đất Choáng đúng `choang`;
## Chiêng Đồng tiếng chiêng Chậm đúng `cham_giay`; Trống Đồng đúng he_so ATK.
func test_so_chinh_xac_xoay_lua_lan_rung_dat_chieng_trong(t: Object) -> bool:
	var w := K.arena(["thuy_nuoc_xoay"])
	var victim := K.dummy(w, Vector2(128, 150), 1.0)
	K.dummy(w, Vector2(134, 150))
	w.kill_enemy(victim)
	var hits := _hit_events(K.steps_n(w, World.steps(1.6)), "thuy_nuoc_xoay")
	t.check(not hits.is_empty(), "xoáy có gây sát thương")
	for x in hits:
		t.eq(int(x["amount"]), roundi(10.0 * float(_tp("thuy_nuoc_xoay")["he_so"])), "Nước Xoáy mỗi nhịp 30% ATK")
	# Lửa Lan
	w = K.arena(["hoa_lua_lan"])
	var a := K.dummy(w, Vector2(128, 150), 50.0)
	var b := K.dummy(w, Vector2(148, 150))
	Status.apply_burn(w, a, 0.18, 2.0)
	w.take_events()
	w.kill_enemy(a)
	var no := _hit_events(w.take_events(), "hoa_lua_lan")
	t.eq(no.size(), 1, "nổ 1 lần")
	if no.size() == 1:
		t.eq(int(no[0]["amount"]), roundi(10.0 * float(_tp("hoa_lua_lan")["he_so"])), "Lửa Lan 80% ATK")
	t.eq(b.burn_steps, World.steps(float(_tp("hoa_lua_lan")["chay_giay"])), "lan Cháy chay_giay (2 s)")
	# Rung Đất
	w = K.arena(["tho_rung_dat"])
	var e := K.dummy(w, w.player.pos + Vector2(0, -30))
	w.player.stats["stand_steps"] = 1 << 30
	var choang := -1
	for s in World.steps(2.0):
		var ev := w.step(InputFrame.new())
		if not _hit_events(ev, "tho_rung_dat").is_empty():
			choang = e.stun_steps
			break
	t.eq(choang, World.steps(float(_tp("tho_rung_dat")["choang"])), "Rung Đất Choáng đúng 0,4 s")
	# Chiêng Đồng: tiếng chiêng mỗi 10 s → Chậm 30% trong cham_giay.
	w = K.arena([], ["tk_chieng_dong"])
	var q := K.dummy(w, w.player.pos + Vector2(0, -60))
	w.player.stats["stand_steps"] = 1 << 30
	q.stun_steps = 0
	var cd := _ttk("tk_chieng_dong")
	var cham_steps := -1
	for s in World.steps(float(cd["nhip"])) + 2:
		var ev := w.step(InputFrame.new())
		for x in ev:
			if x["type"] == Events.SKILL_PROC and str(x.get("id", "")) == "tk_chieng_dong" and cham_steps < 0:
				cham_steps = q.slow_steps
	t.near(q.slow, float(cd["cham"]), 0.0001, "tiếng chiêng Chậm 30%")
	t.eq(cham_steps, World.steps(float(cd["cham_giay"])), "Chậm cham_giay (2 s)")
	# Trống Đồng: đúng he_so × ATK (no_crit).
	w = K.arena([], ["tk_trong_dong"])
	var d := K.dummy(w, w.player.pos + Vector2(0, -50))
	w.player.stats["stand_steps"] = 1 << 30
	var trong := _hit_events(K.steps_n(w, World.steps(float(_ttk("tk_trong_dong")["nhip"]))), "tk_trong_dong")
	t.eq(trong.size(), 1, "1 sóng trống trong 6 s")
	t.eq(int(d.hp_max - d.hp), roundi(10.0 * float(_ttk("tk_trong_dong")["he_so"])), "Trống Đồng 200% ATK")
	return true


# ================================================================ Tiêu chí 2: Song Kỹ chỉ mở với cặp tương sinh

## Data có đúng 5 Song Kỹ, mỗi cặp liền kề của vòng tương sinh có đúng một.
func test_song_ky_data_dung_vong_tuong_sinh(t: Object) -> bool:
	var rules := RulesData.get_default()
	t.eq(rules.twin_order.size(), 5, "5 Song Kỹ")
	var seen := {}
	for i in SINH.size():
		var id := _song_ky_cua(rules, SINH[i], SINH[(i + 1) % SINH.size()])
		t.check(id != "", "%s sinh %s có Song Kỹ" % [SINH[i], SINH[(i + 1) % SINH.size()]])
		seen[id] = true
	t.eq(seen.size(), 5, "5 cặp tương sinh ↔ 5 Song Kỹ khác nhau")
	return true


## Cả 5 Song Kỹ: đủ hai hành → mở; chỉ một hành (kể cả 2 kỹ năng cùng hành) → không; thêm Trung tính → không.
func test_song_ky_ca_5_mo_khi_du_hai_hanh_khong_khi_mot(t: Object) -> bool:
	var rules := RulesData.get_default()
	var tr := _ky_nang_cua(rules, "trung_tinh")
	for i in SINH.size():
		var a := SINH[i]
		var b := SINH[(i + 1) % SINH.size()]
		var sk := _song_ky_cua(rules, a, b)
		var ka := _ky_nang_cua(rules, a)
		var kb := _ky_nang_cua(rules, b)
		t.eq(Skills.eligible_twins(rules, {ka: 1, kb: 1}), PackedStringArray([sk]), "%s + %s → %s" % [a, b, sk])
		t.eq(Skills.eligible_twins(rules, {kb: 1, ka: 1}), PackedStringArray([sk]), "%s + %s (thứ tự ngược) → %s" % [b, a, sk])
		t.eq(Skills.eligible_twins(rules, {ka: 1}), PackedStringArray(), "chỉ %s: chưa có %s" % [a, sk])
		t.eq(Skills.eligible_twins(rules, {kb: 1}), PackedStringArray(), "chỉ %s: chưa có %s" % [b, sk])
		t.eq(Skills.eligible_twins(rules, {ka: 1, _ky_nang_cua(rules, a, 1): 1}), PackedStringArray(), "2 kỹ năng cùng hành %s: không" % a)
		t.eq(Skills.eligible_twins(rules, {ka: 1, tr: 1}), PackedStringArray(), "%s + Trung tính: không" % a)
		t.eq(Skills.eligible_twins(rules, {ka: 1, sk: 1, kb: 1}), PackedStringArray(), "%s đã lấy: không ra lại" % sk)
		t.eq(Skills.completes_twin(rules, {ka: 1}, kb), sk, "thẻ %s khi đã có %s → \"→ Song Kỹ\" %s" % [kb, a, sk])
		# Rút thẻ: không đủ cặp thì Song Kỹ không bao giờ ra; đủ cặp thì ra.
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + i
		var ra_mot := 0
		var ra_du := 0
		for k in 400:
			if Skills.draw_offer(rules, {ka: 1}, [], rng).has(sk):
				ra_mot += 1
			if Skills.draw_offer(rules, {ka: 1, kb: 1}, [], rng).has(sk):
				ra_du += 1
		t.eq(ra_mot, 0, "chỉ %s: %s không ra thẻ (400 lần rút)" % [a, sk])
		t.check(ra_du > 0, "đủ %s + %s: %s ra thẻ (%d/400)" % [a, b, sk, ra_du])
	return true


## Cặp không tương sinh (tương khắc: cách một bước trên vòng) → không Song Kỹ nào.
func test_song_ky_cap_khong_tuong_sinh_khong_mo(t: Object) -> bool:
	var rules := RulesData.get_default()
	for i in SINH.size():
		var a := SINH[i]
		var c := SINH[(i + 2) % SINH.size()]
		t.eq(_song_ky_cua(rules, a, c), "", "data: không có Song Kỹ cho %s–%s" % [a, c])
		t.eq(Skills.eligible_twins(rules, {_ky_nang_cua(rules, a): 1, _ky_nang_cua(rules, c): 1}), PackedStringArray(), "%s + %s (khắc): không Song Kỹ" % [a, c])
		t.eq(Skills.completes_twin(rules, {_ky_nang_cua(rules, a): 1}, _ky_nang_cua(rules, c)), "", "%s + %s: thẻ không có dấu → Song Kỹ" % [a, c])
	return true


# ================================================================ Tiêu chí 4: rút thẻ theo bậc, đổi thẻ, trùm phụ

## tier_rates đọc đúng `ky_nang.json › ti_le_bac` (và theo data khi data đổi); Thiên Cơ lấy từ Thường.
func test_ti_le_bac_doc_tu_data(t: Object) -> bool:
	var f := FileAccess.open("res://assets/data/ky_nang.json", FileAccess.READ)
	var raw: Dictionary = (JSON.parse_string(f.get_as_text()) as Dictionary)["ti_le_bac"]
	var rules := RulesData.get_default()
	var r := Skills.tier_rates(rules)
	for k: String in ["thuong", "quy", "than"]:
		t.near(float(r[k]), float(raw[k]), 0.000001, "tier_rates.%s = data" % k)
	t.near(float(r["thuong"]) + float(r["quy"]) + float(r["than"]), 1.0, 0.000001, "tổng 100%")
	var r2 := Skills.tier_rates(rules, 0.04)
	t.near(float(r2["thuong"]), float(raw["thuong"]) - 0.04, 0.000001, "Thiên Cơ +4% lấy từ Thường")
	t.near(float(r2["than"]), float(raw["than"]) + 0.04, 0.000001, "Thiên Cơ +4% vào Thần")
	t.near(float(r2["quy"]), float(raw["quy"]), 0.000001, "Quý giữ nguyên")
	var custom := RulesData.load_dir(RulesData.DATA_DIR)
	custom.skill_meta["ti_le_bac"] = {"thuong": 0.2, "quy": 0.3, "than": 0.5}
	t.near(float(Skills.tier_rates(custom)["than"]), 0.5, 0.000001, "đổi data → tỉ lệ đổi theo (không viết cứng)")
	return true


## Phân bố bậc trên MỌI ô (đủ 5 hành nên bậc Thần không cạn): khớp ti_le_bac trong ±1,5 điểm; 3 thẻ luôn khác nhau.
## Data giả 20/30/50 cũng ra đúng 20/30/50 (bộ rút đọc data, không viết cứng 62/30/8).
func test_rut_the_theo_bac_moi_o_khop_data(t: Object) -> bool:
	var custom := RulesData.load_dir(RulesData.DATA_DIR)
	custom.skill_meta["ti_le_bac"] = {"thuong": 0.2, "quy": 0.3, "than": 0.5}
	for rules: RulesData in [RulesData.get_default(), custom]:
		var rates := Skills.tier_rates(rules)
		var owned := _du_5_hanh(rules)
		var rng := RandomNumberGenerator.new()
		rng.seed = 2026
		var cnt := {"thuong": 0, "quy": 0, "than": 0}
		var trung := 0
		var n := 6000
		for i in n:
			var o := Skills.draw_offer(rules, owned, [], rng)
			if o[0] == o[1] or o[1] == o[2] or o[0] == o[2]:
				trung += 1
			for id in o:
				var tier := Skills.tier_of(rules, id)
				cnt[tier] = int(cnt[tier]) + 1
		for k: String in cnt:
			t.near(float(cnt[k]) / float(3 * n), float(rates[k]), 0.015, "bậc %s: %.1f%% (đo %.1f%%)" % [k, 100.0 * float(rates[k]), 100.0 * float(cnt[k]) / float(3 * n)])
		t.eq(trung, 0, "3 thẻ luôn khác nhau")
	return true


## Trong một bậc rút theo `trong_so`: trọng số 0 không bao giờ ra; trọng số ×4 ra ≈ ×4.
func test_rut_trong_bac_theo_trong_so(t: Object) -> bool:
	var rules := RulesData.load_dir(RulesData.DATA_DIR)
	var thuong := PackedStringArray()
	for id in Skills.pool(rules, {}, []):
		if Skills.tier_of(rules, id) == "thuong":
			thuong.append(id)
	var nang := thuong[0]
	var khong := thuong[1]
	(rules.skills[nang] as Dictionary)["trong_so"] = 40
	(rules.skills[khong] as Dictionary)["trong_so"] = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var dem := {}
	var n := 20000
	for i in n:
		var id := Skills.draw_offer(rules, {}, [], rng, 1, {"tier_only": "thuong"})[0]
		dem[id] = int(dem.get(id, 0)) + 1
	t.eq(int(dem.get(khong, 0)), 0, "trong_so 0: %s không ra" % khong)
	var tong := 40.0 + 10.0 * float(thuong.size() - 2)
	t.near(float(dem.get(nang, 0)) / float(n), 40.0 / tong, 0.015, "trong_so 40: %s ra %.1f%%" % [nang, 100.0 * 40.0 / tong])
	t.near(float(dem.get(thuong[2], 0)) / float(n), 10.0 / tong, 0.01, "trong_so 10: %s ra %.1f%%" % [thuong[2], 100.0 * 10.0 / tong])
	return true


## Trùm phụ (min_tier quy) với data thật: cả 3 thẻ Quý trở lên, khác nhau; Thần chiếm than / (quy + than) (Thường bị bỏ khỏi vòng rút bậc).
func test_trum_phu_ba_the_quy_tro_len_data_that(t: Object) -> bool:
	var rules := RulesData.get_default()
	var rates := Skills.tier_rates(rules)
	var owned := _du_5_hanh(rules)
	var rng := RandomNumberGenerator.new()
	rng.seed = 10
	var thuong := 0
	var than := 0
	var trung := 0
	var n := 4000
	for i in n:
		var o := Skills.draw_offer(rules, owned, [], rng, 3, {"min_tier": "quy"})
		if o.size() != 3:
			t.eq(o.size(), 3, "3 thẻ")
			continue
		if o[0] == o[1] or o[1] == o[2] or o[0] == o[2]:
			trung += 1
		for id in o:
			match Skills.tier_of(rules, id):
				"thuong", "":
					thuong += 1
				"than":
					than += 1
	t.eq(thuong, 0, "trùm phụ: không thẻ Thường / Hồi 15%")
	t.eq(trung, 0, "3 thẻ khác nhau")
	var expect := float(rates["than"]) / (float(rates["quy"]) + float(rates["than"]))
	t.near(float(than) / float(3 * n), expect, 0.015, "Thần ≈ %.1f%% các ô trùm phụ" % (100.0 * expect))
	return true


## Trùm phụ thật (phòng 10, data mặc định): hạ trùm → thẻ Quý trở lên; đổi thẻ rút lại cả 3 và vẫn Quý trở lên.
func test_trum_phu_that_phong_10_va_doi_the_giu_bac(t: Object) -> bool:
	var rules := RulesData.get_default()
	var w := M1.world_at(10, rules)
	t.eq(w.room.room_type, "phu", "phòng 10 là trùm phụ")
	var boss := w.get_boss()
	t.check(boss != null, "có trùm phụ")
	if boss == null:
		return true
	var guard := 0
	while not w.is_awaiting() and guard < 3000:
		if boss.alive:
			M1.kill_now(w, boss)
		w.step(InputFrame.new())
		guard += 1
	t.eq(w.awaiting_kind, RunDecision.CARD, "hạ trùm phụ → chọn thẻ")
	if w.awaiting_kind != RunDecision.CARD:
		return true
	var offer: PackedStringArray = w.awaiting_options
	t.eq(offer.size(), 3, "3 thẻ")
	for id in offer:
		t.check(Skills.tier_of(rules, id) in ["quy", "than"], "thẻ trùm phụ bậc Quý trở lên (%s)" % id)
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "free")), "đổi thẻ miễn phí")
	var moi: PackedStringArray = w.awaiting_options
	t.eq(moi.size(), 3, "đổi thẻ: lại 3 thẻ")
	for id in moi:
		t.check(Skills.tier_of(rules, id) in ["quy", "than"], "sau đổi vẫn Quý trở lên (%s)" % id)
	return true


## Đổi thẻ (02 §7.1, §14): miễn phí trước (gốc từ data), rồi dự trữ, rồi đúng 1 lượt trả phí; tối đa `doi_the/toi_da` (4) mỗi lượt —
## lượt miễn phí thừa quá 4 thì mất; mỗi lần đổi rút lại cả bộ thẻ.
func test_doi_the_thu_tu_va_toi_da_4(t: Object) -> bool:
	var rules := RulesData.get_default()
	var toi_da := int(RulesData.num(rules.player, "doi_the/toi_da", -1.0))
	t.eq(toi_da, 4, "data: tối đa 4 lần đổi (02 §14)")
	var w := M1.sandbox()
	t.eq(w.state.rerolls_free, int(RulesData.num(rules.player, "doi_the/mien_phi_goc", -1.0)), "lượt miễn phí gốc = data (1)")
	w.strict = false
	w.state.rerolls_free = 6   # nhiều hơn trần: phần thừa phải mất
	w.offer_cards()
	var bo: Array = [w.awaiting_options]
	for i in toi_da:
		t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "free")), "đổi miễn phí lần %d" % (i + 1))
		bo.append(w.awaiting_options)
	t.check(not w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "free")), "lần 5: hết (tối đa 4), dù còn lượt miễn phí")
	t.check(not w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "ad")), "lần 5 trả phí cũng không")
	t.eq(w.state.rerolls_used, 4, "đã đổi 4 lần")
	var khac := 0
	for i in range(1, bo.size()):
		if bo[i] != bo[i - 1]:
			khac += 1
	t.check(khac >= 3, "đổi thẻ rút lại bộ mới (%d/4 bộ khác bộ trước)" % khac)
	# Thứ tự: miễn phí → dự trữ → trả phí 1 lần.
	w = M1.sandbox()
	w.strict = false
	w.state.rerolls_free = 1
	w.state.rerolls_reserve = 1
	w.offer_cards()
	t.check(not w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "ad")), "còn miễn phí: chưa được trả phí")
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "free")), "miễn phí")
	t.eq(w.state.rerolls_reserve, 1, "chưa đụng dự trữ khi còn miễn phí")
	t.check(not w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "gem")), "còn dự trữ: chưa được trả phí")
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "free")), "dùng dự trữ")
	t.eq(w.state.rerolls_reserve_used, 1, "dự trữ trừ khi thật dùng")
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "gem")), "1 lượt trả phí")
	t.check(not w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "ad")), "lượt trả phí thứ hai: không")
	return true


# ================================================================ Tiêu chí 5: Miếu

## Miếu: lựa chọn "heal" hồi đúng 40% máu tối đa (02 §1.1, data `mieu/hoi_mau`), kể cả khi máu tối đa đã tăng.
func test_mieu_hoi_40_phan_tram_mau_toi_da(t: Object) -> bool:
	var rules := RulesData.get_default()
	t.near(rules.p("mieu/hoi_mau", -1.0), 0.4, 0.000001, "data: Miếu hồi 40% (02 §1.1)")
	for relic: String in ["", "tk_vay_rong"]:
		var w := M1.sandbox()
		w.strict = true
		if relic != "":
			w.gain_relic(relic)
		w.player.hp = 10
		w.begin_shrine()
		t.eq(w.awaiting_kind, RunDecision.SHRINE, "đang ở Miếu")
		var opts: PackedStringArray = w.awaiting_options
		t.eq(opts[0], "heal", "lựa chọn 1: hồi máu")
		t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.SHRINE, "heal")), "chọn hồi máu")
		t.eq(w.player.hp, 10 + roundi(0.4 * float(w.player.hp_max)), "hồi 40%% của %d" % w.player.hp_max)
		t.check(not w.is_awaiting(), "xong Miếu")
		t.check(w.state.relics.size() == (0 if relic == "" else 1), "chọn hồi máu thì không nhận Thần khí")
	# Hồi không vượt máu tối đa.
	var w2 := M1.sandbox()
	w2.player.hp = w2.player.hp_max - 5
	w2.begin_shrine()
	w2.apply_decision(RunDecision.new(w2.step_index, RunDecision.SHRINE, "heal"))
	t.eq(w2.player.hp, w2.player.hp_max, "hồi không quá máu tối đa")
	return true


## Miếu: lựa chọn Thần khí luôn là cái chưa có — với mọi tập đã có (2⁵ tập) × nhiều seed; đủ 5 thì chỉ còn hồi máu.
## Chọn "relic" thì nhận đúng Thần khí đã bày và hiệu ứng áp ngay.
func test_mieu_than_khi_chua_co_khong_bao_gio_bay_cai_da_co(t: Object) -> bool:
	var rules := RulesData.get_default()
	var all: Array = Array(rules.relic_order)
	t.eq(all.size(), 5, "5 Thần khí")
	for mask in 1 << all.size():
		var owned: Array = []
		for i in all.size():
			if mask & (1 << i):
				owned.append(all[i])
		var thay := {}
		for s in 12:
			var w := M1.sandbox(1 + s)
			w.strict = true
			for id: String in owned:
				w.gain_relic(id)
			w.begin_shrine()
			var opts: PackedStringArray = w.awaiting_options
			if owned.size() == all.size():
				t.eq(opts, PackedStringArray(["heal"]), "đủ 5 Thần khí: Miếu chỉ còn hồi máu")
				t.check(not w.apply_decision(RunDecision.new(w.step_index, RunDecision.SHRINE, "relic")), "đủ 5: chọn Thần khí bị từ chối (strict)")
				break
			t.eq(opts.size(), 2, "hồi máu hoặc 1 Thần khí")
			if opts.size() < 2:
				continue
			t.check(rules.relics.has(opts[1]), "lựa chọn 2 là Thần khí có trong data")
			t.check(not owned.has(opts[1]), "không bày Thần khí đã có (%s, đã có %s)" % [opts[1], str(owned)])
			thay[opts[1]] = true
		if owned.size() == all.size() - 1:
			t.eq(thay.size(), 1, "còn 1 Thần khí chưa có → luôn là nó")
	# Chọn Thần khí: nhận đúng cái đã bày, áp hiệu ứng (Vảy Rồng Mẹ: +20 máu tối đa).
	var w := M1.sandbox(3)
	w.strict = true
	for id: String in all:
		if id != "tk_vay_rong":
			w.gain_relic(id)
	var hp0 := w.player.hp_max
	w.begin_shrine()
	t.eq((w.awaiting_options as PackedStringArray)[1], "tk_vay_rong", "chỉ còn Vảy Rồng Mẹ")
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.SHRINE, "relic")), "chọn Thần khí")
	t.check(w.has_relic("tk_vay_rong"), "đã nhận Vảy Rồng Mẹ")
	t.eq(w.player.hp_max, hp0 + int(_ttk("tk_vay_rong")["mau_toi_da"]), "hiệu ứng áp ngay: +20 máu tối đa")
	return true
