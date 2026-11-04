extends SceneTree
## Mô phỏng nhanh không hình bằng bot (docs/07 §9.3). Chạy ở gốc repo:
##
##   GODOT --headless --path . -s res://tools/mo_phong.gd -- --lan=20 --seed=1 --bot=trung_binh
##   GODOT --headless --path . -s res://tools/mo_phong.gd -- --tong-phut=10 --bat-tu          # tiêu chí M0b (3): 10 phút mô phỏng < 20 s
##   GODOT --headless --path . -s res://tools/mo_phong.gd -- --chuong=1 --lan=100 --bot=trung_binh --seed-dau=1 --ra=bao-cao/mp_c1.json
##   M1 (docs/08 §1):
##   GODOT --headless --path . -s res://tools/mo_phong.gd -- --lan=100 --bot=trung_binh --ho-so=res://tests/ho_so/trong.json --dung-phong=11
##       → tiêu chí (3) "qua phòng 10 trong 45–65% lượt"
##   GODOT --headless --path . -s res://tools/mo_phong.gd -- --lan=20 --bot=hoan_hao --luyen-trum      → tiêu chí (4) "không chết ở Thuồng Luồng"
##
## Cờ:
##   --lan=N            số lượt (mặc định 1); seed lượt i = seed + i
##   --seed=N | --seed-dau=N   seed lượt đầu (mặc định 1)
##   --phut=M           cắt mỗi lượt sau M phút mô phỏng (mặc định 20) → kết quả "het_gio"
##   --tong-phut=M      chạy tiếp các seed tới khi đủ M phút mô phỏng tổng (bỏ qua --lan; lượt cuối bị cắt cho vừa)
##   --bot=muc          de | trung_binh | gioi | hoan_hao (bot_profiles.gd)
##   --chuong=N, --do-kho=thuong|ac_mong, --vu-khi=id, --cap-vu-khi=N, --bat-tu
##   --nhan-vat=<id>    ép nhân vật (lac_long_quan | au_co | thanh_giong — id có bảng trong nguoi_choi.json › nhan_vat) thay vì suy từ chương;
##                      vd. --chuong=5 --nhan-vat=lac_long_quan để so Gióng với Long Quân (docs/11 §5). Dùng được cả với --chuoi-luot.
##   --ho-so=<file.json>  hồ sơ meta (lấy các khóa mat_trong, vu_khi, ky_nang_mo — ở gốc hoặc dưới "ho_so")
##   --hoi-sinh=no|ad|gem   chính sách bảng Hồi sinh? (mặc định no)
##   --dung-phong=N     dừng lượt khi vào phòng N (kết quả "dung"); M1: --dung-phong=11 (nội dung M1 hết ở phòng 10)
##   --phong=N --ky-nang=a,b,a --than-khi=x   cờ kiểm thử go_loi: bắt đầu ở phòng N với kỹ năng / Thần khí cho sẵn
##   --luyen-trum[=phong]  "Luyện trùm" bằng bot (02 §9): vào thẳng phòng trùm (mặc định 10 = Thuồng Luồng), build ngẫu nhiên theo seed
##                      bằng `trong_so_bot` (8 lần chọn cho phòng 10, 16 cho phòng 20 — BotSim.random_build), máu đầy, dừng khi ra khỏi phòng
##   --doi-ky-nang=id:n  (cùng --luyen-trum) bỏ mọi chồng `id` khỏi build ngẫu nhiên rồi thêm đúng n chồng — so cặp cùng seed
##                      "có / không" một kỹ năng (vd. kim_lien_xa:0 với kim_lien_xa:1), không thiên lệch sống sót / chọn thẻ
##   --bot-tham-so=k=v,k=v   ghi đè tham số mức bot (BotProfiles.tuning; vd. lapse_rate=0.5,lapse_s=0.6,lapse_freeze=true) — thử chỉnh bot
##   --so-do-thu=<file.json>  thử bể sơ đồ CHƯA nhập vào assets/data/phong (vd. bao-cao/phong-cach/thiet-ke-man/mau_phong_c1.json — mảng hàng
##                      cùng lược đồ assets/data/phong): nạp vào RulesData trong bộ nhớ, thay `so_do_chien_dau` của chương; phòng 1 = sơ đồ `cap` 1 đầu tiên
##   --ky-nang-thu=<file.json>  thử bộ số kỹ năng KHÁC (cùng lược đồ assets/data/ky_nang.json; M2: thêm mảng `song_ky` cùng lược đồ
##                      assets/data/song_ky.json) trong bộ nhớ, không ghi file — so A/B hai bộ số
##                      cùng lúc trên cùng trạng thái data của các luồng khác (data quái / trùm đổi liên tục khi nhiều agent chạy song song)
##   --du-lieu-thu=<file.json>  thử số ngân sách / người chơi / vật thể KHÁC trong bộ nhớ, không ghi file: đối tượng {"ngan_sach": {...},
##                      "nguoi_choi": {...}, "vat_the": {...}} — mỗi khóa trộn sâu (đè từng lá) vào data tương ứng; so A/B như --ky-nang-thu.
##                      28/10 thêm bảng theo id: "quai": {"doi_dem": {...}}, "trum": {"ho_tinh": {...}}, "chuong": {"2": {...}},
##                      "mat_trong": {"mt_mau": {"tham_so": {...}}} (mảng thay nguyên, không trộn từng phần tử); 29/10: "vu_khi": {"lao_dong": {...}}
##   --ra=<file.json>   ghi báo cáo JSON (cấu hình + từng lượt + tổng hợp) — đầu vào cho tools/tong_hop_mo_phong.py
##   --ghi=<thư mục>    ghi bản phát lại từng lượt (định dạng 07 §7, tao_boi.cong_cu = "BotInput")
##   --kiem-phat-lai    phát lại từng lượt bằng RunRecorder.replay, so băm (kiểm tất định; tốn thêm ≈ thời gian mô phỏng)
##   --im               không in từng lượt
##   --han-giay=S       hạn giờ chạy THẬT của cả tiến trình (giây; 0 = tắt). Mặc định 300 + (số lượt × phút mỗi lượt × 60) / 10 (headless chạy
##                      ≥ ×30 thời gian thực, hạn này chừa ×3) — quá hạn thì tiến trình canh (/bin/sh) in lỗi và `kill -9` tiến trình này.
##                      Sau khi xong việc còn canh thêm `HAN_THOAT_S` giây cho bước thoát (quit) — không còn tiến trình mồ côi (tồn M1: pid 18791
##                      `--phut=0.5 --kiem-phat-lai` treo 3 giờ ở 1,6% CPU). Tiến trình canh tự thoát ngay khi tiến trình này thoát.
## In: mỗi lượt một dòng; tổng hợp (tỉ lệ thắng, **tỉ lệ qua phòng 10**, phòng chết trung vị, thời gian phòng, sát thương nhận; trùm: tỉ lệ
## hạ / thời gian / DPS hiệu dụng = máu trùm thật mất ÷ thời gian trận; nguồn đòn trúng và đòn kết liễu; **theo kỹ năng**: số lượt có kỹ năng
## trong build lúc vào phòng 10, tỉ lệ qua phòng 10 khi có, lệch so với trung bình — 02 §13 "±15 điểm %"); thời gian chạy thật,
## số phút mô phỏng, hệ số nhanh hơn thời gian thực, ms/bước. 19/10 thêm: **theo sơ đồ** (số phòng, giây sạch trung vị, máu mất TB, tỉ lệ
## chết — THIET_KE_MAN §7.3: mỗi sơ đồ trong ±30% trung vị bể) và **% quái kẹt** (quái thường đứng yên ≥ 3 s mà không đường bắn / không áp
## sát người chơi — BotSim._sample_stuck). Mã thoát 1 nếu có lượt lỗi/kẹt hoặc phát lại lệch băm;
## mã 2 nếu cờ sai (mức bot / vũ khí / chương / độ khó / hồi sinh lạ, --phut ≤ 0, --tong-phut < 0) — không chạy gì cả.
## M2 (20/10) thêm vào tổng hợp: **chương 1** — tỉ lệ thắng (tiêu chí M2 (1): 25–35%), phòng chết trung vị (11–14), qua phòng 10 (M1: 45–65%);
## **theo kỹ năng** (build lúc vào phòng 11; tỉ lệ thắng khi có, và "có − không" chỉ trong lượt vào được phòng 11 — 02 §13 ±15);
## **theo Song Kỹ** (số lượt lấy, tỉ lệ thắng khi có, "có − không" trong lượt vào được phòng 20 theo build lúc vào phòng 20);
## **Khối Sắt Nung** (trận Ngư Tinh tới pha 3: % trận ném trúng ≥ 1 lần — 02 §13: ≥ 60%); **Chợ** (món đã mua).
## 29/10 (story 006 AC5) — **chuỗi lượt** (07 §9.3, 04 §9; luật giữa các lượt ở src/bot/chuoi_luot.gd, test tests/test_chuoi_luot.gd):
##   GODOT … -s res://tools/mo_phong.gd -- --chuoi-luot=400 --tieu-tien=tham_lam --quang-cao=khong --bot=trung_binh --seed-dau=1 --im --ra=…
##   --chuoi-luot=N     N lượt nối nhau từ hồ sơ trống (dừng sớm khi đủ Mặt Trống + 4 vũ khí cấp 5); chọn chương Thường cao nhất chưa thắng,
##                      rồi Ác Mộng thấp nhất chưa thắng; lượt đầu có `luot_dau_tien`. Bỏ qua --lan / --ho-so / --chuong / --do-kho.
##   --tieu-tien=tham_lam|khong   sau mỗi lượt mua thứ rẻ nhất mua được (ô Mặt Trống vòng thấp trước, rồi vũ khí đang dùng, rồi vũ khí khác)
##   --quang-cao=khong|moi_luot   moi_luot: "+50% vỏ sò" mọi lượt + hồi sinh bằng quảng cáo (1/lượt; ghi --hoi-sinh=no thì chỉ "+50%").
##                      Chưa mô phỏng rương ngày / ngọc.
##   --nguoi-moi=N      29/10: N lượt đầu đời chơi bằng bot `de` ("Người mới", 07 §9.3), sau đó --bot (mặc định N = ChuoiLuot.NGUOI_MOI_MAC_DINH = 3;
##                      0 = cả chuỗi một mức bot như trước 29/10). Lý do: bao-cao/2026-10-29-kinh-te-story006.md §2.
##   In: giờ chơi mô phỏng tới từng mốc 04 §9, lệch so với khoảng giờ mục tiêu (≤ 30%) và vỏ sò đã tiêu; --ra ghi JSON (moc, luot, ho_so_cuoi).


