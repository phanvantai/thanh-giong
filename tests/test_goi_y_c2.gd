extends RefCounted
## Gợi ý theo ngữ cảnh chương 2 (05 §7.3; chơi thử story 005): gợi ý mở đầu trùm theo từng trùm (`meo.json` › `goi_y_trum`, không còn câu
## "trồi lên" của Thuồng Luồng cho mọi trùm phụ), Hồ Tinh theo pha (pha 2 tìm bản thật, pha 3 nước dâng), cửa cống `=` lần đầu. Mỗi gợi ý
## một lần và xem lại được ở Tạm dừng › Gợi ý (Hud.seen_hints).

const TEST_DIR := "user://test_goi_y_c2/"
const CORE := "res://tests/test_core.gd"


func _make_run(t: Object) -> RunController:
	var rc := (load("res://scenes/run.tscn") as PackedScene).instantiate() as RunController
	rc.save_enabled = false
	rc.record_to_disk = false
	(t as SceneTree).root.add_child(rc)
	if not rc.is_node_ready():
		for n: Node in [rc.get_node("WorldView"), rc.get_node("HUD"), rc.get_node("Overlay"), rc]:
			n.call("_ready")
	return rc


func _free_run(t: Object, rc: RunController) -> void:
	(t as SceneTree).root.remove_child(rc)
	rc.free()


static func _csv_keys() -> Dictionary:
	var keys := {}
	var f := FileAccess.open("res://localization/chuoi.csv", FileAccess.READ)
	while f != null and not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() >= 3 and row[1] != "" and row[2] != "":
			keys[row[0]] = true
	return keys


func test_goi_y_trum_theo_du_lieu_co_chu_dich(t: Object) -> bool:
	t.eq(Hud.boss_hint_id("thuong_luong", "mo_dau"), "trum_phu", "Thuồng Luồng giữ gợi ý cũ")
	t.eq(Hud.boss_hint_id("cao_ba_duoi", "mo_dau"), "trum_cao_ba_duoi", "Cáo Ba Đuôi có gợi ý riêng")
	t.eq(Hud.boss_hint_id("ho_tinh", "pha_2"), "trum_ho_tinh_pha_2", "Hồ Tinh pha 2")
	t.eq(Hud.boss_hint_id("ho_tinh", "pha_3"), "trum_ho_tinh_pha_3", "Hồ Tinh pha 3")
	# 29/10 (chơi thử B lỗi 4): Ngư Tinh nay có mục riêng — loại không có mục (quái thường) vẫn không gợi ý.
	t.eq(Hud.boss_hint_id("tom_binh", "mo_dau"), "", "loại không có mục → không gợi ý")
	t.eq(Hud.boss_hint_id("ngu_tinh", "mo_dau"), "trum_ngu_tinh", "Ngư Tinh có gợi ý riêng")
	t.eq(Hud.boss_hint_id("ngu_tinh", "pha_2"), "trum_ngu_tinh_pha_2", "Ngư Tinh pha 2")
	t.eq(Hud.boss_hint_id("ngu_tinh", "pha_3"), "sat_nung", "Ngư Tinh pha 3: sắt nung")
	var keys := _csv_keys()
	for id: String in Hud.HINT_TEXTS:
		t.check(keys.has(str((Hud.HINT_TEXTS[id] as Array)[0])), "gợi ý %s có khóa dịch vi + en" % id)
	var meo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/meo.json"))
	for kind: String in meo.get("goi_y_trum", {}):
		var row: Dictionary = meo["goi_y_trum"][kind]
		for moment: String in row:
			t.check(Hud.HINT_TEXTS.has(str(row[moment])), "goi_y_trum.%s.%s = %s có trong Hud.HINT_TEXTS" % [kind, moment, row[moment]])
	return true


