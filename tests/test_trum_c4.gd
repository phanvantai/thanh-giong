extends RefCounted
## Test trùm chương 4 (1.1 "Bọc trăm trứng", docs/10 §4 #5–#7, §5; 02 §5.1 luật đọc được): Ngạc Ngư (phòng 10, `c4_phu`: khuôn chuỗi đốt
## Thuồng Luồng — Đớp bờ / Quẫy đuôi / Phun nước, Ác Mộng đớp hai lần) và Giao Long (phòng 20, `c4_tru`: lặn ×0,5, 3 chum mực — mỗi lúc
## 1 chum sáng, chạm thì Hình Rồng 7 s ×1,5 + bỏ đòn A + đòn B không nhắm, chum khác sáng sau 12 s / pha 3 8 s; ba pha; pha 3 gọi Rắn
## Suối ≤ 3; hết máu lặn sâu bỏ đi). Số đọc từ assets/data/trum/.

const BT := preload("res://tests/test_ai_ban_thang.gd")


# ---------------------------------------------------------------- tiện ích

static func world_at(room: int, seed_v: int = 1, nightmare: bool = false, invincible: bool = true) -> World:
	var st := RunState.new()
	st.seed_value = seed_v
	st.chapter = 4
	st.difficulty = "ac_mong" if nightmare else "thuong"
	st.debug = {"phong_dau": room}
	if invincible:
		st.debug["bat_tu"] = true
	var w := World.new()
	w.start(st.to_header(), RulesData.get_default())
	w.take_events()
	BT.pacify(w)
	w.player.hp_max = 1000000
	w.player.hp = 1000000
	return w


static func boss_ai(w: World) -> BossBase:
	var b := w.get_boss()
	return b.ai[0] as BossBase if b != null and not b.ai.is_empty() else null


## Chạy tới khi trùm bắt đầu đòn `id`; trả sự kiện của bước đó (bước đòn bắt đầu: báo trước đã đặt).
static func run_until_attack(w: World, id: String, limit: int = 60 * 90, f: Callable = Callable()) -> bool:
	var ai := boss_ai(w)
	for i in limit:
		w.step(InputFrame.new())
		if f.is_valid():
			f.call(w)
		if ai.current == id and ai.attack_steps == 0:
			return true
	return false


static func owned_telegraphs(w: World, uid: int) -> Array[Telegraph]:
	var out: Array[Telegraph] = []
	for t in w.telegraphs:
		if t.owner_uid == uid:
			out.append(t)
	return out


## Người chơi đứng yên ở `p` (đặt lại mỗi bước).
static func pin(p: Vector2) -> Callable:
	return func(w: World) -> void:
		w.player.pos = p


# ---------------------------------------------------------------- Ngạc Ngư

func test_ngac_ngu_vao_tran(t: Object) -> bool:
	var w := world_at(10)
	t.eq(w.room.room_type, "phu", "phòng 10 là trùm phụ")
	t.eq(w.room.map_id, "c4_phu", "sơ đồ Bến Ngạc Ngư")
	var b := w.get_boss()
	t.check(b != null, "có trùm")
	if b == null:
		return true
	t.eq(b.kind, "ngac_ngu", "kind")
	t.check(b.sub_boss, "trùm phụ")
	t.near(b.hp_max, 2000.0, 0.001, "máu 2.000 (§4 #5)")
	t.check(b.ai[0] is NgacNguAI, "AI NgacNguAI")
	t.check(b.chain != null and b.chain.size() == 8, "đầu + 6 đốt + đuôi")
	var ai := b.ai[0] as NgacNguAI
	t.eq(ai.ring_pts.size(), (w.rules.room("c4_phu").get("duong_boi", []) as Array).size(), "vòng mép hồ = duong_boi của c4_phu")
	var w2 := world_at(10, 1, true)
	t.near(w2.get_boss().hp_max, 3200.0, 0.001, "Ác Mộng 3.200")
	return true