## Giây canh thêm sau khi xong việc, cho bước thoát của engine (quit) — quá thì tiến trình canh `kill -9`.
const HAN_THOAT_S := 30


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var dog := _watchdog(_deadline_s(args))
	var code := _main(args)
	RulesData.reset_default()
	EnemyAI.clear_cache()
	if dog > 0:
		OS.kill(dog)
		_watchdog(HAN_THOAT_S)
	quit(code)


## Hạn giờ chạy thật (giây) của cả tiến trình theo cờ; 0 = không canh.
static func _deadline_s(args: Dictionary) -> int:
	if args.has("han-giay"):
		return maxi(0, int(str(args["han-giay"]).to_float()))
	var runs := maxi(1, str(args.get("chuoi-luot", args.get("lan", "1"))).to_int())
	var per_min := maxf(0.0, str(args.get("phut", "20")).to_float())
	var total_min := maxf(0.0, str(args.get("tong-phut", "0")).to_float())
	var sim_s := total_min * 60.0 if total_min > 0.0 else float(runs) * per_min * 60.0
	if args.has("kiem-phat-lai"):
		sim_s *= 2.0
	return 300 + ceili(sim_s / 10.0)


## Tiến trình canh: `/bin/sh` hỏi tiến trình này còn sống mỗi giây; quá `limit_s` giây thì in lỗi ra stderr và `kill -9`. Tự thoát khi
## tiến trình này thoát. Trả pid tiến trình canh (0 = không canh: limit 0, không có /bin/sh).
static func _watchdog(limit_s: int) -> int:
	if limit_s <= 0 or not FileAccess.file_exists("/bin/sh"):
		return 0
	var script := "p=$1; lim=$2; t=0; while kill -0 \"$p\" 2>/dev/null; do if [ \"$t\" -ge \"$lim\" ]; then " \
		+ "echo \"mo_phong: quá hạn $lim s chạy thật — tự tắt tiến trình $p (--han-giay)\" >&2; kill -9 \"$p\"; exit 1; fi; " \
		+ "sleep 1; t=$((t+1)); done"
	var pid := OS.create_process("/bin/sh", ["-c", script, "canh_mo_phong", str(OS.get_process_id()), str(limit_s)])
	return maxi(0, pid)


