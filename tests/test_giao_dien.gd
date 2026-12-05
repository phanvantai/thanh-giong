extends RefCounted
## Test giao diện / view / meta (luồng F, M0b). Quy ước tests/run_tests.gd: hàm test_*(t) gọi t.check / t.eq, trả true ở cuối.
## Chạy headless: không vẽ, nhưng dựng được cây cảnh run.tscn và gọi _process của view bằng tay.

const MAIN_SCRIPT := "res://src/main.gd"
const FORBIDDEN: PackedStringArray = ["south china sea", "archero"]
const DT := 1.0 / 60.0


## Người lái chỉ điều khiển (DemoPilot), không tự quyết định — để quyết định đi qua giao diện.
class PilotNoDecide:
	extends InputSource
	var pilot := DemoPilot.new()

	func next_frame(world: World) -> InputFrame:
		return pilot.next_frame(world)


## Hồ sơ: đủ khóa 04 §8 (khớp tests/ho_so/trong.json), ghi/đọc lại, hỏng bản chính thì lấy .bak, reset.
func test_profile_luu_doc(t: Object) -> bool:
	var old_base := SaveIO.base_dir
	SaveIO.base_dir = "user://test_giao_dien/"
	Profile.reset()
	var d := Profile.data()
	t.eq(int(d["save_version"]), Profile.SAVE_VERSION, "save_version")
	var mau: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/ho_so/trong.json"))
	t.check(mau is Dictionary, "đọc được tests/ho_so/trong.json")
	if mau is Dictionary:
		for k: String in mau:
			if not k.begins_with("_"):
				t.check(d.has(k), "Profile.defaults() thiếu khóa '%s' của trong.json" % k)
		for k: String in d:
			t.check((mau as Dictionary).has(k), "trong.json thiếu khóa '%s' (F thêm khóa thì cập nhật mẫu)" % k)
	d["vo_so"] = 123
	Profile.set_setting("nhac", 0.25)
	t.check(FileAccess.file_exists(Profile.path()), "đã ghi ho_so.json")
	Profile.unload()
	t.eq(int(Profile.data()["vo_so"]), 123, "đọc lại vo_so")
	t.near(float(Profile.setting("nhac", 0.0)), 0.25, 0.0001, "đọc lại cài đặt nhạc")
	t.eq(float(Profile.setting("hieu_ung", 0.0)), 0.9, "khóa cài đặt thiếu được bù mặc định")
	# Ghi lần nữa để có .bak, rồi làm hỏng bản chính → đọc .bak
	Profile.save()
	var f := FileAccess.open(Profile.path(), FileAccess.WRITE)
	f.store_string("{hỏng")
	f.close()
	Profile.unload()
	t.eq(int(Profile.data()["vo_so"]), 123, "bản chính hỏng → đọc .bak")
	Profile.reset()
	t.eq(int(Profile.data()["vo_so"]), 0, "reset về hồ sơ trống")
	t.check(not FileAccess.file_exists(Profile.path()), "reset xóa file")
	var rp := Profile.run_profile()
	t.check(rp.has("mat_trong") and rp.has("vu_khi") and rp.has("ky_nang_mo"), "run_profile đủ 3 khóa tiêu đề lượt (07 §7)")
	Profile.unload()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_giao_dien"))
	SaveIO.base_dir = old_base
	return true


## Cờ dòng lệnh của main.gd (07 §9.5).
func test_co_dong_lenh(t: Object) -> bool:
	var scr := load(MAIN_SCRIPT) as GDScript
	t.check(scr != null and scr.can_instantiate(), "main.gd biên dịch được")
	if scr == null:
		return true
	var a: Dictionary = scr.call("parse_args", PackedStringArray(["--seed=5", "--tu-dong", "--anh=/tmp/x.png", "--kich-ban=res://a b.txt"]))
	t.eq(str(a.get("seed")), "5", "--seed")
	t.check(a.has("tu-dong") and str(a["tu-dong"]) == "", "--tu-dong không giá trị")
	t.eq(str(a.get("anh")), "/tmp/x.png", "--anh")
	t.eq(str(a.get("kich-ban")), "res://a b.txt", "--kich-ban giữ nguyên phần sau dấu =")
	return true


## Khóa dịch: mọi dòng chuoi.csv có đủ vi và en; mọi kỹ năng trong ky_nang.json có tên; khóa giao diện dùng trong code có mặt.
func test_khoa_dich(t: Object) -> bool:
	var f := FileAccess.open("res://localization/chuoi.csv", FileAccess.READ)
	t.check(f != null, "có localization/chuoi.csv")
	if f == null:
		return true
	var header := f.get_csv_line()
	t.eq(Array(header), ["keys", "vi", "en"], "tiêu đề csv")
	var keys := {}
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() < 3 or row[0] == "":
			continue
		keys[row[0]] = true
		t.check(row[1] != "" and row[2] != "", "khóa %s thiếu vi hoặc en" % row[0])
		# Chuỗi cấm (07 §9.1, 08 §4): mọi cột ngôn ngữ, không phân biệt hoa thường.
		for col in range(1, row.size()):
			for bad: String in FORBIDDEN:
				t.check(row[col].findn(bad) < 0, "chuỗi cấm '%s' trong %s (cột %d)" % [bad, row[0], col])
	for id: String in RulesData.get_default().skills:
		t.check(keys.has("kn.%s.ten" % id), "thiếu tên kỹ năng kn.%s.ten" % id)
	t.check(keys.has("kn.%s.ten" % Skills.HEAL_CARD), "thiếu tên thẻ hồi máu")
	for k: String in ["ui.hud.phong", "ui.chon_the.tieu_de", "ui.chon_the.doi", "ui.tam_dung.tiep_tuc", "ui.hoi_sinh.thoi",
			"ui.ket_qua.thua", "ui.ket_qua.choi_lai", "ui.kiem_chu.mau", "quai.loc_lua.ten"]:
		t.check(keys.has(k), "thiếu khóa %s" % k)
	for h: String in ["kim", "thuy", "moc", "hoa", "tho", "trung_tinh"]:
		t.check(keys.has("hanh." + h), "thiếu khóa hanh.%s" % h)
	return true


