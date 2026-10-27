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
	# Mô hình "lơ đãng" (C thêm ở M1; đề nghị ghi vào 07 §9.3) — khóa: độ khó chỉnh bằng luật/ngân sách, không chỉnh bot.
	var lapse := {"de": [1.2, 1.0, true], "trung_binh": [1.1, 0.8, true], "gioi": [0.4, 0.5, true], "hoan_hao": [0.0, 0.0, false]}
	for level: String in lapse:
		var p := BotProfiles.make(level)
		var row: Array = lapse[level]
		t.near(p.lapse_rate, float(row[0]), 0.0001, level + ": lapse_rate (khóa)")
		t.near(p.lapse_s, float(row[1]), 0.0001, level + ": lapse_s (khóa)")
		t.eq(p.lapse_freeze, bool(row[2]), level + ": lapse_freeze (khóa)")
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


## Việc chuẩn để đo thời gian nghĩ của bot theo **tỉ lệ** thay vì µs tuyệt đối: cùng loại phép tính bot làm (Vector2, mảng đóng gói,
## nhánh), cố định, không cấp phát trong vòng. Máy bận (nhiều agent / trình giả lập chạy song song) làm chậm cả hai như nhau.
static func _ref_work() -> float:
	var pts := PackedVector2Array()
	pts.resize(64)
	for i in 64:
		pts[i] = Vector2(float(i * 7 % 61) - 30.0, float(i * 13 % 47) - 23.0)
	var acc := 0.0
	for k in 40:
		var o := Vector2(float(k), float(-k) * 0.5)
		for i in 64:
			var d := pts[i] - o
			var l := d.length()
			if l > 4.0:
				acc += d.dot(o) / l
			else:
				acc -= l
	return acc


static func _median(a: PackedInt64Array) -> int:
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2] if not b.is_empty() else 0