func _main(args: Dictionary) -> int:
	for k: String in ["tieu-tien", "quang-cao"]:
		if args.has(k) and not args.has("chuoi-luot"):
			printerr("--%s chỉ dùng cùng --chuoi-luot=N" % k)
			return 2
	if not str(args.get("tieu-tien", "tham_lam")) in ["tham_lam", "khong"]:
		printerr("--tieu-tien=%s lạ; có: tham_lam, khong" % str(args["tieu-tien"]))
		return 2
	if not str(args.get("quang-cao", "khong")) in ["khong", "moi_luot"]:
		printerr("--quang-cao=%s lạ; có: khong, moi_luot" % str(args["quang-cao"]))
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
	if args.has("bot-tham-so"):
		for kv in str(args["bot-tham-so"]).split(",", false):
			var pair := kv.split("=", true, 1)
			if pair.size() != 2:
				printerr("--bot-tham-so: cần k=v (%s)" % kv)
				return 2
			var v: Variant = (pair[1] == "true") if pair[1] in ["true", "false"] else float(pair[1])
			BotProfiles.tuning[pair[0].strip_edges()] = v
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
	opts = ChuoiLuot.ep_nhan_vat(opts, str(args.get("nhan-vat", "")))
	if args.has("phong"):
		opts["phong_dau"] = int(str(args["phong"]))
	if args.has("ky-nang"):
		opts["ky_nang"] = str(args["ky-nang"])
	if args.has("than-khi"):
		opts["than_khi"] = str(args["than-khi"])
	var stop_room := int(str(args.get("dung-phong", "0")))
	var boss_room := 0
	var forced_id := ""
	var forced_n := 0
	if args.has("luyen-trum"):
		boss_room = 10 if str(args["luyen-trum"]) == "true" else int(str(args["luyen-trum"]))
		if not boss_room in [10, 20]:
			printerr("--luyen-trum=%s: chỉ phòng 10 (trùm phụ) hoặc 20 (trùm)" % str(args["luyen-trum"]))
			return 2
		opts["phong_dau"] = boss_room
		if args.has("doi-ky-nang"):
			var parts := str(args["doi-ky-nang"]).split(":")
			forced_id = parts[0]
			forced_n = int(parts[1]) if parts.size() > 1 else 1
			if not RulesData.get_default().skills.has(forced_id):
				printerr("--doi-ky-nang=%s: kỹ năng lạ" % str(args["doi-ky-nang"]))
				return 2
		if stop_room <= 0:
			stop_room = boss_room + 1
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
	if args.has("so-do-thu"):
		var bad_maps := _load_trial_maps(rules, int(opts["chuong"]), _out_path(str(args["so-do-thu"])))
		if bad_maps != "":
			printerr(bad_maps)
			return 2
	if args.has("ky-nang-thu"):
		var bad_sk := _load_trial_skills(rules, _out_path(str(args["ky-nang-thu"])))
		if bad_sk != "":
			printerr(bad_sk)
			return 2
	if args.has("du-lieu-thu"):
		var bad_dl := _load_trial_data(rules, _out_path(str(args["du-lieu-thu"])))
		if bad_dl != "":
			printerr(bad_dl)
			return 2
	var bad := _check_options(opts, rules)
	if bad != "":
		printerr(bad)
		return 2
	var extra := ""
	if boss_room > 0:
		extra = ", luyện trùm phòng %d" % boss_room
	elif opts.has("phong_dau"):
		extra = ", từ phòng %d" % int(opts["phong_dau"])
	if stop_room > 0:
		extra += ", dừng ở phòng %d" % stop_room
	if opts.has("nhan_vat"):
		extra += ", nhân vật %s (ép)" % str(opts["nhan_vat"])
	print("Mô phỏng: chương %d %s, bot %s, vũ khí %s%s%s, %s, seed từ %d" % [opts["chuong"], opts["do_kho"], level, opts["vu_khi"],
		", bất tử" if opts["bat_tu"] else "", extra,
		("tới khi đủ %.1f phút mô phỏng" % total_min) if total_min > 0.0 else ("%d lượt" % runs), seed0])

	if args.has("chuoi-luot"):
		return _run_chain(args, level, seed0, per_run_min, revive, rules, opts)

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
		if boss_room > 0 and not o.has("ky_nang"):
			var unlocked: Array = (o.get("ho_so", {}) as Dictionary).get("ky_nang_mo", [])
			o["ky_nang"] = BotSim.random_build(rules, seed0 + i, 8 if boss_room == 10 else 16, unlocked)
			if forced_id != "":
				# Thí nghiệm cặp (cùng seed, cùng build): bỏ mọi chồng `forced_id` rồi thêm đúng `forced_n` chồng.
				var b: Array = (o["ky_nang"] as Array).filter(func(x: Variant) -> bool: return str(x) != forced_id)
				for _k in forced_n:
					b.append(forced_id)
				o["ky_nang"] = b
		var header := BotSim.make_header(o)
		var t0 := Time.get_ticks_usec()
		var r := BotSim.run(header, level, cap_steps, revive, record, BotSim.DEFAULT_ROOM_CAP_S, rules, stop_room)
		var dt_us := Time.get_ticks_usec() - t0
		if int(r["buoc"]) <= 0 and not str(r["ket_qua"]) in ["dung"]:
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
				"hoi_sinh": revive, "ho_so": opts.get("ho_so", {}), "phien_ban_luat": RunState.RULES_VERSION,
				"dung_phong": stop_room, "luyen_trum": boss_room, "phong_dau": opts.get("phong_dau", 1),
				"nhan_vat": opts.get("nhan_vat", ""),
				"bot_tham_so": BotProfiles.tuning.duplicate()},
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


