extends RefCounted
## Test bot và mô phỏng (luồng C, docs/07 §9.3): mức bot, né đạn cơ bản, trễ phản xạ, vùng báo trước, quyết định thẻ/hồi sinh,
## bot chỉ đọc World, lượt bot tất định + phát lại cùng băm, công cụ tools/mo_phong.gd chạy được.


# ---------------------------------------------------------------- tiện ích

static func open_rows() -> Array:
	var rows: Array = ["######DDD#######"]
	for y in range(1, 25):
		rows.append("#..............#" if y != 24 else "#.......P......#")
	rows.append("################")
	return rows


## World chạy trong phòng trống (viền tường), người chơi giữa phòng, một quái bù nhìn ở trên (để bot có mục tiêu), không đợt mới.
static func sandbox(seed_v: int = 1) -> World:
	var w := World.new()
	w.start(BotSim.make_header({"seed": seed_v}))
	w.take_events()
	w.enemies.clear()
	w.enemy_bullets.clear()
	w.telegraphs.clear()
	w.grid = Grid.from_rows(open_rows())
	w.player.reset_for_room(Vector2(128, 240))
	w.room.wave_index = w.room.waves_total
	w.room.cleared = false
	w.room.card_delay_steps = -1
	var e := Spawner.make_enemy(w, "tom_binh", Vector2(128, 120), false)
	e.ai.clear()
	e.spawn_steps = 0
	e.hp_max = 1.0e6
	e.hp = 1.0e6
	e.contact_damage = 0.0
	w.enemies.append(e)
	return w


## Bot của mức `level` nhưng tắt mô hình "lơ đãng" (M1) — để test khả năng né (khả năng tối đa của mức, không phải lỗi người chơi).
static func sharp(w: World, level: String) -> BotInput:
	var b := BotInput.for_world(w, level)
	b.brain.profile.lapse_rate = 0.0
	return b


static func count_hits(w: World, src: InputSource, n_steps: int) -> int:
	var hits := 0
	for i in n_steps:
		for e in w.step(src.next_frame(w)):
			if e["type"] == Events.PLAYER_HIT:
				hits += 1
	return hits


# ---------------------------------------------------------------- mức bot

func test_bot_profiles_table(t: Object) -> bool:
	var expect := {"de": [0.35, 0.3, 25.0], "trung_binh": [0.20, 0.5, 12.0], "gioi": [0.10, 0.7, 5.0], "hoan_hao": [0.0, 1.0, 0.0]}
	for level: String in expect:
		var p := BotProfiles.make(level)
		var row: Array = expect[level]
		t.eq(p.name, level, "tên mức")
		t.near(p.reaction_s, float(row[0]), 0.0001, level + ": trễ phản xạ (07 §9.3)")
		t.near(p.lookahead_s, float(row[1]), 0.0001, level + ": tầm nhìn trước")
		t.near(p.noise_deg, float(row[2]), 0.0001, level + ": nhiễu hướng")
		t.eq(p.think_every_steps, 3, level + ": 20 lần/giây")
		t.eq(p.directions, 16, level + ": 16 hướng + đứng yên")
	t.check(BotProfiles.make("hoan_hao").foresee, "hoan_hao biết trước đạn sắp bắn")
	t.check(not BotProfiles.make("trung_binh").foresee, "trung_binh không biết trước")
	t.check(not BotProfiles.has_level("sieu_nhan"), "mức lạ")
	t.eq(BotProfiles.DEFAULT, "trung_binh", "mức chuẩn cân bằng")
	return true


# ---------------------------------------------------------------- né đạn

func test_bot_dodges_single_bullet(t: Object) -> bool:
	for k in 8:
		var ang := TAU * float(k) / 8.0 + 0.3
		var w := sandbox(10 + k)
		var p := w.player.pos
		var from := p + Vector2.RIGHT.rotated(ang) * 90.0
		w.spawn_enemy_bullet(from, (p - from).normalized() * 90.0, 3.0, 8.0)
		t.eq(count_hits(w, InputSource.new(), 90), 1, "hướng %d: đứng yên thì trúng" % k)
		var w2 := sandbox(10 + k)
		w2.spawn_enemy_bullet(from, (p - from).normalized() * 90.0, 3.0, 8.0)
		t.eq(count_hits(w2, sharp(w2, "trung_binh"), 90), 0, "hướng %d: bot trung_binh né được" % k)
	return true


