extends RefCounted
## Test phòng 0 hướng dẫn phía giao diện / luồng (story 004 tiêu chí 6; docs/05 §7.1, §7.3). Lõi (các bước, thẻ cố định, Cá Kiếm, không chết):
## tests/test_core_m2.gd `test_phong_0_*`. Ở đây: chỉ lần mở đầu có phòng 0 (Unlocks.tutorial_on_boot), RunController ghi `huong_dan_xong`
## khi rời phòng 0 và không lưu đầu phòng 0, HUD hiện dải theo `tutorial_hint` của lõi, điều đã dạy không thành gợi ý lặp ở phòng 1,
## tiêu đề không có `huong_dan` thì lượt như cũ (bot, mô phỏng). Quy ước tests/run_tests.gd.

const TEST_DIR := "user://test_huong_dan/"


func _profile(so_luot: int, extra: Dictionary = {}) -> Dictionary:
	var d := Profile.defaults()
	d["so_luot"] = so_luot
	d.merge(extra, true)
	return d


func _header(seed_value: int, tutorial: bool) -> Dictionary:
	var st := RunState.new()
	st.seed_value = seed_value
	st.rule_settings = {"hoa_rong_tu_dong": false, "luot_dau_tien": true}
	if tutorial:
		st.rule_settings["huong_dan"] = true
	return st.to_header()


## Dựng run.tscn headless (SceneTree._init không phát _ready — như test_giao_dien_m1).
func _make_run(t: Object) -> RunController:
	var rc := (load("res://scenes/run.tscn") as PackedScene).instantiate() as RunController
	rc.save_enabled = false
	rc.record_to_disk = false
	(t as SceneTree).root.add_child(rc)
	if not rc.is_node_ready():
		for n: Node in [rc.get_node("WorldView"), rc.get_node("HUD"), rc.get_node("Overlay"), rc]:
			n.call("_ready")
	return rc


func _use_test_dir() -> String:
	var old := SaveIO.base_dir
	SaveIO.base_dir = TEST_DIR
	Profile.reset()
	SaveIO.clear_run()
	return old


func _restore(old: String) -> void:
	SaveIO.clear_run()
	Profile.reset()
	Profile.unload()
	if DirAccess.dir_exists_absolute(TEST_DIR):
		for f in DirAccess.get_files_at(TEST_DIR):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_DIR + f))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_DIR))
	SaveIO.base_dir = old


## 05 §7.1: phòng 0 chỉ ở lần mở đầu tiên (0 lượt, không lượt dở) và khi chưa xong phòng 0.
func test_phong_0_chi_lan_mo_dau_tien(t: Object) -> bool:
	t.check(Unlocks.tutorial_on_boot(_profile(0), false), "hồ sơ trống, không lượt dở: có phòng 0")
	t.check(not Unlocks.tutorial_on_boot(_profile(0, {"huong_dan_xong": true}), false),
		"đã xong phòng 0 mà chưa hết lượt nào: lượt thường, không chiếu lại")
	t.check(not Unlocks.tutorial_on_boot(_profile(0), true), "có lượt dở → Làng, không phòng 0")
	t.check(not Unlocks.tutorial_on_boot(_profile(1), false), "đã chơi 1 lượt: không phòng 0")
	t.check(not bool(Profile.defaults().get("huong_dan_xong", true)), "hồ sơ mới: chưa xong phòng 0")
	return true


## Tiêu đề không có `huong_dan` (bot, mô phỏng, mọi kịch bản không `--menu`): vào thẳng phòng 1 như cũ.
func test_khong_co_khoa_thi_khong_phong_0(t: Object) -> bool:
	var w := World.new()
	w.start(_header(5, false))
	t.eq(w.state.room_index, 1, "phòng 1")
	t.check(w.room.tutorial == null, "không Tutorial")
	t.check(w.state.tutorial_done, "tutorial_done = true (không có phòng 0)")
	t.eq(ScriptInput.check_value(w, "huong_dan"), "-", "kiem huong_dan = -")
	t.eq(ScriptInput.check_value(w, "huong_dan_ca"), "-", "kiem huong_dan_ca = -")
	return true