## Đủ ba đòn A / B / C trong 60 s; đòn A và B có báo trước ≥ 0,6 s trước khi đánh xuống; không kẹt (đầu không đứng yên quá 6 s).
func test_ngac_ngu_ba_don_co_bao_truoc(t: Object) -> bool:
	var w := world_at(10, 3)
	var b := w.get_boss()
	var ai := boss_ai(w) as NgacNguAI
	var seen := {}
	var tele_ok := {"A": false, "B": false}
	var still := 0
	var max_still := 0
	var last := b.pos
	for i in 60 * 60:
		var a := float(i) * 0.013
		w.player.pos = Vector2(128.0 + 70.0 * cos(a), 360.0 + 30.0 * sin(a * 1.3))
		w.step(InputFrame.new())
		if ai.current != "":
			seen[ai.current] = true
		if (ai.current == "A" or ai.current == "B") and (ai.nstage == NgacNguAI.NStage.NGAM or ai.nstage == NgacNguAI.NStage.QUAT) \
				and ai.stage_steps == 1:
			for tl in owned_telegraphs(w, b.uid):
				if tl.time_left + World.DT >= 0.6 - 0.02:
					tele_ok[ai.current] = true
		still = still + 1 if b.pos.distance_to(last) < 0.01 else 0
		max_still = maxi(max_still, still)
		last = b.pos
	for id: String in ["A", "B", "C"]:
		t.check(seen.has(id), "Ngạc Ngư ra đòn %s trong 60 s" % id)
	t.check(tele_ok["A"], "Đớp bờ: vạch ≥ 0,6 s")
	t.check(tele_ok["B"], "Quẫy đuôi: dải ≥ 0,6 s")
	t.check(max_still < 60 * 6, "không đứng yên quá 6 s (%d bước)" % max_still)
	return true


## Đớp bờ: người chơi đứng yên trên vạch thì bị đớp đúng 26 (một lần); đầu vọt rồi về đúng vòng.
func test_ngac_ngu_dop_bo_trung_26(t: Object) -> bool:
	var w := world_at(10, 5, false, false)
	var b := w.get_boss()
	var ai := boss_ai(w) as NgacNguAI
	var spot := Vector2(64, 140)
	t.check(run_until_attack(w, "A", 60 * 60, pin(spot)), "tới đòn A")
	var hp0 := w.player.hp
	var hits := 0
	for i in 60 * 4:
		w.player.pos = spot
		for ev in w.step(InputFrame.new()):
			if ev["type"] == Events.PLAYER_HIT and str(ev.get("attack", "")) == "dop_bo":
				hits += 1
		if ai.current != "A":
			break
	var reach := ai.apex.distance_to(spot)
	if reach <= ai.tele_len:
		t.eq(hits, 1, "đứng trên vạch: bị đớp một lần")
		t.near(hp0 - w.player.hp, 26.0, 0.001, "Đớp bờ 26")
	t.check(not ai.lunging and b.contact_enabled, "đầu đã về, bật chạm lại")
	t.check(ai.home, "đầu về trên vòng")
	return true


func test_ngac_ngu_ac_mong_dop_hai_lan(t: Object) -> bool:
	var w := world_at(10, 7, true)
	var ai := boss_ai(w) as NgacNguAI
	t.check(ai.attacks.has("D"), "Ác Mộng có đòn D")
	t.eq(int(ai.num("D", "lan_dop", 1.0)), 2, "D đớp 2 lần")
	t.check(run_until_attack(w, "D", 60 * 90), "Ác Mộng ra đòn D")
	var bites := 0
	for i in 60 * 6:
		for ev in w.step(InputFrame.new()):
			if ev["type"] == Events.ENEMY_ACTION and str(ev.get("action", "")) == "dop":
				bites += 1
		if ai.current != "D":
			break
	t.eq(bites, 2, "D: hai cú đớp")
	return true


# ---------------------------------------------------------------- Giao Long

