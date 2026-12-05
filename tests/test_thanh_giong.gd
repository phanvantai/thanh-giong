extends RefCounted
## Trạng thái: LÕI + HÌNH + VIEW XONG (RunState, char_p, Lớn Bổng, Ngựa Sắt = Hóa Rồng, băm; tờ Gióng / ngựa sắt / bụi tre; tan mực; Tre Ngà). Chưa: ảnh Pixel 3.
## Test 1.2 Thánh Gióng chơi được (luồng B, docs/11 §2 #2–#5, §5): nhân vật suy từ chương 5, lưu / nạp, băm Long Quân + Âu Cơ không
## đổi, chỉ số Gióng (máu 80, tốc 84, hitbox 4, đệm Né 6), tuyệt chiêu Ngựa Sắt dùng đúng cơ chế Hóa Rồng, nội tại Lớn Bổng (+2 máu tối đa
## + hồi 2 mỗi phòng chiến đấu sạch, trần +30), tất định.
## Chương 5 chưa có ở luồng B: ép `nhan_vat = "thanh_giong"` trong tiêu đề trên phòng chương 1.

const CORE := "res://tests/test_core.gd"
const GIONG := {"nhan_vat": "thanh_giong"}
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


## Bảng số Gióng trong dữ liệu (để test không gõ số tay).
static func tbl(path: String, default_value: float) -> float:
	return RulesData.num(World.char_table(RulesData.get_default(), RunState.THANH_GIONG), path, default_value)


## Chạy lượt `extra` với đầu vào cố định `n` bước, trả băm cuối (tự chọn thẻ đầu tiên).
static func run_hash(seed_v: int, extra: Dictionary, n: int) -> String:
	var w := World.new()
	w.start(header(seed_v, extra))
	for i in n:
		if w.is_over():
			break
		if w.is_awaiting():
			w.apply_decision(RunDecision.new(w.step_index, w.awaiting_kind, 0))
			continue
		var mv := Vector2.UP.rotated(float(i / 45) * 1.7) if i % 90 < 40 else Vector2.ZERO
		w.step(InputFrame.new(mv, i % 300 == 60))
	return w.state_hash()


# ---------------------------------------------------------------- nhân vật suy từ chương, lưu / nạp

func test_chuong_5_la_thanh_giong(t: Object) -> bool:
	t.eq(RunState.nhan_vat_cho_chuong(5), RunState.THANH_GIONG, "chương 5 = Thánh Gióng")
	t.eq(RunState.nhan_vat_cho_chuong(4), RunState.LAC_LONG_QUAN, "chương 4 đã cắt khỏi fork → mặc định Long Quân")
	for ch: int in [1, 2, 3]:
		t.eq(RunState.nhan_vat_cho_chuong(ch), RunState.LAC_LONG_QUAN, "chương %d = Long Quân" % ch)
	var h := header(1)
	h["chuong"] = 5
	t.eq(RunState.from_header(h).nhan_vat, RunState.THANH_GIONG, "tiêu đề chương 5 thiếu khóa → Gióng")
	t.eq(RunState.from_header(header(1, GIONG)).nhan_vat, RunState.THANH_GIONG, "khóa tiêu đề thanh_giong")
	t.eq(RunState.from_header(header(1, {"nhan_vat": "giong"})).nhan_vat, RunState.LAC_LONG_QUAN, "id lạ → Long Quân")
	var s := RunState.from_header(header(1, GIONG))
	t.check(s.is_thanh_giong() and not s.is_au_co(), "RunState.is_thanh_giong")
	return true