## Mô phỏng chuỗi lượt (07 §9.3, 04 §9; story 006 AC5): `n` lượt liên tiếp từ hồ sơ trống, luật giữa các lượt ở ChuoiLuot (chọn chương /
## độ khó, cộng vỏ sò + "+50%" quảng cáo, mở kỹ năng / vũ khí, tiêu tham lam). Giờ chơi = tổng thời gian mô phỏng các lượt. Lượt đầu
## đời có `luot_dau_tien` (quái ×0,8, 02 §8). `--quang-cao=moi_luot` còn hồi sinh bằng quảng cáo (04 §7.1, 1/lượt). In mốc 04 §9.
func _run_chain(args: Dictionary, level: String, seed0: int, per_run_min: float, revive: String, rules: RulesData,
		base_opts: Dictionary) -> int:
	var n := maxi(1, str(args["chuoi-luot"]).to_int())
	var policy := str(args.get("tieu-tien", "tham_lam"))
	var ads := str(args.get("quang-cao", "khong"))
	if ads == "moi_luot" and not args.has("hoi-sinh"):
		revive = "ad"   # 29/10: --hoi-sinh=no tách riêng phần "+50% vỏ sò" (04 §9 / 02 §13 chỉ nói quảng cáo này) khỏi hồi sinh bằng quảng cáo
	var quiet := args.has("im")
	var novice := maxi(0, str(args.get("nguoi-moi", str(ChuoiLuot.NGUOI_MOI_MAC_DINH))).to_int())
	var p := ChuoiLuot.new_profile()
	var reached := {}
	var play_s := 0.0
	var code := 0
	var rows: Array = []
	print("Chuỗi lượt: %d lượt, bot %s (%d lượt đầu: %s), tiêu %s, quảng cáo %s, seed từ %d" % [n, level, novice, ChuoiLuot.MUC_NGUOI_MOI,
		policy, ads, seed0])
	for i in n:
		var mode := ChuoiLuot.pick_mode(p)
		var o := base_opts.duplicate(true)
		o.erase("ho_so")
		o["seed"] = seed0 + i
		o["chuong"] = mode["chuong"]
		o["do_kho"] = mode["do_kho"]
		o["ho_so"] = ChuoiLuot.run_profile(p)
		var header := BotSim.make_header(o)
		if i == 0:
			var rs: Dictionary = header.get("cai_dat_luat", {})
			rs["luot_dau_tien"] = true
			header["cai_dat_luat"] = rs
		var r := BotSim.run(header, ChuoiLuot.level_for(i, level, novice), World.steps(per_run_min * 60.0), revive, false,
			BotSim.DEFAULT_ROOM_CAP_S, rules)
		if not (r["loi"] as Array).is_empty():
			code = 1
			printerr("lượt %d (seed %d): %s" % [i + 1, seed0 + i, "; ".join(PackedStringArray(r["loi"]))])
		r["chuong"] = mode["chuong"]
		r["do_kho"] = mode["do_kho"]
		play_s += float(r["giay"])
		var gain := ChuoiLuot.apply_run(p, r, ads, rules)
		var bought := ChuoiLuot.spend(p, policy, str(base_opts.get("vu_khi", "lao_dong")), rules)
		for m: String in ChuoiLuot.milestones(p, rules):
			if not reached.has(m):
				reached[m] = {"luot": i + 1, "gio": snappedf(play_s / 3600.0, 0.01), "da_tieu": int(p["da_tieu"])}
		rows.append({"luot": i + 1, "chuong": mode["chuong"], "do_kho": mode["do_kho"], "ket_qua": r["ket_qua"], "phong": r["phong"],
			"giay": r["giay"], "vo_so": gain, "da_tieu": p["da_tieu"], "mua": bought})
		if not quiet:
			print("%3d c%d %-7s %-5s phòng %2d · %5.1f phút · +%d sò · đã tiêu %d · mua %s" % [i + 1, mode["chuong"], mode["do_kho"],
				r["ket_qua"], r["phong"], float(r["giay"]) / 60.0, gain, p["da_tieu"], ",".join(bought)])
		if reached.has("day_du"):
			break
	print("Giờ chơi mô phỏng: %.2f giờ, %d lượt, đã tiêu %d vỏ sò, còn %d" % [play_s / 3600.0, rows.size(), p["da_tieu"], p["vo_so"]])
	print("Mốc 04 §9 (giờ chơi · lệch so với khoảng mục tiêu, ≤ 30% · vỏ sò đã tiêu so với ước):")
	var miles := {}
	for m: String in ChuoiLuot.MOC_IDS:
		var t: Array = ChuoiLuot.MOC[m]
		if not reached.has(m):
			print("  %-10s CHƯA ĐẠT sau %d lượt (mục tiêu %.1f–%.1f giờ)" % [m, rows.size(), t[0], t[1]])
			miles[m] = {}
			continue
		var h := float(reached[m]["gio"])
		var dev := 0.0
		if h < float(t[0]):
			dev = (h - float(t[0])) / float(t[0])
		elif h > float(t[1]):
			dev = (h - float(t[1])) / float(t[1])
		reached[m]["lech"] = snappedf(dev, 0.001)
		miles[m] = reached[m]
		print("  %-10s lượt %3d · %6.2f giờ (mục tiêu %.1f–%.1f, lệch %+.0f%%) · đã tiêu %d (ước %d)" % [m, reached[m]["luot"], h,
			t[0], t[1], dev * 100.0, reached[m]["da_tieu"], t[2]])
	if args.has("ra"):
		var out := {"cau_hinh": {"bot": level, "nguoi_moi": novice, "chuoi_luot": n, "tieu_tien": policy, "quang_cao": ads, "seed_dau": seed0,
			"hoi_sinh": revive, "phut_moi_luot": per_run_min}, "moc": miles, "gio_choi": snappedf(play_s / 3600.0, 0.01),
			"ho_so_cuoi": {"mat_trong": p["mat_trong"], "vu_khi": p["vu_khi"], "ky_nang_mo": p["ky_nang_mo"], "vo_so": p["vo_so"],
				"da_tieu": p["da_tieu"], "chuong_thang": p["chuong_thang"], "ac_mong_thang": p["ac_mong_thang"]}, "luot": rows}
		var path := _out_path(str(args["ra"]))
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			return 1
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
	var maps: Array = [ch.get("so_do_phong_1", "")]
	maps.append_array(ch.get("so_do_chien_dau", []) as Array)
	for m: Variant in maps:
		if not rules.has_room(str(m)):
			return "--chuong=%d chưa có dữ liệu phòng (thiếu assets/data/phong/%s.json)" % [int(opts["chuong"]), str(m)]
	if opts.has("nhan_vat") and not ChuoiLuot.nhan_vat_hop_le(str(opts["nhan_vat"]), rules):
		return "--nhan-vat=%s lạ; có: lac_long_quan + bảng nguoi_choi.json › nhan_vat" % str(opts["nhan_vat"])
	if opts.has("cap_vu_khi") and int(opts["cap_vu_khi"]) < 1:
		return "--cap-vu-khi=%d: phải ≥ 1" % int(opts["cap_vu_khi"])
	if opts.has("phong_dau") and (int(opts["phong_dau"]) < 1 or int(opts["phong_dau"]) > int(rules.b("so_phong", 20.0))):
		return "--phong=%d: phải trong 1..%d" % [int(opts["phong_dau"]), int(rules.b("so_phong", 20.0))]
	for k: String in ["ky_nang", "than_khi"]:
		if opts.has(k) and opts[k] is String:
			for id in (opts[k] as String).split(",", false):
				var known_id := rules.skills.has(id.strip_edges()) or rules.twins.has(id.strip_edges()) if k == "ky_nang" \
					else rules.relics.has(id.strip_edges())
				if not known_id:
					return "--%s: id lạ '%s'" % [k.replace("_", "-"), id]
	return ""


## `--du-lieu-thu`: trộn sâu {"ngan_sach", "nguoi_choi", "vat_the"} của `path` vào `rules` (bộ nhớ, không ghi file). "" nếu được.
func _load_trial_data(rules: RulesData, path: String) -> String:
	var v: Variant = RulesData.read_json(path)
	if not (v is Dictionary):
		return "--du-lieu-thu: %s không phải đối tượng" % path
	var targets := {"ngan_sach": rules.budget, "nguoi_choi": rules.player, "vat_the": rules.props}
	# 28/10 (story 005): thêm bảng theo id — quai {id: {...}} (hàng quai.json), trum {id: {...}} (assets/data/trum/<id>.json),
	# chuong {"2": {...}} (hàng chuong.json), mat_trong {id: {...}} (hàng mat_trong.json, vd. {"mt_mau": {"tham_so": {"mau": [10, 15, 20]}}}).
	# 29/10 (story 006 AC5): thêm vu_khi {id: {...}} (hàng vu_khi.json, vd. {"lao_dong": {"gia_nang": [800, 1600, 2900, 4600]}}) — thử giá Lò Đúc.
	var tables := {"quai": rules.enemies, "chuong": rules.chapters, "mat_trong": rules.drum, "vu_khi": rules.weapons}
	var keys: PackedStringArray = []
	for k: String in (v as Dictionary).keys():
		if not ((v as Dictionary)[k] is Dictionary) or not (targets.has(k) or tables.has(k) or k == "trum"):
			return "--du-lieu-thu: khóa lạ hoặc không phải đối tượng '%s' (có: ngan_sach, nguoi_choi, vat_the, quai, trum, chuong, mat_trong, vu_khi)" % k
		if targets.has(k):
			_deep_merge(targets[k], (v as Dictionary)[k])
		else:
			for id: Variant in ((v as Dictionary)[k] as Dictionary).keys():
				var row: Variant = ((v as Dictionary)[k] as Dictionary)[id]
				var dst: Variant
				if k == "trum":
					dst = rules.boss(str(id))
				elif k == "chuong":
					dst = rules.chapters.get(int(str(id)))
				else:
					if not (tables[k] as Dictionary).has(str(id)):
						(tables[k] as Dictionary)[str(id)] = {"id": str(id)}
					dst = (tables[k] as Dictionary)[str(id)]
				if not (dst is Dictionary) or (dst as Dictionary).is_empty() or not (row is Dictionary):
					return "--du-lieu-thu: %s lạ '%s'" % [k, str(id)]
				_deep_merge(dst, row)
		keys.append(k)
	print("Dữ liệu thử (%s): %s" % [path.get_file(), ", ".join(keys)])
	return ""


func _deep_merge(dst: Dictionary, src: Dictionary) -> void:
	for k: Variant in src.keys():
		if src[k] is Dictionary and dst.get(k) is Dictionary:
			_deep_merge(dst[k], src[k])
		else:
			dst[k] = src[k]