func test_bot_dodges_fan_and_stream(t: Object) -> bool:
	var w := sandbox(3)
	var bot := sharp(w, "trung_binh")
	var hits := 0
	# 6 loạt quạt 3 viên (±20°) bắn về phía người chơi mỗi 0,8 s từ quái bù nhìn, tốc 90 (Tôm Binh), như đòn thật nhưng dày hơn.
	for volley in 6:
		var src := w.enemies[0].pos
		var aim := (w.player.pos - src).normalized()
		for j: int in [-1, 0, 1]:
			w.spawn_enemy_bullet(src, aim.rotated(deg_to_rad(20.0 * j)) * 90.0, 3.0, 8.0)
		hits += count_hits(w, bot, 48)
	hits += count_hits(w, bot, 120)
	t.eq(hits, 0, "bot trung_binh né hết 6 loạt quạt")
	t.check(w.player.shots_fired > 0, "giữa các loạt vẫn đứng lại bắn (%d đòn)" % w.player.shots_fired)
	return true


func test_bot_reaction_delay(t: Object) -> bool:
	# Viên tới sau ≈ 0,17 s (< trễ 0,20 s của trung_binh) → trung_binh trúng; hoan_hao (trễ 0) né được.
	var res := {}
	for level: String in ["trung_binh", "hoan_hao"]:
		var w := sandbox(5)
		var p := w.player.pos
		w.spawn_enemy_bullet(p + Vector2(-22, 0), Vector2(90, 0), 3.0, 8.0)
		res[level] = count_hits(w, sharp(w, level), 60)
	t.eq(res["trung_binh"], 1, "trung_binh chưa thấy viên kịp (trễ phản xạ)")
	t.eq(res["hoan_hao"], 0, "hoan_hao né được")
	return true


func test_bot_leaves_telegraph(t: Object) -> bool:
	var w := sandbox(6)
	var center := w.player.pos
	w.add_telegraph(Telegraph.ring(center, 24.0, 0.7, 0, 20.0))
	var line_from := w.player.pos + Vector2(-100, 0)
	var bot := sharp(w, "trung_binh")
	for i in 42:
		w.step(bot.next_frame(w))
	t.check(w.player.pos.distance_to(center) > 24.0 + 4.0, "ra khỏi vòng báo trước trước khi đánh xuống (cách tâm %.1f)" %
		w.player.pos.distance_to(center))
	# Vạch: đứng trên vạch rộng 16 thì bước ra.
	var w2 := sandbox(7)
	w2.add_telegraph(Telegraph.line(line_from, Vector2.RIGHT, 200.0, 16.0, 0.7, 0, 20.0))
	var bot2 := sharp(w2, "trung_binh")
	for i in 42:
		w2.step(bot2.next_frame(w2))
	t.check(absf(w2.player.pos.y - line_from.y) > 8.0 + 4.0, "ra khỏi vạch (lệch %.1f px)" % absf(w2.player.pos.y - line_from.y))
	return true


func test_bot_stands_to_attack_when_safe(t: Object) -> bool:
	var w := sandbox(8)
	var bot := sharp(w, "trung_binh")
	for i in 120:
		w.step(bot.next_frame(w))
	t.check(w.player.shots_fired >= 1, "không có đạn thì đứng bắn (%d đòn trong 2 s)" % w.player.shots_fired)
	t.eq(w.player.pos, Vector2(128, 240), "không đi lung tung khi an toàn và có đường bắn")
	return true


func test_bot_leaves_spike_when_safe(t: Object) -> bool:
	# Không đạn, có đường bắn, nhưng đang đứng trên gai → không được đứng yên bắn mà phải bước ra (mọi mức).
	for level: String in BotProfiles.NAMES:
		var w := sandbox(12)
		var cell := Grid.cell_of(w.player.pos)
		w.grid.set_tile(cell, Grid.SPIKE)
		var bot := sharp(w, level)
		for i in 60:
			w.step(bot.next_frame(w))
		t.check(Grid.cell_of(w.player.pos) != cell, "%s: bước ra khỏi ô gai (đang ở %s)" % [level, str(w.player.pos)])
	return true


