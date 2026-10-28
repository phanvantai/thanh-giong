extends RefCounted
## Test trùm (luồng B): BossBase + Thuồng Luồng (docs/03 §3.2, §6; 02 §5.1 luật báo trước 3 mức; 07 §5 lược đồ assets/data/trum/<id>.json).

const BT := preload("res://tests/test_ai_ban_thang.gd")


# ---------------------------------------------------------------- tiện ích

## Lượt vào thẳng phòng 10 (trùm phụ). `bat_tu` false → đo được sát thương; người chơi không bắn, máu rất lớn.
static func boss_world(seed_v: int = 1, nightmare: bool = false, invincible: bool = false) -> World:
	var st := RunState.new()
	st.seed_value = seed_v
	st.difficulty = "ac_mong" if nightmare else "thuong"
	st.debug = {"phong_dau": 10}
	if invincible:
		st.debug["bat_tu"] = true
	var w := World.new()
	w.start(st.to_header())
	w.take_events()
	BT.pacify(w)
	w.player.hp_max = 1000000
	w.player.hp = 1000000
	return w


static func boss_ai(w: World) -> ThuongLuongAI:
	var b := w.get_boss()
	return b.ai[0] as ThuongLuongAI if b != null and not b.ai.is_empty() else null


## Chạy tới hết bước đòn `id` bắt đầu (`_begin_attack` chạy trong bước đó); trả sự kiện của bước ấy (kèm `step`), rỗng nếu quá `limit`.
## Sau khi trả: `w.step_index - 1` = bước bắt đầu đòn (báo trước tạo lúc bắt đầu đếm từ bước này).
static func run_until_attack(w: World, id: String, limit: int = 60 * 40) -> Array[Dictionary]:
	var ai := boss_ai(w)
	for i in limit:
		var s := w.step_index
		var evs := w.step(InputFrame.new())
		if ai.current == id and ai.attack_steps == 0:
			for e in evs:
				e["step"] = s
			if evs.is_empty():
				evs.append({"type": "_bat_dau", "step": s})
			return evs
	return []


# ---------------------------------------------------------------- dữ liệu

func test_du_lieu_thuong_luong(t: Object) -> bool:
	var row := RulesData.get_default().boss("thuong_luong")
	t.check(not row.is_empty(), "có assets/data/trum/thuong_luong.json")
	t.eq(int(row.get("mau", 0)), 1200, "máu 1.200 (03 §3.2)")
	t.eq((row.get("nguong_pha", [0]) as Array).size(), 0, "không pha")
	var manh: Array = row.get("manh", [])
	t.eq(manh.size(), 9, "đầu + 7 đốt + đuôi")
	var roles := {}
	for m: Dictionary in manh:
		roles[m["loai"]] = int(roles.get(m["loai"], 0)) + 1
	t.eq(roles, {"chinh": 1, "dot": 7, "duoi": 1}, "vai mảnh")
	t.eq(manh[0]["hinh"], [24.0, 24.0], "đầu 24 × 24")
	t.eq(manh[1]["hinh"], [16.0, 16.0], "đốt 16 × 16")
	t.eq(manh[8]["hinh"], [16.0, 16.0], "đuôi 16 × 16")
	t.near(float(manh[0]["he_so_nhan"]), 1.0, 0.0001, "đầu ×1")
	for i in range(1, 9):
		t.near(float(manh[i]["he_so_nhan"]), 0.5, 0.0001, "mảnh %d ×0,5" % i)
		t.eq(int(manh[i]["cham"]), 8, "đốt/đuôi chạm 8 (03 §6)")
	t.eq(int(manh[0]["cham"]), 12, "đầu chạm 12")
	t.eq(row.get("chu_ky_pha"), [["A", "B", "A", "C"]], "chu kỳ A → B → A → C")
	t.eq((row["ac_mong_them"] as Dictionary).get("chu_ky_pha"), [["A", "B", "D", "A", "C"]], "Ác Mộng A → B → D → A → C")
	# Lượt thử 1 (19/10, báo cáo người chơi 1 T2, bot): bơi vòng là nguồn trúng số 1 của trận → nghỉ 1,3 s (≥ 1,2 s giữa hai đòn có
	# hitbox thân), A 8 sát thương mỗi 1,0 s (3 viên / 3 s), B vòng đỏ 0,75 s (bóng vẫn đuổi 0,4 s), chờ 1,2 s sau khi rồng hết.
	t.near(float(row.get("nghi_giua_don", 0)), 1.3, 0.0001, "nghỉ 1,3 s")
	var don: Dictionary = row["don"]
	t.eq(int(don["A"]["st"]), 10, "A: 10 (story 002 28/10: 8 → 10, sát thương ×1,25)")
	t.near(float(don["A"]["nhip"]), 1.0, 0.0001, "A: mỗi 1,0 s")
	t.near(float(don["A"]["thoi_gian"]), 3.0, 0.0001, "A: 3 s")
	t.near(float(don["A"]["toc_dan"]), 60.0, 0.0001, "A: 60 px/s")
	t.near(float(don["B"]["bong"]), 1.15, 0.0001, "B: bóng 1,15 s")
	t.near(float(don["B"]["bao_truoc"]), 0.75, 0.0001, "B: vòng đỏ 0,75 s cuối")
	t.near(float(don["B"]["cho_sau_rong"]), 1.2, 0.0001, "B: chờ 1,2 s sau khi rồng hết")
	# Chơi thử M1 lượt 2: 20 s đầu chỉ A (Ác Mộng tắt); 2 s đầu sau rồng không trồi trong 40 px quanh chỗ đáp.
	t.eq(row["mo_dau"].get("chu_ky"), ["A"], "mở đầu chỉ đòn A")
	t.near(float(row["mo_dau"].get("giay", 0)), 12.0, 0.0001, "mở đầu 12 s (story 001 lượt 3; trước 20 s)")
	t.eq((row["ac_mong_them"]["mo_dau"] as Dictionary).get("chu_ky"), [], "Ác Mộng: không có chu kỳ mở đầu")
	t.near(float(don["B"]["tranh_diem_dap"]), 2.0, 0.0001, "B: tránh chỗ đáp 2 s sau rồng")
	t.check(float(don["B"]["cach_diem_dap"]) >= float(don["B"]["ban_kinh"]) + 4.0 + 8.0, "B: trồi cách chỗ đáp > bán kính vòng + hb + 8")
	t.eq(int(don["B"]["st"]), 25, "B: 25 (story 002 28/10: 20 → 25)")
	t.eq(int(don["B"]["ban_kinh"]), 20, "B: bán kính 20")
	t.eq(int(don["B"]["so_vien"]), 10, "B: 10 viên")
	t.near(float(don["B"]["toc_dan"]), 90.0, 0.0001, "B: 90 px/s")
	t.eq(int(don["B"]["st_vien"]), 12, "B: viên 12 (story 002 28/10: 10 → 12)")
	t.eq(int(don["C"]["goc"]), 90, "C: quạt 90°")
	t.eq(int(don["C"]["ban_kinh"]), 64, "C: 64 px")
	t.near(float(don["C"]["bao_truoc"]), 0.7, 0.0001, "C: 0,7 s")
	t.eq(int(don["C"]["st"]), 27, "C: 27 (story 002 28/10: 22 → 27)")
	var d: Dictionary = row["ac_mong_them"]["don"]["D"]
	t.near(float(d["bao_truoc"]), 0.6, 0.0001, "D: vạch 0,6 s")
	t.eq(int(d["so_tia"]), 3, "D: 3 tia")
	t.eq(int(d["vien_moi_tia"]), 5, "D: 5 viên mỗi tia")
	t.near(float(d["toc_dan"]), 140.0, 0.0001, "D: 140 px/s")
	t.eq(int(d["st"]), 12, "D: 12")
	return true


