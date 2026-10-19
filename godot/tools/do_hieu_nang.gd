extends SceneTree
## Đo hiệu năng mô phỏng (docs/07 §10, docs/08 M0b tiêu chí 3 và phần mô phỏng của 5). Chạy trong games/lac-long-quan/godot/:
##
##   GODOT --headless --path . -s res://tools/do_hieu_nang.gd                  # cả hai phần
##   GODOT --headless --path . -s res://tools/do_hieu_nang.gd -- --phut=10 --buoc-canh=600
##
## Phần 1 — cảnh xấu nhất: 12 quái + 256 đạn địch (bơm lại mỗi bước) + đạn ta; in thời gian bước trung bình / p99 (µs).
##   Mục tiêu: bước ≤ 0,5 ms trên Mac M1 (07 §10).
## Phần 2 — mô phỏng N phút bằng DemoPilot (bất tử, hết lượt thì chơi lượt mới); mục tiêu 10 phút < 20 s (08 M0b (3)).
## Phần khung hình có vẽ (MultiMesh, p99 < 16,7 ms): `GODOT --path . --always-on-top -- --do-hieu-nang` (main.gd + scripts/view/perf_probe.gd,
## luồng F; cần cửa sổ, không chạy --headless).


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var ok := true
	ok = _worst_scene(int(str(args.get("buoc-canh", "600")))) and ok
	ok = _long_sim(float(str(args.get("phut", "10")))) and ok
	RulesData.reset_default()
	EnemyAI.clear_cache()
	quit(0 if ok else 1)


func _header(seed_v: int) -> Dictionary:
	var st := RunState.new()
	st.seed_value = seed_v
	st.debug = {"bat_tu": true}
	return st.to_header()


func _worst_scene(n_steps: int) -> bool:
	var w := World.new()
	w.start(_header(1))
	w.take_events()
	w.enemies.clear()
	w.enemy_bullet_cap = World.ENEMY_BULLET_CAP
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 12:
		var e := Spawner.make_enemy(w, "tom_binh", Vector2(32 + (i % 6) * 38, 60 + int(i / 6.0) * 60), false)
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
	var ok := mean <= 500.0
	print("Cảnh xấu nhất: %d bước, 12 quái, tới %d đạn — bước trung bình %.0f µs, p99 %.0f µs, max %.0f µs → %s (mục tiêu TB ≤ 500 µs)" % [
		n_steps, max_bullets, mean, p99, sorted[sorted.size() - 1], "ĐẠT" if ok else "CHƯA ĐẠT"])
	return ok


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
