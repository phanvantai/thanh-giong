extends RefCounted
## Test giao diện / cảm giác đánh mốc M1 (luồng F): Miếu, Tạm dừng có kỹ năng, Kết quả ("Bị hạ bởi" + mẹo, hết lát cắt phòng 10),
## thanh máu trùm, dải thông báo, thẻ có biểu tượng/mô tả, rung theo mức, chuỗi đốt (rồng, trùm), hạt có trần, khóa dịch M1.
## Chạy headless trong run_tests.gd: dựng run.tscn, gọi `_ready` / `_process` bằng tay (SceneTree._init không phát _ready).

const DT := 1.0 / 60.0


class PilotNoDecide:
	extends InputSource
	var pilot := DemoPilot.new()

	func next_frame(world: World) -> InputFrame:
		return pilot.next_frame(world)


class StandStill:
	extends InputSource
	var ult_at: int = -1

	func next_frame(world: World) -> InputFrame:
		return InputFrame.new(Vector2.ZERO, world.step_index == ult_at)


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


func _button(root: Node, text: String) -> Button:
	for n in root.find_children("*", "Button", true, false):
		var b := n as Button
		if b != null and b.visible and not b.is_queued_for_deletion() and (b.text == text or b.tooltip_text == text):
			return b
	return null


## Miếu (05 §4.6): vào phòng 5 → đi tới bàn thờ → bảng 2 thẻ (Hồi máu / Thần khí khi còn) → chạm thẻ (sau chống chạm nhầm)
## → World nhận `shrine`; kiem man_hinh = "mieu" lúc bảng mở.
func test_mieu_bang_hai_the(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(4, {"bat_tu": true, "phong_dau": 5}))
	var ov := rc.get_node("Overlay") as RunOverlay
	t.eq(rc.world.room.room_type, "mieu", "phòng 5 là Miếu")
	rc.override_source = PilotNoDecide.new()
	var opened := false
	for i in 1800:
		_frame(rc)
		if rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.SHRINE:
			opened = true
			break
	t.check(opened, "DemoPilot tới bàn thờ → World chờ Miếu")
	if not opened:
		_free_run(t, rc)
		return true
	var sp := ov.shrine_pick
	t.check(sp.visible, "bảng Miếu mở")
	t.eq(ov.screen_name(), "mieu", "kiem man_hinh = mieu")
	var opts: PackedStringArray = rc.world.awaiting_options
	t.eq(sp.values().size(), opts.size(), "số thẻ = số lựa chọn World (%s)" % opts)
	t.eq(sp.values()[0], "heal", "thẻ 1 = Hồi máu")
	t.check(sp.time_until_ready() > 0.0 and not sp.choose_value("heal"), "chống chạm nhầm 0,3 s")
	for i in 40:
		_frame(rc)
	var want := "relic" if opts.size() > 1 else "heal"
	t.check(sp.choose_value(want), "chạm thẻ %s → World nhận" % want)
	t.check(not rc.world.is_awaiting() and not sp.visible, "bảng đóng, World chạy tiếp")
	if want == "relic":
		t.check(rc.world.state.relics.size() == 1, "nhận Thần khí")
		var hud := rc.get_node("HUD") as Hud
		_frame(rc)
		t.check(hud.banner_text().find(UiKit.skill_name(rc.world.state.relics[0])) >= 0, "dải thông báo tên Thần khí: '%s'" % hud.banner_text())
	_free_run(t, rc)
	return true


## Thẻ kỹ năng (05 §4.5): nền theo bậc, biểu tượng 32 × 32 (kỹ năng đã vẽ), tên + mô tả từ bản dịch, chân thẻ "Lần 2/3" khi đã có.
func test_the_ky_nang_day_du(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(3, {"bat_tu": true, "ky_nang": "kim_da_tia"}))
	var card := CardPick.make_card("kim_da_tia", rc.world)
	t.eq(card.size, CardPick.CARD_SIZE, "thẻ 220 × 78 (880 × 312 px texture × 0,25)")
	var icon_node := card.get_node_or_null("Icon") as Control
	if icon_node != null:
		t.eq(icon_node.size, Vector2(68, 68), "đĩa biểu tượng 272 px texture → 68 px logic (mockup_the)")
	t.check(card.get_node_or_null("Icon") != null, "có biểu tượng kim_da_tia")
	t.eq((card.get_node("Ten") as Label).text, UiKit.skill_name("kim_da_tia"), "tên thẻ")
	t.check((card.get_node("MoTa") as Label).text != "", "có mô tả")
	var foot := card.get_node_or_null("Chan") as Label
	t.check(foot != null and foot.text.find("2/3") >= 0, "chân thẻ 'Lần 2/3' khi đã có 1 chồng: %s" % (foot.text if foot != null else "-"))
	card.free()
	var heal := CardPick.make_card(Skills.HEAL_CARD, rc.world)
	t.check(heal.get_node_or_null("Icon") != null, "thẻ Hồi 15% có biểu tượng ui/bieu_tuong_hoi_mau.png")
	heal.free()
	# Mọi kỹ năng có trong data: có tên + mô tả (05 §9).
	for id: String in rc.world.rules.skills:
		t.check(UiKit.skill_desc(id, rc.world.rules) != "", "mô tả kn.%s.mo_ta" % id)
	_free_run(t, rc)
	return true