## Cảnh dày cho đo thời gian nghĩ: phòng trống, 12 Tôm Binh đứng yên, `n_bullets` đạn quanh người chơi (nửa ngắm vào người, nửa hướng
## ngẫu nhiên), đạn đã đủ tuổi để mọi mức đều "thấy".
static func dense_scene(seed_v: int, n_bullets: int) -> World:
	var w := sandbox(seed_v)
	w.enemies.clear()
	w.enemy_bullet_cap = World.ENEMY_BULLET_CAP
	for i in 12:
		var e := Spawner.make_enemy(w, "tom_binh", Vector2(32 + (i % 6) * 38, 60 + int(i / 6.0) * 60), false)
		e.ai.clear()
		e.spawn_steps = 0
		e.hp = 1.0e9
		e.hp_max = 1.0e9
		w.enemies.append(e)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var p := w.player.pos
	for b in n_bullets:
		var bp := p + Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(24.0, 160.0)
		var v := (p + Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30)) - bp).normalized() if b % 2 == 0 \
			else Vector2.RIGHT.rotated(rng.randf() * TAU)
		w.spawn_enemy_bullet(bp, v * 90.0, 3.0, 8.0)
	for b in w.enemy_bullets.count:
		w.enemy_bullets.age[b] = 1.0
	return w


func test_bot_think_budget(t: Object) -> bool:
	# Ngân sách thời gian một lần nghĩ (BotInput nghĩ mỗi 3 bước) ở cảnh 60 đạn + 12 quái — để 500 lượt/chương ≈ 25 phút với 8 tiến
	# trình (07 §9.3) và bước World 0,5 ms (07 §10) còn chỗ. Đo trên Mac M1 (máy đang tải ≈ 4–7), trung bình µs/lần nghĩ:
	# de ≈ 160, trung_binh ≈ 300, gioi ≈ 570, hoan_hao ≈ 930 (trước khi cắt bớt việc: ≈ 2,5–3 lần thế). Ngưỡng ≈ ×3 để không vỡ vì máy
	# bận; vượt ngưỡng = thuật toán chậm đi thật. trung_binh 300 µs / 3 bước ≈ 0,1 ms mỗi bước.
	var limits := {"de": 600, "trung_binh": 1000, "gioi": 1800, "hoan_hao": 3000}
	var report := PackedStringArray()
	for level: String in BotProfiles.NAMES:
		var total := 0
		var n := 0
		for rep in 3:
			var w := dense_scene(200 + rep, 60)
			t.eq(w.enemy_bullets.count, 60, "cảnh đủ 60 đạn")
			var brain := BotBrain.new(BotProfiles.make(level), 1)
			brain.think(w)  # khởi động (cấp phát mảng)
			for k in 15:
				var t0 := Time.get_ticks_usec()
				brain.think(w)
				total += Time.get_ticks_usec() - t0
				n += 1
		var avg := total / maxi(1, n)
		report.append("%s %d µs" % [level, avg])
		t.check(avg <= int(limits[level]), "%s: %d µs/lần nghĩ ≤ %d (60 đạn + 12 quái)" % [level, avg, int(limits[level])])
	print("    thời gian nghĩ (60 đạn + 12 quái): ", ", ".join(report))
	return true


func test_bot_is_read_only(t: Object) -> bool:
	var w := sandbox(9)
	var p := w.player.pos
	w.spawn_enemy_bullet(p + Vector2(-60, 0), Vector2(90, 0), 3.0, 8.0)
	for i in 20:
		w.step(InputFrame.new())
	var h := w.state_hash()
	var rng_before := w.rng.rule_state()
	var brain := BotBrain.new(BotProfiles.make("hoan_hao"), 1)
	for i in 10:
		brain.think(w)
	t.eq(w.state_hash(), h, "bot nghĩ không đổi trạng thái World")
	t.eq(w.rng.rule_state(), rng_before, "bot không dùng RNG của World")
	return true


# ---------------------------------------------------------------- quyết định