## Phông và theme (05 §8): nạp được, đủ dấu; phông số có ký tự HUD.
func test_phong_chu(t: Object) -> bool:
	var reg := UiKit.regular()
	var bold := UiKit.bold()
	var num := UiKit.number()
	t.check(reg != null and bold != null and num != null, "nạp được 3 phông")
	if reg != null:
		for ch: String in "Thủy Hỏa Ngư Tinh Lạc Long Quân Đầm":
			t.check(reg.has_char(ch.unicode_at(0)), "Be Vietnam Pro thiếu '%s'" % ch)
	if num != null:
		for ch: String in "0123456789/Né!":
			t.check(num.has_char(ch.unicode_at(0)), "phông số thiếu '%s'" % ch)
	var th := UiKit.theme()
	t.check(th.default_font == reg, "theme dùng Be Vietnam Pro")
	t.eq(th.default_font_size, 10, "cỡ chữ thường 10 px")
	UiKit.clear_cache()
	return true


## Băm chọn sàn khớp công thức Python `chung.bam_o` (seed 0) — vài giá trị tính tay.
func test_bam_san(t: Object) -> bool:
	t.eq(WorldView.floor_hash(0, 0), 0, "bam(0,0)")
	t.eq(WorldView.floor_hash(1, 0), 73856093, "bam(1,0)")
	t.eq(WorldView.floor_hash(0, 1), 19349663, "bam(0,1)")
	t.eq(WorldView.floor_hash(3, 5), ((3 * 73856093) ^ (5 * 19349663)) & 0x7FFFFFFF, "bam(3,5)")
	return true


## Dựng run.tscn trong cây (headless), chạy vài khung: view tạo đủ lớp, MultiMesh nhận đạn, HUD hiện số phòng, chọn thẻ qua UI.
func test_canh_luot(t: Object) -> bool:
	var tree := t as SceneTree
	t.check(tree != null, "run_tests là SceneTree")
	if tree == null:
		return true
	var ps := load("res://scenes/run.tscn") as PackedScene
	t.check(ps != null, "nạp được scenes/run.tscn")
	t.check(load("res://scenes/main.tscn") is PackedScene, "nạp được scenes/main.tscn")
	if ps == null:
		return true
	var rc := ps.instantiate() as RunController
	t.check(rc != null, "gốc run.tscn là RunController")
	if rc == null:
		return true
	rc.save_enabled = false
	rc.record_to_disk = false
	var wv := rc.get_node("WorldView") as WorldView
	wv.sound_enabled = false
	tree.root.add_child(rc)
	if not rc.is_node_ready():
		# run_tests.gd chạy trong SceneTree._init: cây chưa "ready" nên _ready chưa được gọi — gọi tay (con trước cha).
		for n: Node in [rc.get_node("WorldView"), rc.get_node("HUD"), rc.get_node("Overlay"), rc]:
			n.call("_ready")
	var st := RunState.new()
	st.seed_value = 42
	st.debug = {"bat_tu": true}
	rc.start_new(st.to_header())
	var hud := rc.get_node("HUD") as Hud
	var ov := rc.get_node("Overlay") as RunOverlay
	t.check(wv != null and hud != null and ov != null, "đủ WorldView / HUD / Overlay")
	rc.override_source = PilotNoDecide.new()
	var saw_card := false
	var max_drawn := 0
	for i in 3000:
		rc.advance(1.0 / 60.0)
		wv._process(1.0 / 60.0)
		hud._process(1.0 / 60.0)
		ov.card_pick._process(1.0 / 60.0)
		max_drawn = maxi(max_drawn, wv._drawn_enemies.size())
		if rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.CARD:
			saw_card = true
			t.check(ov.card_pick.visible, "màn chọn thẻ mở khi World chờ thẻ")
			t.eq(ov.screen_name(), "chon_the", "kiem man_hinh = chon_the")
			t.check(ov.card_pick.choose(0, true), "chọn thẻ qua UI → RunDecision")
			t.check(not rc.world.is_awaiting(), "World nhận quyết định")
			break
	t.check(max_drawn > 0, "WorldView vẽ quái")
	t.check(saw_card, "DemoPilot sạch phòng 1 trong 50 s và tới màn chọn thẻ")
	t.check(hud._room_label.text.find("1/") >= 0 or hud._room_label.text.find("2/") >= 0, "HUD hiện số phòng: '%s'" % hud._room_label.text)
	# MultiMesh nhận đúng số đạn địch
	var w := rc.world
	w.room.cleared = true
	w.room.card_delay_steps = -1
	for k in 40:
		w.spawn_enemy_bullet(Vector2(40 + k * 4, 100), Vector2.ZERO, [3.0, 4.0, 5.0][k % 3], 1.0, k % 2)
	wv._process(0.0)
	var drawn: int = wv._bullets._disc_mm.multimesh.visible_instance_count
	t.eq(drawn, w.enemy_bullets.count, "mỗi viên đạn địch một instance MultiMesh")
	# story 007 vòng 2: mỗi nhóm một atlas (đuôi, vầng lửa cáo, đĩa địch, đạn ta) — trước: 6 đĩa + 2 đuôi + 16 lao + 16 lao Sắt Nung
	t.check(wv._bullets.active_batches() <= 4, "số MultiMesh có đạn ≤ 4 (một atlas mỗi nhóm)")
	tree.root.remove_child(rc)
	rc.free()
	UiKit.clear_cache()
	return true


# =====================================================================================================
# Luồng giao diện của lượt (07 §13.3): chống chạm nhầm, đổi thẻ, tạm dừng / bỏ lượt, hồi sinh, mở lại lượt chờ hồi sinh,
# vùng chạm nút ≡, bố cục HUD, cửa nhô lên dải HUD, báo trước, ảnh chụp, ngôn ngữ, hồ sơ mẫu.
# =====================================================================================================