## Luật đọc được 3 mức (02 §5.1) trên dữ liệu **mọi** trùm có trong assets/data/trum/: đòn có `st*` > 15 báo ≥ 0,6 s (trùm chương) / ≥ 0,45 s
## (trùm phụ); đòn có báo trước ≥ 0,45 s; tốc đạn ≤ 140 (02 §5.3); mọi id trong chu kỳ có trong `don`.
func test_luat_bao_truoc_du_lieu(t: Object) -> bool:
	var dir := DirAccess.open("res://assets/data/trum")
	t.check(dir != null, "có assets/data/trum/")
	if dir == null:
		return true
	var rules := RulesData.get_default()
	var subs := {}
	for ch: int in rules.chapters:
		subs[str(rules.chapter(ch).get("trum_phu", ""))] = true
	var n := 0
	for f in dir.get_files():
		if not f.ends_with(".json"):
			continue
		n += 1
		var id := f.get_basename()
		var row := rules.boss(id)
		var need := 0.45 if subs.has(id) else 0.6
		var all_don: Dictionary = (row.get("don", {}) as Dictionary).duplicate()
		var extra: Variant = row.get("ac_mong_them")
		if extra is Dictionary and (extra as Dictionary).get("don") is Dictionary:
			all_don.merge((extra as Dictionary)["don"])
		for k: String in all_don:
			var dd: Dictionary = all_don[k]
			var bt := float(dd.get("bao_truoc", 0))
			var top := 0.0
			for key: String in dd:
				if key == "st" or key.begins_with("st_"):
					top = maxf(top, float(dd[key]))
			if top > 15.0:
				t.check(bt >= need - 0.0001, "%s.%s: st %.0f > 15 → báo ≥ %.2f s (có %.2f)" % [id, k, top, need, bt])
			if bt > 0.0:
				t.check(bt >= 0.45 - 0.0001, "%s.%s: có báo trước thì ≥ 0,45 s" % [id, k])
			if dd.has("toc_dan"):
				t.check(float(dd["toc_dan"]) <= 140.0, "%s.%s: tốc đạn ≤ 140" % [id, k])
		var cycles: Array = row.get("chu_ky_pha", [])
		if extra is Dictionary and (extra as Dictionary).get("chu_ky_pha") is Array:
			cycles = cycles + ((extra as Dictionary)["chu_ky_pha"] as Array)
		for cyc: Variant in cycles:
			if cyc is Array:
				for a: Variant in cyc:
					t.check(all_don.has(str(a)), "%s: chu kỳ dùng đòn '%s' không có trong don" % [id, str(a)])
		t.check(EnemyAI.create_boss(id, row) is BossBase, "%s: có src/core/boss/%s.gd (BossBase)" % [id, id])
	t.check(n >= 1, "đã kiểm %d trùm" % n)
	return true


# ---------------------------------------------------------------- vào trận

func test_phong_10_co_thuong_luong(t: Object) -> bool:
	var w := boss_world()
	t.eq(w.room.room_type, "phu", "phòng 10 là trùm phụ")
	t.check(not w.room.placeholder, "hết chạy tạm")
	t.eq(w.room.map_id, "c1_phu", "sơ đồ Hồ Thuồng Luồng")
	var b := w.get_boss()
	t.check(b != null, "có trùm")
	if b == null:
		return true
	t.check(b.boss and b.sub_boss, "boss + sub_boss")
	t.eq(b.kind, "thuong_luong", "kind")
	t.near(b.hp_max, 1200.0, 0.001, "máu 1.200 (không nhân phòng)")
	t.check(b.chain != null and b.chain.size() == 9, "chuỗi 9 mảnh")
	t.check(b.ai[0] is ThuongLuongAI, "AI ThuongLuongAI")
	if b.chain != null:
		t.near(b.chain.contact[0], 12.0, 0.001, "đầu chạm 12")
		t.near(b.chain.contact[8], 8.0, 0.001, "đuôi chạm 8")
		t.eq(b.chain.main_index, 0, "đầu là mảnh chính (điểm ngắm)")
		t.near(w._target_factor(b, b.chain.pos[0], 0), 1.0, 0.0001, "trúng đầu V = 1")
		t.near(w._target_factor(b, b.chain.pos[4], 4), 0.5, 0.0001, "trúng đốt V = 0,5")
	var w2 := boss_world(1, true)
	t.near(w2.get_boss().hp_max, 1920.0, 0.001, "Ác Mộng ×1,6 = 1.920 (03 §6)")
	t.near(w2.get_boss().chain.contact[0], 12.0 * 1.25, 0.001, "Ác Mộng: chạm ×1,25")
	return true


