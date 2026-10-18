extends SceneTree
## Mô phỏng nhanh không hình bằng bot (docs/07 §9.3). Chạy trong games/lac-long-quan/godot/:
##
##   GODOT --headless --path . -s res://tools/mo_phong.gd -- --lan=20 --seed=1 --bot=trung_binh
##   GODOT --headless --path . -s res://tools/mo_phong.gd -- --tong-phut=10 --bat-tu          # tiêu chí M0b (3): 10 phút mô phỏng < 20 s
##   GODOT --headless --path . -s res://tools/mo_phong.gd -- --chuong=1 --lan=100 --bot=trung_binh --seed-dau=1 --ra=../bao-cao/mp_c1.json
##
## Cờ:
##   --lan=N            số lượt (mặc định 1); seed lượt i = seed + i
##   --seed=N | --seed-dau=N   seed lượt đầu (mặc định 1)
##   --phut=M           cắt mỗi lượt sau M phút mô phỏng (mặc định 20) → kết quả "het_gio"
##   --tong-phut=M      chạy tiếp các seed tới khi đủ M phút mô phỏng tổng (bỏ qua --lan; lượt cuối bị cắt cho vừa)
##   --bot=muc          de | trung_binh | gioi | hoan_hao (bot_profiles.gd)
##   --chuong=N, --do-kho=thuong|ac_mong, --vu-khi=id, --cap-vu-khi=N, --bat-tu
##   --ho-so=<file.json>  hồ sơ meta (lấy các khóa mat_trong, vu_khi, ky_nang_mo — ở gốc hoặc dưới "ho_so")
##   --hoi-sinh=no|ad|gem   chính sách bảng Hồi sinh? (mặc định no)
##   --ra=<file.json>   ghi báo cáo JSON (cấu hình + từng lượt + tổng hợp) — đầu vào cho tools/tong_hop_mo_phong.py (M1)
##   --ghi=<thư mục>    ghi bản phát lại từng lượt (định dạng 07 §7, tao_boi.cong_cu = "BotInput")
##   --kiem-phat-lai    phát lại từng lượt bằng RunRecorder.replay, so băm (kiểm tất định; tốn thêm ≈ thời gian mô phỏng)
##   --im               không in từng lượt
## In: mỗi lượt một dòng; tổng hợp (tỉ lệ thắng, phòng chết trung vị, thời gian phòng, sát thương nhận); thời gian chạy thật,
## số phút mô phỏng, hệ số nhanh hơn thời gian thực, ms/bước. Mã thoát 1 nếu có lượt lỗi/kẹt hoặc phát lại lệch băm;
## mã 2 nếu cờ sai (mức bot / vũ khí / chương / độ khó / hồi sinh lạ, --phut ≤ 0, --tong-phut < 0) — không chạy gì cả.
## Chưa có (M4): --chuoi-luot, --tieu-tien, --quang-cao.


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var code := _main(args)
	RulesData.reset_default()
	EnemyAI.clear_cache()
	quit(code)


