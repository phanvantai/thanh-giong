extends RefCounted
## Công tắc tính năng beta, mỗi bản mở rộng một công tắc (src/meta/tinh_nang_beta.gd, docs/10 §11). Quy ước tests/run_tests.gd
## (runner ép BẬT mọi bản trước mỗi test; test ở đây ép tắt khi cần rồi trả lại).
## - Tắt hết: game như 1.0 — chương [1, 2, 3], 3 thẻ, Thư Tịch 30 trang, 25 thành tựu, 8 tranh, bot phá đảo Thường 1–3 → Ác Mộng 1.
## - Bật "1.1": chương 4, 41 trang, 28 thành tựu, 12 tranh.
## - Mỗi bản độc lập: tắt "1.1" không đụng "1.2" và ngược lại; chương mở khi thắng chương CÓ NỘI DUNG liền trước.
## - project.godot `llq/tinh_nang_beta` = "1.1" từ 1.1.0 (story 009): "1.1" đã phát hành → luôn bật, hồ sơ không tắt được, không có công tắc
##   ở nhóm beta ẩn; "1.2" chưa phát hành → vẫn theo hồ sơ / menu ẩn. Test luật hồ sơ giả project = "" qua `ep_du_an`.
## - Cờ lệnh: --beta / --beta=0 / --beta=1.1,1.2 / --chuong=4.
## - Hồ sơ cũ ghi `cai_dat.beta = true` (một công tắc, 04/11) = bật "1.1".
## - Cài đặt: 7 lần chạm liên tiếp vào dòng phiên bản mở nhóm "Tính năng beta" (một công tắc mỗi bản); 7 lần nữa đóng nhóm và tắt hết.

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
	TinhNangBeta.ep_du_an(null)
	TinhNangBeta.ep(true)


## Tiến trình test có cờ beta / --chuong trên dòng lệnh thì bỏ qua phần đo hồ sơ (cờ thắng hồ sơ).
func _co_co_lenh() -> bool:
	return not TinhNangBeta.doc_co(OS.get_cmdline_user_args()).is_empty()


func test_tat_het_thi_nhu_ban_1_0(t: Object) -> bool:
	TinhNangBeta.ep(false)
	t.check(not TinhNangBeta.bat("1.1") and not TinhNangBeta.bat("1.2"), "ép tắt hết")
	t.check(not TinhNangBeta.bat_bat_ky(), "không bản nào bật")
	t.eq(Unlocks.built_chapters(), [1, 2, 3], "chương có nội dung: 1–3")
	t.eq(Unlocks.card_chapters(), [1, 2, 3], "3 thẻ Chọn chương")
	t.eq(Unlocks.chapter_count(), 3, "3 thẻ")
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


func test_bat_1_1_thi_co_chuong_4(t: Object) -> bool:
	TinhNangBeta.ep(false)
	TinhNangBeta.ep_mot("1.1", true)
	t.check(TinhNangBeta.bat("1.1") and not TinhNangBeta.bat("1.2"), "chỉ 1.1")
	t.check(Unlocks.built_chapters().has(4), "chương 4 có nội dung")
	t.eq(Unlocks.card_chapters().slice(0, 4), [1, 2, 3, 4], "thẻ 1–4")
	t.eq(ThuTich.total(), 41, "41 trang")
	t.eq(ThanhTuu.ids().size(), 28, "28 thành tựu")
	t.eq(TranhTruyen.pictures().size(), 12, "12 tranh")
	t.check(not ThuTich.page("trum_giao_long").is_empty(), "có trang Giao Long")
	var p := Profile.defaults()
	t.check(not Unlocks.chapter_unlocked(p, 4), "chưa thắng 3: chương 4 khóa")
	p["chuong_thang"] = [1, 2, 3]
	t.check(Unlocks.chapter_unlocked(p, 4), "thắng 3: chương 4 mở")
	TinhNangBeta.ep(true)
	return true


