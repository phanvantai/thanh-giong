extends RefCounted
## Test tất định, ghi/phát lại, lưu đầu phòng (docs/07 §3.1, §7, §9.2, §9.6).

const PHAT_LAI_DIR := "res://tests/phat_lai"


static func header(seed_v: int, extra: Dictionary = {}) -> Dictionary:
	var T: GDScript = load("res://tests/test_core.gd")
	return T.call("header", seed_v, extra)


static func run_pilot(seed_v: int, n_steps: int, extra: Dictionary = {}) -> World:
	var w := World.new()
	w.strict = true
	w.start(header(seed_v, extra))
	DemoPilot.drive(w, DemoPilot.new(), n_steps)
	return w


func test_determinism_three_runs(t: Object) -> bool:
	var hashes := PackedStringArray()
	var rooms := PackedInt32Array()
	for i in 3:
		var w := run_pilot(7, 60 * 90, {"go_loi": {"bat_tu": true}})
		hashes.append(w.state_hash())
		rooms.append(w.state.room_index)
	t.eq(hashes[0], hashes[1], "lần 1 = lần 2")
	t.eq(hashes[1], hashes[2], "lần 2 = lần 3")
	t.check(rooms[0] >= 2, "90 s đi qua ít nhất 1 phòng (tới phòng %d)" % rooms[0])
	var other := run_pilot(8, 60 * 90, {"go_loi": {"bat_tu": true}})
	t.check(other.state_hash() != hashes[0], "seed khác → băm khác")
	var vulnerable := run_pilot(7, 60 * 30)
	t.check(vulnerable.state_hash() == run_pilot(7, 60 * 30).state_hash(), "tất định cả khi không bất tử")
	return true


func test_record_and_replay(t: Object) -> bool:
	var w := World.new()
	w.strict = true
	var h := header(21, {"go_loi": {"bat_tu": true}})
	w.start(h)
	var rec := RunRecorder.new()
	rec.begin(h)
	DemoPilot.drive(w, DemoPilot.new(), 60 * 75, rec)
	var data := rec.finish(w)
	var kinds := {}
	for d: Array in data["decisions"]:
		kinds[str(d[1])] = true
	t.check(kinds.has("card"), "bản ghi có chọn thẻ")
	t.check(kinds.has("reroll"), "bản ghi có đổi thẻ")
	t.check((data["input"] as Array).size() > 10, "có input nén")
	t.check((data["input"] as Array).size() < int(data["so_buoc"]) / 2, "input chỉ ghi bước đổi giá trị")
	t.eq(typeof(data["seed"]), TYPE_STRING, "seed lưu dạng chuỗi")
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(data))
	var hashes := PackedStringArray()
	for i in 3:
		var r := RunRecorder.replay(parsed)
		t.eq((r["errors"] as PackedStringArray).size(), 0, "phát lại không lỗi: %s" % ", ".join(r["errors"]))
		t.check(bool(r["ok"]), "lần %d: băm khớp bam_cuoi" % (i + 1))
		hashes.append(str(r["hash"]))
	t.eq(hashes[0], hashes[2], "3 lần cùng băm")
	t.eq(hashes[0], w.state_hash(), "phát lại = chơi thật")
	# Đổi một quyết định → băm khác (bản ghi thật sự lái mô phỏng).
	var changed: Dictionary = parsed.duplicate(true)
	var decs: Array = changed["decisions"]
	for d: Array in decs:
		if str(d[1]) == "card":
			d[2] = (int(d[2]) + 1) % 3
			break
	var r2 := RunRecorder.replay(changed)
	t.check(str(r2["hash"]) != hashes[0], "đổi thẻ chọn → băm khác")
	return true


func test_seed_int64_survives(t: Object) -> bool:
	var big := 9007199254740993  # > 2^53: JSON float làm mất
	var h := header(0)
	h["seed"] = str(big)
	var s := RunState.from_header(h)
	t.eq(s.seed_value, big, "seed 64 bit đọc đúng từ chuỗi")
	var back: Dictionary = JSON.parse_string(JSON.stringify(s.to_header()))
	t.eq(RunState.from_header(back).seed_value, big, "qua JSON vẫn đúng")
	var snap: Dictionary = str_to_var(var_to_str(s.to_dict()))
	t.eq(int(snap["seed"]), big, "var_to_str giữ int 64 bit")
	return true


