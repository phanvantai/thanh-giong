class_name PerfProbe
extends Node
## Cảnh đo hiệu năng CÓ VẼ (docs/08 M0b tiêu chí 5; 07 §10 "cảnh xấu nhất: 60 đạn + 12 quái + 300 hạt + trùm"): 12 quái + **trùm
## Thuồng Luồng có chuỗi đốt** + 256 đạn địch (bơm lại mỗi khung, gấp 4 lần định nghĩa) + đạn ta + **300 hạt** (nổ lại mỗi khung tới trần)
## + **~20 số nổi trộn kiểu** thường / chí mạng (mộc son) / vàng "Cháy" (review M1 F mục 2: trộn kiểu là chỗ cắt lô vẽ), vẽ bằng WorldView
## thật (MultiMesh), HUD và giấy bật. Tắt vsync để đo đúng thời gian khung; in khung TB / p99 / max (ms), thời gian CPU mỗi khung (từ đầu
## khung tới `frame_post_draw`), số draw call. Đạt khi p99 thời gian khung < 16,7 ms **và** draw call tối đa ≤ 60 (07 §10).
## Phần mô phỏng thuần (headless) vẫn là tools/do_hieu_nang.gd (luồng A).
##
##   tools/pixel3.sh chay --do-hieu-nang [--khung=600] [--anh=/tmp/hieu_nang.png]
##
## Dựng cảnh giống `do_hieu_nang.gd::_worst_scene` (quái 1e9 máu, phòng coi như sạch nhưng không mời thẻ/mở cửa). Bất tử: main.gd
## tự bật `go_loi.bat_tu` trong tiêu đề lượt khi có `--do-hieu-nang` (không cần thêm `--bat-tu`); setup_scene báo lỗi nếu thiếu.

signal finished(ok: bool)

const TARGET_MS := 16.7
const DRAW_CALL_MAX := 60                   # 07 §10
const POPUP_KINDS: PackedStringArray = ["thuong", "chi_mang", "thuong", "vang"]   # trộn kiểu (Hỏa: Cháy xen số thường)
const WARMUP_FRAMES := 60
const LATE_MS := 20.0                       # khung dài hơn → đã rớt nhịp 60 Hz

var rc: RunController
var frames_to_measure: int = 600
var hide_layers: PackedStringArray = PackedStringArray()   # --an=Ten1,Ten2: ẩn lớp con của WorldView / HUD theo tên (tách draw call)
var dragon: bool = false            # --rong: Hóa Rồng lại ngay khi hết (thân rồng + vòng chấm + sóng kết thúc + nổ nhũ nằm trong số đo)
var _dragons: int = 0

var _rng := RandomNumberGenerator.new()
var _frame: int = 0
var _last_us: int = 0
var _start_us: int = 0
var _intervals := PackedFloat64Array()
var _work := PackedFloat64Array()
var _draw_calls := PackedInt32Array()
var _max_bullets: int = 0
var _max_particles: int = 0
var _max_popups: int = 0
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
	var boss := Spawner.make_boss(w, "thuong_luong", Vector2(128, 150), false)
	if boss != null:
		boss.spawn_steps = 0
		boss.hp = 1.0e9
		boss.hp_max = 1.0e9
		w.add_enemy(boss)
	else:
		push_warning("PerfProbe: thiếu dữ liệu trùm thuong_luong — cảnh đo thiếu trùm")
	w.take_events()
	w.room.cleared = true
	w.room.card_delay_steps = -1
	rc.override_source = SpinInput.new()
	rc.save_enabled = false
	rc.record_to_disk = false
	for nm in hide_layers:
		for host: Node in [rc.get_node_or_null("WorldView"), rc.get_node_or_null("HUD/Root"), rc]:
			if host == null:
				continue
			var n := host.get_node_or_null(nm)
			if n == null:
				n = host.find_child(nm, true, false)   # vd. EnemyBullets nằm trong CanvasLayer LopDanDich
			if n is CanvasItem:
				(n as CanvasItem).visible = false
			elif n is CanvasLayer:
				(n as CanvasLayer).visible = false


func _process(_delta: float) -> void:
	if rc == null or rc.world == null:
		return
	if _done:
		_pump(rc.world)   # đo xong vẫn giữ cảnh đầy đạn, hạt, số (để --anh chụp được cảnh xấu nhất)
		_frame += 1
		_pump_view(rc.world)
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
	_pump_view(w)
	_keep_dragon(w)
	_max_bullets = maxi(_max_bullets, w.enemy_bullets.count + w.player_bullets.count)
	if _intervals.size() >= frames_to_measure:
		_report()


## `--rong`: người chơi không ở dạng rồng thì cho Hóa Rồng ngay (đầy Long Khí rồi LongKhi.start_dragon — đúng đường lõi đi khi chạm đúp).
func _keep_dragon(w: World) -> void:
	if not dragon:
		return
	var p := w.player
	if p.state == Player.State.DRAGON or p.state == Player.State.DEAD:
		return
	p.long_khi = float(p.stats.get("lk_max", 100.0))
	LongKhi.start_dragon(w, p)
	_dragons += 1