func _main(args: Dictionary) -> int:
	for k: String in ["chuoi-luot", "tieu-tien", "quang-cao"]:
		if args.has(k):
			printerr("--%s: mô phỏng chuỗi lượt là việc M4 (07 §9.3), chưa có." % k)
			return 2
	var level := str(args.get("bot", BotProfiles.DEFAULT))
	if not BotProfiles.has_level(level):
		printerr("--bot=%s lạ; có: %s" % [level, ", ".join(BotProfiles.NAMES)])
		return 2
	var seed0 := str(args.get("seed", args.get("seed-dau", "1"))).to_int()
	var runs := maxi(1, str(args.get("lan", "1")).to_int())
	var per_run_min := float(str(args.get("phut", "20")))
	var total_min := float(str(args.get("tong-phut", "0")))
	if per_run_min * 60.0 < World.DT:
		printerr("--phut=%s: mỗi lượt phải dài hơn 0 (ít nhất một bước mô phỏng)" % str(args.get("phut")))
		return 2
	if total_min < 0.0:
		printerr("--tong-phut=%s: phải ≥ 0" % str(args.get("tong-phut")))
		return 2
	var revive := str(args.get("hoi-sinh", "no"))
	if not revive in ["no", "ad", "gem"]:
		printerr("--hoi-sinh=%s lạ; có: no, ad, gem" % revive)
		return 2
	var check_replay := args.has("kiem-phat-lai")
	var quiet := args.has("im")
	var opts := {
		"chuong": int(str(args.get("chuong", "1"))),
		"do_kho": str(args.get("do-kho", "thuong")),
		"vu_khi": str(args.get("vu-khi", "lao_dong")),
		"bat_tu": args.has("bat-tu"),
	}
	if args.has("cap-vu-khi"):
		opts["cap_vu_khi"] = int(str(args["cap-vu-khi"]))
	if args.has("ho-so"):
		var hp := str(args["ho-so"])
		var pf := BotSim.load_profile(hp if hp.begins_with("res://") or hp.begins_with("user://") else _out_path(hp))
		if pf.is_empty():
			printerr("--ho-so: không đọc được %s hoặc thiếu khóa mat_trong / vu_khi / ky_nang_mo" % hp)
			return 2
		opts["ho_so"] = pf
	var save_dir := str(args.get("ghi", ""))
	var record := save_dir != "" or check_replay

	var rules := RulesData.get_default()
	if not rules.errors.is_empty():
		for e in rules.errors:
			printerr("Dữ liệu: ", e)
		return 1
	var bad := _check_options(opts, rules)
	if bad != "":
		printerr(bad)
		return 2
	print("Mô phỏng: chương %d %s, bot %s, vũ khí %s%s, %s, seed từ %d" % [opts["chuong"], opts["do_kho"], level, opts["vu_khi"],
		", bất tử" if opts["bat_tu"] else "", ("tới khi đủ %.1f phút mô phỏng" % total_min) if total_min > 0.0 else ("%d lượt" % runs), seed0])

	var reports: Array = []
	var code := 0
	var sim_steps := 0
	var wall_us := 0
	var replay_us := 0
	var i := 0
	while true:
		if total_min > 0.0:
			if float(sim_steps) * World.DT >= total_min * 60.0 - 0.001:
				break
		elif i >= runs:
			break
		var cap_steps := World.steps(per_run_min * 60.0)
		if total_min > 0.0:
			cap_steps = mini(cap_steps, World.steps(total_min * 60.0) - sim_steps)
		var o := opts.duplicate(true)
		o["seed"] = seed0 + i
		var header := BotSim.make_header(o)
		var t0 := Time.get_ticks_usec()
		var r := BotSim.run(header, level, cap_steps, revive, record, BotSim.DEFAULT_ROOM_CAP_S, rules)
		var dt_us := Time.get_ticks_usec() - t0
		if int(r["buoc"]) <= 0:
			# Lượt không chạy bước nào → với --tong-phut vòng lặp sẽ không bao giờ đủ phút; dừng hẳn thay vì chạy mãi.
			printerr("seed %d: lượt không chạy được bước nào (%s) — dừng." % [seed0 + i, "; ".join(PackedStringArray(r["loi"]))])
			code = 1
			break
		wall_us += dt_us
		sim_steps += int(r["buoc"])
		r["thoi_gian_chay_ms"] = snappedf(dt_us / 1000.0, 0.1)
		if not (r["loi"] as Array).is_empty():
			code = 1
		if check_replay:
			var t1 := Time.get_ticks_usec()
			var rp := RunRecorder.replay(r["ban_ghi"], rules)
			replay_us += Time.get_ticks_usec() - t1
			var ok := str(rp["hash"]) == str(r["bam_cuoi"]) and (rp["errors"] as PackedStringArray).is_empty()
			r["phat_lai_khop"] = ok
			if not ok:
				code = 1
				(r["loi"] as Array).append("phát lại lệch băm (%s ≠ %s) %s" % [str(rp["hash"]).left(12), str(r["bam_cuoi"]).left(12),
					"; ".join(rp["errors"])])
		if save_dir != "":
			var path := _out_path(save_dir).path_join("bot_%s_s%d.json" % [level, seed0 + i])
			DirAccess.make_dir_recursive_absolute(path.get_base_dir())
			var err := RunRecorder.save_json(r["ban_ghi"], path)
			if err != OK:
				printerr("Không ghi được ", path, ": ", error_string(err))
				code = 1
		r.erase("ban_ghi")
		if not quiet:
			print(_run_line(r))
		reports.append(r)
		i += 1

	var summary := _summarize(reports, sim_steps, wall_us)
	summary["thoi_gian_phat_lai_s"] = snappedf(replay_us / 1.0e6, 0.01)
	_print_summary(summary, check_replay)
	if args.has("ra"):
		var out := {
			"cau_hinh": {"bot": level, "chuong": opts["chuong"], "do_kho": opts["do_kho"], "vu_khi": opts["vu_khi"],
				"bat_tu": opts["bat_tu"], "seed_dau": seed0, "phut_moi_luot": per_run_min, "tong_phut": total_min,
				"hoi_sinh": revive, "ho_so": opts.get("ho_so", {}), "phien_ban_luat": RunState.RULES_VERSION},
			"tong_hop": summary,
			"luot": reports,
		}
		var path := _out_path(str(args["ra"]))
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			printerr("Không ghi được ", path, ": ", error_string(FileAccess.get_open_error()))
			code = 1
		else:
			f.store_string(JSON.stringify(out, "  ") + "\n")
			f.close()
			print("Đã ghi ", path)
	return code