## Vòng mép hồ = `duong_boi` của c1_phu (hồ chữ S hàng 4–20, vòng cong cách mép nước 2,3–9,5 px). Lúc bơi (A, C, nghỉ) đầu
## luôn trên vòng; đầu ở vòng và không lặn → mọi mảnh trên ô `~` (cả ngay sau đòn B); mọi lúc mọi mảnh không lấn vào đá; trùm không bao giờ
## đứng yên quá lâu (không kẹt).
func test_boi_quanh_mep_ho_va_khong_ket(t: Object) -> bool:
	var w := boss_world(2, false, true)
	var ai := boss_ai(w)
	var b := w.get_boss()
	var raw: Array = w.rules.room("c1_phu").get("duong_boi", [])
	t.eq(ai.ring_pts.size(), raw.size(), "vòng = duong_boi của c1_phu (%d đỉnh)" % raw.size())
	t.check(ai.perim > 600.0 and ai.perim < 760.0, "chu vi vòng hồ chữ S ≈ 683 px (%.1f)" % ai.perim)
	var still := 0
	var max_still := 0
	var last := b.pos
	var on_ring_bad := 0
	var dry_parts := 0
	var saw_b := false
	for i in 60 * 60:
		var a := float(i) * 0.01
		w.step(InputFrame.new(Vector2(cos(a), sin(a * 1.4))))
		if ai.home and not ai.submerged and (ai.current == "A" or ai.current == "C" or ai.current == ""):
			var q := b.pos
			if q.distance_to(ai._ring_point(ai._ring_nearest(q))) > 0.01:
				on_ring_bad += 1
		if ai.current == "B":
			saw_b = true
		if ai.home and not ai.submerged:
			for k in b.chain.size():
				if w.grid.tile(Grid.cell_of(b.chain.pos[k])) != Grid.DEEP:
					dry_parts += 1
		for k in b.chain.size():
			if w.grid.blocks_bullet(Grid.cell_of(b.chain.pos[k])):
				t.check(false, "mảnh %d nằm trong đá ở %s (bước %d)" % [k, str(b.chain.pos[k]), i])
				return true
		if b.pos.distance_to(last) < 0.01:
			still += 1
			max_still = maxi(max_still, still)
		else:
			still = 0
		last = b.pos
	t.eq(on_ring_bad, 0, "đầu bơi đúng vòng mép hồ")
	t.check(saw_b, "có đòn B trong 60 s")
	t.eq(dry_parts, 0, "đầu ở vòng, không lặn → mọi mảnh nằm trên ô ~ (03 §6)")
	t.check(max_still <= ai.rest_between + 42 + 12 + 2, "không đứng yên lâu hơn nghỉ + quạt 0,7 s + dư âm 0,2 s: %d bước" % max_still)
	t.check(ai.attacks_done >= 12, "đánh đủ nhịp trong 60 s (%d đòn)" % ai.attacks_done)
	return true


## 03 §6 "chỉ chạm được khi người chơi sát mép": đứng sát bờ (tâm cách mép nước đúng `hb_tuong` 5) → bị chạm khi trùm bơi qua; lùi ra khỏi
## vòng > hb đầu 9 + hb_dan 4 → không bao giờ bị chạm lúc trùm ở trong hồ. Hồ chữ S (19/10): ở đoạn bờ thẳng vòng cách mép 8 px → người sát
## mép cách vòng 13 px: chỉ **đầu** (13) chạm được, đốt (10) không; ở góc mỏm cát (3, 13) bờ trái (vòng cách góc ô ~2,4 px) cả đầu
## lẫn đốt chạm được (tâm (59, 219) cách vòng ~9,5 px).
## Vị trí đo lấy theo lưới đang có (G sửa hồ c1_phu ở M2 — 20/10, bờ trái thẳng hàng 11–18): đứng sát mép trái của hồ (tâm cách mép ô `~`
## đúng `hb_tuong` 5 px) ở hàng 16 / hàng 13; lùi ra 20 px thì không chạm.
static func _edge_spot(w: World, row: int, back: float) -> Vector2:
	var x := 0
	while x < Grid.W and w.grid.tile(Vector2i(x, row)) != Grid.DEEP:
		x += 1
	return Vector2(float(x * Grid.TILE) - 5.0 - back, float(row * Grid.TILE) + 8.0)


func test_cham_than_sat_mep_ho(t: Object) -> bool:
	var probe := boss_world(9)
	# (Hồ M2: vòng bơi cách mép ô `~` ≥ 6,2 px mọi chỗ, người đứng bờ có tâm cách mép ≥ 5 px (hb_wall) → tâm cách nhau ≥ 11,2 px. Hitbox
	# tồn M1 lượt 4 (đầu 13, đốt/đuôi 8 — khớp hình của D): đầu tầm 17 chạm được khi đứng sát mép; đốt/đuôi tầm 12 chỉ sượt được ở chỗ vòng
	# sát mép nhất — 03 §6 "chỉ chạm được khi người chơi sát mép". Lùi khỏi mép 20 px thì không mảnh nào với tới.)
	var spots := [[_edge_spot(probe, 16, 0.0), true, false], [_edge_spot(probe, 13, 0.0), true, false], [_edge_spot(probe, 16, 20.0), false, false]]
	for case: Array in spots:
		var w := boss_world(9)
		var ai := boss_ai(w)
		var b := w.get_boss()
		var at: Vector2 = case[0]
		var head_hits := 0
		var body_hits := 0
		for i in 60 * 30:
			w.player.pos = at
			w.player.invuln_steps = 0
			w.enemy_bullets.clear()
			var in_lake := ai.home and not ai.submerged
			for e in BT.of_type(BT.run(w, 1), Events.PLAYER_HIT):
				if str(e["attack"]) != "cham" or not in_lake:
					continue
				if (e["pos"] as Vector2).distance_to(b.pos) < 0.5:
					head_hits += 1
				else:
					body_hits += 1
		if case[1]:
			t.check(head_hits > 0, "sát mép bờ thẳng %s: đầu chạm được (%d)" % [str(at), head_hits])
		if case[2]:
			t.check(body_hits > 0, "sát mép khúc lõm %s: đốt/đuôi chạm được (%d)" % [str(at), body_hits])
		if not case[1] and not case[2]:
			t.eq(head_hits + body_hits, 0, "lùi khỏi mép 20 px %s: thân trong hồ không chạm" % str(at))
	return true


# ---------------------------------------------------------------- chu kỳ đòn

func _sequence(w: World, n_attacks: int, limit: int = 60 * 120) -> Array:
	var ai := boss_ai(w)
	var seq: Array = []
	var prev := ""
	for i in limit:
		if seq.size() >= n_attacks:
			break
		w.step(InputFrame.new())
		if ai.current != prev and ai.current != "":
			seq.append(ai.current)
		prev = ai.current
	return seq