## Dựng run.tscn trong cây (headless) và gọi _ready bằng tay (run_tests chạy trong SceneTree._init). Chưa bắt đầu lượt.
func _make_run(t: Object) -> RunController:
	var tree := t as SceneTree
	var ps := load("res://scenes/run.tscn") as PackedScene
	if tree == null or ps == null:
		return null
	var rc := ps.instantiate() as RunController
	rc.save_enabled = false
	rc.record_to_disk = false
	(rc.get_node("WorldView") as WorldView).sound_enabled = false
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


func _header(seed_value: int) -> Dictionary:
	var st := RunState.new()
	st.seed_value = seed_value
	st.debug = {"bat_tu": true}
	return st.to_header()


## Một khung "có vẽ": RunController bước + view/HUD/lớp phủ chạy _process (headless không tự gọi).
func _frame(rc: RunController, dt: float = DT) -> void:
	rc.advance(dt)
	(rc.get_node("WorldView") as WorldView)._process(dt)
	(rc.get_node("HUD") as Hud)._process(dt)
	var ov := rc.get_node("Overlay") as RunOverlay
	ov._process(dt)
	ov.card_pick._process(dt)


## Chạy (DemoPilot lái, không tự quyết) tới màn chọn thẻ đầu tiên. Trả true nếu tới.
func _run_to_cards(rc: RunController) -> bool:
	rc.override_source = PilotNoDecide.new()
	for i in 3000:
		_frame(rc)
		if rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.CARD:
			return true
	return false


## Nút đang hiện có đúng chữ dưới `root` (lớp phủ). null nếu không có.
func _button(root: Node, text: String) -> Button:
	for n in root.find_children("*", "Button", true, false):
		var b := n as Button
		if b != null and b.visible and not b.is_queued_for_deletion() and (b.text == text or b.tooltip_text == text):
			return b
	return null


func _tr(key: String) -> String:
	return TranslationServer.translate(key)


## Chống chạm nhầm 0,3 s (05 §4.5): chạm thẻ trong lúc thẻ còn lật / mới hiện bị bỏ; hết thời gian thì chạm được.
## Nút Đổi (miễn phí) → `reroll "free"` → 3 thẻ mới, chống chạm nhầm bắt đầu lại.
func test_chon_the_chong_cham_nham_va_doi(t: Object) -> bool:
	var rc := _make_run(t)
	t.check(rc != null, "dựng được run.tscn")
	if rc == null:
		return true
	rc.start_new(_header(42))
	var ov := rc.get_node("Overlay") as RunOverlay
	var cp := ov.card_pick
	t.check(_run_to_cards(rc), "tới màn chọn thẻ")
	if not cp.visible:
		_free_run(t, rc)
		return true
	t.eq(cp.card_ids().size(), 3, "3 thẻ")
	t.check(cp.time_until_ready() > 0.0, "vừa mở: còn chống chạm nhầm")
	t.check(not cp.choose(0), "chạm thẻ trong 0,3 s đầu bị bỏ")
	t.check(rc.world.is_awaiting(), "World vẫn chờ thẻ sau chạm nhầm")
	var first := cp._cards[0]
	first.pressed.emit()   # chạm thật vào nút thẻ cũng đi qua chống chạm nhầm
	t.check(rc.world.is_awaiting() and cp.visible, "nút thẻ pressed lúc chưa hết chống chạm nhầm không chọn")
	t.eq(cp.card_index(first), 0, "card_index nhận ra nút thẻ")
	var stray := Button.new()
	t.eq(cp.card_index(stray), -1, "card_index của nút lạ = −1")
	stray.free()
	# Đổi thẻ miễn phí
	t.check(cp._reroll.visible and cp._reroll_value == "free", "nút Đổi hiện, giá trị free (lượt đổi miễn phí đầu)")
	var used := rc.world.state.rerolls_used
	for i in 40:   # 2 × 0,08 + 0,12 lật + 0,3 chống chạm nhầm = 0,58 s
		_frame(rc)
	t.eq(cp.time_until_ready(), 0.0, "sau 0,67 s hết chống chạm nhầm")
	cp._reroll.pressed.emit()
	t.eq(rc.world.state.rerolls_used, used + 1, "Đổi → World nhận reroll")
	t.check(rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.CARD, "sau Đổi vẫn chờ thẻ")
	t.check(cp.visible, "màn chọn thẻ hiện lại")
	t.eq(cp.card_ids().size(), 3, "3 thẻ mới")
	t.eq(Array(cp.card_ids()), Array(rc.world.awaiting_options), "thẻ trên màn = lựa chọn World đang chờ")
	t.check(cp.time_until_ready() > 0.0, "thẻ mới: chống chạm nhầm bắt đầu lại")
	t.check(not cp.choose(1), "chạm ngay sau Đổi bị bỏ")
	for i in 40:
		_frame(rc)
	t.check(cp.choose(1), "hết chống chạm nhầm → chọn được")
	t.check(not rc.world.is_awaiting() and not cp.visible, "chọn xong: World chạy tiếp, màn đóng")
	_free_run(t, rc)
	return true


## Tạm dừng (05 §4.7): Tiếp tục đóng bảng; Bỏ lượt cần hai lần chạm → Kết quả "bo".
func test_tam_dung_bo_luot(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(7))
	rc.override_source = PilotNoDecide.new()
	var ov := rc.get_node("Overlay") as RunOverlay
	for i in 30:
		_frame(rc)
	ov.open_pause()
	t.eq(ov.screen_name(), "tam_dung", "mở Tạm dừng")
	t.check(rc.paused, "RunController tạm dừng")
	var step0 := rc.world.step_index
	_frame(rc)
	t.eq(rc.world.step_index, step0, "tạm dừng: World không bước")
	var resume_btn := _button(ov, _tr("ui.tam_dung.tiep_tuc"))
	t.check(resume_btn != null, "có nút Tiếp tục")
	if resume_btn != null:
		resume_btn.pressed.emit()
	t.eq(ov.screen_name(), "phong", "Tiếp tục đóng bảng")
	t.check(not rc.paused, "Tiếp tục bỏ tạm dừng")
	ov.open_pause()
	var quit_btn := _button(ov, _tr("ui.tam_dung.bo_luot"))
	t.check(quit_btn != null, "có nút Bỏ lượt")
	if quit_btn == null:
		_free_run(t, rc)
		return true
	quit_btn.pressed.emit()
	t.check(not rc.world.is_over(), "chạm Bỏ lượt lần 1 chưa bỏ")
	t.eq(quit_btn.text, _tr("ui.tam_dung.bo_luot_chac"), "lần 1 đổi chữ thành xác nhận")
	t.eq(ov.screen_name(), "tam_dung", "vẫn ở Tạm dừng")
	quit_btn.pressed.emit()
	t.check(rc.world.is_over(), "chạm lần 2 → hết lượt")
	t.eq(rc.world.result, "bo", "kết quả 'bo'")
	t.eq(ov.screen_name(), "ket_qua", "hiện màn Kết quả")
	t.check(not rc.paused, "hết lượt không còn tạm dừng")
	_free_run(t, rc)
	return true


