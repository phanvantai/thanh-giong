extends RefCounted
## Test lõi M1 (luồng A): Chain, Long Khí + Hóa Rồng đầy đủ (02 §3), rút thẻ theo bậc + Song Kỹ + đổi thẻ (02 §7.1, §7.4),
## Miếu + Thần khí (02 §1.1, §7.5), trùm phụ / trùm (phòng 10, 20: cửa, thanh máu, pha), vỏ sò rơi/nhặt (04 §2.1),
## Tinh Anh (02 §8), trạng thái (02 §4.4), sự kiện cảm giác đánh (02 §12), cờ kiểm thử go_loi, ScriptInput hold/idle.

const CORE := "res://tests/test_core.gd"


# ---------------------------------------------------------------- tiện ích

static func header(seed_v: int, extra: Dictionary = {}) -> Dictionary:
	var T: GDScript = load(CORE)
	return T.call("header", seed_v, extra)


static func sandbox(seed_v: int = 1, extra: Dictionary = {}) -> World:
	var T: GDScript = load(CORE)
	return T.call("sandbox", seed_v, extra)


static func dummy(w: World, p: Vector2, hp: float) -> Enemy:
	var T: GDScript = load(CORE)
	return T.call("dummy", w, p, hp)


static func count_type(events: Array[Dictionary], type: String) -> int:
	var n := 0
	for e in events:
		if e["type"] == type:
			n += 1
	return n


static func first_of(events: Array[Dictionary], type: String) -> Dictionary:
	for e in events:
		if e["type"] == type:
			return e
	return {}


static func idle() -> InputFrame:
	return InputFrame.new()


## Bản dữ liệu riêng (không đụng RulesData.get_default()) có thêm trùm / Thần khí / Song Kỹ giả để test luật lõi
## độc lập với tiến độ của luồng B/C.
static func custom_rules() -> RulesData:
	var r := RulesData.load_dir(RulesData.DATA_DIR)
	# Trùm giả có id riêng (không có src/core/boss/<id>.gd của luồng B → AI lớp nền, trùm đứng yên).
	var ch: Dictionary = r.chapter(5).duplicate(true)
	ch["trum_phu"] = "trum_thu_phu"
	ch["trum"] = "trum_thu"
	r.chapters[5] = ch
	r.bosses["trum_thu_phu"] = {"id": "trum_thu_phu", "mau": 1200, "nguong_pha": [],
		"manh": [{"id": "dau", "loai": "chinh", "hb": 10, "he_so_nhan": 1.0, "cham": 12}]}
	r.bosses["trum_thu"] = {"id": "trum_thu", "mau": 7500, "nguong_pha": [0.66, 0.33], "ten_pha": [null, "pha_ngu_tinh_2", "pha_ngu_tinh_3"],
		"manh": [{"id": "dau", "loai": "chinh", "hb": 16, "he_so_nhan": 1.0, "cham": 14}]}
	r.relics.clear()
	r.relic_order.clear()
	for id: String in ["tk_vay_rong", "tk_trong_dong"]:
		r.relics[id] = {"id": id, "tham_so": {}}
		r.relic_order.append(id)
	r.twins.clear()
	r.twin_order.clear()
	r.twins["sk_kim_thuy"] = {"id": "sk_kim_thuy", "cap": ["kim", "thuy"], "tham_so": {}}
	r.twin_order.append("sk_kim_thuy")
	return r


static func world_at(room: int, rules: RulesData, extra_debug: Dictionary = {}, extra: Dictionary = {}) -> World:
	var dbg := {"phong_dau": room}
	dbg.merge(extra_debug, true)
	var h := header(7, extra)
	h["go_loi"] = dbg
	var w := World.new()
	w.strict = true
	w.start(h, rules)
	return w


## Giết trùm ngay (đạn không cần): đặt máu 1 rồi gây 1 sát thương.
static func kill_now(w: World, e: Enemy) -> void:
	e.spawn_steps = 0
	e.invuln_steps = 0
	e.hp = 1.0
	w.damage_enemy(e, 5.0, false, "test", e.pos)


# ---------------------------------------------------------------- Chain

func test_chain_follows_trail(t: Object) -> bool:
	var c := Chain.make(4, Vector2(100, 100), Vector2.DOWN, 10.0, 6.0)
	t.eq(c.size(), 4, "4 đốt")
	t.near(c.pos[3].y, 130.0, 0.01, "xếp thẳng: đốt cuối cách đầu 30 px")
	for i in 20:
		c.move_head(Vector2(100, 100 - (i + 1) * 2.0))   # đi lên 40 px
	t.near(c.pos[0].y, 60.0, 0.01, "đầu ở chỗ mới")
	for i in range(1, 4):
		t.near(c.pos[i - 1].distance_to(c.pos[i]), 10.0, 0.05, "đốt %d cách đốt trước 10 px" % i)
	for i in 10:
		c.move_head(Vector2(100 + (i + 1) * 2.0, 60))      # rẽ phải 20 px
	t.near(c.pos[0].x, 120.0, 0.01, "đầu rẽ phải")
	t.near(c.pos[1].x, 110.0, 0.05, "đốt 1 theo vết (còn trên đoạn ngang)")
	t.near(c.pos[2].x, 100.0, 0.05, "đốt 2 ở góc rẽ")
	t.near(c.pos[2].y, 60.0, 0.05, "đốt 2 ở góc rẽ (y)")
	t.near(c.pos[3].y, 70.0, 0.05, "đốt 3 còn trên đoạn dọc — bám vết chứ không cắt góc")
	t.eq(c.overlap(Vector2(110, 66), 2.0), 1, "overlap: đốt gần nhất chạm")
	t.eq(c.overlap(Vector2(200, 200), 2.0), -1, "overlap: xa thì -1")
	c.enabled[1] = 0
	t.eq(c.overlap(Vector2(110, 66), 2.0), -1, "đốt tắt không có hitbox")
	t.eq(c.nearest(Vector2(111, 60)), 0, "nearest bỏ đốt tắt (đốt 1 gần hơn nhưng đang tắt)")
	t.check(c.trail.size() < 40, "vết được cắt gọn (%d điểm)" % c.trail.size())
	var parts := [{"id": "dau", "loai": "dau", "hb": 12, "cham": 12}, {"id": "than", "loai": "chinh", "hb": 8, "he_so_nhan": 1.0, "cham": 8},
		{"id": "duoi", "loai": "duoi", "hb": 8, "khoang": 14, "cham": 0}]
	var b := Chain.from_parts(parts, Vector2(50, 50), Vector2.RIGHT, 1.25)
	t.eq(b.main_index, 1, "mảnh chính = loai chinh")
	t.near(b.factor[0], 0.5, 0.0001, "mảnh không chính mặc định ×0,5")
	t.near(b.factor[1], 1.0, 0.0001, "mảnh chính ×1")
	t.near(b.gap[1], 20.0, 0.0001, "khoảng mặc định = hb trước + hb này")
	t.near(b.gap[2], 14.0, 0.0001, "khoang ghi đè")
	t.near(b.contact[0], 15.0, 0.0001, "cham × hệ số độ khó")
	return true


# ---------------------------------------------------------------- Long Khí

## Đầu đi chậm (< TRAIL_MIN_STEP mỗi bước: Chậm, rồng hãm tới đích, trùm trườn) vẫn bám vết, không cắt chéo góc rẽ.
func test_chain_follows_trail_slow(t: Object) -> bool:
	for v: float in [0.4, 0.2, 2.0]:
		var c := Chain.make(4, Vector2(100, 100), Vector2.DOWN, 10.0, 6.0)
		var n := roundi(20.0 / v)
		for i in n:
			c.move_head(Vector2(100, 100 - (i + 1) * v))    # đi lên 20 px
		for i in n:
			c.move_head(Vector2(100 + (i + 1) * v, 80))     # rẽ phải 20 px
		for i in 30:
			c.move_head(Vector2(120, 80))                   # đứng yên: không phình vết
		var want := [Vector2(120, 80), Vector2(110, 80), Vector2(100, 80), Vector2(100, 90)]
		for i in 4:
			t.near(c.pos[i].distance_to(want[i]), 0.0, 0.51, "%.1f px/bước: đốt %d ở %s (được %s)" % [v, i, want[i], c.pos[i]])
		t.check(c.trail.size() <= 2 + roundi(c.total_length() / Chain.TRAIL_MIN_STEP) + 2, "%.1f px/bước: vết gọn (%d điểm)" % [v, c.trail.size()])
	return true


func test_long_khi_sources_and_mult(t: Object) -> bool:
	var w := sandbox()
	var e := dummy(w, w.player.pos + Vector2(0, -60), 100000.0)
	w.player.stats["lk_mult"] = 2.1
	for i in 60:
		w.step(idle())
	t.check(w.player.long_khi > 3.0 and w.player.long_khi <= 2.1 * 3.0 + 0.01, "+3/s × (1 + Σ%%nhanh) khi tự đánh (%.2f)" % w.player.long_khi)
	w.player.long_khi = 0.0
	e.elite = true
	w.kill_enemy(e)
	t.near(w.player.long_khi, 4.0 * 2.1, 0.001, "+4 mỗi Tinh Anh × lk_mult")
	w.player.long_khi = 50.0
	w.player.state = Player.State.DRAGON
	w.player.add_long_khi(w, 10.0)
	t.near(w.player.long_khi, 50.0, 0.001, "không tích khi đang Hóa Rồng (02 §14)")
	return true


