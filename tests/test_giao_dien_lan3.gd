extends RefCounted
## Test sửa sau chơi thử M1 lượt 3 (luồng F): chạm đúng nghĩa mới chọn thẻ (C1), số Hóa Rồng gộp lớn, lỗ nhạt lớp trước quanh Long Quân,
## trùm gục vỡ đốt + triện TRỪ YÊU, rồng chạm trùm rung nhẹ, mẩu giấy "Chạm đúp để Hóa Rồng".
## Chạy headless trong run_tests.gd: dựng run.tscn, gọi `_ready` / `_process` bằng tay.

const DT := 1.0 / 60.0


class PilotNoDecide:
	extends InputSource
	var pilot := DemoPilot.new()

	func next_frame(world: World) -> InputFrame:
		return pilot.next_frame(world)


func _make_run(t: Object) -> RunController:
	var tree := t as SceneTree
	var ps := load("res://scenes/run.tscn") as PackedScene
	if tree == null or ps == null:
		return null
	var rc := ps.instantiate() as RunController
	rc.save_enabled = false
	rc.record_to_disk = false
	tree.root.add_child(rc)
	if not rc.is_node_ready():
		for n: Node in [rc.get_node("WorldView"), rc.get_node("HUD"), rc.get_node("Overlay"), rc]:
			n.call("_ready")
	return rc


func _free_run(t: Object, rc: RunController) -> void:
	if rc == null:
		return
	(t as SceneTree).root.remove_child(rc)
	rc.free()
	UiKit.clear_cache()


func _header(seed_value: int, dbg: Dictionary = {"bat_tu": true}) -> Dictionary:
	var st := RunState.new()
	st.seed_value = seed_value
	st.debug = dbg
	return st.to_header()


func _frame(rc: RunController, dt: float = DT) -> void:
	rc.advance(dt)
	(rc.get_node("WorldView") as WorldView)._process(dt)
	(rc.get_node("HUD") as Hud)._process(dt)
	var ov := rc.get_node("Overlay") as RunOverlay
	ov._process(dt)
	ov.card_pick._process(dt)
	ov.shrine_pick._process(dt)


## TapGuard: chạm ngắn tại chỗ sau mốc → nhận; kéo 25 px (cú né), giữ 0,5 s, ngón đặt trước mốc, chuột + chạm trùng khung → đúng.
func test_tap_guard(t: Object) -> bool:
	var g := TapGuard.new()
	g.simulate(Vector2(135, 300), 2.0, 2.1)
	t.check(g.is_tap(1.5, 2.1), "chạm 0,1 s tại chỗ sau mốc → chạm đúng nghĩa")
	t.check(not g.is_tap(1.5, 2.5), "pressed đến muộn (không cùng lần nhấc) → bỏ")
	g.simulate(Vector2(135, 420), 2.0, 2.15, Vector2(25, 0))
	t.check(not g.is_tap(1.5, 2.15), "kéo 25 px (cú né của trận) → bỏ")
	g.simulate(Vector2(135, 420), 2.0, 2.5)
	t.check(not g.is_tap(1.5, 2.5), "giữ 0,5 s → bỏ")
	g.simulate(Vector2(135, 420), 1.2, 1.3)
	t.check(not g.is_tap(1.5, 1.3), "ngón đặt trước lúc thẻ lật xong + 0,4 s → bỏ")
	g.simulate(Vector2(135, 300), 3.0, 3.1, Vector2(5, 3))
	t.check(g.is_tap(1.5, 3.1), "rung tay 6 px vẫn là chạm")
	# chuột giả + chạm gốc cùng khung (Android: chuột trước, chạm sau) chỉ tính một lần
	var g2 := TapGuard.new()
	var md := InputEventMouseButton.new()
	md.button_index = MOUSE_BUTTON_LEFT
	md.pressed = true
	md.position = Vector2(100, 300)
	g2.feed(md, 5.0)
	var td := InputEventScreenTouch.new()
	td.pressed = true
	td.position = Vector2(100, 300)
	g2.feed(td, 5.0)
	var mu := InputEventMouseButton.new()
	mu.button_index = MOUSE_BUTTON_LEFT
	mu.pressed = false
	mu.position = Vector2(101, 301)
	g2.feed(mu, 5.12)
	t.check(g2.is_tap(4.0, 5.12), "chuột giả đến trước chạm gốc: lần nhấc chuột đã đủ để nhận")
	return true


