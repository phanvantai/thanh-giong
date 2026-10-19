extends Control
## Bộ điều hướng màn hình + cờ dòng lệnh (docs/07 §3.3, §9.4, §9.5). Một Control gốc thay cảnh con và xếp lớp phủ.
## M1: lượt chơi (`scenes/run.tscn`: HUD, chọn thẻ, Miếu, Tạm dừng, Hồi sinh, Kết quả) + màn kiểm phông chữ + cảnh trưng bày
## (`--canh=`, scripts/view/showcase.gd); Làng / Chọn chương / Khởi động / Cài đặt là M2.
##
## Cờ (sau "--"):
##   --seed=N             seed lượt (mặc định ngẫu nhiên)
##   --do-kho=thuong|ac_mong, --vu-khi=<id>, --bat-tu (go_loi, đổi luật → nằm trong tiêu đề), --toc=N (tua ×N)
##   --kich-ban=<file>    kịch bản chạm (07 §9.4; res:// hoặc đường dẫn tuyệt đối); xong kịch bản thì thoát (mã 1 nếu có lỗi kịch bản)
##   --tu-dong[=mức]      máy tự chơi: BotInput của luồng C nếu có (`scripts/input/bot_input.gd`), không thì DemoPilot
##   --anh=<file.png> --cho=<giây>   chụp màn hình sau <giây> (mặc định 1,5) rồi thoát; tên tương đối → user://anh/, "/..." tuyệt đối
##   --moi                xóa hồ sơ + lượt đang lưu trước khi chạy (lần chạy kiểm thử: chỉ xóa thư mục kiểm thử)
##   --ho-so=<file.json>  nạp hồ sơ mẫu (vd. res://tests/ho_so/trong.json) vào thư mục kiểm thử (07 §9.5)
##   --do-hieu-nang [--khung=N]      cảnh 256 đạn + 12 quái có vẽ (bất tử), in p99 thời gian khung (PerfProbe) rồi thoát
##   --menu / --tiep-tuc  đi đường người chơi dù có cờ kiểm thử: có lượt đang lưu thì tiếp tục (kịch bản luu_giua_luot, chet_tat_app)
##   --kiem-chu           màn kiểm phông chữ (05 §8, tiêu chí M0b (6)): mẫu chữ có dấu ở 8 / 10 / 12 / 16 px
##   --ngon-ngu=vi|en
##   --chuong=N, --phong=N, --ky-nang=a,b, --than-khi=x, --long-khi=N   (07 §9.5; go_loi trong tiêu đề → nằm trong bản phát lại)
##   --het-sau=N          hết lát cắt sau phòng N (mặc định 10 ở M1 — docs/08 §1; 0 = chơi tiếp tới 20)
##   --canh=<tên>         cảnh trưng bày cảm giác đánh / giao diện (tinh_anh, rong, trum, vo_so, can_chet, the, mieu, tam_dung, ket_qua)
## Không có cờ kiểm thử nào và có lượt đang lưu → tiếp tục lượt (đầu phòng; chờ hồi sinh thì vào thẳng bảng Hồi sinh?).
## Có cờ kiểm thử (TEST_FLAGS, kể cả khi kèm --menu) → hồ sơ + lượt lưu nằm ở TEST_SAVE_DIR, không chạm user://ho_so.json /
## user://luot_choi.txt của người chơi thật (bot, ảnh chụp, kịch bản không làm tăng `so_luot` hay trừ ngọc thật). Hai lần chạy
## kiểm thử liên tiếp (vd. chet_tat_app: kịch bản tới chết rồi `--menu --anh=`) dùng chung thư mục này.
## Phím: Esc tạm dừng, F12 chụp ảnh, WASD/mũi tên đi, Space Hóa Rồng, 1/2/3 chọn thẻ.

const RUN_SCENE := "res://scenes/run.tscn"
const BASE_SIZE := Vector2i(270, 480)
const TEST_FLAGS: PackedStringArray = ["seed", "kich-ban", "anh", "tu-dong", "do-hieu-nang", "bat-tu", "kiem-chu", "ho-so",
	"canh", "phong", "ky-nang", "than-khi", "chuong", "long-khi"]
const TEST_SAVE_DIR := "user://kiem_thu/"