func test_dragon_body_damage_wave_and_bullets(t: Object) -> bool:
	var w := sandbox()
	var p := w.player
	var near := dummy(w, p.pos + Vector2(0, -12), 100000.0)
	var mid := dummy(w, p.pos + Vector2(0, -36), 100000.0)   # 36 px: ngoài thân lúc đầu
	var far := dummy(w, p.pos + Vector2(0, -200), 100000.0)
	p.long_khi = 100.0
	w.spawn_enemy_bullet(p.pos + Vector2(10, 0), Vector2.ZERO, 3.0, 8.0)
	w.spawn_enemy_bullet(p.pos + Vector2(60, 0), Vector2.ZERO, 3.0, 8.0)
	w.take_events()
	var ev := w.step(InputFrame.new(Vector2.ZERO, true))
	var st := first_of(ev, Events.DRAGON_STARTED)
	t.check(not st.is_empty(), "DRAGON_STARTED")
	t.near(float(st.get("seconds", 0.0)), 3.0, 0.001, "thời lượng 3,0 s (chơi thử M1 lượt 2: 2,0 s thiếu cao trào)")
	t.check(p.dragon_chain != null and p.dragon_chain.size() == 4, "thân rồng 4 đốt")
	# Bước đầu: rồng đã chạy một lần (bước kích hoạt), các bước sau đứng yên để đo nhịp.
	var hits_near := 0
	var amounts := {}
	var bullets_cleared := 0
	var steps_alive := 0
	for i in 200:
		ev = w.step(InputFrame.new(Vector2(0.0001, 0)))  # chạm cần rất nhẹ (trong vùng chết của lượng tử) → coi là lái 0
		if p.state != Player.State.DRAGON and count_type(ev, Events.DRAGON_ENDED) == 0:
			break
		steps_alive += 1
		for e in ev:
			if e["type"] == Events.ENEMY_HIT and int(e["uid"]) == near.uid and e["source"] == LongKhi.SRC_DRAGON:
				hits_near += 1
				amounts[int(e["amount"])] = true
			if e["type"] == Events.BULLETS_CLEARED and str(e.get("reason", "")) == LongKhi.SRC_DRAGON:
				bullets_cleared += int(e["count"])
		if count_type(ev, Events.DRAGON_ENDED) > 0:
			var wave := first_of(ev, Events.DRAGON_WAVE)
			t.check(not wave.is_empty(), "kết thúc bằng sóng nước")
			t.near(float(wave.get("radius", 0.0)), 64.0, 0.001, "sóng bán kính 64 (Cú Đáp Rồng)")
			t.eq(wave.get("pos", Vector2.INF), p.pos, "sóng nổ ở chỗ đáp")
			var wave_hits := {}
			for e2 in ev:
				if e2["type"] == Events.ENEMY_HIT and e2["source"] == LongKhi.SRC_WAVE:
					wave_hits[int(e2["uid"])] = int(e2["amount"])
			t.eq(int(wave_hits.get(near.uid, 0)), 40, "sóng 400% ATK (10 × 4) lên quái gần")
			t.check(not wave_hits.has(far.uid), "quái xa 200 px không trúng sóng")
			t.eq(p.invuln_steps, 90, "+1,0 s bất tử sau Hóa Rồng + 0,5 s sau khi đáp (02 §3, chơi thử M1 lượt 1 + lượt 4)")
			break
	t.eq(amounts.keys(), [15], "chạm thân: 150% ATK = 15, không chí mạng")
	t.check(hits_near >= 11 and hits_near <= 13, "mỗi 0,25 s một lần mỗi quái trong 3 s (%d lần)" % hits_near)
	t.eq(bullets_cleared, 1, "xóa đạn trong 16 px quanh đầu (viên cách 60 px còn)")
	t.check(mid.hp < mid.hp_max, "quái 36 px bị sóng/thân trúng")
	t.eq(far.hp, far.hp_max, "quái xa 200 px không bị gì (rồng tự lao vào cụm gần nhất, không lao sang quái lẻ)")
	t.eq(p.long_khi, 0.0, "Long Khí từ 0 sau khi hóa")
	return true


## "Cú Đáp Rồng" (đề xuất lượt 3 story 001, T1): sóng cuối nổ ở chỗ đáp, bán kính 64 px — quái cách 50 px trúng, đạn địch cách 30 px bị xóa.
func test_dragon_land_wave_hits_and_clears(t: Object) -> bool:
	var w := sandbox()
	var p := w.player
	var spot := Grid.cell_center(Vector2i(Grid.W / 2, Grid.H / 2))   # giữa sân trống: an toàn, không góc → không dời, sóng nổ đúng chỗ này
	p.pos = spot
	var foe := dummy(w, spot + Vector2(50, 0), 100000.0)
	w.spawn_enemy_bullet(spot + Vector2(0, 30), Vector2.ZERO, 3.0, 8.0)
	p.state = Player.State.DRAGON
	p.dragon_steps = 1
	p.dragon_chain = Chain.make(4, spot, Vector2.UP, 10.0, 14.0)
	w.take_events()
	LongKhi.end_dragon(w, p, true)
	var ev := w.take_events()
	var wave := first_of(ev, Events.DRAGON_WAVE)
	t.check(not wave.is_empty(), "có sóng")
	t.eq(p.pos, spot, "không dời (chỗ hết rồng đã an toàn)")
	t.eq(wave.get("pos", Vector2.INF), p.pos, "sóng ở chỗ đáp")
	var hit := 0
	var cleared := 0
	for e in ev:
		if e["type"] == Events.ENEMY_HIT and int(e["uid"]) == foe.uid and e["source"] == LongKhi.SRC_WAVE:
			hit = int(e["amount"])
		if e["type"] == Events.BULLETS_CLEARED and str(e.get("reason", "")) == LongKhi.SRC_WAVE:
			cleared += int(e["count"])
	t.eq(hit, 40, "quái cách 50 px trúng sóng 64 px: 400% ATK (10 × 4)")
	t.eq(cleared, 1, "đạn địch cách 30 px bị sóng xóa")
	t.eq(w.enemy_bullets.count, 0, "không còn đạn địch")
	t.near(foe.pos.distance_to(spot), 74.0, 0.01, "sóng đẩy quái thường ra 24 px (`long_khi.song_day_lui`): 50 → 74 px")
	return true


## Lượt 4 story 001: phòng có trùm, chỗ đáp cách đầu ≥ 96 px nên sóng 64 px hụt — có trùm thì bán kính `long_khi.song_ban_kinh_trum`
## (120 px): đầu trùm cách 100 px vẫn trúng sóng; trùm không bị đẩy lùi.
func test_dragon_land_wave_reaches_boss_head(t: Object) -> bool:
	var w := sandbox()
	var p := w.player
	var spot := Grid.cell_center(Vector2i(Grid.W / 2, Grid.H / 2))
	var boss := dummy(w, spot + Vector2(100, 0), 100000.0)
	boss.boss = true
	w.boss_uid = boss.uid
	var boss_at := boss.pos
	p.pos = spot
	p.state = Player.State.DRAGON
	p.dragon_steps = 1
	p.dragon_chain = Chain.make(4, spot, Vector2.UP, 10.0, 14.0)
	w.take_events()
	LongKhi.end_dragon(w, p, true)
	var ev := w.take_events()
	var wave := first_of(ev, Events.DRAGON_WAVE)
	t.near(float(wave.get("radius", 0.0)), 120.0, 0.001, "có trùm: sóng 120 px (`long_khi.song_ban_kinh_trum`)")
	t.check(p.pos.distance_to(boss.pos) <= 120.0 + boss.radius, "chỗ đáp trong tầm sóng tới đầu trùm (%.1f px)" % p.pos.distance_to(boss.pos))
	var hit := 0
	for e in ev:
		if e["type"] == Events.ENEMY_HIT and int(e["uid"]) == boss.uid and e["source"] == LongKhi.SRC_WAVE:
			hit = int(e["amount"])
	t.check(hit > 0, "đầu trùm cách 100 px trúng sóng (%d)" % hit)
	t.eq(boss.pos, boss_at, "trùm không bị sóng đẩy lùi")
	return true


func test_dragon_auto_steer_and_walls(t: Object) -> bool:
	var w := sandbox()
	var p := w.player
	var a := dummy(w, Vector2(60, 100), 100000.0)
	dummy(w, Vector2(70, 104), 100000.0)
	dummy(w, Vector2(64, 92), 100000.0)
	var lone := dummy(w, Vector2(200, 300), 100000.0)
	p.long_khi = 100.0
	w.step(InputFrame.new(Vector2.ZERO, true))
	var start_d := p.pos.distance_to(a.pos)
	for i in 30:
		w.step(idle())
	t.check(p.pos.distance_to(a.pos) < start_d - 40.0, "không lái → tự lao về cụm 3 quái (%.0f → %.0f px)" % [start_d, p.pos.distance_to(a.pos)])
	t.eq(lone.hp, lone.hp_max, "bỏ quái lẻ")
	# Lái vào tường: không xuyên.
	for i in 60:
		w.step(InputFrame.new(Vector2.LEFT))
	t.check(p.pos.x >= Grid.TILE + 4.9, "trượt dọc tường, không xuyên tường (x = %.1f)" % p.pos.x)
	return true


func test_dragon_auto_setting(t: Object) -> bool:
	var w := sandbox(1, {"cai_dat_luat": {"hoa_rong_tu_dong": true, "luot_dau_tien": false}})
	var p := w.player
	dummy(w, p.pos + Vector2(-40, -40), 100000.0)
	dummy(w, p.pos + Vector2(40, -40), 100000.0)
	p.long_khi = 100.0
	w.step(InputFrame.new(Vector2.RIGHT))
	t.check(p.state != Player.State.DRAGON, "2 quái trong 96 px → chưa tự hóa")
	dummy(w, p.pos + Vector2(0, -50), 100000.0)
	var ev := w.step(InputFrame.new(Vector2.RIGHT))
	t.eq(count_type(ev, Events.DRAGON_STARTED), 1, "≥ 3 quái trong 96 px → tự Hóa Rồng")
	var w2 := sandbox(1)
	dummy(w2, w2.player.pos + Vector2(0, -40), 1000.0)
	dummy(w2, w2.player.pos + Vector2(10, -40), 1000.0)
	dummy(w2, w2.player.pos + Vector2(-10, -40), 1000.0)
	w2.player.long_khi = 100.0
	w2.step(idle())
	t.check(w2.player.state != Player.State.DRAGON, "tắt cài đặt → không tự hóa")
	return true


func test_boss_room_long_khi_floor(t: Object) -> bool:
	var rules := custom_rules()
	var w := world_at(10, rules, {"long_khi": 20})
	t.near(w.player.long_khi, 50.0, 0.0001, "vào phòng trùm phụ: Long Khí = max(hiện tại, 50)")
	var w2 := world_at(10, rules, {"long_khi": 80})
	t.near(w2.player.long_khi, 80.0, 0.0001, "đang hơn 50 thì giữ")
	return true


# ---------------------------------------------------------------- Rút thẻ

func test_tier_distribution(t: Object) -> bool:
	var rules := custom_rules()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var owned := {"kim_da_tia": 1, "thuy_song_cham": 1}   # đủ cặp Kim–Thủy → Song Kỹ Mưa Bạc đủ điều kiện
	var n := 10000
	var cnt := {"thuong": 0, "quy": 0, "than": 0}
	var dup := 0
	for i in n:
		var offer := Skills.draw_offer(rules, owned, [], rng)
		var tier := Skills.tier_of(rules, offer[0])
		cnt[tier] = int(cnt[tier]) + 1
		if offer[0] == offer[1] or offer[1] == offer[2] or offer[0] == offer[2]:
			dup += 1
	t.near(float(cnt["thuong"]) / n, 0.62, 0.02, "ô đầu: Thường 62% ±2%")
	t.near(float(cnt["quy"]) / n, 0.30, 0.02, "ô đầu: Quý 30% ±2%")
	t.near(float(cnt["than"]) / n, 0.08, 0.02, "ô đầu: Thần 8% ±2%")
	t.eq(dup, 0, "3 thẻ luôn khác nhau")
	# Không có Song Kỹ đủ điều kiện → ô Thần rút bậc Quý.
	var cnt2 := {"thuong": 0, "quy": 0, "than": 0}
	for i in n:
		var offer2 := Skills.draw_offer(rules, {}, [], rng)
		var tier2 := Skills.tier_of(rules, offer2[0])
		cnt2[tier2] = int(cnt2[tier2]) + 1
	t.eq(int(cnt2["than"]), 0, "không Song Kỹ nào đủ → không có thẻ Thần")
	t.near(float(cnt2["quy"]) / n, 0.38, 0.02, "ô Thần chuyển sang Quý (30% + 8%)")
	return true