func test_luu_nap_lon_bong_chi_khi_giong(t: Object) -> bool:
	var g := RunState.from_header(header(3, GIONG))
	g.lon_bong = 14
	var d := g.to_dict()
	t.eq(str(d.get("nhan_vat", "")), RunState.THANH_GIONG, "bản lưu Gióng có khóa nhan_vat")
	t.eq(int(d.get("lon_bong", -1)), 14, "bản lưu Gióng có lon_bong")
	t.eq(str(g.to_header().get("nhan_vat", "")), RunState.THANH_GIONG, "tiêu đề Gióng có khóa")
	t.check(not g.to_header().has("lon_bong"), "tiêu đề không có lon_bong (tiến trình, không phải luật)")
	var g2 := RunState.from_dict(str_to_var(var_to_str(d)))
	t.eq(g2.nhan_vat, RunState.THANH_GIONG, "nạp lại Gióng")
	t.eq(g2.lon_bong, 14, "nạp lại Lớn Bổng")
	for extra: Dictionary in [{"nhan_vat": "lac_long_quan"}, AU_CO]:
		var o := RunState.from_header(header(3, extra))
		o.lon_bong = 9
		t.check(not o.to_dict().has("lon_bong"), "%s: to_dict không có lon_bong" % o.nhan_vat)
	var lq := d.duplicate()
	lq.erase("nhan_vat")
	t.eq(RunState.from_dict(lq).lon_bong, 0, "bản lưu thiếu nhan_vat → Long Quân, bỏ lon_bong")
	return true


func test_bam_long_quan_va_au_co_khong_doi(t: Object) -> bool:
	var a := World.new()
	a.start(header(5))
	var b := World.new()
	b.start(header(5, GIONG))
	t.eq(a.state_hash(), b.state_hash(), "ghi khóa thanh_giong tường minh không đổi băm (mặc định chương 5 đã là Gióng)")
	var c := World.new()
	c.start(header(5, {"nhan_vat": "lac_long_quan"}))
	t.check(a.state_hash() != c.state_hash(), "Long Quân có băm khác")
	# lon_bong của Long Quân / Âu Cơ (không bao giờ đổi trong lõi) không vào băm.
	for extra: Dictionary in [{"nhan_vat": "lac_long_quan"}, AU_CO]:
		var w := World.new()
		w.start(header(5, extra))
		var h0 := w.state_hash()
		w.state.lon_bong = 7
		t.eq(w.state_hash(), h0, "%s: lon_bong không vào băm" % w.state.nhan_vat)
	var h1 := a.state_hash()
	a.state.lon_bong = 2
	t.check(a.state_hash() != h1, "Gióng: lon_bong vào băm")
	return true


func test_nap_dau_phong_giong_cung_bam(t: Object) -> bool:
	var w := World.new()
	w.start(header(9, {"nhan_vat": "thanh_giong", "go_loi": {"bat_tu": true}}))
	var snap := w.room_snapshot
	t.eq(str(snap.get("nhan_vat", "")), RunState.THANH_GIONG, "bản lưu đầu phòng ghi Gióng")
	var a := World.new()
	a.restore(snap)
	var b := World.new()
	b.restore(str_to_var(var_to_str(snap)))
	t.check(a.player.is_thanh_giong(), "nạp lại vẫn là Gióng")
	t.eq(a.player.hp_max, int(tbl("mau_toi_da", 80.0)), "máu tối đa Gióng sau khi nạp")
	for i in 900:
		var mv := Vector2.RIGHT.rotated(float(i / 40) * 2.1) if i % 120 < 50 else Vector2.ZERO
		var f := InputFrame.new(mv, i == 400)
		for x: World in [a, b]:
			if x.is_awaiting():
				x.apply_decision(RunDecision.new(x.step_index, x.awaiting_kind, 0))
			x.step(f)
	t.eq(a.state_hash(), b.state_hash(), "nạp từ var_to_str → cùng băm sau 900 bước")
	return true


# ---------------------------------------------------------------- chỉ số + Ngựa Sắt (= Hóa Rồng)

