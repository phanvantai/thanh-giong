extends RefCounted
## Test lõi M2 (luồng A): chỗ đáp Hóa Rồng an toàn mọi phòng (phòng thường + phòng trùm, quét mọi sơ đồ), Chợ (02 §1.3), Mặt Trống 28 ô
## (04 §3) + Lò Đúc vào chỉ số đầu lượt, Hành Trang (`start_bonus`), lượt đổi dự trữ, Long Mạch, Trống Hộ Mệnh, Rùa Che, Bốn Phương,
## phòng 0 hướng dẫn (05 §7.1), lọc `cap` / `khuon` khi rút sơ đồ, luồng chương 20 phòng, lưu đầu phòng + tiếp tục (luu_giua_luot,
## chet_tat_app), quảng cáo hồi sinh qua RunController, đứng hình theo `tutorial_hint.pause`, mở dần tính năng (05 §7.2).

const CORE := "res://tests/test_core.gd"


static func header(seed_v: int, extra: Dictionary = {}) -> Dictionary:
	var T: GDScript = load(CORE)
	return T.call("header", seed_v, extra)


static func sandbox(seed_v: int = 1, extra: Dictionary = {}) -> World:
	var T: GDScript = load(CORE)
	return T.call("sandbox", seed_v, extra)


static func dummy(w: World, p: Vector2, hp: float) -> Enemy:
	var T: GDScript = load(CORE)
	return T.call("dummy", w, p, hp)


static func open_rows() -> Array:
	var T: GDScript = load(CORE)
	return T.call("open_rows")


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


## World bắt đầu ở phòng `room` với hồ sơ Mặt Trống `drum` ({id: cấp}) và tùy chọn tiêu đề thêm.
static func world_at(room: int, drum: Dictionary = {}, extra: Dictionary = {}, seed_v: int = 7, dbg_extra: Dictionary = {}) -> World:
	var h := header(seed_v, extra)
	var hs: Dictionary = (h["ho_so"] as Dictionary).duplicate(true)
	hs["mat_trong"] = drum
	h["ho_so"] = hs
	var dbg := {"phong_dau": room}
	dbg.merge(dbg_extra, true)
	h["go_loi"] = dbg
	var w := World.new()
	w.strict = true
	w.start(h)
	return w


## Chạy tới khi World chờ quyết định `kind` (hoặc hết `max_steps`), người chơi đứng yên.
static func run_until_awaiting(w: World, kind: String, max_steps: int = 4000, move: Vector2 = Vector2.ZERO) -> bool:
	for i in max_steps:
		if w.is_awaiting():
			return w.awaiting_kind == kind
		if w.is_over():
			return false
		w.step(InputFrame.new(move))
	return w.is_awaiting() and w.awaiting_kind == kind


# =====================================================================================================
# Chỗ đáp sau Hóa Rồng (tồn M1 lượt 4)
# =====================================================================================================

## Phòng thường: hết rồng ngay cạnh Cua Đá ở góc → dời ra ô cách mọi quái ≥ 40 px, không góc kẹt; bất tử 1,0 + 0,5 s.
func test_dap_phong_thuong_xa_quai_khong_goc(t: Object) -> bool:
	var w := sandbox()
	var p := w.player
	var corner := Grid.cell_center(Vector2i(1, 23))   # góc dưới trái: tường trái + tường dưới
	var crab := dummy(w, Grid.cell_center(Vector2i(2, 22)), 1000.0)
	t.near(float(p.stats["dragon_land_clear_enemy"]), 40.0, 0.001, "dap_cach_quai = 40 px")
	t.eq(int(p.stats["dragon_land_invuln_steps"]), 30, "bat_tu_sau_dap = 0,5 s")
	p.pos = corner
	t.check(LongKhi.land_player(w, p), "sát quái ở góc → dời")
	t.check(p.pos.distance_to(crab.pos) - crab.radius >= 40.0, "cách quái ≥ 40 px (%.0f)" % (p.pos.distance_to(crab.pos) - crab.radius))
	t.check(not LongKhi.cornered(w.grid, Grid.cell_of(p.pos), 16), "không góc kẹt")
	t.check(not w.grid.circle_blocked(p.pos, 5.0), "đứng được")
	# Đã an toàn thì giữ nguyên.
	var keep := p.pos
	t.check(not LongKhi.land_player(w, p), "chỗ an toàn → không dời")
	t.eq(p.pos, keep, "giữ chỗ")
	# Qua Hóa Rồng thật: bất tử sau đáp = 1,0 + 0,5 s.
	p.pos = Grid.cell_center(Vector2i(8, 12))
	p.long_khi = 100.0
	w.step(InputFrame.new(Vector2.ZERO, true))
	var ended := {}
	for i in 400:
		var ev := w.step(InputFrame.new(Vector2.ZERO))
		if count_type(ev, Events.DRAGON_ENDED) > 0:
			ended = first_of(ev, Events.DRAGON_ENDED)
			break
	t.check(not ended.is_empty(), "rồng hết")
	t.eq(p.invuln_steps, 90, "bất tử 1,5 s sau khi đáp")
	t.check(p.pos.distance_to(crab.pos) - crab.radius >= 40.0 or not crab.alive, "đáp xa quái")
	return true


## Vùng đòn sắp tới: vòng đỏ đang chạy và đường bay đạn địch không được chọn làm chỗ đáp.
func test_dap_tranh_bao_truoc_va_dan(t: Object) -> bool:
	var w := sandbox()
	var p := w.player
	var head := Grid.cell_center(Vector2i(8, 12))
	dummy(w, Grid.cell_center(Vector2i(14, 2)), 1000.0)   # một quái xa (có mối nguy → luật góc bật)
	w.add_telegraph(Telegraph.ring(head, 40.0, 1.0, 0, 20.0))
	p.pos = head
	t.check(LongKhi.land_player(w, p), "giữa vòng đỏ → dời")
	t.check(p.pos.distance_to(head) > 40.0 + 4.0, "ra ngoài vòng đỏ (%.0f)" % p.pos.distance_to(head))
	# Đạn đang bay tới.
	w.telegraphs.clear()
	var target := Grid.cell_center(Vector2i(8, 18))
	w.spawn_enemy_bullet(target + Vector2(0, -30), Vector2(0, 90), 4.0, 8.0)
	p.pos = target
	t.check(LongKhi.land_player(w, p), "trên đường bay đạn → dời")
	t.check(absf(p.pos.x - target.x) > 4.0 + 4.0 + 6.0 - 0.01 or p.pos.y < target.y - 60.0, "ra khỏi đường đạn")
	# Telegraph.contains đủ 4 kiểu.
	t.check(Telegraph.line(Vector2.ZERO, Vector2.RIGHT, 100, 12, 1, 0).contains(Vector2(50, 5)), "vạch chứa điểm trong")
	t.check(not Telegraph.line(Vector2.ZERO, Vector2.RIGHT, 100, 12, 1, 0).contains(Vector2(50, 12)), "vạch không chứa điểm ngoài")
	t.check(Telegraph.fan(Vector2.ZERO, Vector2.RIGHT, PI / 4, 64, 1, 0).contains(Vector2(40, 30)), "quạt chứa")
	t.check(not Telegraph.fan(Vector2.ZERO, Vector2.RIGHT, PI / 4, 64, 1, 0).contains(Vector2(-10, 0)), "quạt không chứa sau lưng")
	t.check(Telegraph.band(Vector2(50, 50), Vector2.RIGHT, 100, 20, 1, 0).contains(Vector2(90, 55)), "dải chứa")
	return true


