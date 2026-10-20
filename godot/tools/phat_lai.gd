extends SceneTree
## Phát lại / ghi bản ghi lượt chơi (docs/07 §7, §9.2). Chạy trong games/lac-long-quan/godot/:
##
##   GODOT --headless --path . -s res://tools/phat_lai.gd                       # phát lại mọi tests/phat_lai/*.json 3 lần, so bam_cuoi
##   GODOT --headless --path . -s res://tools/phat_lai.gd -- --tep=<file.json> --lan=3
##   GODOT --headless --path . -s res://tools/phat_lai.gd -- --ghi-lai          # sau khi đổi luật / AI / dữ liệu / sơ đồ có chủ ý
##   GODOT --headless --path . -s res://tools/phat_lai.gd -- --tao=res://tests/phat_lai/m0b_c1.json --seed=20261018 --giay=150 --bat-tu
##        # sinh bản ghi mới bằng DemoPilot (đi, đứng bắn, đổi thẻ 1 lần, chọn thẻ, đi BFS tới cửa); tham số lưu ở khóa `tao_boi`
##   ... --tao=res://tests/phat_lai/m2_c1.json --seed=20261020 --giay=1500 --bat-tu --tuy-chon='{"ho_so": {...}, "go_loi": {"chet_o_phong": 12}, "hoi_sinh": "ad"}'
##        # M2: `--tuy-chon` (JSON) = DemoPilot.generate opts — ho_so (Mặt Trống, vũ khí), vu_khi, go_loi thêm, cai_dat_luat thêm, hoi_sinh
##
## `--ghi-lai`:
##   - Bản ghi có `tao_boi` (sinh bằng --tao, mọi tests/phat_lai/*.json): **sinh lại** từ đúng tham số đó dưới luật hiện tại —
##     `cong_cu = "DemoPilot"` bằng DemoPilot.generate, `"BotInput"` (mo_phong.gd --ghi, luồng C) bằng BotSim.run — (input/decisions ghi
##     theo bước tuyệt đối nên đổi luật là đổi diễn biến — không thể chỉ chép băm), rồi phát lại 3 lần.
##   - Bản ghi không có `tao_boi` (lượt chơi thật, user://phat_lai/): đặt phien_ban_luat = RunState.RULES_VERSION; nếu phát lại
##     không lỗi và 3 lần cùng băm thì chép bam_cuoi mới (đổi băm mà không đổi diễn biến); có lỗi thì từ chối.
## Đổi luật có chủ ý thì tăng `RunState.RULES_VERSION` (scripts/core/run_state.gd) rồi chạy --ghi-lai (07 §9.2).
##
## In mỗi lần: "<file> lần N: <băm> (khớp | LỆCH)"; mã thoát 1 nếu lệch hoặc lỗi. Bản ghi mang `dau_van` (RunRecorder.fingerprint:
## SHA-256 data/ + scripts/core/ lúc ghi) → lệch thì in "data đổi" / "lõi đổi" / "Y NGUYÊN → lỗi tất định".

const DEFAULT_DIR := "res://tests/phat_lai"


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var code := 0
	if args.has("tao"):
		var opts: Variant = JSON.parse_string(str(args.get("tuy-chon", "{}")))
		code = _create(str(args["tao"]), str(args.get("seed", "1")).to_int(), float(str(args.get("giay", "120"))), args.has("bat-tu"),
			opts if opts is Dictionary else {})
	else:
		var files := PackedStringArray()
		if args.has("tep"):
			files.append(str(args["tep"]))
		else:
			var dir := DirAccess.open(DEFAULT_DIR)
			if dir != null:
				for f in dir.get_files():
					if f.ends_with(".json"):
						files.append(DEFAULT_DIR + "/" + f)
		var times := int(str(args.get("lan", "3")))
		for f in files:
			if args.has("ghi-lai"):
				code = maxi(code, _rewrite(f, times))
			else:
				code = maxi(code, _replay(RunRecorder.load_json(f), f, times)["code"])
	RulesData.reset_default()
	EnemyAI.clear_cache()
	quit(code)


## Phát lại `times` lần. Trả {"code", "consistent" (không lỗi + mọi lần cùng băm), "hash"}.
func _replay(rec: Dictionary, path: String, times: int) -> Dictionary:
	if rec.is_empty():
		printerr("Không đọc được ", path)
		return {"code": 1, "consistent": false, "hash": ""}
	var code := 0
	var consistent := true
	var first := ""
	var t0 := Time.get_ticks_msec()
	for i in maxi(1, times):
		var r := RunRecorder.replay(rec)
		var h := str(r["hash"])
		var errs: PackedStringArray = r["errors"]
		for e in errs:
			printerr("  ", e)
			code = 1
			consistent = false
		if first == "":
			first = h
		elif h != first:
			code = 1
			consistent = false
		var match_str := "khớp" if h == str(rec.get("bam_cuoi", "")) else "LỆCH (bam_cuoi %s)" % str(rec.get("bam_cuoi", ""))
		var w: World = r["world"]
		print("%s lần %d: %s — %s · bước %d · phòng %d · %s" % [path.get_file(), i + 1, h, match_str, w.step_index,
			w.state.room_index, w.result if w.result != "" else "đang chơi"])
		if h != str(rec.get("bam_cuoi", "")):
			code = 1
	if code != 0:
		print("  Lý do có thể: ", RunRecorder.drift_reason(rec))
	print("  (%d lần, %.2f s)" % [times, (Time.get_ticks_msec() - t0) / 1000.0])
	return {"code": code, "consistent": consistent, "hash": first}