func test_bot_card_and_revive_decisions(t: Object) -> bool:
	var w := sandbox(11)
	var brain := BotBrain.new(BotProfiles.make(), 3)
	var opts := PackedStringArray(["kim_da_tia", Skills.HEAL_CARD, "thuy_song_cham"])
	w.player.hp = 30
	t.eq(brain.choose_card(w, opts), 1, "máu < 50% → thẻ Hồi")
	w.player.hp = w.player.hp_max
	for i in 50:
		t.check(brain.choose_card(w, opts) != 1, "máu đầy → không phí lượt chọn vào thẻ Hồi")
	# Thưởng cùng hành: đã có 3 chồng Kim → Kim được chọn nhiều hơn Thủy.
	w.skills.stacks = {"kim_ban_cheo": 2, "kim_da_tia": 1}
	var two := PackedStringArray(["kim_xuyen_giap", "thuy_song_cham"])
	var n_kim := 0
	for i in 400:
		if brain.choose_card(w, two) == 0:
			n_kim += 1
	t.check(n_kim > 220, "thưởng cùng hành (Kim %d/400, kỳ vọng ≈ 246)" % n_kim)
	# Quyết định qua World thật.
	w.offer_cards()
	var d := brain.decide(w)
	t.eq(d.kind, RunDecision.CARD, "đang chờ thẻ → quyết định thẻ")
	t.eq(d.step, w.step_index, "đúng bước")
	t.check(w.apply_decision(d), "World nhận quyết định")
	# Ba ô đều là thẻ Hồi, máu đầy, còn lượt đổi miễn phí → đổi thẻ.
	w._begin_decision(RunDecision.CARD, PackedStringArray([Skills.HEAL_CARD, Skills.HEAL_CARD, Skills.HEAL_CARD]))
	var rr := brain.decide(w)
	t.eq([rr.kind, rr.value], [RunDecision.REROLL, "free"], "toàn thẻ Hồi → đổi thẻ miễn phí")
	# Hồi sinh theo chính sách.
	w._begin_decision(RunDecision.REVIVE, PackedStringArray(["ad", "gem", "no"]))
	t.eq(brain.decide(w).value, "no", "mặc định không hồi sinh")
	brain.profile.revive = "ad"
	t.eq(brain.decide(w).value, "ad", "chính sách ad")
	return true


# ---------------------------------------------------------------- lượt bot, tất định, phát lại

func test_bot_run_progresses_and_replays(t: Object) -> bool:
	var header := BotSim.make_header({"seed": 4242, "bat_tu": true})
	var r := BotSim.run(header, "trung_binh", World.steps(75.0), "no", true)
	t.eq((r["loi"] as Array).size(), 0, "không lỗi: %s" % str(r["loi"]))
	t.check(int(r["phong"]) >= 2, "qua được phòng 1 (sạch phòng → chọn thẻ → đi vào cửa), tới phòng %d" % int(r["phong"]))
	t.check((r["ky_nang"] as Array).size() + int(r["the_hoi"]) >= 1, "đã chọn thẻ qua RunDecision")
	t.check(int(r["don"]) > 10 and int(r["ha_quai"]) > 3, "bắn và hạ quái (%d đòn, %d quái)" % [int(r["don"]), int(r["ha_quai"])])
	var rec: Dictionary = r["ban_ghi"]
	t.eq(str((rec["tao_boi"] as Dictionary)["cong_cu"]), "BotInput", "bản ghi đánh dấu nguồn sinh")
	t.check((rec["decisions"] as Array).size() >= 1, "bản ghi có quyết định")
	var rp := RunRecorder.replay(rec)
	t.eq(str(rp["hash"]), str(r["bam_cuoi"]), "phát lại lượt bot cùng băm")
	var r2 := BotSim.run(header, "trung_binh", World.steps(75.0), "no", false)
	t.eq(str(r2["bam_cuoi"]), str(r["bam_cuoi"]), "cùng seed + cùng mức → cùng lượt (bot tất định)")
	var r3 := BotSim.run(BotSim.make_header({"seed": 4243, "bat_tu": true}), "trung_binh", World.steps(75.0))
	t.check(str(r3["bam_cuoi"]) != str(r["bam_cuoi"]), "seed khác → lượt khác")
	return true