func test_save_load_room_start(t: Object) -> bool:
	var h := header(33, {"go_loi": {"bat_tu": true}})
	var a := World.new()
	a.start(h)
	var pilot := DemoPilot.new()
	for i in 60 * 120:
		if a.room_serial >= 2:
			break
		DemoPilot.drive(a, pilot, 1)
	t.eq(a.state.room_index, 2, "tới phòng 2")
	var snap_text := var_to_str(a.room_snapshot)
	var snap: Dictionary = str_to_var(snap_text)
	t.eq(int(snap["buoc"]), a.step_index, "trạng thái đầu phòng ghi đúng bước")
	var cont := DemoPilot.new()
	cont.use_reroll = false
	DemoPilot.drive(a, cont, 60 * 40)
	var b := World.new()
	b.restore(snap)
	t.eq(b.step_index, int(snap["buoc"]), "nạp lại ở đúng bước")
	var cont2 := DemoPilot.new()
	cont2.use_reroll = false
	DemoPilot.drive(b, cont2, 60 * 40)
	t.eq(b.state_hash(), a.state_hash(), "lưu đầu phòng → tải → chơi tiếp cùng input + decisions = cùng băm")
	# SaveIO: ghi an toàn + .bak
	SaveIO.base_dir = "user://test_luu"
	SaveIO.clear_run()
	t.check(not SaveIO.has_run(), "chưa có lượt")
	t.check(SaveIO.save_run(snap), "ghi lần 1")
	var snap2 := snap.duplicate(true)
	snap2["phong"] = 3
	t.check(SaveIO.save_run(snap2), "ghi lần 2 (lần 1 thành .bak)")
	t.eq(int(SaveIO.load_run()["phong"]), 3, "đọc bản mới")
	var f := FileAccess.open(SaveIO.run_path(), FileAccess.WRITE)
	f.store_string("hỏng {{{")
	f.close()
	t.eq(int(SaveIO.load_run().get("phong", -1)), 2, "bản chính hỏng → đọc .bak")
	t.eq(int(SaveIO.load_run()["seed"]), 33, "seed giữ nguyên kiểu int")
	SaveIO.clear_run()
	t.check(not SaveIO.has_run(), "xóa khi lượt kết thúc")
	SaveIO.base_dir = "user://"
	return true


func test_replay_files(t: Object) -> bool:
	var dir := DirAccess.open(PHAT_LAI_DIR)
	t.check(dir != null, "có thư mục tests/phat_lai")
	if dir == null:
		return true
	var n := 0
	var has_card := false
	for f in dir.get_files():
		if not f.ends_with(".json"):
			continue
		n += 1
		var rec := RunRecorder.load_json(PHAT_LAI_DIR + "/" + f)
		for d: Array in rec.get("decisions", []):
			if str(d[1]) == "card":
				has_card = true
		var hashes := PackedStringArray()
		var why := ""
		for i in 3:
			var r := RunRecorder.replay(rec)
			hashes.append(str(r["hash"]))
			if (r["errors"] as PackedStringArray).size() > 0 and why == "":
				why = RunRecorder.drift_reason(rec)
			t.eq((r["errors"] as PackedStringArray).size(), 0, "%s: phát lại không lỗi %s [%s]" % [f, ", ".join(r["errors"]), why])
		t.check(hashes[0] == hashes[1] and hashes[1] == hashes[2], "%s: 3 lần cùng băm" % f)
		if hashes[0] != str(rec.get("bam_cuoi", "")) and why == "":
			why = RunRecorder.drift_reason(rec)
		t.eq(hashes[0], str(rec.get("bam_cuoi", "")),
			"%s: băm khớp bam_cuoi [%s]" % [f, why if why != "" else "đổi luật có chủ ý: tools/phat_lai.gd -- --ghi-lai"])
	t.check(n >= 1, "có ít nhất 1 bản ghi")
	t.check(has_card, "có bản ghi chọn thẻ qua RunDecision")
	return true


func test_run_controller_clock_and_decisions(t: Object) -> bool:
	var rc := RunController.new()
	rc.save_enabled = false
	rc.record_to_disk = false
	rc.start_new(header(5, {"go_loi": {"bat_tu": true}}))
	var n := 0
	for i in 60:
		n += rc.advance(1.0 / 60.0)
	t.eq(n, 60, "1 s thật = 60 bước")
	t.eq(rc.world.step_index, 60, "World ở bước 60")
	rc.hitstop(0.05)
	n = 0
	for i in 3:
		n += rc.advance(1.0 / 60.0)
	t.eq(n, 0, "khựng hình 50 ms: 3 khung không bước nào")
	rc.hitstop(0.5)
	n = 0
	for i in 12:
		n += rc.advance(1.0 / 60.0)
	t.eq(n, 9, "khựng hình không quá 100 ms mỗi giây (chỉ còn 50 ms)")
	rc.speed = 4.0
	n = rc.advance(1.0 / 60.0)
	t.eq(n, 4, "--toc=4: 4 bước mỗi khung")
	rc.speed = 1.0
	rc.set_paused(true)
	t.eq(rc.advance(0.5), 0, "tạm dừng không bước")
	rc.set_paused(false)
	rc.world.offer_cards()
	t.eq(rc.advance(1.0 / 60.0), 0, "chờ chọn thẻ: không bước")
	t.check(rc.submit_decision("card", 2), "UI chọn thẻ qua RunController")
	t.check(not rc.submit_decision("card", 0), "chọn lần hai bị từ chối")
	t.eq(rc.recorder.decisions.size(), 1, "ghi đúng 1 quyết định")
	t.eq(rc.advance(1.0 / 60.0), 1, "chạy tiếp")
	var rec := rc.recorder.finish(rc.world)
	t.eq(int((rec["decisions"] as Array)[0][0]), int(rec["so_buoc"]) - 1, "quyết định ghi ở bước World đang chờ")
	rc.free()
	return true