func test_bot_think_budget(t: Object) -> bool:
	# Ngân sách thời gian một lần nghĩ (BotInput nghĩ mỗi 3 bước) ở cảnh 60 đạn + 12 quái — để 500 lượt/chương ≈ 25 phút với 8 tiến
	# trình (07 §9.3) và bước World 0,5 ms (07 §10) còn chỗ. Mac M1 rảnh: de ≈ 160, trung_binh ≈ 300, gioi ≈ 570, hoan_hao ≈ 930 µs.
	# Đo µs thật thì đỏ giả khi máy tải (19/10: tải 130–190 trên 8 nhân → trung_binh 6.300 µs). Nay đo **xen kẽ** mỗi lần nghĩ với một việc
	# chuẩn cố định (`_ref_work`), lấy **trung vị** từng bên (bỏ các lần bị hệ điều hành ngắt) rồi so **tỉ lệ** nghĩ / việc chuẩn. Ngưỡng
	# tỉ lệ ≈ ×2,5 số đo lúc viết (19/10, việc chuẩn ≈ 190 µs: de ×0,7 · trung_binh ×1,6 · gioi ×2,9 · hoan_hao ×4,4); vượt ngưỡng =
	# thuật toán chậm đi thật, không phải máy bận.
	var limits := {"de": 1.8, "trung_binh": 4.0, "gioi": 7.0, "hoan_hao": 11.0}
	var report := PackedStringArray()
	for level: String in BotProfiles.NAMES:
		var think_us := PackedInt64Array()
		var ref_us := PackedInt64Array()
		for rep in 3:
			var w := dense_scene(200 + rep, 60)
			t.eq(w.enemy_bullets.count, 60, "cảnh đủ 60 đạn")
			var brain := BotBrain.new(BotProfiles.make(level), 1)
			brain.think(w)  # khởi động (cấp phát mảng)
			_ref_work()
			for k in 15:
				var t0 := Time.get_ticks_usec()
				_ref_work()
				var t1 := Time.get_ticks_usec()
				brain.think(w)
				var t2 := Time.get_ticks_usec()
				ref_us.append(t1 - t0)
				think_us.append(t2 - t1)
		var med_think := _median(think_us)
		var med_ref := maxi(1, _median(ref_us))
		var ratio := float(med_think) / float(med_ref)
		report.append("%s %d µs (×%.2f việc chuẩn %d µs)" % [level, med_think, ratio, med_ref])
		t.check(ratio <= float(limits[level]), "%s: nghĩ %d µs = ×%.2f việc chuẩn (%d µs) ≤ ×%.1f (60 đạn + 12 quái)" \
			% [level, med_think, ratio, med_ref, float(limits[level])])
	print("    thời gian nghĩ (trung vị, 60 đạn + 12 quái): ", ", ".join(report))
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
	# (Hỏa với Kim không làm đủ cặp tương sinh nào → chỉ đo thưởng cùng hành.)
	var two := PackedStringArray(["kim_xuyen_giap", "hoa_lua_thieu"])
	var n_kim := 0
	for i in 400:
		if brain.choose_card(w, two) == 0:
			n_kim += 1
	t.check(n_kim > 220, "thưởng cùng hành (Kim %d/400, kỳ vọng ≈ 246)" % n_kim)
	# M2 — tương sinh: có Kim thì thẻ Thủy (làm đủ Kim sinh Thủy, "→ Song Kỹ") đáng hơn thẻ Hỏa cùng trọng số; thẻ Song Kỹ gần như luôn được lấy.
	w.skills.stacks = {"kim_da_tia": 1}
	var tw := PackedStringArray(["thuy_song_cham", "hoa_lua_thieu"])
	var n_thuy := 0
	for i in 400:
		if brain.choose_card(w, tw) == 0:
			n_thuy += 1
	t.check(n_thuy > 240, "thẻ làm đủ cặp tương sinh được ưu tiên (Thủy %d/400, kỳ vọng ≈ 277)" % n_thuy)
	w.skills.stacks = {"kim_da_tia": 1, "thuy_song_cham": 1}
	var with_twin := PackedStringArray(["kim_ban_cheo", "sk_kim_thuy", "hoa_hoa_khi"])
	var n_twin := 0
	for i in 400:
		if brain.choose_card(w, with_twin) == 1:
			n_twin += 1
	t.check(n_twin > 300, "thẻ Song Kỹ (bậc Thần) gần như luôn được lấy (%d/400)" % n_twin)
	w.skills.stacks = {"kim_ban_cheo": 2, "kim_da_tia": 1}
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
	# M2 — Chợ phiên (02 §1.3, 07 §9.3): máu đầy → kỹ năng Quý; máu < 50% → hồi máu; có Chợ Lớn → Thần khí trước; hết món → rời.
	w._begin_decision(RunDecision.MARKET, PackedStringArray(["ky_nang_quy", "hoi_mau", "doi_the", "leave"]))
	t.eq(brain.decide(w).value, "ky_nang_quy", "Chợ, máu đầy: mua kỹ năng Quý")
	w.player.hp = 30
	t.eq(brain.decide(w).value, "hoi_mau", "Chợ, máu < 50%: mua hồi máu")
	w.player.hp = w.player.hp_max
	w._begin_decision(RunDecision.MARKET, PackedStringArray(["ky_nang_quy", "than_khi", "leave"]))
	t.eq(brain.decide(w).value, "than_khi", "Chợ Lớn: Thần khí trước")
	w._begin_decision(RunDecision.MARKET, PackedStringArray(["doi_the", "leave"]))
	t.eq(brain.decide(w).value, "doi_the", "còn lượt đổi thẻ: mua")
	w._begin_decision(RunDecision.MARKET, PackedStringArray(["leave"]))
	t.eq(brain.decide(w).value, "leave", "hết món: rời Chợ")
	w._begin_decision(RunDecision.START_BONUS, PackedStringArray(["kim_da_tia", "tr_toc_danh", "hoa_hoa_khi"]))
	var sb := brain.decide(w)
	t.check(sb.kind == RunDecision.START_BONUS and int(sb.value) >= 0 and int(sb.value) < 3, "Hành Trang: chỉ số thẻ hợp lệ")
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
			"--luyen-trum=15", "--phong=0", "--ky-nang=khong_co", "--bot-tham-so=lapse_rate",
			"--ky-nang-thu=res://khong_co.json"]:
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