## `--ky-nang-thu`: thay hàng kỹ năng của `rules.skills` bằng hàng cùng id trong `path` (bộ nhớ, không ghi file). "" nếu được.
func _load_trial_skills(rules: RulesData, path: String) -> String:
	var v: Variant = RulesData.read_json(path)
	if not (v is Dictionary) or not ((v as Dictionary).get("ky_nang", []) is Array) or not ((v as Dictionary).get("song_ky", []) is Array) \
			or not ((v as Dictionary).has("ky_nang") or (v as Dictionary).has("song_ky")):
		return "--ky-nang-thu: %s không có mảng ky_nang / song_ky" % path
	var n := 0
	# M2: mảng `song_ky` (cùng lược đồ assets/data/song_ky.json) thay hàng Song Kỹ cùng id trong `rules.twins`.
	for key: String in ["ky_nang", "song_ky"]:
		var table: Dictionary = rules.skills if key == "ky_nang" else rules.twins
		for row: Variant in (v as Dictionary).get(key, []):
			if not (row is Dictionary):
				return "--ky-nang-thu: hàng không phải đối tượng"
			var id := str((row as Dictionary).get("id", ""))
			if not table.has(id):
				return "--ky-nang-thu: %s lạ '%s'" % ["kỹ năng" if key == "ky_nang" else "Song Kỹ", id]
			table[id] = row
			n += 1
	print("Kỹ năng thử (%s): %d hàng" % [path.get_file(), n])
	return ""


## `--so-do-thu`: nạp mảng sơ đồ từ `path` vào `rules.rooms` (bộ nhớ, không ghi file) và thay bể sơ đồ chiến đấu của chương `n`.
## "" nếu được, không thì thông báo lỗi.
func _load_trial_maps(rules: RulesData, n: int, path: String) -> String:
	var v: Variant = RulesData.read_json(path)
	if not (v is Array) or (v as Array).is_empty():
		return "--so-do-thu: %s không phải mảng sơ đồ" % path
	var ch := rules.chapter(n)
	if ch.is_empty():
		return "--so-do-thu: chưa có chương %d" % n
	var ids: Array = []
	var first := ""
	for row: Variant in v:
		if not (row is Dictionary) or str((row as Dictionary).get("id", "")) == "":
			return "--so-do-thu: hàng thiếu id"
		var d: Dictionary = row
		var g := Grid.from_rows(d.get("luoi", []))
		if not g.errors.is_empty():
			return "--so-do-thu: %s: %s" % [d["id"], "; ".join(g.errors)]
		rules.rooms[str(d["id"])] = d
		if str(d.get("loai", "chien_dau")) == "chien_dau":
			ids.append(str(d["id"]))
			if first == "" and int(d.get("cap", 1)) == 1:
				first = str(d["id"])
	if ids.is_empty():
		return "--so-do-thu: không có sơ đồ chiến đấu"
	ch["so_do_chien_dau"] = ids
	ch["so_do_phong_1"] = first if first != "" else str(ids[0])
	print("Sơ đồ thử (%s): %s · phòng 1 = %s" % [path.get_file(), ", ".join(PackedStringArray(ids)), ch["so_do_phong_1"]])
	return ""