func test_chu_ky_thuong_va_ac_mong(t: Object) -> bool:
	# Thường: 12 s đầu chỉ A (chu kỳ mở đầu; story 001 lượt 3, trước 20 s) — A bắt đầu ở ~1,0 / 5,3 / 9,6 s — rồi vào thẳng B: A → B → A → C lặp.
	t.eq(_sequence(boss_world(3, false, true), 10), ["A", "A", "A", "B", "A", "C", "A", "B", "A", "C"],
		"Thường: 12 s đầu chỉ A, rồi B → A → C → A lặp")
	t.eq(_sequence(boss_world(3, true, true), 10), ["A", "B", "D", "A", "C", "A", "B", "D", "A", "C"], "Ác Mộng: A → B → D → A → C")
	# Nghỉ `nghi_giua_don` (1,3 s) giữa các đòn (đếm theo bước thật khi không bị Chậm).
	var w := boss_world(4, false, true)
	var ai := boss_ai(w)
	var gaps: Array = []
	var end_at := -1
	var prev := ""
	for i in 60 * 30:
		w.step(InputFrame.new())
		if prev != "" and ai.current == "":
			end_at = w.step_index
		elif prev == "" and ai.current != "" and end_at >= 0:
			gaps.append(w.step_index - end_at)
		prev = ai.current
	t.check(gaps.size() >= 4, "đo được khoảng nghỉ")
	t.eq(ai.rest_between, 78, "nghỉ 1,3 s = 78 bước")
	for g: int in gaps:
		t.eq(g, ai.rest_between, "nghỉ đúng 1,3 s giữa hai đòn")
	return true


# ---------------------------------------------------------------- từng đòn

func test_don_a_duoi_tha_dan(t: Object) -> bool:
	var w := boss_world(5, false, true)
	t.check(not run_until_attack(w, "A").is_empty(), "tới đòn A")
	var b := w.get_boss()
	var evs := BT.run(w, 180)
	var shots := BT.of_type(evs, Events.BULLET_SPAWNED, "enemy")
	t.eq(shots.size(), 3, "3 viên trong 3 s (mỗi 1,0 s)")
	# Chơi thử story 001 lượt 1 (27/10): A có báo trước — mỗi viên một vạch từ đuôi ≥ 0,45 s (02 §5.1; 01 trụ cột 2).
	var tele := BT.of_type(evs, Events.TELEGRAPH_STARTED)
	t.eq(tele.size(), 3, "A: mỗi viên một vạch báo trước")
	for e in tele:
		t.eq(str(e["kind"]), Telegraph.LINE, "A: báo bằng vạch")
		t.eq(int(e["owner"]), b.uid, "A: vạch của trùm")
	var tail := b.chain.pos[b.chain.size() - 1]
	var found := false
	for i in w.enemy_bullets.count:
		t.near(w.enemy_bullets.vel[i].length(), 60.0, 0.01, "60 px/s")
		t.near(w.enemy_bullets.damage[i], 10.0, 0.0001, "sát thương 10 (story 002 28/10)")
		t.eq(w.enemy_bullets.owner[i], b.uid, "đạn có chủ (Bị hạ bởi)")
		t.eq(w.attack_ids[w.enemy_bullets.tag[i]], "boi_vong", "id đòn")
		if w.enemy_bullets.pos[i].distance_to(tail) < 3.0:
			found = true
	t.check(found, "viên mới nhất sinh ở đuôi")
	return true


func test_don_b_lan_bong_vong_troi(t: Object) -> bool:
	var w := boss_world(6)
	w.player.pos = Vector2(40, 330)
	var evs := run_until_attack(w, "B")
	t.check(not evs.is_empty(), "tới đòn B")
	var b := w.get_boss()
	var ai := boss_ai(w)
	var acts := BT.of_type(evs, Events.ENEMY_ACTION)
	t.check(acts.size() == 1 and str(acts[0]["action"]) == "lan", "phát enemy_action lan")
	t.check(not b.is_targetable(), "lặn: không bị ngắm")
	t.check(not b.chain.any_enabled(), "lặn: mọi mảnh tắt hitbox + chạm")
	t.eq(w.select_target(w.player.pos), null, "tự ngắm bỏ qua trùm đang lặn")
	evs = BT.run(w, 23)
	t.check(BT.of_type(evs, Events.TELEGRAPH_STARTED).is_empty(), "0,4 s đầu (24 bước tính cả bước lặn): chỉ có bóng")
	var d_before := b.pos.distance_to(w.player.pos)
	evs = BT.run(w, 1)
	var tel := BT.of_type(evs, Events.TELEGRAPH_STARTED)
	t.eq(tel.size(), 1, "0,75 s cuối: vòng đỏ")
	var ring: Telegraph = null
	for x in w.telegraphs:
		if x.owner_uid == b.uid:
			ring = x
	t.check(ring != null and ring.kind == Telegraph.RING and not ring.soft, "vòng đỏ không mờ")
	if ring != null:
		t.near(ring.radius, 20.0, 0.001, "bán kính 20")
		t.near(ring.pos.distance_to(b.pos), 0.0, 0.001, "vòng ở chỗ bóng")
	t.check(d_before < 200.0, "bóng đã đuổi về phía người chơi (%.0f px)" % d_before)
	t.check(ring != null and ring.pos.distance_to(w.player.pos) <= 1.0, "vòng đỏ hiện ngay dưới chân người chơi đứng yên")
	# Người chơi đứng trong vòng → trúng 20 khi trồi + vòng 10 viên.
	w.player.pos = b.pos + Vector2(10, 0)
	var start := w.step_index
	var hp0 := w.player.hp
	evs = BT.run(w, 45)
	var troi := []
	for e in BT.of_type(evs, Events.ENEMY_ACTION):
		if str(e["action"]) == "troi":
			troi.append(e)
	t.eq(troi.size(), 1, "trồi lên")
	if troi.size() == 1:
		t.eq(int(troi[0]["step"]) - start + 1, 45, "trồi đúng lúc vòng hết giờ (0,75 s)")
	var hits := BT.of_type(evs, Events.PLAYER_HIT)
	t.check(hits.size() >= 1 and str(hits[0]["source"]) == "lan_troi", "trúng đòn trồi")
	if hits.size() >= 1:
		t.eq(int(hits[0]["amount"]), 25, "25 sát thương (story 002 28/10)")
		t.eq(str(hits[0]["owner_kind"]), "thuong_luong", "Bị hạ bởi: Thuồng Luồng")
	t.check(w.player.hp <= hp0 - 20, "mất máu")
	t.check(b.is_targetable() and b.chain.any_enabled(), "trồi: lại bị ngắm, có hitbox")
	t.eq(BT.of_type(evs, Events.BULLET_SPAWNED, "enemy").size(), 0, "bước trồi chưa có vòng đạn (tỏa sau 0,15 s)")
	t.check(not b.contact_enabled, "trồi trúng → đầu không gây chạm lúc nổi")
	var evs_ring := BT.run(w, 9)
	var ring_spawn := BT.of_type(evs_ring, Events.BULLET_SPAWNED, "enemy")
	t.eq(ring_spawn.size(), 10, "vòng 10 viên sau 0,15 s (9 bước)")
	t.eq(BT.of_type(evs_ring, Events.PLAYER_HIT).size(), 0, "vòng đạn không trúng lại người vừa bị trồi đánh")
	var ring_bullets := 0
	for i in w.enemy_bullets.count:
		if w.attack_ids[w.enemy_bullets.tag[i]] == "lan_troi":
			ring_bullets += 1
			t.near(w.enemy_bullets.vel[i].length(), 90.0, 0.01, "90 px/s")
	t.check(ring_bullets >= 9, "đạn vòng còn trên sàn (%d)" % ring_bullets)
	# Vòng đạn tỏa từ **đầu** vừa trồi (đầu đứng yên lúc nổi): mọi viên cách đầu như nhau, bay ra xa đầu (lượt thử 1, 19/10).
	var head := b.chain.pos[b.chain.main_index]
	for i in w.enemy_bullets.count:
		if w.attack_ids[w.enemy_bullets.tag[i]] != "lan_troi":
			continue
		var off := w.enemy_bullets.pos[i] - head
		t.check(off.dot(w.enemy_bullets.vel[i]) > 0.0, "viên vòng bay ra xa đầu")
	var dists: Array = []
	for i in w.enemy_bullets.count:
		if w.attack_ids[w.enemy_bullets.tag[i]] == "lan_troi":
			dists.append((w.enemy_bullets.pos[i] - head).length())
	if not dists.is_empty():
		t.check(float(dists.max()) - float(dists.min()) < 0.5, "mọi viên vòng cách đầu như nhau (%.1f–%.1f px)" % [dists.min(), dists.max()])
	var still_ring := false
	for x in w.telegraphs:
		if x.owner_uid == b.uid:
			still_ring = true
	t.check(not still_ring, "vòng hết đúng bước trồi")
	# Về lại mép hồ, lặn khi về.
	var guard := 0
	while ai.current == "B" and guard < 600:
		BT.run(w, 1)
		guard += 1
	t.check(ai.home and not ai.submerged, "về mép hồ sau đòn B (%d bước)" % guard)
	return true