## Mở lại lượt lưu lúc đang chờ hồi sinh (05 §4.8, 04 §8, kịch bản chet_tat_app): vào thẳng bảng Hồi sinh?, view không vẽ phòng
## giả (lưới trống) mà vẽ nước dâng, Long Quân không nằm ở (0, 0); Thôi → Kết quả "thua". Hết quyền hồi sinh → Kết quả ngay.
func test_mo_lai_cho_hoi_sinh(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(11))
	var snap := rc.world.room_snapshot.duplicate(true)
	t.check(not snap.is_empty(), "có trạng thái đầu phòng")
	snap["cho_hoi_sinh"] = true
	_free_run(t, rc)
	# (a) còn quyền hồi sinh
	rc = _make_run(t)
	var wv := rc.get_node("WorldView") as WorldView
	var hud := rc.get_node("HUD") as Hud
	var ov := rc.get_node("Overlay") as RunOverlay
	rc.resume(snap.duplicate(true))
	_frame(rc)
	t.eq(ov.screen_name(), "hoi_sinh", "mở lại → bảng Hồi sinh?")
	t.check(WorldView.room_pending(rc.world), "World chưa dựng phòng")
	t.check(wv.is_showing_pending_room(), "view vẽ cảnh chưa có phòng (nước dâng), không vẽ lưới trống như phòng thật")
	t.check(wv._player.position != Vector2.ZERO, "Long Quân không vẽ ở (0, 0)")
	# lề 2 px: hình ×1,6 (D lượt 3) đặt chân thấp hơn tâm hitbox 20 logic (trước 17,5) — điểm hiện đầu phòng y 392 → chân 412
	t.check(Rect2(0, 0, WorldView.ROOM_W, WorldView.ROOM_H).grow(-2).has_point(wv._player.position), "Long Quân (chân) trong phòng: %s" % wv._player.position)
	t.check(not wv._door.visible, "không vẽ cửa")
	t.eq(hud.door_top_rect().size.y, 0.0, "không vẽ phần cửa trên dải HUD")
	t.check(not wv._telegraph.visible, "không vẽ báo trước")
	var thoi := _button(ov, _tr("ui.hoi_sinh.thoi"))
	t.check(thoi != null, "bảng Hồi sinh có nút Thôi")
	if thoi != null:
		thoi.pressed.emit()
		t.check(rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE, "Thôi chạm 1: chỉ hỏi lại, chưa bỏ")
		thoi.pressed.emit()
	t.check(rc.world.is_over() and rc.world.result == "thua", "Thôi (hai chạm) → thua")
	t.eq(ov.screen_name(), "ket_qua", "Thôi → màn Kết quả")
	_free_run(t, rc)
	# (b) đã dùng quyền hồi sinh trả phí → World.restore kết thúc lượt ngay; Kết quả trên nền nước dâng
	var snap2 := snap.duplicate(true)
	snap2["hoi_sinh_tra_phi_da_dung"] = true
	rc = _make_run(t)
	wv = rc.get_node("WorldView") as WorldView
	ov = rc.get_node("Overlay") as RunOverlay
	rc.resume(snap2)
	_frame(rc)
	t.check(rc.world.is_over(), "hết quyền hồi sinh → hết lượt ngay khi mở lại")
	t.eq(ov.screen_name(), "ket_qua", "→ màn Kết quả")
	t.check(wv.is_showing_pending_room() and wv._player.position != Vector2.ZERO, "nền sau Kết quả vẫn là cảnh nước dâng")
	_free_run(t, rc)
	# (c) hồi sinh từ bản lưu → phòng được dựng, view vẽ phòng thật
	rc = _make_run(t)
	wv = rc.get_node("WorldView") as WorldView
	rc.resume(snap.duplicate(true))
	_frame(rc)
	t.check(rc.submit_decision(RunDecision.REVIVE, "gem"), "hồi sinh (ngọc) được nhận")
	_frame(rc)
	t.check(not WorldView.room_pending(rc.world) and not wv.is_showing_pending_room(), "sau hồi sinh: vẽ phòng thật")
	t.check(wv._door.visible, "phòng thật có cửa")
	_free_run(t, rc)
	return true