## Tạm dừng (05 §4.7): lưới biểu tượng kỹ năng đang có (số chồng), Thần khí, chỉ số; chạm biểu tượng → mô tả.
func test_tam_dung_ky_nang(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(5, {"bat_tu": true, "ky_nang": "kim_da_tia,kim_da_tia,thuy_song_cham", "than_khi": "tk_trong_dong"}))
	var ov := rc.get_node("Overlay") as RunOverlay
	_frame(rc)
	ov.open_pause()
	t.eq(ov.screen_name(), "tam_dung", "mở Tạm dừng")
	var b := _button(ov, UiKit.skill_name("kim_da_tia"))
	t.check(b != null, "có ô kỹ năng Đa Tia")
	t.check(_button(ov, UiKit.skill_name("thuy_song_cham")) != null, "có ô Sóng Chậm")
	t.check(_button(ov, UiKit.skill_name("tk_trong_dong")) != null, "có ô Thần khí Trống Đồng")
	if b != null:
		b.pressed.emit()
		t.check(ov._detail.text.find(UiKit.skill_desc("kim_da_tia", rc.world.rules)) >= 0, "chạm ô → mô tả: %s" % ov._detail.text)
		t.check(ov._detail.text.find("2/") >= 0, "mô tả có số chồng 2/3")
	t.check(_button(ov, TranslationServer.translate("ui.tam_dung.tiep_tuc")) != null, "vẫn có nút Tiếp tục")
	ov.close_pause()
	_free_run(t, rc)
	return true


## Kết quả khi thua (05 §4.8): "Bị hạ bởi: <quái> (<đòn>)" từ player_hit cuối + mẹo theo nguyên nhân (assets/data/meo.json).
func test_ket_qua_bi_ha_boi(t: Object) -> bool:
	var hit := {"source": "dan", "owner_kind": "qua_khoi", "attack": ""}
	t.eq(RunOverlay.killer_text(hit), "%s (%s)" % [UiKit.monster_name("qua_khoi"), UiKit.tr_or("nguon.dan", "đạn")], "đạn Quạ Khói")
	var dash := {"source": "huc", "owner_kind": "loc_lua", "attack": "huc"}
	t.check(RunOverlay.killer_text(dash).find(UiKit.monster_name("loc_lua")) >= 0, "Lốc Lửa (húc): %s" % RunOverlay.killer_text(dash))
	t.check(RunOverlay.killer_text({"source": "cham:loc_lua"}).find(UiKit.monster_name("loc_lua")) >= 0, "chạm thân → tên quái")
	for h: Dictionary in [hit, dash, {"source": "gai"}, {"source": "cham:loc_lua"}, {"source": "dan", "owner_kind": "yeu_khoi_binh", "attack": "song_khoi"}]:
		t.check(RunOverlay.tip_for(h, 3) != "", "có mẹo cho %s" % h)
	t.check(RunOverlay.tip_for(hit, 0) != RunOverlay.tip_for(dash, 0), "mẹo khác nhau theo nguyên nhân")
	# Chết thật → bảng Kết quả có dòng Bị hạ bởi
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(8, {}))
	rc.override_source = StandStill.new()
	var ov := rc.get_node("Overlay") as RunOverlay
	rc.world.player.hp = 1
	for i in 3600:
		_frame(rc)
		if rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE:
			rc.submit_decision(RunDecision.REVIVE, "no")
		if rc.world.is_over():
			break
	t.check(rc.world.is_over() and rc.world.result == "thua", "đứng yên máu 1 → thua")
	t.eq(ov.screen_name(), "ket_qua", "màn Kết quả")
	var texts := PackedStringArray()
	for n in ov.find_children("*", "Label", true, false):
		texts.append((n as Label).text)
	var joined := " | ".join(texts)
	# Fork: nhân vật là Gióng → dòng thua dùng khóa ui.ket_qua.bi_can ("Bị cản bởi") thay cho bi_ha của Long Quân.
	t.check(joined.find(UiKit.trf("ui.ket_qua.bi_can", "Bị cản bởi: %s", [""]).strip_edges()) >= 0, "có dòng Bị cản bởi: %s" % joined)
	_free_run(t, rc)
	return true