var args: Dictionary = {}
var run: RunController
var world_view: WorldView
var hud: Hud
var overlay: RunOverlay
var script_input: ScriptInput
var perf: PerfProbe
var showcase: Showcase
var _screen: String = ""            # "phong" (lượt) | "kiem_chu"
var _font_check: Control
var _quitting: bool = false
var _script_errors: PackedStringArray = PackedStringArray()
var _safe_top: float = 0.0
var _idle_acc: float = 0.0


func _ready() -> void:
	get_tree().quit_on_go_back = false
	# Đóng cửa sổ cũng đi qua _quit (nhả âm thanh, chờ 0,1 s) — không thì rò AudioStreamPlaybackWAV khi thoát.
	get_tree().auto_accept_quit = false
	args = parse_args(OS.get_cmdline_user_args())
	if _is_test_run():
		SaveIO.base_dir = TEST_SAVE_DIR   # trước mọi lần đọc Profile
		Profile.unload()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	_load_translations(str(args.get("ngon-ngu", "")))
	_apply_pixel_scale()
	get_window().size_changed.connect(_apply_pixel_scale)
	if args.has("moi"):
		SaveIO.clear_run()
		Profile.reset()
	if args.has("ho-so") and not Profile.load_sample(str(args["ho-so"])):
		var msg := "LỖI: không đọc được hồ sơ mẫu --ho-so=%s" % str(args["ho-so"])
		printerr(msg)
		_script_errors.append(msg)
	_apply_audio_settings()
	_safe_top = _read_safe_top()
	if args.has("kiem-chu"):
		_show_font_check()
	else:
		_start_run(args.has("menu") or args.has("tiep-tuc") or not _is_test_run())
	if args.has("anh"):
		_screenshot_then_quit(str(args["anh"]), float(str(args.get("cho", "1.5"))))


static func parse_args(raw: PackedStringArray) -> Dictionary:
	var out := {}
	for a in raw:
		var s: String = a.trim_prefix("--")
		var i := s.find("=")
		if i >= 0:
			out[s.substr(0, i)] = s.substr(i + 1)
		else:
			out[s] = ""
	return out


func _is_test_run() -> bool:
	for f in TEST_FLAGS:
		if args.has(f):
			return true
	return false


## Ngôn ngữ (bản dịch `localization/chuoi.csv` → chuoi.<ngôn ngữ>.translation, nạp qua project.godot › internationalization).
func _load_translations(lang: String) -> void:
	var l := lang if lang != "" else str(Profile.setting("ngon_ngu", Profile.default_language()))
	if lang == "" and _is_test_run() and not args.has("ho-so"):
		# Lần chạy kiểm thử không phụ thuộc ngôn ngữ máy (kịch bản bấm nút theo chữ tiếng Việt): mặc định vi, đổi bằng --ngon-ngu.
		l = "vi"
	TranslationServer.set_locale(l)


## Phóng nguyên số nhưng dùng hết màn (05 §1): s = floor(min(rộng/270, cao/480)), vùng logic = màn / s.
## (Chế độ integer có sẵn để lại viền đen trên máy dài — báo cáo kiểm thử quang-trung 13/10/2026.)
func _apply_pixel_scale() -> void:
	var win := get_window()
	var screen := win.size
	if screen.x <= 0 or screen.y <= 0:
		return
	var s := maxi(1, mini(screen.x / BASE_SIZE.x, screen.y / BASE_SIZE.y))
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	win.content_scale_size = Vector2i(screen.x / s, screen.y / s)


## Đệm vùng an toàn trên (px logic) — chỉ trên điện thoại (trên Mac vùng an toàn là của màn chứ không phải cửa sổ).
func _read_safe_top() -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var safe := DisplayServer.get_display_safe_area()
	var win := get_window()
	var scale_y := float(win.size.y) / maxf(1.0, get_viewport_rect().size.y)
	return ceilf(float(safe.position.y) / maxf(1.0, scale_y))


func _audio() -> Node:
	return get_node_or_null("/root/AmThanh")


func _apply_audio_settings() -> void:
	var a := _audio()
	if a == null:
		return
	a.call("set_music_volume", float(Profile.setting("nhac", 0.7)))
	a.call("set_sfx_volume", float(Profile.setting("hieu_ung", 0.9)))


# =====================================================================================================
# Lượt chơi
# =====================================================================================================