func test_chi_so_giong_tu_du_lieu(t: Object) -> bool:
	var w := sandbox(1, GIONG)
	var s := w.player.stats
	t.eq(w.player.hp_max, 80, "máu 80 (docs/11 §2 #4)")
	t.eq(w.player.hp_max, int(tbl("mau_toi_da", -1.0)), "máu từ dữ liệu")
	t.near(float(s["move_speed"]), tbl("toc_chay", 84.0), 0.001, "tốc chạy 84")
	t.near(float(s["move_speed"]), 84.0, 0.001, "tốc chạy 84 (số chốt)")
	t.near(float(s["hb_bullet"]), 4.0, 0.001, "hitbox 4")
	t.near(float(s["near_pad"]), 6.0, 0.001, "đệm Né! 6")
	t.near(w.char_p("long_khi/moi_ne", -1.0), w.rules.p("long_khi/moi_ne", -2.0), 0.001, "khóa không có trong bảng → Long Quân")
	t.check(not w.player.is_au_co(), "is_au_co() false")
	t.eq(LongKhi.kieu(w.player), LongKhi.KIEU_RONG, "LongKhi.kieu = rong (lõi rồng)")
	t.check(not s.has("ult_kind") and not s.has("lk_per_elite"), "không có khóa tiên")
	return true


func test_ngua_sat_cung_so_hoa_rong(t: Object) -> bool:
	var g := sandbox(1, GIONG)
	var lq := sandbox(1)
	for k: String in lq.player.stats.keys():
		if k in ["move_speed", "hb_bullet", "near_pad"]:
			continue
		t.eq(var_to_str(g.player.stats.get(k)), var_to_str(lq.player.stats[k]), "stats.%s giống Long Quân" % k)
	t.eq(g.player.stats.size(), lq.player.stats.size(), "cùng bộ khóa stats")
	return true


func test_ngua_sat_kich_hoat_nhu_hoa_rong(t: Object) -> bool:
	var g := sandbox(1, GIONG)
	var lq := sandbox(1)
	var evs: Array = []
	for w: World in [g, lq]:
		dummy(w, w.player.pos + Vector2(0, -60), 100000.0)
		w.player.long_khi = 100.0
		var ev := w.step(InputFrame.new(Vector2.ZERO, true))
		evs.append(first_of(ev, Events.DRAGON_STARTED))
		t.eq(w.player.state, Player.State.DRAGON, "%s: vào trạng thái tuyệt chiêu" % w.state.nhan_vat)
		t.check(w.player.dragon_chain != null, "%s: có thân (chuỗi đốt)" % w.state.nhan_vat)
	t.check(not (evs[0] as Dictionary).is_empty(), "Ngựa Sắt phát DRAGON_STARTED")
	t.eq(str((evs[0] as Dictionary).get("kieu", "")), str((evs[1] as Dictionary).get("kieu", "")), "cùng kieu sự kiện Hóa Rồng")
	t.eq(g.player.dragon_steps, lq.player.dragon_steps, "cùng thời gian")
	for i in 240:
		for w: World in [g, lq]:
			w.step(InputFrame.new(Vector2.LEFT if i < 60 else Vector2.ZERO))
	t.eq(g.player.state, lq.player.state, "kết thúc như nhau")
	t.eq(g.player.pos, lq.player.pos, "đáp cùng chỗ (cùng cơ chế)")
	t.eq(int(g.enemies[0].hp), int(lq.enemies[0].hp), "cùng sát thương lên quái")
	return true


# ---------------------------------------------------------------- Lớn Bổng