func test_min_tier_guarantee_and_twins(t: Object) -> bool:
	var rules := custom_rules()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var low_tier := 0
	for i in 500:
		for id in Skills.draw_offer(rules, {}, [], rng, 3, {"min_tier": "quy"}):
			if Skills.tier_of(rules, id) == "thuong":
				low_tier += 1
	t.eq(low_tier, 0, "trùm phụ: không có thẻ Thường")
	var thuong_only := 0
	for i in 2000:
		var o := Skills.draw_offer(rules, {}, [], rng, 3, {"guarantee_quy": true})
		var any := false
		for id in o:
			if Skills.tier_of(rules, id) != "thuong":
				any = true
		if not any:
			thuong_only += 1
	t.eq(thuong_only, 0, "lượt đầu, phòng 2: luôn ≥ 1 thẻ Quý")
	t.eq(Skills.eligible_twins(rules, {"kim_da_tia": 1}), PackedStringArray(), "mới có Kim → chưa đủ Song Kỹ")
	t.eq(Skills.completes_twin(rules, {"kim_da_tia": 1}, "thuy_song_cham"), "sk_kim_thuy", "lấy thẻ Thủy sẽ đủ cặp → dấu '→ Song Kỹ'")
	t.eq(Skills.completes_twin(rules, {"kim_da_tia": 1}, "hoa_hoa_khi"), "", "thẻ khác hành không nối")
	t.eq(Skills.eligible_twins(rules, {"kim_da_tia": 1, "thuy_song_cham": 1, "sk_kim_thuy": 1}), PackedStringArray(), "Song Kỹ lấy 1 lần")
	# Bể Quý hết → trùm phụ vẫn có thẻ (lấy Thường), không bù Hồi 15% khi còn kỹ năng.
	var owned := {}
	for id in rules.skill_order:
		if Skills.tier_of(rules, id) == "quy":
			owned[id] = 9
	var o2 := Skills.draw_offer(rules, owned, [], rng, 3, {"min_tier": "quy"})
	t.check(not o2.has(Skills.HEAL_CARD), "hết Quý → lấy Thường thay vì Hồi 15%")
	return true


func test_sub_boss_cards_and_reroll_keep_tier(t: Object) -> bool:
	var rules := custom_rules()
	var w := world_at(10, rules)
	var boss := w.get_boss()
	t.check(boss != null, "phòng 10 có trùm phụ")
	kill_now(w, boss)
	var guard := 0
	while not w.is_awaiting() and guard < 600:
		w.step(idle())
		guard += 1
	t.eq(w.awaiting_kind, RunDecision.CARD, "hạ trùm phụ → chọn thẻ")
	var offer: PackedStringArray = w.awaiting_options
	for id in offer:
		t.check(Skills.tier_of(rules, id) in ["quy", "than"], "thẻ sau trùm phụ bậc Quý trở lên (%s)" % id)
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "free")), "đổi thẻ miễn phí")
	for id in (w.awaiting_options as PackedStringArray):
		t.check(Skills.tier_of(rules, id) in ["quy", "than"], "đổi thẻ vẫn giữ luật trùm phụ (%s)" % id)
	return true


func test_decision_event_has_tiers(t: Object) -> bool:
	var w := sandbox()
	w.offer_cards()
	var ev := w.take_events()
	var d := first_of(ev, Events.DECISION_NEEDED)
	t.eq((d.get("tiers", PackedStringArray()) as PackedStringArray).size(), 3, "decision_needed có bậc từng thẻ")
	t.eq((d.get("twins", PackedStringArray()) as PackedStringArray).size(), 3, "decision_needed có dấu Song Kỹ từng thẻ")
	w.apply_decision(RunDecision.new(w.step_index, RunDecision.CARD, 0))
	var taken := first_of(w.take_events(), Events.SKILL_TAKEN)
	t.check(taken.has("tier"), "skill_taken có bậc")
	return true


# ---------------------------------------------------------------- Miếu, Thần khí

func test_shrine_room(t: Object) -> bool:
	var rules := custom_rules()
	var w := world_at(5, rules)
	var ev := w.take_events()
	t.eq(w.room.room_type, "mieu", "phòng 5 là Miếu")
	t.eq(w.enemies.size(), 0, "Miếu không có quái")
	t.check(w.grid.door_open, "cửa mở sẵn")
	t.check(w.grid.shrine_cells.size() > 0, "có bàn thờ M")
	t.check(not first_of(ev, Events.ROOM_STARTED).is_empty(), "ROOM_STARTED")
	w.player.hp = 40
	var goal := w.room.goal_point(w)
	t.check(goal.is_finite() and goal.distance_to(w.room.shrine_pos) < 0.01, "goal_point = bàn thờ khi chưa dâng hương")
	var pilot := DemoPilot.new()
	for i in 60 * 20:
		if w.is_awaiting():
			break
		w.step(pilot.next_frame(w))
	t.eq(w.awaiting_kind, RunDecision.SHRINE, "tới gần bàn thờ → bảng Miếu")
	var opts: PackedStringArray = w.awaiting_options
	t.eq(opts[0], "heal", "lựa chọn 1: hồi máu")
	t.check(opts.size() == 2 and rules.relics.has(opts[1]), "lựa chọn 2: Thần khí ngẫu nhiên chưa có (%s)" % str(opts))
	w.strict = false
	t.check(not w.apply_decision(RunDecision.new(w.step_index, RunDecision.CARD, 0)), "Miếu không nhận quyết định thẻ")
	w.strict = true
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.SHRINE, "relic")), "chọn Thần khí")
	t.check(w.state.relics.has(opts[1]), "đã có Thần khí")
	t.check(not first_of(w.take_events(), Events.RELIC_GAINED).is_empty(), "RELIC_GAINED")
	t.check(w.has_relic(opts[1]), "has_relic")
	for i in 60 * 20:
		if w.state.room_index != 5:
			break
		w.step(pilot.next_frame(w))
	t.eq(w.state.room_index, 6, "dâng hương xong → đi cửa sang phòng 6")
	t.eq(int(w.room_snapshot["than_khi"].size()), 1, "trạng thái đầu phòng mang Thần khí")
	return true


func test_shrine_heal_and_door_trigger(t: Object) -> bool:
	var rules := custom_rules()
	var w := world_at(5, rules, {"than_khi": "tk_vay_rong,tk_trong_dong"})
	t.eq(w.state.relics.size(), 2, "go_loi.than_khi nạp được")
	w.player.hp = 30
	# Đi thẳng tới cửa (không ghé bàn thờ): chạm cửa mà chưa dâng hương → vẫn mở bảng Miếu.
	w.player.pos = Grid.cell_center(w.grid.door_cells[1]) + Vector2(0, 18)
	for i in 60:
		if w.is_awaiting():
			break
		w.step(InputFrame.new(Vector2.UP))
	t.eq(w.awaiting_kind, RunDecision.SHRINE, "chạm cửa mà chưa dâng hương → bảng Miếu")
	t.eq((w.awaiting_options as PackedStringArray).size(), 1, "hết Thần khí → chỉ còn hồi máu")
	var saved_hp := w.player.hp
	# strict từ chối "relic" khi options chỉ có ["heal"] (không lặng lẽ đổi thành hồi máu). _reject in một dòng ERROR (cố ý).
	t.check(not w.apply_decision(RunDecision.new(w.step_index, RunDecision.SHRINE, "relic")), "strict: 'relic' khi hết Thần khí bị từ chối")
	t.check(w.last_error.find("hết Thần khí") >= 0, "last_error nói rõ lý do")
	t.eq(w.player.hp, saved_hp, "từ chối: chưa hồi máu")
	t.check(w.is_awaiting() and w.awaiting_kind == RunDecision.SHRINE, "từ chối: vẫn chờ Miếu")
	# Ngoài strict: dự phòng hồi máu, decision_applied ghi giá trị đã áp.
	w.strict = false
	w.take_events()
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.SHRINE, "relic")), "ngoài strict: 'relic' hết Thần khí → hồi máu")
	var da := first_of(w.take_events(), Events.DECISION_APPLIED)
	t.eq(str(da.get("value", "")), "heal", "decision_applied.value = giá trị đã áp")
	t.eq(str(da.get("requested", "")), "relic", "decision_applied.requested = giá trị gửi")
	w.strict = true
	t.eq(w.state.relics.size(), 2, "không thêm Thần khí")
	t.eq(w.player.hp, 30 + 32, "hồi 40% máu tối đa (80 × 40% = 32)")
	t.check(not w.is_awaiting(), "xong Miếu")
	w.step(InputFrame.new(Vector2.UP))
	w.step(InputFrame.new(Vector2.UP))
	t.eq(w.state.room_index, 6, "đứng trên cửa → sang phòng")
	return true


func test_relic_draw_and_save(t: Object) -> bool:
	var rules := custom_rules()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen := {}
	for i in 200:
		seen[Relics.draw(rules, ["tk_vay_rong"], rng)] = true
	t.eq(seen.keys(), ["tk_trong_dong"], "không rút Thần khí đã có")
	t.eq(Relics.draw(rules, ["tk_vay_rong", "tk_trong_dong"], rng), "", "hết thì rỗng")
	var w := world_at(6, rules, {"than_khi": ["tk_vay_rong"]})
	var snap: Dictionary = str_to_var(var_to_str(w.room_snapshot))
	var w2 := World.new()
	w2.restore(snap, rules)
	t.eq(w2.state.relics, ["tk_vay_rong"], "Thần khí qua lưu/tải")
	return true


# ---------------------------------------------------------------- Trùm phụ / trùm

func test_sub_boss_room_flow(t: Object) -> bool:
	var rules := custom_rules()
	var w := world_at(10, rules)
	var ev := w.take_events()
	t.eq(w.room.room_type, "phu", "phòng 10 = trùm phụ")
	t.check(not w.room.placeholder, "có dữ liệu trùm → không chạy tạm")
	var b := w.get_boss()
	t.check(b != null and b.boss and b.sub_boss, "trùm phụ có cờ boss + sub_boss")
	t.eq(b.kind, "trum_thu_phu", "trùm phụ = chuong.trum_phu")
	t.near(b.hp_max, 1200.0, 0.001, "máu theo data, không nhân phòng")
	t.check(not w.grid.door_open, "cửa đóng khi trùm còn sống")
	var app := first_of(ev, Events.BOSS_APPEARED)
	t.eq(int(app.get("uid", -1)), b.uid, "BOSS_APPEARED cho HUD")
	if not w.grid.boss_points.is_empty():
		t.near(b.pos.distance_to(Grid.cell_center(w.grid.boss_points[0])), 0.0, 0.01, "trùm hiện ở điểm B")
	var minion := Spawner.make_enemy(w, "loc_lua", Vector2(60, 300), false, true)
	minion.spawn_steps = 0
	w.add_enemy(minion)
	w.player.hp = 50
	kill_now(w, b)
	ev = w.step(idle())
	t.eq(count_type(ev, Events.ENEMY_VANISHED), 1, "trùm chết → quái phụ tan")
	t.check(not first_of(ev, Events.ROOM_CLEARED).is_empty(), "trùm chết là sạch phòng")
	t.check(w.grid.door_open, "trùm phụ chết → mở cửa")
	t.eq(w.player.hp, 50 + 16, "hồi 20% máu tối đa (80 × 20% = 16)")
	t.check(not first_of(ev, Events.PICKUPS_ATTRACTED).is_empty(), "vỏ sò bay về")
	for i in 40:
		w.step(idle())
	t.eq(w.state.shells, 60, "trùm phụ rơi 25 × hệ số chương 5 (2,4) = 60 vỏ sò")
	return true