## Hết lát cắt M1 (docs/08 §1: phòng 1–10): vào phòng 11 → bỏ lượt + Kết quả "QUA PHÒNG 10"; `slice_end_room = 0` thì chơi tiếp.
func test_het_lat_cat_phong_10(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	# Như main.gd::_make_header: `cai_dat_luat.het_sau` = slice_end_room → lõi hết lượt `het_lat_cat` ở phòng 10 (A, C2 lượt 3).
	var h := _header(6, {"bat_tu": true, "phong_dau": 10})
	h["cai_dat_luat"]["het_sau"] = RunOverlay.SLICE_END_DEFAULT
	rc.start_new(h)
	var ov := rc.get_node("Overlay") as RunOverlay
	t.eq(ov.slice_end_room, 10, "mặc định hết sau phòng 10")
	rc.override_source = DemoPilot.new()
	for i in 60 * 600:   # fork: trùm phụ chương 5 dày máu theo hệ số 2,4 — pilot cần tới ~600 s (đo thực tế ở test_thu_tich)
		_frame(rc)
		if rc.world.is_over() or ov.is_slice_done():
			break
	# Hạ Thuồng Luồng ở phòng 10 (GĐMT / nc lượt 3): khoảnh khắc hạ trùm BOSS_CEREMONY_S trên nền phòng 10 rồi mới bỏ lượt + Kết quả —
	# không đi bộ sang phòng 11. Trong lúc chờ: chưa có bảng, màn chọn thẻ của trùm phụ không mở, triện TRỪ YÊU đang hiện.
	var wv := rc.get_node("WorldView") as WorldView
	t.check(ov.ceremony_left() > 0.0, "hạ trùm phòng 10 → chờ khoảnh khắc hạ trùm (%.2f s)" % ov.ceremony_left())
	var saw_stamp := false
	for i in 60 * 4:
		if rc.world.is_over() and ov.ceremony_left() <= 0.0:
			break
		_frame(rc)
		saw_stamp = saw_stamp or wv.boss_stamp_visible()
		if ov.ceremony_left() > 0.0:
			t.check(ov.card_pick._cards.is_empty() and ov.screen_name() != "ket_qua" and rc.world.state.room_index == 10,
				"đang khoảnh khắc: không thẻ, chưa Kết quả, vẫn phòng 10")
	# call_deferred của _end_slice cần một vòng idle: headless gọi tay.
	if not rc.world.is_over() and ov.is_slice_done():
		ov._end_slice()
		_frame(rc)
	t.check(saw_stamp, "triện TRỪ YÊU đã hiện trước bảng")
	t.check(ov.is_slice_done(), "hết lát cắt (phòng %d)" % rc.world.state.room_index)
	t.eq(rc.world.state.room_index, 10, "Kết quả trên nền phòng trùm (không sang phòng 11)")
	t.check(rc.world.is_over(), "lượt kết thúc")
	t.eq(ov.screen_name(), "ket_qua", "hiện Kết quả")
	var title := ""
	for n in ov.find_children("*", "Label", true, false):
		if (n as Label).text.find("10") >= 0 and title == "":
			title = (n as Label).text
	t.check(title != "", "tiêu đề nhắc phòng 10: %s" % title)
	_free_run(t, rc)
	return true


## Thanh máu trùm (05 §3): hiện khi có trùm sống, đè hàng tường 0; vạch ngưỡng pha; dải tên trùm khi xuất hiện.
func test_thanh_mau_trum(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(2))
	var hud := rc.get_node("HUD") as Hud
	_frame(rc)
	t.check(hud.current_boss() == null, "phòng thường: không có thanh máu trùm")
	var sc := Showcase.new()
	sc.rc = rc
	var b := sc._fake_boss(rc.world)
	_frame(rc)
	t.check(hud.current_boss() == b, "trùm giả → thanh máu trùm")
	t.check(hud.banner_text().find(UiKit.monster_name(b.kind).to_upper()) >= 0, "dải tên trùm: '%s'" % hud.banner_text())
	t.eq(Array(Hud.boss_marks(b)), [0.5], "vạch theo ngưỡng pha của trùm")
	b.phase_thresholds = PackedFloat32Array()
	t.eq(Hud.boss_marks(b).size(), 0, "trùm một pha → không vạch")
	b.alive = false
	_frame(rc)
	t.check(hud.current_boss() == null, "trùm chết → ẩn thanh")
	sc.free()
	_free_run(t, rc)
	return true


## Chuỗi đốt (ChainView): rồng Hóa Rồng 4 đốt + trùm ghép mảnh được gom để vẽ; cột 16 hướng đúng quy ước luồng D.
func test_chuoi_dot_ve(t: Object) -> bool:
	t.eq(ChainView.dir_column(Vector2.RIGHT), 0, "phải = cột 0")
	t.eq(ChainView.dir_column(Vector2.DOWN), 4, "xuống = cột 4 (chiều kim đồng hồ màn hình)")
	t.eq(ChainView.dir_column(Vector2.LEFT), 8, "trái = cột 8")
	t.eq(ChainView.dir_column(Vector2.UP), 12, "lên = cột 12")
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(9, {"bat_tu": true, "long_khi": 100}))
	var src := StandStill.new()
	src.ult_at = rc.world.step_index + 2
	rc.override_source = src
	var wv := rc.get_node("WorldView") as WorldView
	var saw_dragon := false
	for i in 30:
		_frame(rc)
		if rc.world.player.state == Player.State.DRAGON:
			saw_dragon = true
			break
	t.check(saw_dragon, "Hóa Rồng bắt đầu")
	t.check(wv._chains.drawn_count() >= rc.world.player.dragon_chain.size(), "vẽ đủ đốt rồng (+ quầng): %d" % wv._chains.drawn_count())
	t.check(not wv._player.visible, "Long Quân ẩn khi thành rồng")
	t.check(wv.juice.dark_left > 0.0, "tối màn khi bắt đầu")
	wv.juice.update(Juice.DRAGON_SHAKE_DELAY + 0.02)
	t.eq(wv.juice.last_level, Juice.Level.VUA, "Hóa Rồng rung mức VỪA (sau màn tối 0,1 s)")
	_free_run(t, rc)
	return true