func test_lon_bong_cong_2_moi_phong_chien_dau_tran_30(t: Object) -> bool:
	var w := sandbox(1, GIONG)
	var p := w.player
	p.hp = 50
	t.eq(p.lon_bong(w, "chien_dau"), 2, "phòng chiến đấu +2")
	t.eq(p.hp_max, 82, "máu tối đa 82")
	t.eq(p.hp, 52, "hồi 2")
	t.eq(p.lon_bong(w, "tinh_anh"), 2, "phòng Tinh Anh +2")
	for kind: String in ["mieu", "cho", "phu", "trum", "huong_dan", ""]:
		t.eq(p.lon_bong(w, kind), 0, "phòng %s không lớn" % kind)
	t.eq(p.hp_max, 84, "Miếu / Chợ / trùm không đổi")
	t.eq(p.hp, 54, "Miếu / Chợ / trùm không hồi")
	for i in 20:
		p.lon_bong(w, "chien_dau")
	t.eq(w.state.lon_bong, int(tbl("lon_bong/tran", 30.0)), "trần +30")
	t.eq(p.hp_max, 110, "110 máu tối đa (trần)")
	var hp0 := p.hp
	t.eq(p.lon_bong(w, "chien_dau"), 0, "chạm trần: không thêm máu tối đa")
	t.eq(p.hp, mini(p.hp_max, hp0 + 2), "chạm trần: vẫn hồi 2")
	var lq := sandbox(1, {"nhan_vat": "lac_long_quan"})
	t.eq(lq.player.lon_bong(lq, "chien_dau"), 0, "Long Quân không có Lớn Bổng")
	t.eq(lq.player.hp_max, 100, "Long Quân giữ 100")
	return true


func test_lon_bong_theo_su_kien_sach_phong(t: Object) -> bool:
	var w := sandbox(1, GIONG)
	w.player.hp = 40
	w.push_event(Events.ROOM_CLEARED, {"room": 3, "room_type": "chien_dau"})
	t.eq(w.player.hp_max, 82, "room_cleared chiến đấu → +2")
	t.eq(w.player.hp, 42, "room_cleared chiến đấu → hồi 2")
	var ev := w.take_events()
	t.eq(count_type(ev, Events.PLAYER_HEALED), 1, "báo hồi máu (HUD)")
	w.push_event(Events.ROOM_CLEARED, {"room": 5, "room_type": "mieu"})
	t.eq(w.player.hp_max, 82, "Miếu không lớn")
	# Nhịp chương: 8 phòng chiến đấu trước phòng 10 → 96 (docs/11 §2 #4).
	var order: Array = w.rules.chapter(5).get("thu_tu_phong", [])
	var g := sandbox(2, GIONG)
	for r in 9:
		g.push_event(Events.ROOM_CLEARED, {"room": r + 1, "room_type": str(order[r])})
	t.eq(g.player.hp_max, 96, "96 máu ở phòng 10")
	for r in range(9, 19):
		g.push_event(Events.ROOM_CLEARED, {"room": r + 1, "room_type": str(order[r])})
	t.eq(g.player.hp_max, 110, "110 máu ở phòng 20")
	return true


func test_lon_bong_qua_luot_that_va_tat_dinh(t: Object) -> bool:
	var x := World.new()
	x.start(header(21, {"nhan_vat": "thanh_giong", "go_loi": {"bat_tu": true}}))
	var cleared := 0
	for i in 6000:
		if x.is_over() or x.state.room_index >= 4:
			break
		if x.is_awaiting():
			x.apply_decision(RunDecision.new(x.step_index, x.awaiting_kind, 0))
			continue
		var mv := Vector2.UP.rotated(float(i / 45) * 1.7) if i % 90 < 40 else Vector2.ZERO
		var ev := x.step(InputFrame.new(mv, i % 300 == 60))
		for e in ev:
			if e["type"] == Events.ROOM_CLEARED and RoomRunner.COMBAT_TYPES.has(str(e.get("room_type", ""))):
				cleared += 1
	t.check(cleared >= 1, "lượt thật có phòng sạch (%d)" % cleared)
	t.eq(x.state.lon_bong, 2 * cleared, "Lớn Bổng = 2 × phòng sạch")
	t.eq(x.player.hp_max, 80 + 2 * cleared, "máu tối đa lớn theo phòng")
	var a := run_hash(21, {"nhan_vat": "thanh_giong", "go_loi": {"bat_tu": true, "long_khi": 100}}, 1500)
	var b := run_hash(21, {"nhan_vat": "thanh_giong", "go_loi": {"bat_tu": true, "long_khi": 100}}, 1500)
	t.eq(a, b, "cùng tiêu đề + cùng đầu vào → cùng băm")
	return true


