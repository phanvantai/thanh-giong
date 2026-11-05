extends RefCounted
## Test 1.1 Âu Cơ chơi được (luồng B, docs/10 §4 #2 #9, §7): nhân vật suy từ chương (`RunState.nhan_vat`), lưu / nạp (thiếu khóa = Long
## Quân), băm lượt Long Quân không đổi, chỉ số Âu Cơ, Tiên Khí, Lông Vũ (lông tự tìm mỗi "Né!"), Áo Lông Tiên (đi bộ, bất tử, 2 lông /
## 0,3 s, kết Cánh Hạ + 1 s bất tử), cờ chung "đang tuyệt chiêu" cho kỹ năng (Hơi Rồng), tự kích hoạt, tất định.
## Chương 4 chưa có ở luồng B: ép `nhan_vat = "au_co"` trong tiêu đề trên phòng chương 1.

const CORE := "res://tests/test_core.gd"
const AU_CO := {"nhan_vat": "au_co"}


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


static func feathers(w: World) -> int:
	var n := 0
	for i in w.player_bullets.count:
		if (w.player_bullets.flags[i] & BulletManager.F_LONG_VU) != 0:
			n += 1
	return n


## Bảng số Âu Cơ trong dữ liệu (để test không gõ số tay).
static func tbl(path: String, default_value: float) -> float:
	return RulesData.num(LongKhi.tien_table(RulesData.get_default()), path, default_value)


# ---------------------------------------------------------------- nhân vật suy từ chương, lưu / nạp

func test_nhan_vat_suy_tu_chuong_chuong_4_la_au_co(t: Object) -> bool:
	t.eq(RunState.nhan_vat_cho_chuong(4), RunState.AU_CO, "chương 4 = Âu Cơ")
	for ch: int in [1, 2, 3]:
		t.eq(RunState.nhan_vat_cho_chuong(ch), RunState.LAC_LONG_QUAN, "chương %d = Long Quân" % ch)
	var h := header(1)
	t.check(not h.has("nhan_vat"), "tiêu đề 1.0 không có khóa")
	t.eq(RunState.from_header(h).nhan_vat, RunState.LAC_LONG_QUAN, "tiêu đề chương 1 thiếu khóa → Long Quân")
	h["chuong"] = 4
	t.eq(RunState.from_header(h).nhan_vat, RunState.AU_CO, "tiêu đề chương 4 thiếu khóa → Âu Cơ")
	t.eq(RunState.from_header(header(1, AU_CO)).nhan_vat, RunState.AU_CO, "khóa tiêu đề thắng suy từ chương")
	t.eq(RunState.from_header(header(1, {"nhan_vat": "la"})).nhan_vat, RunState.LAC_LONG_QUAN, "id lạ → Long Quân")
	return true


func test_luu_nap_thieu_khoa_mac_dinh_long_quan(t: Object) -> bool:
	var lq := RunState.from_header(header(3))
	t.check(not lq.to_dict().has("nhan_vat"), "bản lưu Long Quân không thêm khóa (như 1.0)")
	t.check(not lq.to_header().has("nhan_vat"), "tiêu đề Long Quân không thêm khóa")
	var ac := RunState.from_header(header(3, AU_CO))
	var d := ac.to_dict()
	t.eq(str(d.get("nhan_vat", "")), RunState.AU_CO, "bản lưu Âu Cơ có khóa")
	t.eq(str(ac.to_header().get("nhan_vat", "")), RunState.AU_CO, "tiêu đề Âu Cơ có khóa")
	t.eq(RunState.from_dict(str_to_var(var_to_str(d))).nhan_vat, RunState.AU_CO, "nạp lại Âu Cơ")
	d.erase("nhan_vat")
	t.eq(RunState.from_dict(d).nhan_vat, RunState.LAC_LONG_QUAN, "bản lưu thiếu khóa → Long Quân")
	t.eq(RunState.RULES_VERSION, 4, "không tăng phiên bản luật / bản lưu")
	return true