## Mỗi bản một công tắc: tắt riêng 1.1 thì mục 1.1 biến mất, mục không beta còn nguyên; chương sau chương 3 mở khi thắng chương 3.
func test_moi_ban_mot_cong_tac(t: Object) -> bool:
	TinhNangBeta.ep(true)
	TinhNangBeta.ep_mot("1.1", false)
	t.check(not TinhNangBeta.bat("1.1") and TinhNangBeta.bat("1.2"), "1.1 tắt, 1.2 bật")
	t.check(not Unlocks.built_chapters().has(4), "không có chương 4")
	t.check(TinhNangBeta.cho_phep({"id": "x", "beta": "1.2"}), "mục 1.2 được dùng")
	t.check(not TinhNangBeta.cho_phep({"id": "x", "beta": "1.1"}), "mục 1.1 bị ẩn")
	t.check(TinhNangBeta.cho_phep({"id": "x"}), "mục không beta luôn dùng được")
	t.eq(TinhNangBeta.loc([{"id": "a"}, {"id": "b", "beta": "1.1"}, {"id": "c", "beta": "1.2"}]), [{"id": "a"}, {"id": "c", "beta": "1.2"}], "lọc")
	# Thẻ chương nhảy số (vd [1, 2, 3, 5]): chương có nội dung liền trước 5 là 3.
	Unlocks._built_cache = [1, 2, 3, 5]
	t.eq(Unlocks.card_chapters(), [1, 2, 3, 5], "thẻ [1, 2, 3, 5]")
	t.eq(Unlocks.previous_chapter(5), 3, "trước chương 5 là 3")
	var p := Profile.defaults()
	p["chuong_thang"] = [1, 2, 3]
	t.check(Unlocks.chapter_unlocked(p, 5), "thắng 3 → chương 5 mở")
	var bot := ChuoiLuot.new_profile()
	bot["chuong_thang"] = [1, 2, 3]
	t.eq(ChuoiLuot.pick_mode(bot), {"chuong": 5, "do_kho": "thuong"}, "bot đi chương 5 sau chương 3")
	TinhNangBeta.ep(true)
	return true


## Đảo công tắc phải xóa bộ đệm chương (không cần mở lại app).
func test_dao_xoa_bo_dem(t: Object) -> bool:
	TinhNangBeta.ep(true)
	t.check(Unlocks.built_chapters().has(4), "bật: có 4")
	TinhNangBeta.ep(false)
	t.eq(Unlocks.built_chapters(), [1, 2, 3], "tắt ngay sau: 1–3 (bộ đệm đã xóa)")
	TinhNangBeta.ep(true)
	t.check(Unlocks.built_chapters().has(4), "bật lại: có 4")
	return true


## 1.1.0 (story 009): project.godot phát hành "1.1", "1.2" chưa.
func test_du_an_phat_hanh_1_1(t: Object) -> bool:
	t.eq(str(ProjectSettings.get_setting(TinhNangBeta.CAI_DAT_DU_AN, "x")), "1.1", "project.godot llq/tinh_nang_beta = \"1.1\"")
	TinhNangBeta.ep_du_an(null)
	t.check(TinhNangBeta.da_phat_hanh("1.1"), "1.1 đã phát hành")
	t.check(not TinhNangBeta.da_phat_hanh("1.2"), "1.2 chưa phát hành")
	t.eq(TinhNangBeta.ban_menu(), PackedStringArray(["1.2"]), "menu ẩn chỉ còn công tắc 1.2")
	TinhNangBeta.ep_du_an("")
	t.eq(TinhNangBeta.ban_menu(), PackedStringArray(["1.1", "1.2"]), "chưa phát hành bản nào: đủ hai công tắc")
	TinhNangBeta.ep_du_an(true)
	t.eq(TinhNangBeta.ban_menu(), PackedStringArray(), "true = phát hành hết: không còn công tắc")
	TinhNangBeta.ep_du_an(null)
	return true