# ---------------------------------------------------------------- hình + view (đọc lõi, không đổi trạng thái)

func test_to_hinh_giong_cung_xuong_long_quan(t: Object) -> bool:
	var fr: Dictionary = RulesData.read_json("res://assets/khung_hinh.json")
	var tg: Dictionary = fr.get(WorldView.KEY_THANH_GIONG, {})
	var lq: Dictionary = fr.get("nhan_vat/long_quan.png", {})
	t.check(not tg.is_empty(), "khung_hinh.json có thanh_giong.png")
	t.eq(tg.get("khung"), lq.get("khung"), "cùng cỡ khung")
	t.eq(tg.get("chan"), lq.get("chan"), "cùng gốc chân")
	t.eq(tg.get("tam_hitbox"), lq.get("tam_hitbox"), "cùng tâm hitbox")
	var anims: Dictionary = tg.get("hoat_canh", {})
	for k: String in (lq.get("hoat_canh", {}) as Dictionary).keys():
		t.eq(anims.get(k), (lq["hoat_canh"] as Dictionary)[k], "cùng hoạt cảnh %s" % k)
	t.check(anims.has("tan_muc"), "có khung tan thành mực")
	t.eq((tg.get("neo_tay", []) as Array).size(), 24, "24 neo tay")
	var img: Image = (load("res://assets/nhan_vat/thanh_giong.png") as Texture2D).get_image()
	t.eq(img.get_width(), int(tg["cot"]) * int((tg["khung"] as Array)[0]), "bề rộng tờ khớp cot")
	var ng: Dictionary = fr.get(ChainView.HORSE_SHEET, {})
	var manh: Dictionary = ng.get("manh", {})
	for nm: String in ["phi0", "phi1", "phi2", "phi3", "lua0", "lua1", "vet_lua0", "vet_lua1"]:
		t.check(manh.has(nm), "ngựa sắt có mảnh %s" % nm)
	t.check(ResourceLoader.exists("res://assets/" + ChainView.HORSE_SHEET), "có tờ ngua_sat.png")
	t.check((fr.get(WorldView.KEY_TRE, {}) as Dictionary).get("hoat_canh", {}).has("sang"), "bụi tre có khung sang")
	return true


func test_view_chon_to_giong_va_tan_muc(t: Object) -> bool:
	var v := WorldView.new()
	v.frames = RulesData.read_json("res://assets/khung_hinh.json")
	var w := sandbox(1, GIONG)
	t.eq(v.player_sheet_key(w.player), WorldView.KEY_THANH_GIONG, "Gióng → tờ thanh_giong.png")
	t.eq(v.player_sheet_key(sandbox(1, AU_CO).player), WorldView.KEY_AU_CO, "Âu Cơ giữ tờ au_co.png")
	t.eq(v.player_sheet_key(sandbox(1, {"nhan_vat": "lac_long_quan"}).player), WorldView.KEY_PLAYER, "Long Quân giữ tờ long_quan.png")
	t.near(WorldView.muc_tan_level(0.0), 0.0, 1e-6, "mới thua: chưa tan")
	t.near(WorldView.muc_tan_level(WorldView.MUC_TAN_S * 0.5), 0.5, 1e-6, "nửa chừng")
	t.near(WorldView.muc_tan_level(99.0), 1.0, 1e-6, "tan hẳn")
	var m := v.muc_tan_material(0.25)
	t.check(m != null and m.shader != null, "có shader muc_tan")
	t.near(float(m.get_shader_parameter("tan")), 0.25, 1e-6, "đặt mức tan")
	v.free()
	return true