func test_bam_long_quan_khong_doi_khi_ghi_khoa(t: Object) -> bool:
	var a := World.new()
	a.start(header(5))
	var b := World.new()
	b.start(header(5, {"nhan_vat": "lac_long_quan"}))
	var c := World.new()
	c.start(header(5, AU_CO))
	t.eq(a.state_hash(), b.state_hash(), "ghi khóa lac_long_quan không đổi băm")
	t.check(a.state_hash() != c.state_hash(), "Âu Cơ có băm khác")
	t.check(not a.player.is_au_co() and c.player.is_au_co(), "player.nhan_vat theo tiêu đề")
	return true


func test_nap_dau_phong_au_co_cung_bam(t: Object) -> bool:
	var w := World.new()
	w.start(header(9, {"nhan_vat": "au_co", "go_loi": {"bat_tu": true}}))
	var snap := w.room_snapshot
	t.eq(str(snap.get("nhan_vat", "")), RunState.AU_CO, "bản lưu đầu phòng ghi Âu Cơ")
	var a := World.new()
	a.restore(snap)
	var b := World.new()
	b.restore(str_to_var(var_to_str(snap)))
	t.check(a.player.is_au_co(), "nạp lại vẫn là Âu Cơ")
	t.eq(a.player.hp_max, int(tbl("mau_toi_da", 85.0)), "máu tối đa Âu Cơ sau khi nạp")
	for i in 900:
		var mv := Vector2.RIGHT.rotated(float(i / 40) * 2.1) if i % 120 < 50 else Vector2.ZERO
		var f := InputFrame.new(mv, i == 400)
		for x: World in [a, b]:
			if x.is_awaiting():
				x.apply_decision(RunDecision.new(x.step_index, x.awaiting_kind, 0))
			x.step(f)
	t.eq(a.state_hash(), b.state_hash(), "nạp từ var_to_str → cùng băm sau 900 bước")
	var lq_snap := snap.duplicate(true)
	lq_snap.erase("nhan_vat")
	var c := World.new()
	c.restore(lq_snap)
	t.check(not c.player.is_au_co(), "bản lưu thiếu khóa → Long Quân")
	return true


# ---------------------------------------------------------------- chỉ số + Tiên Khí

func test_chi_so_au_co_tu_du_lieu(t: Object) -> bool:
	var w := sandbox(1, AU_CO)
	var s := w.player.stats
	t.eq(w.player.hp_max, int(tbl("mau_toi_da", 85.0)), "máu 85")
	t.near(float(s["move_speed"]), tbl("toc_chay", 80.0), 0.001, "tốc chạy 80")
	t.near(float(s["hb_bullet"]), tbl("hb_dan", 4.0), 0.001, "hitbox 4")
	t.near(float(s["near_pad"]), tbl("dem_ne", 8.0), 0.001, "đệm Né! 8")
	t.near(float(s["lk_per_s"]), tbl("tien_khi/moi_giay_danh", 2.0), 0.001, "Tiên Khí +2/s")
	t.near(float(s["lk_per_near"]), tbl("tien_khi/moi_ne", 4.0), 0.001, "Tiên Khí +4 mỗi Né!")
	t.near(float(s["lk_per_elite"]), tbl("tien_khi/moi_tinh_anh", 4.0), 0.001, "Tiên Khí +4 mỗi Tinh Anh")
	t.eq(int(s["dragon_steps"]), World.steps(tbl("ao_long_tien/thoi_gian", 3.0)), "Áo Lông Tiên 3 s")
	t.eq(str(s.get("ult_kind", "")), LongKhi.KIEU_TIEN, "kiểu tiên")
	t.eq(LongKhi.kieu(w.player), LongKhi.KIEU_TIEN, "LongKhi.kieu = tien")
	var lq := sandbox(1)
	t.eq(lq.player.hp_max, 100, "Long Quân giữ 100 máu")
	t.near(float(lq.player.stats["move_speed"]), 72.0, 0.001, "Long Quân giữ tốc 72")
	t.check(not lq.player.stats.has("ult_kind") and not lq.player.stats.has("lk_per_elite"), "Long Quân không có khóa mới")
	t.eq(LongKhi.kieu(lq.player), LongKhi.KIEU_RONG, "LongKhi.kieu = rong")
	return true