func _make_header() -> Dictionary:
	var st := RunState.new()
	if args.has("seed"):
		st.seed_value = int(str(args["seed"]))
	else:
		var r := RandomNumberGenerator.new()
		r.randomize()
		st.seed_value = r.randi()
	st.difficulty = str(args.get("do-kho", "thuong"))
	st.weapon_id = str(args.get("vu-khi", "lao_dong"))
	st.profile = Profile.run_profile()
	st.rule_settings = {"hoa_rong_tu_dong": bool(Profile.setting("hoa_rong_tu_dong", false)), "luot_dau_tien": false}
	# --do-hieu-nang: cảnh đo phải sống suốt (chết → World chờ hồi sinh, đạn đứng im → số đo lạc quan).
	var dbg := {}
	if args.has("bat-tu") or args.has("do-hieu-nang"):
		dbg["bat_tu"] = true
	# Cờ 07 §9.5 → go_loi (API.md §6): vào thẳng phòng N, kỹ năng / Thần khí / Long Khí sẵn.
	if args.has("phong"):
		dbg["phong_dau"] = int(str(args["phong"]))
	if args.has("ky-nang"):
		dbg["ky_nang"] = str(args["ky-nang"])
	if args.has("than-khi"):
		dbg["than_khi"] = str(args["than-khi"])
	if args.has("long-khi"):
		dbg["long_khi"] = float(str(args["long-khi"]))
	if args.has("chuong"):
		st.chapter = int(str(args["chuong"]))
	if args.has("canh"):
		dbg.merge(Showcase.header_debug(str(args["canh"])), true)
	st.debug = dbg
	return st.to_header()


func _start_run(allow_resume: bool) -> void:
	_clear_run_scene()
	_screen = "phong"
	run = (load(RUN_SCENE) as PackedScene).instantiate() as RunController
	add_child(run)
	world_view = run.get_node("WorldView") as WorldView
	hud = run.get_node("HUD") as Hud
	overlay = run.get_node("Overlay") as RunOverlay
	world_view.safe_top = _safe_top
	world_view.show_numbers = bool(Profile.setting("hien_so", true))
	world_view.juice.shake_scale = float(Profile.setting("rung_man", 1.0))
	world_view.juice.vibrate_enabled = bool(Profile.setting("rung", true))
	hud.safe_top = _safe_top
	run.touch.joystick.set_radius(float(Profile.setting("ban_kinh_can", 28)))
	wire_touch(run, hud, _safe_top)
	hud.joystick_view.hidden_by_setting = bool(Profile.setting("an_can", false))
	hud.pause_pressed.connect(overlay.open_pause)
	overlay.restart_requested.connect(func() -> void: _start_run(false))
	overlay.slice_end_room = int(str(args.get("het-sau", str(RunOverlay.SLICE_END_DEFAULT))))
	run.speed = maxf(0.1, float(str(args.get("toc", "1"))))
	if _is_test_run():
		run.record_to_disk = args.has("kich-ban")
	if args.has("tu-dong") or args.has("anh") or args.has("do-hieu-nang"):
		run.save_enabled = false
	if allow_resume and SaveIO.has_run():
		run.resume(SaveIO.load_run())
	else:
		run.start_new(_make_header())
	if args.has("do-hieu-nang"):
		perf = PerfProbe.new()
		perf.rc = run
		perf.frames_to_measure = int(str(args.get("khung", "600")))
		add_child(perf)
		perf.setup_scene()
		perf.finished.connect(func(ok: bool) -> void:
			if not args.has("anh"):
				_quit(0 if ok else 1))
	elif args.has("canh"):
		showcase = Showcase.new()
		showcase.rc = run
		showcase.overlay = overlay
		showcase.hud = hud
		showcase.scene_name = str(args["canh"])
		add_child(showcase)
		showcase.setup_scene()
	elif args.has("kich-ban"):
		if script_input == null:
			_attach_script(str(args["kich-ban"]))
		else:
			# "Chơi lại" giữa kịch bản: kịch bản đi tiếp trên lượt mới.
			script_input.release()
			run.override_source = script_input
	elif args.has("tu-dong"):
		run.override_source = _make_bot(str(args["tu-dong"]))


## Vùng nhận chạm của lượt (02 §2.1): bỏ dải HUD (40 px + đệm an toàn) và ô nút ≡. Ô nút luôn ở `excluded_rects[0]`;
## gọi lại mỗi khung (sync_touch) vì nút dời khi cửa sổ đổi cỡ. ScriptInput chép bộ lọc này qua RunController.
static func wire_touch(rc: RunController, p_hud: Hud, safe_top: float) -> void:
	rc.touch.set_safe_top(safe_top)
	rc.touch.excluded_rects.clear()
	rc.touch.excluded_rects.append(p_hud.pause_rect())