## Rung theo mức + khựng (02 §12): chí mạng nhẹ + khựng 40 ms, trúng đòn mạnh + viền đỏ, trùm chết chậm thời gian + chớp trắng.
## Rung màn = 0 (Cài đặt) thì không rung.
func test_juice_muc(t: Object) -> bool:
	var j := Juice.new(null)
	j.react({"type": Events.ENEMY_HIT, "crit": true})
	t.eq(j.last_level, -1, "chí mạng → chỉ khựng 40 ms, không rung (02 §12)")
	j.react({"type": Events.PLAYER_HIT})
	t.eq(j.last_level, Juice.Level.MANH, "trúng đòn → rung MẠNH")
	t.check(j.red_edge_left > 0.0, "viền đỏ khi trúng đòn")
	var sub := Juice.new(null)
	sub.react({"type": Events.ENEMY_KILLED, "sub_boss": true, "boss": true})
	sub.react({"type": Events.BOSS_DEFEATED, "sub_boss": true})
	t.eq(sub.last_level, Juice.Level.VUA, "trùm phụ chết → rung 2 px (dòng 'Hạ quái' 02 §12)")
	t.check(sub.white_left > 0.0, "trùm phụ chết → chớp trắng (khoảnh khắc hạ trùm, GĐMT / nc lượt 3)")
	j.react({"type": Events.BOSS_DEFEATED, "sub_boss": false})
	t.eq(j.last_level, Juice.Level.TRUM, "trùm chính chết → rung TRÙM")
	t.check(j.white_left > 0.0, "chớp trắng khi trùm chính chết")
	var app := Juice.new(null)
	app.react({"type": Events.BOSS_APPEARED})
	t.eq(app.last_level, -1, "trùm xuất hiện không rung (ngoài bảng 02 §12)")
	j.update(0.016)
	t.check(j.offset.length() <= 4.0 + 0.01, "biên độ rung ≤ 4 px")
	var still := Juice.new(null)
	still.shake_scale = 0.0
	still.react({"type": Events.PLAYER_HIT})
	still.update(0.016)
	t.eq(still.offset, Vector2.ZERO, "Rung màn 0% → không rung")
	var nd := Juice.new(null)
	for i in 30:
		nd.update(0.05, 0.1)
	t.check(nd.near_death_k > 0.5, "máu 10% → đỏ viền cận chết")
	for i in 30:
		nd.update(0.05, 0.9)
	t.check(nd.near_death_k < 0.01, "hồi máu → tắt cận chết")
	return true


## Hạt (06 §6): trần 300 hạt toàn màn — 40 lần nổ × 40 hạt dồn trong 0,1 s (1.600 hạt, pool 32 nút) chạm đúng trần, không vượt;
## nút đã hết đời được dùng lại trước (review F M1: pool cũ 24 nút ghi đè nút sống nên trần không được thử thật).
func test_hat_co_tran(t: Object) -> bool:
	var fx := FxView.new()
	fx.setup({}, true)
	var total := 0
	for i in 40:
		total += fx.burst(Vector2(100, 100), [Color.WHITE], 40)
		fx._process(0.1 / 40.0)
	t.eq(total, FxView.PARTICLE_CAP, "nổ dồn: tổng hạt đã nổ = đúng trần 300")
	t.check(fx.alive_particles() <= FxView.PARTICLE_CAP, "hạt sống ≤ 300 (%d)" % fx.alive_particles())
	t.check(FxView.PARTICLE_POOL * 40 > FxView.PARTICLE_CAP, "pool đủ lớn để trần thật sự bị chạm")
	t.check(fx.drawn_particles() <= FxView.PARTICLE_CAP and fx.drawn_particles() == fx.alive_particles(),
		"hạt vẽ = hạt đếm ≤ 300 (%d / %d)" % [fx.drawn_particles(), fx.alive_particles()])
	# Một draw call cho mọi hạt (review M1 F mục 2): một MultiMeshInstance2D, không còn nút CPUParticles2D mỗi lần nổ.
	var mmi := 0
	var cpu := 0
	for c in fx.get_children():
		mmi += 1 if c is MultiMeshInstance2D else 0
		cpu += 1 if c is CPUParticles2D else 0
	t.eq(mmi, 1, "hạt vẽ bằng đúng một MultiMesh")
	t.eq(cpu, 0, "không còn nút CPUParticles2D")
	for i in 40:
		fx._process(0.05)
	t.eq(fx.alive_particles(), 0, "hết đời → không còn hạt sống")
	t.eq(fx.drawn_particles(), 0, "hết đời → MultiMesh trống")
	t.eq(fx.burst(Vector2(100, 100), [Color.WHITE], 9), 9, "sau đó nổ lại bình thường")
	fx.free()
	return true