## Quét mọi sơ đồ chiến đấu c1_*: quái ngẫu nhiên ở điểm hiện, đầu rồng hết ở mọi ô (cả nước sâu) → chỗ đáp luôn bậc 0 khi sơ đồ còn ô bậc 0.
func test_dap_quet_moi_so_do(t: Object) -> bool:
	var rules := RulesData.get_default()
	var maps: Array = rules.chapter(1).get("so_do_chien_dau", [])
	var bad := 0
	var total := 0
	for m: Variant in maps:
		var w := sandbox(3)
		w.grid = Grid.from_rows(rules.room(str(m)).get("luoi", []))
		w.nav.invalidate()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(m))
		var pts: Array[Vector2i] = w.grid.spawn_ground.duplicate()
		for i in mini(5, pts.size()):
			dummy(w, Grid.cell_center(pts[rng.randi_range(0, pts.size() - 1)]), 1000.0)
		var p := w.player
		var ctx := LongKhi.landing_context(w, p)
		var any0 := false
		for cy in Grid.H:
			for cx in Grid.W:
				var c := Vector2i(cx, cy)
				if not w.grid.blocks_walk(c) and w.grid.tile(c) != Grid.DOOR and LongKhi.landing_tier(ctx, Grid.cell_center(c), c) == 0:
					any0 = true
		for k in 40:
			var c2 := Vector2i(rng.randi_range(1, Grid.W - 2), rng.randi_range(1, Grid.H - 2))
			p.pos = Grid.cell_center(c2)
			LongKhi.land_player(w, p)
			total += 1
			var tier := LongKhi.landing_tier(LongKhi.landing_context(w, p), p.pos, Grid.cell_of(p.pos))
			if any0 and tier != 0:
				bad += 1
				t.check(false, "%s: đầu rồng (%d, %d) → chỗ đáp bậc %d" % [str(m), c2.x, c2.y, tier])
			t.check(not w.grid.circle_blocked(p.pos, 5.0), "%s: chỗ đáp đứng được" % str(m))
	t.eq(bad, 0, "mọi chỗ đáp bậc 0 (%d lần thử)" % total)
	return true


## Phòng trùm thật (Thuồng Luồng, c1_phu): hết rồng ở nhiều thời điểm / vị trí → chỗ đáp cách hồ + mảnh trùm ≥ 48, đầu trùm ≥ 96, không góc kẹt
## (khi còn ô như vậy); người chơi không mất máu trong 1,5 s bất tử sau đáp. In thống kê khoảng cách nhỏ nhất tới đầu trong 1,5 s đầu.
func test_dap_phong_trum_thuong_luong(t: Object) -> bool:
	var min_head_seen := INF
	var landings := 0
	var head_close := 0
	var near_head := 80.0   # luật B `cach_diem_dap`
	for seed_v: int in [3, 11, 29]:
		var w := world_at(10, {}, {}, seed_v)
		w.take_events()
		var boss := w.get_boss()
		t.check(boss != null, "có Thuồng Luồng")
		if boss == null:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_v
		for k in 6:
			# Cho trùm chạy một lúc (đòn, bơi), rồi Hóa Rồng và để rồng hết ở một ô ngẫu nhiên trong/quanh hồ.
			for i in rng.randi_range(60, 200):
				w.step(idle())
				if w.is_awaiting() or w.is_over():
					break
			if w.is_awaiting() or w.is_over() or not boss.alive:
				break
			var p := w.player
			p.hp = p.hp_max
			p.long_khi = 100.0
			w.step(InputFrame.new(Vector2.ZERO, true))
			var goal := Grid.cell_center(Vector2i(rng.randi_range(2, 13), rng.randi_range(6, 20)))
			for i in 400:
				if p.state == Player.State.DRAGON:
					p.pos = goal   # giữ đầu rồng ở chỗ ngẫu nhiên tới lúc hết
				var ev := w.step(idle())
				if count_type(ev, Events.DRAGON_ENDED) > 0:
					break
			if p.state == Player.State.DRAGON:
				continue
			landings += 1
			var head := boss.chain.pos[boss.chain.main_index] if boss.chain != null else boss.pos
			var ctx := LongKhi.landing_context(w, p)
			t.check(ctx.has_hazards(), "phòng trùm có vật nguy")
			t.check(ctx.hazard_clearance(p.pos) >= 48.0, "seed %d lần %d: cách hồ + mảnh trùm ≥ 48 px (%.0f)" % [seed_v, k,
				ctx.hazard_clearance(p.pos)])
			t.check(p.pos.distance_to(head) >= 96.0, "seed %d lần %d: cách đầu trùm ≥ 96 px (%.0f)" % [seed_v, k, p.pos.distance_to(head)])
			# Kiểm CHỖ ĐÁP chứ không kiểm bất tử: bất tử sau đáp (1,0 + 0,5 s = 90 bước) đúng bằng cửa sổ 1,5 s nên `hp` không đổi là luôn đạt.
			# Bỏ bất tử rồi đếm mọi đòn trúng (`player_hit`) / bị chặn (`player_dodged`) trong 1,5 s — đứng yên ở chỗ đáp không được dính đòn nào.
			p.invuln_steps = 0
			var hp0 := p.hp
			var mh := INF
			var hits := 0
			for i in 90:
				var evs := w.step(idle())
				hits += count_type(evs, Events.PLAYER_HIT) + count_type(evs, Events.PLAYER_DODGED)
				var hh := boss.chain.pos[boss.chain.main_index] if boss.chain != null else boss.pos
				mh = minf(mh, p.pos.distance_to(hh))
				p.invuln_steps = 0
				if w.is_awaiting() or w.is_over():
					break
			min_head_seen = minf(min_head_seen, mh)
			if mh < near_head:
				head_close += 1
			t.eq(hits, 0, "seed %d lần %d: không đòn nào trúng chỗ đáp trong 1,5 s (bỏ bất tử; máu %d → %d)" % [seed_v, k, hp0, p.hp])
			p.hp = p.hp_max
	t.check(landings >= 6, "đủ lần đáp (%d)" % landings)
	print("  [chỗ đáp Thuồng Luồng] %d lần đáp; khoảng cách nhỏ nhất tới đầu trùm trong 1,5 s đầu: %.0f px" % [landings, min_head_seen])
	# Tồn M1 (người chơi 1, Pixel 3 lượt 4): "≥ 96 px tới đầu trùm trong 1,5 s đầu". Lõi chọn chỗ đáp ≥ 96 px lúc đáp (kiểm ở trên); đầu trùm
	# bơi tới gần trong 1,5 s là AI Thuồng Luồng (luồng B: `tranh_diem_dap` — đầu không tiến < `cach_diem_dap` 80 px quanh `land_pos`, giao-viec
	# A → B). CHỜ B: chưa đạt thì cảnh báo rõ (không im lặng), B làm xong thì đổi thành t.check.
	if head_close > 0:
		push_warning("CHỜ B (tồn M1): đầu Thuồng Luồng tới < %.0f px quanh chỗ đáp trong 1,5 s đầu ở %d/%d lần đáp (gần nhất %.0f px)" % [
			near_head, head_close, landings, min_head_seen])
		print("  [CHỜ B] đầu trùm < %.0f px quanh chỗ đáp trong 1,5 s: %d/%d lần (gần nhất %.0f px)" % [near_head, head_close, landings,
			min_head_seen])
	return true


## Phòng trùm chương (Ngư Tinh, c1_tru): chỗ đáp cách biển + mảnh trùm ≥ 48 px, đầu ≥ 96 px khi có ô như vậy.
func test_dap_phong_trum_ngu_tinh(t: Object) -> bool:
	var w := world_at(20, {}, {}, 5)
	w.take_events()
	var boss := w.get_boss()
	if boss == null:
		t.check(w.room.placeholder, "chưa có dữ liệu Ngư Tinh → phòng tạm")
		return true
	for i in 120:
		w.step(idle())
	var p := w.player
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var n := 0
	for k in 20:
		p.pos = Grid.cell_center(Vector2i(rng.randi_range(1, 14), rng.randi_range(2, 23)))
		LongKhi.land_player(w, p)
		var ctx := LongKhi.landing_context(w, p)
		var tier := LongKhi.landing_tier(ctx, p.pos, Grid.cell_of(p.pos))
		t.check(tier <= 1, "Ngư Tinh: chỗ đáp không trong vùng nguy (bậc %d tại %s)" % [tier, str(p.pos)])
		n += 1
	t.eq(n, 20, "20 lần đáp")
	return true


# =====================================================================================================
# Chợ phiên (02 §1.3)
# =====================================================================================================