func test_boss_phases(t: Object) -> bool:
	var rules := custom_rules()
	var w := world_at(20, rules)
	var b := w.get_boss()
	t.check(b != null and not b.sub_boss, "phòng 20 = trùm chương")
	t.eq(b.phase, 1, "pha 1")
	b.spawn_steps = 0
	w.take_events()
	w.enemy_bullets.spawn(Vector2(30, 30), Vector2.ZERO, 3.0, 5.0)
	w.damage_enemy(b, 3000.0, false, "test", b.pos)
	var ev := w.take_events()
	t.near(b.hp, 4950.0, 0.001, "qua ngưỡng 66% → dừng ở 4.950")
	var eh := first_of(ev, Events.ENEMY_HIT)
	t.eq(int(eh.get("amount", 0)), 3000, "enemy_hit.amount = số nổi đầy đủ")
	t.eq(int(eh.get("dealt", 0)), 2550, "enemy_hit.dealt = máu thật mất (kẹp ở ngưỡng pha)")
	var bc := first_of(ev, Events.BULLETS_CLEARED)
	t.eq(str(bc.get("reason", "")), "pha", "bullets_cleared reason 'pha' cùng luồng sự kiện chuyển pha")
	t.check(ev.find(bc) >= 0 and ev.find(bc) < ev.find(first_of(ev, Events.PHASE_CHANGED)), "xóa đạn báo trước phase_changed")
	t.eq(b.phase, 2, "sang pha 2")
	var pc := first_of(ev, Events.PHASE_CHANGED)
	t.eq(int(pc.get("phase", 0)), 2, "PHASE_CHANGED phase 2")
	t.eq(str(pc.get("name", "")), "pha_ngu_tinh_2", "tên pha từ ten_pha")
	t.near(float(pc.get("invuln", 0.0)), 1.5, 0.001, "bất tử chuyển pha 1,5 s")
	t.eq(w.enemy_bullets.count, 0, "xóa đạn trên màn khi chuyển pha")
	t.check(w.damage_enemy(b, 100.0, false, "test", b.pos) == null, "đang bất tử chuyển pha: không nhận sát thương")
	for i in 90:
		w.step(idle())
	t.check(w.damage_enemy(b, 100.0, false, "test", b.pos) != null, "hết 1,5 s thì nhận lại")
	w.damage_enemy(b, 100000.0, false, "test", b.pos)
	t.eq(b.phase, 3, "một đòn to không bỏ qua pha (dừng ở 33%)")
	t.check(b.alive, "chưa chết trước pha cuối")
	b.invuln_steps = 0
	w.take_events()
	w.damage_enemy(b, 100000.0, false, "test", b.pos)
	ev = w.take_events()
	t.check(not b.alive, "pha cuối: chết")
	var k := first_of(ev, Events.ENEMY_KILLED)
	t.check(bool(k.get("boss", false)) and not bool(k.get("sub_boss", true)), "enemy_killed boss = true, sub_boss = false")
	t.check(not first_of(ev, Events.BOSS_DEFEATED).is_empty(), "BOSS_DEFEATED")
	t.check(ev.find(k) < ev.find(first_of(ev, Events.BOSS_DEFEATED)), "boss_defeated sau enemy_killed")
	t.eq(int(first_of(ev, Events.ENEMY_HIT).get("dealt", 0)), 2475, "đòn kết liễu: dealt = máu còn lại (33% × 7.500), không tính phần thừa")
	var won := false
	for i in 120:
		var e2 := w.step(idle())
		if count_type(e2, Events.RUN_ENDED) > 0:
			won = true
			t.eq(i >= 85 and i <= 95, true, "thắng lượt ~1,5 s sau khi hạ trùm (bước %d)" % i)
			break
	t.check(won and w.result == "thang", "hạ trùm chương → thắng lượt")
	t.eq(w.state.shells, 144, "trùm chương rơi 60 × hệ số chương 5 (2,4) = 144 vỏ sò")
	return true


func test_boss_missing_data_is_placeholder(t: Object) -> bool:
	var rules := custom_rules()
	rules.bosses["trum_thu_phu"] = {}
	var w := world_at(10, rules)
	t.check(w.room.placeholder, "chưa có assets/data/trum → phòng 10 chạy tạm như phòng chiến đấu")
	t.check(w.get_boss() == null, "không có trùm")
	t.check(w.enemies.size() > 0, "có quái thường")
	return true


func test_boss_nightmare_hp(t: Object) -> bool:
	var rules := custom_rules()
	var w := world_at(10, rules, {}, {"do_kho": "ac_mong"})
	t.near(w.get_boss().hp_max, 1920.0, 0.001, "Ác Mộng: máu trùm ×1,6 (03 §6)")
	t.near(w.get_boss().contact_damage, 12.0 * 1.25, 0.001, "Ác Mộng: chạm ×1,25")
	return true


func test_chain_boss_one_target(t: Object) -> bool:
	var w := sandbox()
	var e := dummy(w, Vector2(120, 120), 100000.0)
	e.boss = true
	e.chain = Chain.make(3, e.pos, Vector2.RIGHT, 16.0, 8.0, 0.5, 10.0)   # (120,120) (136,120) (152,120)
	e.chain.factor[0] = 1.0
	w.take_events()
	# Đạn xuyên (pierce 5) đi dọc thân từ phải sang: trúng nhiều đốt nhưng chỉ tính một lần, hệ số của đốt trúng đầu tiên (đuôi ×0,5).
	var i := w.player_bullets.spawn(Vector2(200, 120), Vector2(-220, 0), 3.0, 1.3, 0, 5)
	t.check(i >= 0, "bắn")
	var hits := []
	for k in 30:
		for ev in w.step(InputFrame.new(Vector2.LEFT if k % 2 == 0 else Vector2.RIGHT)):
			if ev["type"] == Events.ENEMY_HIT and int(ev["uid"]) == e.uid and ev["source"] == "dan":
				hits.append(ev)
	t.eq(hits.size(), 1, "một viên đạn gây sát thương cho một trùm tối đa một lần")
	if hits.size() == 1:
		t.eq(int(hits[0]["part"]), 2, "trúng đốt cuối trước")
		t.check(int(hits[0]["amount"]) in [7, 13], "hệ số đốt ×0,5 (13 × 0,5 ≈ 7; chí mạng 13)")
		t.eq(hits[0]["knockback"], Vector2.ZERO, "trùm không bị đẩy lùi")
	# Điểm ngắm: mảnh chính nếu có đường bắn.
	t.near(e.aim_point_from(w.grid, w.player.pos).distance_to(e.chain.pos[0]), 0.0, 0.01, "ngắm mảnh chính")
	w.grid.set_tile(Vector2i(7, 10), Grid.WALL)   # che đường thẳng (120,300) → mảnh chính (120,120)
	var from := Vector2(120, 300)
	var ap := e.aim_point_from(w.grid, from)
	t.check(ap.distance_to(e.chain.pos[0]) > 1.0, "mảnh chính bị che → ngắm đốt có đường bắn")
	t.check(w.grid.line_of_sight(from, ap), "đốt được ngắm có đường bắn")
	# Chạm thân theo từng đốt.
	w.player.pos = e.chain.pos[2] + Vector2(0, 9)
	w.player.invuln_steps = 0
	var ev2 := w.step(idle())
	var ph := first_of(ev2, Events.PLAYER_HIT)
	t.eq(int(ph.get("amount", 0)), 10, "chạm đốt gây sát thương chạm của đốt")
	t.eq(str(ph.get("owner_kind", "")), "loc_lua", "player_hit.owner_kind")
	return true


## Hóa Rồng chạm trùm ghép mảnh: một trùm = một mục tiêu (một lần mỗi 0,25 s dù nhiều đốt rồng chạm nhiều mảnh), V theo mảnh
## đốt rồng đầu tiên chạm (đầu trước); sóng rồng lên trùm ghép mảnh một lần, V theo mảnh trong bán kính sóng. Hết hóa: vel = 0.
func test_dragon_vs_chain_boss(t: Object) -> bool:
	var w := sandbox()
	var p := w.player
	var e := dummy(w, p.pos + Vector2(-24, -40), 100000.0)
	e.boss = true
	e.chain = Chain.make(5, e.pos, Vector2.RIGHT, 12.0, 8.0, 0.5, 0.0)
	e.chain.factor[0] = 1.0
	e.chain.enabled[0] = 0     # mảnh chính đang tắt: đầu rồng (lao tới điểm ngắm = mảnh chính) chạm đốt 1 (×0,5)
	p.long_khi = 100.0
	w.take_events()
	var hit_steps: Array[int] = []
	var multi_touch := false
	var ok_part := true
	var ok_amount := true
	var parts_seen := {}
	var ended := false
	for i in 200:
		var ev := w.step(InputFrame.new(Vector2.ZERO, true) if i == 0 else InputFrame.new(Vector2(0.0001, 0)))
		var n_hit := 0
		for x in ev:
			if x["type"] != Events.ENEMY_HIT or int(x["uid"]) != e.uid:
				continue
			if x["source"] == LongKhi.SRC_DRAGON:
				n_hit += 1
				hit_steps.append(i)
				var part := int(x["part"])
				parts_seen[part] = true
				ok_amount = ok_amount and int(x["amount"]) == Damage.finalize(10.0 * 1.5 * e.chain.factor[part])
				var ch := p.dragon_chain
				if ch != null:
					var want := -1
					for j in ch.size():
						want = e.overlap(ch.pos[j], ch.radius[j])
						if want >= 0:
							break
					ok_part = ok_part and part == want
		t.check(n_hit <= 1, "bước %d: tối đa một đòn Hóa Rồng lên trùm (%d)" % [i, n_hit])
		var ch2 := p.dragon_chain
		if ch2 != null:
			var touching := 0
			for j in ch2.size():
				if e.overlap(ch2.pos[j], ch2.radius[j]) >= 0:
					touching += 1
			multi_touch = multi_touch or touching >= 2
		if count_type(ev, Events.DRAGON_ENDED) > 0:
			ended = true
			var wave := first_of(ev, Events.DRAGON_WAVE)
			var wave_hits := []
			for x in ev:
				if x["type"] == Events.ENEMY_HIT and int(x["uid"]) == e.uid and x["source"] == LongKhi.SRC_WAVE:
					wave_hits.append(x)
			t.eq(wave_hits.size(), 1, "sóng rồng lên trùm ghép mảnh: đúng một đòn")
			if wave_hits.size() == 1:
				var wp := e.overlap(wave["pos"], float(wave["radius"]))
				t.eq(int(wave_hits[0]["part"]), wp, "sóng: mảnh = mảnh gần nhất trong bán kính sóng")
				t.eq(int(wave_hits[0]["amount"]), Damage.finalize(10.0 * 4.0 * e.chain.factor[wp]), "sóng: 400% ATK × V mảnh")
			t.eq(p.vel, Vector2.ZERO, "hết Hóa Rồng: bỏ đà rồng (vel = 0)")
			break
	t.check(ended, "Hóa Rồng kết thúc")
	t.check(multi_touch, "có lúc nhiều đốt rồng chạm trùm cùng lúc (test có nghĩa)")
	t.check(hit_steps.size() >= 11 and hit_steps.size() <= 13, "mỗi 0,25 s một đòn trong 3 s (%d)" % hit_steps.size())
	for k in range(1, hit_steps.size()):
		t.eq(hit_steps[k] - hit_steps[k - 1], 15, "nhịp đòn Hóa Rồng lên trùm = 15 bước")
	t.check(ok_part, "part = mảnh mà đốt rồng đầu tiên (đầu trước) chạm")
	t.check(ok_amount, "sát thương = 150% ATK × V của mảnh chạm")
	t.check(not parts_seen.has(0) and not parts_seen.is_empty(),
		"mảnh chính tắt → rồng lao tới mảnh bật gần nhất, chạm đốt (V ×0,5) (%s)" % str(parts_seen.keys()))
	# Sau hóa: không trượt thêm theo đà rồng.
	var at := p.pos
	w.step(idle())
	t.near(p.pos.distance_to(at), 0.0, 0.001, "đứng yên ngay sau Hóa Rồng")
	return true


