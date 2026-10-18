class_name PerfProbe
extends Node
## Cảnh đo hiệu năng CÓ VẼ (docs/08 M0b tiêu chí 5; 07 §10): 12 quái + 256 đạn địch (bơm lại mỗi khung) + đạn ta, vẽ bằng WorldView
## thật (MultiMesh). Tắt vsync để đo đúng thời gian khung; in khung TB / p99 / max (ms), thời gian CPU mỗi khung (từ đầu khung tới
## `frame_post_draw`), số draw call. Đạt khi p99 thời gian khung < 16,7 ms. Phần mô phỏng thuần (headless) vẫn là tools/do_hieu_nang.gd (luồng A).
##
##   GODOT --path . --always-on-top -- --do-hieu-nang [--khung=600] [--anh=/tmp/hieu_nang.png]
##
## Dựng cảnh giống `do_hieu_nang.gd::_worst_scene` (quái 1e9 máu, phòng coi như sạch nhưng không mời thẻ/mở cửa). Bất tử: main.gd
## tự bật `go_loi.bat_tu` trong tiêu đề lượt khi có `--do-hieu-nang` (không cần thêm `--bat-tu`); setup_scene báo lỗi nếu thiếu.

signal finished(ok: bool)

const TARGET_MS := 16.7
const WARMUP_FRAMES := 60

var rc: RunController
var frames_to_measure: int = 600

var _rng := RandomNumberGenerator.new()
var _frame: int = 0
var _last_us: int = 0
var _start_us: int = 0
var _intervals := PackedFloat64Array()
var _work := PackedFloat64Array()
var _draw_calls := PackedInt32Array()
var _max_bullets: int = 0
var _done: bool = false


## Người lái của cảnh đo: chạy 0,5 s theo hướng xoay dần rồi đứng (giống do_hieu_nang.gd).
class SpinInput:
	extends InputSource

	func next_frame(world: World) -> InputFrame:
		var s := world.step_index
		return InputFrame.new(Vector2.RIGHT.rotated(float(s) * 0.05) if s % 90 < 30 else Vector2.ZERO)


func _ready() -> void:
	process_priority = -100   # chạy trước RunController/WorldView trong mỗi khung: bơm đạn rồi mới bước + vẽ
	_rng.seed = 7
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.frame_post_draw.connect(_on_post_draw)


## Dựng cảnh xấu nhất trên World của `rc` (gọi sau rc.start_new).
func setup_scene() -> void:
	var w := rc.world
	if not bool(w.state.debug.get("bat_tu", false)):
		push_warning("PerfProbe: lượt không bất tử — người chơi có thể chết giữa lúc đo (số đo lạc quan)")
	w.take_events()
	w.enemies.clear()
	w.enemy_bullet_cap = World.ENEMY_BULLET_CAP
	for i in 12:
		var e := Spawner.make_enemy(w, "tom_binh", Vector2(32 + (i % 6) * 38, 60 + int(i / 6.0) * 60), false)
		e.spawn_steps = 0
		e.hp = 1.0e9
		e.hp_max = 1.0e9
		w.add_enemy(e)
	w.take_events()
	w.room.cleared = true
	w.room.card_delay_steps = -1
	rc.override_source = SpinInput.new()
	rc.save_enabled = false
	rc.record_to_disk = false


func _process(_delta: float) -> void:
	if rc == null or rc.world == null:
		return
	if _done:
		_pump(rc.world)   # đo xong vẫn giữ cảnh đầy đạn (để --anh chụp được cảnh xấu nhất)
		return
	var now := Time.get_ticks_usec()
	_start_us = now
	if _last_us > 0 and _frame > WARMUP_FRAMES:
		_intervals.append(float(now - _last_us) / 1000.0)
		_draw_calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_last_us = now
	_frame += 1
	var w := rc.world
	_pump(w)
	_max_bullets = maxi(_max_bullets, w.enemy_bullets.count + w.player_bullets.count)
	if _intervals.size() >= frames_to_measure:
		_report()


## Bơm đạn địch lên đủ trần 256 (cỡ 6/8/10, loại A/B ngẫu nhiên).
func _pump(w: World) -> void:
	while w.enemy_bullets.count < World.ENEMY_BULLET_CAP:
		var p := Vector2(_rng.randf_range(24, 232), _rng.randf_range(24, 300))
		var r: float = [3.0, 4.0, 5.0][_rng.randi() % 3]
		w.spawn_enemy_bullet(p, Vector2.RIGHT.rotated(_rng.randf() * TAU) * 90.0, r, 8.0, _rng.randi() % 2)


func _on_post_draw() -> void:
	if _start_us > 0 and _frame > WARMUP_FRAMES + 1 and not _done:
		_work.append(float(Time.get_ticks_usec() - _start_us) / 1000.0)


static func _stats(a: PackedFloat64Array) -> Dictionary:
	if a.is_empty():
		return {"mean": 0.0, "p99": 0.0, "max": 0.0}
	var s := a.duplicate()
	s.sort()
	var sum := 0.0
	for x in a:
		sum += x
	return {"mean": sum / a.size(), "p99": s[mini(s.size() - 1, int(s.size() * 0.99))], "max": s[s.size() - 1]}


func _report() -> void:
	_done = true
	if RenderingServer.frame_post_draw.is_connected(_on_post_draw):
		RenderingServer.frame_post_draw.disconnect(_on_post_draw)
	var fi := _stats(_intervals)
	var wk := _stats(_work)
	var dc := 0
	for d in _draw_calls:
		dc = maxi(dc, d)
	var ok := float(fi["p99"]) < TARGET_MS
	print("Đo hiệu năng có vẽ (%d khung, 12 quái, tới %d đạn, vsync tắt): khung TB %.2f ms, p99 %.2f ms, max %.2f ms; CPU khung TB %.2f ms, p99 %.2f ms; draw call tối đa %d → %s (mục tiêu p99 < %.1f ms)" % [
		_intervals.size(), _max_bullets, fi["mean"], fi["p99"], fi["max"], wk["mean"], wk["p99"], dc, "ĐẠT" if ok else "CHƯA ĐẠT", TARGET_MS])
	finished.emit(ok)
