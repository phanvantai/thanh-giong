class_name PerfLog
extends Node
## Nhật ký hiệu năng trên máy thật (bao-cao/choi-thu/PIXEL3.md; docs/07 §10). Bật bằng cờ `--log-hieu-nang[=giây]` (CoThu gắn node này
## vào gốc cây). Khác PerfProbe (cảnh xấu nhất dựng sẵn, vsync tắt): node này chỉ ĐO lượt đang chơi (bot / kịch bản / người), vsync giữ nguyên.
## Mỗi `interval` giây in một dòng (logcat tag `godot`):
##   HN t=<s> phong=<n> man=<phong|chon_the|...> fps=<khung/s> tb=<ms> p99=<ms> max=<ms> tre20=<số khung > 20 ms> tre33=<> dan_dich=<>
##      dan_ta=<> quai=<> hat=<> dc=<draw call> cpu=<ms xử lý> nho=<MB tĩnh> rong=<0|1>
## Đổi phòng: `HN-PHONG phong=<n> giay=<> khung=<> fps=<> tb=<> p99=<> max=<> dan_dich_max=<> quai_max=<>`.
## Hết lượt / thoát: `HN-TONG ...` (bỏ WARMUP_FRAMES khung đầu) — tools/pixel3.sh `hieu_nang` lọc các dòng này.

const WARMUP_FRAMES := 60

var interval: float = 1.0

var _last_us: int = 0
var _frames_seen: int = 0
var _t: float = 0.0
var _win := PackedFloat64Array()        # khung trong chu kỳ in hiện tại
var _room := PackedFloat64Array()       # khung trong phòng hiện tại
var _all := PackedFloat64Array()        # cả lượt
var _room_index: int = -1
var _room_t0: float = 0.0
var _max := {"dan_dich": 0, "dan_ta": 0, "quai": 0, "hat": 0, "dc": 0}
var _room_max := {"dan_dich": 0, "quai": 0}
var _dragon_s: float = 0.0
var _summary_done: bool = false


func _ready() -> void:
	process_priority = 1000
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("HN-BAT chu_ky=%.2f s, may=%s, man=%s, vsync=%d" % [interval, OS.get_model_name(), str(DisplayServer.screen_get_size()),
		DisplayServer.window_get_vsync_mode()])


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
	var rc := _rc()
	var w: World = rc.world if rc != null else null
	if ms > 0.0 and _frames_seen > WARMUP_FRAMES:
		_win.append(ms)
		_room.append(ms)
		_all.append(ms)
		_t += ms / 1000.0
	if w == null:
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
		_room_t0 = _t
		_room.clear()
		_room_max = {"dan_dich": eb, "quai": en}
	if _sum(_win) >= interval * 1000.0:
		var s := _stats(_win)
		# tex / vram (D lượt 2): MB texture + MB tổng bộ nhớ video Godot tự đếm — tách phần texture khỏi "GL mtrack" của meminfo
		print("HN t=%.1f phong=%d man=%s fps=%.1f tb=%.2f p99=%.2f max=%.2f tre20=%d tre33=%d dan_dich=%d dan_ta=%d quai=%d hat=%d dc=%d cpu=%.2f nho=%.0f rong=%d tex=%.1f vram=%.1f" % [
			_t, ri, _screen(w), s["fps"], s["mean"], s["p99"], s["max"], s["over20"], s["over33"], eb, pb, en, hat, dc,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			1 if dragon else 0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
		_win.clear()
	if w.is_over() and not _summary_done:
		_print_room()
		_print_summary("het_luot=" + w.result)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if not _summary_done and not _all.is_empty():
			_print_room()
			_print_summary("dung")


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
	print("HN-PHONG phong=%d giay=%.1f khung=%d fps=%.1f tb=%.2f p99=%.2f max=%.2f tre20=%d tre33=%d dan_dich_max=%d quai_max=%d" % [
		_room_index, _t - _room_t0, _room.size(), s["fps"], s["mean"], s["p99"], s["max"], s["over20"], s["over33"],
		int(_room_max["dan_dich"]), int(_room_max["quai"])])


func _print_summary(reason: String) -> void:
	_summary_done = true
	var s := _stats(_all)
	print("HN-TONG %s giay=%.1f khung=%d fps=%.1f tb=%.2f p99=%.2f max=%.2f tre20=%d tre33=%d dan_dich_max=%d dan_ta_max=%d quai_max=%d hat_max=%d dc_max=%d rong_giay=%.1f" % [
		reason, _t, _all.size(), s["fps"], s["mean"], s["p99"], s["max"], s["over20"], s["over33"], int(_max["dan_dich"]),
		int(_max["dan_ta"]), int(_max["quai"]), int(_max["hat"]), int(_max["dc"]), _dragon_s])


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