func _rewrite(path: String, times: int) -> int:
	var rec := RunRecorder.load_json(path)
	if rec.is_empty():
		printerr("Không đọc được ", path)
		return 1
	var gen: Variant = rec.get("tao_boi", null)
	if gen is Dictionary and str((gen as Dictionary).get("cong_cu", "")) == "BotInput":
		return _regen_bot(path, rec, gen, times)
	if gen is Dictionary and str((gen as Dictionary).get("cong_cu", "")) != "DemoPilot":
		printerr("%s: tao_boi.cong_cu = '%s' chưa hỗ trợ sinh lại (DemoPilot, BotInput)" % [path.get_file(), str((gen as Dictionary).get("cong_cu"))])
		return 1
	if gen is Dictionary:
		var g: Dictionary = gen
		print("%s: sinh lại bằng %s (seed %s, %s s%s)" % [path.get_file(), str(g.get("cong_cu", "DemoPilot")), str(g.get("seed")),
			str(g.get("giay")), ", bất tử" if bool(g.get("bat_tu", false)) else ""])
		var opts := {}
		for k: String in ["ho_so", "vu_khi", "go_loi", "cai_dat_luat", "hoi_sinh"]:
			if g.has(k):
				opts[k] = g[k]
		var c := _create(path, str(g.get("seed", "1")).to_int(), float(str(g.get("giay", "120"))), bool(g.get("bat_tu", false)), opts)
		if c != 0:
			return c
		return int(_replay(RunRecorder.load_json(path), path, times)["code"])
	rec["phien_ban_luat"] = RunState.RULES_VERSION
	var r := _replay(rec, path, times)
	if not bool(r["consistent"]):
		printerr("  Không ghi lại: phát lại có lỗi hoặc các lần không khớp nhau. Bản ghi không có `tao_boi` (lượt chơi thật):")
		printerr("  input/decisions theo bước tuyệt đối không còn khớp luật mới — bỏ bản ghi này hoặc ghi một lượt mới.")
		return 1
	rec["bam_cuoi"] = str(r["hash"])
	rec["dau_van"] = RunRecorder.fingerprint()
	var err := RunRecorder.save_json(rec, ProjectSettings.globalize_path(path))
	print("  Đã ghi lại bam_cuoi = %s, phien_ban_luat = %d (%s)" % [rec["bam_cuoi"], RunState.RULES_VERSION, error_string(err)])
	return 0 if err == OK else 1


## Bản ghi do bot sinh (`mo_phong.gd --ghi`, tao_boi.cong_cu = "BotInput"): chạy lại BotSim với đúng tiêu đề + mức bot + số giây.
func _regen_bot(path: String, rec: Dictionary, g: Dictionary, times: int) -> int:
	var bs: GDScript = load("res://scripts/bot/bot_sim.gd") as GDScript
	if bs == null:
		printerr("%s: không nạp được scripts/bot/bot_sim.gd (luồng C)" % path.get_file())
		return 1
	var h := RunRecorder.header_of(rec)
	h["phien_ban_luat"] = RunState.RULES_VERSION
	print("%s: sinh lại bằng BotInput (bot %s, seed %s, %s s)" % [path.get_file(), str(g.get("bot")), str(g.get("seed")), str(g.get("giay"))])
	# `dung_phong` (mo_phong --dung-phong / --luyen-trum, luồng C): truyền làm `stop_room` của BotSim.run (tham số thứ 8).
	var r: Dictionary = bs.call("run", h, str(g.get("bot", "trung_binh")), World.steps(float(str(g.get("giay", "120")))),
		str(g.get("hoi_sinh", "no")), true, float(bs.get_script_constant_map().get("DEFAULT_ROOM_CAP_S", 120.0)), null,
		int(g.get("dung_phong", 0)))
	if not r.has("ban_ghi"):
		printerr("  BotSim.run không trả ban_ghi")
		return 1
	var data: Dictionary = r["ban_ghi"]
	data["tao_boi"] = g.duplicate(true)
	data["dau_van"] = RunRecorder.fingerprint()
	var err := RunRecorder.save_json(data, ProjectSettings.globalize_path(path))
	if err != OK:
		printerr("  ghi lỗi: ", error_string(err))
		return 1
	return int(_replay(RunRecorder.load_json(path), path, times)["code"])


## Sinh bản ghi bằng DemoPilot dưới luật hiện tại (DemoPilot.generate); tham số sinh ở `tao_boi` để --ghi-lai sinh lại được.
func _create(path: String, seed_v: int, seconds: float, invulnerable: bool, opts: Dictionary = {}) -> int:
	var data := DemoPilot.generate(seed_v, seconds, invulnerable, null, opts)
	var n := int(data["so_buoc"])
	var w: World = RunRecorder.replay(data)["world"]
	var kinds := {}
	for d: Array in data["decisions"]:
		kinds[str(d[1])] = true
	if not kinds.has("card"):
		push_warning("%s: bản ghi không có quyết định chọn thẻ (tiêu chí M0b (2)) — tăng --giay" % path)
	data["dau_van"] = RunRecorder.fingerprint()
	var err := RunRecorder.save_json(data, ProjectSettings.globalize_path(path))
	print("Đã tạo %s: %d bước, phòng %d, %d quyết định (%s), %d dòng input, băm %s (%s)" % [path, n, w.state.room_index,
		(data["decisions"] as Array).size(), ", ".join(PackedStringArray(kinds.keys())), (data["input"] as Array).size(),
		data["bam_cuoi"], error_string(err)])
	return 0 if err == OK else 1