## RunController: phòng 0 không ghi bản lưu đầu phòng (tắt app giữa phòng 0 = lần mở sau vẫn là lần đầu); rời phòng 0 → hồ sơ
## `huong_dan_xong` và bản lưu đầu phòng 1.
func test_run_controller_luu_va_danh_dau_xong(t: Object) -> bool:
	var old := _use_test_dir()
	var rc := RunController.new()
	rc.record_to_disk = false
	(t as SceneTree).root.add_child(rc)
	rc.start_new(_header(5, true))
	rc.advance(0.05)
	t.eq(rc.world.state.room_index, 0, "bắt đầu ở phòng 0")
	t.check(not SaveIO.has_run(), "phòng 0 không lưu đầu phòng")
	t.check(not rc.save_now(), "save_now ở phòng 0: không ghi")
	t.check(not SaveIO.has_run(), "vẫn không có lượt lưu")
	t.check(not bool(Profile.data().get("huong_dan_xong", false)), "chưa xong phòng 0")
	# Rời phòng 0 (như Tutorial bước ra_cua): mở cửa rồi đặt người chơi vào cửa.
	var w := rc.world
	w.room.tutorial.step = Tutorial.STEPS.find("ra_cua")
	w.room.open_door_after_tutorial(w)
	w.player.pos = Grid.cell_center(w.grid.door_cells[1])
	rc.advance(0.05)
	rc.advance(0.05)
	t.eq(rc.world.state.room_index, 1, "vào phòng 1")
	t.check(bool(Profile.data().get("huong_dan_xong", false)), "hồ sơ: huong_dan_xong")
	t.check(SaveIO.has_run(), "đầu phòng 1 có lưu")
	t.check(not Unlocks.tutorial_on_boot(Profile.data(), false), "lần mở sau (kể cả bỏ lượt dở): không phòng 0")
	(t as SceneTree).root.remove_child(rc)
	rc.free()
	_restore(old)
	return true


## Dải hướng dẫn: hiện câu theo `hint` của lõi, giữ tới bước sau; câu "Đứng sau đá" là dòng phụ; rời phòng 0 thì tắt. Chữ có trong chuoi.csv.
func test_dai_huong_dan_theo_su_kien_loi(t: Object) -> bool:
	var s := TutorialStrip.new()
	(t as SceneTree).root.add_child(s)
	t.check(not s.visible, "đầu: tắt")
	t.eq(s.hint_key(), "", "chưa có khóa")
	s.show_hint("di", "huong_dan_keo_de_di")
	t.check(s.visible, "bước di: hiện")
	t.eq(s.hint_key(), "huong_dan_keo_de_di", "khóa bước di")
	t.check(s.text() != "" and s.text() != "huong_dan_keo_de_di", "có chữ dịch (không phải khóa trần)")
	s.show_hint("ban", "huong_dan_tha_tay")
	s.show_hint("ban", "huong_dan_sau_da")
	t.eq(s.hint_key(), "huong_dan_tha_tay", "câu đứng sau đá không thay dải chính")
	t.eq(s.sub_key(), "huong_dan_sau_da", "dòng phụ")
	s.hide_main("vach_do")
	t.eq(s.hint_key(), "", "lõi sang bước mới chưa báo câu → tắt câu cũ")
	s.show_hint("vach_do", "huong_dan_vach_do")
	t.eq(s.step(), "vach_do", "bước vạch đỏ")
	s.clear()
	t.check(not s.visible, "rời phòng 0: tắt")
	for k: String in TutorialStrip.TEXTS:
		var key := str((TutorialStrip.TEXTS[k] as Array)[0])
		t.check(TranslationServer.translate(key) != key or UiKit.tr_or(key, "") != "", "có bản dịch %s" % key)
	(t as SceneTree).root.remove_child(s)
	s.free()
	return true


## Dải không tràn màn ở 270 px (màn hẹp nhất) và nằm dưới dải HUD.
func test_dai_huong_dan_vua_man_hep(t: Object) -> bool:
	var s := TutorialStrip.new()
	(t as SceneTree).root.add_child(s)
	s.size = Vector2(270, 480)
	for pair: Array in [["di", "huong_dan_keo_de_di"], ["vach_do", "huong_dan_vach_do"], ["hoa_rong", "huong_dan_cham_dup"],
			["ra_cua", "huong_dan_vao_bien"]]:
		s.show_hint(str(pair[0]), str(pair[1]))
		var r := s.strip_rect()
		t.check(r.position.x >= 0.0 and r.end.x <= 270.0, "%s: dải trong bề ngang màn (%s)" % [pair[0], r])
		t.check(r.position.y >= 40.0, "%s: dưới dải HUD" % pair[0])
	(t as SceneTree).root.remove_child(s)
	s.free()
	return true


