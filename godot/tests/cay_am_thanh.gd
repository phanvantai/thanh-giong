extends SceneTree
## Test hành vi chạy thật của AmThanh (luồng E) trong cây cảnh: tween giảm nhạc, lớp 2 trùm, đổi bản, cach_ms, toi_da,
## Ác Mộng, shutdown. Cần frame thật nên KHÔNG chạy trong run_tests.gd (chạy đồng bộ trong _init); test_am_thanh.gd gọi
## file này bằng một tiến trình Godot con và đọc kết quả:
##     GODOT --headless --path godot -s res://tests/cay_am_thanh.gd
## In mỗi kiểm tra một dòng "KIEM_AM OK <tên>" hoặc "KIEM_AM FAIL <tên>: <chi tiết>", cuối cùng "KIEM_AM XONG <số lỗi>".
## Mã thoát 0 khi không lỗi. Engine.time_scale = 10 để tween 2 s chạy trong 0,2 s thật.

const TIME_SCALE := 10.0

var _fails: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		print("KIEM_AM OK ", name)
	else:
		_fails += 1
		print("KIEM_AM FAIL %s: %s" % [name, detail])


## Chờ `game_s` giây thời gian game (đã nhân time_scale) — tween và timer chạy theo thời gian game.
func _wait(game_s: float) -> void:
	await create_timer(game_s).timeout


func _music_bus_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioDirector.BUS_MUSIC))


func _count_playing(a: AudioDirector, bus: StringName, id: String) -> int:
	var n: int = 0
	var pool: Array = a._pools[bus] as Array
	var ids: PackedStringArray = a._voice_ids[bus]
	for i: int in pool.size():
		if (pool[i] as AudioStreamPlayer).playing and ids[i] == id:
			n += 1
	return n