## Khóa dịch M1 (05 §9): tên + mô tả Song Kỹ / Thần khí, tên 6 quái chương 1 + Thuồng Luồng, chữ màn Miếu / Kết quả / gợi ý.
func test_khoa_dich_m1(t: Object) -> bool:
	var f := FileAccess.open("res://localization/chuoi.csv", FileAccess.READ)
	if f == null:
		t.check(false, "có chuoi.csv")
		return true
	f.get_csv_line()
	var keys := {}
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() >= 3 and row[0] != "":
			keys[row[0]] = row
	for id: String in ["sk_kim_thuy", "sk_thuy_moc", "sk_moc_hoa", "sk_hoa_tho", "sk_tho_kim"]:
		t.check(keys.has("sk.%s.ten" % id) and keys.has("sk.%s.mo_ta" % id), "Song Kỹ %s" % id)
	for id: String in ["tk_trong_dong", "tk_vay_rong", "tk_chieng_dong", "tk_long_chim_lac", "tk_ngoc_bien"]:
		t.check(keys.has("tk.%s.ten" % id) and keys.has("tk.%s.mo_ta" % id), "Thần khí %s" % id)
	for k: String in ["loc_lua", "bu_nhin_rom", "rom_chay", "chau_chau_lua", "qua_khoi", "moi_dat", "chau_chau_chua", "yeu_khoi_binh"]:
		t.check(keys.has("quai.%s.ten" % k), "tên quái %s" % k)
	for k: String in ["ui.mieu.tieu_de", "ui.mieu.hoi_mau", "ui.ket_qua.qua_phong", "ui.ket_qua.vo_so", "ui.goi_y.hoa_rong",
			"ui.thong_bao.than_khi", "ui.chon_the.song_ky", "ui.tam_dung.ky_nang"]:
		t.check(keys.has(k), "khóa %s" % k)
	var rules := RulesData.get_default()
	for id: String in rules.relics:
		t.check(keys.has("tk.%s.ten" % id), "Thần khí trong data có tên: %s" % id)
	for id: String in rules.twins:
		t.check(keys.has("sk.%s.ten" % id), "Song Kỹ trong data có tên: %s" % id)
	return true


## Hộ vệ kỹ năng (review F M1 mục 1): lượt có Rắn Nước ×2 + Chim Lạc Lửa → GuardView gom đủ mảnh để vẽ từ `skill_effects.visuals`.
func test_ho_ve_ky_nang(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(12, {"bat_tu": true, "ky_nang": "thuy_ran_nuoc,thuy_ran_nuoc,hoa_chim_lac"}))
	rc.override_source = StandStill.new()
	var wv := rc.get_node("WorldView") as WorldView
	for i in 90:
		_frame(rc)
	var ids := wv._guards.drawn_ids()
	var snakes := 0
	for id in ids:
		if id == "thuy_ran_nuoc":
			snakes += 1
	t.check(snakes >= 1 and snakes <= 2, "vẽ 1–2 rắn nước quanh người (%d)" % snakes)
	t.check(ids.has("hoa_chim_lac"), "vẽ chim Lạc lửa: %s" % ids)
	_free_run(t, rc)
	return true


## Mô tả thẻ lấy số từ data (05 §9, review F M1 mục 2): mọi kỹ năng ra thẻ ở M1 + 2 Thần khí — sau khi định dạng không còn "{",
## và có đúng số của `tham_so` (phần trăm × 100, dấu phẩy thập phân ở tiếng Việt).
func test_mo_ta_theo_data(t: Object) -> bool:
	var rules := RulesData.get_default()
	var old := TranslationServer.get_locale()
	TranslationServer.set_locale("vi")
	for id: String in rules.skills:
		var row: Dictionary = rules.skills[id]
		if float(row.get("trong_so", 1.0)) <= 0.0:
			continue
		var d := UiKit.skill_desc(id, rules)
		t.check(d != "" and d.find("{") < 0, "mô tả %s đã thay đủ tham số: %s" % [id, d])
	for id: String in rules.relics:
		var d2 := UiKit.skill_desc(id, rules)
		t.check(d2.find("{") < 0, "mô tả Thần khí %s: %s" % [id, d2])
	var da := UiKit.skill_desc("kim_da_tia", rules)
	var hs := float((rules.skills["kim_da_tia"]["tham_so"] as Dictionary)["he_so_st"])
	t.check(da.find(UiKit._fmt_num(hs, false, true)) >= 0, "Đa Tia ghi đúng ×%s của data: %s" % [hs, da])
	var ne: Array = (rules.skills["thuy_ne_don"]["tham_so"] as Dictionary)["ti_le"]
	var dn := UiKit.skill_desc("thuy_ne_don", rules)
	t.check(dn.find(UiKit._fmt_num(ne[0], true, true)) >= 0 and dn.find(UiKit._fmt_num(ne[1], true, true)) >= 0,
		"Thủy Độn ghi cả hai lần chồng %s: %s" % [ne, dn])
	t.eq(UiKit.format_params("{a%} · {b} · {c%[1]}", {"a": 0.085, "b": 2.5, "c": [0.2, 0.35]}), "8,5% · 2,5 · 35%", "định dạng vi")
	TranslationServer.set_locale(old)
	return true