## HUD: phòng 0 nhận `tutorial_hint` → dải; Long Khí đầy ở bước 4 không bật thêm dải "Long Khí đầy" (dải bước 4 đã nói); điều đã dạy
## (phong_1, vach_do, hoa_rong) ghi vào trí nhớ gợi ý → phòng 1 không hiện mẹo phòng 1 lặp lại; Tạm dừng › Gợi ý liệt kê được.
func test_hud_phong_0_khong_lap_goi_y(t: Object) -> bool:
	var old := _use_test_dir()
	var rc := _make_run(t)
	rc.start_new(_header(5, true))
	var hud := rc.get_node("HUD") as Hud
	t.eq(hud.tutorial_strip.hint_key(), "huong_dan_keo_de_di", "phòng 0: dải bước di")
	var fake: Array[Dictionary] = [
		{"type": Events.LONG_KHI_FULL},
		{"type": Events.TUTORIAL_HINT, "step": "hoa_rong", "hint": "huong_dan_cham_dup", "pause": 0.0}]
	hud._on_events(fake)
	t.eq(hud.tutorial_strip.hint_key(), "huong_dan_cham_dup", "dải bước 4")
	t.eq(hud.banner_text(), "", "không có dải 'Long Khí đầy' chồng lên")
	t.check(hud.hint_seen("phong_1") and hud.hint_seen("hoa_rong"), "phong_1 + hoa_rong ghi là đã dạy")
	t.check(Array(hud.seen_hints()).has("hoa_rong"), "Tạm dừng › Gợi ý có hoa_rong")
	# Rời phòng 0 → phòng 1 (c1_01) ở lượt đầu đời: mẹo phòng 1 không hiện (đã dạy ở phòng 0).
	var into: Array[Dictionary] = [{"type": Events.ROOM_STARTED, "room": 1, "room_type": "chien_dau", "map_id": "c1_01"}]
	hud._on_events(into)
	t.check(not hud.tutorial_strip.visible, "phòng 1: dải hướng dẫn tắt")
	t.check(not hud.banner_text().begins_with(Hud.hint_text("phong_1")), "không lặp mẹo phòng 1")
	(t as SceneTree).root.remove_child(rc)
	rc.free()
	_restore(old)
	return true


## Lượt không có phòng 0 (phòng 0 bị bỏ qua) vẫn có mẹo phòng 1 như cũ (05 §7.3).
func test_hud_khong_phong_0_van_co_meo_phong_1(t: Object) -> bool:
	var old := _use_test_dir()
	var rc := _make_run(t)
	rc.start_new(_header(5, false))
	var hud := rc.get_node("HUD") as Hud
	t.check(not hud.tutorial_strip.visible, "không phòng 0: không dải hướng dẫn")
	t.check(hud.hint_seen("phong_1"), "phòng 1 lượt đầu: mẹo phòng 1 đã hiện")
	(t as SceneTree).root.remove_child(rc)
	rc.free()
	_restore(old)
	return true


## 05 §7.1 bước 6: sau lượt đầu, Làng chỉ Mặt Trống (ô mt_mau) tới khi khắc ô đầu tiên; lượt 0 không chỉ.
func test_lang_chi_mat_trong_sau_luot_dau(t: Object) -> bool:
	t.eq(Unlocks.village_pointer(_profile(0)), "", "chưa chơi lượt nào: không mũi tên")
	t.eq(Unlocks.village_pointer(_profile(1)), "mat_trong", "sau lượt 1, chưa khắc: chỉ Mặt Trống")
	t.eq(Unlocks.village_pointer_cell(), "mt_mau", "ô gợi ý mt_mau")
	t.eq(Unlocks.village_pointer(_profile(1, {"mat_trong": {"mt_mau": 1}})), "", "đã khắc ô: thôi chỉ")
	return true
