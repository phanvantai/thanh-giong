class_name PerfLog
extends Node
## Nhật ký hiệu năng trên máy thật (bao-cao/choi-thu/PIXEL3.md; docs/07 §10). Bật bằng cờ `--log-hieu-nang[=giây]` (CoThu gắn node này
## vào gốc cây). Khác PerfProbe (cảnh xấu nhất dựng sẵn, vsync tắt): node này chỉ ĐO lượt đang chơi (bot / kịch bản / người), vsync giữ nguyên.
## Mỗi `interval` giây in một dòng (logcat tag `godot`):
##   HN t=<s> phong=<n> man=<phong|chon_the|...> fps=<khung/s> tb=<ms> p99=<ms> max=<ms> tre20=<số khung > 20 ms> tre33=<> dan_dich=<>
##      dan_ta=<> quai=<> hat=<> dc=<draw call> cpu=<ms xử lý> nho=<MB tĩnh> rong=<0|1>
## Đổi phòng: `HN-PHONG phong=<n> giay=<> khung=<> fps=<> tb=<> p99=<> max=<> dan_dich_max=<> quai_max=<>`.
## Hết lượt / thoát: `HN-TONG ...` (bỏ WARMUP_FRAMES khung đầu) — tools/pixel3.sh `hieu_nang` lọc các dòng này.
## Tách thời gian khung (29/10, story 007): `xl=<TB>/<p99>` ms xử lý script (mọi _process, từ nút mốc ưu tiên −100000 tới node này) và
## `ve=<TB>/<p99>` ms CPU dựng hình (RenderingServer frame_pre_draw → frame_post_draw). Khoảng khung − xl − ve ≈ chờ vsync / GPU.
## Thử A/B lớp vẽ (tìm chỗ tốn GPU): `--an-lop=Ten1,Ten2` ẩn các nút có tên đó trong cảnh hiện tại (find_child, áp lại mỗi chu kỳ in).
## Khung đầu tiên vẽ xong: `HN-KHUNG-DAU ms=<Time.get_ticks_msec()> man=<tên màn của main>` (khởi động tới Làng, 07 §10 ≤ 3 s).

const WARMUP_FRAMES := 60

var interval: float = 1.0
var hide_layers: PackedStringArray = PackedStringArray()
var loop_runs: bool = false               # --hn-lap: hết lượt 3 s thì main.go_to("luot") — chạy dài liên tục (soak 30 phút, story 007 AC6)
var _last_world: Object = null
var _idle_t: float = 0.0
var runs_done: int = 0
var dump_resources: bool = false          # --hn-tai-nguyen: đầu mỗi phòng in số đối tượng / tài nguyên / nút (bộ nhớ, story 007)

var _last_us: int = 0
var _frames_seen: int = 0
var _t: float = 0.0
var _win := PackedFloat64Array()        # khung trong chu kỳ in hiện tại
var _room := PackedFloat64Array()       # khung trong phòng hiện tại
var _all := PackedFloat64Array()        # cả lượt
var _room_index: int = -1
var _room_map: String = ""
var _build_seen: float = -1.0
var _room_t0: float = 0.0
var _max := {"dan_dich": 0, "dan_ta": 0, "quai": 0, "hat": 0, "dc": 0}
var _room_max := {"dan_dich": 0, "quai": 0}
var _dragon_s: float = 0.0
var _summary_done: bool = false
var _proc_t0: int = 0                   # µs đầu lượt _process (nút mốc chạy trước mọi nút)
var _pre_us: int = 0
var _first_draw: bool = false
var _win_proc := PackedFloat64Array()
var _win_draw := PackedFloat64Array()
var _all_proc := PackedFloat64Array()
var _all_draw := PackedFloat64Array()


## Nút mốc: chạy trước mọi _process (ưu tiên −100000) để PerfLog đo thời gian xử lý script của cả khung.
class Moc:
	extends Node
	var log_node: Node

	func _process(_delta: float) -> void:
		log_node.set("_proc_t0", Time.get_ticks_usec())
		SpikeTrace.reset()


