extends RefCounted
## Lưu / tải (docs/07 §9.6, docs/04 §8; story 004 tiêu chí 5): hồ sơ `ho_so.json` và lượt `luot_choi.txt` ghi an toàn (.tmp → đổi tên,
## bản cũ thành .bak), bản chính hỏng / rỗng / cụt → đọc .bak, hỏng cả hai → hồ sơ trống không sập và không đè .bak bằng rác,
## `save_version` cũ → hàm chuyển đổi chạy, khứ hồi vỏ sò / Mặt Trống / vũ khí / mở khóa, lưu đầu phòng qua đĩa → tải → chơi tiếp cùng băm,
## cờ `--ho-so` không dính sang lần chạy kiểm thử sau.
## Đã có ở chỗ khác (không lặp): máu về 0 → `cho_hoi_sinh` (test_core_m2::test_chet_tat_app_va_luu_giua_luot,
## test_core_replay hồi sinh); đủ khóa defaults ↔ trong.json (test_giao_dien::test_profile_luu_doc).

const DIR := "user://test_luu_ho_so/"
const CORE := "res://tests/test_core.gd"

## Khóa của ho_so.json theo bảng docs/04 §8 (save_version = 2: thêm `thu_tich_moc`, `cai_dat.giam_chuyen_dong` — story 007).
const KHOA_04_8: PackedStringArray = ["save_version", "vo_so", "ngoc_trai", "mat_trong", "vu_khi", "chuong_thang", "ac_mong_thang",
	"ky_luc_phong", "trum_da_ha", "trum_da_gap", "ky_nang_mo", "thu_tich", "thu_tich_moi", "thanh_tuu", "dem", "trang_phuc_co",
	"trang_phuc_dung", "so_luot", "huong_dan_xong", "tranh_da_xem", "goi_y_da_hien", "doi_the_du_tru", "thu_thach", "ruong_ngay",
	"quang_cao_hom_nay", "quyen_mua", "cai_dat", "thu_tich_moc"]
const KHOA_CAI_DAT: PackedStringArray = ["nhac", "hieu_ung", "rung", "ban_kinh_can", "an_can", "hoa_rong_tu_dong", "hien_so",
	"rung_man", "ngon_ngu", "giam_chuyen_dong"]

## Các kiểu hỏng bản chính: rác, rỗng, JSON cụt giữa chừng (ghi dở), JSON hợp lệ nhưng không phải object.
const HONG := {"rac": "{hỏng", "rong": "", "cut": "{\n\t\"vo_so\": 9", "khong_phai_object": "[1, 2]"}

var _old_base := ""


func _vao() -> void:
	_old_base = SaveIO.base_dir
	SaveIO.base_dir = DIR
	_don()


func _ra() -> void:
	_don()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	SaveIO.base_dir = _old_base