static func sync_touch(rc: RunController, p_hud: Hud) -> void:
	if rc.touch.excluded_rects.is_empty():
		rc.touch.excluded_rects.append(p_hud.pause_rect())
	else:
		rc.touch.excluded_rects[0] = p_hud.pause_rect()


func _clear_run_scene() -> void:
	if run != null:
		remove_child(run)
		run.queue_free()
		run = null
	if perf != null:
		perf.queue_free()
		perf = null
	if showcase != null:
		showcase.queue_free()
		showcase = null


func _make_bot(level: String) -> InputSource:
	var lv := level if level != "" else "trung_binh"
	var path := "res://scripts/input/bot_input.gd"
	if ResourceLoader.exists(path):
		var scr := load(path) as GDScript
		if scr != null and scr.can_instantiate():
			# BotInput.for_world(world, mức) của luồng C — gọi động để main.gd chạy được cả khi chưa có bot.
			var has_factory := false
			for m: Dictionary in scr.get_script_method_list():
				has_factory = has_factory or str(m["name"]) == "for_world"
			var bot: Variant = scr.call("for_world", run.world, lv) if has_factory else scr.new()
			if bot is InputSource:
				return bot as InputSource
	return DemoPilot.new()


func _attach_script(path: String) -> void:
	script_input = ScriptInput.from_file(path, RulesData.get_default().player.get("can_dieu_khien", {}))
	script_input.handle_decisions = true
	script_input.host_command.connect(_on_host_command)
	run.override_source = script_input


func _process(delta: float) -> void:
	if run == null or run.world == null or _quitting:
		return
	# Ô nút ≡ có thể dời khi cửa sổ đổi cỡ: cập nhật tại chỗ (ScriptInput dùng chung mảng qua copy_filter_from).
	if hud != null:
		sync_touch(run, hud)
	if script_input != null:
		var idle := run.paused or run.world.is_over() or run.world.is_awaiting()
		if idle:
			_idle_wait(delta)
		# RunController chỉ gọi kịch bản khi World chạy / chờ quyết định; lúc tạm dừng hoặc hết lượt main.gd tự đẩy.
		if run.paused or run.world.is_over():
			script_input.update(run.world)
		if script_input.is_finished():
			_finish_script()


## `cho GIAY` của ScriptInput đếm theo bước mô phỏng; khi World không tiến bước (đang chọn thẻ, tạm dừng, hết lượt) thì lệnh
## `cho` sẽ chờ mãi. Có giao diện thì cho `cho` trôi theo thời gian thật × tốc (để chụp màn chọn thẻ sau khi thẻ lật xong).
func _idle_wait(delta: float) -> void:
	if script_input.waiting_steps(run.world) <= 0:
		_idle_acc = 0.0
		return
	_idle_acc += delta * run.speed
	var n := floori(_idle_acc * World.STEPS_PER_SECOND)
	if n > 0:
		_idle_acc -= float(n) / World.STEPS_PER_SECOND
		script_input.idle_advance(run.world, n)


func _finish_script() -> void:
	if _quitting:
		return
	for l in script_input.log_lines:
		print(l)
	_script_errors.append_array(script_input.errors)
	_quit(1 if not _script_errors.is_empty() else 0)


## Lệnh kịch bản cần giao diện (ScriptInput.host_command): anh, nut, kiem, thoat, chon.
func _on_host_command(cmd: String, a: PackedStringArray, line: int) -> void:
	match cmd:
		"anh":
			# Giữ kịch bản tới khi ảnh chụp xong (ảnh là khung vẽ cuối khung này) — lệnh sau `anh` không lọt vào ảnh.
			script_input.hold()
			await _capture(a[0] if a.size() > 0 else "kich_ban_dong_%d.png" % line)
			if script_input != null:
				script_input.release()
		"nut":
			var text := a[0] if a.size() > 0 else ""
			var b := find_button(text)
			if b == null:
				_script_error("LỖI kịch bản dòng %d: không thấy nút '%s'" % [line, text])
			elif overlay != null and (overlay.card_pick.card_index(b) >= 0 or overlay.shrine_pick.card_index(b) >= 0):
				await _press_card(b, text, line)
			else:
				b.pressed.emit()
		"kiem":
			var muc := a[0] if a.size() > 0 else ""
			print("KIỂM dòng %d: %s = %s" % [line, muc, check_value(muc)])
		"chon":
			var idx := int(a[0]) - 1 if a.size() > 0 else 0
			var ok := false
			if overlay != null and overlay.shrine_pick.visible:
				ok = overlay.shrine_pick.choose_value(overlay.shrine_pick.value_at(idx), true)
			elif overlay != null:
				ok = overlay.card_pick.choose(idx, true)
			if not ok:
				_script_errors.append("LỖI kịch bản dòng %d: chon khi không có màn chọn thẻ / Miếu" % line)
		"thoat":
			_finish_script()


