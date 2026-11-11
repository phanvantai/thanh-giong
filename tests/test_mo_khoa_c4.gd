extends RefCounted
## Bản mở rộng 1.1 "Bọc trăm trứng" — phần tích hợp / meta (docs/10 §4 #3, #10, #12; §10 tiêu chí 2, 6). Quy ước tests/run_tests.gd.
## - Mở chương 4: CHAPTER_COUNT = 4; chương 4 mở khi thắng chương 3 Thường, Ác Mộng chương 4 khi thắng chương 4; chưa có hàng 4 trong
##   chuong.json → "sap_co" (dữ liệu chương tiêm qua Unlocks._built_cache, không đọc tệp của Agent A).
## - Thử thách ngày GIỮ `1 + seed % 3`: các ngày cố định ra cùng chương / seed / luật như bản 1.0 (số kỳ vọng tính tay theo luật 1.0).
## - Chọn chương: 4 thẻ, thẻ IV dùng lại hình thẻ III nhuộm (không thêm hình), khóa / "Sắp có" / mở đúng trạng thái.
## - Truyện chương 4: chuỗi truoc_chuong_4 = t9 → t10, thang_chuong_4 = t11 → t12 → ket_2; lời kết 1.0 `ket` không đổi.
## - Thành tựu tt26 / tt27 theo hồ sơ.
## - Từ cấm 1.1 (§4 #12) trên mọi chữ người chơi thấy: 山蠻, "man di", "mọi rợ", "người man" — không cấm "man" / "mọi" đứng một mình.

const DIR := "user://test_mo_khoa_c4/"
## Từ cấm 1.1 (docs/10 §4 #12). So khớp cả từ: ký tự liền trước / sau không được là chữ cái (để "người mang", "mọi rợn"... không trúng).
const TU_CAM_11: PackedStringArray = ["山蠻", "man di", "mọi rợ", "người man"]
## Ngày cố định → chương theo luật 1.0 (1 + YYYYMMDD % 3), hồ sơ đã mở cả 3 chương. 20261104, 20261105, 20261231 là các ngày mà
## `1 + seed % 4` cho chương khác — test này hỏng nếu Thử thách ngày lỡ dùng CHAPTER_COUNT = 4.
const NGAY_CHUONG_10: Dictionary = {"20261029": 2, "20261030": 3, "20261104": 2, "20261105": 3, "20261231": 3, "20270102": 3}


func _profile(extra: Dictionary = {}) -> Dictionary:
	var d := Profile.defaults()
	d["so_luot"] = 9
	d.merge(extra, true)
	return d


func _with_built(chapters: Array) -> Array:
	var old: Array = Unlocks.built_chapters().duplicate()
	Unlocks._built_cache = chapters.duplicate()
	return old


func _restore_built(old: Array) -> void:
	Unlocks._built_cache = old.duplicate()


func _with_profile(d: Dictionary) -> String:
	var old := SaveIO.base_dir
	SaveIO.base_dir = DIR
	Profile.reset()
	Profile.data().merge(d, true)
	return old


func _restore(old: String) -> void:
	Profile.reset()
	Profile.unload()
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR.path_join(f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	SaveIO.base_dir = old
	UiKit.clear_cache()


# --- Mở chương 4 -------------------------------------------------------------------------------------------

func test_chuong_4_mo_khi_thang_chuong_3_thuong(t: Object) -> bool:
	var old := _with_built([1, 2, 3, 4])
	t.eq(Unlocks.CHAPTER_COUNT, 5, "CHAPTER_COUNT = 5 (bản 1.2 thêm chương 5, docs/11)")
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2]}), 4), "khoa", "chưa thắng chương 3: khóa")
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2], "ac_mong_thang": [3]}), 4), "khoa", "thắng chương 3 Ác Mộng thôi: vẫn khóa")
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2, 3]}), 4), "mo", "thắng chương 3 Thường: mở")
	t.check(not Unlocks.nightmare_available(_profile({"chuong_thang": [1, 2, 3]}), 4), "Ác Mộng chương 4 chưa mở")
	t.check(Unlocks.nightmare_available(_profile({"chuong_thang": [1, 2, 3, 4]}), 4), "thắng chương 4: mở Ác Mộng chương 4")
	_restore_built(old)
	return true


func test_chuong_4_chua_co_du_lieu_la_sap_co(t: Object) -> bool:
	var old := _with_built([1, 2, 3])
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2, 3]}), 4), "sap_co", "chuong.json chưa có hàng 4: Sắp có")
	t.eq(ChuoiLuot.pick_mode(_profile({"chuong_thang": [1, 2, 3]})), {"chuong": 1, "do_kho": "ac_mong"},
		"bot không vào chương chưa có dữ liệu")
	Unlocks._built_cache = [1, 2, 3, 4]
	t.eq(ChuoiLuot.pick_mode(_profile({"chuong_thang": [1, 2, 3]})), {"chuong": 4, "do_kho": "thuong"}, "có hàng 4: bot vào chương 4")
	_restore_built(old)
	return true