func test_bot_all_levels_short_run(t: Object) -> bool:
	# Mỗi mức chạy một lượt thật 40 s (bất tử) qua BotSim.run: không lỗi, không kẹt, World nhận mọi quyết định, phát lại cùng băm.
	for level: String in BotProfiles.NAMES:
		var header := BotSim.make_header({"seed": 31, "bat_tu": true})
		var r := BotSim.run(header, level, World.steps(40.0), "no", true)
		t.eq((r["loi"] as Array).size(), 0, "%s: không lỗi: %s" % [level, str(r["loi"])])
		t.check(not str(r["ket_qua"]) in ["ket", "loi"], "%s: không kẹt / lỗi (%s)" % [level, r["ket_qua"]])
		t.check(int(r["ha_quai"]) >= 1, "%s: hạ được quái (%d)" % [level, int(r["ha_quai"])])
		var rp := RunRecorder.replay(r["ban_ghi"])
		t.eq(str(rp["hash"]), str(r["bam_cuoi"]), "%s: phát lại cùng băm" % level)
	return true


func test_bot_revive_clears_death_cause(t: Object) -> bool:
	# Chết rồi được hồi sinh → nguyen_nhan xóa (không in "chết vì" cho lượt còn sống), còn ghi lại ở chet_vi / hoi_sinh.
	var r := {"nguyen_nhan": "", "hoi_sinh": 0, "chet_vi": []}
	var ev: Array[Dictionary] = [{"type": Events.PLAYER_DIED, "source": "dan"}]
	BotSim._absorb(r, {}, ev, null)
	t.eq(r["nguyen_nhan"], "dan", "chết → có nguyên nhân")
	var ev2: Array[Dictionary] = [{"type": Events.PLAYER_REVIVED, "how": "ad"}]
	BotSim._absorb(r, {}, ev2, null)
	t.eq([r["nguyen_nhan"], r["hoi_sinh"], r["chet_vi"]], ["", 1, ["dan"]], "hồi sinh → xóa nguyên nhân, đếm hồi sinh")
	return true


func test_bot_run_can_die(t: Object) -> bool:
	# Không bất tử, máu 1: trúng một đòn là chết → kết quả "thua", có nguyên nhân, không lỗi.
	var w := World.new()
	w.start(BotSim.make_header({"seed": 77}))
	var bot := BotInput.for_world(w, "de")
	w.player.hp = 1
	var p := w.player.pos
	w.spawn_enemy_bullet(p + Vector2(0, -12), Vector2(0, 100), 3.0, 8.0)
	var n := DemoPilot.drive(w, bot, 120)
	t.check(n > 0, "chạy được")
	t.check(w.is_over() and w.result == "thua", "chết → hỏi hồi sinh → bot chọn 'no' → thua (%s)" % w.result)
	return true


func test_mo_phong_tool(t: Object) -> bool:
	var out: Array = []
	var args := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tools/mo_phong.gd", "--",
		"--lan=1", "--phut=0.5", "--seed=3", "--kiem-phat-lai"])
	var code := OS.execute(OS.get_executable_path(), args, out, true)
	var text := "".join(PackedStringArray(out))
	t.eq(code, 0, "mo_phong.gd thoát 0\n" + text.right(600))
	t.check(text.find("Tiêu chí M0b (3)") >= 0, "in dòng tiêu chí thời gian")
	t.check(text.find("phát lại khớp") >= 0, "phát lại lượt bot khớp băm")
	t.check(text.find("SCRIPT ERROR") < 0, "không SCRIPT ERROR")
	# Cờ sai → mã 2, không chạy (không in dòng tiêu chí giả).
	for bad: String in ["--vu-khi=khong_co", "--chuong=2", "--do-kho=sieu_kho", "--hoi-sinh=co", "--phut=0", "--tong-phut=-1",
			"--luyen-trum=15", "--phong=0", "--ky-nang=khong_co", "--bot-tham-so=lapse_rate"]:
		var out2: Array = []
		var args2 := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tools/mo_phong.gd",
			"--", bad, "--tong-phut=1"] if bad == "--phut=0" else ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s",
			"res://tools/mo_phong.gd", "--", bad])
		var code2 := OS.execute(OS.get_executable_path(), args2, out2, true)
		var text2 := "".join(PackedStringArray(out2))
		t.eq(code2, 2, "%s → mã 2\n%s" % [bad, text2.right(300)])
		t.check(text2.find("Tiêu chí M0b (3)") < 0, "%s: không in kết quả" % bad)
	return true