func _run() -> void:
	await process_frame
	var a: AudioDirector = root.get_node_or_null(AudioDirector.AUTOLOAD_NAME) as AudioDirector
	if a == null:
		_ok(false, "autoload", "không thấy autoload AmThanh (project.godot)")
		_finish()
		return
	Engine.time_scale = TIME_SCALE
	var base_db: float = linear_to_db(a.get_bus_volume(AudioDirector.BUS_MUSIC))

	# --- sạch phòng → nhạc giảm 6 dB trong 2 s; vào phòng mới → trả lại ---
	a.play_music("nh_c1", 0.1)
	await _wait(0.3)
	_ok(a.current_music() == "nh_c1", "phat_nhac", "current_music = '%s'" % a.current_music())
	var slot: AudioDirector.MusicSlot = a._slots[a._cur_slot]
	_ok(slot.base.playing and is_equal_approx(slot.base.volume_db, 0.0), "nhac_len_0db",
		"playing=%s volume_db=%.2f" % [slot.base.playing, slot.base.volume_db])
	a.play_sim_event({"type": "room_cleared", "room": 1})
	await _wait(1.0)
	var mid: float = a._duck_db
	_ok(mid < -1.0 and mid > -5.9, "giam_nhac_dang_chay", "_duck_db giữa chừng = %.2f" % mid)
	await _wait(1.3)
	_ok(is_equal_approx(a._duck_db, AudioDirector.DUCK_DB), "giam_nhac_6db", "_duck_db = %.2f" % a._duck_db)
	_ok(absf(_music_bus_db() - (base_db + AudioDirector.DUCK_DB)) < 0.05, "bus_nhac_giam",
		"bus Nhac %.2f dB, cần %.2f" % [_music_bus_db(), base_db + AudioDirector.DUCK_DB])
	a.play_sim_event({"type": "room_started", "room": 2})
	await _wait(0.7)
	_ok(is_equal_approx(a._duck_db, 0.0), "tra_nhac", "_duck_db = %.2f" % a._duck_db)
	_ok(absf(_music_bus_db() - base_db) < 0.05, "bus_nhac_tra", "bus Nhac %.2f dB" % _music_bus_db())

	# --- nhạc trùm: lớp 2 phát đồng bộ, câm tới khi bật ---
	a.play_music("nh_trum", 0.2)
	await _wait(0.5)
	slot = a._slots[a._cur_slot]
	var old: AudioDirector.MusicSlot = a._slots[1 - a._cur_slot]
	_ok(a.current_music() == "nh_trum", "doi_ban", "current_music = '%s'" % a.current_music())
	_ok(not old.base.playing, "ban_cu_dung", "bản cũ (%s) vẫn phát sau khi trộn chéo" % old.id)
	var lop: AudioStreamPlayer = slot.layers.get("lop2", null) as AudioStreamPlayer
	_ok(lop != null and lop.playing, "lop2_phat_dong_bo", "lớp 2 không phát cùng bản chính")
	if lop != null:
		_ok(lop.volume_db <= AudioDirector.SILENT_DB + 0.01, "lop2_cam", "lop2 volume_db = %.2f" % lop.volume_db)
		_ok(absf(lop.get_playback_position() - slot.base.get_playback_position()) < 0.05, "lop2_cung_vi_tri",
			"lệch %.3f s" % absf(lop.get_playback_position() - slot.base.get_playback_position()))
		a.set_boss_layer(true)
		await _wait(AudioDirector.LAYER_FADE + 0.3)
		_ok(a.is_boss_layer_on() and is_equal_approx(lop.volume_db, 0.0), "lop2_bat", "lop2 volume_db = %.2f" % lop.volume_db)
		a.set_boss_layer(false)
		await _wait(AudioDirector.LAYER_FADE + 0.3)
		_ok(lop.volume_db <= AudioDirector.SILENT_DB + 0.01, "lop2_tat", "lop2 volume_db = %.2f" % lop.volume_db)

	# --- Ác Mộng: mọi lớp nhạc cùng hạ cao độ, bật lọc thông thấp ---
	a.set_nightmare(true)
	var mi: int = AudioServer.get_bus_index(AudioDirector.BUS_MUSIC)
	var fx: int = a._find_effect(mi, "AudioEffectLowPassFilter")
	var all_pitch: bool = true
	for p: AudioStreamPlayer in slot.players():
		all_pitch = all_pitch and is_equal_approx(p.pitch_scale, AudioDirector.NIGHTMARE_PITCH)
	_ok(all_pitch and fx >= 0 and AudioServer.is_bus_effect_enabled(mi, fx), "ac_mong_bat", "pitch/lọc chưa đúng")
	a.set_nightmare(false)
	_ok(is_equal_approx(slot.base.pitch_scale, 1.0) and not AudioServer.is_bus_effect_enabled(mi, fx), "ac_mong_tat",
		"pitch %.3f" % slot.base.pitch_scale)

	# --- hiệu ứng: cach_ms chặn phát lại quá sát; toi_da giới hạn số tiếng cùng id ---
	_ok(a.play("sfx_trung_quai"), "phat_hieu_ung", "play trả false")
	_ok(not a.play("sfx_trung_quai"), "cach_ms_chan", "phát lại ngay (< 35 ms) phải bị chặn")
	await create_timer(0.1, true, false, true).timeout   # 100 ms thật (bỏ qua time_scale)
	_ok(a.play("sfx_trung_quai"), "cach_ms_het", "sau 100 ms phải phát được")
	var meta: Dictionary = a._sfx.get("sfx_tinh_anh_chet", {}) as Dictionary
	var max_same: int = int(meta.get("toi_da", 0))
	for i: int in max_same + 3:
		a.play("sfx_tinh_anh_chet")
	_ok(max_same >= 1 and _count_playing(a, AudioDirector.BUS_SFX, "sfx_tinh_anh_chet") == max_same, "toi_da",
		"đang phát %d tiếng, tối đa %d" % [_count_playing(a, AudioDirector.BUS_SFX, "sfx_tinh_anh_chet"), max_same])
	_ok(a.play_sim_event({"type": "enemy_killed", "elite": false, "boss": true}), "su_kien_trum_chet",
		"enemy_killed boss=true không phát")
	_ok(_count_playing(a, AudioDirector.BUS_SFX, "sfx_trum_chet") == 1, "trum_chet_dang_phat", "không thấy sfx_trum_chet")

	# --- shutdown: dừng hết, nhả stream; dùng lại được ---
	a.shutdown()
	var any_playing: bool = false
	var any_stream: bool = false
	for bus: StringName in a._pools:
		for p: AudioStreamPlayer in a._pools[bus] as Array:
			any_playing = any_playing or p.playing
			any_stream = any_stream or p.stream != null
	for s: AudioDirector.MusicSlot in a._slots:
		for p: AudioStreamPlayer in s.players():
			any_playing = any_playing or p.playing
			any_stream = any_stream or p.stream != null
	_ok(not any_playing and not any_stream, "shutdown", "playing=%s stream=%s" % [any_playing, any_stream])
	_ok(a.current_music() == "", "shutdown_het_nhac", "current_music = '%s'" % a.current_music())
	a.play_music("nh_c1", 0.05)
	await _wait(0.2)
	_ok(a.current_music() == "nh_c1" and (a._slots[a._cur_slot] as AudioDirector.MusicSlot).base.playing,
		"dung_lai_sau_shutdown", "không phát lại được nhạc sau shutdown")
	a.shutdown()
	_finish()


func _finish() -> void:
	Engine.time_scale = 1.0
	print("KIEM_AM XONG %d" % _fails)
	# chờ 2 khung để luồng trộn âm nhả playback rồi mới quit (xem AudioDirector.shutdown)
	await process_frame
	await process_frame
	quit(0 if _fails == 0 else 1)