# --- Thử thách ngày giữ 1 + seed % 3 ---------------------------------------------------------------------------

func test_thu_thach_ngay_giu_chuong_va_seed_nhu_1_0(t: Object) -> bool:
	var old := _with_built([1, 2, 3, 4])
	var all_won := _profile({"chuong_thang": [1, 2, 3, 4], "ac_mong_thang": [1, 2, 3, 4]})
	t.eq(ThuThach.DAILY_CHAPTERS, 3, "Thử thách ngày rút trong 3 chương")
	for ngay: String in NGAY_CHUONG_10:
		t.eq(ThuThach.chapter_for(all_won, ngay), int(NGAY_CHUONG_10[ngay]), "%s: chương như 1.0" % ngay)
		var h := ThuThach.header_patch(all_won, ngay)
		t.eq(int(h["seed"]), int(ngay), "%s: seed = YYYYMMDD" % ngay)
		t.eq(int(h["chuong"]), int(NGAY_CHUONG_10[ngay]), "%s: tiêu đề lượt cùng chương" % ngay)
	# Không ngày nào ra chương 4 (quét một năm).
	var ngay4 := 0
	for m in range(1, 13):
		for dd in range(1, 29):
			if ThuThach.chapter_for(all_won, "2027%02d%02d" % [m, dd]) == 4:
				ngay4 += 1
	t.eq(ngay4, 0, "Thử thách ngày không bao giờ chọn chương 4")
	# Dự phòng khi chương của ngày chưa mở: chương cao nhất đã mở trong 1–3 (như 1.0).
	t.eq(ThuThach.chapter_for(_profile({"chuong_thang": [1]}), "20261030"), 2, "chương 3 chưa mở → chương 2")
	_restore_built(old)
	return true


# --- Chọn chương: 4 thẻ ------------------------------------------------------------------------------------------

func test_chon_chuong_bon_the_the_iv_dung_lai_hinh(t: Object) -> bool:
	var old_b := _with_built([1, 2, 3, 4])
	var old := _with_profile({"so_luot": 9, "chuong_thang": [1, 2, 3]})
	var cs := ChapterSelect.new()
	(t as SceneTree).root.add_child(cs)
	if not cs.is_node_ready():
		cs.call("_ready")
	t.check(cs.find_child("The_4", true, false) != null, "có thẻ chương 4")
	t.check(cs.find_child("The_5", true, false) == null, "không có thẻ chương 5")
	var art := cs.find_child("The_4", true, false).find_child("HinhThe", false, false) as TextureRect
	t.check(art != null and art.self_modulate == Color.WHITE, "thẻ IV: hình riêng (1.1.0), không nhuộm")
	var at := art.texture as AtlasTexture if art != null else null
	t.check(at != null and at.atlas != null and at.atlas.resource_path == ChapterSelect.THE_THEM and at.region.position == Vector2.ZERO,
		"thẻ IV: ô đầu của chon_chuong_them.png")
	var khoa := ChapterSelect.card_cell(3, true) as AtlasTexture
	t.check(khoa != null and khoa.atlas.resource_path == ChapterSelect.THE_THEM and is_equal_approx(khoa.region.position.y, 960.0),
		"thẻ IV khóa: hàng dưới của chon_chuong_them.png")
	cs.set_index(3)
	t.eq(cs.choice_text(), "the=4:mo,do_kho=thuong,vu_khi=lao_dong", "thẻ 4 ở giữa, mở")
	t.check(not (cs.find_child("CongTac", true, false) as Control).visible, "chưa thắng chương 4: không công tắc Ác Mộng")
	t.check(not (cs.find_child("NutVao", true, false) as Button).disabled, "VÀO bật")
	t.eq(ChapterSelect.chapter_name(4), UiKit.tr_or("ui.hud.chuong_4", "?"), "tên chương 4 từ ui.hud.chuong_4")
	(t as SceneTree).root.remove_child(cs)
	cs.free()
	Unlocks._built_cache = [1, 2, 3]
	cs = ChapterSelect.new()
	(t as SceneTree).root.add_child(cs)
	if not cs.is_node_ready():
		cs.call("_ready")
	cs.set_index(3)
	# Từ công tắc beta (docs/10 §11): thẻ = chương CÓ nội dung — chương chưa có dữ liệu (hoặc beta tắt) không có thẻ, không còn thẻ "Sắp có".
	t.eq(cs.choice_text(), "the=3:mo,do_kho=thuong,vu_khi=lao_dong", "chưa có dữ liệu chương 4: không có thẻ IV, dừng ở thẻ III")
	t.check(cs.find_child("The_4", true, false) == null, "không có nút thẻ 4")
	(t as SceneTree).root.remove_child(cs)
	cs.free()
	_restore(old)
	_restore_built(old_b)
	return true