# ---------------------------------------------------------------- 19/10: vật tương tác, thống kê theo sơ đồ, quái kẹt

## Phòng trống có một vò dầu rái `x` ở ô (8, 8) và hai quái bù nhìn sát vò (vò "chín"); người chơi đặt ở `at`.
static func jar_scene(seed_v: int, at: Vector2) -> World:
	var w := sandbox(seed_v)
	var rows := open_rows()
	rows[8] = "#.......x......#"
	w.grid = Grid.from_rows(rows)
	w.enemies.clear()
	var jc := Grid.cell_center(Vector2i(8, 8))
	for off: Vector2 in [Vector2(-16, -10), Vector2(16, -10)]:
		var e := Spawner.make_enemy(w, "tom_binh", jc + off, false)
		e.ai.clear()
		e.spawn_steps = 0
		e.hp_max = 1.0e6
		e.hp = 1.0e6
		e.contact_damage = 0.0
		w.enemies.append(e)
	w.player.reset_for_room(at)
	return w


## Bot chỉ quyết định (không bước World): mỗi lần nghĩ dời người chơi theo hướng bot chọn — kiểm cách chọn chỗ đứng, không phụ thuộc
## luật vò dầu của lõi (luồng A).
static func walk_bot(w: World, brain: BotBrain, thinks: int) -> void:
	for i in thinks:
		var f := brain.think(w)
		w.player.pos = w.grid.move_circle(w.player.pos, f.move * 72.0 * World.DT * 3.0, 5.0)
		w.step_index += 3


func test_bot_uses_oil_jar(t: Object) -> bool:
	var jc := Grid.cell_center(Vector2i(8, 8))
	# Đứng trong tầm nổ của vò chín → bước ra tới chỗ vẫn bắn được vò, cách ≥ jar_safe_r.
	for level: String in ["trung_binh", "gioi", "hoan_hao"]:
		var w := jar_scene(31, jc + Vector2(0, 22))
		var brain := BotBrain.new(BotProfiles.make(level), 5)
		brain.profile.lapse_rate = 0.0
		brain.profile.noise_deg = 0.0
		walk_bot(w, brain, 40)
		var d := w.player.pos.distance_to(jc)
		t.check(d >= brain.profile.jar_safe_r - 2.0, "%s: ra khỏi tầm nổ vò dầu (cách %.0f px)" % [level, d])
		t.check(w.grid.line_of_sight(w.player.pos, jc, true), "%s: vẫn có đường bắn tới vò (%s)" % [level, str(w.player.pos)])
	# Đã ở chỗ tốt → đứng yên (để tự ngắm nổ vò).
	var w2 := jar_scene(32, jc + Vector2(0, 70))
	var b2 := BotBrain.new(BotProfiles.make("trung_binh"), 5)
	b2.profile.lapse_rate = 0.0
	t.eq(b2.think(w2).move, Vector2.ZERO, "chỗ bắn được vò chín, ngoài tầm nổ → đứng bắn")
	# Vò chưa chín (1 quái) → không thưởng vò; mức `de` không dùng vò.
	var w3 := jar_scene(33, jc + Vector2(0, 70))
	w3.enemies.pop_back()
	var b3 := BotBrain.new(BotProfiles.make("trung_binh"), 5)
	b3.think(w3)
	t.check(not b3._ripe_jar.is_finite(), "1 quái cạnh vò: chưa chín")
	var b4 := BotBrain.new(BotProfiles.make("de"), 5)
	b4.think(jar_scene(34, jc + Vector2(0, 70)))
	t.check(not b4._ripe_jar.is_finite(), "de: không dùng vò dầu")
	# Vò vỡ (lưới đổi, version tăng) → danh sách vò dựng lại.
	var w5 := jar_scene(35, jc + Vector2(0, 70))
	var b5 := BotBrain.new(BotProfiles.make("trung_binh"), 5)
	b5.think(w5)
	t.eq(b5._jar_cells.size(), 1, "thấy 1 vò dầu")
	w5.grid.set_tile(Vector2i(8, 8), Grid.FLOOR)
	b5.think(w5)
	t.eq(b5._jar_cells.size(), 0, "vò vỡ → bỏ khỏi danh sách")
	return true