func test_giao_long_vao_tran(t: Object) -> bool:
	var w := world_at(20)
	t.eq(w.room.room_type, "trum", "phòng 20 là trùm")
	t.eq(w.room.map_id, "c4_tru", "sơ đồ Bến Nước")
	var b := w.get_boss()
	t.check(b != null and b.ai[0] is GiaoLongAI, "AI GiaoLongAI")
	if b == null:
		return true
	t.eq(b.kind, "giao_long", "kind")
	t.near(b.hp_max, 6400.0, 0.001, "máu 6.400 (§4 #6 khởi điểm 4.700, bot cân 04/11)")
	t.check(b.chain != null and b.chain.size() == 10, "đầu + 9 đốt")
	var ai := b.ai[0] as GiaoLongAI
	t.eq(ai.drum_cells.size(), 3, "3 chum mực")
	t.near(ai.damage_factor(b, w, b.pos), 0.5, 0.0001, "lặn: ×0,5")
	t.near(world_at(20, 1, true).get_boss().hp_max, 10240.0, 0.001, "Ác Mộng 10.240 (×1,6)")
	return true


## Chum: chum đầu sáng sau mở đầu; mỗi lúc ≤ 1 chum sáng; chạm (≤ 18 px) → Hình Rồng 7 s (×1,5), hết thì về ×0,5; chum KHÁC sáng sau 12 s.
func test_giao_long_chum_muc_hinh_rong(t: Object) -> bool:
	var w := world_at(20, 2)
	var b := w.get_boss()
	var ai := b.ai[0] as GiaoLongAI
	var far := Vector2(128, 380)
	var lit_at := -1
	for i in 60 * 10:
		w.player.pos = far
		w.step(InputFrame.new())
		var n := 0
		for k in ai.drum_cells.size():
			if ai.drum_lit(k, w):
				n += 1
		t.check(n <= 1, "mỗi lúc ≤ 1 chum sáng") if n > 1 else null
		if ai.chum_lit >= 0:
			lit_at = w.step_index
			break
	t.check(lit_at > 0, "chum đầu tiên sáng trong 10 s")
	if ai.chum_lit < 0:
		return true
	var used := ai.chum_lit
	var cpos := ai.chum_pos(used)
	var evs: Array[Dictionary] = []
	w.player.pos = cpos + Vector2(0, -14)
	evs.append_array(w.step(InputFrame.new()))
	var got := false
	var taken := 0
	for ev in evs:
		if ev["type"] == Events.ENEMY_ACTION and str(ev.get("action", "")) == "hinh_rong":
			got = true
		if ev["type"] == Events.HINH_RONG_TAKEN:
			taken += 1
			t.eq(str(ev.get("kind", "")), "giao_long", "HINH_RONG_TAKEN: kind giao_long")
			t.eq(int(ev.get("count", 0)), 1, "HINH_RONG_TAKEN: lần 1")
	t.check(got, "chạm chum sáng → enemy_action hinh_rong")
	t.eq(taken, 1, "chạm chum sáng → đúng 1 sự kiện HINH_RONG_TAKEN")
	t.check(ai.hinh_rong_active(w), "đang mang Hình Rồng")
	t.check(ai.surfaced, "Giao Long nổi lên")
	t.near(ai.damage_factor(b, w, b.pos), 1.5, 0.0001, "Hình Rồng: ×1,5")
	t.eq(ai.chum_lit, -1, "chum vừa dùng tắt")
	t.eq(ai.hinh_rong_count, 1, "đếm 1 lần Hình Rồng")
	var t_used := w.step_index
	var ended := -1
	var next_lit := -1
	for i in 60 * 14:
		w.player.pos = far
		w.step(InputFrame.new())
		if ended < 0 and not ai.hinh_rong_active(w):
			ended = w.step_index
		if ai.chum_lit >= 0:
			next_lit = w.step_index
			break
	t.near(float(ended - t_used) * World.DT, 7.0, 0.05, "Hình Rồng kéo dài 7 s")
	t.near(ai.damage_factor(b, w, b.pos), 0.5, 0.0001, "hết Hình Rồng: lặn lại ×0,5")
	t.near(float(next_lit - t_used) * World.DT, 12.0, 0.05, "chum khác sáng sau 12 s")
	t.check(ai.chum_lit != used, "chum sáng lại là chum khác")
	return true


