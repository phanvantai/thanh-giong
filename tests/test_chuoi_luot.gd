extends RefCounted
## Test luật chuỗi lượt (ChuoiLuot — tools/mo_phong.gd --chuoi-luot, docs/07 §9.3, 04 §9; story 006 AC5). Thuần trên Dictionary hồ sơ,
## không chạy lượt nào. Giá lấy từ data thật (mat_trong.json, vu_khi.json) để test không chép số.


func _kq(shells: int, ket: String, ch: int, dk: String = "thuong", trum: Array = []) -> Dictionary:
	return {"vo_so_cuoi": shells, "ket_qua": ket, "chuong": ch, "do_kho": dk, "trum": trum}


## Chọn chương: Thường cao nhất chưa thắng → Ác Mộng thấp nhất chưa thắng → Ác Mộng chương 3.
func test_chon_chuong_theo_tien_do(t: Object) -> bool:
	var p := ChuoiLuot.new_profile()
	t.eq(ChuoiLuot.pick_mode(p), {"chuong": 1, "do_kho": "thuong"}, "hồ sơ trống: chương 1 Thường")
	p["chuong_thang"] = [1]
	t.eq(ChuoiLuot.pick_mode(p), {"chuong": 2, "do_kho": "thuong"}, "thắng 1: chương 2")
	p["chuong_thang"] = [1, 2, 3]
	t.eq(ChuoiLuot.pick_mode(p), {"chuong": 4, "do_kho": "thuong"}, "thắng 1–3 Thường: chương 4 (1.1, docs/10 §4 #3)")
	p["chuong_thang"] = [1, 2, 3, 4]
	t.eq(ChuoiLuot.pick_mode(p), {"chuong": 5, "do_kho": "thuong"}, "thắng 1–4 Thường: chương 5 (1.2, docs/11 §2 #10)")
	p["chuong_thang"] = [1, 2, 3, 4, 5]
	t.eq(ChuoiLuot.pick_mode(p), {"chuong": 1, "do_kho": "ac_mong"}, "phá đảo Thường: Ác Mộng chương 1")
	p["ac_mong_thang"] = [1, 3]
	t.eq(ChuoiLuot.pick_mode(p), {"chuong": 2, "do_kho": "ac_mong"}, "Ác Mộng thấp nhất chưa thắng")
	p["ac_mong_thang"] = [1, 2, 3]
	t.eq(ChuoiLuot.pick_mode(p), {"chuong": 4, "do_kho": "ac_mong"}, "Ác Mộng 1–3 xong: Ác Mộng chương 4")
	p["ac_mong_thang"] = [1, 2, 3, 4]
	t.eq(ChuoiLuot.pick_mode(p), {"chuong": 5, "do_kho": "ac_mong"}, "Ác Mộng 1–4 xong: Ác Mộng chương 5")
	p["ac_mong_thang"] = [1, 2, 3, 4, 5]
	t.eq(ChuoiLuot.pick_mode(p), {"chuong": 5, "do_kho": "ac_mong"}, "xong hết: Ác Mộng chương cuối")
	return true


## Cộng vỏ sò: không quảng cáo = đúng số mang về; mọi lượt quảng cáo = +50% (làm tròn xuống, như RunOverlay.bonus_shells).
func test_vo_so_va_quang_cao(t: Object) -> bool:
	var a := ChuoiLuot.new_profile()
	t.eq(ChuoiLuot.apply_run(a, _kq(231, "thua", 1), "khong"), 231, "không quảng cáo")
	var b := ChuoiLuot.new_profile()
	t.eq(ChuoiLuot.apply_run(b, _kq(231, "thua", 1), "moi_luot"), 231 + RunOverlay.bonus_shells(231), "+50% vỏ sò")
	t.eq(int(b["vo_so"]), 346, "hồ sơ cộng cả phần quảng cáo")
	t.eq(int(b["so_luot"]), 1, "đếm lượt")
	return true


## Thắng chương ghi đúng bảng (Thường / Ác Mộng), mở Nỏ ở Lò Đúc; trùm hạ lần đầu mở kỹ năng `mo_khoa` = id trùm.
func test_thang_mo_chuong_vu_khi_ky_nang(t: Object) -> bool:
	var p := ChuoiLuot.new_profile()
	ChuoiLuot.apply_run(p, _kq(600, "thang", 1, "thuong", [{"kind": "thuong_luong", "thang": true}, {"kind": "ngu_tinh", "thang": true}]),
		"khong")
	t.eq(p["chuong_thang"], [1], "thắng chương 1 Thường")
	t.eq(LoDuc.level(p, "no_dong"), 1, "Nỏ mở khi thắng chương 1")
	t.check((p["ky_nang_mo"] as Array).has("thuy_nuoc_xoay"), "hạ Thuồng Luồng mở Nước Xoáy")
	t.check((p["ky_nang_mo"] as Array).has("hoa_sat_nung"), "hạ Ngư Tinh mở Sắt Nung")
	ChuoiLuot.apply_run(p, _kq(10, "thua", 2, "thuong", [{"kind": "cao_ba_duoi", "thang": false}]), "khong")
	t.check(not (p["ky_nang_mo"] as Array).has("hoa_lua_lan"), "trùm chưa hạ thì chưa mở")
	ChuoiLuot.apply_run(p, _kq(10, "thang", 1, "ac_mong"), "khong")
	t.eq(p["ac_mong_thang"], [1], "thắng Ác Mộng ghi riêng")
	t.eq(p["chuong_thang"], [1], "không ghi trùng")
	return true