# --- Truyện chương 4 -----------------------------------------------------------------------------------------------

func test_chuoi_truyen_chuong_4(t: Object) -> bool:
	TranhTruyen.clear_cache()
	var p := _profile()
	t.eq(TranhTruyen.chain(p, "truoc_chuong_4"), PackedStringArray(["t9_chia_con", "t10_phong_chau"]), "trước chương 4: t9 → t10")
	t.eq(TranhTruyen.chain(p, "thang_chuong_4"), PackedStringArray(["t11_ben_yen", "t12_xam_minh", "ket_2"]),
		"thắng chương 4: t11 → t12 → ket_2")
	t.eq(TranhTruyen.chain(p, "thang_chuong_3"), PackedStringArray(["t6_chieng_trong", "t7_day_dan", "t8_au_co", "ket"]),
		"lời kết 1.0 giữ nguyên")
	t.check(TranhTruyen.is_ending("ket_2") and TranhTruyen.is_ending("ket") and not TranhTruyen.is_ending("t12_xam_minh"),
		"ket / ket_2 là thẻ lời kết")
	var e := TranhTruyen.entry("ket_2")
	t.eq(str(e.get("id", "")), "ket_2", "entry ket_2")
	t.eq(str(e.get("nhan", "")), "sang_tao", "ket_2: sang_tao")
	t.eq(str(e.get("khoa_cam_on", "")), "ui.ket.cam_on_2", "ket_2: dòng cảm ơn riêng")
	for id: String in ["t9_chia_con", "t10_phong_chau", "t12_xam_minh"]:
		t.eq(str(TranhTruyen.entry(id).get("nhan", "")), "tuong_truyen", "%s: tuong_truyen" % id)
	t.eq(str(TranhTruyen.entry("t11_ben_yen").get("nhan", "")), "sang_tao", "t11: sang_tao")
	# Xem t9 → mở trang chia con + trang Âu Cơ; xem t10 → Văn Lang; xem t12 → xăm mình.
	for id: String in ["t9_chia_con", "t10_phong_chau", "t11_ben_yen", "t12_xam_minh", "ket_2"]:
		TranhTruyen.mark_seen(p, id)
	for pg: String in ["van_hoa_chia_con", "van_hoa_au_co", "van_hoa_van_lang", "van_hoa_xam_minh"]:
		t.check(ThuTich.is_unlocked(p, pg), "xem tranh chương 4 mở trang %s" % pg)
	t.eq(TranhTruyen.chain(p, "thang_chuong_4").size(), 0, "đã xem: không hiện lại")
	t.check(TranhTruyen.seen_ids(p).has("ket_2"), "Thư Tịch › Tranh truyện có ket_2 khi đã xem")
	return true


func test_viewer_ket_2_la_the_loi_ket(t: Object) -> bool:
	var v := StoryViewer.new()
	v.ids = PackedStringArray(["t12_xam_minh", "ket_2"])
	(t as SceneTree).root.add_child(v)
	if not v.is_node_ready():
		v.call("_ready")
	t.eq(v.screen_name(), "tranh", "t12: thẻ tranh")
	v.advance(true)
	t.eq(v.current_id(), "ket_2", "sang ket_2")
	t.eq(v.screen_name(), "ket", "ket_2: thẻ lời kết")
	t.check(v.find_child("LoiKet", true, false) != null and v.find_child("NutVeLang", true, false) != null, "thẻ kết có nút cuối")
	t.check(not v.skip_button().visible, "thẻ kết không có Bỏ qua")
	(t as SceneTree).root.remove_child(v)
	v.free()
	return true


# --- Thành tựu chương 4 -------------------------------------------------------------------------------------------

func test_thanh_tuu_chuong_4(t: Object) -> bool:
	var p := _profile({"chuong_thang": [1, 2, 3]})
	t.check(not ThanhTuu.met_by_profile(p, "tt26"), "chưa thắng chương 4: tt26 chưa xong")
	p["chuong_thang"] = [1, 2, 3, 4]
	t.check(ThanhTuu.met_by_profile(p, "tt26"), "thắng chương 4: tt26")
	t.check(not ThanhTuu.met_by_profile(p, "tt27"), "tt27 cần Ác Mộng")
	p["ac_mong_thang"] = [4]
	t.check(ThanhTuu.met_by_profile(p, "tt27"), "thắng chương 4 Ác Mộng: tt27")
	return true


# --- Từ cấm 1.1 ----------------------------------------------------------------------------------------------------

static func _la_chu(c: String) -> bool:
	return c != "" and c.to_lower() != c.to_upper()