func _run_line(r: Dictionary) -> String:
	var res := str(r["ket_qua"])
	var label: String = {"thang": "THẮNG", "thua": "thua", "bo": "bỏ", "het_gio": "hết giờ", "dung": "dừng", "ket": "KẸT",
		"loi": "LỖI"}.get(res, res)
	var s := "seed %s: %-7s phòng %2d · %s · trúng %d (−%d máu) · Né! %d · hạ %d · %d thẻ · %.0f ms" % [r["seed"], label,
		int(r["phong"]), _mmss(float(r["giay"])), int(r["trung"]), int(r["mat_mau"]), int(r["ne"]), int(r["ha_quai"]),
		(r["ky_nang"] as Array).size() + int(r["the_hoi"]), float(r["thoi_gian_chay_ms"])]
	if res == "thua" and str(r["nguyen_nhan"]) != "":
		s += " · chết vì " + str(r.get("chet_boi", r["nguyen_nhan"]))
	for b: Dictionary in r.get("trum", []):
		s += " · %s %s %.0f s (DPS %.1f, trúng %d)" % [b["kind"], "HẠ" if bool(b["thang"]) else "không hạ", float(b["giay"]),
			float(b["dps"]), int(b["trung"])]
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
	var pass10 := 0
	var reached10 := 0
	var death_rooms: Array = []
	var room_times: Array = []
	var dmg := 0
	var hits := 0
	var near := 0
	var kills := 0
	var counts := {}
	var hit_by := {}
	var killed_by := {}
	var dmg_room := {}
	var bosses := {}
	var skill_runs := {}
	var skill_pass := {}
	var maps := {}
	var met := 0
	var stuck := 0
	var stuck_s := 0.0
	var jars := {}
	for r: Dictionary in reports:
		for jk: String in ["vo_dau_no", "vo_dau_ta_no", "vo_dau_quai_no", "vo_dau_trung_quai", "vo_dau_trung_ta", "vo_dau_no_cum"]:
			jars[jk] = int(jars.get(jk, 0)) + int(r.get(jk, 0))
		met += int(r.get("quai_gap", 0))
		stuck += int(r.get("quai_ket", 0))
		stuck_s += float(r.get("giay_ket", 0.0))
		for m: Dictionary in r.get("phong_so_do", []):
			if str(m.get("loai", "")) != "chien_dau":
				continue
			var mk := str(m["so_do"])
			if not maps.has(mk):
				maps[mk] = {"phong": 0, "giay": [], "giay_diem": [], "mat_mau": 0, "chet": 0, "chi_phong_1": true}
			var ms: Dictionary = maps[mk]
			ms["phong"] = int(ms["phong"]) + 1
			if int(m.get("phong", 0)) != 1:
				ms["chi_phong_1"] = false
			ms["mat_mau"] = int(ms["mat_mau"]) + int(m["mat_mau"])
			if bool(m["chet"]):
				ms["chet"] = int(ms["chet"]) + 1
			if float(m["giay"]) >= 0.0:
				(ms["giay"] as Array).append(float(m["giay"]))
				if int(m.get("ngan_sach", 0)) > 0:
					(ms["giay_diem"] as Array).append(float(m["giay"]) / float(m["ngan_sach"]))
		var res := str(r["ket_qua"])
		counts[res] = int(counts.get(res, 0)) + 1
		if res == "thang":
			wins += 1
		elif res == "thua":
			death_rooms.append(int(r["phong"]))
			var kb := str(r.get("chet_boi", r.get("nguyen_nhan", "")))
			killed_by[kb] = int(killed_by.get(kb, 0)) + 1
		var passed := bool(r.get("qua_10", false))
		if passed:
			pass10 += 1
		if passed or int(r["phong"]) >= 10:
			reached10 += 1
		for pr: Array in r["phong_giay"]:
			room_times.append(float(pr[1]))
		dmg += int(r["mat_mau"])
		hits += int(r["trung"])
		near += int(r["ne"])
		kills += int(r["ha_quai"])
		for k: String in r.get("trung_boi", {}):
			hit_by[k] = int(hit_by.get(k, 0)) + int(r["trung_boi"][k])
		for k: String in r.get("mat_mau_phong", {}):
			dmg_room[k] = int(dmg_room.get(k, 0)) + int(r["mat_mau_phong"][k])
		for b: Dictionary in r.get("trum", []):
			var key := str(b["kind"])
			if not bosses.has(key):
				bosses[key] = {"tran": 0, "ha": 0, "giay_ha": [], "dps": [], "trung": 0, "mat_mau": 0, "hoa_rong": 0}
			var bs: Dictionary = bosses[key]
			bs["tran"] = int(bs["tran"]) + 1
			bs["trung"] = int(bs["trung"]) + int(b["trung"])
			bs["mat_mau"] = int(bs["mat_mau"]) + int(b["mat_mau"])
			bs["hoa_rong"] = int(bs["hoa_rong"]) + int(b["hoa_rong"])
			(bs["dps"] as Array).append(float(b["dps"]))
			if bool(b["thang"]):
				bs["ha"] = int(bs["ha"]) + 1
				(bs["giay_ha"] as Array).append(float(b["giay"]))
		for id: String in r.get("ky_nang_den_10", {}):
			skill_runs[id] = int(skill_runs.get(id, 0)) + 1
			if passed:
				skill_pass[id] = int(skill_pass.get(id, 0)) + 1
	var rate10 := float(pass10) / maxf(1.0, n)
	var m2 := _summarize_m2(reports)
	var per_skill := {}
	for id: String in skill_runs:
		var k := int(skill_runs[id])
		var pr := float(skill_pass.get(id, 0)) / maxf(1.0, k)
		per_skill[id] = {"so_luot": k, "ti_le_qua_10": snappedf(pr, 0.001), "lech_diem": snappedf((pr - rate10) * 100.0, 0.1)}
	var boss_out := {}
	for key: String in bosses:
		var bs: Dictionary = bosses[key]
		boss_out[key] = {"tran": bs["tran"], "ha": bs["ha"], "ti_le_ha": snappedf(float(bs["ha"]) / maxf(1.0, float(bs["tran"])), 0.001),
			"giay_ha_trung_vi": snappedf(_median(bs["giay_ha"]), 0.1), "dps_trung_vi": snappedf(_median(bs["dps"]), 0.1),
			"trung_tb": snappedf(float(bs["trung"]) / maxf(1.0, float(bs["tran"])), 0.1),
			"mat_mau_tb": snappedf(float(bs["mat_mau"]) / maxf(1.0, float(bs["tran"])), 0.1),
			"hoa_rong_tb": snappedf(float(bs["hoa_rong"]) / maxf(1.0, float(bs["tran"])), 0.1)}
	var map_out := {}
	for mk: String in maps:
		var ms: Dictionary = maps[mk]
		map_out[mk] = {"so_phong": ms["phong"], "giay_trung_vi": snappedf(_median(ms["giay"]), 0.1),
			"giay_moi_diem_trung_vi": snappedf(_median(ms["giay_diem"]), 0.01), "chi_phong_1": ms["chi_phong_1"],
			"mat_mau_tb": snappedf(float(ms["mat_mau"]) / maxf(1.0, float(ms["phong"])), 0.1),
			"ti_le_chet": snappedf(float(ms["chet"]) / maxf(1.0, float(ms["phong"])), 0.001)}
	var sim_s := float(sim_steps) * World.DT
	var wall_s := wall_us / 1.0e6
	return {
		"so_luot": n,
		"ket_qua": counts,
		"ti_le_thang": snappedf(float(wins) / maxf(1.0, n), 0.001),
		"ti_le_qua_10": snappedf(rate10, 0.001),
		"so_luot_toi_10": reached10,
		"phong_chet_trung_vi": _median(death_rooms),
		"giay_phong_trung_vi": snappedf(_median(room_times), 0.01),
		"so_phong_sach": room_times.size(),
		"mat_mau_tb": snappedf(float(dmg) / maxf(1.0, n), 0.1),
		"trung_tb": snappedf(float(hits) / maxf(1.0, n), 0.1),
		"ne_tb": snappedf(float(near) / maxf(1.0, n), 0.1),
		"ha_quai_tb": snappedf(float(kills) / maxf(1.0, n), 0.1),
		"trung_boi": hit_by,
		"chet_boi": killed_by,
		"mat_mau_phong": dmg_room,
		"trum": boss_out,
		"theo_ky_nang": per_skill,
		"theo_so_do": map_out,
		"quai_gap": met,
		"quai_ket": stuck,
		"ti_le_quai_ket": snappedf(float(stuck) / maxf(1.0, float(met)), 0.0001),
		"giay_ket": snappedf(stuck_s, 0.1),
		"vo_dau": jars,
		"theo_ky_nang_thang": m2["theo_ky_nang_thang"],
		"theo_song_ky": m2["theo_song_ky"],
		"sat_nung": m2["sat_nung"],
		"cho_mua": m2["cho_mua"],
		"so_luot_toi_11": m2["toi_11"],
		"so_luot_toi_20": m2["toi_20"],
		"chang_chet": m2["chang_chet"],
		"vo_so_den_11_trung_vi": m2["vo_so_den_11_trung_vi"],
		"phut_mo_phong": snappedf(sim_s / 60.0, 0.01),
		"thoi_gian_chay_s": snappedf(wall_s, 0.01),
		"nhanh_hon_thuc": snappedf(sim_s / maxf(0.000001, wall_s), 0.1),
		"ms_moi_buoc": snappedf(wall_us / 1000.0 / maxf(1.0, sim_steps), 0.0001),
	}


## Phần M2 của tổng hợp: theo kỹ năng (tỉ lệ thắng chương, build lúc vào phòng 11), theo Song Kỹ, Khối Sắt Nung, Chợ.
## "co_khong" = tỉ lệ thắng có − không, CHỈ trong lượt vào được phòng 11 (kỹ năng) / 20 (Song Kỹ) — bỏ thiên lệch sống sót (lượt chết sớm
## có ít kỹ năng hơn nên kỹ năng nào cũng "có lợi" ở cột lệch thô).
func _summarize_m2(reports: Array) -> Dictionary:
	var reach11: Array = []
	var reach20: Array = []
	var twins_taken := {}
	var twins_won := {}
	var shop := {}
	var iron_fights := 0
	var iron_hit_fights := 0
	var iron := {"nhat": 0, "nem": 0, "trung": 0}
	for r: Dictionary in reports:
		if not (r.get("ky_nang_den_11", {}) as Dictionary).is_empty():
			reach11.append(r)
		if not (r.get("ky_nang_den_20", {}) as Dictionary).is_empty():
			reach20.append(r)
		var won := str(r["ket_qua"]) == "thang"
		for id: String in r.get("song_ky", []):
			twins_taken[id] = int(twins_taken.get(id, 0)) + 1
			if won:
				twins_won[id] = int(twins_won.get(id, 0)) + 1
		for id: String in r.get("cho_mua", []):
			shop[id] = int(shop.get(id, 0)) + 1
		var sn: Dictionary = r.get("sat_nung", {})
		for k: String in iron:
			iron[k] = int(iron[k]) + int(sn.get(k, 0))
		for b: Dictionary in r.get("trum", []):
			if not bool(b.get("phu", false)) and int(b.get("pha_cuoi", 1)) >= 3:
				iron_fights += 1
				if int(b.get("sat_nung_trung", 0)) > 0:
					iron_hit_fights += 1
	var per_skill := _with_without(reach11, "ky_nang_den_11")
	var per_twin := _with_without(reach20, "ky_nang_den_20", true)
	for id: String in twins_taken:
		var d: Dictionary = per_twin.get(id, {})
		d["so_luot_lay"] = int(twins_taken[id])
		d["ti_le_thang_khi_lay"] = snappedf(float(twins_won.get(id, 0)) / maxf(1.0, float(twins_taken[id])), 0.001)
		per_twin[id] = d
	iron["tran_toi_pha_3"] = iron_fights
	iron["tran_trung_it_nhat_1"] = iron_hit_fights
	iron["ti_le"] = snappedf(float(iron_hit_fights) / maxf(1.0, float(iron_fights)), 0.001)
	# Chặng chết của lượt thua (≤ 10 / 11–19 / 20) và vỏ sò lúc vào phòng 11 (02 §1.3: ≈ 110–150).
	var stages := {"<=10": 0, "11-19": 0, "20": 0}
	var shells11: Array = []
	for r: Dictionary in reports:
		if str(r["ket_qua"]) == "thua":
			var pr := int(r["phong"])
			var key := "<=10" if pr <= 10 else ("11-19" if pr <= 19 else "20")
			stages[key] = int(stages[key]) + 1
		if int(r.get("vo_so_den_11", -1)) >= 0:
			shells11.append(int(r["vo_so_den_11"]))
	return {"theo_ky_nang_thang": per_skill, "theo_song_ky": per_twin, "sat_nung": iron, "cho_mua": shop,
		"toi_11": reach11.size(), "toi_20": reach20.size(), "chang_chet": stages,
		"vo_so_den_11_trung_vi": _median(shells11) if not shells11.is_empty() else -1}