## Bơm đạn địch lên đủ trần 256 (cỡ 6/8/10, loại A/B ngẫu nhiên).
func _pump(w: World) -> void:
	while w.enemy_bullets.count < World.ENEMY_BULLET_CAP:
		var p := Vector2(_rng.randf_range(24, 232), _rng.randf_range(24, 300))
		var r: float = [3.0, 4.0, 5.0][_rng.randi() % 3]
		w.spawn_enemy_bullet(p, Vector2.RIGHT.rotated(_rng.randf() * TAU) * 90.0, r, 8.0, _rng.randi() % 2)


## Giữ 300 hạt và ~20 số nổi trộn kiểu trên màn (chỉ phần vẽ — không chạm mô phỏng).
func _pump_view(w: World) -> void:
	var wv := rc.get_node_or_null("WorldView") as WorldView
	if wv == null:
		return
	var cols := [UiKit.SON, UiKit.MUC]
	while wv.fx_over.alive_particles() < FxView.PARTICLE_CAP:
		if wv.fx_over.burst(Vector2(_rng.randf_range(20, 236), _rng.randf_range(40, 380)), cols, 24, 1.2, 0.6) <= 0:
			break
	var alive := 0
	for i in WorldView.POPUP_POOL:
		alive += 1 if wv.popup_alive(i) else 0
	if alive < 20 and not w.enemies.is_empty():
		var e: Enemy = w.enemies[_rng.randi() % w.enemies.size()]
		var kind := POPUP_KINDS[_frame % POPUP_KINDS.size()]
		wv._popup("Cháy" if kind == "vang" else str(_rng.randi_range(8, 160)), e.pos + Vector2(_rng.randf_range(-20, 20), 0), kind,
			e.uid + 1000 * (_frame % 3))
	_max_particles = maxi(_max_particles, wv.fx_over.alive_particles())
	_max_popups = maxi(_max_popups, alive)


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
	var ok := float(fi["p99"]) < TARGET_MS and dc <= DRAW_CALL_MAX
	var wv := rc.get_node_or_null("WorldView") as WorldView
	if wv != null:
		# Dựng phòng đầu = nạp nguội nen/truoc/dao_cu (đồng bộ). Chưa tính vào ĐẠT. Phòng sau: WorldView nạp trước theo door_opened.next_map (đo 19/10: 86 ms → 3–20 ms).
		print("Dựng phòng (phòng đầu nạp nền đồng bộ; phòng sau nạp trước từ lúc cửa mở): lần cuối %.1f ms, lớn nhất %.1f ms" % [wv.last_build_room_ms, wv.max_build_room_ms])
	print("Đo hiệu năng có vẽ (%d khung, 12 quái + trùm%s, tới %d đạn, %d hạt, %d số nổi trộn kiểu, vsync tắt): khung TB %.2f ms, p99 %.2f ms, max %.2f ms; CPU khung TB %.2f ms, p99 %.2f ms; draw call tối đa %d → %s (mục tiêu p99 < %.1f ms, draw call ≤ %d)" % [
		_intervals.size(), (", Hóa Rồng %d lần" % _dragons) if dragon else "", _max_bullets, _max_particles, _max_popups, fi["mean"], fi["p99"], fi["max"], wk["mean"], wk["p99"], dc,
		"ĐẠT" if ok else "CHƯA ĐẠT", TARGET_MS, DRAW_CALL_MAX])
	# Android ép vsync (bỏ qua VSYNC_DISABLED): khung TB ≈ 16,7 ms là đang giữ 60 fps, p99 khi đó luôn > 16,7 vì nhịp lệch — in thêm
	# số khung trễ (> 20 ms, tức rớt ít nhất một nhịp) để đọc "60 fps ổn định" của 07 §10 trên máy thật. Không đổi tiêu chí ĐẠT ở trên.
	var late := 0
	for x in _intervals:
		late += 1 if x > LATE_MS else 0
	var locked := absf(float(fi["mean"]) - TARGET_MS) < 0.6
	print("Khung trễ (> %.0f ms): %d / %d (%.1f%%)%s" % [LATE_MS, late, _intervals.size(), 100.0 * late / maxf(1.0, _intervals.size()),
		" — khung TB ≈ 16,7 ms: máy đang ép vsync, đọc 60 fps theo số khung trễ" if locked else ""])
	# Story 007 AC4 (Pixel 3 nguội): p99 khung ≤ 20 ms ở cảnh xấu nhất, draw call ≤ 60. Thêm trung vị draw call — số tối đa dao động ±2
	# giữa các lần chạy (một khung đổi lô), trung vị cho biết mức thường của cảnh.
	var dcs := _draw_calls.duplicate()
	dcs.sort()
	var dc_med := dcs[dcs.size() / 2] if not dcs.is_empty() else 0
	var ok7 := float(fi["p99"]) <= LATE_MS and dc <= DRAW_CALL_MAX
	print("Story 007 (p99 ≤ %.0f ms, draw call ≤ %d): p99 %.2f ms, draw call trung vị %d / tối đa %d → %s" % [LATE_MS, DRAW_CALL_MAX,
		fi["p99"], dc_med, dc, "ĐẠT" if ok7 else "CHƯA ĐẠT"])
	finished.emit(ok)