func test_sample_profile_trong(t: Object) -> bool:
	var pf := BotSim.load_profile("res://tests/ho_so/trong.json")
	t.eq(pf.keys().size(), 3, "đọc được mat_trong, vu_khi, ky_nang_mo")
	var h := BotSim.make_header({"seed": 1, "ho_so": pf})
	var h0 := BotSim.make_header({"seed": 1})
	t.eq(World.canonical(h["ho_so"]), World.canonical(h0["ho_so"]), "hồ sơ trống = hồ sơ mặc định của lượt")
	var full: Variant = RulesData.read_json("res://tests/ho_so/trong.json")
	for k: String in Profile.defaults():
		t.check(full is Dictionary and (full as Dictionary).has(k), "trong.json có khóa '%s' của Profile.defaults() (04 §8)" % k)
	return true


# ---------------------------------------------------------------- M1: Miếu, quái đuổi, lơ đãng, biết trước, BotSim

func test_bot_shrine_respects_options(t: Object) -> bool:
	var w := sandbox(21)
	var brain := BotBrain.new(BotProfiles.make(), 1)
	w._begin_decision(RunDecision.SHRINE, PackedStringArray(["heal", "tk_vay_rong"]))
	t.eq(brain.decide(w).value, "relic", "máu đầy + còn Thần khí → Thần khí")
	w.player.hp = 30
	t.eq(brain.decide(w).value, "heal", "máu < 50% → hồi")
	w.player.hp = w.player.hp_max
	w._begin_decision(RunDecision.SHRINE, PackedStringArray(["heal"]))
	t.eq(brain.decide(w).value, "heal", "Miếu hết Thần khí → chỉ chọn hồi (World strict từ chối 'relic')")
	w.strict = true
	t.check(w.apply_decision(brain.decide(w)), "World strict nhận quyết định")
	return true


## Quái đuổi theo chậm hơn người (Ốc Con 50 px/s): bot phải đứng lại bắn được, không thả diều mãi (lỗi M1: 27/48 lượt KẸT ở phòng 2).
func test_bot_kills_chaser(t: Object) -> bool:
	for level: String in ["de", "trung_binh", "hoan_hao"]:
		var w := sandbox(22)
		w.enemies.clear()
		var e := Spawner.make_enemy(w, "oc_con", w.player.pos + Vector2(0, -60), false, true)
		w.add_enemy(e)
		var bot := BotInput.for_world(w, level)
		var steps := 0
		while e.alive and steps < 60 * 15:
			w.step(bot.next_frame(w))
			steps += 1
		t.check(not e.alive, "%s: hạ Ốc Con đuổi theo trong 15 s (%.1f s, máu %d)" % [level, steps / 60.0, w.player.hp])
	return true


func test_bot_lapse_model(t: Object) -> bool:
	var tb := BotProfiles.make("trung_binh")
	t.check(tb.lapse_rate > 0.0 and tb.lapse_s > 0.0 and tb.lapse_freeze, "trung_binh có mô hình lơ đãng")
	t.eq(BotProfiles.make("hoan_hao").lapse_rate, 0.0, "hoan_hao không lơ đãng")
	t.check(BotProfiles.make("de").lapse_rate * BotProfiles.make("de").lapse_s > tb.lapse_rate * tb.lapse_s, "de lơ đãng nhiều hơn trung_binh")
	t.check(BotProfiles.make("gioi").lapse_rate * BotProfiles.make("gioi").lapse_s < tb.lapse_rate * tb.lapse_s, "gioi ít hơn trung_binh")
	# Cùng cảnh 6 loạt quạt × 6 seed: bot có lơ đãng trúng nhiều hơn bot tắt lơ đãng (= 0).
	var hits := {"sharp": 0, "lapse": 0}
	for seed_v in 6:
		for mode: String in hits:
			var w := sandbox(40 + seed_v)
			var bot := sharp(w, "trung_binh") if mode == "sharp" else BotInput.for_world(w, "trung_binh")
			for volley in 6:
				var src := w.enemies[0].pos
				var aim := (w.player.pos - src).normalized()
				for j: int in [-1, 0, 1]:
					w.spawn_enemy_bullet(src, aim.rotated(deg_to_rad(20.0 * j)) * 90.0, 3.0, 8.0)
				hits[mode] = int(hits[mode]) + count_hits(w, bot, 48)
	t.eq(int(hits["sharp"]), 0, "tắt lơ đãng: né hết")
	t.check(int(hits["lapse"]) > 0, "có lơ đãng: trúng vài viên (%d)" % int(hits["lapse"]))
	# Sạch phòng thì không lơ đãng (đi thẳng tới cửa).
	var w2 := sandbox(9)
	w2.room.cleared = true
	var b2 := BotInput.for_world(w2, "de")
	b2.brain.profile.lapse_rate = 1000.0
	b2.next_frame(w2)
	t.eq(b2.brain._lapse_until, -1, "sạch phòng: không bắt đầu lơ đãng")
	return true