func test_run_controller_script_input(t: Object) -> bool:
	var rc := RunController.new()
	rc.save_enabled = false
	rc.record_to_disk = false
	rc.start_new(header(6, {"go_loi": {"bat_tu": true}}))
	var si := ScriptInput.new("giu 100 300\nkeo 0 -40 0.3\ncho 1\nnha\ncho 0.5\nkiem vi_tri\n")
	rc.override_source = si
	for i in 150:
		rc.advance(1.0 / 60.0)
	t.eq(si.errors.size(), 0, "kịch bản chạy qua RunController không lỗi")
	t.check(si.is_finished(), "xong kịch bản")
	t.check(rc.world.player.pos.y < 392.0 - 60.0, "đi lên được > 60 px (y = %.1f)" % rc.world.player.pos.y)
	rc.free()
	return true


# ---------------------------------------------------------------- Bổ sung sau review chéo M0b

## Bỏ lượt giữa phòng (quit lúc World không chờ) vẫn phát lại khớp băm.
func test_replay_quit_mid_room(t: Object) -> bool:
	var rc := RunController.new()
	rc.save_enabled = false
	rc.record_to_disk = false
	rc.override_source = DemoPilot.new()
	rc.start_new(header(12, {"go_loi": {"bat_tu": true}}))
	for i in 120:
		rc.advance(1.0 / 60.0)
	t.check(not rc.world.is_awaiting(), "đang chơi giữa phòng")
	var got: Array = []
	rc.run_finished.connect(func(res: String, rec: Dictionary) -> void: got.append([res, rec]))
	t.check(rc.submit_decision("quit", "abandon"), "bỏ lượt lúc đang chơi")
	t.eq(got.size(), 1, "run_finished phát một lần")
	if got.size() == 1:
		t.eq(str(got[0][0]), "bo", "kết quả bỏ")
		var rec: Dictionary = JSON.parse_string(JSON.stringify(got[0][1]))
		var r := RunRecorder.replay(rec)
		t.eq((r["errors"] as PackedStringArray).size(), 0, "phát lại không lỗi: %s" % ", ".join(r["errors"]))
		t.check(bool(r["ok"]), "băm khớp bam_cuoi")
		t.eq((r["world"] as World).result, "bo", "phát lại cũng kết thúc bằng bỏ lượt")
	rc.free()
	return true


## Lượt tiếp tục từ bản lưu: bản ghi mang `dau_phong` → phát lại dựng lại bằng World.restore, khớp băm.
func test_replay_resumed_run(t: Object) -> bool:
	var a := World.new()
	a.start(header(33, {"go_loi": {"bat_tu": true}}))
	var pilot := DemoPilot.new()
	for i in 60 * 120:
		if a.room_serial >= 2:
			break
		DemoPilot.drive(a, pilot, 1)
	t.eq(a.state.room_index, 2, "tới phòng 2")
	var snap: Dictionary = str_to_var(var_to_str(a.room_snapshot))
	var rc := RunController.new()
	rc.save_enabled = false
	rc.record_to_disk = false
	var p2 := DemoPilot.new()
	p2.use_reroll = false
	rc.override_source = p2
	rc.resume(snap)
	for i in 60 * 40:
		rc.advance(1.0 / 60.0)
	var rec: Dictionary = JSON.parse_string(JSON.stringify(rc.recorder.finish(rc.world)))
	t.check(rec.has("dau_phong"), "bản ghi lượt tiếp tục có dau_phong")
	var r := RunRecorder.replay(rec)
	t.eq((r["errors"] as PackedStringArray).size(), 0, "phát lại không lỗi: %s" % ", ".join(r["errors"]))
	t.check(bool(r["ok"]), "phát lại lượt tiếp tục khớp băm")
	t.eq(str(r["hash"]), rc.world.state_hash(), "= trạng thái chơi thật")
	rc.free()
	return true