## Trồi ở mép sau đòn B (hết VE): chuỗi xếp lại dọc vòng và bật hitbox trong **một** bước, không báo trước → mảnh hiện ra ngay trên người
## đứng sát mép **không** gây chạm (ân hạn) tới khi người chơi ra khỏi vùng chạm của mảnh đó; quay lại thì chạm như thường
## (review chéo 19/10: `hoan_hao` dính `thuong_luong:cham` đúng bước này). Hai World cùng seed: w1 tìm bước về mép + chỗ các mảnh, w2 đặt
## người chơi cạnh một đốt ngay trước bước đó.
func test_troi_o_mep_khong_cham_oan(t: Object) -> bool:
	var w1 := boss_world(6)
	var ai1 := boss_ai(w1)
	t.check(not run_until_attack(w1, "B").is_empty(), "tới đòn B")
	var guard := 0
	while ai1.stage != ThuongLuongAI.Stage.VE and guard < 600:
		BT.run(w1, 1)
		guard += 1
	t.eq(ai1.stage, ThuongLuongAI.Stage.VE, "tới giai đoạn VE (lặn về mép)")
	var k0 := -1
	for i in 600:
		var s := w1.step_index
		BT.run(w1, 1)
		if ai1.stage != ThuongLuongAI.Stage.VE:
			k0 = s
			break
	t.check(k0 > 0 and ai1.home and not ai1.submerged, "về mép, nổi lên (bước %d)" % k0)
	var b1 := w1.get_boss()
	var ch1 := b1.chain
	# Chọn một đốt nằm trên đoạn vòng ít cong, đặt người chơi lệch ra phía bờ 7 px theo pháp tuyến ngoài (< chạm 10 của đốt).
	# Vòng đi chiều kim đồng hồ trên màn hình (y hướng xuống) → trong hồ ở bên phải hướng bơi, pháp tuyến ngoài = (t.y, −t.x).
	var j := -1
	var at := Vector2.ZERO
	for k in range(1, ch1.size() - 1):
		var p := ch1.pos[k]
		var arc := ai1._ring_nearest(p)
		if p.distance_to(ai1._ring_point(arc)) > 0.5:
			continue  # lạc vòng
		var t0 := (ai1._ring_point(arc + 1.0) - ai1._ring_point(arc - 1.0)).normalized()
		var ta := (ai1._ring_point(arc) - ai1._ring_point(arc - 8.0)).normalized()
		var tb := (ai1._ring_point(arc + 8.0) - ai1._ring_point(arc)).normalized()
		if absf(ta.angle_to(tb)) > deg_to_rad(15.0):
			continue  # khúc cong
		var q := p + Vector2(t0.y, -t0.x) * 7.0
		var others_clear := true
		for m in ch1.size():
			if m == k:
				continue
			var rm := ch1.radius[m] + float(w1.player.stats["hb_bullet"]) + 1.0
			if ch1.pos[m].distance_to(q) <= rm and m != k - 1 and m != k + 1:
				others_clear = false
		if others_clear:
			j = k
			at = q
			break
	t.check(j > 0, "có đốt giữa cạnh để thử")
	if j <= 0:
		return true
	# w2: cùng seed, cùng nhập → cùng diễn biến tới k0; đặt người chơi cạnh đốt j ngay trước bước về mép.
	var w2 := boss_world(6)
	var ai2 := boss_ai(w2)
	var b2 := w2.get_boss()
	BT.run(w2, k0 - w2.step_index)
	t.eq(w2.step_index, k0, "w2 tới đúng bước trước khi về mép")
	t.eq(ai2.stage, ThuongLuongAI.Stage.VE, "w2 còn đang lặn về")
	var cham := 0
	for i in 30:
		w2.player.pos = at
		w2.player.invuln_steps = 0
		w2.enemy_bullets.clear()
		for e in BT.of_type(BT.run(w2, 1), Events.PLAYER_HIT):
			if str(e["attack"]) == "cham":
				cham += 1
	t.check(ai2.home and not ai2.submerged and ai2.current == "", "đang nghỉ trên vòng sau đòn B (chuỗi đứng yên)")
	t.near(b2.chain.pos[j].distance_to(at), 7.0, 0.6, "đốt %d nằm cạnh người chơi" % j)
	t.eq(cham, 0, "mảnh trồi ngay trên người đứng sát mép: không chạm oan (0,5 s đứng yên)")
	t.eq(int(ai2.grace[j]), 1, "đốt %d đang ân hạn" % j)
	t.near(b2.chain.contact[j], 0.0, 0.0001, "ân hạn: chạm của đốt = 0")
	t.check(b2.chain.enabled[j] == 1 and b2.is_targetable(), "ân hạn vẫn bị ngắm / bắn trúng")
	# Ra khỏi vùng chạm → đốt chạm lại; quay vào → bị chạm.
	w2.player.pos = at + (at - b2.chain.pos[j]).normalized() * 8.0
	BT.run(w2, 1)
	t.eq(int(ai2.grace[j]), 0, "ra khỏi vùng chạm → hết ân hạn")
	t.near(b2.chain.contact[j], ai2.contact_base[j], 0.0001, "chạm của đốt trả lại số gốc")
	t.check(ai2.contact_base[j] > 0.0, "số chạm gốc > 0")
	var back := 0
	for i in 5:
		w2.player.pos = at
		w2.player.invuln_steps = 0
		for e in BT.of_type(BT.run(w2, 1), Events.PLAYER_HIT):
			if str(e["attack"]) == "cham":
				back += 1
	t.check(ai2.current == "" and back >= 1, "quay lại đứng cạnh đốt (chuỗi vẫn đứng yên) → chạm như thường (%d)" % back)
	return true