## Bản đã phát hành luôn bật: hồ sơ ghi tắt (từ menu ẩn, hoặc bool cũ 04/11) không làm ẩn chương 4; người đã thắng chương 3 có chương 4 mở
## ngay; nhóm beta không tự hiện chỉ vì 1.1 bật. Ép của test và cờ lệnh vẫn tắt được (đo như 1.0).
func test_ban_da_phat_hanh_luon_bat(t: Object) -> bool:
	if _co_co_lenh():
		return true
	var old := _with_profile()
	TinhNangBeta.ep_bo()
	TinhNangBeta.ep_du_an("1.1")
	t.check(TinhNangBeta.bat("1.1") and not TinhNangBeta.bat("1.2"), "hồ sơ mới: 1.1 bật, 1.2 tắt")
	t.check(Unlocks.built_chapters().has(4) and not Unlocks.built_chapters().has(5), "có chương 4, không có chương 5")
	t.check(not TinhNangBeta.menu_hien(), "nhóm beta không hiện chỉ vì 1.1 đã phát hành")
	Profile.set_setting("beta", {"1.1": false})
	TinhNangBeta.xoa_dem()
	t.check(TinhNangBeta.bat("1.1"), "hồ sơ ghi 1.1 = false: vẫn bật")
	Profile.set_setting("beta", false)
	TinhNangBeta.xoa_dem()
	t.check(TinhNangBeta.bat("1.1"), "hồ sơ bool cũ false: vẫn bật")
	t.check(TinhNangBeta.dat("1.1", false), "dat(1.1, false) không tắt được bản đã phát hành")
	var p := Profile.defaults()
	t.eq(Unlocks.chapter_state(p, 4), "khoa", "chưa thắng chương 3: thẻ chương 4 khóa")
	p["chuong_thang"] = [1, 2, 3]
	t.eq(Unlocks.chapter_state(p, 4), "mo", "hồ sơ đã thắng chương 3 (vd từ 1.0.1): chương 4 mở ngay")
	TinhNangBeta.ep_mot("1.1", false)
	t.check(not TinhNangBeta.bat("1.1"), "ép của test vẫn tắt được")
	_restore(old)
	return true


func test_doc_co_lenh(t: Object) -> bool:
	t.eq(TinhNangBeta.doc_co(PackedStringArray()), {}, "không cờ")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--beta"])), {"*": true}, "--beta")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--beta=0"])), {"*": false}, "--beta=0")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--beta=1.2"])), {"*": false, "1.2": true}, "--beta=1.2")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--beta=1.1,1.2"])), {"*": false, "1.1": true, "1.2": true}, "--beta=1.1,1.2")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--chuong=4", "--phong=20"])), {"1.1": true}, "--chuong=4 bật 1.1")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--chuong=3"])), {}, "--chuong=3 không đổi")
	t.eq(TinhNangBeta.doc_co(PackedStringArray(["--chuong=4", "--beta=0"])), {"*": false}, "--beta=0 thắng")
	return true


## Hồ sơ `cai_dat.beta` quyết định khi không ép, không cờ lệnh.
func test_ho_so_quyet_dinh(t: Object) -> bool:
	if _co_co_lenh():
		return true
	var old := _with_profile()
	TinhNangBeta.ep_bo()
	TinhNangBeta.ep_du_an("")   # luật hồ sơ của bản CHƯA phát hành
	t.check(not TinhNangBeta.bat("1.1") and not TinhNangBeta.bat("1.2"), "hồ sơ mới, chưa phát hành bản nào: tắt")
	t.check(TinhNangBeta.dat("1.2", true), "dat(1.2, true)")
	t.check(not TinhNangBeta.bat("1.1"), "1.1 vẫn tắt")
	t.eq(Profile.setting("beta"), {"1.2": true}, "ghi cai_dat.beta theo bản")
	t.check(TinhNangBeta.dat("1.1", true), "bật 1.1")
	t.check(Unlocks.built_chapters().has(4), "bật qua hồ sơ: có chương 4")
	t.check(not TinhNangBeta.dao("1.1"), "dao(1.1) → tắt")
	t.eq(Unlocks.built_chapters(), [1, 2, 3, 5], "tắt 1.1 qua hồ sơ (1.2 vẫn bật từ dòng trên): 1–3 + 5")
	# Hồ sơ của bản một công tắc (04/11) ghi bool.
	Profile.set_setting("beta", true)
	TinhNangBeta.xoa_dem()
	t.check(TinhNangBeta.bat("1.1") and not TinhNangBeta.bat("1.2"), "bool true cũ = bật 1.1")
	_restore(old)
	return true