## Dụ quái (review 19/10): vò cuối vỡ hoặc sang phòng không vò thì bỏ mục tiêu dụ cũ — không còn "vò ma" kéo chỗ đứng / nới chặn trên.
func test_bot_lure_jar_reset(t: Object) -> bool:
	var jc := Grid.cell_center(Vector2i(8, 8))
	for case_i in 2:
		var w := jar_scene(36 + case_i, jc + Vector2(0, 70))
		# Hai quái đi bộ phía trên vò, ngoài tầm nổ (vò chưa chín) — vò nằm giữa người chơi và trọng tâm quái.
		(w.enemies[0] as Enemy).pos = jc + Vector2(-10, -60)
		(w.enemies[1] as Enemy).pos = jc + Vector2(10, -60)
		var b := BotBrain.new(BotProfiles.make("trung_binh"), 5)
		b.profile.lapse_rate = 0.0
		b.think(w)
		t.check(not b._ripe_jar.is_finite(), "ca %d: quái xa vò → vò chưa chín" % case_i)
		t.check(b._lure_jar.is_finite(), "ca %d: có mục tiêu dụ quái vào vò" % case_i)
		if case_i == 0:
			w.grid.set_tile(Vector2i(8, 8), Grid.FLOOR)   # vò cuối vỡ (version tăng)
		else:
			w.grid = Grid.from_rows(open_rows())           # sang phòng không có vò
		b.think(w)
		t.eq(b._jar_cells.size(), 0, "ca %d: không còn vò" % case_i)
		t.check(not b._lure_jar.is_finite(), "ca %d: mục tiêu dụ cũ đã xóa (%s)" % [case_i, str(b._lure_jar)])
		t.check(not b._ripe_jar.is_finite(), "ca %d: không còn vò chín" % case_i)
	return true


func test_bot_slow_tiles(t: Object) -> bool:
	var w := sandbox(41)
	var rows := open_rows()
	for y in range(13, 18):
		rows[y] = "#.....nnnnn....#"
	w.grid = Grid.from_rows(rows)
	w.player.reset_for_room(Grid.cell_center(Vector2i(8, 15)))
	var brain := BotBrain.new(BotProfiles.make("trung_binh"), 3)
	brain.profile.lapse_rate = 0.0
	brain.think(w)
	t.check(brain._has_slow, "thấy ô làm chậm")
	t.near(brain._slow_mult(w.grid, w.player.pos), brain.profile.slow_net, 0.0001, "dự đoán tốc trên lưới ×0,6")
	t.near(brain._slow_mult(w.grid, Vector2(40, 40)), 1.0, 0.0001, "sàn thường ×1")
	return true