func test_replay_rules_version_mismatch(t: Object) -> bool:
	var rec := RunRecorder.load_json(PHAT_LAI_DIR + "/m0b_c1.json")
	rec["phien_ban_luat"] = RunState.RULES_VERSION + 1
	var r := RunRecorder.replay(rec, null, 60)
	var errs: PackedStringArray = r["errors"]
	t.check(errs.size() >= 1 and errs[0].find("phiên bản luật") >= 0, "khác phiên bản luật → lỗi rõ ràng")
	t.check(not bool(r["ok"]), "không ok")
	return true


## Đổi luật có chủ ý: bản ghi cũ không phát lại được dưới luật mới, nhưng sinh lại từ `tao_boi` thì phát lại khớp
## (đúng cách `tools/phat_lai.gd -- --ghi-lai` làm).
func test_regenerate_after_rule_change(t: Object) -> bool:
	var rec := RunRecorder.load_json(PHAT_LAI_DIR + "/m0b_c1.json")
	t.check(rec.get("tao_boi") is Dictionary, "m0b_c1.json có tao_boi (tham số sinh)")
	var changed := RulesData.load_dir(RulesData.DATA_DIR)
	# Nhân vật của fork là Thánh Gióng: tốc chạy nằm ở khóa ghi đè nhan_vat.thanh_giong (không phải gốc Long Quân).
	(changed.player["nhan_vat"] as Dictionary)["thanh_giong"] = ((changed.player["nhan_vat"] as Dictionary)["thanh_giong"] as Dictionary).duplicate()
	((changed.player["nhan_vat"] as Dictionary)["thanh_giong"] as Dictionary)["toc_chay"] = 90.0
	var old := RunRecorder.replay(rec, changed)
	t.check(not bool(old["ok"]), "luật đổi → bản ghi cũ lệch (cần --ghi-lai)")
	var g: Dictionary = rec.get("tao_boi", {})
	var fresh := DemoPilot.generate(str(g.get("seed", "1")).to_int(), 30.0, bool(g.get("bat_tu", false)), changed)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(fresh))
	var r1 := RunRecorder.replay(parsed, changed)
	var r2 := RunRecorder.replay(parsed, changed)
	t.eq((r1["errors"] as PackedStringArray).size(), 0, "bản sinh lại không lỗi: %s" % ", ".join(r1["errors"]))
	t.check(bool(r1["ok"]) and str(r1["hash"]) == str(r2["hash"]), "bản sinh lại phát lại khớp, 2 lần cùng băm")
	return true


## Hồi sinh tại chỗ được lưu: tắt app sau khi hồi sinh → nạp lại không còn quyền hồi sinh trả phí (02 §10, 04 §8).
func test_revive_in_place_is_saved(t: Object) -> bool:
	SaveIO.base_dir = "user://test_luu_hoi_sinh"
	SaveIO.clear_run()
	var rc := RunController.new()
	rc.record_to_disk = false
	rc.start_new(header(17))
	rc.advance(0.0)   # M2: lưu đầu phòng hoãn sang khung kế (RunController._save_pending)
	t.check(SaveIO.has_run(), "ghi đầu phòng 1")
	rc.world.player.hp = 1
	rc.world.spawn_enemy_bullet(rc.world.player.pos, Vector2.ZERO, 3.0, 8.0)
	rc.advance(1.0 / 60.0)
	t.check(rc.world.is_awaiting() and rc.world.awaiting_kind == "revive", "chết → chờ Hồi sinh?")
	var dead := SaveIO.load_run()
	t.check(bool(dead.get("cho_hoi_sinh", false)), "file lưu cho_hoi_sinh = true ngay khi chết")
	t.check(rc.submit_decision("revive", "ad"), "hồi sinh tại chỗ")
	var after := SaveIO.load_run()
	t.check(not bool(after.get("cho_hoi_sinh", true)), "file lưu cho_hoi_sinh = false sau hồi sinh")
	t.check(bool(after.get("hoi_sinh_tra_phi_da_dung", false)), "file lưu đã dùng hồi sinh trả phí")
	t.eq(int(after.get("phong", 0)), 1, "vẫn là trạng thái đầu phòng")
	# "Tắt app" rồi mở lại.
	var w := World.new()
	w.restore(after)
	t.check(not w.is_awaiting(), "nạp lại không vào bảng Hồi sinh?")
	t.check(not w.apply_decision(RunDecision.new(w.step_index, "revive", "gem")), "không hồi sinh trả phí lần nữa")
	w.take_events()
	w.player.hp = 1
	w.spawn_enemy_bullet(w.player.pos, Vector2.ZERO, 3.0, 8.0)
	w.step(InputFrame.new())
	t.check(w.is_over() and w.result == "thua", "chết lần nữa → Kết quả (hết quyền hồi sinh)")
	rc.free()
	SaveIO.clear_run()
	SaveIO.base_dir = "user://"
	return true