func test_tien_khi_nap_khi_danh_va_ne(t: Object) -> bool:
	var w := sandbox(1, AU_CO)
	var p := w.player.pos
	w.spawn_enemy_bullet(p + Vector2(-60, -10), Vector2(90, 0), 3.0, 8.0)   # cách tâm 10 px: trúng ≤ 7, Né! ≤ 7 + 8
	var near := 0
	for i in 90:
		near += count_type(w.step(InputFrame.new()), Events.NEAR_MISS)
	t.eq(near, 1, "một lần Né!")
	t.near(w.player.long_khi, 4.0, 0.001, "+4 Tiên Khí mỗi Né! (không quái: không nạp theo giây)")
	t.eq(feathers(w), 0, "không có quái thì Lông Vũ không bắn")
	# Đệm Né! 8 px: viên cách 14 px vẫn tính (Long Quân 6 px thì không).
	w.player.near_miss_cd_steps = 0
	w.spawn_enemy_bullet(p + Vector2(-60, -14), Vector2(90, 0), 3.0, 8.0)
	near = 0
	for i in 90:
		near += count_type(w.step(InputFrame.new()), Events.NEAR_MISS)
	t.eq(near, 1, "đệm 8 px: cách 14 px vẫn Né!")
	# Đánh: +2/s khi còn quái.
	var w2 := sandbox(1, AU_CO)
	dummy(w2, w2.player.pos + Vector2(0, -100), 100000.0)
	var attacking := 0
	for i in 120:
		w2.step(InputFrame.new())
		if w2.player.is_attacking_state():
			attacking += 1
	t.near(w2.player.long_khi, 2.0 * attacking / 60.0, 0.06, "+2 Tiên Khí mỗi giây tự đánh")
	return true


# ---------------------------------------------------------------- Lông Vũ

func test_long_vu_moi_ne_ban_mot_long_tu_tim(t: Object) -> bool:
	var w := sandbox(1, AU_CO)
	var p := w.player
	# Quái lệch sang trái-trên; Âu Cơ chạy qua lại để không tự đánh (chỉ lông gây sát thương).
	var e := dummy(w, p.pos + Vector2(-70, -90), 100000.0)
	w.spawn_enemy_bullet(p.pos + Vector2(-60, -10), Vector2(90, 0), 3.0, 8.0)
	var fired_at := -1
	var dealt: Array[Dictionary] = []
	for i in 240:
		var ev := w.step(InputFrame.new(Vector2.LEFT if i % 2 == 0 else Vector2.RIGHT))
		if fired_at < 0 and count_type(ev, Events.NEAR_MISS) > 0:
			fired_at = i
			t.eq(feathers(w), 1, "Né! → 1 lông")
			t.eq(w.player_bullets.owner[w.player_bullets.count - 1], e.uid, "lông nhắm quái")
		for x in ev:
			if x["type"] == Events.ENEMY_HIT:
				dealt.append(x)
	t.check(fired_at >= 0, "có Né!")
	t.eq(dealt.size(), 1, "lông trúng đúng một lần")
	if dealt.size() == 1:
		t.eq(str(dealt[0]["source"]), LongKhi.SRC_FEATHER, "nguồn long_vu")
		var want := Damage.finalize(p.attack_value() * tbl("long_vu/he_so_ne", 0.6))
		t.eq(int(dealt[0]["amount"]), want, "60% ATK, không nhân W")
	t.eq(feathers(w), 0, "lông tan sau khi trúng")
	return true