func _ready() -> void:
	SpikeTrace.on = true
	process_priority = 1000
	process_mode = Node.PROCESS_MODE_ALWAYS
	var all := OS.get_cmdline_user_args()
	if OS.has_feature("mobile") and (OS.is_debug_build() or OS.has_feature("hieu_nang") or OS.has_feature("thu_kiem_tien")):   # cùng nguồn cờ như CoThu.gop
		all.append_array(CoThu.doc(CoThu.FILE if OS.is_debug_build() else CoThu.FILE_HIEU_NANG))
	for a in all:
		if a.begins_with("--an-lop="):
			hide_layers = a.substr(9).split(",", false)
		elif a == "--hn-tai-nguyen":
			dump_resources = true
		elif a == "--hn-lap":
			loop_runs = true
		elif a == "--hn-truc-tiep":
			# thử: vẽ thẳng lên màn (bỏ render target trung gian của viewport gốc + lượt chép ra màn). Không đọc được ảnh viewport (--anh).
			RenderingServer.viewport_set_render_direct_to_screen(get_tree().root.get_viewport_rid(), true)
			print("HN-TRUC-TIEP bat")
	var moc := Moc.new()
	moc.log_node = self
	moc.process_priority = -100000
	moc.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(moc)
	RenderingServer.frame_pre_draw.connect(func() -> void: _pre_us = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(_on_post_draw)
	print("HN-BAT chu_ky=%.2f s, may=%s, man=%s, vsync=%d" % [interval, OS.get_model_name(), str(DisplayServer.screen_get_size()),
		DisplayServer.window_get_vsync_mode()])


func _on_post_draw() -> void:
	var now := Time.get_ticks_usec()
	if not _first_draw:
		_first_draw = true
		var scene := get_tree().current_scene
		print("HN-KHUNG-DAU ms=%d man=%s" % [Time.get_ticks_msec(), str(scene.get("_screen")) if scene != null else "?"])
	if _pre_us > 0 and _frames_seen > WARMUP_FRAMES:
		var d := float(now - _pre_us) / 1000.0
		_win_draw.append(d)
		_all_draw.append(d)


func _rc() -> RunController:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	return scene.get("run") as RunController


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := 0.0
	if _last_us > 0:
		ms = float(now - _last_us) / 1000.0
	_last_us = now
	_frames_seen += 1
	if _proc_t0 > 0 and _frames_seen > WARMUP_FRAMES:
		var pm := float(now - _proc_t0) / 1000.0
		_win_proc.append(pm)
		_all_proc.append(pm)
		if pm > 20.0:
			var rcg := _rc()
			var wg: World = rcg.world if rcg != null else null
			print("HN-GIAT t=%.1f phong=%d quai=%d xl=%.1f %s" % [_t, wg.state.room_index if wg != null else -1, wg.enemies.size() if wg != null else 0, pm, SpikeTrace.text()])
	var rc := _rc()
	var w: World = rc.world if rc != null else null
	if ms > 0.0 and _frames_seen > WARMUP_FRAMES:
		_win.append(ms)
		_room.append(ms)
		_all.append(ms)
		_t += ms / 1000.0
	if loop_runs:
		_tick_loop(w, _delta)
	if w == null:
		if _sum(_win) >= interval * 1000.0:
			var s0 := _stats(_win)
			print("HN t=%.1f man=ngoai fps=%.1f tb=%.2f p99=%.2f max=%.2f %s tex=%.1f vram=%.1f nho=%.0f" % [_t, s0["fps"], s0["mean"], s0["p99"],
				s0["max"], _split_text(_win_proc, _win_draw), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
			_win.clear()
			_win_proc.clear()
			_win_draw.clear()
		return
	var eb := w.enemy_bullets.count
	var pb := w.player_bullets.count
	var en := w.enemies.size()
	var wv := rc.get_node_or_null("WorldView") as WorldView
	var hat := wv.fx_over.alive_particles() + wv.fx_under.alive_particles() if wv != null and wv.fx_over != null and wv.fx_under != null else 0
	var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_max["dan_dich"] = maxi(int(_max["dan_dich"]), eb)
	_max["dan_ta"] = maxi(int(_max["dan_ta"]), pb)
	_max["quai"] = maxi(int(_max["quai"]), en)
	_max["hat"] = maxi(int(_max["hat"]), hat)
	_max["dc"] = maxi(int(_max["dc"]), dc)
	_room_max["dan_dich"] = maxi(int(_room_max["dan_dich"]), eb)
	_room_max["quai"] = maxi(int(_room_max["quai"]), en)
	var dragon := w.player != null and w.player.state == Player.State.DRAGON
	if dragon:
		_dragon_s += ms / 1000.0
	var ri := w.state.room_index
	if ri != _room_index:
		if _room_index >= 0:
			_print_room()
		_room_index = ri
		_room_map = w.room.map_id if w.room != null else ""

		if dump_resources:
			print("HN-DOI-TUONG phong=%d obj=%d res=%d node=%d orphan=%d nho_tinh=%.1f MB" % [ri, Performance.get_monitor(Performance.OBJECT_COUNT),
				Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
			print_textures(ri)
		_room_t0 = _t
		_room.clear()
		_room_max = {"dan_dich": eb, "quai": en}
	if wv != null and wv.last_build_room_ms != _build_seen:   # mỗi lần WorldView dựng lại phòng (đổi phòng / hết màn chờ)
		_build_seen = wv.last_build_room_ms
		print("HN-DUNG-PHONG phong=%d map=%s dung_ms=%.1f lon_nhat_ms=%.1f" % [ri, _room_map, wv.last_build_room_ms, wv.max_build_room_ms])
	if _sum(_win) >= interval * 1000.0:
		_apply_hide()
		var s := _stats(_win)
		# tex / vram (D lượt 2): MB texture + MB tổng bộ nhớ video Godot tự đếm — tách phần texture khỏi "GL mtrack" của meminfo
		print(("HN t=%.1f phong=%d man=%s fps=%.1f tb=%.2f p99=%.2f max=%.2f tre20=%d tre33=%d dan_dich=%d dan_ta=%d quai=%d hat=%d dc=%d cpu=%.2f nho=%.0f rong=%d tex=%.1f vram=%.1f" % [
			_t, ri, _screen(w), s["fps"], s["mean"], s["p99"], s["max"], s["over20"], s["over33"], eb, pb, en, hat, dc,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			1 if dragon else 0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]) + " " + _split_text(_win_proc, _win_draw))
		_win.clear()
		_win_proc.clear()
		_win_draw.clear()
	if w != _last_world:
		_last_world = w
		_summary_done = false
		_room_index = -1
	if w.is_over() and not _summary_done:
		_print_room()
		_print_summary("het_luot=" + w.result)
		runs_done += 1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if not _summary_done and not _all.is_empty():
			_print_room()
			_print_summary("dung")


## Story 007 vòng 2 (bộ nhớ): texture đang giữ (Godot 4.7 không có RenderingServer.texture_debug_usage) — gom từ bộ đệm UiKit, mọi nút
## trong cây (thuộc tính kiểu Texture2D / material) và bộ đệm tờ của WorldView / ChainView (Dictionary / Array một tầng). Cỡ ước theo định
## dạng GPU (`texture_get_format`) + mipmap (tờ có mipmap trừ nen_phong, ui/man). Dòng `HN-TEX` (tổng), `HN-TEX-NHOM` (theo thư mục).
const BPP := {Image.FORMAT_L8: 8.0, Image.FORMAT_LA8: 16.0, Image.FORMAT_R8: 8.0, Image.FORMAT_RG8: 16.0, Image.FORMAT_RGB8: 32.0,
	Image.FORMAT_RGBA8: 32.0, Image.FORMAT_RGBA4444: 16.0, Image.FORMAT_DXT1: 4.0, Image.FORMAT_DXT5: 8.0, Image.FORMAT_BPTC_RGBA: 8.0,
	Image.FORMAT_ETC2_RGB8: 4.0, Image.FORMAT_ETC2_RGBA8: 8.0, Image.FORMAT_ASTC_4x4: 8.0, Image.FORMAT_ASTC_8x8: 2.0}


static func print_textures(ri: int) -> void:
	var seen := {}
	var tree := Engine.get_main_loop() as SceneTree
	for v: Variant in UiKit._cache.values():
		_gom_tex(v, seen)
	if tree != null:
		var st: Array[Node] = [tree.root]
		while not st.is_empty():
			var n: Node = st.pop_back()
			for pr: Dictionary in n.get_property_list():
				if int(pr["type"]) in [TYPE_OBJECT, TYPE_DICTIONARY, TYPE_ARRAY]:
					_gom_tex(n.get(str(pr["name"])), seen, 1)
			st.append_array(n.get_children(true))
	var tong := 0
	var nhom := {}
	var ds: Array = []
	for rid: RID in seen:
		var t: Texture2D = seen[rid]
		var fmt := RenderingServer.texture_get_format(rid)
		var path := t.resource_path
		var mip := not (path.contains("nen_phong/") or path.contains("ui/man/") or path == "")
		var bpp: float = BPP.get(fmt, 32.0)
		var b := int(t.get_width() * t.get_height() * bpp / 8.0 * (4.0 / 3.0 if mip else 1.0))
		tong += b
		var g := path.get_base_dir().trim_prefix("res://assets/") if path != "" else "(sinh lúc chạy)"
		if g.begins_with("nen_phong/"):
			g = "nen_phong/" + path.get_file()
		nhom[g] = int(nhom.get(g, 0)) + b
		ds.append([b, "%dx%d fmt=%d %s" % [t.get_width(), t.get_height(), fmt, path]])
	ds.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) > int(y[0]))
	print("HN-TEX phong=%d so=%d tong_uoc=%.1f MB (Godot tex=%.1f)" % [ri, seen.size(), tong / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	var ks := nhom.keys()
	ks.sort_custom(func(x: String, y: String) -> bool: return int(nhom[x]) > int(nhom[y]))
	print("HN-TEX-NHOM " + ", ".join(ks.map(func(k: String) -> String: return "%s=%.1f" % [k, int(nhom[k]) / 1048576.0])))
	for i in mini(20, ds.size()):
		print("HN-TEX %.2f MB %s" % [int(ds[i][0]) / 1048576.0, str(ds[i][1])])


static func _gom_tex(v: Variant, seen: Dictionary, sau: int = 2) -> void:
	if v is AtlasTexture:
		_gom_tex((v as AtlasTexture).atlas, seen, sau)
	elif v is Texture2D:
		var rid := (v as Texture2D).get_rid()
		if rid.is_valid() and not seen.has(rid):
			seen[rid] = v
	elif v is ShaderMaterial and sau > 0:
		for u: Dictionary in (v as ShaderMaterial).shader.get_shader_uniform_list() if (v as ShaderMaterial).shader != null else []:
			_gom_tex((v as ShaderMaterial).get_shader_parameter(str(u["name"])), seen, 0)
	elif v is Dictionary and sau > 0:
		for x: Variant in (v as Dictionary).values():
			_gom_tex(x, seen, sau - 1)
	elif v is Array and sau > 0:
		for x: Variant in (v as Array):
			_gom_tex(x, seen, sau - 1)


func _screen(w: World) -> String:
	if w.is_over():
		return "ket_qua"
	if w.is_awaiting():
		return w.awaiting_kind if w.awaiting_kind != "" else "cho"
	return "phong"


func _print_room() -> void:
	if _room.is_empty():
		return
	var s := _stats(_room)
	print("HN-PHONG phong=%d map=%s giay=%.1f khung=%d fps=%.1f tb=%.2f p99=%.2f max=%.2f tre20=%d tre33=%d dan_dich_max=%d quai_max=%d" % [
		_room_index, _room_map, _t - _room_t0, _room.size(), s["fps"], s["mean"], s["p99"], s["max"], s["over20"], s["over33"],
		int(_room_max["dan_dich"]), int(_room_max["quai"])])


func _print_summary(reason: String) -> void:
	_summary_done = true
	var s := _stats(_all)
	print(("HN-TONG %s giay=%.1f khung=%d fps=%.1f tb=%.2f p99=%.2f max=%.2f tre20=%d tre33=%d dan_dich_max=%d dan_ta_max=%d quai_max=%d hat_max=%d dc_max=%d rong_giay=%.1f" % [
		reason, _t, _all.size(), s["fps"], s["mean"], s["p99"], s["max"], s["over20"], s["over33"], int(_max["dan_dich"]),
		int(_max["dan_ta"]), int(_max["quai"]), int(_max["hat"]), int(_max["dc"]), _dragon_s]) + " " + _split_text(_all_proc, _all_draw))


## --hn-lap: không có lượt đang chơi (hết lượt, màn Kết quả, lời kết / tranh sau khi thắng chương, Làng) quá 4 s → main.go_to("luot").
func _tick_loop(w: World, delta: float) -> void:
	if w != null and not w.is_over():
		_idle_t = 0.0
		return
	_idle_t += delta
	if _idle_t <= 4.0:
		return
	_idle_t = 0.0
	var scene := get_tree().current_scene
	print("HN-LAP luot=%d nho_tinh=%.1f MB obj=%d node=%d" % [runs_done + 1, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	if scene != null and scene.has_method("go_to"):
		scene.call("go_to", "luot")


func _apply_hide() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	for nm in hide_layers:
		var n := scene.find_child(nm, true, false)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
		elif n is CanvasLayer:
			(n as CanvasLayer).visible = false


## "xl=<TB>/<p99> ve=<TB>/<p99>" (ms) — thời gian xử lý script và CPU dựng hình của các khung đã gom.
static func _split_text(proc: PackedFloat64Array, draw: PackedFloat64Array) -> String:
	var a := _stats(proc)
	var b := _stats(draw)
	return "xl=%.2f/%.2f ve=%.2f/%.2f" % [a["mean"], a["p99"], b["mean"], b["p99"]]


static func _sum(a: PackedFloat64Array) -> float:
	var s := 0.0
	for x in a:
		s += x
	return s


static func _stats(a: PackedFloat64Array) -> Dictionary:
	if a.is_empty():
		return {"mean": 0.0, "p99": 0.0, "max": 0.0, "fps": 0.0, "over20": 0, "over33": 0}
	var s := a.duplicate()
	s.sort()
	var sum := _sum(a)
	var o20 := 0
	var o33 := 0
	for x in a:
		o20 += 1 if x > 20.0 else 0
		o33 += 1 if x > 33.4 else 0
	return {"mean": sum / a.size(), "p99": s[mini(s.size() - 1, int(s.size() * 0.99))], "max": s[s.size() - 1],
		"fps": 1000.0 * a.size() / maxf(sum, 0.001), "over20": o20, "over33": o33}