## {id: {so_luot (có), ti_le_thang (khi có), co_khong (điểm %: thắng có − không)}} trong `runs` theo build ở khóa `key`.
func _with_without(runs: Array, key: String, twins_only: bool = false) -> Dictionary:
	var ids := {}
	for r: Dictionary in runs:
		for id: String in r.get(key, {}):
			if twins_only != RulesData.get_default().twins.has(id):
				continue
			ids[id] = true
	var out := {}
	for id: String in ids:
		var a := 0
		var aw := 0
		var b := 0
		var bw := 0
		for r: Dictionary in runs:
			var won := str(r["ket_qua"]) == "thang"
			if (r.get(key, {}) as Dictionary).has(id):
				a += 1
				aw += 1 if won else 0
			else:
				b += 1
				bw += 1 if won else 0
		var ra := float(aw) / maxf(1.0, a)
		var rb := float(bw) / maxf(1.0, b)
		out[id] = {"so_luot": a, "ti_le_thang": snappedf(ra, 0.001), "co_khong": snappedf((ra - rb) * 100.0, 0.1) if a > 0 and b > 0 else 0.0}
	return out


func _print_summary(s: Dictionary, replay: bool) -> void:
	print("")
	var counts: Dictionary = s["ket_qua"]
	var parts := PackedStringArray()
	for k: String in counts:
		parts.append("%s %d" % [k, int(counts[k])])
	print("%d lượt (%s) · thắng %.1f%% · qua phòng 10: %.1f%% · phòng chết trung vị %s · phòng sạch trung vị %.1f s (%d phòng)" % [
		int(s["so_luot"]), ", ".join(parts), float(s["ti_le_thang"]) * 100.0, float(s["ti_le_qua_10"]) * 100.0,
		str(s["phong_chet_trung_vi"]) if float(s["phong_chet_trung_vi"]) > 0.0 else "—", float(s["giay_phong_trung_vi"]),
		int(s["so_phong_sach"])])
	print("Mỗi lượt TB: trúng %.1f lần, mất %.1f máu, Né! %.1f, hạ %.1f quái" % [float(s["trung_tb"]), float(s["mat_mau_tb"]),
		float(s["ne_tb"]), float(s["ha_quai_tb"])])
	var bosses: Dictionary = s.get("trum", {})
	for key: String in bosses:
		var b: Dictionary = bosses[key]
		print("Trùm %s: %d trận, hạ %d (%.0f%%), thời gian hạ trung vị %.1f s, DPS hiệu dụng trung vị %.1f, TB trúng %.1f (−%.1f máu), Hóa Rồng %.1f" % [
			key, int(b["tran"]), int(b["ha"]), float(b["ti_le_ha"]) * 100.0, float(b["giay_ha_trung_vi"]), float(b["dps_trung_vi"]),
			float(b["trung_tb"]), float(b["mat_mau_tb"]), float(b["hoa_rong_tb"])])
	print("Bị trúng bởi: " + _top(s.get("trung_boi", {}), 8))
	if not (s.get("chet_boi", {}) as Dictionary).is_empty():
		print("Đòn kết liễu: " + _top(s["chet_boi"], 8))
	var dr: Dictionary = s.get("mat_mau_phong", {})
	if not dr.is_empty():
		var keys: Array = dr.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
		var row := PackedStringArray()
		for k: Variant in keys:
			row.append("%s:%.1f" % [str(k), float(dr[k]) / maxf(1.0, float(s["so_luot"]))])
		print("Máu mất TB theo phòng: " + " ".join(row))
	var sm: Dictionary = s.get("theo_so_do", {})
	if not sm.is_empty():
		# THIET_KE_MAN §7.3: mỗi sơ đồ trong ±30% trung vị bể (giây sạch). Sơ đồ CHỈ dùng cho phòng 1 (`so_do_phong_1`, vd. c1_01) luôn chỉ
		# có B(1) = 5 điểm quái (02 §8) trong khi bể phòng 2–9 có B = 6–9, nên giây thô của nó luôn thấp hơn ~30% dù sơ đồ không lỗi
		# (bot lượt 1, 19/10: c1_01 9,1 s / bể 13,6 s). Sơ đồ đó không vào trung vị bể và được so theo GIÂY MỖI ĐIỂM NGÂN SÁCH.
		var times: Array = []
		var per_pt: Array = []
		for k: String in sm:
			if bool(sm[k].get("chi_phong_1", false)):
				continue
			if float(sm[k]["giay_trung_vi"]) > 0.0:
				times.append(float(sm[k]["giay_trung_vi"]))
			if float(sm[k].get("giay_moi_diem_trung_vi", 0.0)) > 0.0:
				per_pt.append(float(sm[k]["giay_moi_diem_trung_vi"]))
		var pool := _median(times)
		var pool_pt := _median(per_pt)
		print("Theo sơ đồ (phòng chiến đấu; trung vị bể %.1f s = %.2f s/điểm ngân sách — THIET_KE_MAN §7.3: mỗi sơ đồ ±30%%; sơ đồ chỉ phòng 1 so theo s/điểm):" % [
			pool, pool_pt])
		var mkeys: Array = sm.keys()
		mkeys.sort()
		for k: Variant in mkeys:
			var d: Dictionary = sm[k]
			var pt := float(d.get("giay_moi_diem_trung_vi", 0.0))
			var p1 := bool(d.get("chi_phong_1", false))
			var off := false
			if int(d["so_phong"]) >= 20:
				if p1 and pool_pt > 0.0 and pt > 0.0:
					off = absf(pt / pool_pt - 1.0) > 0.3
				elif pool > 0.0:
					off = absf(float(d["giay_trung_vi"]) / pool - 1.0) > 0.3
			print("  %-12s %5d phòng · sạch %5.1f s (%4.2f s/điểm)%s · −%4.1f máu · chết %4.1f%%%s" % [str(k), int(d["so_phong"]),
				float(d["giay_trung_vi"]), pt, " [chỉ phòng 1]" if p1 else "", float(d["mat_mau_tb"]), float(d["ti_le_chet"]) * 100.0,
				"  ← lệch quá 30%" if off else ""])
	print("Quái kẹt (≥ 3 s đứng yên, không đường bắn / không áp sát): %d/%d = %.2f%% · tổng %.0f s" % [int(s.get("quai_ket", 0)),
		int(s.get("quai_gap", 0)), float(s.get("ti_le_quai_ket", 0.0)) * 100.0, float(s.get("giay_ket", 0.0))])
	var vd: Dictionary = s.get("vo_dau", {})
	if int(vd.get("vo_dau_no", 0)) > 0:
		print("Vò dầu rái: nổ %d lần (đạn ta làm vỡ %d, đạn quái %d) · quái trúng %d lượt · nổ trúng ≥ 2 quái %d lần · nổ trúng người chơi %d lần" % [
			int(vd["vo_dau_no"]), int(vd["vo_dau_ta_no"]), int(vd["vo_dau_quai_no"]), int(vd["vo_dau_trung_quai"]), int(vd.get("vo_dau_no_cum", 0)),
			int(vd["vo_dau_trung_ta"])])
	var ps: Dictionary = s.get("theo_ky_nang", {})
	if not ps.is_empty():
		var ids: Array = ps.keys()
		ids.sort_custom(func(a: Variant, b: Variant) -> bool: return float(ps[a]["lech_diem"]) > float(ps[b]["lech_diem"]))
		print("Theo kỹ năng (build lúc vào phòng 10; tỉ lệ qua phòng 10 khi có · lệch so với TB, điểm %):")
		for id: Variant in ids:
			var d: Dictionary = ps[id]
			print("  %-16s %4d lượt · %5.1f%% · %+5.1f" % [str(id), int(d["so_luot"]), float(d["ti_le_qua_10"]) * 100.0, float(d["lech_diem"])])
	var pk: Dictionary = s.get("theo_ky_nang_thang", {})
	if not pk.is_empty():
		var ids: Array = pk.keys()
		ids.sort_custom(func(a: Variant, b: Variant) -> bool: return float(pk[a]["co_khong"]) > float(pk[b]["co_khong"]))
		print("Theo kỹ năng — thắng chương (build lúc vào phòng 11, %d lượt tới 11; tỉ lệ thắng khi có · có − không, điểm %% — 02 §13 ±15):" % int(s.get("so_luot_toi_11", 0)))
		for id: Variant in ids:
			var d: Dictionary = pk[id]
			print("  %-16s %4d lượt · %5.1f%% · %+5.1f%s" % [str(id), int(d["so_luot"]), float(d["ti_le_thang"]) * 100.0, float(d["co_khong"]),
				"  ← lệch quá 15" if absf(float(d["co_khong"])) > 15.0 and int(d["so_luot"]) >= 20 else ""])
	var pt: Dictionary = s.get("theo_song_ky", {})
	if not pt.is_empty():
		print("Theo Song Kỹ (lấy · thắng khi lấy · [có − không trong %d lượt tới phòng 20]):" % int(s.get("so_luot_toi_20", 0)))
		for id: Variant in pt:
			var d: Dictionary = pt[id]
			print("  %-12s lấy %4d lượt · thắng %5.1f%% · [%+5.1f]" % [str(id), int(d.get("so_luot_lay", 0)), float(d.get("ti_le_thang_khi_lay", 0.0)) * 100.0,
				float(d.get("co_khong", 0.0))])
	var sn: Dictionary = s.get("sat_nung", {})
	if int(sn.get("tran_toi_pha_3", 0)) > 0 or int(sn.get("nhat", 0)) > 0:
		print("Khối Sắt Nung: nhặt %d · ném %d · trúng %d · trận trùm tới pha 3: %d, ném trúng ≥ 1 lần %d (%.0f%% — 02 §13: ≥ 60%%)" % [
			int(sn.get("nhat", 0)), int(sn.get("nem", 0)), int(sn.get("trung", 0)), int(sn.get("tran_toi_pha_3", 0)),
			int(sn.get("tran_trung_it_nhat_1", 0)), float(sn.get("ti_le", 0.0)) * 100.0])
	if not (s.get("cho_mua", {}) as Dictionary).is_empty():
		print("Chợ đã mua: " + _top(s["cho_mua"], 8))
	if float(s.get("vo_so_den_11_trung_vi", -1)) >= 0.0:
		print("Vỏ sò lúc vào phòng 11 (trung vị, 02 §1.3: ≈ 110–150): %s" % str(s["vo_so_den_11_trung_vi"]))
	var cs: Dictionary = s.get("chang_chet", {})
	if not cs.is_empty():
		var lost := maxi(1, int(cs["<=10"]) + int(cs["11-19"]) + int(cs["20"]))
		print("Lượt thua theo chặng: ≤ 10: %d (%.0f%%) · 11–19: %d · 20: %d (trung vị ≥ 11 cần chặng ≤ 10 < 50%% lượt thua)" % [
			int(cs["<=10"]), float(cs["<=10"]) * 100.0 / float(lost), int(cs["11-19"]), int(cs["20"])])
	print("Tiêu chí M2 (1) — thắng chương 25–35%%: %s (%.1f%%) · phòng chết trung vị 11–14: %s (%s)" % [
		"ĐẠT" if float(s["ti_le_thang"]) >= 0.25 and float(s["ti_le_thang"]) <= 0.35 else "CHƯA", float(s["ti_le_thang"]) * 100.0,
		"ĐẠT" if float(s["phong_chet_trung_vi"]) >= 11.0 and float(s["phong_chet_trung_vi"]) <= 14.0 else "CHƯA", str(s["phong_chet_trung_vi"])])
	var sim_min := float(s["phut_mo_phong"])
	var wall := float(s["thoi_gian_chay_s"])
	print("Thời gian: %.2f phút mô phỏng trong %.2f s chạy thật (×%.0f thời gian thực, %.4f ms/bước)%s" % [sim_min, wall,
		float(s["nhanh_hon_thuc"]), float(s["ms_moi_buoc"]), (" + phát lại %.2f s" % float(s["thoi_gian_phat_lai_s"])) if replay else ""])
	# Tiêu chí M0b (3): 10 phút mô phỏng < 20 s ⇔ ≥ 30 lần thời gian thực (07 §8).
	print("Tiêu chí M0b (3) — headless ≥ ×30 thời gian thực (10 phút < 20 s): %s (10 phút ≈ %.1f s)" % [
		"ĐẠT" if float(s["nhanh_hon_thuc"]) >= 30.0 else "CHƯA ĐẠT", 600.0 / maxf(0.001, float(s["nhanh_hon_thuc"]))])


## "khóa n, khóa n, ..." theo số giảm dần, tối đa `k` mục.
func _top(d: Dictionary, k: int) -> String:
	if d.is_empty():
		return "—"
	var keys: Array = d.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(d[a]) > int(d[b]))
	var out := PackedStringArray()
	for i in mini(k, keys.size()):
		out.append("%s %d" % [str(keys[i]), int(d[keys[i]])])
	return ", ".join(out)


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