func test_long_vu_khong_co_o_long_quan(t: Object) -> bool:
	var w := sandbox(1)
	dummy(w, w.player.pos + Vector2(0, -120), 100000.0)
	w.spawn_enemy_bullet(w.player.pos + Vector2(-60, -10), Vector2(90, 0), 3.0, 8.0)
	var near := 0
	for i in 90:
		near += count_type(w.step(InputFrame.new(Vector2.LEFT if i % 2 == 0 else Vector2.RIGHT)), Events.NEAR_MISS)
		t.eq(feathers(w), 0, "Long Quân không bắn lông")
	t.eq(near, 1, "vẫn có Né!")
	var empty := sandbox(1, AU_CO)
	t.eq(LongKhi.fire_feathers(empty, empty.player, 2, 1.0), 0, "không quái → không lông")
	return true


# ---------------------------------------------------------------- Áo Lông Tiên + Cánh Hạ

func test_ao_long_tien_di_bo_bat_tu_ban_long_ket_canh_ha(t: Object) -> bool:
	var w := sandbox(1, AU_CO)
	var p := w.player
	var start := p.pos
	var a := dummy(w, start + Vector2(-40, -30), 100000.0)   # trong Cánh Hạ (72 px) khi đứng yên — nhưng nàng đi ngang 50 px
	var b := dummy(w, start + Vector2(60, -150), 100000.0)
	p.long_khi = 50.0
	var ev := w.step(InputFrame.new(Vector2.ZERO, true))
	t.eq(count_type(ev, Events.ULTIMATE_DENIED), 1, "chưa đầy → từ chối")
	p.long_khi = 100.0
	ev = w.step(InputFrame.new(Vector2.ZERO, true))
	var st := first_of(ev, Events.DRAGON_STARTED)
	t.eq(str(st.get("kieu", "")), LongKhi.KIEU_TIEN, "DRAGON_STARTED kieu = tien")
	t.check(p.is_ultimate(), "cờ chung đang tuyệt chiêu")
	t.eq(p.long_khi, 0.0, "Tiên Khí về 0")
	t.check(p.dragon_chain == null, "không có thân rồng")
	# Đi bộ sang phải 0,5 s rồi đứng: 100 px/s → 50 px (không tăng tốc).
	var x0 := p.pos.x
	var feather_events := 0
	var vulnerable := 0
	var fired := 0
	var ended := {}
	var wave := {}
	var first_targets: Array[int] = []
	var hp_a := a.hp
	var steps := 0
	for i in 240:
		var mv := Vector2.RIGHT if i < 30 else Vector2.ZERO
		if i == 30:
			t.near(p.pos.x - x0, tbl("ao_long_tien/toc", 100.0) * 0.5, 2.0, "đi bộ 100 px/s")
		var before := feathers(w)
		ev = w.step(InputFrame.new(mv))
		steps += 1
		if p.is_ultimate() and p.is_vulnerable():
			vulnerable += 1
		fired += count_type(ev, Events.ATTACK_FIRED)
		for x in ev:
			if x["type"] == Events.BULLET_SPAWNED and x.get("long_vu", false):
				feather_events += int(x["count"])
		if first_targets.is_empty() and feathers(w) - before == 2:
			var pb := w.player_bullets
			first_targets = [pb.owner[pb.count - 2], pb.owner[pb.count - 1]]
		if count_type(ev, Events.DRAGON_WAVE) > 0:
			wave = first_of(ev, Events.DRAGON_WAVE)
		if count_type(ev, Events.DRAGON_ENDED) > 0:
			ended = first_of(ev, Events.DRAGON_ENDED)
			break
	t.check(not ended.is_empty(), "Áo Lông Tiên kết thúc")
	t.eq(steps, World.steps(tbl("ao_long_tien/thoi_gian", 3.0)), "kéo dài 3 s")
	t.eq(str(ended.get("kieu", "")), LongKhi.KIEU_TIEN, "DRAGON_ENDED kieu = tien")
	t.eq(vulnerable, 0, "bất tử suốt Áo Lông Tiên")
	t.eq(fired, 0, "không tự đánh bằng vũ khí")
	var volleys := ceili(tbl("ao_long_tien/thoi_gian", 3.0) / tbl("ao_long_tien/nhip_long", 0.3) - 0.001)
	t.eq(feather_events, volleys * int(tbl("ao_long_tien/so_long", 2.0)), "2 lông mỗi 0,3 s")
	t.eq(first_targets.size(), 2, "loạt đầu 2 lông")
	if first_targets.size() == 2:
		t.check(first_targets[0] != first_targets[1], "hai lông hai mục tiêu khác nhau")
	t.near(float(wave.get("radius", 0.0)), tbl("ao_long_tien/canh_ha_ban_kinh", 72.0), 0.001, "Cánh Hạ r 72 (không trùm)")
	t.eq(p.state, Player.State.STANDING, "về đứng")
	t.eq(p.invuln_steps, World.steps(tbl("ao_long_tien/bat_tu_sau", 1.0)), "+1 s bất tử sau Cánh Hạ")
	t.check(a.hp < hp_a, "quái gần trúng lông / Cánh Hạ")
	t.check(b.hp < 100000.0, "quái xa trúng lông")
	return true