func test_props_chapter_doc_vat_the(t: Object) -> bool:
	t.eq(WorldView.props_chapter(4), 3, "chương 4 → vỏ chương 3 (như 1.1)")
	for ch: int in [1, 2, 3]:
		t.eq(WorldView.props_chapter(ch), ch, "chương %d giữ nguyên" % ch)
	var r := RulesData.new()
	r.props = {"theo_chuong": {"5": {"vo_chuong": 1}, "4": {"he_so_st": 1.5}}}
	t.eq(WorldView.props_chapter(5, r), 1, "vat_the.json › theo_chuong.5.vo_chuong = 1")
	t.eq(WorldView.props_chapter(4, r), 3, "thiếu vo_chuong → mặc định 4 → 3")
	r.props = {}
	t.eq(WorldView.props_chapter(5, r), 5, "chưa có chương 5 → giữ số (vỏ chương 1)")
	return true


func test_ngua_sat_ve_thay_rong_khong_doi_loi(t: Object) -> bool:
	var fr: Dictionary = RulesData.read_json("res://assets/khung_hinh.json")
	var cv := ChainView.new()
	cv.setup(fr, null)
	var w := sandbox(1, GIONG)
	w.player.long_khi = 100.0
	w.step(InputFrame.new(Vector2.ZERO, true))
	t.eq(w.player.state, Player.State.DRAGON, "đang Ngựa Sắt")
	for i in 20:
		w.step(InputFrame.new(Vector2.LEFT))
	var h := w.state_hash()
	for i in 12:
		cv.update_chains(w, 0.0, 0.016, {})
	t.eq(w.state_hash(), h, "view không đổi lõi")
	t.check(cv.drawn_count() > 0, "có mảnh vẽ")
	t.check(cv.fire_trail_count() >= 1, "vệt lửa thả ở đuôi")
	t.eq(cv._dr_on, false, "không dựng thân rồng")
	var pose := ChainView.horse_pose(Vector2.LEFT)
	t.check(bool(pose[0]) and is_zero_approx(float(pose[1])), "sang trái: lật, không nghiêng")
	t.near(float(ChainView.horse_pose(Vector2(1, 1))[1]), ChainView.HORSE_TILT, 1e-6, "chéo xuống: nghiêng tối đa")
	cv.free()
	return true


func test_bui_tre_va_tre_nga(t: Object) -> bool:
	var w := sandbox(1, GIONG)
	t.check(WorldView.tre_ai(w) == null and not WorldView.tre_nga_on(w), "không trùm → không bụi tre")
	var e := dummy(w, w.player.pos + Vector2(0, -150), 1000.0)
	e.kind = WorldView.TRE_BOSS_ID
	var ai := YeuKhoiBinhAI.new()   # AI trùm bụi tre thật (trường drum_* = 4 bụi tre của c5_tru)
	ai.drum_cells = [Vector2i(3, 20), Vector2i(8, 20), Vector2i(12, 20)]
	ai.drum_until = PackedInt32Array([0, YeuKhoiBinhAI.LIT, 0])
	ai.tre_lit = 1
	e.ai.append(ai)
	t.check(WorldView.tre_ai(w) == ai, "tìm được AI bụi tre theo id trùm")
	t.check(WorldView.giao_long_ai(w) == null, "không vẽ chum / Hình Rồng cho trùm bụi tre")
	t.eq(WorldView.tre_lit_index(ai), 1, "bụi đang sáng")
	t.eq(WorldView.tre_state(w, Vector2i(8, 20)), "sang", "bụi sáng")
	t.eq(WorldView.tre_state(w, Vector2i(3, 20)), "tat", "bụi khác tắt")
	ai.tre_nga_until = w.step_index + 60
	ai.tre_last = 0
	t.check(WorldView.tre_nga_on(w), "đang Tre Ngà")
	t.check(WorldView.tre_nga_left(w) > 0.0, "còn giây Tre Ngà")
	t.eq(WorldView.tre_state(w, Vector2i(3, 20)), "nho", "bụi vừa nhổ")
	return true