## Màn chọn thẻ: nút thẻ `pressed` không có chạm đúng nghĩa (giữ ngón từ trận, kéo) không chọn; chạm ngắn sau mốc thì chọn.
func test_chon_the_chi_nhan_cham_that(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(42))
	var ov := rc.get_node("Overlay") as RunOverlay
	var cp := ov.card_pick
	rc.override_source = PilotNoDecide.new()
	var ok := false
	for i in 3000:
		_frame(rc)
		if rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.CARD:
			ok = true
			break
	t.check(ok and cp.visible, "tới màn chọn thẻ")
	if not cp.visible:
		_free_run(t, rc)
		return true
	# ngón đặt xuống lúc thẻ vừa mở (đang né), nhấc sau khi thẻ đã sẵn sàng
	cp._finish_build()   # perf/giat-khung: thẻ sau dựng trễ 1–2 khung (lật sau FLIP_GAP·i) — lấy vị trí thẻ 3 ngay
	var held := InputEventScreenTouch.new()
	held.pressed = true
	held.position = cp._cards[2].position + Vector2(20, 70)
	cp._input(held)
	for i in 50:
		_frame(rc)
	t.eq(cp.time_until_ready(), 0.0, "đã hết chống chạm nhầm")
	var up := InputEventScreenTouch.new()
	up.pressed = false
	up.position = held.position
	cp._input(up)
	cp._cards[2].pressed.emit()
	t.check(rc.world.is_awaiting() and cp.visible, "ngón giữ từ lúc đánh nhau nhấc trên thẻ 3 → KHÔNG chọn")
	# kéo 25 px trong 0,15 s
	cp.tap_guard().simulate(Vector2(135, 300), cp.clock(), cp.clock() + 0.15, Vector2(25, 0))
	t.check(not cp.tap_ok(), "kéo 25 px → không phải chạm")
	for i in 12:
		_frame(rc)
	# chạm ngắn đúng nghĩa
	var c := cp.clock()
	var d := InputEventScreenTouch.new()
	d.pressed = true
	d.position = Vector2(135, 300)
	cp._input(d)
	for i in 5:
		_frame(rc)
	var u := InputEventScreenTouch.new()
	u.pressed = false
	u.position = Vector2(136, 301)
	cp._input(u)
	t.check(cp.clock() > c and cp.tap_ok(), "chạm 0,08 s tại chỗ → chạm đúng nghĩa")
	cp._cards[0].pressed.emit()
	t.check(not (rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.CARD), "chạm đúng nghĩa → chọn thẻ")
	_free_run(t, rc)
	return true


## Số Hóa Rồng: đòn `hoa_rong` liên tiếp vào một quái trong 0,5 s gộp thành MỘT số mộc son ×1,4 (≥ 2× số thường 12 px); đòn thường giữ cỡ cũ.
func test_so_hoa_rong_gop_lon(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(3))
	_frame(rc)
	var wv := rc.get_node("WorldView") as WorldView
	var at := Vector2(120, 200)
	var first := -1
	for k in 6:
		wv._on_events([{"type": Events.ENEMY_HIT, "uid": 77, "amount": 8, "pos": at, "source": "hoa_rong", "crit": false}])
		if first < 0:
			for j in WorldView.POPUP_POOL:
				if wv.popup_is_dragon(j) and wv.popup_alive(j):
					first = j
		wv._process(0.05)
	t.check(first >= 0, "có số Hóa Rồng")
	if first >= 0:
		t.eq(wv.popup_text(first), "48", "6 đòn rồng × 8 trong 0,3 s → một số 48")
		var n := 0
		for j in WorldView.POPUP_POOL:
			if wv.popup_alive(j) and wv._popup_uid[j] == 77:
				n += 1
		t.eq(n, 1, "chỉ một số cho quái 77")
		var big := wv.popup_rect(first)
		var nj := wv._popup("8", at + Vector2(80, 0), "thuong", 78)
		wv._process(0.0)
		var small := wv.popup_rect(nj)
		t.check(big.size.y >= small.size.y * 1.9, "số rồng cao ≥ 1,9× số thường (%.1f / %.1f)" % [big.size.y, small.size.y])
		t.eq(wv._popup_kind[first], "chi_mang", "mộc son như chí mạng (mockup_trum \"450\")")
	_free_run(t, rc)
	return true