func test_cho_mua_ban(t: Object) -> bool:
	var w := world_at(11)
	t.eq(w.room.room_type, "cho", "phòng 11 là Chợ")
	t.check(w.grid.door_open, "Chợ: cửa mở sẵn")
	t.eq(w.alive_enemy_count(true), 0, "không quái")
	t.check(w.room.market_pos.is_finite(), "có thúng C")
	w.state.shells_milli = 400 * 1000
	w.state.shells = 400
	w.player.hp = 50
	w.player.pos = w.room.market_pos + Vector2(0, 30)
	var ev := w.step(idle())
	t.check(w.is_awaiting() and w.awaiting_kind == RunDecision.MARKET, "đứng gần thúng → mở Chợ")
	var opts: PackedStringArray = w.awaiting_options
	t.eq(opts, PackedStringArray(["ky_nang_quy", "hoi_mau", "doi_the", "leave"]), "món bày (không Chợ Lớn)")
	var dn := first_of(ev, Events.DECISION_NEEDED)
	t.eq((dn.get("items", []) as Array).size(), 3, "sự kiện có items")
	t.eq(Market.price(w, "ky_nang_quy"), 144, "giá kỹ năng Quý 60 × hệ số chương 2,4 = 144")
	t.eq(Market.price(w, "hoi_mau"), 96, "giá hồi máu 40 × 2,4 = 96")
	t.eq(Market.price(w, "doi_the"), 72, "giá đổi thẻ 30 × 2,4 = 72")
	# Hồi máu.
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.MARKET, "hoi_mau")), "mua hồi máu")
	t.eq(w.state.shells, 304, "trừ 96 vỏ sò")
	t.eq(w.player.hp, 74, "hồi 30% máu tối đa (50 + 24)")
	t.check(w.is_awaiting() and w.awaiting_kind == RunDecision.MARKET, "vẫn ở Chợ")
	t.check(not (w.awaiting_options as PackedStringArray).has("hoi_mau"), "món đã mua không bày lại")
	t.check(not w.apply_decision(RunDecision.new(w.step_index, RunDecision.MARKET, "hoi_mau")), "không mua lần 2")
	w.strict = true
	# Đổi thẻ.
	var free0 := w.state.rerolls_free
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.MARKET, "doi_the")), "mua đổi thẻ")
	t.eq(w.state.rerolls_free, free0 + 1, "+1 lượt đổi miễn phí")
	t.eq(w.state.shells, 232, "trừ 72")
	# Kỹ năng Quý → chờ thẻ 2 thẻ Quý → quay lại Chợ.
	var before := w.skills.stacks.size()
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.MARKET, "ky_nang_quy")), "mua kỹ năng Quý")
	t.check(w.is_awaiting() and w.awaiting_kind == RunDecision.CARD, "chờ chọn thẻ")
	var offer: PackedStringArray = w.awaiting_options
	t.eq(offer.size(), 2, "2 thẻ")
	for id in offer:
		t.eq(Skills.tier_of(w.rules, id), Skills.QUY, "thẻ bậc Quý: %s" % id)
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.CARD, 1)), "chọn thẻ 2")
	t.eq(w.skills.stacks.size(), before + 1, "có kỹ năng mới")
	t.check(w.is_awaiting() and w.awaiting_kind == RunDecision.MARKET, "quay lại Chợ")
	t.eq(w.awaiting_options, PackedStringArray(["leave"]), "hết món, chỉ còn Đi tiếp")
	t.eq(w.state.shells_spent, 312, "đã tiêu 96 + 72 + 144 = 312")
	t.eq(w.state.market_bought, ["hoi_mau", "doi_the", "ky_nang_quy"], "ghi món đã mua")
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.MARKET, "leave")), "rời Chợ")
	t.check(not w.is_awaiting(), "trận chạy tiếp")
	t.check(w.room.market_done, "Chợ đóng")
	# Đi vào cửa → phòng 12.
	w.player.pos = Grid.cell_center(w.grid.door_cells[1])
	w.step(idle())
	t.eq(w.state.room_index, 12, "sang phòng 12")
	return true


func test_cho_thieu_tien_cua_va_gia_he_so(t: Object) -> bool:
	var w := world_at(11)
	w.state.shells_milli = 80 * 1000
	w.state.shells = 80
	# Chạm cửa khi chưa ghé → mở Chợ.
	w.player.pos = Grid.cell_center(w.grid.door_cells[1])
	w.step(idle())
	t.check(w.is_awaiting() and w.awaiting_kind == RunDecision.MARKET, "chạm cửa chưa ghé → mở Chợ")
	w.strict = false
	t.check(not w.apply_decision(RunDecision.new(w.step_index, RunDecision.MARKET, "ky_nang_quy")), "thiếu tiền → từ chối")
	t.eq(w.state.shells, 80, "không trừ")
	w.strict = true
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.MARKET, "doi_the")), "đủ tiền món 72 (30 × 2,4)")
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.MARKET, "leave")), "rời")
	w.step(idle())
	t.eq(w.state.room_index, 12, "đang ở cửa → sang phòng (Chợ đã ghé)")
	# Ác Mộng × Bạn Chài cấp 2 × hệ số chương 5: 60 × 2,4 × 1,25 × 0,7 = 126 (29/10 story 006 AC5: Ác Mộng vỏ sò ×1,5 → ×1,25; giá Chợ nhân cùng hệ số).
	var w2 := world_at(11, {"mt_cho_re": 2}, {"do_kho": "ac_mong"})
	t.eq(Market.price(w2, "ky_nang_quy"), 126, "giá = gốc × chương 2,4 × Ác Mộng 1,25 × (1 − 30%)")
	# Chợ Lớn: món thứ 4 Thần khí 120.
	var w3 := world_at(11, {"mt_cho_them": 1})
	w3.state.shells_milli = 500 * 1000
	w3.state.shells = 500
	w3.player.pos = w3.room.market_pos + Vector2(0, 30)
	w3.step(idle())
	var o3: PackedStringArray = w3.awaiting_options
	t.check(o3.has("than_khi"), "Chợ Lớn có món Thần khí")
	t.eq(Market.price(w3, "than_khi"), 288, "giá Thần khí 120 × hệ số chương 2,4 = 288")
	var relic := w3.room.market_relic
	t.check(relic != "", "đã rút Thần khí của Chợ")
	t.check(w3.apply_decision(RunDecision.new(w3.step_index, RunDecision.MARKET, "than_khi")), "mua Thần khí")
	t.check(w3.has_relic(relic), "nhận Thần khí")
	return true


# =====================================================================================================
# Mặt Trống 28 ô + Lò Đúc (04 §3, §4)
# =====================================================================================================

func test_mat_trong_chi_so(t: Object) -> bool:
	var base := world_at(1)
	var drum := {"mt_mau": 3, "mt_cong": 2, "mt_toc_danh": 1, "mt_toc_chay": 3, "mt_giap": 2, "mt_nhat_so": 1, "mt_chi_mang": 3,
		"mt_doi_the": 2, "mt_long_khi_dau": 2, "mt_ne_sat": 2, "mt_rong_lau": 1, "mt_mau_lon": 1, "mt_cong_lon": 1, "mt_sat_trum": 2,
		"mt_ngu_hanh": 1, "mt_the_than": 1}
	var w := world_at(1, drum)
	var s := w.player.stats
	var b := base.player.stats
	t.eq(w.player.hp_max, roundi((80.0 + 20.0) * 1.15), "máu tối đa (80 + 20) × 1,15 (Thân Rồng cấp 3 = +20, 28/10 lượt 2)")
	t.eq(w.player.hp, w.player.hp_max, "đầy máu")
	t.near(float(s["atk_pct"]) - float(b["atk_pct"]), 0.04 + 0.10, 0.0001, "Σ%công +4% +10% (Mũi Đồng 2%/cấp, 28/10 lượt 2)")
	t.near(float(s["attack_speed"]) / float(b["attack_speed"]), 1.02, 0.0001, "tốc đánh ×1,02 (Tay Nhanh 2%/cấp)")
	t.near(float(s["move_speed"]) / float(b["move_speed"]), 1.09, 0.0001, "tốc chạy ×1,09 (Chân Sóng 3%/cấp)")
	t.near(float(s["reduce_pct"]) - float(b["reduce_pct"]), 0.04, 0.0001, "giảm sát thương 4% (Vảy Cứng 2%/cấp)")
	t.near(float(s["shell_pct"]) - float(b["shell_pct"]), 0.06, 0.0001, "vỏ sò +6%")
	t.near(float(s["crit_chance"]) - float(b["crit_chance"]), 0.045, 0.0001, "chí mạng +4,5% (Mắt Rồng 1,5%/cấp)")
	t.eq(w.state.rerolls_free, base.state.rerolls_free + 2, "Gieo Quẻ +2 lượt đổi")
	t.near(w.player.long_khi, 40.0, 0.001, "Rồng Thức cấp 2: Long Khí 40")
	t.near(float(s["near_pad"]), 10.0, 0.001, "Nước Lách cấp 2: đệm Né! 10 px")
	t.near(float(s["lk_per_near"]), 4.0, 0.001, "mỗi Né! +4 Long Khí")
	t.eq(int(s["dragon_steps"]) - int(b["dragon_steps"]), 30, "Rồng Lâu +0,5 s")
	t.near(float(s["boss_dmg_pct"]), 0.16, 0.0001, "Trảm Tinh cấp 2 +16%")
	t.near(float(s["twin_mult"]), 1.25, 0.0001, "Ngũ Hành +25% (luồng C đọc twin_mult)")
	t.near(MetaEffects.than_bonus(w.rules, w.state), 0.04, 0.0001, "Thiên Cơ +4% thẻ Thần")
	t.near(base.player.long_khi, 0.0, 0.001, "không Rồng Thức: Long Khí 0")
	# Trảm Tinh vào M của đòn lên trùm.
	var boss := dummy(w, Vector2(100, 100), 1000.0)
	boss.boss = true
	t.check(w._target_bonus(boss, "dan") >= 0.16 - 0.0001, "M lên trùm có Trảm Tinh (%.2f)" % w._target_bonus(boss, "dan"))
	return true