func _don() -> void:
	Profile.reset()
	SaveIO.clear_run()
	for f in DirAccess.get_files_at(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray():
		DirAccess.remove_absolute(DIR.path_join(f))
	Profile.unload()


static func _ghi(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


static func _doc_vo_so(path: String) -> int:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return int((v as Dictionary).get("vo_so", -1)) if v is Dictionary else -1


## Ghi an toàn: không còn .tmp, bản trước thành .bak.
func test_ho_so_ghi_an_toan_xoay_bak(t: Object) -> bool:
	_vao()
	Profile.data()["vo_so"] = 100
	t.check(Profile.save(), "ghi lần 1")
	t.check(not FileAccess.file_exists(Profile.path() + ".bak"), "lần 1 chưa có .bak")
	Profile.data()["vo_so"] = 200
	t.check(Profile.save(), "ghi lần 2")
	t.eq(_doc_vo_so(Profile.path()), 200, "bản chính = lần 2")
	t.eq(_doc_vo_so(Profile.path() + ".bak"), 100, ".bak = lần 1")
	t.check(not FileAccess.file_exists(Profile.path() + ".tmp"), "không sót .tmp")
	_ra()
	return true


## Bản chính hỏng (mọi kiểu) → đọc .bak, ghi nhận khôi phục; lần ghi sau không đè .bak tốt bằng bản hỏng.
func test_ho_so_hong_doc_bak_khong_de_bak(t: Object) -> bool:
	for kieu: String in HONG:
		_vao()
		Profile.data()["vo_so"] = 123
		Profile.save()
		Profile.data()["vo_so"] = 456
		Profile.save()                                  # .bak = 123, chính = 456
		_ghi(Profile.path(), str(HONG[kieu]))           # chính hỏng (tắt máy lúc ghi, thẻ nhớ lỗi...)
		Profile.unload()
		t.eq(int(Profile.data()["vo_so"]), 123, "[%s] bản chính hỏng → đọc .bak" % kieu)
		t.eq(Profile.last_load_source, "bak", "[%s] ghi nhận nguồn là .bak" % kieu)
		t.check(FileAccess.file_exists(Profile.path() + ".hong"), "[%s] giữ bản hỏng ở .hong để xem" % kieu)
		Profile.data()["vo_so"] = 130
		Profile.save()
		t.eq(_doc_vo_so(Profile.path()), 130, "[%s] ghi tiếp được" % kieu)
		t.eq(_doc_vo_so(Profile.path() + ".bak"), 123, "[%s] .bak tốt không bị bản hỏng đè" % kieu)
		_ra()
	return true


## Hỏng cả hai → hồ sơ trống, không sập, rác của .bak giữ lại (.bak.hong) chứ không bị xóa mù; ghi lại bình thường.
func test_ho_so_hong_ca_hai_ho_so_moi(t: Object) -> bool:
	_vao()
	DirAccess.make_dir_recursive_absolute(DIR)
	_ghi(Profile.path(), "{rác chính")
	_ghi(Profile.path() + ".bak", "")
	Profile.unload()
	var d := Profile.data()
	t.eq(int(d["vo_so"]), 0, "hồ sơ trống")
	t.eq(int(d["save_version"]), Profile.SAVE_VERSION, "save_version hiện tại")
	t.eq(Profile.last_load_source, "moi_hong", "ghi nhận: hỏng cả hai → hồ sơ mới")
	t.eq(FileAccess.get_file_as_string(Profile.path() + ".hong"), "{rác chính", "giữ rác bản chính")
	t.check(FileAccess.file_exists(Profile.path() + ".bak.hong"), "giữ rác .bak")
	d["vo_so"] = 7
	t.check(Profile.save(), "ghi hồ sơ mới")
	Profile.unload()
	t.eq(int(Profile.data()["vo_so"]), 7, "đọc lại hồ sơ mới")
	t.eq(Profile.last_load_source, "chinh", "lần sau đọc bản chính")
	_ra()
	return true


## Không có file nào → hồ sơ mới (không phải "hỏng").
func test_ho_so_khong_co_file_la_moi(t: Object) -> bool:
	_vao()
	t.eq(int(Profile.data()["vo_so"]), 0, "hồ sơ trống")
	t.eq(Profile.last_load_source, "moi", "nguồn: mới")
	t.check(not FileAccess.file_exists(Profile.path() + ".hong"), "không tạo .hong")
	_ra()
	return true


## save_version cũ (0 = trước M0b, không có khóa) → hàm chuyển đổi chạy, giữ dữ liệu, bù khóa thiếu; ghi lại mang version mới.
func test_save_version_cu_chuyen_doi(t: Object) -> bool:
	_vao()
	DirAccess.make_dir_recursive_absolute(DIR)
	_ghi(Profile.path(), JSON.stringify({"vo_so": 50, "mat_trong": {"mt_mau": 2}, "vu_khi": {}}))
	Profile.unload()
	var d := Profile.data()
	t.eq(Profile.last_migration, [0, 1], "chạy bước chuyển đổi 0 → 1 → 2")
	t.eq(int(d["save_version"]), Profile.SAVE_VERSION, "save_version lên %d" % Profile.SAVE_VERSION)
	t.eq(int(d["vo_so"]), 50, "giữ vỏ sò")
	t.eq(int((d["mat_trong"] as Dictionary).get("mt_mau", 0)), 2, "giữ Mặt Trống")
	t.eq(int((d["vu_khi"] as Dictionary).get("lao_dong", 0)), 1, "v0 thiếu Lao Đồng → bù (vũ khí khởi đầu luôn có)")
	t.check(d.has("cai_dat") and d.has("thanh_tuu"), "bù khóa thiếu")
	Profile.save()
	t.eq(int((JSON.parse_string(FileAccess.get_file_as_string(Profile.path())) as Dictionary)["save_version"]), Profile.SAVE_VERSION,
		"ghi lại mang version mới")
	Profile.unload()
	Profile.data()
	t.eq(Profile.last_migration, [], "đã chuyển đổi → lần sau không chạy nữa")
	# Bản mới hơn game (người chơi hạ cấp app): đọc được, không chuyển ngược, không sập.
	_ghi(Profile.path(), JSON.stringify({"save_version": Profile.SAVE_VERSION + 5, "vo_so": 9}))
	Profile.unload()
	t.eq(int(Profile.data()["vo_so"]), 9, "bản mới hơn vẫn đọc")
	t.eq(Profile.last_migration, [], "không chạy chuyển đổi")
	_ra()
	return true


## Khứ hồi: vỏ sò, ngọc, ô Mặt Trống, vũ khí + cấp, chương thắng, kỹ năng mở, trùm, số lượt → tắt app (unload) → mở lại giống hệt;
## Unlocks đọc ra cùng kết quả.
func test_ho_so_khu_hoi_meta(t: Object) -> bool:
	_vao()
	var d := Profile.data()
	d["vo_so"] = 1234
	d["ngoc_trai"] = 15
	d["mat_trong"] = {"mt_mau": 3, "mt_cong": 1, "mt_khoi_dau": 2}
	d["vu_khi"] = {"lao_dong": 3, "no_dong": 1}
	d["chuong_thang"] = [1]
	d["ky_nang_mo"] = ["kim_xuyen_giap"]
	d["trum_da_ha"] = ["ngu_tinh"]
	d["so_luot"] = 4
	d["dem"]["quai_ha"] = 321
	var truoc_tinh_nang := Unlocks.features(d)
	var truoc_chuong := [Unlocks.chapter_state(d, 1), Unlocks.chapter_state(d, 2), Unlocks.chapter_state(d, 3)]
	var truoc_run := Profile.run_profile()
	t.check(Profile.save(), "ghi")
	Profile.unload()
	var s := Profile.data()
	t.eq(int(s["vo_so"]), 1234, "vỏ sò")
	t.eq(int(s["ngoc_trai"]), 15, "ngọc trai")
	for k: String in ["mt_mau", "mt_cong", "mt_khoi_dau"]:
		t.eq(int((s["mat_trong"] as Dictionary).get(k, -1)), int(d["mat_trong"][k]), "ô Mặt Trống %s" % k)
	t.eq((s["mat_trong"] as Dictionary).size(), 3, "đúng 3 ô Mặt Trống")
	t.eq(int((s["vu_khi"] as Dictionary).get("lao_dong", -1)), 3, "Lao Đồng cấp 3")
	t.eq(int((s["vu_khi"] as Dictionary).get("no_dong", -1)), 1, "Nỏ Đồng đã mở")
	t.eq(int((s["chuong_thang"] as Array)[0]), 1, "chương 1 đã thắng")
	t.eq(s["ky_nang_mo"], ["kim_xuyen_giap"], "kỹ năng mở")
	t.eq(s["trum_da_ha"], ["ngu_tinh"], "trùm đã hạ")
	t.eq(int(s["so_luot"]), 4, "số lượt")
	t.eq(int(s["dem"]["quai_ha"]), 321, "đếm quái hạ")
	t.eq(Unlocks.features(s), truoc_tinh_nang, "tính năng Làng như trước")
	t.eq([Unlocks.chapter_state(s, 1), Unlocks.chapter_state(s, 2), Unlocks.chapter_state(s, 3)], truoc_chuong, "trạng thái chương như trước")
	var sau_run := Profile.run_profile()
	t.eq(var_to_str(_so_nguyen(sau_run)), var_to_str(_so_nguyen(truoc_run)), "phần hồ sơ vào tiêu đề lượt như trước")
	_ra()
	return true


## JSON đọc số thành float: đổi về int để so tiêu đề lượt.
static func _so_nguyen(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)):
		return int(v)
	if v is Dictionary:
		var o := {}
		for k: Variant in v:
			o[k] = _so_nguyen(v[k])
		return o
	if v is Array:
		return (v as Array).map(_so_nguyen)
	return v


## tests/ho_so/trong.json có đủ mọi khóa của bảng 04 §8 (và cai_dat đủ khóa con).
func test_trong_json_du_khoa_04_8(t: Object) -> bool:
	var mau: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/ho_so/trong.json"))
	t.check(mau is Dictionary, "đọc được trong.json")
	if not (mau is Dictionary):
		return true
	for k in KHOA_04_8:
		t.check((mau as Dictionary).has(k), "trong.json thiếu khóa 04 §8 '%s'" % k)
		t.check(Profile.defaults().has(k), "Profile.defaults() thiếu khóa 04 §8 '%s'" % k)
	for k in KHOA_CAI_DAT:
		t.check(((mau as Dictionary).get("cai_dat", {}) as Dictionary).has(k), "trong.json › cai_dat thiếu '%s'" % k)
	t.eq(int(mau["save_version"]), Profile.SAVE_VERSION, "trong.json save_version = hiện tại")
	return true


## Lượt: bản chính hỏng → đọc .bak, lần lưu sau không đè .bak tốt bằng bản hỏng.
func test_luot_hong_khong_de_bak(t: Object) -> bool:
	_vao()
	t.check(SaveIO.save_run({"phong": 2, "seed": 33}), "ghi phòng 2")
	t.check(SaveIO.save_run({"phong": 3, "seed": 33}), "ghi phòng 3 (phòng 2 thành .bak)")
	_ghi(SaveIO.run_path(), "")                       # bản chính rỗng
	t.eq(int(SaveIO.load_run().get("phong", -1)), 2, "bản chính rỗng → đọc .bak")
	t.eq(SaveIO.last_load_source, "bak", "ghi nhận nguồn .bak")
	_ghi(SaveIO.run_path(), "hỏng {{{")               # hỏng lại, rồi lưu mà không đọc trước
	t.check(SaveIO.save_run({"phong": 4, "seed": 33}), "ghi phòng 4")
	t.eq(int(SaveIO.load_run().get("phong", -1)), 4, "đọc phòng 4")
	var bak: Variant = str_to_var(FileAccess.get_file_as_string(SaveIO.run_path() + ".bak"))
	t.eq(int((bak as Dictionary).get("phong", -1)) if bak is Dictionary else -1, 2, ".bak vẫn là phòng 2 tốt, không phải rác")
	_ghi(SaveIO.run_path(), "")
	_ghi(SaveIO.run_path() + ".bak", "x")
	t.check(SaveIO.load_run().is_empty(), "hỏng cả hai → không có lượt (vào Làng / lượt mới), không sập")
	t.check(not SaveIO.has_run(), "has_run = false")
	_ra()
	return true


## Lưu đầu phòng QUA ĐĨA (SaveIO.save_run → load_run, var_to_str) → tải → chơi tiếp cùng input + decisions → cùng băm như chơi liền.
func test_luot_luu_dia_tai_choi_tiep_cung_bam(t: Object) -> bool:
	_vao()
	var T: GDScript = load(CORE)
	var h: Dictionary = T.call("header", 41, {"go_loi": {"bat_tu": true}})
	var a := World.new()
	a.start(h)
	var pilot := DemoPilot.new()
	for i in 60 * 120:
		if a.room_serial >= 2:
			break
		DemoPilot.drive(a, pilot, 1)
	t.check(a.room_serial >= 2, "tới phòng thứ 2")
	t.check(SaveIO.save_run(a.room_snapshot), "lưu đầu phòng ra đĩa")
	var p1 := DemoPilot.new()
	p1.use_reroll = false
	DemoPilot.drive(a, p1, 60 * 30)
	SaveIO.base_dir = DIR                               # "mở lại app"
	var snap := SaveIO.load_run()
	t.check(not snap.is_empty(), "đọc lại bản lưu")
	var b := World.new()
	b.restore(snap)
	var p2 := DemoPilot.new()
	p2.use_reroll = false
	DemoPilot.drive(b, p2, 60 * 30)
	t.eq(b.step_index, a.step_index, "cùng bước")
	t.eq(b.state_hash(), a.state_hash(), "lưu đĩa → tải → chơi tiếp = cùng băm")
	_ra()
	return true


## --ho-so không dính: lần chạy có --ho-so dùng thư mục riêng (xóa sạch mỗi lần), lần chạy kiểm thử sau không đọc phải hồ sơ mẫu.
func test_co_ho_so_khong_dinh(t: Object) -> bool:
	var main: GDScript = load("res://src/main.gd") as GDScript
	var kt: String = main.get("TEST_SAVE_DIR")
	t.eq(main.call("save_dir_for", {}), "user://", "không cờ kiểm thử → hồ sơ thật")
	t.eq(main.call("save_dir_for", {"seed": "5"}), kt, "cờ kiểm thử → thư mục kiểm thử chung")
	t.eq(main.call("save_dir_for", {"seed": "5", "menu": ""}), kt, "kèm --menu vẫn thư mục kiểm thử")
	var mau: String = main.call("save_dir_for", {"ho-so": "res://tests/ho_so/day_du.json", "seed": "5"})
	t.check(mau != kt and mau != "user://", "--ho-so → thư mục riêng (%s), không đè %s" % [mau, kt])
	# Mô phỏng hai lần chạy: lần 1 --ho-so nạp day_du.json (+ lưu trong lần chạy như mo_lai cần), lần 2 chỉ --seed.
	var old := SaveIO.base_dir
	SaveIO.base_dir = DIR
	Profile.reset()                                    # hồ sơ kiểm thử chung trống
	Profile.data()["vo_so"] = 1
	Profile.save()
	main.call("prepare_save_dir", {"ho-so": "res://tests/ho_so/day_du.json"}, DIR + "mau/")
	t.check(Profile.load_sample("res://tests/ho_so/day_du.json"), "lần 1: nạp mẫu")
	var mau_vo_so := int(Profile.data()["vo_so"])
	Profile.unload()
	t.eq(int(Profile.data()["vo_so"]), mau_vo_so, "lần 1: mo_lai (unload) đọc lại mẫu trong thư mục riêng")
	main.call("prepare_save_dir", {"seed": "5"}, DIR)
	t.eq(int(Profile.data()["vo_so"]), 1, "lần 2: hồ sơ kiểm thử chung không bị mẫu đè")
	main.call("prepare_save_dir", {"ho-so": "res://tests/ho_so/trong.json"}, DIR + "mau/")
	t.check(not FileAccess.file_exists(Profile.path()), "lần --ho-so mới: thư mục riêng được xóa sạch")
	Profile.reset()
	SaveIO.base_dir = DIR
	Profile.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "mau"))
	SaveIO.base_dir = DIR
	_ra()
	SaveIO.base_dir = old
	return true