func test_bot_sim_map_and_stuck_stats(t: Object) -> bool:
	var h := BotSim.make_header({"seed": 9})
	var r := BotSim.run(h, "gioi", World.steps(90.0), "no", false, BotSim.DEFAULT_ROOM_CAP_S, null, 4)
	var maps: Array = r["phong_so_do"]
	t.check(maps.size() >= 1, "có bản ghi theo sơ đồ (%d)" % maps.size())
	for m: Dictionary in maps:
		for k: String in ["phong", "so_do", "loai", "giay", "mat_mau", "chet", "ngan_sach"]:
			t.check(m.has(k), "phong_so_do có '%s'" % k)
		# B(r) để so sơ đồ phòng 1 (B = 5) với bể phòng 2–9 theo giây mỗi điểm (THIET_KE_MAN §7.3).
		t.eq(int(m.get("ngan_sach", -1)), Spawner.budget(RulesData.get_default(), int(m["phong"])), "ngan_sach = B(phòng %d)" % int(m["phong"]))
	if not maps.is_empty():
		t.eq(int((maps[0] as Dictionary)["phong"]), 1, "bản ghi đầu là phòng 1")
		t.check(str((maps[0] as Dictionary)["so_do"]) != "", "có id sơ đồ")
	t.check(int(r["quai_gap"]) > 0, "đếm quái đã gặp (%d)" % int(r["quai_gap"]))
	t.check(int(r["quai_ket"]) <= int(r["quai_gap"]), "quái kẹt ≤ quái gặp")
	# Quái đứng yên mãi sau tường (không AI) → bị đếm kẹt; quái đứng yên mà đang áp sát người chơi thì không.
	var w := sandbox(42)
	var rows := open_rows()
	rows[10] = "#..########....#"
	w.grid = Grid.from_rows(rows)
	w.enemies.clear()
	var e := Spawner.make_enemy(w, "oc_con", Vector2(80, 120), false)
	e.ai.clear()
	e.spawn_steps = 0
	w.enemies.append(e)
	var rr := {"quai_gap": 0, "quai_ket": 0, "giay_ket": 0.0}
	var ctx := {"stuck": {}}
	for i in 10:
		BotSim._sample_stuck(rr, ctx, w)
	t.eq(int(rr["quai_gap"]), 1, "1 quái gặp")
	t.eq(int(rr["quai_ket"]), 1, "quái đứng yên ≥ 3 s, xa người chơi → kẹt")
	var rr2 := {"quai_gap": 0, "quai_ket": 0, "giay_ket": 0.0}
	var ctx2 := {"stuck": {}}
	e.pos = w.player.pos + Vector2(0, -12)
	for i in 10:
		BotSim._sample_stuck(rr2, ctx2, w)
	t.eq(int(rr2["quai_ket"]), 0, "đứng yên sát người chơi (đang cắn) → không kẹt")
	return true


# ---------------------------------------------------------------- M2: lực hút Ngư Tinh, hồ sơ tiến độ

## Ngư Tinh há miệng (C, 03 §3.3): bot đọc lực hút (`pulling`, tâm = đầu, giây còn lại) và cộng trôi vào quỹ đạo dự đoán → đứng gần mép
## biển lúc há thì bot `trung_binh` (tắt lơ đãng) chạy ra khỏi tầm cắn, không bị miệng cắn (`ha_mieng`). Trước khi có mô hình này,
## `ngu_tinh:ha_mieng` là đòn kết liễu số 1 của bot trong mô phỏng chương 1 (bao-cao/2026-10-20-m2-can-bang.md).
func test_bot_ngu_tinh_pull(t: Object) -> bool:
	var NT := load("res://tests/test_ngu_tinh.gd")
	var w: World = NT.boss_world(10)
	w.player.pos = Vector2(128, 200)
	var ai: NguTinhAI = NT.boss_ai(w)
	var b := w.get_boss()
	var guard := 0
	while ai.stage != NguTinhAI.Stage.HA and guard < 60 * 60:
		w.step(InputFrame.new())
		guard += 1
	t.eq(ai.stage, NguTinhAI.Stage.HA, "tới lúc há miệng")
	var brain := BotBrain.new(BotProfiles.make("trung_binh"), 5)
	brain._update_pull(w)
	t.near(brain._pull_speed, ai.pulling, 0.001, "bot đọc lực hút (px/s)")
	t.check(brain._pull_head.distance_to(ai.head_pos(b)) < 0.01, "tâm hút = đầu")
	t.check(brain._pull_left > 0.0 and brain._pull_left <= brain.profile.lookahead_s + 0.001,
		"giây còn hút trong tầm nhìn (%.2f)" % brain._pull_left)
	# Cả đòn C từ đầu, cùng chỗ đứng sát mép biển: bot chạy được, không bị cắn.
	var w2: World = NT.boss_world(10)
	w2.player.pos = Vector2(128, 200)
	t.check(not (NT.run_until_attack(w2, "C") as Array).is_empty(), "tới đòn C")
	var bot := sharp(w2, "trung_binh")
	var bitten := 0
	for i in 60 * 5:
		for e in w2.step(bot.next_frame(w2)):
			if e["type"] == Events.PLAYER_HIT and str(e.get("attack", "")) == "ha_mieng":
				bitten += 1
	t.eq(bitten, 0, "bot trung_binh không bị miệng Ngư Tinh cắn khi đứng sát mép biển lúc há")
	# Không có trùm hút → không trôi.
	var w3 := sandbox(3)
	brain._update_pull(w3)
	t.eq(brain._pull_speed, 0.0, "không có trùm hút → 0")
	return true