## Giá trị cho lệnh `kiem` (07 §9.4): mục giao diện ở đây, mục lõi qua ScriptInput.check_value.
func check_value(muc: String) -> String:
	match muc:
		"man_hinh":
			if _screen != "phong":
				return _screen
			return overlay.screen_name() if overlay != null else "phong"
		"tien":
			var d := Profile.data()
			return "vo_so=%d,ngoc_trai=%d" % [int(d.get("vo_so", 0)), int(d.get("ngoc_trai", 0))]
	if run == null or run.world == null:
		return "?"
	return ScriptInput.check_value(run.world, muc)


func _script_error(msg: String) -> void:
	printerr(msg)
	_script_errors.append(msg)


## Nút đang hiện, bấm được, có đúng chữ (hoặc tooltip — nút biểu tượng như ≡, thẻ kỹ năng); null nếu không có.
func find_button(text: String) -> Button:
	for n in find_children("*", "Button", true, false):
		var b := n as Button
		if b == null or b.disabled or not b.is_visible_in_tree() or b.is_queued_for_deletion():
			continue
		if b.text == text or b.tooltip_text == text:
			return b
	return null


## Bấm nút có đúng chữ. Trả true nếu thấy nút (thẻ kỹ năng: chỉ true khi thẻ thật sự được chọn).
func press_button(text: String) -> bool:
	var b := find_button(text)
	if b == null:
		return false
	if overlay != null and overlay.card_pick.card_index(b) >= 0:
		return overlay.card_pick.choose(overlay.card_pick.card_index(b))
	if overlay != null and overlay.shrine_pick.card_index(b) >= 0:
		return overlay.shrine_pick.choose_value(overlay.shrine_pick.value_at(overlay.shrine_pick.card_index(b)))
	b.pressed.emit()
	return true


## `nut <tên thẻ>` (thẻ kỹ năng hoặc thẻ Miếu): thẻ còn trong 0,3 s chống chạm nhầm thì giữ kịch bản tới khi hết (như người chờ
## thẻ lật xong) rồi chạm; thẻ vẫn không nhận → lỗi kịch bản (không để kịch bản "qua" khi chưa chọn được thẻ).
func _press_card(b: Button, text: String, line: int) -> void:
	var cp := overlay.card_pick
	var sp := overlay.shrine_pick
	var shrine := sp.card_index(b) >= 0
	var wait := sp.time_until_ready() if shrine else cp.time_until_ready()
	if wait > 0.0 and script_input != null:
		script_input.hold()
		await get_tree().create_timer(wait + 0.02).timeout
		if script_input != null:
			script_input.release()
	var ok := false
	if shrine:
		var si := sp.card_index(b)
		ok = si >= 0 and sp.choose_value(sp.value_at(si))
	else:
		var idx := cp.card_index(b)
		ok = idx >= 0 and cp.choose(idx)
	if not ok:
		_script_error("LỖI kịch bản dòng %d: nut '%s' — thẻ không nhận lựa chọn (màn chọn thẻ đã đóng hoặc còn chống chạm nhầm)" % [line, text])


# =====================================================================================================
# Ảnh chụp, thoát
# =====================================================================================================