## Lỗi cờ chương / độ khó / vũ khí so với dữ liệu đã nạp; "" nếu hợp lệ.
func _check_options(opts: Dictionary, rules: RulesData) -> String:
	if not rules.weapons.has(str(opts["vu_khi"])):
		return "--vu-khi=%s lạ; có: %s" % [opts["vu_khi"], ", ".join(PackedStringArray(rules.weapons.keys()))]
	if not str(opts["do_kho"]) in ["thuong", "ac_mong"]:
		return "--do-kho=%s lạ; có: thuong, ac_mong" % opts["do_kho"]
	var ch := rules.chapter(int(opts["chuong"]))
	var chapters := ", ".join(PackedStringArray(rules.chapters.keys().map(func(k: Variant) -> String: return str(k))))
	if ch.is_empty():
		return "--chuong=%d chưa có trong chuong.json; có chương: %s" % [int(opts["chuong"]), chapters]
	var known := rules.room_ids()
	var maps: Array = [ch.get("so_do_phong_1", "")]
	maps.append_array(ch.get("so_do_chien_dau", []) as Array)
	for m: Variant in maps:
		if not known.has(str(m)):
			return "--chuong=%d chưa có dữ liệu phòng (thiếu data/phong/%s.json)" % [int(opts["chuong"]), str(m)]
	if opts.has("cap_vu_khi") and int(opts["cap_vu_khi"]) < 1:
		return "--cap-vu-khi=%d: phải ≥ 1" % int(opts["cap_vu_khi"])
	return ""


func _run_line(r: Dictionary) -> String:
	var res := str(r["ket_qua"])
	var label: String = {"thang": "THẮNG", "thua": "thua", "bo": "bỏ", "het_gio": "hết giờ", "ket": "KẸT", "loi": "LỖI"}.get(res, res)
	var s := "seed %s: %-7s phòng %2d · %s · trúng %d (−%d máu) · Né! %d · hạ %d · %d thẻ · %.0f ms" % [r["seed"], label,
		int(r["phong"]), _mmss(float(r["giay"])), int(r["trung"]), int(r["mat_mau"]), int(r["ne"]), int(r["ha_quai"]),
		(r["ky_nang"] as Array).size() + int(r["the_hoi"]), float(r["thoi_gian_chay_ms"])]
	if res == "thua" and str(r["nguyen_nhan"]) != "":
		s += " · chết vì " + str(r["nguyen_nhan"])
	if int(r.get("hoi_sinh", 0)) > 0:
		s += " · hồi sinh %d lần" % int(r["hoi_sinh"])
	if r.has("phat_lai_khop"):
		s += " · phát lại " + ("khớp" if bool(r["phat_lai_khop"]) else "LỆCH")
	for e: String in r["loi"]:
		s += "\n    LỖI: " + e
	return s