func test_mat_trong_trong_luot(t: Object) -> bool:
	# Hương Khói, Nghỉ Chân, Săn Yêu, Hơi Biển, Bốn Phương, Trống Hộ Mệnh, Rùa Che, Long Huyết.
	var w := world_at(5, {"mt_phuc_mieu": 2})
	t.eq(w.shrine_heal_amount(), 48, "Miếu hồi 40% + 20% = 60% × 80 = 48")
	var st := world_at(1, {"mt_hoi_trum_phu": 1, "mt_tinh_anh_so": 1, "mt_hoi_phong": 2})
	t.near(MetaEffects.sub_boss_heal_pct(st.rules, st.state, 0.2), 0.5, 0.0001, "trùm phụ hồi 20% + 30%")
	var el := dummy(st, Vector2(100, 100), 10.0)
	el.elite = true
	t.eq(st.shell_base_for(el), (1 + 5) * 2, "Săn Yêu: Tinh Anh rơi gấp đôi")
	t.eq(MetaEffects.room_clear_heal(st.rules, st.state), 3, "Hơi Biển cấp 2: sạch phòng hồi 3 ([2, 3, 4], 28/10 lượt 2)")
	# Bốn Phương: sau trùm phụ 4 thẻ.
	var bp := world_at(10, {"mt_bon_the": 1})
	bp.take_events()
	bp.offer_cards(Skills.QUY)
	t.eq((bp.awaiting_options as PackedStringArray).size(), 4, "Bốn Phương: 4 thẻ sau trùm phụ")
	t.check(bp.apply_decision(RunDecision.new(bp.step_index, RunDecision.CARD, 3)), "chọn thẻ thứ 4")
	# Trống Hộ Mệnh: vào phòng trùm phụ có khiên 2 đòn.
	var sh := world_at(10, {"mt_trong_ho_menh": 1})
	t.eq(sh.player.shield_hits, 2, "khiên 2 đòn ở phòng trùm phụ")
	var hp0 := sh.player.hp
	t.check(not sh.damage_player(10.0, "dan", sh.player.pos), "đòn 1 bị khiên chặn")
	sh.player.invuln_steps = 0
	t.check(not sh.damage_player(10.0, "dan", sh.player.pos), "đòn 2 bị khiên chặn")
	sh.player.invuln_steps = 0
	t.check(sh.damage_player(10.0, "dan", sh.player.pos), "đòn 3 trúng")
	t.check(sh.player.hp < hp0, "mất máu ở đòn 3")
	var nsh := world_at(9, {"mt_trong_ho_menh": 1})
	t.eq(nsh.player.shield_hits, 0, "phòng thường không có khiên")
	# Rùa Che: đòn đầu mỗi phòng giảm 50% / chặn trọn.
	var rc1 := world_at(2, {"mt_rua_che": 1})
	rc1.take_events()
	var h1 := rc1.player.hp
	rc1.damage_player(20.0, "dan", rc1.player.pos)
	t.eq(h1 - rc1.player.hp, 10, "Rùa Che cấp 1: đòn đầu 20 → 10")
	rc1.player.invuln_steps = 0
	var h2 := rc1.player.hp
	rc1.damage_player(20.0, "dan", rc1.player.pos)
	t.eq(h2 - rc1.player.hp, 20, "đòn sau đủ 20")
	var rc2 := world_at(2, {"mt_rua_che": 2})
	t.check(not rc2.damage_player(20.0, "dan", rc2.player.pos), "Rùa Che cấp 2: chặn trọn đòn đầu")
	# Long Huyết: dưới 30% máu +20% công, +10% tốc chạy.
	var lh := world_at(2, {"mt_long_huyet": 1})
	var atk_full := lh.player.attack_value()
	lh.player.hp = 20
	t.check(lh.player.is_low_hp(), "dưới 30% máu")
	t.near(lh.player.attack_value() / atk_full, (1.0 + 0.2) / 1.0, 0.0001, "công +20% khi máu thấp")
	return true


func test_long_mach_va_hoi_sinh(t: Object) -> bool:
	var w := world_at(3, {"mt_long_mach": 1})
	w.take_events()
	w.spawn_enemy_bullet(w.player.pos + Vector2(0, -20), Vector2(0, 60), 3.0, 8.0)
	w.player.hp = 1
	w.damage_player(50.0, "dan", w.player.pos)
	var ev := w.take_events()
	t.check(not w.is_awaiting(), "Long Mạch: không hiện bảng Hồi sinh?")
	t.eq(w.player.hp, 32, "hồi 40% máu (80 × 40% = 32)")
	t.eq(w.player.invuln_steps, 90, "bất tử 1,5 s")
	t.eq(w.enemy_bullets.count, 0, "sóng xóa mọi đạn địch")
	t.eq(str(first_of(ev, Events.PLAYER_REVIVED).get("how", "")), "long_mach", "player_revived how long_mach")
	t.check(w.state.revive_free_used, "đã dùng Long Mạch")
	t.check(bool(w.room_snapshot.get("hoi_sinh_long_mach_da_dung", false)), "bản lưu mang quyền đã dùng")
	# Tắt app ngay sau hồi sinh (04 §8): bản lưu đầu phòng không được mang máu đầu phòng (100) — giữ min(đầu phòng, sau hồi sinh).
	t.eq(int(w.room_snapshot.get("mau", -1)), 32, "bản lưu: máu = 32 (sau Long Mạch), không phải máu đầu phòng")
	var w_lm := World.new()
	w_lm.restore(w.room_snapshot)
	t.eq(w_lm.player.hp, 32, "tắt app sau Long Mạch, mở lại: đầu phòng với 32 máu")
	t.eq(w_lm.state.room_index, 3, "mở lại: đúng phòng 3")
	# Lần 2: bảng Hồi sinh? (quảng cáo / ngọc), 1 lần.
	w.player.invuln_steps = 0
	w.damage_player(500.0, "dan", w.player.pos)
	t.check(w.is_awaiting() and w.awaiting_kind == RunDecision.REVIVE, "lần 2 → bảng Hồi sinh?")
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.REVIVE, "gem")), "hồi sinh bằng ngọc")
	t.eq(w.player.hp, 40, "hồi 50% (80 × 50% = 40)")
	t.eq(int(w.room_snapshot.get("mau", -1)), 32, "bản lưu sau hồi sinh ngọc (40): giữ min(32, 40)")
	w.player.invuln_steps = 0
	w.damage_player(500.0, "dan", w.player.pos)
	t.check(w.is_over() and w.result == "thua", "lần 3 → thua (tối đa 2 lần hồi sinh)")
	return true


func test_hanh_trang_va_doi_the_du_tru(t: Object) -> bool:
	var h := header(9)
	var hs: Dictionary = (h["ho_so"] as Dictionary).duplicate(true)
	hs["mat_trong"] = {"mt_khoi_dau": 2}
	hs["doi_the_du_tru"] = 1
	h["ho_so"] = hs
	var w := World.new()
	w.strict = true
	w.start(h)
	t.check(w.is_awaiting() and w.awaiting_kind == RunDecision.START_BONUS, "đầu lượt chờ Hành Trang")
	t.check(w.is_room_pending(), "chưa dựng phòng")
	t.eq(w.room_serial, 0, "chưa vào phòng nào")
	var offer: PackedStringArray = w.awaiting_options
	t.eq(offer.size(), 3, "3 thẻ")
	for id in offer:
		t.eq(Skills.tier_of(w.rules, id), Skills.QUY, "Hành Trang cấp 2: bậc Quý (%s)" % id)
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.START_BONUS, 2)), "chọn thẻ 3")
	t.check(w.skills.has(offer[2]), "có kỹ năng Hành Trang")
	t.eq(w.state.room_index, 1, "vào phòng 1")
	t.check(not w.is_room_pending(), "đã dựng phòng")
	t.check(int((w.room_snapshot.get("ky_nang", {}) as Dictionary).get(offer[2], 0)) == 1, "bản lưu đầu phòng 1 có kỹ năng Hành Trang")
	t.check(bool(w.room_snapshot.get("hanh_trang_xong", false)), "bản lưu: đã chọn Hành Trang")
	# Tải lại không hỏi lại.
	var w2 := World.new()
	w2.restore(str_to_var(var_to_str(w.room_snapshot)))
	t.check(not w2.is_awaiting(), "tải lại không hỏi Hành Trang lần nữa")
	# Lượt đổi: 1 miễn phí gốc, rồi 1 dự trữ, rồi trả phí.
	t.eq(w.state.rerolls_free, 1, "1 lượt miễn phí")
	t.eq(w.state.rerolls_reserve, 1, "1 lượt dự trữ (rương thứ Năm)")
	w.offer_cards()
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "free")), "đổi lần 1 (miễn phí)")
	t.eq(w.state.rerolls_reserve_used, 0, "chưa đụng dự trữ")
	w.strict = false
	t.check(not w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "ad")), "còn dự trữ → chưa được trả phí")
	w.strict = true
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "free")), "đổi lần 2 (dự trữ)")
	t.eq(w.state.rerolls_reserve_used, 1, "đã dùng 1 dự trữ")
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "ad")), "đổi lần 3 (quảng cáo)")
	return true