## Trong Hình Rồng: không ra đòn A (bỏ qua), đòn B bắn thẳng xuống (không nhắm người chơi).
func test_giao_long_hinh_rong_bo_don_a_b_khong_nham(t: Object) -> bool:
	var w := world_at(20, 4)
	var ai := boss_ai(w) as GiaoLongAI
	var spot := Vector2(200, 260)
	var a_strikes := 0
	var b_aims: Array[Vector2] = []
	for i in 60 * 50:
		# luôn giữ Hình Rồng: có chum sáng thì "chạm" nó, xong về chỗ đứng
		if ai.chum_lit >= 0:
			w.player.pos = ai.chum_pos(ai.chum_lit) + Vector2(0, -14)
		else:
			w.player.pos = spot
		if not ai.hinh_rong_active(w):
			ai.hinh_rong_until = w.step_index + 600   # thử: kéo dài Hình Rồng để quan sát nhiều đòn
			ai.surfaced = true
		for ev in w.step(InputFrame.new()):
			if ev["type"] == Events.ENEMY_ACTION and str(ev.get("action", "")) == "can":
				a_strikes += 1
		if (ai.current == "B" or ai.current == "B2") and ai.gstage == GiaoLongAI.GStage.LOAT_BAO and ai.stage_steps == 1:
			b_aims.append(ai.aim)
	t.eq(a_strikes, 0, "Hình Rồng: Giao Long không rình cắn")
	t.check(b_aims.size() >= 1, "có đòn B trong lúc Hình Rồng (%d)" % b_aims.size())
	for v in b_aims:
		t.check(v.distance_to(Vector2.DOWN) < 0.001, "đòn B không nhắm người chơi (thẳng xuống)")
	return true


## Đòn A ngoài Hình Rồng: vòng 20 dưới chân, báo 0,8 s, trúng 26; đòn C dải sóng dọc mép nước; mọi đòn > 15 có báo trước ≥ 0,6 s.
func test_giao_long_don_co_bao_truoc(t: Object) -> bool:
	var w := world_at(20, 6, false, false)
	var b := w.get_boss()
	var ai := boss_ai(w) as GiaoLongAI
	var spot := Vector2(128, 250)
	t.check(run_until_attack(w, "A", 60 * 30, pin(spot)), "tới đòn A")
	var ring: Telegraph = null
	for tl in owned_telegraphs(w, b.uid):
		if tl.kind == Telegraph.RING:
			ring = tl
	t.check(ring != null, "vòng báo trước")
	if ring != null:
		t.check(ring.time_left >= 0.8 - 0.02, "vòng ≥ 0,8 s (%.2f)" % ring.time_left)
		t.check(ring.pos.distance_to(spot) < 0.5, "vòng dưới chân người chơi")
	var hp0 := w.player.hp
	for i in 60 * 3:
		w.player.pos = spot
		w.step(InputFrame.new())
		if ai.current != "A":
			break
	t.near(hp0 - w.player.hp, 26.0, 0.001, "Rình cắn 26")
	t.check(run_until_attack(w, "C", 60 * 30, pin(Vector2(128, 380))), "tới đòn C")
	var band_ok := false
	for tl in owned_telegraphs(w, b.uid):
		if absf(tl.pos.y - (ai.edge_y + 16.0)) < 0.5 and tl.time_left >= 0.7 - 0.02:
			band_ok = true
	t.check(band_ok, "Sóng: dải 32 px dọc mép nước, báo ≥ 0,7 s")
	return true