func _screenshot_then_quit(name: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	await _capture(name)
	_quit(0)


## Chụp màn hình vào user://anh/<tên> (hoặc đường dẫn tuyệt đối) + <tên>.json vị trí đạn địch theo px ảnh (kiem_doc_duoc.py, 07 §9.5).
func _capture(name: String) -> void:
	var path := name
	if not name.begins_with("/"):
		DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir() + "/anh")
		path = OS.get_user_data_dir() + "/anh/" + name
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	var logical := get_viewport_rect().size
	var k := float(img.get_width()) / maxf(1.0, logical.x)
	var info := {"anh": path.get_file(), "rong": img.get_width(), "cao": img.get_height(), "ti_le": k, "dan": []}
	if run != null and run.world != null and world_view != null:
		var bm := run.world.enemy_bullets
		var arr: Array = []
		for i in bm.count:
			# Đúng chỗ BulletView vẽ (nội suy + làm tròn), không phải bm.pos thô (lệch tới vel·DT).
			var p := (world_view.room_to_screen(world_view.enemy_bullet_draw_pos(i)) + world_view.juice.offset) * k
			arr.append([roundi(p.x), roundi(p.y), snappedf(bm.radius[i] * k, 0.01), bm.kind[i]])
		info["dan"] = arr
	var f := FileAccess.open(path.get_basename() + ".json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(info))
		f.close()
	print("Đã chụp: ", path)


func _quit(code: int) -> void:
	if _quitting:
		return
	_quitting = true
	var a := _audio()
	if a != null and a.has_method("shutdown"):
		a.call("shutdown")   # nhả nhạc OGG trước khi thoát (ghi chú luồng E)
		# Luồng trộn âm còn giữ AudioStreamPlayback của hiệu ứng vừa dừng tới lần trộn sau: chờ ~0,1 s rồi mới thoát,
		# nếu không Godot in "ObjectDB instances were leaked" / "resources still in use" (đã thấy với sfx_trung_quai.wav).
		set_process(false)
		if run != null:
			run.set_process(false)
		await get_tree().create_timer(0.1).timeout
	_release_static()
	get_tree().quit(code)


func _release_static() -> void:
	UiKit.clear_cache()
	Profile.unload()
	RulesData.reset_default()
	EnemyAI.clear_cache()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			_quit(0)
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_toggle_pause()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			# App xuống nền → tự mở Tạm dừng (05 §4.7). Chỉ trên điện thoại: trên Mac mất focus khi chạy kịch bản/ảnh chụp.
			if OS.has_feature("mobile"):
				if overlay != null and not overlay.is_paused_open():
					overlay.open_pause()
				Profile.save()


func _toggle_pause() -> void:
	if overlay == null:
		return
	if overlay.is_paused_open():
		overlay.close_pause()
	else:
		overlay.open_pause()


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_echo():
		return
	if ev.is_action_pressed("pause"):
		_toggle_pause()
	elif ev.is_action_pressed("screenshot"):
		_capture("f12_%s.png" % Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_"))


# =====================================================================================================
# Màn kiểm phông chữ (05 §8 "Kiểm ngay ở M0", tiêu chí M0b (6))
# =====================================================================================================

func _show_font_check() -> void:
	_clear_run_scene()
	_screen = "kiem_chu"
	_font_check = Control.new()
	_font_check.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_font_check)
	var bg := ColorRect.new()
	bg.color = UiKit.C_DEN
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font_check.add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(8, 8)
	box.size = Vector2(get_viewport_rect().size.x - 16, 0)
	box.add_theme_constant_override("separation", 6)
	_font_check.add_child(box)
	box.add_child(UiKit.label(tr("ui.kiem_chu.tieu_de"), 12, UiKit.C_DONG_BONG, true))
	var sample := tr("ui.kiem_chu.mau")
	for spec: Array in [[8, false], [10, false], [8, true], [10, true], [12, true], [16, true]]:
		var tag := UiKit.label("%d px%s" % [spec[0], " đậm" if spec[1] else ""], 8, UiKit.C_XAM_SANG)
		box.add_child(tag)
		var l := UiKit.label(sample, int(spec[0]), UiKit.C_GIAY, bool(spec[1]))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(box.size.x, 0)
		box.add_child(l)
	box.add_child(UiKit.label("Phông số:", 8, UiKit.C_XAM_SANG))
	var nums := HBoxContainer.new()
	nums.add_theme_constant_override("separation", 10)
	for spec: Array in [["0123456789", UiKit.C_TRANG_NGA], ["+-/%×.", UiKit.C_TRANG_NGA], ["72/120", UiKit.C_VANG], ["Né!", UiKit.C_NGOC], ["Độn!", UiKit.C_NGOC]]:
		nums.add_child(UiKit.number_label(str(spec[0]), spec[1]))
	box.add_child(nums)