## true nếu `s` chứa `tu` như một từ (ký tự liền trước / sau không phải chữ cái; chữ Hán khớp chuỗi con).
static func co_tu_cam(s: String, tu: String) -> bool:
	var low := s.to_lower()
	var i := low.find(tu)
	while i >= 0:
		var truoc := low.substr(i - 1, 1) if i > 0 else ""
		var sau := low.substr(i + tu.length(), 1)
		if not _la_chu(tu.substr(0, 1)) or (not _la_chu(truoc) and not _la_chu(sau)):
			return true
		i = low.find(tu, i + 1)
	return false


func test_tu_cam_1_1_khop_ca_tu(t: Object) -> bool:
	t.check(co_tu_cam("bọn man di", "man di"), "'man di' trúng")
	t.check(co_tu_cam("Mọi rợ quá", "mọi rợ"), "'Mọi rợ' trúng (không phân hoa thường)")
	t.check(co_tu_cam("王曰山蠻之種", "山蠻"), "山蠻 trúng")
	t.check(not co_tu_cam("người mang lưới", "người man"), "'người mang' không trúng")
	t.check(not co_tu_cam("mọi nơi, mọi người", "mọi rợ"), "'mọi' đứng một mình không cấm")
	t.check(not co_tu_cam("Fisherman, a man", "man di"), "'man' tiếng Anh không cấm")
	return true


func _chu_trong(v: Variant, out: PackedStringArray) -> void:
	if v is String:
		out.append(v)
	elif v is Dictionary:
		for k: Variant in v:
			if not str(k).begins_with("_"):
				_chu_trong((v as Dictionary)[k], out)
	elif v is Array:
		for x: Variant in v:
			_chu_trong(x, out)


func test_khong_tu_cam_1_1_trong_chu_nguoi_choi_thay(t: Object) -> bool:
	var chu := PackedStringArray()
	for path: String in ["res://assets/data/truyen.json", "res://assets/data/thu_tich.json"]:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		t.check(d is Dictionary, "đọc được %s" % path)
		if d is Dictionary:
			var dd: Dictionary = d
			_chu_trong(dd.get("tranh", []), chu)
			_chu_trong(dd.get("trang", []), chu)
			_chu_trong(dd.get("mo_dau", {}), chu)
			for k: String in ["ket", "ket_2", "ket_3"]:
				_chu_trong(dd.get(k, {}), chu)
	for line in FileAccess.get_file_as_string("res://localization/chuoi.csv").split("\n"):
		chu.append(line)
	t.check(chu.size() > 700, "đọc được chữ (%d chuỗi)" % chu.size())
	var trung := PackedStringArray()
	for s in chu:
		for tu in TU_CAM_11:
			if co_tu_cam(s, tu):
				trung.append("%s ← %s" % [tu, s.left(60)])
	t.eq(trung, PackedStringArray(), "không có từ cấm 1.1 (docs/10 §4 #12)")
	return true


# --- Đợt 2: tt28 Hình Rồng, Áo Lông Tiên không tính Hóa Rồng, chữ HUD chương 4 -----------------------------------

func test_tt28_dem_hinh_rong_trong_luot(t: Object) -> bool:
	var td := TheoDoiLuot.new()
	td.feed([{"type": Events.DRAGON_STARTED, "kieu": LongKhi.KIEU_TIEN}, {"type": Events.DRAGON_STARTED},
		{"type": Events.HINH_RONG_TAKEN, "kind": "giao_long"}, {"type": Events.HINH_RONG_TAKEN, "kind": "giao_long"}])
	var tk := td.tong_ket(null, "thua")
	t.eq(int(tk["dem"]["hinh_rong"]), 2, "đếm 2 lần Hình Rồng")
	t.eq(int(tk["dem"]["hoa_rong"]), 1, "Áo Lông Tiên không vào hoa_rong (tt13)")
	t.eq(int(tk["dem"]["ao_long_tien"]), 1, "Áo Lông Tiên đếm riêng")
	var p := _profile()
	t.check(not ThanhTuu.record_run(p, tk).has("tt28"), "2 lần: chưa xong tt28")
	td.feed([{"type": Events.HINH_RONG_TAKEN, "kind": "giao_long"}])
	t.check(ThanhTuu.record_run(p, td.tong_ket(null, "thua")).has("tt28"), "3 lần trong một lượt: xong tt28")
	return true


func test_hud_chuong_4_dong_phu_rieng(t: Object) -> bool:
	t.eq(Hud.subtitle_key(4, true), "ui.hoa_rong.phu_trum_c4", "chương 4 có dòng phụ trùm riêng")
	t.eq(Hud.subtitle_key(4, false), "ui.hoa_rong.phu_c4", "chương 4 có dòng phụ riêng")
	t.eq(Hud.subtitle_key(1, true), "ui.hoa_rong.phu_trum", "chương 1 giữ khóa gốc")
	return true