func test_vu_khi_cap_va_du_phong(t: Object) -> bool:
	var atk := []
	for lvl in range(1, 6):
		var h := header(4)
		var hs: Dictionary = (h["ho_so"] as Dictionary).duplicate(true)
		hs["vu_khi"] = {"lao_dong": lvl}
		h["ho_so"] = hs
		var w := World.new()
		w.start(h)
		atk.append(w.player.attack_value())
		t.eq(int(w.player.stats["weapon_level"]), lvl, "cấp vũ khí %d vào chỉ số" % lvl)
		if lvl >= 3:
			t.check(int(w.player.stats["bullet_pierce"]) >= 2, "Lao Đồng cấp %d: xuyên 2" % lvl)
	t.near(float(atk[4]) / float(atk[0]), 1.32, 0.0001, "cấp 5 = ×1,32 (02 §6)")
	# Vũ khí chưa có trong data → dùng vũ khí mặc định, không lỗi.
	var w2 := World.new()
	w2.start(header(4, {"vu_khi_chon": "vu_khi_khong_co"}))
	t.check(float(w2.player.stats["bullet_speed"]) > 0.0, "vũ khí lạ → chỉ số vũ khí mặc định")
	# Nỏ Đồng (luồng C thêm vào vu_khi.json): ×0,7 sát thương, ×1,5 tốc đánh.
	if w2.rules.weapons.has("no_dong"):
		var w3 := World.new()
		w3.start(header(4, {"vu_khi_chon": "no_dong", "ho_so": {"mat_trong": {}, "vu_khi": {"lao_dong": 1, "no_dong": 1}, "ky_nang_mo": []}}))
		var nd: Dictionary = w3.rules.weapons["no_dong"]
		t.near(float(w3.player.stats["w_dmg"]), float(nd.get("he_so_st", 0.7)), 0.0001, "Nỏ: hệ số sát thương theo data")
	return true


func test_mo_dan_tinh_nang(t: Object) -> bool:
	var f0 := MetaEffects.features_open({"so_luot": 0, "vu_khi": {"lao_dong": 1}, "vo_so": 0})
	t.check(not bool(f0["mat_trong"]) and not bool(f0["cua_hang"]) and not bool(f0["lo_duc"]), "lượt đầu: chưa mở gì")
	var f1 := MetaEffects.features_open({"so_luot": 1, "vu_khi": {"lao_dong": 1}, "vo_so": 0})
	t.check(bool(f1["mat_trong"]) and bool(f1["thu_tich"]) and not bool(f1["thu_thach"]), "sau lượt 1: Mặt Trống, Thư Tịch")
	var f3 := MetaEffects.features_open({"so_luot": 3, "vu_khi": {"lao_dong": 1}, "vo_so": 650, "chuong_thang": [1]})
	t.check(bool(f3["cua_hang"]) and bool(f3["ruong_ngay"]) and bool(f3["lo_duc"]), "sau lượt 3 + 650 sò: Cửa hàng, Rương, Lò Đúc")
	t.check(bool((f3["ac_mong"] as Dictionary).get(1, false)), "thắng chương 1 → Ác Mộng chương 1")
	return true


# =====================================================================================================
# Luồng chương 20 phòng
# =====================================================================================================

func test_luong_chuong_20_phong(t: Object) -> bool:
	var h := header(20261020)
	h["go_loi"] = {"bat_tu": true}
	var w := World.new()
	w.strict = true
	w.start(h)
	var pilot := DemoPilot.new()
	var types := {}
	var waves := {}
	var elites := 0
	var room19 := 0
	for guard in 200000:
		if w.is_over():
			break
		if w.is_awaiting():
			var d := pilot.poll_decision(w)
			if d == null or not w.apply_decision(d):
				break
			for e in w.take_events():
				_note(e, w, types, waves)
			continue
		for e in w.step(pilot.next_frame(w)):
			_note(e, w, types, waves)
			if e["type"] == Events.ENEMY_SPAWN_STARTED and w.state.room_index == 19 and not bool(e.get("boss", false)):
				# Tinh Anh rút theo ĐƠN VỊ hiện (cả bầy cùng một lần rút) — chỉ đếm con đầu bầy, bỏ quái phụ.
				var en := w.find_enemy(int(e["uid"]))
				if en != null and (en.minion or (en.group != 0 and en.group != en.uid)):
					continue   # quái phụ (do quái khác gọi / không có giá) không bao giờ là Tinh Anh
				room19 += 1
				if bool(e.get("elite", false)):
					elites += 1
	t.eq(w.result, "thang", "DemoPilot bất tử thắng chương 5 (phòng 20)")
	var expect: Array = w.rules.chapter(5).get("thu_tu_phong", [])
	for r in range(1, 21):
		t.eq(str(types.get(r, "")), str(expect[r - 1]), "phòng %d loại %s" % [r, str(expect[r - 1])])
	for r: int in [12, 16, 19]:
		t.eq(int(waves.get(r, 0)), 3, "phòng %d có 3 đợt (story 007)" % r)
	var r19 := Spawner.elite_rate(w.rules, 19, "thuong")
	t.check(room19 > 0 and float(elites) / float(room19) >= r19 * 0.5, "phòng 19 nhiều Tinh Anh (%d/%d đơn vị, tỉ lệ data %.2f)" % [elites,
		room19, r19])
	return true


func _note(e: Dictionary, w: World, types: Dictionary, waves: Dictionary) -> void:
	if e["type"] == Events.ROOM_STARTED:
		types[int(e["room"])] = str(e["room_type"])
	elif e["type"] == Events.WAVE_SPAWNED:
		waves[w.state.room_index] = maxi(int(waves.get(w.state.room_index, 0)), int(e["wave"]))


## Lọc sơ đồ M2: cấp ≤ `cap_toi_da_theo_phong`, không cùng `khuon` với phòng chiến đấu liền trước (khi bể cho phép).
func test_rut_so_do_cap_va_khuon(t: Object) -> bool:
	var rules := RulesData.get_default()
	var ch := rules.chapter(5)
	var caps: Array = ch.get("cap_toi_da_theo_phong", [])
	var order: Array = ch.get("thu_tu_phong", [])
	var bad_cap := 0
	var bad_shape := 0
	for seed_v in 40:
		var st := RunState.new()
		st.seed_value = seed_v
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_v
		for r in range(1, 20):
			if not RoomRunner.COMBAT_TYPES.has(str(order[r - 1])):
				continue
			st.room_index = r
			var id := RoomRunner.pick_map(rules, st, rng)
			if r - 1 < caps.size() and int(caps[r - 1]) > 0 and int(rules.room(id).get("cap", 1)) > int(caps[r - 1]):
				bad_cap += 1
			if bool(ch.get("tranh_khuon_lien_ke", false)) and not st.recent_maps.is_empty():
				var prev := str(rules.room(str(st.recent_maps[st.recent_maps.size() - 1])).get("khuon", ""))
				if prev != "" and str(rules.room(id).get("khuon", "")) == prev:
					bad_shape += 1
			st.recent_maps.append(id)
			while st.recent_maps.size() > RoomRunner.RECENT_LIMIT:
				st.recent_maps.remove_at(0)
	t.eq(bad_cap, 0, "không sơ đồ vượt cấp tối đa của phòng")
	t.eq(bad_shape, 0, "không hai phòng chiến đấu liền nhau cùng khuôn")
	return true