## Móc `forecast` của AI (luồng B, tùy chọn): hoan_hao né đạn bắn ngay sát người không báo trước; trung_binh (không biết trước) trúng.
class ForecastAI:
	extends EnemyAI
	var fire_step: int = 40
	var from: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var done: bool = false

	func tick(_e: Enemy, w: World) -> void:
		if not done and w.step_index >= fire_step:
			done = true
			w.spawn_enemy_bullet(from, vel, 3.0, 8.0)

	func forecast(_e: Enemy, w: World, _horizon: float) -> Array:
		if done:
			return []
		return [{"pos": from, "vel": vel, "radius": 3.0, "t": float(fire_step - w.step_index) * World.DT}]


func test_bot_forecast_hook(t: Object) -> bool:
	var res := {}
	for level: String in ["trung_binh", "hoan_hao"]:
		var w := sandbox(23)
		var fa := ForecastAI.new()
		fa.from = w.player.pos + Vector2(-30, 0)
		fa.vel = Vector2(300, 0)   # tới người sau ≈ 0,08 s — nhanh hơn mọi trễ phản xạ (chỉ để test)
		var e := w.enemies[0]
		e.ai.clear()
		e.ai.append(fa)
		res[level] = count_hits(w, sharp(w, level), 90)
	t.eq(int(res["trung_binh"]), 1, "trung_binh không biết trước → trúng")
	t.eq(int(res["hoan_hao"]), 0, "hoan_hao đọc forecast → né trước khi đạn sinh")
	return true


func test_bot_sim_m1_fields_and_build(t: Object) -> bool:
	var rules := RulesData.get_default()
	var b1 := BotSim.random_build(rules, 7, 8)
	t.eq(b1, BotSim.random_build(rules, 7, 8), "build ngẫu nhiên tất định theo seed")
	t.eq(b1.size(), 8, "8 lần chọn")
	t.check(b1 != BotSim.random_build(rules, 8, 8), "seed khác → build khác")
	var pool := Skills.pool(rules, {}, [])
	for id: String in b1:
		t.check(pool.has(id), "build chỉ gồm kỹ năng mở sẵn: " + id)
	var h := BotSim.make_header({"seed": 5, "phong_dau": 2, "ky_nang": ["kim_da_tia"], "than_khi": ["tk_vay_rong"]})
	t.eq(int(h["go_loi"]["phong_dau"]), 2, "make_header: phong_dau → go_loi")
	var r := BotSim.run(h, "trung_binh", World.steps(120.0), "no", false, BotSim.DEFAULT_ROOM_CAP_S, null, 3)
	t.check(str(r["ket_qua"]) in ["dung", "thua"], "dừng ở phòng 3 (stop_room) — %s" % r["ket_qua"])
	for k: String in ["qua_10", "ky_nang_den_10", "than_khi", "mat_mau_phong", "trung_boi", "chet_boi", "trum"]:
		t.check(r.has(k), "báo cáo có '%s'" % k)
	t.eq(r["than_khi"], ["tk_vay_rong"], "than_khi từ go_loi")
	t.check(not bool(r["qua_10"]), "chưa qua phòng 10")
	t.check(int((r["ky_nang_den_10"] as Dictionary).get("kim_da_tia", 0)) >= 1, "build (chết/dừng trước phòng 10) có kỹ năng go_loi")
	return true