## 03 §3.2 "Bóng đuổi tới chỗ người chơi": người chơi đứng yên ở **4 góc phòng** (xa hồ nhất, ~140 px tới vòng) → vòng đỏ bao người chơi,
## trồi trúng `lan_troi`. Trước bước trồi xóa đạn A + bất tử để chỉ đo đòn B.
func test_don_b_bong_toi_goc_xa_nhat(t: Object) -> bool:
	for corner: Vector2 in [Vector2(24, 24), Vector2(232, 24), Vector2(24, 392), Vector2(232, 392)]:
		var w := boss_world(3)
		w.player.pos = corner
		t.check(not run_until_attack(w, "B").is_empty(), "tới đòn B (%s)" % str(corner))
		var b := w.get_boss()
		var ring: Telegraph = null
		for i in 60:
			BT.run(w, 1)
			for x in w.telegraphs:
				if x.owner_uid == b.uid and x.kind == Telegraph.RING:
					ring = x
			if ring != null:
				break
		t.check(ring != null, "có vòng đỏ (%s)" % str(corner))
		if ring == null:
			continue
		t.check(ring.pos.distance_to(w.player.pos) + 5.0 <= ring.radius, "vòng bao người chơi ở góc %s (cách %.1f px)" %
			[str(corner), ring.pos.distance_to(w.player.pos)])
		var hit := false
		for i in 60:
			if hit:
				break
			w.enemy_bullets.clear()
			w.player.invuln_steps = 0
			for e in BT.of_type(BT.run(w, 1), Events.PLAYER_HIT):
				if str(e["source"]) == "lan_troi":
					hit = true
		t.check(hit, "đứng yên ở góc %s vẫn trúng đòn trồi" % str(corner))
	return true


func test_don_b_ne_duoc(t: Object) -> bool:
	var w := boss_world(7)
	w.player.pos = Vector2(40, 330)
	run_until_attack(w, "B")
	BT.run(w, 24)
	var b := w.get_boss()
	# Thấy vòng đỏ → chạy ra ngoài 24 px trong 0,75 s (người chơi 72 px/s → 54 px). Chạy 60 bước: qua bước trồi (45).
	var away := (w.player.pos - b.pos).normalized() if w.player.pos.distance_to(b.pos) > 0.5 else Vector2.RIGHT
	var hp0 := w.player.hp
	var evs: Array[Dictionary] = []
	for i in 60:
		evs.append_array(w.step(InputFrame.new(away)))
	var hit_by_b := 0
	for e in BT.of_type(evs, Events.PLAYER_HIT):
		if str(e["source"]) == "lan_troi":
			hit_by_b += 1
	t.eq(hit_by_b, 0, "chạy ra khỏi vòng là né được đòn trồi (%d → %d)" % [hp0, w.player.hp])
	return true


## Báo cáo chơi thử 19/10 §4.1: Hóa Rồng lúc Thuồng Luồng đang lặn → không có vòng đỏ nào mọc khi người chơi là rồng; vòng đầu tiên
## sau khi rồng hết ≥ `cho_sau_rong` (1,2 s; lượt thử 1 lần nữa thấy phục kích ngay sau rồng) + bóng đuổi lại trọn 0,4 s → còn vòng đỏ
## 0,75 s trọn vẹn để né, vòng đạn tỏa từ **đầu** vừa trồi (chỗ vòng), khe hướng về người chơi.
func test_don_b_khong_phuc_kich_rong(t: Object) -> bool:
	var w := boss_world(6)
	w.player.pos = Vector2(40, 330)
	t.check(not run_until_attack(w, "B").is_empty(), "tới đòn B")
	var b := w.get_boss()
	BT.run(w, 10)
	LongKhi.start_dragon(w, w.player)
	var end_step := -1
	var ring_step := -1
	var ring_during_dragon := 0
	for i in 60 * 8:
		var s := w.step_index
		var was_dragon := w.player.state == Player.State.DRAGON
		var evs := w.step(InputFrame.new())
		if was_dragon and w.player.state != Player.State.DRAGON and end_step < 0:
			end_step = s
		for e in BT.of_type(evs, Events.TELEGRAPH_STARTED):
			if int(e["owner"]) == b.uid:
				if end_step < 0:
					ring_during_dragon += 1
				elif ring_step < 0:
					ring_step = s
		if ring_step >= 0:
			break
	t.check(end_step > 0, "rồng hết")
	t.eq(ring_during_dragon, 0, "không mọc vòng đỏ khi người chơi đang là rồng")
	t.check(ring_step >= 0, "rồng hết rồi mới phục kích")
	if ring_step >= 0 and end_step >= 0:
		t.check(ring_step - end_step >= 72 + 24 - 1, "vòng đỏ ≥ 1,2 s chờ + 0,4 s đuổi sau khi rồng hết (%d bước)" % (ring_step - end_step))
	return true