func _summarize(reports: Array, sim_steps: int, wall_us: int) -> Dictionary:
	var n := reports.size()
	var wins := 0
	var death_rooms: Array = []
	var room_times: Array = []
	var dmg := 0
	var hits := 0
	var near := 0
	var kills := 0
	var counts := {}
	for r: Dictionary in reports:
		var res := str(r["ket_qua"])
		counts[res] = int(counts.get(res, 0)) + 1
		if res == "thang":
			wins += 1
		elif res == "thua":
			death_rooms.append(int(r["phong"]))
		for pr: Array in r["phong_giay"]:
			room_times.append(float(pr[1]))
		dmg += int(r["mat_mau"])
		hits += int(r["trung"])
		near += int(r["ne"])
		kills += int(r["ha_quai"])
	var sim_s := float(sim_steps) * World.DT
	var wall_s := wall_us / 1.0e6
	return {
		"so_luot": n,
		"ket_qua": counts,
		"ti_le_thang": snappedf(float(wins) / maxf(1.0, n), 0.001),
		"phong_chet_trung_vi": _median(death_rooms),
		"giay_phong_trung_vi": snappedf(_median(room_times), 0.01),
		"so_phong_sach": room_times.size(),
		"mat_mau_tb": snappedf(float(dmg) / maxf(1.0, n), 0.1),
		"trung_tb": snappedf(float(hits) / maxf(1.0, n), 0.1),
		"ne_tb": snappedf(float(near) / maxf(1.0, n), 0.1),
		"ha_quai_tb": snappedf(float(kills) / maxf(1.0, n), 0.1),
		"phut_mo_phong": snappedf(sim_s / 60.0, 0.01),
		"thoi_gian_chay_s": snappedf(wall_s, 0.01),
		"nhanh_hon_thuc": snappedf(sim_s / maxf(0.000001, wall_s), 0.1),
		"ms_moi_buoc": snappedf(wall_us / 1000.0 / maxf(1.0, sim_steps), 0.0001),
	}


func _print_summary(s: Dictionary, replay: bool) -> void:
	print("")
	var counts: Dictionary = s["ket_qua"]
	var parts := PackedStringArray()
	for k: String in counts:
		parts.append("%s %d" % [k, int(counts[k])])
	print("%d lượt (%s) · thắng %.1f%% · phòng chết trung vị %s · phòng sạch trung vị %.1f s (%d phòng)" % [int(s["so_luot"]),
		", ".join(parts), float(s["ti_le_thang"]) * 100.0, str(s["phong_chet_trung_vi"]) if float(s["phong_chet_trung_vi"]) > 0.0 else "—",
		float(s["giay_phong_trung_vi"]), int(s["so_phong_sach"])])
	print("Mỗi lượt TB: trúng %.1f lần, mất %.1f máu, Né! %.1f, hạ %.1f quái" % [float(s["trung_tb"]), float(s["mat_mau_tb"]),
		float(s["ne_tb"]), float(s["ha_quai_tb"])])
	var sim_min := float(s["phut_mo_phong"])
	var wall := float(s["thoi_gian_chay_s"])
	print("Thời gian: %.2f phút mô phỏng trong %.2f s chạy thật (×%.0f thời gian thực, %.4f ms/bước)%s" % [sim_min, wall,
		float(s["nhanh_hon_thuc"]), float(s["ms_moi_buoc"]), (" + phát lại %.2f s" % float(s["thoi_gian_phat_lai_s"])) if replay else ""])
	# Tiêu chí M0b (3): 10 phút mô phỏng < 20 s ⇔ ≥ 30 lần thời gian thực (07 §8).
	print("Tiêu chí M0b (3) — headless ≥ ×30 thời gian thực (10 phút < 20 s): %s (10 phút ≈ %.1f s)" % [
		"ĐẠT" if float(s["nhanh_hon_thuc"]) >= 30.0 else "CHƯA ĐẠT", 600.0 / maxf(0.001, float(s["nhanh_hon_thuc"]))])


func _median(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var b := a.duplicate()
	b.sort()
	var m := floori(b.size() / 2.0)
	if b.size() % 2 == 1:
		return float(b[m])
	return (float(b[m - 1]) + float(b[m])) * 0.5


func _mmss(sec: float) -> String:
	var t := int(sec)
	return "%d:%02d" % [floori(t / 60.0), t % 60]


## res:// và user:// → đường dẫn hệ thống; đường dẫn tương đối tính từ thư mục project (Godot đặt cwd = --path).
func _out_path(p: String) -> String:
	if p.begins_with("res://") or p.begins_with("user://"):
		return ProjectSettings.globalize_path(p)
	if p.is_absolute_path():
		return p
	return ProjectSettings.globalize_path("res://").path_join(p).simplify_path()

