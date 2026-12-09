extends SceneTree
## Test hành vi chạy thật của AmThanh (luồng E) trong cây cảnh: tween giảm nhạc, lớp 2 trùm, đổi bản, cach_ms, toi_da,
## Ác Mộng, shutdown. Cần frame thật nên KHÔNG chạy trong run_tests.gd (chạy đồng bộ trong _init); test_am_thanh.gd gọi
## file này bằng một tiến trình Godot con và đọc kết quả:
##     GODOT --headless --path . -s res://tests/cay_am_thanh.gd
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


## Chờ tới khi `cond` đúng (kiểm tra sau mỗi khung, khi tween đã chạy bước của khung đó),
## tối đa `toi_da_khung` khung. Thay cho chờ cố định sau fade: máy bận thì timer
## (xử lý trước tween trong cùng khung) có thể phát trước bước tween cuối, đo sai giữa chừng
## (đã thấy lop2_bat đo −11,63 dB ngày 08/12). Hết khung mà chưa đúng thì trả false để test
## fail với đúng giá trị đo được — không chờ vô hạn, không che lỗi thật.
func _cho_den_khi(cond: Callable, toi_da_khung: int = 60) -> bool:
	for i: int in toi_da_khung:
		if cond.call():
			return true
		await process_frame
	return cond.call()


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
	var base_db: float = a.bus_target_db(AudioDirector.BUS_MUSIC)   # thanh âm lượng + trộn bus (tron_db), chưa giảm

	# --- sạch phòng → nhạc giảm 6 dB trong 2 s; vào phòng mới → trả lại ---
	a.play_music("nh_c5", 0.1)
	await _wait(0.3)
	_ok(a.current_music() == "nh_c5", "phat_nhac", "current_music = '%s'" % a.current_music())
	var slot: AudioDirector.MusicSlot = a._slots[a._cur_slot]
	_ok(slot.base.playing and is_equal_approx(slot.base.volume_db, 0.0), "nhac_len_0db",
		"playing=%s volume_db=%.2f" % [slot.base.playing, slot.base.volume_db])
	a.play_sim_event({"type": "room_cleared", "room": 1})
	# giảm dần (tween 2 s), không nhảy ngay: đọc ngay sau sự kiện và sau một khung. Không đo "giữa chừng" theo giờ —
	# máy bận (nhiều agent chạy song song) thì một khung × time_scale 10 có thể vượt cả 2 s.
	var at0: float = a._duck_db
	var tw_ok: bool = a._duck_tween != null and a._duck_tween.is_valid()
	for i: int in 3:
		await process_frame
	var mid: float = a._duck_db
	_ok(at0 > -0.5 and mid < at0 - 0.01 and tw_ok, "giam_nhac_dang_chay",
		"_duck_db lúc đầu = %.2f, sau 3 khung = %.2f, tween=%s" % [at0, mid, tw_ok])
	await _wait(1.0)
	await _wait(1.3)
	await process_frame   # như dưới: timer có thể phát trước bước tween của cùng khung
	await process_frame
	_ok(is_equal_approx(a._duck_db, AudioDirector.DUCK_DB), "giam_nhac_6db", "_duck_db = %.2f" % a._duck_db)
	_ok(absf(_music_bus_db() - (base_db + AudioDirector.DUCK_DB)) < 0.05, "bus_nhac_giam",
		"bus Nhac %.2f dB, cần %.2f" % [_music_bus_db(), base_db + AudioDirector.DUCK_DB])
	a.play_sim_event({"type": "room_started", "room": 2})
	await _wait(0.7)
	# máy bận: một khung dài (> 0,7 s game ở time_scale 10) cho timer phát trước khi tween chạy bước của khung đó
	# (SceneTree xử lý timer trước tween) → chờ thêm 2 khung để tween trả nhạc kịp chạy xong.
	await process_frame
	await process_frame
	_ok(is_equal_approx(a._duck_db, 0.0), "tra_nhac", "_duck_db = %.2f" % a._duck_db)
	_ok(absf(_music_bus_db() - base_db) < 0.05, "bus_nhac_tra", "bus Nhac %.2f dB" % _music_bus_db())

	# --- nhạc trùm: lớp 2 phát đồng bộ, câm tới khi bật ---
	a.play_music("nh_trum", 0.2)
	await _wait(0.5)
	# máy bận (load cao): một khung dài có thể cho timer chạy trước bước tween cuối → chờ thêm 2 khung cho callback dừng bản cũ
	await process_frame
	await process_frame
	slot = a._slots[a._cur_slot]
	var old: AudioDirector.MusicSlot = a._slots[1 - a._cur_slot]
	_ok(a.current_music() == "nh_trum", "doi_ban", "current_music = '%s'" % a.current_music())
	_ok(not old.base.playing, "ban_cu_dung", "bản cũ (%s) vẫn phát sau khi trộn chéo" % old.id)
	var lop: AudioStreamPlayer = slot.layers.get("lop2", null) as AudioStreamPlayer
	_ok(lop != null and lop.playing, "lop2_phat_dong_bo", "lớp 2 không phát cùng bản chính")
	if lop != null:
		_ok(lop.volume_db <= AudioDirector.SILENT_DB + 0.01, "lop2_cam", "lop2 volume_db = %.2f" % lop.volume_db)
		# vị trí phát chỉ nhảy theo từng khối trộn của luồng âm: máy bận thì hai lần đọc liên tiếp có thể rơi hai bên một khối
		# (đã thấy lệch 0,093 s khi nhiều agent chạy cùng lúc). Lấy lệch NHỎ NHẤT qua 4 khung: lớp lệch thật thì không bao giờ < 0,05.
		var lech: float = INF
		for k: int in 4:
			lech = minf(lech, absf(lop.get_playback_position() - slot.base.get_playback_position()))
			await process_frame
		_ok(lech < 0.05, "lop2_cung_vi_tri", "lệch %.3f s" % lech)
		a.set_boss_layer(true)
		# Cứng hoá 09/12: chờ tới khi fade xong thay vì chờ cố định LAYER_FADE + 0,3 s (xem _cho_den_khi).
		var lop2_bat: bool = await _cho_den_khi(func() -> bool: return is_equal_approx(lop.volume_db, 0.0))
		_ok(a.is_boss_layer_on() and lop2_bat, "lop2_bat", "lop2 volume_db = %.2f" % lop.volume_db)
		a.set_boss_layer(false)
		var lop2_tat: bool = await _cho_den_khi(func() -> bool: return lop.volume_db <= AudioDirector.SILENT_DB + 0.01)
		_ok(lop2_tat, "lop2_tat", "lop2 volume_db = %.2f" % lop.volume_db)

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
	var st0: Dictionary = a.stats.duplicate()
	var t0: int = Time.get_ticks_msec()
	_ok(a.play("sfx_trung_quai"), "cach_ms_het", "sau 100 ms phải phát được (bo_tran_khung +%d, bo_uu_tien +%d, bo_dang_thoat +%d)" % [
		int(a.stats["bo_tran_khung"]) - int(st0["bo_tran_khung"]), int(a.stats["bo_uu_tien"]) - int(st0["bo_uu_tien"]),
		int(a.stats["bo_dang_thoat"]) - int(st0["bo_dang_thoat"])] + " khung %d, %d ms sau lần trước" % [Engine.get_process_frames(),
		t0 - int(a._last_played_ms.get("sfx_trung_quai", 0))])
	var meta: Dictionary = a._sfx.get("sfx_tinh_anh_chet", {}) as Dictionary
	var max_same: int = int(meta.get("toi_da", 0))
	for i: int in max_same + 3:
		a.play("sfx_tinh_anh_chet")
	_ok(max_same >= 1 and _count_playing(a, AudioDirector.BUS_SFX, "sfx_tinh_anh_chet") == max_same, "toi_da",
		"đang phát %d tiếng, tối đa %d" % [_count_playing(a, AudioDirector.BUS_SFX, "sfx_tinh_anh_chet"), max_same])
	_ok(a.play_sim_event({"type": "enemy_killed", "elite": false, "boss": true}), "su_kien_trum_chet",
		"enemy_killed boss=true không phát")
	_ok(_count_playing(a, AudioDirector.BUS_SFX, "sfx_trum_chet") == 1, "trum_chet_dang_phat", "không thấy sfx_trum_chet")

	# --- nhạc theo loại phòng (không có RunController: dùng nhạc chương mặc định) ---
	a.handle_run_event({"type": "room_started", "room": 10, "map_id": "c1_phu", "room_type": "phu"}, null)
	await _wait(0.3)
	_ok(a.current_music() == "nh_trum", "phong_phu_nh_trum", "current_music = '%s'" % a.current_music())
	a.handle_run_event({"type": "enemy_hit", "uid": 1, "boss": true, "hp_ratio": 0.2, "crit": false}, null)
	_ok(a.is_boss_layer_on(), "lop2_theo_mau_trum", "trùm 20% máu chưa bật lớp 2")
	a.handle_run_event({"type": "enemy_killed", "uid": 1, "boss": true, "elite": false}, null)
	_ok(not a.is_boss_layer_on(), "lop2_tat_khi_trum_chet", "lớp 2 còn bật sau khi trùm chết")
	await _wait(0.1)
	_ok(a._yield_db < -1.0, "nhac_nhuong_trum_chet", "_yield_db = %.2f sau sfx_trum_chet" % a._yield_db)
	a.handle_run_event({"type": "room_started", "room": 5, "map_id": "chung_mieu", "room_type": "mieu"}, null)
	await _wait(1.3)
	var mieu_music: String = "nh_lang" if a._music_meta.has("nh_lang") else "nh_c5"
	_ok(a.current_music() == mieu_music, "phong_mieu_nhac", "current_music = '%s'" % a.current_music())
	_ok(mieu_music == "nh_lang" or a._duck_db < -5.0, "phong_mieu_yen", "_duck_db = %.2f" % a._duck_db)
	a.handle_run_event({"type": "room_started", "room": 6, "map_id": "c1_01", "room_type": "chien_dau"}, null)
	await _wait(0.8)
	_ok(a.current_music() == "nh_c5" and is_equal_approx(a._duck_db, 0.0), "phong_thuong_tra_nhac",
		"current_music = '%s', _duck_db = %.2f" % [a.current_music(), a._duck_db])

	# --- hết lượt: đoạn ngắn không lặp thay nhạc phòng; Làng: nh_lang lặp ---
	a.handle_run_event({"type": "run_ended", "result": "thua", "room": 6}, null)
	await _wait(0.2)
	var sting: AudioStreamOggVorbis = (a._slots[a._cur_slot] as AudioDirector.MusicSlot).base.stream as AudioStreamOggVorbis
	_ok(a.current_music() == "st_thua" and sting != null and not sting.loop, "het_luot_thua_st_thua",
		"current_music = '%s', loop = %s" % [a.current_music(), sting.loop if sting != null else "-"])
	a.handle_run_event({"type": "run_ended", "result": "thang", "room": 20}, null)
	await _wait(0.2)
	_ok(a.current_music() == "st_thang", "het_luot_thang_st_thang", "current_music = '%s'" % a.current_music())
	a.handle_run_event({"type": "run_ended", "result": "bo", "room": 3}, null)
	_ok(a.current_music() == "", "bo_luot_tat_nhac", "current_music = '%s'" % a.current_music())
	_ok(a.play_village_music(), "nhac_lang_phat", "current_music = '%s'" % a.current_music())
	await _wait(0.2)
	var lang: AudioStreamOggVorbis = (a._slots[a._cur_slot] as AudioDirector.MusicSlot).base.stream as AudioStreamOggVorbis
	_ok(a.current_music() == "nh_lang" and lang != null and lang.loop, "nhac_lang_lap",
		"current_music = '%s'" % a.current_music())
	# lời kết / tranh truyện (06 §7.2 "Rồng Tiên"): nh_ket lặp, gọi ngoài lượt
	_ok(a.play_ending_music(0.05), "nhac_ket_phat", "current_music = '%s'" % a.current_music())
	await _wait(0.2)
	var ket: AudioStreamOggVorbis = (a._slots[a._cur_slot] as AudioDirector.MusicSlot).base.stream as AudioStreamOggVorbis
	_ok(a.current_music() == "nh_ket" and ket != null and ket.loop, "nhac_ket_lap", "current_music = '%s'" % a.current_music())
	a.handle_run_event({"type": "room_started", "room": 6, "map_id": "c1_01", "room_type": "chien_dau"}, null)
	await _wait(0.8)
	_ok(a.current_music() == "nh_c5", "luot_moi_nhac_chuong", "current_music = '%s'" % a.current_music())

	# --- cận chết: tim đập lặp + nhạc lùi; hồi máu qua ngưỡng ra thì tắt ---
	a.handle_run_event({"type": "player_hit", "amount": 30, "hp": 20, "hp_max": 100}, null)
	await _wait(0.6)
	_ok(a.is_low_hp() and a.is_loop_playing(a._low_hp_handle), "can_chet_bat", "tim không đập ở 20% máu")
	# driver Dummy không trộn âm nên `playing` không chứng minh lặp: kiểm thẳng stream của vòng lặp
	var lp_player: AudioStreamPlayer = a._loops.get(a._low_hp_handle, null) as AudioStreamPlayer
	var wav: AudioStreamWAV = lp_player.stream as AudioStreamWAV if lp_player != null else null
	_ok(wav != null and wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.loop_begin == 0
		and wav.loop_end == int(wav.get_length() * wav.mix_rate) and wav.loop_end > 0, "can_chet_lap",
		"stream tim đập không đặt lặp trọn bản: %s" % (
			"không phải WAV" if wav == null else "loop_mode=%d loop_end=%d" % [wav.loop_mode, wav.loop_end]))
	_ok(a._low_hp_db < -2.0, "can_chet_nhac_lui", "_low_hp_db = %.2f" % a._low_hp_db)
	a.handle_run_event({"type": "player_healed", "amount": 10, "hp": 30, "hp_max": 100}, null)
	_ok(a.is_low_hp(), "can_chet_tre", "30% máu (dưới ngưỡng ra 32%) phải còn bật")
	a.handle_run_event({"type": "player_healed", "amount": 20, "hp": 50, "hp_max": 100}, null)
	await _wait(0.7)
	_ok(not a.is_low_hp() and is_equal_approx(a._low_hp_db, 0.0), "can_chet_tat", "_low_hp_db = %.2f" % a._low_hp_db)
	# stop_all_sfx giữa lúc cận chết: nhạc không được kẹt ở −3 dB
	a.handle_run_event({"type": "player_hit", "amount": 30, "hp": 20, "hp_max": 100}, null)
	await _wait(0.6)
	a.stop_all_sfx()
	await _wait(0.6)
	_ok(not a.is_low_hp() and is_equal_approx(a._low_hp_db, 0.0) and a._loops.is_empty(), "dung_het_tra_nhac_can_chet",
		"_low_hp_db = %.2f, còn %d vòng lặp" % [a._low_hp_db, a._loops.size()])

	# --- nhạc nhường: tiếng nông + ngắn đến khi đang giữ mức sâu thì không trả nhạc sớm ---
	a.yield_music(-8.0, 3.0)
	await process_frame
	var end0: float = a._yield_hold_end
	a.yield_music(-3.0, 0.3)
	_ok(is_equal_approx(a._yield_target, -8.0) and is_equal_approx(a._yield_hold_end, end0), "nhuong_giu_muc_sau",
		"target %.1f, hết giữ %.2f (trước %.2f)" % [a._yield_target, a._yield_hold_end, end0])
	a.yield_music(-4.0, 5.0)
	var left: float = a._yield_hold_end - a._yield_tween.get_total_elapsed_time()
	_ok(is_equal_approx(a._yield_target, -8.0) and left > 4.9, "nhuong_giu_lau_hon",
		"target %.1f, còn giữ %.2f s" % [a._yield_target, left])
	await _wait(5.0 + AudioDirector.YIELD_RELEASE + 0.3)
	_ok(is_equal_approx(a._yield_db, 0.0), "nhuong_tra_lai", "_yield_db = %.2f" % a._yield_db)

	# --- thẻ theo bậc ---
	var before: int = int(a.stats["phat"])
	await create_timer(0.06, true, false, true).timeout
	a.play_card_flip("than")
	var n_than: int = (a._card_tiers.get("than", []) as Array).size()
	_ok(n_than >= 3 and int(a.stats["phat"]) - before == n_than, "the_than_du_lop",
		"thẻ Thần phát %d tiếng, cần %d (lật + trống đồng + nhũ vàng)" % [int(a.stats["phat"]) - before, n_than])
	# lật thẻ là giao diện: nhũ vàng của thẻ Thần (khai ở HieuUng) phát ở bus GiaoDien — một thanh âm lượng cho cả thẻ
	_ok(_count_playing(a, AudioDirector.BUS_UI, "sfx_nhu_vang") == 1 and _count_playing(a, AudioDirector.BUS_SFX, "sfx_nhu_vang") == 0,
		"the_than_nhu_bus_ui", "nhũ vàng thẻ Thần: GiaoDien %d, HieuUng %d" % [_count_playing(a, AudioDirector.BUS_UI, "sfx_nhu_vang"),
		_count_playing(a, AudioDirector.BUS_SFX, "sfx_nhu_vang")])

	# --- tiếng kèm: Hóa Rồng phát kèm nhũ vàng cùng khung ---
	await create_timer(0.2, true, false, true).timeout
	var p_kem: int = int(a.stats["phat"])
	_ok(a.play_sim_event({"type": "dragon_started"}), "hoa_rong_phat", "dragon_started không phát")
	_ok(int(a.stats["phat"]) - p_kem == 2 and _count_playing(a, AudioDirector.BUS_SFX, "sfx_nhu_vang") >= 1, "hoa_rong_kem_nhu",
		"phát %d tiếng, nhũ vàng đang phát %d" % [int(a.stats["phat"]) - p_kem, _count_playing(a, AudioDirector.BUS_SFX, "sfx_nhu_vang")])
	# tiếng kèm theo bus tiếng chính: kỹ năng Thần (GiaoDien) → nhũ vàng ở GiaoDien
	await create_timer(0.2, true, false, true).timeout
	a.stop_all_sfx()
	var p_than: int = int(a.stats["phat"])
	_ok(a.play("sfx_ky_nang_than"), "ky_nang_than_phat", "sfx_ky_nang_than không phát")
	_ok(int(a.stats["phat"]) - p_than == 2 and _count_playing(a, AudioDirector.BUS_UI, "sfx_nhu_vang") == 1
		and _count_playing(a, AudioDirector.BUS_SFX, "sfx_nhu_vang") == 0, "kem_theo_bus_chinh",
		"kỹ năng Thần: phát %d, nhũ GiaoDien %d, HieuUng %d" % [int(a.stats["phat"]) - p_than,
		_count_playing(a, AudioDirector.BUS_UI, "sfx_nhu_vang"), _count_playing(a, AudioDirector.BUS_SFX, "sfx_nhu_vang")])

	# --- tự gắn RunController vào cây cảnh, nghe sự kiện thật ---
	var rc: RunController = RunController.new()
	rc.save_enabled = false
	rc.record_to_disk = false
	rc.override_source = DemoPilot.new()
	root.add_child(rc)
	_ok(a.is_attached() and a._rc == rc, "tu_gan_run_controller", "RunController vào cây không được gắn")
	var st: RunState = RunState.new()
	st.seed_value = 20261018
	st.debug = {"bat_tu": true}
	var ev0: int = int(a.stats["su_kien"])
	var ph0: int = int(a.stats["phat"])
	rc.start_new(st.to_header())
	await _wait(0.3)
	_ok(a.current_music() == "nh_c5", "rc_nhac_chuong", "current_music = '%s'" % a.current_music())
	# đã gắn RC: lệnh nhạc từ ngoài (view cũ) bị bỏ — AmThanh là nơi duy nhất điều khiển nhạc trong lượt
	var bo0: int = int(a.stats["bo_goi_tay"])
	a.play_music("nh_trum", 0.05)
	a.set_boss_layer(true)
	await _wait(0.2)
	_ok(a.current_music() == "nh_c5" and not a.is_boss_layer_on() and int(a.stats["bo_goi_tay"]) - bo0 == 2,
		"nhac_ngoai_bi_bo", "current_music = '%s', lớp 2 = %s" % [a.current_music(), a.is_boss_layer_on()])
	_ok(not a.play_ending_music() and a.current_music() == "nh_c5" and int(a.stats["bo_goi_tay"]) - bo0 == 3,
		"nhac_ket_giua_luot_bi_bo", "current_music = '%s'" % a.current_music())
	await _wait(4.0)
	_ok(int(a.stats["su_kien"]) - ev0 > 5, "rc_nghe_su_kien", "chỉ %d sự kiện" % (int(a.stats["su_kien"]) - ev0))
	_ok(int(a.stats["phat"]) - ph0 > 2, "rc_phat_am", "chỉ %d tiếng" % (int(a.stats["phat"]) - ph0))
	_ok(not a.play_sim_event({"type": "enemy_hit", "crit": false}), "goi_tay_bi_bo", "đã gắn RC mà gọi tay vẫn phát (phát đôi)")
	# lượt đã hết (run_ended) mà RC chưa rời cây: màn lời kết vẫn gọi được nhạc lời kết
	a.handle_run_event({"type": "run_ended", "result": "thang", "room": 20}, rc.world)
	_ok(a.play_ending_music(0.05) and a.current_music() == "nh_ket", "nhac_ket_sau_run_ended",
		"current_music = '%s'" % a.current_music())
	root.remove_child(rc)
	_ok(not a.is_attached(), "nha_run_controller", "RC rời cây mà vẫn gắn")
	rc.free()

	# --- tự suy từ trạng thái World: lội nước nông (World thật, sửa lưới cho test); quái húc đâm cọc / đá / nước sâu ---
	var w2: World = World.new()
	var st2: RunState = RunState.new()
	st2.seed_value = 777
	st2.debug = {"bat_tu": true}
	w2.start(st2.to_header())
	var pc: Vector2i = Grid.cell_of(w2.player.pos)
	var dir_x: int = 1 if pc.x < Grid.W / 2 else -1
	for k: int in range(1, 5):
		w2.grid.set_tile(pc + Vector2i(dir_x * k, 0), Grid.SHALLOW)
	w2.grid.set_tile(pc, Grid.FLOOR)
	w2.player.pos = Grid.cell_center(pc)
	await create_timer(0.2, true, false, true).timeout
	a.stop_all_sfx()
	a._reset_wade()
	a._tick_wading(w2)
	var lo0: int = _count_playing(a, AudioDirector.BUS_SFX, "sfx_loi_nuoc")
	w2.player.pos = Grid.cell_center(pc + Vector2i(dir_x, 0))
	a._tick_wading(w2)
	_ok(lo0 == 0 and _count_playing(a, AudioDirector.BUS_SFX, "sfx_loi_nuoc") == 1, "loi_nuoc_buoc_dau",
		"bước xuống nước: %d → %d tiếng" % [lo0, _count_playing(a, AudioDirector.BUS_SFX, "sfx_loi_nuoc")])
	# không await giữa các bước: AmThanh chưa gắn RunController thì _process mỗi khung xóa trạng thái lội. Bỏ khoảng cách_ms
	# bằng tay; driver Dummy (headless) không trộn âm nên tiếng cũ không hết "playing" → dọn kênh cho tiếng ưu tiên 0.
	a._last_played_ms.erase("sfx_loi_nuoc")
	a.stop_all_sfx()
	var ph_w: int = int(a.stats["phat"])
	w2.player.pos += Vector2(dir_x * 10.0, 0.0)
	a._tick_wading(w2)
	_ok(int(a.stats["phat"]) == ph_w, "loi_nuoc_chua_du_buoc", "10 px trong nước đã kêu")
	w2.player.pos += Vector2(dir_x * 12.0, 0.0)
	a._tick_wading(w2)
	_ok(int(a.stats["phat"]) == ph_w + 1, "loi_nuoc_du_buoc", "22 px trong nước: %d tiếng" % (int(a.stats["phat"]) - ph_w))
	a._last_played_ms.erase("sfx_loi_nuoc")
	w2.player.state = Player.State.DRAGON
	w2.player.pos += Vector2(dir_x * 14.0, 0.0)
	a._tick_wading(w2)
	_ok(int(a.stats["phat"]) == ph_w + 1, "loi_nuoc_hoa_rong_im", "Hóa Rồng lướt nước vẫn kêu bước lội")
	w2.player.state = Player.State.STANDING
	# quái húc đâm vật chặn: huc.gd phát enemy_action "dam" + tile → đi qua handle_run_event với World thật
	var en2: Enemy = w2.enemies[0] if not w2.enemies.is_empty() else null
	_ok(en2 != null, "quai_cho_test_huc", "phòng 1 không có quái")
	if en2 != null:
		for c: Array in [["coc", "sfx_coc"], ["nuoc_sau", "sfx_rong_trung"], ["tuong", "sfx_dam_da"]]:
			a.stop_all_sfx()
			a._last_played_ms.erase(str(c[1]))
			var ph_d: int = int(a.stats["phat"])
			a.handle_run_event({"type": "enemy_action", "uid": en2.uid, "kind": en2.kind, "action": "dam", "tile": c[0]}, w2)
			_ok(int(a.stats["phat"]) - ph_d == 1 and _count_playing(a, AudioDirector.BUS_SFX, str(c[1])) == 1,
				"huc_dam_" + str(c[0]), "đâm %s: phát %d tiếng, %s đang phát %d" % [c[0], int(a.stats["phat"]) - ph_d, c[1],
				_count_playing(a, AudioDirector.BUS_SFX, str(c[1]))])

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
	a.play_music("nh_c5", 0.05)
	await _wait(0.2)
	_ok(a.current_music() == "nh_c5" and (a._slots[a._cur_slot] as AudioDirector.MusicSlot).base.playing,
		"dung_lai_sau_shutdown", "không phát lại được nhạc sau shutdown")
	a.shutdown()
	_finish()


func _finish() -> void:
	Engine.time_scale = 1.0
	print("KIEM_AM XONG %d" % _fails)
	# chờ 0,2 s THẬT để luồng trộn âm nhả playback rồi mới quit (xem AudioDirector.shutdown). 2 khung là không đủ ở --headless:
	# khung không chờ vsync nên 2 khung < 1 ms, playback của nhạc OGG / WAV vừa dừng còn trong danh sách trộn → "resources still in use".
	await create_timer(0.2, true, false, true).timeout
	quit(0 if _fails == 0 else 1)