func test_canh_ha_sat_thuong_day_lui_xoa_dan(t: Object) -> bool:
	var w := sandbox(1, AU_CO)
	var p := w.player
	LongKhi.start_ultimate(w, p)
	w.take_events()
	var e := dummy(w, p.pos + Vector2(0, -50), 100000.0)
	var far := dummy(w, p.pos + Vector2(0, -200), 100000.0)
	w.player_bullets.clear()
	w.spawn_enemy_bullet(p.pos + Vector2(30, 0), Vector2.ZERO, 3.0, 8.0)
	w.spawn_enemy_bullet(p.pos + Vector2(0, -150), Vector2.ZERO, 3.0, 8.0)
	var y0 := e.pos.y
	LongKhi.end_ultimate(w, p, true)
	var ev := w.take_events()
	var hit := {}
	for x in ev:
		if x["type"] == Events.ENEMY_HIT and int(x["uid"]) == e.uid:
			hit = x
	t.eq(str(hit.get("source", "")), LongKhi.SRC_CANH_HA, "nguồn canh_ha")
	t.eq(int(hit.get("amount", 0)), Damage.finalize(p.attack_value() * tbl("ao_long_tien/canh_ha_he_so", 3.0)), "300% ATK")
	t.near(y0 - e.pos.y, tbl("ao_long_tien/canh_ha_day_lui", 24.0), 0.5, "đẩy lùi 24 px")
	t.eq(far.hp, 100000.0, "quái ngoài bán kính không trúng")
	t.eq(w.enemy_bullets.count, 1, "xóa đạn trong bán kính, giữ đạn xa")
	# Bị cắt ngang (chuyển phòng): không nổ.
	LongKhi.start_ultimate(w, p)
	w.take_events()
	LongKhi.end_ultimate(w, p, false)
	ev = w.take_events()
	t.eq(count_type(ev, Events.DRAGON_WAVE), 0, "cắt ngang không có Cánh Hạ")
	t.eq(count_type(ev, Events.DRAGON_ENDED), 1, "vẫn báo kết thúc")
	return true


func test_canh_ha_phong_trum_ban_kinh_120(t: Object) -> bool:
	var w := sandbox(1, AU_CO)
	var p := w.player
	var boss := dummy(w, p.pos + Vector2(0, -100), 100000.0)
	boss.boss = true
	LongKhi.start_ultimate(w, p)
	w.take_events()
	LongKhi.end_ultimate(w, p, true)
	var wave := first_of(w.take_events(), Events.DRAGON_WAVE)
	t.near(float(wave.get("radius", 0.0)), tbl("ao_long_tien/canh_ha_ban_kinh_trum", 120.0), 0.001, "có trùm: r 120")
	t.check(boss.hp < 100000.0, "trùm cách 100 px trúng Cánh Hạ")
	return true