## Chơi thử B 29/10 lỗi 1: bảng Hồi sinh? (và Kết quả) do trận mở nhận chạm tay ngay → cú chạm đúp Hóa Rồng đúng lúc chết bấm Thôi. Chạm
## tay thật mà ngón đặt xuống trước lúc bảng mở + PANEL_TAP_GUARD bị bỏ (World vẫn chờ Hồi sinh); chạm đúng nghĩa sau đó thì nhận. Bấm
## bằng mã (`pressed.emit()` không kèm lần nhấc ngón nào — kịch bản `nut`, test khác) vẫn đi thẳng.
func test_hoi_sinh_chong_cham_nham(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(11))
	var snap := rc.world.room_snapshot.duplicate(true)
	snap["cho_hoi_sinh"] = true
	_free_run(t, rc)
	rc = _make_run(t)
	var ov := rc.get_node("Overlay") as RunOverlay
	rc.resume(snap)
	_frame(rc)
	t.eq(ov.screen_name(), "hoi_sinh", "bảng Hồi sinh? mở")
	t.near(ov.panel_time_until_ready(), RunOverlay.PANEL_TAP_GUARD - DT, 0.02, "bảng vừa mở: còn ≈ PANEL_TAP_GUARD chống chạm nhầm")
	var thoi := _button(ov, _tr("ui.hoi_sinh.thoi"))
	t.check(thoi != null, "có nút Thôi")
	if thoi == null:
		_free_run(t, rc)
		return true
	# (a) cú thứ hai của chạm đúp: ngón đặt xuống ngay sau lúc bảng mở, nhấc lên 50 ms sau → bỏ
	var c := ov.clock()
	ov.tap_guard().simulate(Vector2(135, 330), c, c)
	thoi.pressed.emit()
	t.check(rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE, "chạm trong lúc chống chạm nhầm: World vẫn chờ Hồi sinh")
	t.eq(ov.screen_name(), "hoi_sinh", "chạm sớm không bấm Thôi")
	# (b) ngón đặt từ trước khi bảng mở, nhấc sau mốc → vẫn bỏ (ngón đặt trước mốc)
	for i in 40:
		_frame(rc)
	t.eq(ov.panel_time_until_ready(), 0.0, "hết chống chạm nhầm")
	ov.tap_guard().simulate(Vector2(135, 330), c, ov.clock())
	thoi.pressed.emit()
	t.eq(ov.screen_name(), "hoi_sinh", "ngón đặt trước mốc, giữ lâu: không bấm")
	# (c) chạm đúng nghĩa sau mốc → chạm 1 chỉ hỏi lại; cú thứ hai của chạm đúp (cách 0,1 s) không tính; chạm riêng sau đó → Kết quả
	var tp := thoi.get_global_rect().get_center()
	ov.tap_guard().simulate(tp, ov.clock() - 0.05, ov.clock())
	thoi.pressed.emit()
	t.eq(ov.screen_name(), "hoi_sinh", "chạm 1 vào Thôi: vẫn bảng Hồi sinh?")
	t.eq(ov.decline_text(), _tr("ui.hoi_sinh.thoi_chac"), "chạm 1: nút đổi chữ hỏi lại")
	for i in 6:
		_frame(rc)
	ov.tap_guard().simulate(tp, ov.clock() - 0.05, ov.clock())
	thoi.pressed.emit()
	t.eq(ov.screen_name(), "hoi_sinh", "cú thứ hai của chạm đúp (0,1 s): không bỏ hồi sinh")
	for i in 30:
		_frame(rc)
	ov.tap_guard().simulate(tp, ov.clock() - 0.05, ov.clock())
	thoi.pressed.emit()
	t.check(rc.world.is_over() and rc.world.result == "thua", "chạm 2 riêng (sau 0,6 s): Thôi → thua")
	t.eq(ov.screen_name(), "ket_qua", "→ Kết quả")
	t.check(ov.panel_time_until_ready() > 0.4, "Kết quả do trận mở cũng chống chạm nhầm")
	var went := [false]
	ov.village_requested.connect(func() -> void: went[0] = true)
	var ve := _button(ov, UiKit.tr_or("ui.ket_qua.ve_lang", "Về Làng"))
	t.check(ve != null, "Kết quả có nút Về Làng")
	if ve != null:
		ov.tap_guard().simulate(Vector2(135, 330), ov.clock(), ov.clock())
		ve.pressed.emit()
		t.check(not went[0], "chạm ngay lúc Kết quả mở: không về Làng")
		for i in 4:
			_frame(rc)
		ve.pressed.emit()   # bấm bằng mã (kịch bản `nut Về Làng`, không có lần nhấc ngón nào cùng khung) → nhận
		t.check(went[0], "bấm bằng mã: về Làng")
	_free_run(t, rc)
	return true


## Duyệt RC 30/10 N1: nút Thôi không nằm ở vùng giữa màn (nơi người chơi chạm đúp Hóa Rồng) — ở đáy màn, dưới tờ bảng, cách nút hồi sinh
## ≥ 60 px; quảng cáo / ngọc vẫn là nút lớn trong bảng. Hỏi lại quá DECLINE_WINDOW s thì về lại "Thôi" (phải hai chạm mới).
func test_hoi_sinh_thoi_o_day_man(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(11))
	var snap := rc.world.room_snapshot.duplicate(true)
	snap["cho_hoi_sinh"] = true
	_free_run(t, rc)
	rc = _make_run(t)
	var ov := rc.get_node("Overlay") as RunOverlay
	rc.resume(snap)
	_frame(rc)
	_frame(rc)
	var thoi := _button(ov, _tr("ui.hoi_sinh.thoi"))
	var gem := _button(ov, _tr("ui.hoi_sinh.ngoc"))
	t.check(thoi != null and gem != null, "có nút Thôi + nút 30 Ngọc")
	if thoi == null or gem == null:
		_free_run(t, rc)
		return true
	ov.call("_center_panel")   # (call_deferred lúc dựng — run_tests không chạy khung)
	var vp := UiKit.view_size(thoi)
	var tr_ := Rect2(thoi.position, thoi.size)   # con trực tiếp của lớp tối toàn màn
	var panel := ov.get("_panel") as Control
	var pr := Rect2(panel.position, panel.size)
	t.check(thoi.get_parent() != panel and not panel.is_ancestor_of(thoi), "Thôi nằm ngoài tờ bảng")
	t.check(tr_.position.y >= vp.y * 0.75, "Thôi ở 1/4 đáy màn (y %.0f / %.0f)" % [tr_.position.y, vp.y])
	t.check(tr_.position.y - pr.end.y >= 60.0, "Thôi cách tờ bảng (nút hồi sinh) ≥ 60 px (%.0f)" % (tr_.position.y - pr.end.y))
	t.check(tr_.end.y <= vp.y, "Thôi trong màn")
	t.check(panel.is_ancestor_of(gem) and gem.custom_minimum_size.x >= thoi.custom_minimum_size.x, "nút hồi sinh trong bảng, không nhỏ hơn Thôi")
	thoi.pressed.emit()
	t.eq(ov.decline_text(), _tr("ui.hoi_sinh.thoi_chac"), "chạm 1: hỏi lại")
	for i in roundi((RunOverlay.DECLINE_WINDOW + 0.2) / DT):
		_frame(rc)
	t.eq(ov.decline_text(), _tr("ui.hoi_sinh.thoi"), "quá %.0f s: về lại Thôi" % RunOverlay.DECLINE_WINDOW)
	thoi.pressed.emit()
	t.eq(ov.screen_name(), "hoi_sinh", "sau khi về lại: một chạm vẫn chưa bỏ")
	thoi.pressed.emit()
	t.eq(ov.screen_name(), "ket_qua", "hai chạm → Kết quả")
	_free_run(t, rc)
	return true