# ---------------------------------------------------------------- Vỏ sò

func test_shell_drop_and_pickup(t: Object) -> bool:
	var w := sandbox()
	var p := w.player
	var a := dummy(w, p.pos + Vector2(0, -80), 10.0)
	w.kill_enemy(a)
	t.eq(w.pickups.count, 1, "hạ quái thường → 1 vật phẩm")
	t.eq(w.pickups.amount[0], 1, "quái gia ≤ 2 → 1 vỏ sò")
	var b := dummy(w, p.pos + Vector2(40, -80), 10.0)
	b.elite = true
	w.kill_enemy(b)
	t.eq(w.pickups.amount[1], 6, "Tinh Anh +5")
	var m := dummy(w, p.pos + Vector2(-40, -80), 10.0)
	m.minion = true
	w.kill_enemy(m)
	t.eq(w.pickups.count, 2, "quái phụ không rơi")
	var g1 := dummy(w, Vector2(60, 60), 10.0)
	var g2 := dummy(w, Vector2(64, 60), 10.0)
	g1.group = g1.uid
	g2.group = g1.uid
	w.kill_enemy(g1)
	t.eq(w.pickups.count, 2, "bầy: con chưa phải cuối không rơi")
	w.kill_enemy(g2)
	t.eq(w.pickups.count, 3, "bầy: con cuối rơi cho cả bầy")
	w.take_events()
	# Đi qua nhặt
	var target := w.pickups.pos[0]
	p.pos = target + Vector2(0, 30)
	var got := 0
	for i in 60:
		for e in w.step(InputFrame.new((target - p.pos).normalized())):
			if e["type"] == Events.PICKUP_COLLECTED:
				got += int(e["amount"])
		if w.pickups.count < 3:
			break
	t.eq(got, 2, "đi qua là nhặt (1 vỏ × hệ số chương 5 = 2,4 → 2)")
	t.eq(w.state.shells, 2, "vỏ sò trong lượt (sau hệ số)")
	# Hút về khi sạch phòng
	w.attract_pickups()
	var ev := w.take_events()
	t.eq(int(first_of(ev, Events.PICKUPS_ATTRACTED).get("count", 0)), 2, "PICKUPS_ATTRACTED")
	var steps_to := 0
	while w.pickups.count > 0 and steps_to < 100:
		w.step(idle())
		steps_to += 1
	t.eq(steps_to, 36, "bay về trong 0,6 s")
	t.eq(w.state.shells, 19, "nhặt đủ: (1 + 6 + 1) vỏ × 2,4 hệ số = 19,2 → 19")
	return true


func test_shell_multipliers(t: Object) -> bool:
	var w := sandbox(1, {"do_kho": "ac_mong"})
	# 29/10 (story 006 AC5, 04 §2.1): Ác Mộng ×1,5 → ×1,25 — đọc data, không chép số.
	var am := float(((w.rules.budget["do_kho"] as Dictionary)["ac_mong"] as Dictionary)["vo_so"])
	t.near(am, 1.25, 0.0001, "ngan_sach.json: Ác Mộng vỏ sò ×1,25 (04 §2.1)")
	var hs := float(w.rules.chapter(5).get("he_so_so", 1.0))
	t.near(w.shell_mult(), hs * am, 0.0001, "Ác Mộng × hệ số chương × hệ số độ khó")
	w.player.stats["shell_pct"] = 0.2
	t.near(w.shell_mult(), hs * am * 1.2, 0.0001, "% nhặt thêm nhân sau (Ngọc Biển Đông +20%)")
	w.player.stats["shell_pct"] = 0.0
	for i in 3:
		w.drop_shells(w.player.pos, 1)
	for i in 2:
		w.step(idle())
	t.eq(w.state.shells, 9, "3 × 1 × 2,4 × 1,25 = 9 → HUD 9")
	t.eq(w.state.shells_milli, 9000, "giữ phần lẻ (×1000)")
	var snap := w.state.to_dict()
	t.eq(RunState.from_dict(snap).shells_milli, 9000, "phần lẻ qua lưu/tải")
	return true


func test_room_clear_bonus_and_card_after_attract(t: Object) -> bool:
	var w := World.new()
	w.strict = true
	w.start(header(11, {"go_loi": {"bat_tu": true}}))
	var pilot := DemoPilot.new()
	var cleared_at := -1
	var card_at := -1
	var collected := 0
	for i in 60 * 120:
		if w.is_awaiting():
			card_at = w.step_index
			break
		for e in w.step(pilot.next_frame(w)):
			if e["type"] == Events.ROOM_CLEARED:
				cleared_at = w.step_index
			if e["type"] == Events.PICKUP_COLLECTED:
				collected += int(e["amount"])
	t.check(cleared_at > 0, "sạch phòng 1")
	t.eq(card_at - cleared_at, 60, "thẻ lật 1,0 s sau sạch phòng (0,6 s hút + 0,4 s)")
	t.check(w.state.shells >= 10 + 3, "có +10 sạch phòng + vỏ sò quái (%d)" % w.state.shells)
	t.eq(w.pickups.count, 0, "mọi vỏ sò đã về tay trước khi lật thẻ")
	return true


# ---------------------------------------------------------------- Tinh Anh

func test_elite_scaling(t: Object) -> bool:
	var w := sandbox()
	var n := Spawner.make_enemy(w, "loc_lua", Vector2(100, 100), false)
	var e := Spawner.make_enemy(w, "loc_lua", Vector2(100, 100), true)
	var mi := Spawner.make_enemy(w, "loc_lua", Vector2(100, 100), true, true)
	t.near(e.hp_max, roundf(n.hp_max * 2.5), 1.0, "Tinh Anh máu ×2,5")
	t.near(e.bullet_damage, n.bullet_damage * 1.3, 0.001, "sát thương ×1,3")
	t.near(e.contact_damage, n.contact_damage * 1.3, 0.001, "chạm ×1,3")
	t.near(e.speed, n.speed * 1.1, 0.001, "tốc ×1,1")
	t.check(not mi.elite, "quái phụ không bao giờ là Tinh Anh")
	var rules := RulesData.get_default()
	t.near(Spawner.elite_rate(rules, 3, "thuong"), 0.0, 0.0001, "phòng 1–4 Thường 0%")
	t.near(Spawner.elite_rate(rules, 7, "thuong"), 0.25, 0.0001, "phòng 7 Thường 25% (02 §8, bậc thang 15/25/35% — story 007 29/10)")
	t.near(Spawner.elite_rate(rules, 19, "thuong"), 0.8, 0.0001, "phòng 19: 80% (story 002 28/10)")
	t.near(Spawner.elite_rate(rules, 3, "ac_mong"), 0.1, 0.0001, "Ác Mộng phòng 1–4: 10%")
	return true


# ---------------------------------------------------------------- Trạng thái

func test_status_effects(t: Object) -> bool:
	var w := sandbox()
	var e := dummy(w, w.player.pos + Vector2(0, -150), 100000.0)
	Status.apply_slow(w, e, 0.35, 1.0)
	Status.apply_slow(w, e, 0.2, 1.5)
	t.near(e.slow, 0.35, 0.0001, "Chậm không cộng dồn: lấy lớn nhất")
	t.eq(e.slow_steps, 90, "làm mới thời gian (lấy dài hơn)")
	Status.apply_slow(w, e, 0.9, 1.0)
	t.near(e.slow, 0.5, 0.0001, "trần Chậm 50%")
	t.near(e.speed_mult(), 0.5, 0.0001, "speed_mult = 1 − Chậm")
	var b := dummy(w, Vector2(30, 30), 100000.0)
	b.boss = true
	Status.apply_slow(w, b, 0.9, 1.0)
	t.near(b.slow, 0.25, 0.0001, "trùm: trần Chậm 25%")
	t.check(Status.apply_root(w, b, 1.0), "trói trùm")
	t.eq(b.root_steps, 18, "trùm bị Trói tối đa 0,3 s")
	t.check(not Status.apply_root(w, b, 1.0), "nội nghỉ Trói 3 s")
	t.check(not Status.apply_stun(w, b, 1.0), "trùm không bị Choáng bởi kỹ năng")
	t.check(Status.apply_stun(w, b, 1.0, true), "trùm bị Choáng bởi cơ chế trùm")
	w.take_events()
	Status.apply_burn(w, e, 0.18, 2.0)
	var burn_hits := 0
	var burn_amt := 0
	var flashed := false
	for i in 150:
		for ev in w.step(InputFrame.new(Vector2.LEFT if i % 2 == 0 else Vector2.RIGHT)):
			if ev["type"] == Events.ENEMY_HIT and ev["source"] == Status.BURN:
				burn_hits += 1
				burn_amt = int(ev["amount"])
		if e.hit_flash_steps > 0:
			flashed = true
	t.eq(burn_hits, 4, "Cháy 2 s, mỗi 0,5 s → 4 nhịp")
	t.eq(burn_amt, 2, "Cháy 18% ATK = 1,8 → 2")
	t.check(not flashed, "sát thương theo thời gian không chớp trắng")
	Status.apply_poison(w, e, 0.2, 3.0)
	var poison_hits := 0
	for i in 200:
		for ev in w.step(InputFrame.new(Vector2.LEFT if i % 2 == 0 else Vector2.RIGHT)):
			if ev["type"] == Events.ENEMY_HIT and ev["source"] == Status.POISON:
				poison_hits += 1
	t.eq(poison_hits, 3, "Độc 3 s, mỗi 1 s → 3 nhịp")
	# Choáng: AI không chạy, quái không dời.
	var s := dummy(w, Vector2(200, 100), 1000.0)
	s.ai.append(_MoveAI.new())
	Status.apply_stun(w, s, 0.5)
	var p0 := s.pos
	for i in 30:
		w.step(idle())
	t.near(s.pos.distance_to(p0), 0.0, 0.001, "Choáng 0,5 s: AI không chạy")
	w.step(idle())
	t.check(s.pos.distance_to(p0) > 0.0, "hết Choáng thì AI chạy lại")
	return true


## AI thử: mỗi bước đi sang phải 1 px.
class _MoveAI:
	extends EnemyAI

	func tick(enemy: Enemy, world: World) -> void:
		enemy.move(world, Vector2(1, 0))


# ---------------------------------------------------------------- Đạn ta: đẩy lùi, nảy, xuyên