# ---------------------------------------------------------------- kỹ năng chung, tự kích hoạt, tất định

func test_hoi_rong_cong_giay_cho_ao_long_tien(t: Object) -> bool:
	var w := World.new()
	w.start(header(2, {"nhan_vat": "au_co", "go_loi": {"ky_nang": ["tr_hoi_rong"]}}))
	var tp: Dictionary = w.rules.skills["tr_hoi_rong"].get("tham_so", {})
	var base := World.steps(tbl("ao_long_tien/thoi_gian", 3.0))
	t.eq(int(w.player.stats["dragon_steps"]), base + World.steps(float(tp.get("them_giay", 0.5))), "Hơi Rồng +0,5 s Áo Lông Tiên")
	t.near(float(w.player.stats["lk_mult"]), 1.0 + float(tp.get("nhanh", 0.4)), 0.001, "Hơi Rồng nhanh Tiên Khí")
	return true


func test_tu_kich_hoat_ao_long_tien(t: Object) -> bool:
	var w := sandbox(1, {"nhan_vat": "au_co", "cai_dat_luat": {"hoa_rong_tu_dong": true, "luot_dau_tien": false}})
	for k in 3:
		dummy(w, w.player.pos + Vector2(-30 + 30 * k, -40), 100000.0)
	w.player.long_khi = 100.0
	var ev := w.step(InputFrame.new())
	t.eq(str(first_of(ev, Events.DRAGON_STARTED).get("kieu", "")), LongKhi.KIEU_TIEN, "tự kích hoạt khi ≥ 3 quái gần")
	return true


func test_tat_dinh_luot_au_co(t: Object) -> bool:
	var hashes: Array[String] = []
	var ults := 0
	for run in 2:
		var w := World.new()
		w.start(header(21, {"nhan_vat": "au_co", "go_loi": {"bat_tu": true, "long_khi": 100}}))
		for i in 1500:
			if w.is_over():
				break
			if w.is_awaiting():
				w.apply_decision(RunDecision.new(w.step_index, w.awaiting_kind, 0))
				continue
			var mv := Vector2.UP.rotated(float(i / 45) * 1.7) if i % 90 < 40 else Vector2.ZERO
			var ev := w.step(InputFrame.new(mv, i % 300 == 60))
			if run == 0:
				ults += count_type(ev, Events.DRAGON_STARTED)
		hashes.append(w.state_hash())
	t.eq(hashes[0], hashes[1], "cùng tiêu đề + cùng đầu vào → cùng băm")
	t.check(ults >= 1, "có Áo Lông Tiên trong lượt (%d)" % ults)
	return true


# ---------------------------------------------------------------- hình + view (đọc lõi, không đổi trạng thái)

func test_to_hinh_au_co_cung_xuong_long_quan(t: Object) -> bool:
	var fr: Dictionary = RulesData.read_json("res://assets/khung_hinh.json")
	var ac: Dictionary = fr.get("nhan_vat/au_co.png", {})
	var lq: Dictionary = fr.get("nhan_vat/long_quan.png", {})
	t.check(not ac.is_empty(), "khung_hinh.json có au_co.png")
	t.eq(ac.get("khung"), lq.get("khung"), "cùng cỡ khung")
	t.eq(ac.get("chan"), lq.get("chan"), "cùng gốc chân")
	t.eq(ac.get("tam_hitbox"), lq.get("tam_hitbox"), "cùng tâm hitbox")
	var anims: Dictionary = ac.get("hoat_canh", {})
	for k: String in (lq.get("hoat_canh", {}) as Dictionary).keys():
		t.eq(anims.get(k), (lq["hoat_canh"] as Dictionary)[k], "cùng hoạt cảnh %s" % k)
	t.check(anims.has("ao_long_xuong") and anims.has("ao_long_len"), "có khung Áo Lông Tiên")
	t.eq((ac.get("neo_tay", []) as Array).size(), 26, "26 neo tay")
	var img: Image = (load("res://assets/nhan_vat/au_co.png") as Texture2D).get_image()
	t.eq(img.get_width(), int(ac["cot"]) * int((ac["khung"] as Array)[0]), "bề rộng tờ khớp cot")
	t.eq(img.get_height(), int(ac["hang"]) * int((ac["khung"] as Array)[1]), "bề cao tờ khớp hang")
	t.eq(int((fr.get("dan/long_vu.png", {}) as Dictionary).get("so_huong", 0)), 16, "lông bay 16 hướng")
	return true