## Pha 3: gọi Rắn Suối (quái phụ), không quá 3 con sống; chum sáng lại sau 8 s.
func test_giao_long_pha_3_goi_ran(t: Object) -> bool:
	var w := world_at(20, 8)
	var b := w.get_boss()
	var ai := b.ai[0] as GiaoLongAI
	for i in 60 * 20:
		w.player.pos = Vector2(128, 390)
		if b.phase < 3 and b.invuln_steps == 0 and b.is_active():
			w.damage_enemy(b, 400.0, false, "dan", b.pos)
		w.step(InputFrame.new())
		if b.phase >= 3:
			break
	var max_alive := 0
	var summoned := false
	for i in 60 * 40:
		w.player.pos = Vector2(128, 390)
		w.step(InputFrame.new())
		var n := 0
		for e in w.enemies:
			if e.alive and e.kind == "ran_suoi":
				n += 1
				t.check(e.minion, "Rắn Suối gọi ra là quái phụ") if not e.minion else null
		if n > 0:
			summoned = true
		max_alive = maxi(max_alive, n)
	t.eq(b.phase, 3, "vào pha 3")
	t.check(summoned, "pha 3 gọi Rắn Suối")
	t.check(max_alive <= 3, "tối đa 3 Rắn Suối sống (%d)" % max_alive)
	# chum sáng lại 8 s ở pha 3
	var waited := 0
	while ai.chum_lit < 0 and waited < 60 * 20:
		w.step(InputFrame.new())
		waited += 1
	if ai.chum_lit >= 0:
		w.player.pos = ai.chum_pos(ai.chum_lit) + Vector2(0, -14)
		w.step(InputFrame.new())
		var t0 := w.step_index
		while ai.chum_lit < 0 and w.step_index - t0 < 60 * 20:
			w.player.pos = Vector2(128, 390)
			w.step(InputFrame.new())
		t.near(float(w.step_index - t0) * World.DT, 8.0, 0.05, "pha 3: chum sáng lại sau 8 s")
	return true


## Hết máu: lặn sâu bỏ đi (enemy_action lan_sau), không còn chum sáng, phòng thắng.
func test_giao_long_het_mau_lan_di(t: Object) -> bool:
	var w := world_at(20, 9)
	var b := w.get_boss()
	for i in 200:
		w.step(InputFrame.new())
	var gone := false
	var defeated := false
	b.phase = 3
	b.hp = 1.0
	b.invuln_steps = 0
	w.damage_enemy(b, 99999.0, false, "dan", b.pos)
	var evs: Array[Dictionary] = w.take_events()
	evs.append_array(w.step(InputFrame.new()))
	for ev in evs:
		if ev["type"] == Events.ENEMY_ACTION and str(ev.get("action", "")) == "lan_sau":
			gone = true
		if ev["type"] == Events.BOSS_DEFEATED and str(ev.get("kind", "")) == "giao_long":
			defeated = true
	t.check(defeated, "BOSS_DEFEATED kind giao_long")
	t.check(not b.alive, "Giao Long hết máu")
	t.check(gone, "lặn sâu bỏ đi (lan_sau)")
	var ai := b.ai[0] as GiaoLongAI
	t.eq(ai.chum_lit, -1, "không còn chum sáng")
	return true


## Tất định: hai trận cùng seed → cùng băm sau 40 s (cả Ác Mộng).
func test_trum_c4_tat_dinh(t: Object) -> bool:
	for room: int in [10, 20]:
		for nm: bool in [false, true]:
			var hs: Array = []
			for k in 2:
				var w := world_at(room, 11, nm)
				for i in 60 * 40:
					var a := float(i) * 0.02
					w.player.pos = Vector2(128.0 + 60.0 * cos(a), 330.0 + 40.0 * sin(a))
					w.step(InputFrame.new())
				hs.append(w.state_hash())
			t.eq(hs[0], hs[1], "phòng %d %s tất định" % [room, "Ác Mộng" if nm else "Thường"])
	return true


## Ngạc Ngư hết máu: lõi phát BOSS_DEFEATED kind ngac_ngu, sub_boss true (như trùm cũ).
func test_ngac_ngu_het_mau_boss_defeated(t: Object) -> bool:
	var w := world_at(10, 12)
	var b := w.get_boss()
	for i in 200:
		w.step(InputFrame.new())
	b.hp = 1.0
	b.invuln_steps = 0
	w.damage_enemy(b, 99999.0, false, "dan", b.pos)
	var evs: Array[Dictionary] = w.take_events()
	evs.append_array(w.step(InputFrame.new()))
	var ok := false
	for ev in evs:
		if ev["type"] == Events.BOSS_DEFEATED and str(ev.get("kind", "")) == "ngac_ngu" and bool(ev.get("sub_boss", false)):
			ok = true
	t.check(not b.alive, "Ngạc Ngư hết máu")
	t.check(ok, "BOSS_DEFEATED kind ngac_ngu, sub_boss")
	return true
