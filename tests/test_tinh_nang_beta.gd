extends RefCounted
## Công tắc tính năng beta = bản mở rộng 1.1 "Bọc trăm trứng" (src/meta/tinh_nang_beta.gd, docs/10 §11). Quy ước tests/run_tests.gd
## (runner ép BẬT trước mỗi test; test ở đây ép TẮT khi cần rồi trả lại).
## - Tắt: game như 1.0 — chương [1, 2, 3], 3 thẻ Chọn chương, Thư Tịch 30 trang, 25 thành tựu, 8 tranh, chuỗi lượt bot phá đảo Thường
##   1–3 thì sang Ác Mộng chương 1.
## - Bật: chương 4, 4 thẻ, 41 trang, 28 thành tựu, 12 tranh.
## - Mặc định của dự án (project.godot `llq/tinh_nang_beta`) là false.
## - Cờ lệnh: --beta / --beta=0 / --chuong=4.
## - Cài đặt: 7 lần chạm liên tiếp vào dòng phiên bản đảo công tắc và ghi hồ sơ `cai_dat.beta`; chạm thưa (> 1,5 s) đếm lại.

const DIR := "user://test_tinh_nang_beta/"


func _with_profile() -> String:
	var old := SaveIO.base_dir
	SaveIO.base_dir = DIR
	Profile.reset()
	return old


func _restore(old: String) -> void:
	Profile.reset()
	Profile.unload()
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR.path_join(f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	SaveIO.base_dir = old
	TinhNangBeta.ep(true)


func test_tat_thi_nhu_ban_1_0(t: Object) -> bool:
	TinhNangBeta.ep(false)
	t.check(not TinhNangBeta.bat(), "ép tắt")
	t.eq(Unlocks.built_chapters(), [1, 2, 3], "chương có nội dung: 1–3")
	t.eq(Unlocks.chapter_count(), 3, "3 thẻ Chọn chương")
	t.eq(ThuTich.total(), 30, "Thư Tịch 30 trang như 1.0")
	t.eq(ThanhTuu.ids().size(), 25, "25 thành tựu")
	t.check(not ThanhTuu.ids().has("tt26"), "không có tt26")
	t.eq(ThanhTuu.def("tt27"), {}, "không tra được tt27")
	t.eq(TranhTruyen.pictures().size(), 8, "8 tranh")
	t.eq(ThuTich.page("trum_giao_long").is_empty(), true, "không tra được trang Giao Long")
	var p := ChuoiLuot.new_profile()
	p["chuong_thang"] = [1, 2, 3]
	t.eq(ChuoiLuot.pick_mode(p), {"chuong": 1, "do_kho": "ac_mong"}, "bot phá đảo Thường 1–3 → Ác Mộng chương 1 (luật 1.0)")
	TinhNangBeta.ep(true)
	return true


func test_bat_thi_co_ban_mo_rong(t: Object) -> bool:
	TinhNangBeta.ep(true)
	t.eq(Unlocks.built_chapters(), [1, 2, 3, 4], "chương 4 có nội dung")
	t.eq(Unlocks.chapter_count(), 4, "4 thẻ")
	t.eq(ThuTich.total(), 41, "41 trang")
	t.eq(ThanhTuu.ids().size(), 28, "28 thành tựu")
	t.eq(TranhTruyen.pictures().size(), 12, "12 tranh")
	t.check(not ThuTich.page("trum_giao_long").is_empty(), "có trang Giao Long")
	return true


## Đảo công tắc phải xóa bộ đệm chương (không cần mở lại app).
func test_dao_xoa_bo_dem(t: Object) -> bool:
	TinhNangBeta.ep(true)
	t.eq(Unlocks.built_chapters().size(), 4, "bật: 4")
	TinhNangBeta.ep(false)
	t.eq(Unlocks.built_chapters().size(), 3, "tắt ngay sau: 3 (bộ đệm đã xóa)")
	TinhNangBeta.ep(true)
	t.eq(Unlocks.built_chapters().size(), 4, "bật lại: 4")
	return true


func test_mac_dinh_du_an_la_tat(t: Object) -> bool:
	t.eq(ProjectSettings.get_setting(TinhNangBeta.CAI_DAT_DU_AN, true), false, "project.godot llq/tinh_nang_beta = false")
	return true


func test_doc_co_lenh(t: Object) -> bool:
	t.eq(TinhNangBeta.doc_co(PackedStringArray()), -1, "không cờ")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--beta"])), 1, "--beta")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--beta=1"])), 1, "--beta=1")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--beta=0"])), 0, "--beta=0")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--chuong=4", "--phong=20"])), 1, "--chuong=4 bật")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--chuong=3"])), -1, "--chuong=3 không đổi")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--chuong=4", "--beta=0"])), 0, "--beta=0 thắng")
	return true