## Lớp trước nhạt quanh Long Quân: trong lỗ 40%, vành 70%, xa thì đủ đậm; trùm gục → mảnh vỡ chìm + triện TRỪ YÊU; rồng chạm trùm rung.
func test_lop_truoc_trum_guc_rong_rung(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(5))
	_frame(rc)
	var wv := rc.get_node("WorldView") as WorldView
	var p := rc.world.player.pos
	wv._front.visible = true
	wv._update_front_hole(rc.world)
	t.near(wv.front_alpha_at(wv._player_base + Vector2(0, -8)), WorldView.FRONT_FADE, 0.001, "lá ngay trên người chơi còn 40%")
	t.near(wv.front_alpha_at(wv._player_base + Vector2(0, -8) + Vector2(WorldView.FRONT_HOLE_R * 0.85, 0)), 0.7, 0.001, "vành ngoài 70%")
	t.near(wv.front_alpha_at(p + Vector2(100, 0)), 1.0, 0.001, "xa người chơi: đủ đậm")
	# trùm gục: ChainView có mảnh khung cuối → vỡ thành đốt
	wv._chains._last_boss[901] = [{"tex": null, "circle": true, "center": Vector2(100, 120), "r": 10.0, "col": UiKit.MUC, "flash": false,
		"boss": true}, {"circle": true, "center": Vector2(116, 128), "r": 9.0, "col": UiKit.MUC, "flash": false, "boss": true}]
	wv._on_events([{"type": Events.BOSS_DEFEATED, "uid": 901, "kind": "thuong_luong", "sub_boss": true, "pos": Vector2(108, 124)}])
	t.eq(wv._chains.wreck_count(), 2, "2 đốt vỡ")
	t.check(not wv.boss_stamp_visible(), "triện chưa đóng ngay lúc gục")
	for i in 30:
		wv._process(DT)
	t.check(wv.boss_stamp_visible(), "0,5 s sau: triện TRỪ YÊU đang hiện")
	t.check(wv._bd.get("stamped", false), "triện đã đập xuống (rung + vòng mực)")
	for i in 70:
		wv._process(DT)
	t.eq(wv._chains.wreck_count(), 0, "đốt vỡ chìm hết sau 1,3 s")
	t.check(wv.boss_stamp_visible(), "triện còn giữ tới khi bảng hiện (1,7 s)")
	# rồng chạm trùm: rung nhẹ, giới hạn nhịp
	var j := Juice.new(null)
	j.react({"type": Events.ENEMY_HIT, "boss": true, "source": "hoa_rong"})
	t.check(j._shake_left > 0.0, "rồng chạm trùm → rung")
	j._shake_left = 0.0
	j.react({"type": Events.ENEMY_HIT, "boss": true, "source": "hoa_rong"})
	t.check(j._shake_left <= 0.0, "trong 0,25 s không rung lại")
	# mẩu giấy Chạm đúp: lần đầu đầy trong lượt (dải gợi ý Hóa Rồng của HUD đã hiện ở lượt trước — duyệt RC N7: không hiện chồng)
	var hud := rc.get_node("HUD") as Hud
	hud.mark_hint_seen("hoa_rong")
	wv._on_events([{"type": Events.LONG_KHI_FULL}])
	t.check(wv.lk_tip_text() != "", "Long Khí đầy lần đầu → mẩu giấy 'Chạm đúp để Hóa Rồng'")
	wv._process(WorldView.LK_TIP_S + 0.1)
	t.eq(wv.lk_tip_text(), "", "hết 2 s → tắt")
	wv._on_events([{"type": Events.LONG_KHI_FULL}])
	t.eq(wv.lk_tip_text(), "", "lần đầy sau không hiện lại")
	_free_run(t, rc)
	return true


## Duyệt RC 30/10 N7: Long Khí đầy lần đầu có HAI lời nhắc cùng lúc (mẩu giấy "Double-tap: Dragon Form" + dải "Dragon Qi full — double-tap
## for Dragon Form"). Dải HUD chưa hiện lần nào → chỉ dải, không mẩu giấy — ở cả hai thứ tự nhận sự kiện (HUD trước / WorldView trước).
func test_hoa_rong_chi_mot_loi_nhac(t: Object) -> bool:
	for hud_first: bool in [true, false]:
		var rc := _make_run(t)
		if rc == null:
			t.check(false, "dựng được run.tscn")
			return true
		rc.start_new(_header(5))
		var wv := rc.get_node("WorldView") as WorldView
		var hud := rc.get_node("HUD") as Hud
		t.check(not hud.hint_seen("hoa_rong"), "lượt mới: chưa hiện dải Hóa Rồng")
		var ev: Array[Dictionary] = [{"type": Events.LONG_KHI_FULL}]
		if hud_first:
			hud._on_events(ev)
			wv._on_events(ev)
		else:
			wv._on_events(ev)
			hud._on_events(ev)
		hud._process(DT)
		var tag := "HUD trước" if hud_first else "WorldView trước"
		var queued := str(hud.get("_banner_hint")) == "hoa_rong"
		for b: Dictionary in hud.get("_banners"):
			queued = queued or str(b.get("hint", "")) == "hoa_rong"
		t.check(hud.hint_seen("hoa_rong") and queued, "%s: dải Hóa Rồng đang hiện / trong hàng" % tag)
		t.eq(wv.lk_tip_text(), "", "%s: không hiện thêm mẩu giấy" % tag)
		_free_run(t, rc)
	return true