## Duyệt RC 30/10 N9: khung 112 ms ở lần chọn thẻ đầu của lượt (nạp tờ thẻ + biểu tượng đồng bộ). Lượt bắt đầu (RunOverlay dựng CardPick)
## là đã xin nạp nền mọi tờ thẻ; mở màn chọn thẻ thì tờ đã nằm trong bộ đệm UiKit (dựng thẻ không nạp đĩa lần nào).
func test_chon_the_nap_truoc_to_the(t: Object) -> bool:
	UiKit.clear_cache()
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	var ov := rc.get_node("Overlay") as RunOverlay
	var cp := ov.card_pick
	var asked := 0
	for p: String in CardPick.PRELOAD:
		if cp.preload_pending().has(p) or UiKit._cache.has(p):
			asked += 1
	t.eq(asked, CardPick.PRELOAD.size(), "lượt bắt đầu: mọi tờ thẻ đã xin nạp nền / đã trong bộ đệm")
	rc.start_new(_header(5))
	t.check(_run_to_cards(rc), "tới màn chọn thẻ")
	t.eq(cp.preload_pending().size(), 0, "mở màn chọn thẻ: không còn lượt nạp treo")
	for p: String in CardPick.PRELOAD:
		t.check(UiKit._cache.has(p) and UiKit._cache[p] != null, "trong bộ đệm UiKit: %s" % p.get_file())
	_free_run(t, rc)
	return true


## Vùng nhận chạm (02 §2.1): ô nút ≡ nằm trong excluded_rects của TouchInput (main.gd wire_touch / sync_touch), dải HUD + đệm an toàn bị bỏ.
func test_vung_cham_nut_tam_dung(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(3))
	var hud := rc.get_node("HUD") as Hud
	var scr := load(MAIN_SCRIPT) as GDScript
	scr.call("wire_touch", rc, hud, 12.0)
	var r := hud.pause_rect()
	t.eq(r.size, Vector2(36, 36), "ô nút ≡ 36 × 36")
	t.check(rc.touch.excluded_rects.has(r), "ô nút ≡ có trong excluded_rects")
	t.check(rc.touch.is_excluded(r.get_center()), "chạm giữa nút ≡ không vào cần")
	t.check(rc.touch.is_excluded(Vector2(135, 40 + 11)), "đệm vùng an toàn 12 px dưới dải HUD bị bỏ")
	t.check(not rc.touch.is_excluded(Vector2(135, 300)), "giữa phòng nhận chạm")
	hud._pause_btn.position += Vector2(-10, 0)   # cửa sổ đổi cỡ → nút dời
	scr.call("sync_touch", rc, hud)
	t.eq(rc.touch.excluded_rects.size(), 1, "sync_touch không nhân đôi ô")
	t.eq(rc.touch.excluded_rects[0], hud.pause_rect(), "sync_touch cập nhật ô nút ≡")
	_free_run(t, rc)
	return true


## HUD (05 §3 + mockup_tran Khắc gỗ): số máu nằm TRONG đầu phải thanh máu (không tràn ra ngoài thanh, không chạm tim), "Phòng" không chạm
## số máu / ốc tiền; cửa trống đồng đứng dưới dải HUD (không còn vẽ lại phần cửa trên dải như tờ pixel cũ).
func test_hud_bo_cuc_va_cua(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(5))
	var hud := rc.get_node("HUD") as Hud
	var wv := rc.get_node("WorldView") as WorldView
	rc.world.player.hp_max = 120
	rc.world.player.hp = 120
	_frame(rc)
	_frame(rc)
	t.check(wv._door.visible, "phòng 1 có cửa (trước khi đổi số phòng)")
	var info := wv.door_draw_info()
	t.check(not info.is_empty(), "có thông tin cửa trống đồng")
	if not info.is_empty():
		var dest: Rect2 = info["dest"]
		t.near(dest.size.x, 80.0, 0.01, "cửa trống đồng 320 px texture × 0,25 = 80 px logic")
		t.check(dest.end.y > Hud.BAND_H + 16.0, "đáy cửa nằm dưới dải HUD trong hàng tường 0: %s" % dest)
	t.eq(hud.door_top_rect().size.y, 0.0, "không vẽ lại cửa trên dải HUD")
	# Trường hợp chữ dài nhất trên khung 270 px: "Phòng 20/20" (bản en "Room 20/20" ngắn hơn) + "120/120"
	rc.world.state.room_index = 20
	_frame(rc)
	_frame(rc)
	var hp := hud.hp_label_rect()
	var room := hud.room_label_rect()
	t.check(hp.size.x > 0.0 and Hud.HP_BAR.grow(1.0).encloses(hp), "số máu nằm trong thanh máu: %s / %s" % [hp, Hud.HP_BAR])
	t.check(not hp.intersects(Hud.HEART), "số máu không chạm tim")
	t.check(room.size.x > 0.0 and not room.intersects(hp), "chữ Phòng không chạm số máu: %s / %s" % [room, hp])
	t.check(room.position.x >= Hud.HP_BAR.end.x + 2.0, "chữ Phòng bên phải thanh máu: %s" % room)
	t.check(room.end.x <= Hud.shell_icon_center(270).x - 8.0, "chữ Phòng không chạm vỏ sò: %s" % room)
	t.check(hud._room_label.text.find("20/20") >= 0, "HUD hiện phòng 20: '%s'" % hud._room_label.text)
	_free_run(t, rc)
	return true