# =====================================================================================================
# Phòng 0 hướng dẫn (05 §7.1)
# =====================================================================================================

func test_phong_0_huong_dan(t: Object) -> bool:
	var w := World.new()
	w.strict = true
	w.start(header(5, {"cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": true, "huong_dan": true}}))
	var ev := w.take_events()
	t.eq(w.state.room_index, 0, "bắt đầu ở phòng 0")
	t.eq(w.room.room_type, "huong_dan", "loại huong_dan")
	t.eq(w.room.map_id, "c0_huong_dan", "sơ đồ c0_huong_dan")
	t.check(not w.grid.door_open, "cửa đóng")
	var hint := first_of(ev, Events.TUTORIAL_HINT)
	t.eq(str(hint.get("hint", "")), "huong_dan_keo_de_di", "dải chữ bước 1")
	t.eq(w.room.tutorial.step_name(), "di", "bước di")
	# Bước 1: đi đủ 64 px.
	for i in 90:
		w.step(InputFrame.new(Vector2.UP))
	t.eq(w.room.tutorial.step_name(), "ban", "đi đủ → bước bắn")
	t.eq(w.alive_enemy_count(true), 3, "3 Binh Khói")
	for e in w.enemies:
		t.eq(e.kind, "binh_khoi", "Binh Khói (entry mới clone ban_thang, fork 07/12)")
		t.eq(e.hp_max, 10.0, "Binh Khói (số đè) máu 10")
		t.eq(e.bullet_damage, 4.0, "đạn 4")
	# Đứng bắn tới khi hết quái (Quạ Khói 10 máu) → bộ thẻ cố định.
	t.check(run_until_awaiting(w, RunDecision.CARD, 3600), "hạ hết → chọn thẻ")
	t.eq(w.awaiting_options, PackedStringArray(["kim_da_tia", "tr_toc_danh", "moc_mau_cay"]), "bộ thẻ cố định Đa Tia · Tốc Đánh · Máu Cây")
	w.strict = false
	t.check(not w.apply_decision(RunDecision.new(w.step_index, RunDecision.REROLL, "free")), "phòng 0 không đổi thẻ")
	w.strict = true
	t.check(w.apply_decision(RunDecision.new(w.step_index, RunDecision.CARD, 0)), "chọn Đa Tia")
	w.step(idle())
	t.eq(w.room.tutorial.step_name(), "vach_do", "bước vạch đỏ")
	var fish := w.find_enemy(w.room.tutorial.fish_uid)
	t.check(fish != null, "1 Lốc Lửa")
	if fish == null:
		return true
	t.eq(fish.hp_max, 20.0, "Lốc Lửa (số đè) máu 20")
	t.eq(fish.contact_damage, 4.0, "chạm 4")
	# Né: khi vạch đỏ hiện thì chạy ngang khỏi vạch; xong thì đứng bắn.
	var paused_hint := false
	var dodge_steps := 0
	for i in 3000:
		var mv := Vector2.ZERO
		for tg in w.telegraphs:
			if tg.owner_uid == fish.uid:
				dodge_steps = 40
				w.room.tutorial.set_meta("dir", tg.dir.orthogonal())
		if dodge_steps > 0:
			dodge_steps -= 1
			var od: Vector2 = w.room.tutorial.get_meta("dir", Vector2.RIGHT)
			# chạy về phía có chỗ (tránh tường)
			mv = od if not w.grid.circle_blocked(w.player.pos + od * 24.0, 5.0) else -od
		var evs := w.step(InputFrame.new(mv))
		var th := first_of(evs, Events.TUTORIAL_HINT)
		if not th.is_empty() and str(th.get("hint", "")) == "huong_dan_vach_do":
			paused_hint = true
			t.near(float(th.get("pause", 0.0)), 0.3, 0.0001, "vạch đỏ đầu: đứng hình 0,3 s")
		if w.room.tutorial.step_name() != "vach_do":
			break
	t.check(paused_hint, "có dải chữ vạch đỏ")
	t.check(w.room.tutorial.dodged, "đã qua bước né (né thành công hoặc 3 lần trúng)")
	t.eq(w.room.tutorial.step_name(), "hoa_rong", "hạ Lốc Lửa → bước Hóa Rồng")
	t.check(LongKhi.is_full(w.player), "Long Khí đầy")
	t.eq(w.alive_enemy_count(true), 4, "4 Rơm Cháy")
	w.step(InputFrame.new(Vector2.ZERO, true))
	t.eq(w.player.state, Player.State.DRAGON, "Hóa Rồng")
	for i in 400:
		w.step(idle())
		if w.room.tutorial.step_name() == "ra_cua":
			break
	t.eq(w.room.tutorial.step_name(), "ra_cua", "Hóa Rồng xong → ra cửa")
	t.check(w.grid.door_open, "cửa mở")
	t.eq(w.alive_enemy_count(true), 0, "quái còn lại tan")
	w.player.hp = 30
	w.player.pos = Grid.cell_center(w.grid.door_cells[1])
	w.step(idle())
	t.eq(w.state.room_index, 1, "vào phòng 1")
	t.check(w.skills.has("kim_da_tia"), "kỹ năng phòng 0 mang sang")
	t.near(w.player.long_khi, 0.0, 0.001, "Long Khí đặt lại 0")
	t.eq(w.player.hp, w.player.hp_max, "máu đầy khi vào phòng 1")
	t.check(w.state.tutorial_done, "đã xong phòng 0")
	return true


## Story 007 (chơi thử trọn game 29/10 lỗi 5): bước "Chạm nhanh hai lần để Hóa Rồng" không bị qua khi tự đánh hạ hết Ốc Con —
## Ốc Con giữ 1 máu tới lúc rồng hiện; Hóa Rồng thì rồng hạ được và bước qua `ra_cua`.
func test_phong_0_hoa_rong_khong_bo_qua_khi_tu_danh(t: Object) -> bool:
	var w := World.new()
	w.start(header(5, {"cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": true, "huong_dan": true}}))
	w.take_events()
	var tu: Tutorial = w.room.tutorial
	tu.step = 2
	tu._advance(w)
	t.eq(tu.step_name(), "hoa_rong", "vào bước Hóa Rồng")
	t.eq(w.alive_enemy_count(true), 4, "4 Rơm Cháy")
	for i in 600:
		w.step(idle())
	t.eq(tu.step_name(), "hoa_rong", "đứng tự đánh 10 s: vẫn bước Hóa Rồng")
	t.eq(w.alive_enemy_count(true), 4, "Rơm Cháy chưa chết (giữ 1 máu)")
	w.step(InputFrame.new(Vector2.ZERO, true))
	t.eq(w.player.state, Player.State.DRAGON, "chạm đúp → Hóa Rồng")
	for i in 600:
		w.step(idle())
		if tu.step_name() == "ra_cua":
			break
	t.eq(tu.step_name(), "ra_cua", "Hóa Rồng → bước ra cửa")
	return true


## Duyệt RC 30/10 N2: lúc chờ người chơi chạm đúp ở bước Hóa Rồng, Ốc Con rút máu 100 → 1 trong ~3 s. Vào bước: máu đầy; đứng yên 6 s
## giữa 4 Ốc Con không mất máu; xong bước (ra_cua) thì quái lại gây sát thương bình thường.
func test_phong_0_buoc_hoa_rong_khong_mat_mau(t: Object) -> bool:
	var w := World.new()
	w.start(header(5, {"cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": true, "huong_dan": true}}))
	w.take_events()
	var tu: Tutorial = w.room.tutorial
	w.player.hp = 40
	tu.step = 2
	tu._advance(w)
	t.eq(tu.step_name(), "hoa_rong", "vào bước Hóa Rồng")
	t.eq(w.player.hp, w.player.hp_max, "vào bước: máu hồi đầy")
	var hits := 0
	for i in 360:
		for e in w.step(idle()):
			if str(e["type"]) == Events.PLAYER_HIT:
				hits += 1
	t.eq(tu.step_name(), "hoa_rong", "vẫn chờ chạm đúp")
	t.eq(w.player.hp, w.player.hp_max, "đứng 6 s giữa Rơm Cháy: không mất máu")
	t.eq(hits, 0, "không sự kiện player_hit")
	t.check(not w.damage_player(50.0, "dan", w.player.pos), "đòn bất kỳ trong bước: bị bỏ")
	tu.step = 3
	tu._advance(w)
	t.eq(tu.step_name(), "ra_cua", "sang bước ra cửa")
	w.player.invuln_steps = 0
	t.check(w.damage_player(5.0, "dan", w.player.pos), "ngoài bước Hóa Rồng: lại trúng đòn")
	return true


