extends SceneTree
## Đo hiệu năng mô phỏng (docs/07 §10, docs/08 M0b tiêu chí 3 và phần mô phỏng của 5). Chạy trong games/lac-long-quan/godot/:
##
##   GODOT --headless --path . -s res://tools/do_hieu_nang.gd                  # cả hai phần
##   GODOT --headless --path . -s res://tools/do_hieu_nang.gd -- --phut=10 --buoc-canh=600 --lan=3
##
## Phần 1 — cảnh xấu nhất: 12 quái + 256 đạn địch (bơm lại mỗi bước) + đạn ta; in thời gian bước trung bình / p99 (µs).
##   Mục tiêu: bước ≤ 0,5 ms trên Mac M1 (07 §10). Chạy hai lưới:
##   (a) `LUOI_CHUAN` — lưới cố định (bản M0b của c1_01, nhúng sẵn ở đây) để số đo **so được qua các lần sửa code**, không trôi khi luồng G
##       vẽ lại sơ đồ (19/10: c1_01 mới có hồ `~` ở mép phải → quái số 5 cũ hiện **trong** nước sâu, `_push_out` mỗi bước — số đo sai);
##   (b) phòng 1 thật (`chuong.so_do_phong_1`), quái đặt **chỉ trên ô đi được** — chi phí AI theo hình phòng hiện hành.
##   Đo khi máy rảnh (`uptime` load < 4); nhiều agent chạy song song làm TB / p99 tăng gấp 2–3.
##   Mỗi lưới đo `--lan` lần (mặc định 3), chấm ĐẠT/CHƯA ĐẠT theo **trung vị** TB các lần — một lần đo dính máy bận
##   (19/10: load 7,5 → lần đầu 548 µs, các lần sau 400–407 µs) không làm cả công cụ trả mã 1. Dòng kết quả in kèm load của máy.
## Phần 2 — mô phỏng N phút bằng DemoPilot (bất tử, hết lượt thì chơi lượt mới); mục tiêu 10 phút < 20 s (08 M0b (3)).
## Phần khung hình có vẽ (MultiMesh, p99 < 16,7 ms): `tools/pixel3.sh chay --do-hieu-nang` (main.gd + scripts/view/perf_probe.gd,
## luồng F; cần cửa sổ, không chạy --headless).


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var ok := true
	print("Load máy lúc đo: %s" % _load_text())
	ok = _worst_scene(int(str(args.get("buoc-canh", "600"))), maxi(1, int(str(args.get("lan", "3"))))) and ok
	ok = _long_sim(float(str(args.get("phut", "10")))) and ok
	RulesData.reset_default()
	EnemyAI.clear_cache()
	quit(0 if ok else 1)


func _header(seed_v: int) -> Dictionary:
	var st := RunState.new()
	st.seed_value = seed_v
	st.debug = {"bat_tu": true}
	return st.to_header()


## Lưới cố định cho cảnh xấu nhất (bản M0b của c1_01: 4 tảng đá 2 ô). Không đổi lưới này — đổi là mất mốc so sánh.
const LUOI_CHUAN: Array = [
	"######DDD#######", "#..............#", "#..............#", "#..s...b....s..#", "#..............#", "#....##........#",
	"#..........s...#", "#..s...........#", "#..........##..#", "#.....b........#", "#..............#", "#..s.......s...#",
	"#......##......#", "#..............#", "#...b......b...#", "#..............#", "#..##..........#", "#..........s...#",
	"#..s...........#", "#..............#", "#..............#", "#..............#", "#..............#", "#..............#",
	"#.......P......#", "################"]


func _worst_scene(n_steps: int, n_lan: int) -> bool:
	var ok := _worst_scene_median(n_steps, true, n_lan)
	ok = _worst_scene_median(n_steps, false, n_lan) and ok
	return ok


## Đo `n_lan` lần, ĐẠT khi trung vị bước TB ≤ 500 µs (07 §10).
func _worst_scene_median(n_steps: int, fixed_grid: bool, n_lan: int) -> bool:
	var means := PackedFloat64Array()
	for i in n_lan:
		means.append(_worst_scene_on(n_steps, fixed_grid))
	var sorted := means.duplicate()
	sorted.sort()
	var med := sorted[int(sorted.size() / 2.0)]
	var ok := med <= 500.0
	var parts := PackedStringArray()
	for m in means:
		parts.append("%.0f" % m)
	print("  → %s: trung vị %d lần %.0f µs [%s] → %s (mục tiêu ≤ 500 µs; load %s)" % [
		"lưới chuẩn M0b" if fixed_grid else "phòng 1 hiện hành", n_lan, med, ", ".join(parts), "ĐẠT" if ok else "CHƯA ĐẠT", _load_text()])
	return ok