## Chơi thử story 005 (người A, lỗi 3): lần chạy có `--tu-dong` (hoặc `--anh`) → Về Làng → Làng › Bỏ lượt hai lần mà thẻ "Tiếp tục ·
## Chương 5 · Phòng 4" vẫn còn, "Lên đường" bị khóa. Gốc: main.gd::_start_run tắt `save_enabled` theo cờ của LẦN CHẠY cả khi đang nạp
## lại lượt dở của hồ sơ → RunController bỏ lượt nhưng không SaveIO.clear_run(). Như main.gd::_abandon_saved_run: lượt dở chương 5 trên
## đĩa → resume với save_enabled = main.run_saves(cờ, true) → QUIT abandon → bản lưu phải hết.
func test_bo_luot_o_lang_khi_chay_co_bot_xoa_luot_do(t: Object) -> bool:
	_vao()
	var main: GDScript = load("res://src/main.gd") as GDScript
	var T: GDScript = load(CORE)
	var a := World.new()
	a.start(T.call("header", 7, {"chuong": 5, "go_loi": {"bat_tu": true, "phong_dau": 4}}))
	t.check(SaveIO.save_run(a.room_snapshot), "có lượt dở chương 5 trên đĩa")
	for flags: Dictionary in [{"tu-dong": "gioi", "phong": "19"}, {"anh": "x.png"}, {}]:
		if not SaveIO.has_run():
			SaveIO.save_run(a.room_snapshot)
		var rc := RunController.new()
		rc.record_to_disk = false
		rc.save_enabled = bool(main.call("run_saves", flags, true))
		rc.resume(SaveIO.load_run())
		rc.submit_decision(RunDecision.QUIT, "abandon")
		for i in 10:
			rc.advance(1.0 / 60.0)
		t.check(rc.world.is_over(), "%s: lượt đã bỏ" % flags)
		t.check(not SaveIO.has_run(), "%s: Bỏ lượt ở Làng xóa lượt dở (thẻ Tiếp tục hết)" % flags)
		rc.free()
	t.check(not bool(main.call("run_saves", {"tu-dong": ""}, false)), "lượt mới của bot vẫn không lưu")
	t.check(not bool(main.call("run_saves", {"anh": "x.png"}, false)), "lượt mới để chụp ảnh vẫn không lưu")
	_ra()
	return true