## Chơi thử M1 lượt 2 (người chơi 2, ảnh p3_tl_23s): hết rồng đứng yên ở chỗ đáp → Thuồng Luồng trồi đúng chỗ đó, −20 sau ~3 s.
## Nay: 2 s đầu sau dragon_ended, người chơi còn quanh chỗ đáp thì vòng đỏ mọc cách chỗ đáp `cach_diem_dap` (40 px) → đứng yên không trúng
## trồi, vòng đạn tỏa có khe hướng về người chơi. Đối chứng: người chơi không Hóa Rồng đứng yên vẫn bị vòng bao (bóng vẫn đuổi tới chân).
func test_don_b_khong_troi_o_cho_dap(t: Object) -> bool:
	for seed_v: int in [6, 8, 9]:
		var w := boss_world(seed_v)
		w.player.pos = Vector2(40, 330)
		t.check(not run_until_attack(w, "B").is_empty(), "tới đòn B (seed %d)" % seed_v)
		var b := w.get_boss()
		BT.run(w, 10)
		LongKhi.start_dragon(w, w.player)
		var land := Vector2.INF
		var end_step := -1
		var ring: Telegraph = null
		var hit_troi := 0
		for i in 60 * 10:
			var was_dragon := w.player.state == Player.State.DRAGON
			var s := w.step_index
			var evs := w.step(InputFrame.new())
			if was_dragon and w.player.state != Player.State.DRAGON and end_step < 0:
				end_step = s
				land = w.player.pos
			if end_step >= 0 and ring == null:
				for x in w.telegraphs:
					if x.owner_uid == b.uid and x.kind == Telegraph.RING:
						ring = x
			var ai := boss_ai(w)
			if ring != null and ai.stage == ThuongLuongAI.Stage.NOI and ai.stage_steps == 0:
				# bước trồi: đòn trồi (không tính vòng đạn — tỏa sau `tre_vien`) trúng thì có player_hit ngay bước này
				hit_troi += BT.of_type(evs, Events.PLAYER_HIT).size()
			if ring != null and ai.stage == ThuongLuongAI.Stage.VE:
				break
		t.check(end_step > 0 and ring != null, "rồng hết rồi có vòng đỏ (seed %d)" % seed_v)
		if ring == null:
			continue
		t.check(ring.pos.distance_to(land) >= 39.0, "vòng đỏ cách chỗ đáp ≥ 40 px (seed %d: %.1f)" % [seed_v, ring.pos.distance_to(land)])
		t.check(ring.pos.distance_to(land) > ring.radius + 4.0, "đứng yên ở chỗ đáp ngoài vòng (seed %d)" % seed_v)
		t.eq(hit_troi, 0, "đứng yên ở chỗ đáp không trúng trồi (seed %d)" % seed_v)
	return true


## Chơi thử M1 lượt 2 (story 001 lượt 3: 20 → 12 s): 12 s đầu trận chỉ đòn A — không vòng đỏ / quạt nào của trùm; đòn B đầu tiên sau 12 s.
func test_mo_dau_20s_chi_don_a(t: Object) -> bool:
	var w := boss_world(3, false, true)
	var b := w.get_boss()
	var ai := boss_ai(w)
	var tele_before := 0
	var first_b := -1
	for i in 60 * 40:
		var s := w.step_index
		var evs := w.step(InputFrame.new())
		if ai.fight_steps <= 60 * 12:
			for e in BT.of_type(evs, Events.TELEGRAPH_STARTED):
				if int(e["owner"]) == b.uid and str(e["kind"]) != Telegraph.LINE:
					tele_before += 1
			t.check(ai.current == "" or ai.current == "A", "12 s đầu chỉ A (bước %d: %s)" % [s, ai.current])
		if ai.current == "B" and first_b < 0:
			first_b = ai.fight_steps
			break
	# A có vạch báo từ chơi thử story 001 lượt 1 (27/10) → 12 s đầu chỉ có vạch của đạn bơi vòng, không vòng / quạt.
	t.eq(tele_before, 0, "12 s đầu chỉ vạch của đạn bơi vòng (không vòng / quạt)")
	t.check(first_b > 60 * 12 and first_b <= 60 * 18, "đòn B đầu tiên ngay sau chu kỳ mở đầu (%d bước)" % first_b)
	return true


## Báo cáo chơi thử 19/10 T6: gầm mở đầu — hiện xong thì trồi + gầm (`boss_roar`) tại chỗ sinh, đứng yên 1,0 s, rồi mới vào nhịp đòn.
func test_mo_dau_gam(t: Object) -> bool:
	var w := boss_world(3, false, true)
	var b := w.get_boss()
	var p0 := b.pos
	var roar_step := -1
	var first_attack := -1
	var ai := boss_ai(w)
	var moved_in_roar := false
	for i in 60 * 6:
		var s := w.step_index
		var evs := w.step(InputFrame.new())
		if roar_step < 0 and not BT.of_type(evs, Events.BOSS_ROAR).is_empty():
			roar_step = s
		if roar_step >= 0 and s - roar_step < 59 and b.pos.distance_to(p0) > 0.01:
			moved_in_roar = true
		if ai.current != "" and first_attack < 0:
			first_attack = s
			break
	t.check(roar_step >= 0, "có tiếng gầm mở đầu")
	t.check(not moved_in_roar, "đứng yên lúc gầm")
	t.check(first_attack - roar_step >= 60, "đòn đầu sau khi gầm xong (%d bước)" % (first_attack - roar_step))
	t.check(b.is_targetable(), "nổi (bị ngắm được) lúc vào trận")
	return true


func test_don_c_quay_duoi(t: Object) -> bool:
	var w := boss_world(8)
	w.player.pos = Vector2(60, 200)
	t.check(not run_until_attack(w, "C").is_empty(), "tới đòn C")
	var b := w.get_boss()
	var ai := boss_ai(w)
	var fan: Telegraph = null
	var guard := 0
	while fan == null and guard < 120:
		BT.run(w, 1)
		guard += 1
		for x in w.telegraphs:
			if x.owner_uid == b.uid:
				fan = x
	t.check(fan != null, "có quạt báo trước")
	if fan == null:
		return true
	t.check(guard <= 73, "lướt tối đa 1,2 s rồi mới quét (%d bước)" % guard)
	t.eq(fan.kind, Telegraph.FAN, "quạt")
	t.check(not fan.soft, "không mờ")
	t.near(rad_to_deg(fan.angle), 45.0, 0.001, "nửa góc 45° (quạt 90°)")
	t.near(fan.length, 64.0, 0.001, "bán kính 64")
	t.near(fan.time_total, 42.5 / 60.0, 0.0001, "0,7 s (+½ bước)")
	t.check(fan.pos.distance_to(b.chain.pos[b.chain.size() - 1]) < 0.01, "quạt mọc từ đuôi")
	t.check(fan.dir.dot((w.player.pos - fan.pos).normalized()) > 0.999, "hướng về người chơi")
	# Đặt người chơi trong quạt → trúng 22 đúng lúc quạt hết giờ. (Tắt chạm thân để bất tử 0,6 s sau một cú chạm không che phép đo.)
	for k in b.chain.size():
		b.chain.contact[k] = 0.0
	w.player.pos = fan.pos + fan.dir * 30.0
	var evs := BT.run(w, 42)
	var hits := BT.of_type(evs, Events.PLAYER_HIT)
	var qd := 0
	for e in hits:
		if str(e["source"]) == "quay_duoi":
			qd += 1
			t.eq(int(e["amount"]), 27, "27 sát thương (story 002 28/10)")
			t.eq(int(e["step"]) - (w.step_index - 42) + 1, 42, "quét đúng bước quạt hết giờ")
	t.eq(qd, 1, "trúng quẫy đuôi một lần")
	var acts := []
	for e in BT.of_type(evs, Events.ENEMY_ACTION):
		acts.append(str(e["action"]))
	t.check(acts.has("quay_duoi"), "enemy_action quay_duoi (âm sfx_song_quet)")
	t.check(ai.current == "C", "còn trong đòn (dư âm 0,2 s)")
	return true