## Load trung bình 1/5/15 phút của máy (macOS `sysctl vm.loadavg`, Linux `/proc/loadavg`); "?" nếu không đọc được.
static func _load_text() -> String:
	if FileAccess.file_exists("/proc/loadavg"):
		var f := FileAccess.open("/proc/loadavg", FileAccess.READ)
		if f != null:
			var parts := f.get_line().split(" ")
			if parts.size() >= 3:
				return "%s %s %s" % [parts[0], parts[1], parts[2]]
	var out: Array = []
	if OS.get_name() == "macOS" and OS.execute("/usr/sbin/sysctl", ["-n", "vm.loadavg"], out) == 0 and out.size() > 0:
		return str(out[0]).strip_edges().trim_prefix("{").trim_suffix("}").strip_edges()
	return "?"


## Ô sàn đi được gần (x, y) nhất trong lưới (tìm theo vòng vuông, thứ tự cố định).
static func _free_spot(g: Grid, want: Vector2, r: float) -> Vector2:
	var c0 := Grid.cell_of(want)
	for rad in 6:
		for oy in range(-rad, rad + 1):
			for ox in range(-rad, rad + 1):
				if maxi(absi(ox), absi(oy)) != rad:
					continue
				var c := c0 + Vector2i(ox, oy)
				if c.x < 1 or c.y < 1 or c.x >= Grid.W - 1 or c.y >= Grid.H - 1:
					continue
				var p := Grid.cell_center(c)
				if g.tile(c) == Grid.FLOOR and not g.circle_blocked(p, r):
					return p
	return want


## Một lần đo; trả bước trung bình (µs).
func _worst_scene_on(n_steps: int, fixed_grid: bool) -> float:
	var w := World.new()
	w.start(_header(1))
	w.take_events()
	w.enemies.clear()
	w.enemy_bullet_cap = World.ENEMY_BULLET_CAP
	if fixed_grid:
		w.grid = Grid.from_rows(LUOI_CHUAN)
		w.nav.invalidate()
		w.props = Props.new()
		w.props.setup(w, {})
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 12:
		var at := Vector2(32 + (i % 6) * 38, 60 + int(i / 6.0) * 60)
		if not fixed_grid:
			at = _free_spot(w.grid, at, 8.0)
		var e := Spawner.make_enemy(w, "tom_binh", at, false)
		e.spawn_steps = 0
		e.hp = 1.0e9
		e.hp_max = 1.0e9
		w.add_enemy(e)
	w.room.cleared = true
	w.room.card_delay_steps = -1
	var times := PackedFloat64Array()
	var max_bullets := 0
	for s in n_steps:
		while w.enemy_bullets.count < World.ENEMY_BULLET_CAP:
			var p := Vector2(rng.randf_range(24, 232), rng.randf_range(24, 300))
			w.spawn_enemy_bullet(p, Vector2.RIGHT.rotated(rng.randf() * TAU) * 90.0, 3.0, 8.0)
		var t0 := Time.get_ticks_usec()
		w.step(InputFrame.new(Vector2.RIGHT.rotated(float(s) * 0.05) if s % 90 < 30 else Vector2.ZERO))
		times.append(float(Time.get_ticks_usec() - t0))
		max_bullets = maxi(max_bullets, w.enemy_bullets.count + w.player_bullets.count)
	var sorted := times.duplicate()
	sorted.sort()
	var mean := 0.0
	for x in times:
		mean += x
	mean /= maxf(1.0, float(times.size()))
	var p99 := sorted[mini(sorted.size() - 1, int(sorted.size() * 0.99))]
	var where := "lưới chuẩn M0b" if fixed_grid else "phòng 1 hiện hành"
	print("Cảnh xấu nhất (%s): %d bước, 12 quái, tới %d đạn — bước trung bình %.0f µs, p99 %.0f µs, max %.0f µs" % [
		where, n_steps, max_bullets, mean, p99, sorted[sorted.size() - 1]])
	return mean


func _long_sim(minutes: float) -> bool:
	var target := World.steps(minutes * 60.0)
	var done := 0
	var runs := 0
	var rooms := 0
	var t0 := Time.get_ticks_msec()
	while done < target:
		var w := World.new()
		w.start(_header(1000 + runs))
		done += DemoPilot.drive(w, DemoPilot.new(), target - done)
		rooms += w.state.room_index
		runs += 1
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	var ok := secs < minutes * 2.0
	print("Mô phỏng %.0f phút (%d bước, %d lượt, %d phòng): %.2f s — ×%.0f thời gian thực → %s (mục tiêu < %.0f s)" % [
		minutes, done, runs, rooms, secs, minutes * 60.0 / maxf(0.001, secs), "ĐẠT" if ok else "CHƯA ĐẠT", minutes * 2.0])
	return ok