func test_knockback_bounce_pierce(t: Object) -> bool:
	var w := sandbox()
	var e := dummy(w, Vector2(128, 200), 100000.0)
	w.take_events()
	w.player_bullets.spawn(Vector2(128, 230), Vector2(0, -220), 3.0, 1.3, 0, 0)
	var hit := {}
	for i in 20:
		for ev in w.step(InputFrame.new(Vector2.LEFT if i % 2 == 0 else Vector2.RIGHT)):
			if ev["type"] == Events.ENEMY_HIT:
				hit = ev
		if not hit.is_empty():
			break
	t.near((hit.get("knockback", Vector2.ZERO) as Vector2).length(), 4.0, 0.01, "đẩy lùi 4 px (02 §12; story 001 lượt 3: từ 3)")
	t.check(e.pos.y < 200.0 - 2.9, "quái lùi theo hướng đạn")
	# Nảy tường
	var w2 := sandbox()
	var volley: Array[Dictionary] = [{"dir": Vector2.LEFT, "k": 1.0, "bounce": 1, "bounce_k": 0.9, "pos": Vector2(40, 200)}]
	w2.fire_extra_bullets(volley)
	var bounced := false
	for i in 30:
		for ev in w2.step(idle()):
			if ev["type"] == Events.BULLET_BLOCKED and bool(ev.get("bounced", false)):
				bounced = true
	t.check(bounced, "đạn còn lượt nảy thì nảy khỏi tường")
	t.eq(w2.player_bullets.count, 1, "đạn nảy vẫn bay")
	if w2.player_bullets.count == 1:
		t.check(w2.player_bullets.vel[0].x > 0.0, "đổi chiều")
		t.near(w2.player_bullets.damage[0], 1.3 * 0.9, 0.0001, "−10% mỗi lần nảy")
	# Xuyên có giảm
	var w3 := sandbox()
	dummy(w3, Vector2(128, 200), 100000.0)
	dummy(w3, Vector2(128, 170), 100000.0)
	var shots: Array[Dictionary] = [{"dir": Vector2.UP, "k": 1.0, "pierce": 9, "pierce_k": 0.7, "pierce_min": 0.4, "pos": Vector2(128, 240)}]
	w3.fire_extra_bullets(shots)
	for i in 20:
		w3.step(InputFrame.new(Vector2.LEFT if i % 2 == 0 else Vector2.RIGHT))
	if w3.player_bullets.count == 1:
		t.near(w3.player_bullets.damage[0], 1.3 * 0.49, 0.0001, "−30% mỗi lần xuyên (2 lần → ×0,49)")
	else:
		t.check(false, "đạn xuyên còn bay")
	return true


# ---------------------------------------------------------------- Sự kiện cảm giác đánh

func test_feel_events(t: Object) -> bool:
	var w := sandbox()
	var e := dummy(w, w.player.pos + Vector2(0, -40), 5.0)
	e.elite = true
	w.take_events()
	w.kill_enemy(e)
	var k := first_of(w.take_events(), Events.ENEMY_KILLED)
	for key: String in ["uid", "kind", "pos", "elite", "boss", "sub_boss", "minion"]:
		t.check(k.has(key), "enemy_killed có '%s'" % key)
	var shooter := dummy(w, Vector2(200, 60), 1000.0)
	w.spawn_enemy_bullet(w.player.pos + Vector2(0, -20), Vector2(0, 600), 3.0, 8.0, 0, 0, shooter.uid, "ban_thang")
	var ph := {}
	for i in 5:
		for ev in w.step(idle()):
			if ev["type"] == Events.PLAYER_HIT:
				ph = ev
	t.eq(str(ph.get("owner_kind", "")), "loc_lua", "player_hit.owner_kind (Bị hạ bởi)")
	t.eq(str(ph.get("attack", "")), "ban_thang", "player_hit.attack (id đòn)")
	var hit := w.damage_enemy(shooter, 3.0, true, "dan", shooter.pos)
	t.check(hit != null and hit.crit, "Hit.crit")
	return true


# ---------------------------------------------------------------- Cờ kiểm thử, ScriptInput

func test_debug_start_flags(t: Object) -> bool:
	var rules := custom_rules()
	var w := world_at(4, rules, {"ky_nang": ["kim_da_tia", "kim_da_tia", "hoa_hoa_khi"], "long_khi": 70, "than_khi": ["tk_vay_rong"]})
	t.eq(w.state.room_index, 4, "go_loi.phong_dau")
	t.eq(w.skills.count("kim_da_tia"), 2, "go_loi.ky_nang (chồng)")
	t.eq(w.skills.count("hoa_hoa_khi"), 1, "go_loi.ky_nang")
	t.near(w.player.long_khi, 70.0, 0.001, "go_loi.long_khi")
	t.eq(w.state.relics, ["tk_vay_rong"], "go_loi.than_khi")
	t.eq(int(w.room_snapshot["phong"]), 4, "đầu phòng ghi đúng phòng")
	return true


func test_script_input_hold_idle_and_shrine(t: Object) -> bool:
	var si := ScriptInput.new("cho 1\nkiem phong\nthoat")
	var w := sandbox()
	si.next_frame(w)
	t.eq(si.waiting_steps(w), 60, "cho 1 → chờ 60 bước")
	si.idle_advance(w, 45)
	t.eq(si.waiting_steps(w), 15, "idle_advance trôi thời gian chờ khi World đứng")
	si.idle_advance(w, 100)
	t.eq(si.waiting_steps(w), 0, "không âm")
	si.hold()
	si.update(w)
	t.check(not si.finished, "hold: giữ kịch bản")
	si.release()
	si.update(w)
	t.check(si.finished, "release: chạy tiếp tới hết")
	var rules := custom_rules()
	var w2 := world_at(5, rules)
	w2.begin_shrine()
	var s2 := ScriptInput.new("cho_mieu\nchon 2")
	var d := s2.poll_decision(w2)
	t.check(d != null and d.kind == RunDecision.SHRINE and d.value == "relic", "chon 2 ở Miếu → shrine relic")
	t.check(w2.apply_decision(d), "World nhận")
	t.eq(ScriptInput.check_value(w2, "than_khi"), w2.state.relics[0], "kiem than_khi")
	t.eq(ScriptInput.check_value(w2, "loai_phong"), "mieu", "kiem loai_phong")
	t.eq(ScriptInput.check_value(w2, "so_do"), w2.room.map_id if w2.room.map_id != "" else "-", "kiem so_do = id sơ đồ phòng")
	t.check(ScriptInput.check_value(w2, "so_do") != "?", "kiem so_do có trong check_value")
	return true


func test_spawn_kinds_by_room_and_water_points(t: Object) -> bool:
	var rules := RulesData.get_default()
	var ch := {"quai": ["loc_lua"], "quai_tu_phong": {"loc_lua": 3}}
	t.eq(Spawner.allowed_kinds(rules, ch, {}, 2), PackedStringArray(), "quai_tu_phong: chưa tới phòng giới thiệu thì không rút")
	t.eq(Spawner.allowed_kinds(rules, ch, {}, 3), PackedStringArray(["loc_lua"]), "từ phòng giới thiệu thì rút")
	t.eq(Spawner.allowed_kinds(rules, ch, {}), PackedStringArray(["loc_lua"]), "không truyền phòng: không lọc")
	var T: GDScript = load(CORE)
	var rows: Array = T.call("open_rows")
	rows[10] = "#...~~~........#"
	rows[11] = "#...~b~...b....#"
	rows[12] = "#...~~~........#"
	var g := Grid.from_rows(rows)
	t.eq(g.tile(Vector2i(5, 11)), Grid.DEEP, "điểm b giữa nước → ô nước sâu")
	t.eq(g.tile(Vector2i(10, 11)), Grid.FLOOR, "điểm b trên cát → sàn")
	t.eq(g.spawn_air.size(), 2, "vẫn là điểm hiện bay")
	return true


func test_keyboard_shrine(t: Object) -> bool:
	var rules := custom_rules()
	var w := world_at(5, rules)
	w.begin_shrine()
	var k := KeyboardInput.new()
	var ev := InputEventAction.new()
	ev.action = "card_2"
	ev.pressed = true
	k.handle_event(ev)
	var d := k.poll_decision(w)
	t.check(d != null and d.kind == RunDecision.SHRINE and d.value == "relic", "phím 2 ở Miếu → Thần khí")
	var ev1 := InputEventAction.new()
	ev1.action = "card_1"
	ev1.pressed = true
	k.handle_event(ev1)
	var d1 := k.poll_decision(w)
	t.check(d1 != null and d1.value == "heal", "phím 1 ở Miếu → hồi máu")
	return true


func test_m1_determinism_with_save_restore(t: Object) -> bool:
	# Lưu đầu phòng ở phòng trùm phụ → tải → chơi tiếp cùng input/decisions = cùng băm (gồm Hóa Rồng, vỏ sò, trùm).
	var rules := custom_rules()
	var a := world_at(9, rules, {"bat_tu": true, "long_khi": 100})
	var pilot := DemoPilot.new()
	pilot.use_reroll = false
	for i in 60 * 120:
		if a.state.room_index >= 10:
			break
		DemoPilot.drive(a, pilot, 1)
	t.eq(a.state.room_index, 10, "tới phòng 10")
	var snap: Dictionary = str_to_var(var_to_str(a.room_snapshot))
	DemoPilot.drive(a, pilot, 60 * 30)
	var b := World.new()
	b.restore(snap, rules)
	var pilot2 := DemoPilot.new()
	pilot2.use_reroll = false
	DemoPilot.drive(b, pilot2, 60 * 30)
	t.eq(b.state_hash(), a.state_hash(), "phòng trùm phụ: lưu → tải → cùng băm")
	return true


## `door_opened.next_map` (gợi ý nạp trước nền HD cho view, `RoomRunner.predict_next_map`) phải trùng sơ đồ thật của phòng kế;
## việc đoán chạy trên bản sao RNG nên không đổi diễn biến (bản ghi phát lại giữ nguyên). Bot giỏi + bất tử đi phòng 1 → 11, 3 seed.
func test_door_opened_next_map_dung_so_do_phong_ke(t: Object) -> bool:
	for sd: int in [3, 7, 21]:
		var w := World.new()
		w.start(BotSim.make_header({"seed": sd, "bat_tu": true}))
		var bot := BotInput.for_world(w, "gioi")
		var predicted := ""
		var checked := 0
		for _i in 60 * 400:
			if w.is_over() or w.state.room_index >= 11:
				break
			if w.is_awaiting():
				w.apply_decision(bot.poll_decision(w))
				continue
			for e: Dictionary in w.step(bot.next_frame(w)):
				var ty := str(e.get("type", ""))
				if ty == Events.DOOR_OPENED:
					predicted = str(e.get("next_map", ""))
				elif ty == Events.ROOM_STARTED and int(e.get("room", 0)) > 1:
					t.eq(str(e.get("map_id", "")), predicted,
						"seed %d phòng %d: next_map lúc cửa mở = sơ đồ thật" % [sd, int(e.get("room", 0))])
					checked += 1
		t.check(checked >= 9, "seed %d: kiểm ≥ 9 lần sang phòng (được %d)" % [sd, checked])
	return true