## Số sát thương (review F M1 mục 8): tối đa 4 số sống cho một quái, dùng lại ô cũ của chính quái đó; số chí mạng phông vector có viền.
func test_so_gioi_han_moi_quai(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(3))
	var wv := rc.get_node("WorldView") as WorldView
	_frame(rc)
	var slots := {}
	for i in 12:
		slots[wv._popup(str(10 + i), Vector2(128, 200), "thuong", 77)] = true
		wv._update_popups(0.01)
	t.check(wv.popups_alive_for(77) <= WorldView.POPUP_PER_UID, "≤ 4 số sống cho một quái (%d)" % wv.popups_alive_for(77))
	t.check(slots.size() <= WorldView.POPUP_PER_UID + 1, "dùng lại ô cũ của chính quái đó (%d ô)" % slots.size())
	var l: Label = wv._popup_labels[wv._popup("99", Vector2(60, 200), "chi_mang", 5)]
	t.check(l.label_settings != null and l.label_settings.outline_size >= 3, "số chí mạng có viền mực (MSDF)")
	# Gom lô vẽ (review M1 F mục 2): Label chỉ giữ dữ liệu (ẩn), một nút SoNoi vẽ mọi số theo lượt kiểu → viền → chữ.
	wv._popup("Cháy", Vector2(160, 200), "vang", 6)
	wv._popup("7", Vector2(200, 200), "thuong", 8)
	var drawn_by_label := 0
	for lb in wv._popup_labels:
		drawn_by_label += 1 if lb.visible else 0
	t.eq(drawn_by_label, 0, "không Label số nào tự vẽ")
	t.check(wv._popups.get_node_or_null("SoNoi") is Node2D, "có nút SoNoi vẽ gom")
	t.eq(Array(WorldView.POPUP_KINDS), ["thuong", "vang", "ne", "chi_mang"], "lượt kiểu: thường → vàng → ngọc \"Né!\" → chí mạng (mộc dưới số trắng)")
	_free_run(t, rc)
	return true


## Giấy và đạn địch (review M1 F mục 5): giấy nhân tối nhất ~18% ở góc (MIN_MUL khớp uniform của shader) nên đạn địch phải nằm ở
## CanvasLayer trên giấy, dưới HUD; lớp đạn chép biến đổi của WorldView (độ lệch phòng + rung).
func test_dan_dich_tren_giay(t: Object) -> bool:
	var code := PaperOverlay.SHADER_CODE
	var vals := {}
	for nm: String in ["do_dom", "do_hat", "do_xo", "toi_mep"]:
		var i := code.find("uniform float %s = " % nm)
		t.check(i >= 0, "shader có uniform %s" % nm)
		if i >= 0:
			var st := i + ("uniform float %s = " % nm).length()
			vals[nm] = code.substr(st, code.find(";", st) - st).to_float()
	if vals.size() == 4:
		var m := (1.0 - float(vals["do_dom"]) - float(vals["do_hat"]) - float(vals["do_xo"])) * (1.0 - float(vals["toi_mep"]))
		t.near(PaperOverlay.MIN_MUL, m, 0.0005, "MIN_MUL khớp shader (%.3f)" % m)
	t.check(PaperOverlay.MIN_MUL < 0.85, "giấy tối tới ~18% ở góc — không được nằm trên đạn")
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(3))
	var wv := rc.get_node("WorldView") as WorldView
	_frame(rc)
	var eb := wv._enemy_bullets
	var cl := eb.get_parent() as CanvasLayer
	t.check(cl != null, "đạn địch nằm trong CanvasLayer riêng")
	if cl != null:
		t.check(cl.layer > PaperOverlay.LAYER, "lớp đạn (%d) trên giấy (%d)" % [cl.layer, PaperOverlay.LAYER])
		var hud := rc.get_node_or_null("HUD") as CanvasLayer
		if hud != null:
			t.check(cl.layer < hud.layer, "lớp đạn (%d) dưới HUD (%d)" % [cl.layer, hud.layer])
		wv._process(1.0 / 60.0)
		t.check(cl.transform.origin.is_equal_approx(wv.get_global_transform().origin), "lớp đạn theo độ lệch phòng + rung: %s / %s" % [
			cl.transform.origin, wv.get_global_transform().origin])
	_free_run(t, rc)
	return true