## Câu "Đứng sau đá để chặn đạn" (05 §7.1) chỉ hiện khi đạn địch chạm ĐÁ / vật trong phòng — không phải tường bao (review chéo M2).
func test_phong_0_cau_sau_da(t: Object) -> bool:
	t.check(not Tutorial.is_rock_block({"cell": Vector2i(0, 9), "tile": Grid.WALL}), "tường bao trái: không")
	t.check(not Tutorial.is_rock_block({"cell": Vector2i(7, 0), "tile": Grid.DOOR}), "cửa / viền trên: không")
	t.check(not Tutorial.is_rock_block({"cell": Vector2i(15, 20), "tile": Grid.WALL}), "tường bao phải: không")
	t.check(not Tutorial.is_rock_block({"pos": Vector2(40, 40), "by": "tho_rua_vang"}), "chặn do kỹ năng (không có ô): không")
	t.check(Tutorial.is_rock_block({"cell": Vector2i(7, 12), "tile": Grid.WALL}), "đá giữa phòng (c0_huong_dan ##): có")
	t.check(Tutorial.is_rock_block({"cell": Vector2i(5, 5), "tile": Grid.CRATE}), "vò: có")
	# Chạy thật bước `ban`: đứng ở góc dưới trái (Tôm Binh bắn trượt → đạn chạm tường bao trước), rồi nấp sau đá (7–8, 12–13).
	var w := World.new()
	w.strict = true
	w.start(header(5, {"cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": true, "huong_dan": true}}))
	for i in 90:
		w.step(InputFrame.new(Vector2.UP))
	t.eq(w.room.tutorial.step_name(), "ban", "tới bước bắn")
	var border_hits := 0
	var rock_hits := 0
	var hint_at_rock := -1
	var hint_before_rock := false
	for i in 3000:
		if w.is_awaiting() or w.room.tutorial.step_name() != "ban":
			break
		# 500 bước đầu lắc qua lại sát tường bao dưới trái (đi = không bắn, Tôm Binh còn sống), rồi lắc dưới khối đá ## (7–8, 12–13) tới
		# bước 1100, rồi đứng yên tự bắn hạ hết.
		var goal := Grid.cell_center(Vector2i(1 + (i / 20) % 2, 23)) if i < 500 \
			else Grid.cell_center(Vector2i(7 + (i / 20) % 2, 14))
		var mv := (goal - w.player.pos)
		mv = mv.normalized() if mv.length() > 1.0 else Vector2(1.0 if (i / 20) % 2 == 0 else -1.0, 0.0)
		if i >= 1100:
			mv = Vector2.ZERO
		var evs := w.step(InputFrame.new(mv))
		for e in evs:
			if e["type"] == Events.BULLET_BLOCKED and str(e.get("side", "")) == "enemy" and e.has("cell"):
				if Tutorial.is_rock_block(e):
					rock_hits += 1
				else:
					border_hits += 1
		var th := first_of(evs, Events.TUTORIAL_HINT)
		if not th.is_empty() and str(th.get("hint", "")) == "huong_dan_sau_da":
			hint_at_rock = rock_hits
			hint_before_rock = rock_hits == 0
	print("  [phòng 0 sau đá] đạn địch chạm tường bao %d, chạm đá %d; câu nhắc lúc %d lần chạm đá" % [border_hits, rock_hits, hint_at_rock])
	t.check(not hint_before_rock, "không hiện câu 'sau đá' trước khi đạn chạm đá (tường bao %d lần)" % border_hits)
	if rock_hits > 0:
		t.check(hint_at_rock >= 1, "đạn chạm đá → hiện câu 'sau đá'")
	t.check(w.room.tutorial.rock_hint == (rock_hits > 0), "rock_hint khớp việc đạn đã chạm đá")
	return true


## DemoPilot (người lái đơn giản, không biết hướng dẫn) vẫn qua được phòng 0 — bước né cho qua sau 3 lần trúng; không kẹt ở thẻ cố định.
func test_phong_0_demo_pilot_qua_duoc(t: Object) -> bool:
	var w := World.new()
	w.strict = true
	w.start(header(8, {"cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": true, "huong_dan": true}}))
	var pilot := DemoPilot.new()
	DemoPilot.drive(w, pilot, World.steps(240.0))
	t.check(w.state.room_index >= 1, "DemoPilot qua phòng 0 trong 240 s (đang ở phòng %d, bước %s)" % [w.state.room_index,
		w.room.tutorial.step_name() if w.room.tutorial != null else "-"])
	return true


## Phòng 0 không thua: máu dừng ở 1.
func test_phong_0_khong_chet(t: Object) -> bool:
	var w := World.new()
	w.start(header(5, {"cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": true, "huong_dan": true}}))
	w.player.hp = 3
	w.damage_player(50.0, "dan", w.player.pos)
	t.eq(w.player.hp, 1, "máu dừng ở 1")
	t.check(not w.is_awaiting() and not w.is_over(), "không chết")
	return true


# =====================================================================================================
# Lưu đầu phòng + tiếp tục (luu_giua_luot, chet_tat_app)
# =====================================================================================================

func test_luu_tiep_tuc_m2(t: Object) -> bool:
	# Chơi liền từ phòng 11 (Chợ) với hồ sơ Mặt Trống, so với nạp lại đầu phòng giữa chừng → cùng băm.
	var drum := {"mt_mau": 2, "mt_doi_the": 1, "mt_cho_them": 1, "mt_rua_che": 1}
	var w := world_at(11, drum, {}, 31)
	w.state.shells_milli = 250 * 1000
	w.state.shells = 250
	w.state.rerolls_reserve = 1
	# Ghi lại trạng thái đầu phòng hiện tại (sau khi sửa vỏ sò) bằng cách vào lại phòng: ra cửa chưa ghé → mở Chợ.
	var snap := w.state.to_dict()
	snap["cho_hoi_sinh"] = false
	var a := World.new()
	a.restore(snap)
	var b := World.new()
	b.restore(str_to_var(var_to_str(snap)))
	var pa := DemoPilot.new()
	var pb := DemoPilot.new()
	for i in 4000:
		_one(a, pa)
		_one(b, pb)
	t.eq(a.state_hash(), b.state_hash(), "nạp từ var_to_str (đầu phòng Chợ) → cùng băm sau 4000 lượt")
	t.check(a.state.room_index >= 12, "đã qua Chợ (phòng %d)" % a.state.room_index)
	t.check(not a.state.market_bought.is_empty(), "đã mua ở Chợ")
	return true


func _one(w: World, pilot: DemoPilot) -> void:
	if w.is_over():
		return
	if w.is_awaiting():
		var d := pilot.poll_decision(w)
		if d != null:
			w.apply_decision(d)
		return
	w.step(pilot.next_frame(w))