## Báo cáo bot 19/10 §3 lỗi 1: rồng bay trên nước sâu `~` (chỉ tường / vò chặn) → tới được trùm giữa hồ; hết rồng trên nước thì Long Quân
## đáp vào ô đi được gần nhất (không cửa), DRAGON_ENDED báo `landed`, `head`.
func test_dragon_over_deep_water_and_lands(t: Object) -> bool:
	var w := sandbox()
	var T: GDScript = load(CORE)
	var rows: Array = T.call("open_rows")
	for y in range(8, 18):
		rows[y] = "#....~~~~~~....#"
	w.grid = Grid.from_rows(rows)
	w.nav.invalidate()
	var p := w.player
	var lake := dummy(w, Grid.cell_center(Vector2i(7, 12)), 100000.0)
	p.pos = Grid.cell_center(Vector2i(7, 20))
	p.long_khi = 100.0
	w.step(InputFrame.new(Vector2.ZERO, true))
	t.eq(p.state, Player.State.DRAGON, "hóa rồng")
	var dragon_hits := 0
	var ended := {}
	for i in 200:
		var ev := w.step(idle())
		for e in ev:
			if e["type"] == Events.ENEMY_HIT and int(e["uid"]) == lake.uid and e["source"] == LongKhi.SRC_DRAGON:
				dragon_hits += 1
		if count_type(ev, Events.DRAGON_ENDED) > 0:
			ended = first_of(ev, Events.DRAGON_ENDED)
			break
	t.check(dragon_hits >= 5, "rồng lao vào quái giữa hồ, chạm nhiều lần (%d)" % dragon_hits)
	t.check(not ended.is_empty(), "rồng hết")
	var head: Vector2 = ended.get("head", Vector2.ZERO)
	t.eq(w.grid.tile(Grid.cell_of(head)), Grid.DEEP, "đầu rồng hết trên nước sâu")
	t.check(bool(ended.get("landed", false)), "landed = true")
	t.check(not w.grid.circle_blocked(p.pos, float(p.stats["hb_wall"]), false), "Long Quân đứng được (không kẹt trong nước)")
	# M2: chỗ đáp còn phải cách mép mọi quái ≥ 40 px (quái giữa hồ) → bờ gần nhất đủ xa quái, không phải sát mép nước.
	t.check(p.pos.distance_to(head) <= 6.0 * Grid.TILE, "đáp bờ gần (%.0f px)" % p.pos.distance_to(head))
	t.check(p.pos.distance_to(lake.pos) - lake.radius >= 40.0, "cách quái ≥ 40 px (%.0f)" % (p.pos.distance_to(lake.pos) - lake.radius))
	t.eq(ended.get("pos", Vector2.ZERO), p.pos, "DRAGON_ENDED.pos = chỗ đáp")
	# Hết rồng trên sàn: không dời.
	p.pos = Grid.cell_center(Vector2i(2, 20))
	t.check(not LongKhi.land_player(w, p), "trên sàn: không dời")
	return true


## Báo cáo chơi thử 19/10 (A + Q): `cho_the` / `cho_phong` không treo khi người chơi chết; `cho_hoi_sinh` + `chon_hoi_sinh`; hết giờ đếm cả
## lúc World đứng chờ quyết định.
func test_script_input_revive_and_idle_timeout(t: Object) -> bool:
	var w := sandbox()
	w.strict = true
	w.player.hp = 1
	var si := ScriptInput.new("cho_phong\ncho_hoi_sinh\nchon_hoi_sinh khong")
	si.update(w)
	w.damage_player(50.0, "dan", w.player.pos)
	w.take_events()
	t.check(w.is_awaiting() and w.awaiting_kind == RunDecision.REVIVE, "chết → chờ Hồi sinh")
	var d := si.poll_decision(w)
	t.check(si.errors.size() == 1 and "Hồi sinh" in si.errors[0], "cho_phong gặp màn Hồi sinh → báo lỗi ngay (%s)" % str(si.errors))
	t.check(d != null and d.kind == RunDecision.REVIVE and str(d.value) == "no", "cho_hoi_sinh → chon_hoi_sinh khong = revive no")
	t.check(d != null and w.apply_decision(d), "World nhận")
	t.check(w.is_over(), "bỏ hồi sinh → hết lượt")
	var w2 := sandbox()
	w2.player.hp = 1
	w2.damage_player(50.0, "dan", w2.player.pos)
	var s2 := ScriptInput.new("chon_hoi_sinh ngoc")
	var d2 := s2.poll_decision(w2)
	t.check(d2 != null and str(d2.value) == "gem", "chon_hoi_sinh ngoc = gem")
	var s3 := ScriptInput.new("chon_hoi_sinh co")
	s3.poll_decision(w2)
	t.eq(s3.errors.size(), 1, "giá trị lạ → lỗi")
	# Hết giờ khi World đứng chờ thẻ mà kịch bản chờ phòng (không bước nào chạy): đếm theo số lần hỏi.
	var w3 := sandbox()
	w3.offer_cards()
	var s4 := ScriptInput.new("cho_phong")
	for i in int(ScriptInput.WAIT_TIMEOUT_S * World.STEPS_PER_SECOND) + 5:
		s4.poll_decision(w3)
		if not s4.errors.is_empty():
			break
	t.check(s4.errors.size() == 1 and "hết giờ" in s4.errors[0], "cho_phong khi World đứng chờ thẻ → hết giờ 120 s (%s)" % str(s4.errors))
	return true


## Báo cáo chơi thử 19/10: kịch bản bị giữ (`anh`) thì RunController không chạy bước (tất định dù khung vẽ đứng); chốt chống đứng hình
## báo khi World PLAYING mà không tiến bước > 2 s và gỡ khựng hình kẹt.
func test_run_controller_hold_and_stall_watch(t: Object) -> bool:
	var rc := RunController.new()
	rc.save_enabled = false
	rc.record_to_disk = false
	rc.start_new(header(4, {"go_loi": {"bat_tu": true}}))
	var si := ScriptInput.new("cho 30")
	rc.override_source = si
	rc.advance(0.1)
	var s0 := rc.world.step_index
	si.hold()
	var ran := 0
	for i in 30:
		ran += rc.advance(1.0 / 60.0)
	t.eq(ran, 0, "giữ kịch bản: không chạy bước")
	t.eq(rc.world.step_index, s0, "World đứng yên suốt lúc giữ")
	t.eq(rc.stall_reports, 0, "đang giữ không tính là đứng hình")
	si.release()
	t.check(rc.advance(1.0 / 60.0) >= 1, "nhả: chạy tiếp")
	# Khựng hình kẹt (giả lập): World PLAYING không tiến bước → sau 2 s báo + gỡ.
	rc.set("_hitstop_left", 1000.0)
	var s1 := rc.world.step_index
	for i in 150:
		rc.advance(1.0 / 60.0)
	t.eq(rc.stall_reports, 1, "báo đứng hình một lần")
	t.check(rc.world.step_index > s1, "gỡ khựng hình kẹt → World chạy tiếp")
	rc.free()
	return true


## Chơi thử 19/10 T7: không lặp sơ đồ khi bể còn sơ đồ chưa gặp trong 8 phòng gần nhất; bể cạn thì lùi về "không trùng 5 gần nhất".
func test_pick_map_prefers_unseen(t: Object) -> bool:
	var r := RulesData.load_dir(RulesData.DATA_DIR)
	var ch: Dictionary = r.chapter(1).duplicate(true)
	ch["yeu_to_tu_phong"] = {}
	ch["so_do_chien_dau"] = ["a", "b", "c", "d", "e", "f", "g"]
	r.chapters[1] = ch
	var st := RunState.new()
	st.chapter = 1
	st.room_index = 9
	var rng := RandomNumberGenerator.new()
	st.recent_maps = ["a", "b", "c", "d", "e", "f"]
	for i in 10:
		rng.seed = i
		t.eq(RoomRunner.pick_map(r, st, rng), "g", "còn 1 sơ đồ chưa gặp trong 8 gần nhất → rút nó")
	st.recent_maps = ["a", "b", "c", "d", "e", "f", "g"]
	var got := {}
	for i in 30:
		rng.seed = i
		got[RoomRunner.pick_map(r, st, rng)] = true
	t.check(got.keys().all(func(m: Variant) -> bool: return m in ["a", "b"]), "bể cạn → lùi về không trùng 5 gần nhất (%s)" % str(got.keys()))
	return true



## Chơi thử M1 lượt 2 (K2, người chơi 1 + 2): hết rồng thì Long Quân đáp sát mép hồ / mỏm đá đúng chỗ Thuồng Luồng trồi. Phòng có trùm:
## chỗ đáp cách mép ô `~` và mọi mảnh trùm ≥ `long_khi.dap_cach_trum` (48 px), kéo về ô đi được gần nhất. Không trùm: giữ luật cũ.
func test_dragon_lands_away_from_boss_lake(t: Object) -> bool:
	var w := sandbox()
	var T: GDScript = load(CORE)
	var rows: Array = T.call("open_rows")
	for y in range(6, 14):
		rows[y] = "#.....~~~~.....#"
	w.grid = Grid.from_rows(rows)
	w.nav.invalidate()
	var p := w.player
	var need := float(p.stats["dragon_land_clear"])
	t.near(need, 48.0, 0.001, "dap_cach_trum = 48 px")
	var shore := Grid.cell_center(Vector2i(5, 10))   # ô sàn ngay sát mép hồ trái
	# Không có trùm: đứng được thì giữ nguyên.
	p.pos = shore
	t.check(not LongKhi.land_player(w, p), "không trùm: sát mép hồ vẫn đứng được → không dời")
	# Có trùm (đầu nằm ở mép hồ, chuỗi 3 đốt dọc mép).
	var boss := dummy(w, Grid.cell_center(Vector2i(6, 10)), 100000.0)
	boss.boss = true
	boss.chain = Chain.make(3, boss.pos, Vector2.DOWN, 12.0, 10.0, 0.5, 0.0)
	w.boss_uid = boss.uid
	p.pos = shore
	t.check(LongKhi.land_player(w, p), "có trùm: sát mép hồ → dời")
	t.check(not w.grid.circle_blocked(p.pos, float(p.stats["hb_wall"]), false), "chỗ đáp đứng được")
	var min_deep := INF
	for cy in Grid.H:
		for cx in Grid.W:
			if w.grid.tile(Vector2i(cx, cy)) == Grid.DEEP:
				var r := Rect2(cx * Grid.TILE, cy * Grid.TILE, Grid.TILE, Grid.TILE)
				var dx := maxf(maxf(r.position.x - p.pos.x, p.pos.x - r.end.x), 0.0)
				var dy := maxf(maxf(r.position.y - p.pos.y, p.pos.y - r.end.y), 0.0)
				min_deep = minf(min_deep, sqrt(dx * dx + dy * dy))
	t.check(min_deep >= need, "cách mép nước sâu ≥ 48 px (%.0f)" % min_deep)
	for i in boss.chain.size():
		t.check(p.pos.distance_to(boss.chain.pos[i]) - boss.chain.radius[i] >= need, "cách mảnh trùm %d ≥ 48 px" % i)
	# M2: cách đầu trùm ≥ 96 px (`dap_cach_dau_trum`) + không góc kẹt → xa hơn M1 (≤ 64 px).
	t.check(p.pos.distance_to(boss.chain.pos[0]) >= 96.0, "cách đầu trùm ≥ 96 px (%.0f)" % p.pos.distance_to(boss.chain.pos[0]))
	t.check(p.pos.distance_to(shore) <= 128.0, "kéo về ô gần nhất thỏa điều kiện (%.0f px)" % p.pos.distance_to(shore))
	# Đã đủ xa: giữ nguyên.
	var keep := p.pos
	t.check(not LongKhi.land_player(w, p), "đã cách ≥ 48 px → không dời")
	t.eq(p.pos, keep, "giữ nguyên chỗ")
	# Qua Hóa Rồng thật: hết rồng trên mép hồ → DRAGON_ENDED.pos = chỗ đáp an toàn.
	p.pos = shore
	p.long_khi = 100.0
	w.step(InputFrame.new(Vector2.ZERO, true))
	t.eq(p.state, Player.State.DRAGON, "hóa rồng")
	var ended := {}
	for i in 400:
		p.pos = shore   # giữ đầu rồng ở mép hồ tới lúc hết
		var ev := w.step(idle())
		if count_type(ev, Events.DRAGON_ENDED) > 0:
			ended = first_of(ev, Events.DRAGON_ENDED)
			break
	t.check(not ended.is_empty(), "rồng hết")
	t.check(bool(ended.get("landed", false)), "landed = true")
	t.check(p.pos.distance_to(boss.pos) - boss.radius >= need, "đáp xa đầu trùm ≥ 48 px")
	return true