func test_view_chon_to_au_co_va_ve_long(t: Object) -> bool:
	var v := WorldView.new()
	v.frames = RulesData.read_json("res://assets/khung_hinh.json")
	var w := sandbox(1, AU_CO)
	t.eq(v.player_sheet_key(w.player), WorldView.KEY_AU_CO, "Âu Cơ → tờ au_co.png")
	t.eq(v.player_sheet_key(sandbox(1).player), WorldView.KEY_PLAYER, "Long Quân → tờ long_quan.png")
	v.free()
	var bv := BulletView.new()
	var a := Node2D.new()
	var b := Node2D.new()
	bv.setup(RulesData.read_json("res://assets/khung_hinh.json"), a, b)
	dummy(w, w.player.pos + Vector2(0, -80), 1000.0)
	t.eq(LongKhi.fire_feathers(w, w.player, 2, 1.0), 2, "bắn 2 lông")
	var h := w.state_hash()
	bv.update_bullets(w, 0.0, 0.016)
	t.eq(w.state_hash(), h, "view không đổi lõi")
	t.check(bv._feather_base >= 0, "atlas đạn ta có lông")
	t.eq(bv.active_batches(), 1, "lông vào chung lô đạn ta")
	bv.free()
	a.free()
	b.free()
	return true


# ---------------------------------------------------------------- đợt 2: view chương 4 (vật c3, nhuộm, chum, Hình Rồng, lặn), âm Áo Lông Tiên

func test_view_chuong_4_dung_vat_nen_chuong_3(t: Object) -> bool:
	t.eq(WorldView.props_chapter(4), 3, "chương 4 → vật chương 3")
	for ch: int in [1, 2, 3]:
		t.eq(WorldView.props_chapter(ch), ch, "chương %d giữ nguyên" % ch)
	t.eq(WorldView.art_source_id({"nen": "../c3_01/nen.png"}, "c4_01"), "c3_01", "c4_01 mượn nền c3_01")
	t.eq(WorldView.art_source_id({"nen": "nen.png"}, "c4_tru"), "c4_tru", "nền riêng → chính sơ đồ")
	var pj: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/nen_phong/c4_01/phong.json"))
	if pj is Dictionary:
		t.check(WorldView.art_source_id(pj, "c4_01").begins_with("c3_"), "phong.json c4_01 thật trỏ nền c3")
	return true


func test_nhuom_chuong_4_thuong_va_ac_mong(t: Object) -> bool:
	var rules := RulesData.get_default()
	var r4: Dictionary = rules.chapters.get(4, {})
	t.eq(AcMong.che_do(r4, "thuong"), "nhuom", "chương 4 Thường: nhuộm c4")
	t.eq(AcMong.che_do(r4, "ac_mong"), "ac_mong", "chương 4 Ác Mộng: bảng đêm của chương (không chồng)")
	t.eq(AcMong.che_do(rules.chapters.get(1, {}), "thuong"), "", "chương 1 Thường: không nhuộm (như 1.0)")
	var ts := AcMong.thong_so(r4, "nhuom")
	var nh: Dictionary = r4.get("nhuom", {})
	t.near(float(ts["giam_bao_hoa"]), float(nh.get("giam_bao_hoa", -1.0)), 1e-6, "giảm bão hòa từ chuong.json › nhuom")
	t.check((ts["nhan"] as Color).is_equal_approx(Color(str(nh.get("nhan", "#000000")))), "màu nhân từ nhuom")
	t.eq(bool(ts["ap_quai"]), bool(nh.get("ap_quai", true)), "ap_quai từ nhuom")
	var am := AcMong.new()
	am.ap_dung(true, 4, r4, "nhuom")
	t.check(am.bat and am.khoa == "nhuom" and am.chuong == 4, "ap_dung nhuom bật (không cần WorldView)")
	am.ap_dung(false, 4, r4)
	t.check(not am.bat and am.khoa == "", "tắt")
	am.free()
	return true