## Nhìn xuyên (review M1 F mục 3): quái đứng sau mảnh đạo cụ (mảnh có y_sap lớn hơn chân quái) bị che ≥ 30% → có bản viền son vẽ
## trên mảnh; ra khỏi chỗ che thì tắt.
func test_quai_sau_dao_cu_nhin_xuyen(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(3))
	var wv := rc.get_node("WorldView") as WorldView
	_frame(rc)
	var w := rc.world
	var best := -1
	for i in wv._pieces.size():
		var r: Rect2 = wv._piece_rects[i]
		if r.size.x >= 24.0 and r.size.y >= 24.0 and r.position.y > 24.0 and (best < 0 or r.get_area() > wv._piece_rects[best].get_area()):
			best = i
	t.check(best >= 0, "phòng đầu có mảnh đạo cụ đủ lớn (%d mảnh)" % wv._pieces.size())
	if best < 0:
		_free_run(t, rc)
		return true
	w.enemies.clear()
	w.room.cleared = true
	w.room.card_delay_steps = -1
	var pr: Rect2 = wv._piece_rects[best]
	var ys: float = wv._pieces[best].position.y
	var e := Spawner.make_enemy(w, "loc_lua", Vector2(pr.get_center().x, minf(ys - 6.0, pr.end.y - 6.0)), false)
	e.spawn_steps = 0
	e.hp = 1.0e9
	e.hp_max = 1.0e9
	e.speed = 0.0
	w.add_enemy(e)
	wv._update_enemies(w, 0.0)
	var s := wv._enemy_sprites[0]
	# Chân sprite (khóa xếp y) ngay trên y_sap của mảnh → mảnh đứng trước quái.
	e.pos.y += (ys - 3.0) - s.position.y
	wv._update_enemies(w, 0.0)
	wv._update_pieces(w)
	wv._update_see_through()
	var cov := wv.piece_cover(s)
	t.check(cov >= WorldView.XUYEN_RATIO, "quái đặt sau mảnh bị che ≥ 30%% (%.2f)" % cov)
	t.eq(wv.see_through_count(), 1, "có một bản nhìn xuyên")
	if wv.see_through_count() > 0:
		var g := wv._xuyen[0]
		t.check(g.position.is_equal_approx(s.position) and g.frame == s.frame and g.texture == s.texture, "bản nhìn xuyên chép đúng khung quái")
		t.check(g.get_parent().get_index() > wv._entities.get_index(), "lớp nhìn xuyên vẽ trên Entities (trên mảnh)")
	e.pos = Vector2(pr.get_center().x, pr.position.y - 60.0)
	wv._update_enemies(w, 0.0)
	wv._update_pieces(w)
	wv._update_see_through()
	t.check(wv.piece_cover(s) < WorldView.XUYEN_RATIO or wv.see_through_count() == 1, "ra khỏi chỗ che: nhất quán")
	if wv.piece_cover(s) < WorldView.XUYEN_RATIO:
		t.eq(wv.see_through_count(), 0, "không bị che → tắt nhìn xuyên")
	_free_run(t, rc)
	return true