func test_chet_tat_app_va_luu_giua_luot(t: Object) -> bool:
	SaveIO.base_dir = "user://test_luu_m2"
	SaveIO.clear_run()
	var rc := RunController.new()
	rc.record_to_disk = false
	var h := header(23)
	h["go_loi"] = {"phong_dau": 4}
	rc.start_new(h)
	rc.advance(0.0)
	t.check(SaveIO.has_run(), "lưu đầu phòng 4 (khung kế)")
	# luu_giua_luot: chơi một lúc, "Lưu và về Làng", mở lại → đầu phòng 4.
	for i in 30:
		rc.advance(1.0 / 60.0)
	t.check(rc.save_now(), "Lưu và về Làng")
	var snap := SaveIO.load_run()
	t.eq(int(snap.get("phong", 0)), 4, "bản lưu là phòng 4")
	var rc2 := RunController.new()
	rc2.record_to_disk = false
	rc2.resume(snap)
	t.eq(rc2.world.state.room_index, 4, "tiếp tục đúng phòng 4")
	t.eq(rc2.world.step_index, int(snap.get("buoc", -1)), "vào lại đầu phòng (bước đầu phòng)")
	# chet_tat_app: chết → file có cho_hoi_sinh → mở lại vào thẳng Hồi sinh?, máu không hồi.
	rc2.world.player.hp = 1
	rc2.world.spawn_enemy_bullet(rc2.world.player.pos, Vector2.ZERO, 3.0, 8.0)
	rc2.advance(1.0 / 60.0)
	t.check(rc2.world.is_awaiting() and rc2.world.awaiting_kind == RunDecision.REVIVE, "chết → Hồi sinh?")
	var dead := SaveIO.load_run()
	t.check(bool(dead.get("cho_hoi_sinh", false)), "file: cho_hoi_sinh = true")
	var w3 := World.new()
	w3.restore(dead)
	t.check(w3.is_awaiting() and w3.awaiting_kind == RunDecision.REVIVE, "mở lại → bảng Hồi sinh?, không vào phòng")
	t.check(w3.is_room_pending(), "chưa dựng phòng")
	t.eq(w3.player.hp, 0, "máu không hồi")
	# Quảng cáo hồi sinh qua RunController (Stub giả).
	var ads := FakeAds.new()
	rc2.ads_provider = ads
	t.check(rc2.ad_available("hoi_sinh"), "quảng cáo khả dụng")
	t.check(rc2.request_revive_ad(), "xin quảng cáo hồi sinh")
	t.eq(ads.shown, PackedStringArray(["hoi_sinh"]), "gọi show_rewarded(hoi_sinh)")
	t.check(rc2.world.is_awaiting(), "chờ quảng cáo trả thưởng")
	ads.finish(true)
	t.check(not rc2.world.is_awaiting(), "quảng cáo ok → hồi sinh")
	t.check(rc2.world.state.revive_paid_used, "đã dùng quyền hồi sinh trả phí")
	t.eq(str((rc2.recorder.decisions[rc2.recorder.decisions.size() - 1] as Array)[2]), "ad", "bản ghi có revive ad")
	# Hồi sinh giữa phòng rồi tắt app ngay: file lưu mang máu ≤ máu sau hồi sinh (không hồi lại máu đầu phòng).
	var hp_rev := rc2.world.player.hp
	var after_rev := SaveIO.load_run()
	t.check(not bool(after_rev.get("cho_hoi_sinh", true)), "file sau hồi sinh: cho_hoi_sinh = false")
	t.check(int(after_rev.get("mau", 999)) <= hp_rev, "file sau hồi sinh: máu %d ≤ máu sau hồi sinh %d" % [int(after_rev.get("mau", 999)), hp_rev])
	var w4 := World.new()
	w4.restore(after_rev)
	t.check(w4.player.hp <= hp_rev and not w4.is_awaiting(), "tắt app sau hồi sinh, mở lại: đầu phòng, máu %d ≤ %d" % [w4.player.hp, hp_rev])
	t.check(not rc2.request_revive_ad(), "không xin khi không chờ hồi sinh")
	rc.free()
	rc2.free()
	SaveIO.clear_run()
	SaveIO.base_dir = "user://"
	return true


## Quảng cáo thưởng không phát tín hiệu (không tải được / bị đóng) → lượt chờ tự hết hạn, không kẹt `request_ad`; tín hiệu của placement khác
## không tiêu lượt chờ; thưởng tới muộn sau khi hủy vẫn nhận nếu World còn chờ hồi sinh (review chéo M2).
func test_quang_cao_khong_phat_tin_hieu(t: Object) -> bool:
	var rc := RunController.new()
	rc.record_to_disk = false
	rc.save_enabled = false
	var h := header(23)
	h["go_loi"] = {"phong_dau": 4}
	rc.start_new(h)
	rc.world.player.hp = 1
	rc.world.spawn_enemy_bullet(rc.world.player.pos, Vector2.ZERO, 3.0, 8.0)
	rc.advance(1.0 / 60.0)
	t.check(rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE, "chết → Hồi sinh?")
	var ads := FakeAds.new()
	rc.ads_provider = ads
	var finished: Array = []
	rc.ad_finished.connect(func(k: String, pl: String, ok: bool) -> void: finished.append([k, pl, ok]))
	t.check(rc.request_revive_ad(), "xin quảng cáo hồi sinh")
	t.check(rc.is_ad_pending(), "đang chờ")
	t.check(not rc.request_revive_ad(), "đang chờ: không xin chồng")
	# Placement khác phát tín hiệu → bỏ qua, vẫn chờ, không hồi sinh.
	ads.rewarded.emit("doi_the", true)
	t.check(rc.is_ad_pending(), "rewarded(doi_the) không tiêu lượt chờ hoi_sinh")
	t.check(rc.world.is_awaiting(), "vẫn chờ hồi sinh")
	# Nhà cung cấp im lặng: hết hạn → gỡ chờ, ad_finished(false), xin lại được.
	rc.advance(1.0 / 60.0)
	t.check(rc.is_ad_pending(), "chưa hết hạn sau 1 khung")
	rc.ad_timeout_s = 0.0
	rc.advance(1.0 / 60.0)
	t.check(not rc.is_ad_pending(), "hết hạn → gỡ chờ")
	t.eq(finished, [[RunDecision.REVIVE, "hoi_sinh", false]], "ad_finished(revive, hoi_sinh, false)")
	rc.ad_timeout_s = 60.0
	t.check(rc.request_revive_ad(), "xin lại được sau khi hết hạn")
	rc.cancel_ad()
	t.check(not rc.is_ad_pending(), "hủy")
	# Thưởng tới muộn (sau khi hủy) mà World còn chờ hồi sinh → vẫn nhận.
	ads.rewarded.emit("hoi_sinh", true)
	t.check(not rc.world.is_awaiting(), "thưởng muộn → hồi sinh")
	t.check(rc.world.state.revive_paid_used, "đã dùng quyền hồi sinh trả phí")
	t.eq((finished[finished.size() - 1] as Array), [RunDecision.REVIVE, "hoi_sinh", true], "ad_finished ok")
	# World thôi chờ → lượt chờ tự gỡ (không còn quyết định để nhận).
	ads.rewarded.emit("hoi_sinh", true)
	t.check(not rc.world.is_awaiting(), "tín hiệu thừa không làm gì")
	rc.free()
	return true


## RunController: `tutorial_hint.pause` làm đứng hình thật (không chạy bước) đúng thời gian.
func test_run_controller_dung_hinh_huong_dan(t: Object) -> bool:
	var rc := RunController.new()
	rc.record_to_disk = false
	rc.save_enabled = false
	rc.start_new(header(5))
	var evs: Array[Dictionary] = [Events.make(Events.TUTORIAL_HINT, {"step": "vach_do", "hint": "x", "pause": 0.3})]
	rc._after_events(evs)
	var n := 0
	for i in 10:
		n += rc.advance(1.0 / 60.0)
	t.eq(n, 0, "đang đứng hình 0,3 s: không bước nào")
	for i in 12:
		n += rc.advance(1.0 / 60.0)
	t.check(n > 0, "hết 0,3 s chạy lại (%d bước)" % n)
	rc.free()
	return true


func test_prefetch(t: Object) -> bool:
	var n := World.prefetch(RulesData.get_default())
	t.check(n >= 0, "prefetch chạy được (%d lượt nạp nền)" % n)
	var w := World.new()
	w.start(header(2))
	t.check(w.skill_effects != null or not ResourceLoader.exists(World.SKILL_EFFECTS_PATH), "skill_effects nạp được sau prefetch")
	t.check(not World.is_skill_effects_prefetched(), "start đã nhận lượt nạp nền")
	# Review chéo M2: prefetch phải xin nạp nền TRƯỚC `start` (Làng / khởi động gọi `RunController.prefetch_core`), để lúc `start` chạy thì
	# `_skill_effects_pending` đang đúng và World lấy script từ luồng phụ thay vì biên dịch trên luồng chính. (Trong bộ test script đã ở bộ đệm
	# nên ép `force` để kiểm đường nhận.)
	World.prefetch(RulesData.get_default(), true)
	t.check(World.is_skill_effects_prefetched(), "gọi trước lượt: lượt nạp nền skill_effects đang chờ")
	var w2 := World.new()
	w2.start(header(2))
	t.check(not World.is_skill_effects_prefetched(), "World.start nhận lượt nạp nền (không còn chờ)")
	t.check(w2.skill_effects != null, "skill_effects có sau khi nhận từ nạp nền")
	t.eq(w2.state_hash(), w.state_hash(), "nạp nền hay đồng bộ: cùng trạng thái (tất định)")
	EnemyAI.clear_cache()
	return true


## AdsProvider giả (07 §11): `is_available`, `show_rewarded`, tín hiệu `rewarded(placement, ok)`.
class FakeAds:
	extends RefCounted
	signal rewarded(placement: String, ok: bool)
	var shown: PackedStringArray = PackedStringArray()

	func is_available(_placement: String) -> bool:
		return true

	func show_rewarded(placement: String) -> void:
		shown.append(placement)

	func finish(ok: bool) -> void:
		rewarded.emit(shown[shown.size() - 1], ok)