func test_chum_muc_hinh_rong_va_giao_long_lan(t: Object) -> bool:
	var fr: Dictionary = RulesData.read_json("res://assets/khung_hinh.json")
	var cm: Dictionary = fr.get(WorldView.KEY_CHUM, {})
	var hc: Dictionary = cm.get("hoat_canh", {})
	t.check(hc.has("tat") and hc.has("sang"), "tờ chum có tat / sang")
	var w := sandbox(1, AU_CO)
	t.check(WorldView.giao_long_ai(w) == null and not WorldView.hinh_rong_on(w), "không trùm → không chum")
	var e := dummy(w, w.player.pos + Vector2(0, -150), 1000.0)
	var ai := GiaoLongAI.new()
	ai.drum_cells = [Vector2i(3, 20), Vector2i(8, 20), Vector2i(12, 20)]
	ai.drum_until = PackedInt32Array([0, GiaoLongAI.LIT, 0])
	ai.chum_lit = 1
	e.ai.append(ai)
	t.check(WorldView.giao_long_ai(w) == ai, "tìm được AI Giao Long")
	t.eq(WorldView.drum_state(ai, w, Vector2i(8, 20)), "sang", "chum đang sáng")
	t.eq(WorldView.drum_state(ai, w, Vector2i(3, 20)), "tat", "chum khác tắt")
	t.check(not WorldView.hinh_rong_on(w), "chưa Hình Rồng")
	ai.hinh_rong_until = w.step_index + 60
	t.check(WorldView.hinh_rong_on(w), "đang Hình Rồng → view vẽ vân chàm")
	ai.surfaced = false
	t.eq(ChainView.dive_mod(ai), ChainView.DIVE_MOD, "lặn → mờ chàm")
	ai.surfaced = true
	t.eq(ChainView.dive_mod(ai), Color.WHITE, "nổi → màu in đủ")
	t.eq(ChainView.dive_mod(null), Color.WHITE, "AI khác → không đổi")
	return true


func test_am_ao_long_tien_khong_gam_rong(t: Object) -> bool:
	var man := AudioDirector.load_manifest(AudioDirector.MANIFEST_PATH)
	var table: Dictionary = man.get("su_kien", {})
	var tien := AudioDirector.match_event(table, {"type": Events.DRAGON_STARTED, "kieu": LongKhi.KIEU_TIEN})
	t.check(tien != "" and tien != "sfx_hoa_rong", "Áo Lông Tiên không phát tiếng gầm (%s)" % tien)
	t.eq(AudioDirector.match_event(table, {"type": Events.DRAGON_STARTED}), "sfx_hoa_rong", "Hóa Rồng vẫn gầm")
	var wave := AudioDirector.match_event(table, {"type": Events.DRAGON_WAVE, "kieu": LongKhi.KIEU_TIEN})
	t.check(wave != "" and wave != "sfx_hoa_rong_ket", "Cánh Hạ không phát sóng rồng (%s)" % wave)
	t.eq(AudioDirector.match_event(table, {"type": Events.DRAGON_WAVE}), "sfx_hoa_rong_ket", "Cú Đáp Rồng giữ tiếng cũ")
	return true