## Chơi thử M1 lượt 2 (T1, người chơi 1): trồi −20 rồi vòng đạn −8 trong < 1 s. Trúng đòn ≥ `nguong_trung_nang` (15) → bất tử
## `bat_tu_sau_trung_nang` (1,0 s) thay 0,6 s, đủ để vòng đạn tỏa từ cùng chỗ vượt qua người (90 px/s so với chạy 72 px/s).
func test_heavy_hit_longer_invuln(t: Object) -> bool:
	var w := sandbox()
	var p := w.player
	t.check(w.damage_player(8.0, "dan", p.pos), "trúng nhẹ")
	t.eq(p.invuln_steps, 36, "đòn 8: bất tử 0,6 s")
	p.invuln_steps = 0
	t.check(w.damage_player(20.0, "lan_troi", p.pos), "trúng nặng")
	t.eq(p.invuln_steps, 60, "đòn 20 (≥ 15): bất tử 1,0 s")
	p.invuln_steps = 0
	t.check(w.damage_player(15.0, "x", p.pos), "trúng đúng ngưỡng")
	t.eq(p.invuln_steps, 60, "đòn 15: bất tử 1,0 s")
	return true


## Pixel 3 lượt 2: khựng vào phòng 10 do biên dịch `boss/thuong_luong.gd` trên luồng chính. `EnemyAI.prefetch` xin nạp nền mọi script AI
## quái + trùm của data; `create_boss` / `create` lấy được script thật (không rơi về lớp nền); `clear_cache` lấy nốt lượt treo.
func test_ai_prefetch(t: Object) -> bool:
	EnemyAI.clear_cache()
	var r := RulesData.get_default()
	var n := EnemyAI.prefetch(r)
	t.check(n >= 2, "xin nạp nền ≥ 2 script (%d)" % n)
	t.eq(EnemyAI.prefetch(r), 0, "gọi lại: không xin trùng")
	var boss_ai := EnemyAI.create_boss("chau_chau_chua", r.boss("chau_chau_chua"))
	t.check(boss_ai is ChauChauChuaAI, "create_boss sau prefetch: ChauChauChuaAI")
	var ai := EnemyAI.create("ban_thang", {})
	t.check(ai.get_script() != EnemyAI, "create sau prefetch: script AI thật")
	EnemyAI.clear_cache()
	return true


## Chơi thử M1 lượt 3 (C2, Pixel 3 + người chơi 1): hạ Thuồng Luồng ở phòng 10 thì lõi dựng phòng 11 làm nền Kết quả và hồi máu 88 → 100.
## `cai_dat_luat.het_sau = 10` (main.gd `--het-sau`, mặc định M1): trùm phụ chết → vỏ sò vẫn bay về, KHÔNG hồi máu, KHÔNG mời thẻ, KHÔNG mở
## cửa, ~1,5 s sau là hết lượt `het_lat_cat` ở phòng 10 (không ROOM_STARTED phòng 11). Không có khóa → luật cũ (hồi máu + thẻ + cửa).
func test_het_lat_cat_dung_o_phong_trum(t: Object) -> bool:
	var rules := custom_rules()
	var w := world_at(10, rules, {}, {"cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": false, "het_sau": 10}})
	w.take_events()
	t.check(w.is_slice_end_room(), "phòng 10 là phòng cuối lát cắt")
	var b := w.get_boss()
	w.player.hp = 88
	kill_now(w, b)
	var ev := w.step(idle())
	t.check(not first_of(ev, Events.ROOM_CLEARED).is_empty(), "trùm chết vẫn là sạch phòng")
	t.check(not first_of(ev, Events.PICKUPS_ATTRACTED).is_empty(), "vỏ sò vẫn bay về")
	t.eq(count_type(ev, Events.DOOR_OPENED), 0, "không mở cửa")
	t.check(not w.grid.door_open, "cửa vẫn đóng")
	t.eq(w.player.hp, 88, "không hồi 20% máu trùm phụ")
	var ended := {}
	var started_11 := false
	var asked := false
	var at := -1
	for i in 200:
		for e: Dictionary in w.step(idle()):
			if e["type"] == Events.RUN_ENDED:
				ended = e
				at = i
			elif e["type"] == Events.ROOM_STARTED:
				started_11 = true
			elif e["type"] == Events.DECISION_NEEDED:
				asked = true
		if w.is_over():
			break
	t.check(w.is_over(), "hết lượt")
	t.eq(w.result, World.RESULT_SLICE, "kết quả het_lat_cat")
	t.eq(str(ended.get("result", "")), World.RESULT_SLICE, "RUN_ENDED result het_lat_cat")
	t.eq(int(ended.get("room", 0)), 10, "RUN_ENDED room 10")
	t.check(at >= 85 and at <= 95, "hết lượt ~1,5 s sau khi hạ trùm (bước %d) — khoảnh khắc trùm gục" % at)
	t.check(not started_11, "không dựng phòng 11")
	t.check(not asked, "không mời chọn thẻ")
	t.eq(w.state.room_index, 10, "vẫn ở phòng 10")
	t.eq(w.player.hp, 88, "máu giữ nguyên tới Kết quả")
	# Không có khóa het_sau: luật cũ.
	var w2 := world_at(10, rules)
	t.check(not w2.is_slice_end_room(), "không có het_sau → không phải phòng cuối")
	w2.player.hp = 50
	kill_now(w2, w2.get_boss())
	w2.step(idle())
	t.eq(w2.player.hp, 66, "không có het_sau: vẫn hồi 20% (50 + 16)")
	t.check(w2.grid.door_open, "không có het_sau: mở cửa")
	return true


## Lát cắt hết ở phòng chiến đấu (`--het-sau=2`): sạch phòng → không thẻ, không cửa, vỏ sò bay về xong là `het_lat_cat` ở phòng 2.
## Phòng cuối là Miếu (`--het-sau=5`): dâng hương xong đi cửa → hết lượt, không dựng phòng 6. `het_sau ≥ so_phong` → bỏ qua (thắng như cũ).
func test_het_lat_cat_phong_thuong_va_mieu(t: Object) -> bool:
	var rules := custom_rules()
	var cfg := {"cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": false, "het_sau": 2}}
	var w := world_at(2, rules, {"bat_tu": true}, cfg)
	w.take_events()
	w.room.wave_index = w.room.waves_total
	for e in w.enemies:
		if e.alive:
			kill_now(w, e)
	var asked := false
	var doors := 0
	for i in 300:
		for e in w.enemies:
			if e.alive:
				kill_now(w, e)   # quái tách (Ốc) đẻ con khi chết: hạ tiếp
		for e: Dictionary in w.step(idle()):
			if e["type"] == Events.DECISION_NEEDED:
				asked = true
			elif e["type"] == Events.DOOR_OPENED:
				doors += 1
		if w.is_over():
			break
	t.eq(w.result, World.RESULT_SLICE, "phòng 2 cuối lát cắt: het_lat_cat")
	t.eq(w.state.room_index, 2, "phòng 2")
	t.check(not asked and doors == 0, "không thẻ, không mở cửa")
	cfg["cai_dat_luat"]["het_sau"] = 5
	var m := world_at(5, rules, {}, cfg)
	m.take_events()
	m.player.pos = m.room.shrine_pos + Vector2(0, 40)
	m.step(idle())
	t.eq(m.awaiting_kind, RunDecision.SHRINE, "Miếu cuối lát cắt vẫn dâng hương")
	m.apply_decision(RunDecision.new(m.step_index, RunDecision.SHRINE, "heal"))
	m.player.pos = Grid.cell_center(m.grid.door_cells[1]) + Vector2(0, 4)
	for i in 30:
		m.step(InputFrame.new(Vector2.UP))
		if m.is_over():
			break
	t.eq(m.result, World.RESULT_SLICE, "đi cửa Miếu cuối lát cắt: het_lat_cat")
	t.eq(m.state.room_index, 5, "không dựng phòng 6")
	cfg["cai_dat_luat"]["het_sau"] = 20
	var z := world_at(10, rules, {}, cfg)
	t.check(not z.is_slice_end_room(), "het_sau = so_phong: không cắt")
	return true


## Pixel 3 lượt 3 §4 số 7: kéo lên bàn thờ rồi nhả ngón → đứng trên mặt trống đồng (cách ô M gần nhất 24–48 px) mà Miếu không mở.
## Vùng dâng hương = `mieu.ban_kinh` (54 px) quanh TÂM khối M — mép mặt trống đồng nướng (r 56). Đứng yên (không input) trong vùng là mở.
func test_mieu_mo_khi_dung_tren_dia(t: Object) -> bool:
	var rules := RulesData.get_default()
	var w := world_at(5, rules)
	w.take_events()
	var c := w.room.shrine_pos
	t.near(RoomRunner.shrine_radius(w), 54.0, 0.001, "mieu.ban_kinh = 54 px")
	w.player.pos = c + Vector2(0, 58)
	w.step(idle())
	t.check(not w.is_awaiting(), "ngoài mặt trống (58 px): chưa mở")
	for off: Vector2 in [Vector2(0, 50), Vector2(-36, 36), Vector2(40, 30)]:
		var w2 := world_at(5, rules)
		w2.player.pos = w2.room.shrine_pos + off
		w2.step(idle())
		t.eq(w2.awaiting_kind, RunDecision.SHRINE, "đứng yên trên mặt trống %s → mở Miếu" % str(off))
	return true


## Cửa phòng 9 mở → DOOR_OPENED.next_boss = "thuong_luong" (view nạp trước hình trùm; Pixel 3 lượt 3 khựng vào phòng 10 147,8 ms).
func test_door_opened_next_boss(t: Object) -> bool:
	var rules := RulesData.get_default()
	var w := world_at(9, rules, {"bat_tu": true})
	t.eq(RoomRunner.predict_next_boss(w), str(rules.chapter(5).get("trum_phu", "")), "phòng 9 → trùm phụ phòng 10")
	var w8 := world_at(8, rules, {"bat_tu": true})
	t.eq(RoomRunner.predict_next_boss(w8), "", "phòng 8 → phòng 9 không có trùm")
	w.take_events()
	w.room.wave_index = w.room.waves_total
	for e in w.enemies:
		if e.alive:
			kill_now(w, e)
	var nb := "?"
	for i in 300:
		for e in w.enemies:
			if e.alive:
				kill_now(w, e)
		var d := first_of(w.step(idle()), Events.DOOR_OPENED)
		if not d.is_empty():
			nb = str(d.get("next_boss", "?"))
			break
	t.eq(nb, "chau_chau_chua", "door_opened.next_boss")
	var cut := world_at(10, rules, {}, {"cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": false, "het_sau": 10}})
	t.eq(RoomRunner.predict_next_map(cut), "", "phòng cuối lát cắt: không đoán sơ đồ kế")
	return true