## Hồ sơ `cai_dat.beta` quyết định khi không ép, không cờ lệnh (cờ lệnh của tiến trình test không có --beta / --chuong).
func test_ho_so_quyet_dinh(t: Object) -> bool:
	var old := _with_profile()
	TinhNangBeta.ep_bo()
	if TinhNangBeta.doc_co(OS.get_cmdline_user_args()) >= 0:
		t.check(true, "tiến trình test có cờ beta — bỏ qua")
		_restore(old)
		return true
	t.check(not TinhNangBeta.bat(), "hồ sơ mới: theo project.godot = tắt")
	t.check(TinhNangBeta.dat(true), "dat(true) → bật")
	t.eq(Profile.setting("beta"), true, "ghi cai_dat.beta")
	t.eq(Unlocks.chapter_count(), 4, "bật qua hồ sơ: 4 thẻ")
	t.check(not TinhNangBeta.dao(), "dao() → tắt")
	t.eq(Unlocks.built_chapters(), [1, 2, 3], "tắt qua hồ sơ: 1–3")
	_restore(old)
	return true


func test_cai_dat_bay_cham(t: Object) -> bool:
	var old := _with_profile()
	TinhNangBeta.ep_bo()
	if TinhNangBeta.doc_co(OS.get_cmdline_user_args()) >= 0:
		_restore(old)
		return true
	var s := Settings.new()
	(t as SceneTree).root.add_child(s)
	if not s.is_node_ready():
		s.call("_ready")
	var nhan := s.find_child("TrangThaiBeta", true, false) as Label
	t.check(nhan != null and not nhan.visible, "tắt: không hiện dòng beta")
	t.check(s.find_child("PhienBan", true, false) != null, "có dòng phiên bản")
	var ms := 10000
	for i in 6:
		t.check(not s.beta_tap(ms), "chạm %d chưa đảo" % (i + 1))
		ms += 300
	t.check(s.beta_tap(ms), "chạm 7 → đảo")
	t.check(TinhNangBeta.bat(), "đã bật")
	t.eq(Profile.setting("beta"), true, "ghi hồ sơ")
	t.check(nhan.visible, "hiện dòng 'Tính năng beta: BẬT'")
	t.check(FileAccess.file_exists(Profile.path()), "đã lưu hồ sơ ra đĩa")
	# Chạm thưa: đếm lại từ 1.
	ms += 5000
	for i in 6:
		s.beta_tap(ms)
		ms += 300
	ms += 2000
	t.check(not s.beta_tap(ms), "cách 2 s: đếm lại, chưa đảo")
	t.check(TinhNangBeta.bat(), "vẫn bật")
	for i in 6:
		ms += 300
		s.beta_tap(ms)
	t.check(not TinhNangBeta.bat(), "7 chạm liền nữa → tắt")
	t.check(not nhan.visible, "ẩn dòng beta")
	(t as SceneTree).root.remove_child(s)
	s.free()
	_restore(old)
	return true