func test_don_d_ac_mong_phun_3_tia(t: Object) -> bool:
	var w := boss_world(9, true, true)
	t.check(not run_until_attack(w, "D").is_empty(), "Ác Mộng có đòn D")
	var begin := w.step_index - 1
	var b := w.get_boss()
	var lines: Array[Telegraph] = []
	for x in w.telegraphs:
		if x.owner_uid == b.uid:
			lines.append(x)
	t.eq(lines.size(), 3, "3 vạch")
	for x in lines:
		t.eq(x.kind, Telegraph.LINE, "vạch")
		t.check(not x.soft, "không mờ")
		t.near(x.time_total, 36.5 / 60.0, 0.0001, "0,6 s")
	var evs := BT.run(w, 36 + 30)
	var shots := BT.of_type(evs, Events.BULLET_SPAWNED, "enemy")
	t.eq(shots.size(), 15, "3 tia × 5 viên")
	if shots.size() == 15:
		t.eq(int(shots[0]["step"]) - begin, 36, "phun đúng lúc vạch hết giờ")
	var fastest := 0.0
	for i in w.enemy_bullets.count:
		fastest = maxf(fastest, w.enemy_bullets.vel[i].length())
	t.near(fastest, 160.0, 0.01, "Ác Mộng: 140 × 1,2 = 168 → trần trùm 160")
	return true


# ---------------------------------------------------------------- luật đọc được lúc chạy

## Chạy 90 s trận Thường + Ác Mộng, người chơi chạy vòng: mọi báo trước của trùm không mờ, ≥ 0,45 s; mọi lần người chơi trúng đòn
## > 15 (trồi, quẫy đuôi) đều có báo trước của trùm hết giờ đúng bước đó, dài ≥ 0,45 s (trùm phụ).
func test_luat_bao_truoc_luc_chay(t: Object) -> bool:
	for nightmare: bool in [false, true]:
		var w := boss_world(11, nightmare)
		var b := w.get_boss()
		var seen := {}
		var hits := 0
		for i in 60 * 90:
			var a := float(i) * 0.008
			var before: Array[Telegraph] = []
			for x in w.telegraphs:
				if x.owner_uid == b.uid:
					before.append(x)
			var evs := w.step(InputFrame.new(Vector2(cos(a), sin(a * 1.6)) * (1.0 if (i / 120) % 2 == 0 else 0.0)))
			for x in w.telegraphs:
				if x.owner_uid == b.uid and not seen.has(x.uid):
					seen[x.uid] = true
					t.check(not x.soft, "báo trước của trùm không mờ")
					t.check(x.time_total >= 0.45, "báo trước ≥ 0,45 s (%.3f)" % x.time_total)
			for e in BT.of_type(evs, Events.PLAYER_HIT):
				var src := str(e["source"])
				if src == "lan_troi" or src == "quay_duoi":
					hits += 1
					var ok := false
					for x in before:
						if x.time_left <= World.DT * 1.01 and x.time_total >= 0.45:
							ok = true
					t.check(ok, "%s trúng mà không có báo trước vừa hết giờ (Ác Mộng %s)" % [src, str(nightmare)])
		# Thường: 20 s đầu chỉ đòn A (không báo trước) → còn ~70 s có báo trước.
		t.check(seen.size() >= (10 if nightmare else 8), "đã thấy %d báo trước" % seen.size())
		t.check(w.enemy_bullets.count <= 30, "trần đạn chương 1")
		if hits == 0:
			print("    test_luat_bao_truoc_luc_chay: người chơi không trúng đòn > 15 lần nào (Ác Mộng %s)" % str(nightmare))
	return true


# ---------------------------------------------------------------- hạ trùm, tất định

func test_ha_trum_mo_cua_moi_the(t: Object) -> bool:
	var w := boss_world(12, false, true)
	BT.run(w, 60)
	var b := w.get_boss()
	var guard := 0
	while not b.is_targetable() and guard < 600:
		BT.run(w, 1)
		guard += 1
	w.damage_enemy(b, 5000.0, false, "dan", b.pos, 0)
	t.check(not b.alive, "hạ được")
	var evs := BT.run(w, 70)
	t.check(not BT.of_type(evs, Events.ROOM_CLEARED).is_empty(), "sạch phòng")
	t.check(w.grid.door_open, "cửa mở")
	t.check(w.is_awaiting() and w.awaiting_kind == "card", "mời thẻ sau trùm phụ")
	return true


func test_tat_dinh(t: Object) -> bool:
	var hs: Array = []
	for k in 2:
		var w := boss_world(13, k == 0)
		for i in 60 * 40:
			var a := float(i) * 0.01
			w.step(InputFrame.new(Vector2(cos(a), sin(a * 1.3))))
		hs.append(w.state_hash())
	var again := boss_world(13, true)
	for i in 60 * 40:
		var a := float(i) * 0.01
		again.step(InputFrame.new(Vector2(cos(a), sin(a * 1.3))))
	t.eq(again.state_hash(), hs[0], "cùng tiêu đề + nhập → cùng băm")
	t.check(hs[0] != hs[1], "Ác Mộng khác Thường")
	# Trạng thái AI trùm có trong băm.
	var w2 := boss_world(14)
	BT.run(w2, 200)
	var h := w2.state_hash()
	boss_ai(w2).stage_steps += 1
	t.check(w2.state_hash() != h, "đổi trạng thái AI trùm → băm đổi")
	return true


## Lưu đầu phòng 10 → tải lại → cùng diễn biến (trạng thái trùm dựng lại từ dữ liệu, không lệ thuộc bộ đệm).
func test_luu_dau_phong_tai_lai(t: Object) -> bool:
	var w := boss_world(15)
	var snap := w.room_snapshot.duplicate(true)
	for i in 60 * 20:
		w.step(InputFrame.new(Vector2(sin(i * 0.01), 0.3)))
	var r := World.new()
	r.restore(str_to_var(var_to_str(snap)))
	r.take_events()
	BT.pacify(r)
	r.player.hp_max = 1000000
	r.player.hp = 1000000
	for i in 60 * 20:
		r.step(InputFrame.new(Vector2(sin(i * 0.01), 0.3)))
	t.eq(r.state_hash(), w.state_hash(), "tải lại đầu phòng trùm phụ → cùng băm")
	return true