## Khối Sắt Nung (Ngư Tinh pha 3, 03 §3.3; cơ chế ở AI trùm của B): bot `trung_binh` (tắt lơ đãng, bất tử để đo cơ chế) tự đi lấy sắt ở lò
## rồi ném trúng miệng lúc há trong 40 s (02 §13: bot ném trúng ≥ 1 lần ở ≥ 60% trận tới pha 3). Bot `de` không dùng (người mới).
func test_bot_ngu_tinh_iron(t: Object) -> bool:
	var NT := load("res://tests/test_ngu_tinh.gd")
	for level: String in ["trung_binh", "de"]:
		var w: World = NT.boss_world(31, false, true)
		NT.to_phase(w, 3)
		NT.arm(w)
		var ai: NguTinhAI = NT.boss_ai(w)
		t.check(ai.forge_lit, "%s: pha 3 bật lò" % level)
		t.check(BotBrain._iron_ai(w) == ai, "%s: bot tìm thấy AI giữ sắt nung" % level)
		var bot := sharp(w, level)
		var picked := 0
		var hits := 0
		for i in 60 * 40:
			for e in w.step(bot.next_frame(w)):
				if str(e["type"]) == "iron_picked":
					picked += 1
				elif str(e["type"]) == "iron_hit":
					hits += 1
			if w.is_over() or hits > 0:
				break
		if level == "de":
			t.eq(picked, 0, "de: không đi lấy sắt (use_iron = false)")
		else:
			t.check(picked >= 1, "trung_binh: nhặt sắt ở lò (%d)" % picked)
			t.check(hits >= 1, "trung_binh: ném trúng miệng (%d)" % hits)
	return true


## Hồ sơ mẫu (tests/ho_so/, 02 §11.1, §13): đọc được, Mặt Trống / vũ khí / kỹ năng mở vào lượt, bot chơi được (lượt ngắn bất tử, không
## lỗi, phát lại cùng băm). Hồ sơ trống = mặc định (test_sample_profile_trong).
func test_sample_profiles_progress(t: Object) -> bool:
	var names := ["trong", "mo_15_m1", "vong1_day", "sau_c1", "giua_game", "day_du"]
	var base_hp := 0
	for n: String in names:
		var pf := BotSim.load_profile("res://tests/ho_so/%s.json" % n)
		t.check(not pf.is_empty(), "%s: đọc được mat_trong / vu_khi / ky_nang_mo" % n)
		if pf.is_empty():
			continue
		var h := BotSim.make_header({"seed": 7, "ho_so": pf, "bat_tu": true})
		var w := World.new()
		w.start(h)
		var guard := 0
		while w.is_awaiting() and w.is_room_pending() and guard < 4:
			w.apply_decision(BotBrain.new(BotProfiles.make(), 1).decide(w))   # Hành Trang (mt_khoi_dau) chờ trước phòng 1
			guard += 1
		if n == "trong":
			base_hp = w.player.hp_max
		elif int((pf.get("mat_trong", {}) as Dictionary).get("mt_mau", 0)) > 0:
			t.check(w.player.hp_max > base_hp, "%s: Thân Rồng tăng máu tối đa (%d > %d)" % [n, w.player.hp_max, base_hp])
		var r := BotSim.run(h, "trung_binh", World.steps(30.0), "no", true)
		t.eq((r["loi"] as Array).size(), 0, "%s: lượt bot không lỗi: %s" % [n, str(r["loi"])])
		t.check(not str(r["ket_qua"]) in ["ket", "loi"], "%s: không kẹt (%s)" % [n, r["ket_qua"]])
		var rp := RunRecorder.replay(r["ban_ghi"])
		t.eq(str(rp["hash"]), str(r["bam_cuoi"]), "%s: phát lại cùng băm" % n)
	return true