func test_cai_dat_bay_cham(t: Object) -> bool:
	if _co_co_lenh():
		return true
	var old := _with_profile()
	TinhNangBeta.ep_bo()
	TinhNangBeta.ep_du_an("")   # menu ẩn lúc chưa phát hành bản nào (đủ hai công tắc)
	var s := Settings.new()
	(t as SceneTree).root.add_child(s)
	if not s.is_node_ready():
		s.call("_ready")
	var nhom := s.find_child("NhomBeta", true, false) as Control
	t.check(nhom != null and not nhom.visible, "chưa mở: không hiện nhóm beta")
	var ms := 10000
	for i in 6:
		t.check(not s.beta_tap(ms), "chạm %d chưa mở" % (i + 1))
		ms += 300
	t.check(s.beta_tap(ms), "chạm 7 → mở nhóm")
	t.check(nhom.visible, "hiện nhóm 'Tính năng beta'")
	t.check(not TinhNangBeta.bat("1.1") and not TinhNangBeta.bat("1.2"), "mở nhóm chưa bật bản nào")
	t.check(FileAccess.file_exists(Profile.path()), "đã lưu hồ sơ ra đĩa")
	var b11 := s.find_child("CongTacBeta_1_1", true, false) as Button
	var b12 := s.find_child("CongTacBeta_1_2", true, false) as Button
	t.check(b11 != null and b12 != null, "mỗi bản một công tắc")
	b12.pressed.emit()
	t.check(TinhNangBeta.bat("1.2") and not TinhNangBeta.bat("1.1"), "bấm công tắc 1.2: chỉ 1.2 bật")
	b11.pressed.emit()
	t.check(TinhNangBeta.bat("1.1"), "bấm công tắc 1.1: 1.1 bật")
	b11.pressed.emit()
	t.check(not TinhNangBeta.bat("1.1") and TinhNangBeta.bat("1.2"), "bấm lại: 1.1 tắt, 1.2 giữ")
	# Chạm thưa: đếm lại.
	ms += 5000
	for i in 6:
		s.beta_tap(ms)
		ms += 300
	ms += 2000
	t.check(not s.beta_tap(ms), "cách 2 s: đếm lại")
	for i in 6:
		ms += 300
		s.beta_tap(ms)
	t.check(not nhom.visible, "7 chạm nữa → đóng nhóm")
	t.check(not TinhNangBeta.bat("1.1") and not TinhNangBeta.bat("1.2"), "đóng nhóm tắt hết")
	(t as SceneTree).root.remove_child(s)
	s.free()
	_restore(old)
	return true


## 1.1.0: "1.1" đã phát hành → menu ẩn chỉ có công tắc 1.2; đóng nhóm (tắt mọi bản beta) không đụng chương 4.
func test_cai_dat_khong_co_cong_tac_ban_da_phat_hanh(t: Object) -> bool:
	if _co_co_lenh():
		return true
	var old := _with_profile()
	TinhNangBeta.ep_bo()
	TinhNangBeta.ep_du_an("1.1")
	var s := Settings.new()
	(t as SceneTree).root.add_child(s)
	if not s.is_node_ready():
		s.call("_ready")
	var nhom := s.find_child("NhomBeta", true, false) as Control
	t.check(nhom != null and not nhom.visible, "chưa chạm: nhóm beta ẩn dù 1.1 bật")
	t.check(s.find_child("CongTacBeta_1_1", true, false) == null, "không có công tắc 1.1")
	t.check(s.find_child("CongTacBeta_1_2", true, false) != null, "còn công tắc 1.2")
	var ms := 10000
	for i in 7:
		s.beta_tap(ms)
		ms += 300
	t.check(nhom.visible, "7 chạm: mở nhóm")
	(s.find_child("CongTacBeta_1_2", true, false) as Button).pressed.emit()
	t.check(TinhNangBeta.bat("1.2"), "bật thử 1.2")
	ms += 3000
	for i in 7:
		s.beta_tap(ms)
		ms += 300
	t.check(not nhom.visible, "7 chạm nữa: đóng nhóm")
	t.check(TinhNangBeta.bat("1.1") and not TinhNangBeta.bat("1.2"), "đóng nhóm: 1.2 tắt, 1.1 vẫn bật")
	(t as SceneTree).root.remove_child(s)
	s.free()
	_restore(old)
	return true