func test_cao_ba_duoi_khong_hien_goi_y_troi_len(t: Object) -> bool:
	var rc := _make_run(t)
	var T: GDScript = load(CORE)
	rc.start_new(T.call("header", 5, {"chuong": 2, "go_loi": {"bat_tu": true}}))
	var hud := rc.get_node("HUD") as Hud
	var ev: Array[Dictionary] = [{"type": Events.BOSS_APPEARED, "uid": 99, "kind": "cao_ba_duoi", "sub_boss": true, "hp_max": 1700.0}]
	hud._on_events(ev)
	t.check(hud.hint_seen("trum_cao_ba_duoi"), "Cáo Ba Đuôi: gợi ý lửa 3 chóp đuôi")
	t.check(not hud.hint_seen("trum_phu"), "không hiện câu Thuồng Luồng \"trồi lên\"")
	var ph: Array[Dictionary] = [{"type": Events.BOSS_APPEARED, "uid": 98, "kind": "ho_tinh", "sub_boss": false, "hp_max": 5500.0},
		{"type": Events.PHASE_CHANGED, "uid": 98, "kind": "ho_tinh", "phase": 2, "name": "", "invuln": 1.5},
		{"type": Events.PHASE_CHANGED, "uid": 98, "kind": "ho_tinh", "phase": 3, "name": "", "invuln": 1.5}]
	hud._on_events(ph)
	# Story 007: gợi ý pha 2 (về bản giả) hiện lúc Hồ Tinh hóa người (`enemy_action hoa_nguoi`), không lúc đổi pha.
	t.check(not hud.hint_seen("trum_ho_tinh_pha_2"), "Hồ Tinh pha 2: chưa có bản giả → chưa hiện gợi ý bản giả")
	var hn: Array[Dictionary] = [{"type": Events.ENEMY_ACTION, "uid": 98, "kind": "ho_tinh", "action": "hoa_nguoi"}]
	hud._on_events(hn)
	for id: String in ["trum_ho_tinh", "trum_ho_tinh_pha_2", "trum_ho_tinh_pha_3"]:
		t.check(hud.hint_seen(id) and Array(hud.seen_hints()).has(id), "Hồ Tinh: %s đã hiện, có ở Tạm dừng › Gợi ý" % id)
	_free_run(t, rc)
	return true


## Phòng 4 chương 2 seed 7 = c2_03 Ruộng Bỏ Hoang (có cửa cống `=`, như kịch bản cong_lang): vào phòng → gợi ý "Bắn vỡ cống" một lần.
func test_cong_lang_goi_y_lan_dau(t: Object) -> bool:
	var rc := _make_run(t)
	var T: GDScript = load(CORE)
	rc.start_new(T.call("header", 7, {"chuong": 2, "go_loi": {"bat_tu": true, "phong_dau": 4}}))
	var hud := rc.get_node("HUD") as Hud
	t.check(rc.world.grid.cells.has(Grid.SLUICE), "phòng có cửa cống (%s)" % rc.world.room.map_id if rc.world.room != null else "")
	t.check(hud.hint_seen("cong"), "gợi ý cống đã hiện")
	t.check(Array(hud.seen_hints()).has("cong"), "Tạm dừng › Gợi ý có gợi ý cống")
	_free_run(t, rc)
	var rc2 := _make_run(t)
	rc2.start_new(T.call("header", 5, {"chuong": 1, "go_loi": {"bat_tu": true}}))
	t.check(not (rc2.get_node("HUD") as Hud).hint_seen("cong"), "phòng không có cống: không gợi ý cống")
	_free_run(t, rc2)
	return true


## "QUA PHÒNG 10" chương 2 (chơi thử story 005: ghi "Thuồng Luồng đã bị trừ" dù vừa hạ Cáo Ba Đuôi): tên theo trùm vừa hạ, không có thì
## `trum_phu` của chương đang chơi.
func test_qua_phong_10_chuong_2_ghi_ten_cao_ba_duoi(t: Object) -> bool:
	var rc := _make_run(t)
	var T: GDScript = load(CORE)
	rc.start_new(T.call("header", 5, {"chuong": 2, "go_loi": {"bat_tu": true}}))
	var ov := rc.get_node("Overlay") as RunOverlay
	t.eq(ov.slain_boss_kind(rc.world), "cao_ba_duoi", "chưa có sự kiện: trum_phu của chương 2")
	var ev: Array[Dictionary] = [{"type": Events.ENEMY_KILLED, "uid": 9, "kind": "ho_tinh", "boss": true, "sub_boss": false}]
	ov._on_events(ev)
	t.eq(ov.slain_boss_kind(rc.world), "ho_tinh", "theo trùm vừa hạ")
	var old := TranslationServer.get_locale()
	TranslationServer.set_locale("vi")
	var line := UiKit.trf("ui.ket_qua.het_lat_cat", "Hết bản thử — %s đã bị trừ", [RunOverlay.killer_name("cao_ba_duoi")])
	t.eq(line, "Hết bản thử — Cáo Ba Đuôi đã bị trừ", "dòng hết lát cắt chương 2")
	TranslationServer.set_locale(old)
	_free_run(t, rc)
	return true
