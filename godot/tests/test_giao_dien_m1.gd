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
	t.eq(card.size, CardPick.CARD_SIZE, "thẻ 220 × 72")
	t.check(card.get_node_or_null("Icon") != null, "có biểu tượng kim_da_tia")
	t.eq((card.get_node("Ten") as Label).text, UiKit.skill_name("kim_da_tia"), "tên thẻ")
	t.check((card.get_node("MoTa") as Label).text != "", "có mô tả")
	var foot := card.get_node_or_null("Chan") as Label
	t.check(foot != null and foot.text.find("2/3") >= 0, "chân thẻ 'Lần 2/3' khi đã có 1 chồng: %s" % (foot.text if foot != null else "-"))
	card.free()
	var heal := CardPick.make_card(Skills.HEAL_CARD, rc.world)
	t.check(heal.get_node_or_null("Icon") != null, "thẻ Hồi 15% có biểu tượng the_hoi_mau")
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


## Kết quả khi thua (05 §4.8): "Bị hạ bởi: <quái> (<đòn>)" từ player_hit cuối + mẹo theo nguyên nhân (data/meo.json).
func test_ket_qua_bi_ha_boi(t: Object) -> bool:
	var hit := {"source": "dan", "owner_kind": "tom_binh", "attack": ""}
	t.eq(RunOverlay.killer_text(hit), "%s (%s)" % [UiKit.monster_name("tom_binh"), UiKit.tr_or("nguon.dan", "đạn")], "đạn Tôm Binh")
	var dash := {"source": "huc", "owner_kind": "ca_kiem", "attack": "huc"}
	t.check(RunOverlay.killer_text(dash).find(UiKit.monster_name("ca_kiem")) >= 0, "Cá Kiếm (húc): %s" % RunOverlay.killer_text(dash))
	t.check(RunOverlay.killer_text({"source": "cham:cua_da"}).find(UiKit.monster_name("cua_da")) >= 0, "chạm thân → tên quái")
	for h: Dictionary in [hit, dash, {"source": "gai"}, {"source": "cham:cua_da"}, {"source": "x", "owner_kind": "thuong_luong", "attack": "quay_duoi"}]:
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
	t.check(joined.find(UiKit.trf("ui.ket_qua.bi_ha", "Bị hạ bởi: %s", [""]).strip_edges()) >= 0, "có dòng Bị hạ bởi: %s" % joined)
	_free_run(t, rc)
	return true


## Hết lát cắt M1 (docs/08 §1: phòng 1–10): vào phòng 11 → bỏ lượt + Kết quả "QUA PHÒNG 10"; `slice_end_room = 0` thì chơi tiếp.
func test_het_lat_cat_phong_10(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(6, {"bat_tu": true, "phong_dau": 10}))
	var ov := rc.get_node("Overlay") as RunOverlay
	t.eq(ov.slice_end_room, 10, "mặc định hết sau phòng 10")
	rc.override_source = DemoPilot.new()
	for i in 60 * 240:
		_frame(rc)
		if rc.world.is_over() or ov.is_slice_done():
			break
	# call_deferred của _end_slice cần một vòng idle: headless gọi tay.
	if not rc.world.is_over() and ov.is_slice_done():
		ov._end_slice()
		_frame(rc)
	t.check(ov.is_slice_done(), "đã vào phòng 11 (phòng %d)" % rc.world.state.room_index)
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
	t.eq(wv.juice.last_level, Juice.Level.VUA, "Hóa Rồng rung mức VỪA")
	t.check(wv.juice.dark_left > 0.0, "tối màn khi bắt đầu")
	_free_run(t, rc)
	return true


## Rung theo mức + khựng (02 §12): chí mạng nhẹ + khựng 40 ms, trúng đòn mạnh + viền đỏ, trùm chết chậm thời gian + chớp trắng.
## Rung màn = 0 (Cài đặt) thì không rung.
func test_juice_muc(t: Object) -> bool:
	var j := Juice.new(null)
	j.react({"type": Events.ENEMY_HIT, "crit": true})
	t.eq(j.last_level, Juice.Level.NHE, "chí mạng → rung NHẸ")
	j.react({"type": Events.PLAYER_HIT})
	t.eq(j.last_level, Juice.Level.MANH, "trúng đòn → rung MẠNH")
	t.check(j.red_edge_left > 0.0, "viền đỏ khi trúng đòn")
	j.react({"type": Events.BOSS_DEFEATED})
	t.eq(j.last_level, Juice.Level.TRUM, "trùm chết → rung TRÙM")
	t.check(j.white_left > 0.0, "chớp trắng khi trùm chết")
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


## Hạt (06 §6): trần 300 hạt toàn màn — nổ dồn không vượt trần.
func test_hat_co_tran(t: Object) -> bool:
	var fx := FxView.new()
	fx.setup({}, true)
	var total := 0
	for i in 40:
		total += fx.burst(Vector2(100, 100), [Color.WHITE], 40)
	t.check(fx.alive_particles() <= FxView.PARTICLE_CAP, "hạt sống ≤ 300 (%d)" % fx.alive_particles())
	t.check(total > 0, "có nổ hạt")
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
	for k: String in ["tom_binh", "cua_da", "sua_lua", "ca_kiem", "oc_muon_hon", "oc_con", "thuong_luong"]:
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