## 1.2 Thánh Gióng (docs/11 §2 #4): HUD hiện "Lớn Bổng +N" (N = RunState.lon_bong) cùng hàng chữ vùng, không chạm chữ vùng / Phòng /
## vỏ sò / nút ≡, cả bản vi lẫn en (en dài thì rút còn "+N"). Long Quân không có chữ này.
func test_hud_lon_bong_giong(t: Object) -> bool:
	var old := TranslationServer.get_locale()
	for lang: String in ["vi", "en"]:
		TranslationServer.set_locale(lang)
		var rc := _make_run(t)
		if rc == null:
			t.check(false, "dựng được run.tscn")
			TranslationServer.set_locale(old)
			return true
		var st := RunState.new()
		st.seed_value = 5
		st.chapter = 5
		st.nhan_vat = RunState.THANH_GIONG
		st.debug = {"bat_tu": true}
		rc.start_new(st.to_header())
		var hud := rc.get_node("HUD") as Hud
		rc.world.state.room_index = 20
		rc.world.state.lon_bong = 30
		rc.world.state.shells = 9999
		rc.world.player.hp_max = 110
		rc.world.player.hp = 110
		_frame(rc)
		_frame(rc)
		var lb := hud.lon_bong_rect()
		t.check(lb.size.x > 0.0, "%s: Gióng có chữ Lớn Bổng" % lang)
		t.check(hud._lon_bong_label.text.find("+30") >= 0, "%s: chữ ghi +30: '%s'" % [lang, hud._lon_bong_label.text])
		t.check(not lb.intersects(hud.chapter_label_rect()), "%s: Lớn Bổng không chạm chữ vùng: %s / %s" % [lang, lb, hud.chapter_label_rect()])
		t.check(not lb.intersects(hud.room_label_rect()), "%s: không chạm chữ Phòng" % lang)
		t.check(not lb.intersects(hud.pause_rect()), "%s: không chạm nút ≡: %s / %s" % [lang, lb, hud.pause_rect()])
		var sr := Rect2(hud._shell_label.position, Vector2(Hud._text_w(hud._shell_label), 12))   # ô chữ như room_label_rect (cao 12)
		t.check(not lb.intersects(sr), "%s: không chạm số vỏ sò: %s / %s" % [lang, lb, sr])
		t.check(lb.position.x >= Hud.HP_BAR.end.x + 2.0 and lb.end.x <= 270.0, "%s: nằm trong khung 270 px: %s" % [lang, lb])
		t.check(lb.end.y <= Hud.BAND_H, "%s: nằm trong dải HUD: %s" % [lang, lb])
		if lang == "vi":
			t.check(hud._lon_bong_label.text.begins_with("Lớn Bổng"), "vi: đủ chữ 'Lớn Bổng +30': '%s'" % hud._lon_bong_label.text)
		_free_run(t, rc)
	TranslationServer.set_locale(old)
	var rq := _make_run(t)
	if rq != null:
		rq.start_new(_header(5))
		# Fork: nhân vật suy từ chương (5 → Gióng) — gán thẳng state để kiểm nửa Long Quân.
		rq.world.state.nhan_vat = RunState.LAC_LONG_QUAN
		rq.world.state.lon_bong = 0
		_frame(rq)
		_frame(rq)
		t.eq((rq.get_node("HUD") as Hud).lon_bong_rect().size.x, 0.0, "Long Quân: không có chữ Lớn Bổng")
		_free_run(t, rq)
	return true


## Báo trước (06 §6): đỏ son alpha 35% → 60% (phần đầy ghép lên nền), nhấp không nhạt quá PULSE_DEPTH.
func test_bao_truoc_alpha(t: Object) -> bool:
	var a := TelegraphView.fill_alpha(0.35, 0.6, 0.0)
	t.near(0.35 + a * (1.0 - 0.35), 0.6, 0.0001, "nền 35% + phần đầy = 60%")
	var b := TelegraphView.fill_alpha(0.35, 0.6, 1.0)
	t.check(b < a and b >= a * (1.0 - TelegraphView.PULSE_DEPTH) - 0.0001, "nhấp làm nhạt phần đầy trong giới hạn")
	t.near(TelegraphView.ALPHA_BG[0], 0.35, 0.0001, "nền vạch cứng 35%")
	t.eq(TelegraphView.band_points(Vector2(10, 10), Vector2.RIGHT, 20, 4).size(), 4, "dải có 4 góc (viền 1 px khép kín)")
	return true


## Sọc gạch và nhịp nhấp tính theo thời gian riêng của báo trước (review M1 F mục 1): dù view đã chạy lâu (_t = 1000 s),
## hai khung liền nhau sọc chỉ dời ≤ MARCH1·dt và đi một chiều, tốc độ tăng dần; pha nhấp liền (≤ 2π·HZ1·dt mỗi khung).
func test_bao_truoc_soc_chay_theo_tuoi_rieng(t: Object) -> bool:
	var tv := TelegraphView.new()
	tv._t = 1000.0
	var tg := Telegraph.line(Vector2(50, 50), Vector2.DOWN, 120.0, 20.0, 0.6, 1, 20.0)
	var prev := TelegraphView.march_offset(tg)
	t.near(prev, 0.0, 0.0001, "sọc bắt đầu từ 0 khi báo trước vừa hiện")
	var prev_step := 0.0
	var worst := 0.0
	var mono := true
	var accel := true
	var prev_phase := 0.0
	var worst_phase := 0.0
	while tg.time_left > 0.0:
		tv._t += DT
		tg.time_left = maxf(0.0, tg.time_left - DT)
		var m := TelegraphView.march_offset(tg)
		var step := m - prev
		worst = maxf(worst, absf(step))
		mono = mono and step >= -0.0001
		accel = accel and step >= prev_step - 0.0001
		var ph := TAU * TelegraphView.ramp_integral(TelegraphView.PULSE_HZ[0], TelegraphView.PULSE_HZ[1], TelegraphView.elapsed(tg), tg.time_total)
		worst_phase = maxf(worst_phase, absf(ph - prev_phase))
		prev_phase = ph
		prev_step = step
		prev = m
	t.check(worst <= TelegraphView.MARCH_PX_S[1] * DT + 0.001, "sọc dời ≤ MARCH1·dt mỗi khung: %.3f px" % worst)
	t.check(mono, "sọc chạy một chiều")
	t.check(accel, "sọc nhanh dần")
	t.check(worst_phase <= TAU * TelegraphView.PULSE_HZ[1] * DT + 0.001, "pha nhấp liền: %.3f rad/khung" % worst_phase)
	var p := TelegraphView.pulse(tg)
	t.check(p >= 0.0 and p <= 1.0, "nhịp nhấp trong 0..1")
	tv.free()
	return true