## Nhũ vàng ≤ 5% màn (06 §0.2): nổ hàng `than` tối đa 2 cùng lúc (cái thứ 3 hạ xuống hàng nghệ), scale bị kẹp; số pixel nhũ tối đa
## của một khung `fx/no.png` × scale² × 2 ≤ 5% của 270 × 480.
func test_nhu_vang_5_phan_tram(t: Object) -> bool:
	var fx := FxView.new()
	var frames: Dictionary = UiKit.frames()
	fx.setup(frames, false)
	if not fx.has_sheet("no"):
		t.check(false, "có fx/no.png")
		fx.free()
		return true
	for i in 4:
		fx.play("no", Vector2(50 * i, 100), "than", 0.0, 3.0)
	t.eq(fx.nhu_count(), FxView.NHU_MAX, "chỉ %d nổ nhũ cùng lúc" % FxView.NHU_MAX)
	for a in fx._anims:
		if bool(a["nhu"]):
			t.check(float(a["scale"]) <= FxView.NHU_SCALE_MAX + 0.001, "scale nổ nhũ bị kẹp")
	var img := (load("res://assets/fx/no.png") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var meta: Dictionary = frames.get("fx/no.png", {})
	var kp := UiKit.khung_px(meta)
	var cols := int(meta.get("cot", 6))
	var anims: Dictionary = meta.get("hoat_canh", {})
	var best := 0
	for f: Variant in anims.get("than", []):
		var c := int(f)
		var x0 := (c % cols) * kp.x
		var y0 := (c / cols) * kp.y
		var n := 0
		for y in range(y0, y0 + kp.y, 2):
			for x in range(x0, x0 + kp.x, 2):
				var p := img.get_pixel(x, y)
				if p.a > 0.5 and (_near(p, UiKit.NHU) or _near(p, UiKit.NHU_SANG)):
					n += 4
		best = maxi(best, n)
	var k := UiKit.ti_le(meta)
	var area := float(best) * k * k * FxView.NHU_SCALE_MAX * FxView.NHU_SCALE_MAX * FxView.NHU_MAX
	t.check(best > 0, "đếm được pixel nhũ trong hàng than (%d)" % best)
	t.check(area <= 0.05 * 270.0 * 480.0, "nhũ tối đa %.0f px² ≤ 5%% màn (%.0f)" % [area, 0.05 * 270.0 * 480.0])
	fx.free()
	return true


## Gom lô theo tờ (review M1 F, Hóa Rồng 65 draw call): hoạt cảnh thêm xen kẽ vet/song/no/trung vẫn được vẽ thành từng khối liền
## theo tờ — mỗi tờ đổi đúng một lần; DRAW_ORDER phủ mọi tờ trong SHEETS (không tờ nào bị bỏ không vẽ).
func test_fx_gom_theo_to(t: Object) -> bool:
	for k: String in FxView.SHEETS:
		t.check(FxView.DRAW_ORDER.has(k), "DRAW_ORDER có tờ %s" % k)
	var fx := FxView.new()
	fx.setup(UiKit.frames(), false)
	var keys: Array[String] = []
	var order: Array[String] = ["vet", "song", "vet", "no", "trung", "vet", "song", "trung", "no", "vet"]
	for k in order:
		if fx.has_sheet(k) and fx.play(k, Vector2(100, 100)):
			keys.append(k)
	var seq := fx.draw_sequence()
	t.eq(seq.size(), keys.size(), "vẽ đủ mọi hoạt cảnh (%d)" % keys.size())
	var switches := 0
	for i in range(1, seq.size()):
		if seq[i] != seq[i - 1]:
			switches += 1
	var distinct := {}
	for k in keys:
		distinct[k] = true
	t.eq(switches, maxi(0, distinct.size() - 1), "mỗi tờ một khối liền (đổi tờ %d lần)" % switches)
	fx.free()
	return true


## Mô tả thẻ không lẻ một chữ ở dòng cuối (review M1 F: Chí Mạng "…sát thương chí / mạng") — mọi kỹ năng, tiếng Việt, cỡ/bề rộng thật.
func test_mo_ta_the_khong_le_chu(t: Object) -> bool:
	var loc := TranslationServer.get_locale()
	TranslationServer.set_locale("vi")
	var rules := RulesData.get_default()
	var checked := 0
	for id: String in rules.skills:
		var card := CardPick.make_card(id, null)
		var desc := card.get_node_or_null("MoTa") as Label
		if desc != null and desc.text != "":
			var fs := desc.get_theme_font_size("font_size") if desc.has_theme_font_size_override("font_size") else 7
			# Đo hẹp 2 px như make_card (Label ngắt sớm hơn TextServer đo trần — Pixel 3 30/10 "…chặn đạn / địch").
			var lines := CardPick.wrap_lines(desc.text, fs, desc.size.x - 2.0)
			if lines.size() >= 2:
				var last := lines[lines.size() - 1]
				t.check(last.find(" ") >= 0 or last.find("\u00a0") >= 0, "%s: dòng cuối không lẻ một chữ (%s)" % [id, last])
			checked += 1
		card.free()
	t.check(checked > 10, "đã xét mô tả của %d kỹ năng" % checked)
	var cm := CardPick.no_widow(UiKit.skill_desc("tr_chi_mang", rules), 7, 140.0)
	t.check(cm.find("\nchí mạng") >= 0 or CardPick.wrap_lines(cm, 7, 140.0).size() < 2, "Chí Mạng: 'chí mạng' đi liền (%s)" % cm)
	TranslationServer.set_locale(loc)
	return true


static func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.24


## Nền phòng nướng sẵn (D2 → F.1–F.6): phòng 1 dùng `nen_phong/<map_id>/`, mảnh đạo cụ xếp theo y đủ số `manh[]`, mỗi ô vò sành có
## sprite; tờ HD vẽ ở scale ti_le; lượt nhân giấy có mặt; biểu tượng kỹ năng hiển thị 32 × 32.
func test_nen_phong_hd(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(4))
	var wv := rc.get_node("WorldView") as WorldView
	_frame(rc)
	var map_id := rc.world.room.map_id
	var pj := "res://assets/nen_phong/%s/phong.json" % map_id
	t.check(FileAccess.file_exists(pj), "phòng 1 (%s) có nền nướng sẵn" % map_id)
	if not FileAccess.file_exists(pj):
		_free_run(t, rc)
		return true
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pj))
	t.check(wv.uses_baked_room(), "WorldView dùng nền HD (không tile pixel)")
	t.check(wv._bg.visible and wv._bg.texture != null, "Sprite nền có texture")
	t.near(wv._bg.scale.x, 0.25, 0.0001, "nền scale ti_le 0,25")
	t.eq(wv._bg.position, Vector2(-24, -64), "nền đặt tại goc (−24, −64)")
	var pieces := 0
	for n in wv._entities.get_children():
		if n is Sprite2D and (n as Sprite2D).region_enabled:
			pieces += 1
	t.eq(pieces, (meta.get("manh", []) as Array).size(), "đủ mảnh đạo cụ xếp theo y")
	var crates := 0
	for y in Grid.H:
		for x in Grid.W:
			if rc.world.grid.tile(Vector2i(x, y)) == Grid.CRATE:
				crates += 1
	var drawn := 0
	for c: Vector2i in wv._props:
		if str(wv._props[c]["kind"]) == "vo":
			drawn += 1
	t.eq(drawn, crates, "mỗi ô vò sành có sprite")
	t.near(wv._player.scale.x, 0.25, 0.0001, "Long Quân scale ti_le")
	t.check(wv.paper != null and wv.paper.rect != null, "có lượt nhân giấy toàn màn")
	t.eq(UiKit.cell_size(UiKit.SKILL_ICONS), Vector2(32, 32), "biểu tượng kỹ năng hiển thị 32 × 32")
	_free_run(t, rc)
	return true


## Lỗi tích hợp 19/10: lưới `n` vẽ thành khối TRẮNG — `_draw_floor` nạp `vat_the/luoi.png` ngay trong hàm vẽ rồi thả, texture bị giải
## phóng khi lệnh vẽ còn trỏ tới RID. `WorldView._load_tex` nay giữ tham chiếu: hai lần gọi trả cùng một đối tượng, nằm trong bộ đệm.
func test_texture_ve_tay_duoc_giu_tham_chieu(t: Object) -> bool:
	var a := WorldView._load_tex(WorldView.KEY_NET)
	var b := WorldView._load_tex(WorldView.KEY_NET)
	t.check(a != null, "nạp được vat_the/luoi.png")
	t.check(a == b, "cùng một texture (không nạp lại / không bị thả)")
	t.check(WorldView._tex_cache.has(WorldView.KEY_NET), "bộ đệm giữ tham chiếu texture lưới")
	return true