## Tiêu tham lam: mua thứ rẻ nhất trước (ô vòng 1 cấp 1), dừng khi hết tiền; "khong" không tiêu; vũ khí chỉ khi rẻ nhất.
func test_tieu_tham_lam(t: Object) -> bool:
	var rd := RulesData.get_default()
	var c1 := MatTrong.next_cost(ChuoiLuot.new_profile(), "mt_mau", rd)
	var p := ChuoiLuot.new_profile()
	p["vo_so"] = c1 * 2 + 1
	var bought := ChuoiLuot.spend(p, "tham_lam", "lao_dong", rd)
	t.eq(bought.size(), 2, "đủ tiền 2 ô rẻ nhất")
	t.check(not bought[0].begins_with("vk:"), "ô Mặt Trống rẻ hơn vũ khí")
	t.eq(int(p["vo_so"]), 1, "còn 1 sò")
	t.eq(int(p["da_tieu"]), c1 * 2, "đếm đã tiêu")
	var q := ChuoiLuot.new_profile()
	q["vo_so"] = 5000
	t.eq(ChuoiLuot.spend(q, "khong").size(), 0, "khong: không tiêu")
	t.eq(int(q["vo_so"]), 5000, "giữ nguyên")
	# Vòng 1 đầy (vòng 2 khóa tới khi đủ tổng cấp → vòng 2 mở), vũ khí đang dùng trước vũ khí khác khi cùng giá.
	var w := ChuoiLuot.new_profile()
	w["vo_so"] = 1 << 24
	ChuoiLuot.spend(w, "tham_lam", "lao_dong", rd)
	t.check(MatTrong.complete(w, rd), "đủ tiền: khắc hết Mặt Trống")
	t.check(not ChuoiLuot.complete(w, rd), "chưa mở Nỏ / Rìu / Long Châu thì chưa \"đủ\"")
	t.eq(LoDuc.level(w, "lao_dong"), LoDuc.max_level("lao_dong", rd), "Lao cấp tối đa")
	return true


## Mốc 04 §9 theo hồ sơ.
func test_moc(t: Object) -> bool:
	var p := ChuoiLuot.new_profile()
	t.eq(ChuoiLuot.milestones(p).size(), 0, "hồ sơ trống: chưa mốc nào")
	p["chuong_thang"] = [1, 2]
	t.eq(ChuoiLuot.milestones(p), PackedStringArray(["thang_c1", "thang_c2"]), "thắng 1–2")
	p["chuong_thang"] = [1, 2, 3]
	p["ac_mong_thang"] = [3, 1, 2]
	t.eq(ChuoiLuot.milestones(p), PackedStringArray(["thang_c1", "thang_c2", "thang_c3", "ac_mong_3"]), "xong Ác Mộng")
	return true


## 29/10 (AC5): `nguoi_moi` lượt đầu đời là bot `de` ("Người mới", 07 §9.3), sau đó mức đã chọn; 0 = cả chuỗi một mức.
func test_nguoi_moi_lam_quen_bang_bot_de(t: Object) -> bool:
	t.eq(ChuoiLuot.level_for(0, "trung_binh", 3), "de", "lượt đầu đời: người mới")
	t.eq(ChuoiLuot.level_for(2, "trung_binh", 3), "de", "lượt 3: còn làm quen")
	t.eq(ChuoiLuot.level_for(3, "trung_binh", 3), "trung_binh", "lượt 4: mức chuẩn")
	t.eq(ChuoiLuot.level_for(0, "trung_binh", 0), "trung_binh", "0 lượt làm quen: như trước 29/10")
	t.check(BotProfiles.has_level(ChuoiLuot.MUC_NGUOI_MOI), "mức người mới có trong bot_profiles")
	return true


## 29/10 (AC5, 04 §2.1): lượt đầu đời mang về tối thiểu giá ô Mặt Trống đầu tiên; từ lượt 2 là đúng số nhặt.
func test_luot_dau_doi_san_vo_so(t: Object) -> bool:
	var rd := RulesData.get_default()
	var san := MatTrong.first_carve_cost(rd)
	var p := ChuoiLuot.new_profile()
	t.eq(ChuoiLuot.apply_run(p, _kq(63, "thua", 1), "khong", rd), san, "lượt đầu thua sớm (63 sò) → mang về %d" % san)
	t.eq(ChuoiLuot.apply_run(p, _kq(63, "thua", 1), "khong", rd), 63, "lượt 2: không có sàn")
	t.check(ChuoiLuot.spend(ChuoiLuot.new_profile().merged({"vo_so": san}, true), "tham_lam", "lao_dong", rd).size() == 1,
		"sàn đủ khắc đúng một ô")
	return true