## Số nổi (báo cáo M0b lần 2): hai số trúng cùng chỗ trong 0,5 s không đè nhau; mờ dần bằng độ sáng, alpha luôn 1
## (alpha < 1 làm cột viền chung giữa hai chữ số thành vạch tối); gợi ý "×2" của Long Khí cũng vậy.
func test_so_noi_khong_chong_khong_alpha(t: Object) -> bool:
	for k: float in [0.0, 0.5, 0.69, 0.8, 0.95, 1.0]:
		var c := WorldView.popup_tint(k)
		t.eq(c.a, 1.0, "popup_tint(%.2f).a = 1" % k)
		t.check(is_equal_approx(c.r, c.g) and is_equal_approx(c.g, c.b), "popup_tint(%.2f) xám đều" % k)
	t.check(WorldView.popup_tint(1.0).r < 1.0 and WorldView.popup_tint(0.5).r == 1.0, "tối nhẹ ở cuối, đầu giữ nguyên")
	# Báo cáo M0b lần 3 (`z_muon_toi.png`): số sắp tắt không được thành ô gần đen che quái → không tối dưới 70%, tắt bằng thu nhỏ.
	for k: float in [0.8, 0.9, 0.99, 1.0]:
		t.check(WorldView.popup_tint(k).r >= WorldView.POPUP_MIN_TINT - 0.001, "popup_tint(%.2f) không tối dưới 70%%" % k)
	t.check(WorldView.popup_scale(0.5) == 1.0 and WorldView.popup_scale(1.0) < 0.5, "tắt bằng thu nhỏ về tâm")
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(3))
	var wv := rc.get_node("WorldView") as WorldView
	rc.override_source = PilotNoDecide.new()
	_frame(rc)
	var at := Vector2(180, 300)
	var a := wv._popup("13", at, "thuong")
	wv._update_popups(0.1)
	var b := wv._popup("13", at, "thuong")
	var c2 := wv._popup("21", at, "chi_mang")
	var ids: Array[int] = [a, b, c2]
	for step in 30:
		wv._update_popups(1.0 / 60.0)
		for x in ids.size():
			for y in range(x + 1, ids.size()):
				if wv.popup_alive(ids[x]) and wv.popup_alive(ids[y]):
					t.check(not wv.popup_rect(ids[x]).intersects(wv.popup_rect(ids[y])), "số %d và %d không đè (bước %d)" % [x, y, step])
		for i in ids:
			if wv.popup_alive(i):
				t.eq(wv._popup_labels[i].modulate.a, 1.0, "alpha số nổi = 1")
	var hud := rc.get_node("HUD") as Hud
	rc.world.player.long_khi = float(rc.world.player.stats.get("lk_max", 100.0))
	for step in 20:
		hud._process(0.033)
		t.eq(hud._lk_hint.modulate.a, 1.0, "alpha gợi ý ×2 = 1")
	_free_run(t, rc)
	return true


## Ảnh chụp: tọa độ đạn ghi trong .json = chỗ BulletView vẽ (nội suy + làm tròn), không phải pos thô.
func test_toa_do_dan_anh_chup(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(9))
	var wv := rc.get_node("WorldView") as WorldView
	rc.override_source = PilotNoDecide.new()
	_frame(rc)
	rc.world.room.cleared = true
	rc.world.room.card_delay_steps = -1
	rc.world.spawn_enemy_bullet(Vector2(100.3, 200.6), Vector2(108, 0), 3.0, 1.0, 0)
	rc.advance(DT * 1.5)   # dư nửa bước → lag ≠ 0
	wv._process(0.0)
	var bm := rc.world.enemy_bullets
	t.check(bm.count > 0, "có đạn")
	t.check(wv.draw_lag() > 0.0, "có nội suy (lag > 0)")
	if bm.count > 0:
		t.eq(wv.enemy_bullet_draw_pos(0), bm.pos[0] - bm.vel[0] * wv.draw_lag(), "vị trí vẽ = pos − vel·lag (HD: không làm tròn)")
	_free_run(t, rc)
	return true


## Ngôn ngữ mặc định theo máy (05 §5): vi → Tiếng Việt, khác → English.
func test_ngon_ngu_theo_may(t: Object) -> bool:
	t.eq(Profile.language_for_locale("vi"), "vi", "máy vi")
	t.eq(Profile.language_for_locale("en"), "en", "máy en")
	t.eq(Profile.language_for_locale("fr"), "en", "máy khác → en")
	t.eq(str((Profile.defaults()["cai_dat"] as Dictionary)["ngon_ngu"]), Profile.default_language(), "hồ sơ mới lấy ngôn ngữ máy")
	return true


## Hồ sơ mẫu --ho-so (07 §9.5) nạp được, bỏ khóa chú thích, ghi vào thư mục lưu hiện tại (main.gd: thư mục kiểm thử).
func test_ho_so_mau(t: Object) -> bool:
	var old_base := SaveIO.base_dir
	SaveIO.base_dir = "user://test_giao_dien_ho_so/"
	t.check(Profile.load_sample("res://tests/ho_so/trong.json"), "nạp tests/ho_so/trong.json")
	for k: String in Profile.data():
		t.check(not k.begins_with("_"), "không chép khóa chú thích '%s'" % k)
	t.eq(int(Profile.data()["so_luot"]), 0, "so_luot của hồ sơ trống")
	t.check(FileAccess.file_exists(Profile.path()), "ghi vào thư mục lưu hiện tại")
	t.check(not Profile.load_sample("res://khong_co.json"), "file không có → false")
	Profile.reset()
	Profile.unload()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_giao_dien_ho_so"))
	SaveIO.base_dir = old_base
	return true
