extends RefCounted
## Trạng thái: 04/11/2026 Agent C — XONG phần C trừ hình quái/trùm c5 (A) và id/khóa của B. Chương 5 chưa có hàng trong chuong.json của
##   worktree C → test dùng dữ liệu tiêm (Unlocks._built_cache, TinhNangBeta.ep_mot). Sau hợp nhất với A: bỏ nhánh "Events chưa có
##   TRE_NGA_TAKEN" (test_tre_nga_cung_ten_su_kien_voi_events); với B: kiểm tên NGỰA SẮT theo khóa thanh_giong.ngua_sat.ten.
## Bản mở rộng 1.2 "Ngựa sắt" — phần tích hợp / meta (docs/11 §2 #1, #5, #10, #12–#16, §4). Quy ước tests/run_tests.gd.
## - Mở chương 5: mở khi thắng chương CÓ NỘI DUNG liền trước (4 nếu 1.1 bật, 3 nếu tắt) HOẶC khi đã thắng chương 5; Ác Mộng chương 5 khi
##   thắng chương 5; Thử thách ngày giữ `1 + seed % 3` (không ngày nào ra chương 5).
## - Chọn chương: thẻ V mượn hình thẻ I nhuộm ấm (CARD_REUSE[5]), số "V" kể cả khi 1.1 tắt.
## - HUD: subtitle_key tổng quát (chương 5 có câu riêng); Gióng: tên tuyệt chiêu NGỰA SẮT; Kết quả khi Gióng thua: "Trận chưa thành".
## - Truyện: truoc_chuong_5 = t13 → t14, thang_chuong_5 = t15 → t16 → ket_3; tắt 1.2 thì không có tranh / thẻ kết của 1.2.
## - Thư Tịch +12 trang, thành tựu tt29–tt31 (tt31 đếm sự kiện nhổ Tre Ngà).
## - Từ cấm 1.2 (§2 #15): danh sách quét toàn bộ chữ + danh sách chỉ quét chữ của chương 5 (mục `beta: "1.2"`, khóa dịch 1.2).
## - Bot: --nhan-vat ép nhân vật trong tiêu đề lượt; chuỗi lượt đi chương 5 sau chương 4.

const DIR := "user://test_mo_khoa_c5/"
## §2 #15 — quét TOÀN BỘ chữ người chơi thấy, khớp cả từ.
const TU_CAM_12_TOAN_BO: PackedStringArray = ["người tàu", "giặc tàu", "bọn tàu", "quân tàu", "ba tàu", "khựa", "chệt", "chink",
	"gióng chết", "gióng tử trận", "gióng ngã xuống", "gióng dies", "gióng died", "北賊", "北兵"]
## §2 #15 — CHỈ quét chữ của chương 5 ("Trung Hoa" / "Chinese" đang có chính đáng ở trang ốc tiền và trang mở đầu).
const TU_CAM_12_CHUONG_5: PackedStringArray = ["tàu", "trung quốc", "trung hoa", "china", "chinese", "shang", "yin", "phương bắc",
	"north", "northern", "tàn sát", "chết như rạ"]
## Khóa dịch thuộc 1.2 (khối cuối chuoi.csv của C + tiền tố của A / B).
const KHOA_12_TIEN_TO: PackedStringArray = ["thanh_giong.", "ch5.", "thanh_tuu.tt29.", "thanh_tuu.tt30.", "thanh_tuu.tt31.",
	"ui.hud.chuong_5", "ui.ket.cam_on_3", "ui.ket_qua.thua_giong", "ui.ket_qua.bi_can", "ui.goi_y.ngua_sat", "ui.hoa_rong.phu_trum_c5",
	"ui.hoa_rong.phu_c5", "ui.goi_y.trum_yeu_khoi_binh", "ui.goi_y.trum_chau_chau_chua"]
const NGAY: PackedStringArray = ["20261029", "20261030", "20261104", "20261105", "20261231", "20270102"]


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


# --- Mở chương 5 -------------------------------------------------------------------------------------------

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


func test_chuong_5_mo_sau_chuong_4_hoac_khi_da_thang(t: Object) -> bool:
	var old := _with_built([1, 2, 3, 4, 5])
	t.eq(Unlocks.CHAPTER_COUNT, 5, "CHAPTER_COUNT = 5")
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2, 3]}), 5), "khoa", "1.1 bật, chưa thắng chương 4: khóa")
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2, 3], "ac_mong_thang": [4]}), 5), "khoa", "thắng 4 Ác Mộng thôi: khóa")
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2, 3, 4]}), 5), "mo", "thắng chương 4 Thường: mở")
	t.check(not Unlocks.nightmare_available(_profile({"chuong_thang": [1, 2, 3, 4]}), 5), "Ác Mộng chương 5 chưa mở")
	t.check(Unlocks.nightmare_available(_profile({"chuong_thang": [1, 2, 3, 4, 5]}), 5), "thắng chương 5: mở Ác Mộng chương 5")
	# Tắt 1.1: chương có nội dung liền trước chương 5 là chương 3.
	Unlocks._built_cache = [1, 2, 3, 5]
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2]}), 5), "khoa", "1.1 tắt, chưa thắng 3: khóa")
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2, 3]}), 5), "mo", "1.1 tắt, thắng 3: mở")
	# Đã thắng chương 5 thì vẫn mở, dù chương liền trước (theo công tắc hiện tại) chưa thắng (docs/11 §2 #10).
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2, 5]}), 5), "mo", "đã thắng chương 5: vẫn mở")
	Unlocks._built_cache = [1, 2, 3, 4, 5]
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2, 3, 5]}), 5), "mo", "1.1 bật lại, chưa thắng 4 nhưng đã thắng 5: mở")
	# Luật cũ không đổi: chương khác vẫn theo chương trước.
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2]}), 4), "khoa", "chương 4 vẫn cần thắng chương 3")
	_restore_built(old)
	return true


func test_chuong_5_chua_co_du_lieu_khong_co_the(t: Object) -> bool:
	var old := _with_built([1, 2, 3, 4])
	t.check(not Unlocks.card_chapters().has(5), "chuong.json chưa có hàng 5: không có thẻ")
	t.eq(ChuoiLuot.pick_mode(_profile({"chuong_thang": [1, 2, 3, 4]})), {"chuong": 1, "do_kho": "ac_mong"}, "bot không vào chương 5")
	Unlocks._built_cache = [1, 2, 3, 4, 5]
	t.eq(ChuoiLuot.pick_mode(_profile({"chuong_thang": [1, 2, 3, 4]})), {"chuong": 5, "do_kho": "thuong"}, "có hàng 5: bot vào chương 5")
	_restore_built(old)
	return true


func test_thu_thach_ngay_khong_bao_gio_chon_chuong_5(t: Object) -> bool:
	var old := _with_built([1, 2, 3, 4, 5])
	var all_won := _profile({"chuong_thang": [1, 2, 3, 4, 5], "ac_mong_thang": [1, 2, 3, 4, 5]})
	t.eq(ThuThach.DAILY_CHAPTERS, 3, "Thử thách ngày rút trong 3 chương")
	for ngay in NGAY:
		t.eq(ThuThach.chapter_for(all_won, ngay), 1 + int(ngay) % 3, "%s: chương = 1 + seed %% 3" % ngay)
	var lech := 0
	for m in range(1, 13):
		for dd in range(1, 29):
			if ThuThach.chapter_for(all_won, "2027%02d%02d" % [m, dd]) > 3:
				lech += 1
	t.eq(lech, 0, "Thử thách ngày không bao giờ chọn chương 4 / 5")
	_restore_built(old)
	return true


# --- Chọn chương: thẻ V ------------------------------------------------------------------------------------------

func _the_5(t: Object, built: Array, won: Array) -> void:
	var old_b := _with_built(built)
	var old := _with_profile({"so_luot": 9, "chuong_thang": won})
	var cs := ChapterSelect.new()
	(t as SceneTree).root.add_child(cs)
	if not cs.is_node_ready():
		cs.call("_ready")
	var card := cs.find_child("The_5", true, false)
	t.check(card != null, "%s: có thẻ chương 5" % str(built))
	if card != null:
		var art := card.find_child("HinhThe", false, false) as TextureRect
		t.check(art != null and art.self_modulate == ChapterSelect.CARD_REUSE[5][1], "%s: thẻ V nhuộm ấm (CARD_REUSE[5])" % str(built))
		var so := false
		for l: Node in card.find_children("*", "Label", true, false):
			so = so or (l as Label).text == "V"
		t.check(so, "%s: số La Mã V" % str(built))
	cs.set_index(built.size() - 1)
	t.eq(cs.choice_text(), "the=5:mo,do_kho=thuong,vu_khi=lao_dong", "%s: thẻ 5 ở giữa, mở" % str(built))
	t.eq(ChapterSelect.chapter_name(5), UiKit.tr_or("ui.hud.chuong_5", "?"), "tên chương 5 từ ui.hud.chuong_5")
	(t as SceneTree).root.remove_child(cs)
	cs.free()
	_restore(old)
	_restore_built(old_b)


func test_chon_chuong_the_v_dung_lai_the_i_nhuom_am(t: Object) -> bool:
	t.eq(int(ChapterSelect.CARD_REUSE[5][0]), 0, "thẻ V mượn hình thẻ I")
	_the_5(t, [1, 2, 3, 4, 5], [1, 2, 3, 4])
	_the_5(t, [1, 2, 3, 5], [1, 2, 3])     # 1.1 tắt: thẻ thứ 4 vẫn ghi "V"
	t.eq(UiKit.tr_or("ui.hud.chuong_5", "?"), "Vũ Ninh", "chương 5 Vũ Ninh")
	return true


# --- HUD và Kết quả của Gióng -----------------------------------------------------------------------------------

func test_hud_dong_phu_tong_quat_va_chuong_5(t: Object) -> bool:
	t.eq(Hud.subtitle_key(5, true), "ui.hoa_rong.phu_trum_c5", "chương 5 có dòng phụ trùm riêng")
	t.eq(Hud.subtitle_key(5, false), "ui.hoa_rong.phu_c5", "chương 5 có dòng phụ riêng")
	t.eq(Hud.subtitle_key(4, true), "ui.hoa_rong.phu_trum_c4", "chương 4 giữ khóa")
	t.eq(Hud.subtitle_key(1, false), "ui.hoa_rong.phu", "chương 1 giữ khóa gốc")
	t.eq(Hud.subtitle_key(9, true), "ui.hoa_rong.phu_trum", "chương chưa có câu riêng: khóa gốc")
	t.check(Hud.is_thanh_giong("thanh_giong") and not Hud.is_thanh_giong("au_co"), "nhận ra Gióng")
	for k: String in ["ui.hoa_rong.phu_trum_c5", "ui.hoa_rong.phu_c5", "ui.goi_y.ngua_sat"]:
		t.check(UiKit.tr_or(k, "") != "", "có khóa %s" % k)
	return true


func _labels(n: Node, out: PackedStringArray) -> void:
	if n is Label:
		out.append((n as Label).text)
	for c: Node in n.get_children():
		_labels(c, out)


func _ket_qua_thua(t: Object, nhan_vat: String) -> PackedStringArray:
	var out := PackedStringArray()
	var ps := load("res://scenes/run.tscn") as PackedScene
	if ps == null:
		t.check(false, "nạp được scenes/run.tscn")
		return out
	var rc := ps.instantiate() as RunController
	rc.save_enabled = false
	rc.record_to_disk = false
	(rc.get_node("WorldView") as WorldView).sound_enabled = false
	(t as SceneTree).root.add_child(rc)
	if not rc.is_node_ready():
		for n: Node in [rc.get_node("WorldView"), rc.get_node("HUD"), rc.get_node("Overlay"), rc]:
			n.call("_ready")
	var st := RunState.new()
	st.seed_value = 42
	rc.start_new(st.to_header())
	rc.world.state.nhan_vat = nhan_vat   # B thêm "thanh_giong" vào RunState; Kết quả chỉ đọc state.nhan_vat
	var ov := rc.get_node("Overlay") as RunOverlay
	ov._last_hit = {"source": "cham:tom_binh", "owner_kind": "tom_binh"}
	ov._on_finished("thua", {})
	_labels(ov, out)
	(t as SceneTree).root.remove_child(rc)
	rc.free()
	UiKit.clear_cache()
	return out


func test_ket_qua_gion_thua_ghi_tran_chua_thanh(t: Object) -> bool:
	var giong := _ket_qua_thua(t, "thanh_giong")
	var tran := UiKit.tr_or(RunOverlay.GIONG_DEFEAT_KEY, "")
	t.check(giong.has(tran), "Gióng thua: tiêu đề Trận chưa thành")
	t.check(not giong.has(UiKit.tr_or("ui.ket_qua.thua", "THUA")), "Gióng thua: không THUA")
	var bi_ha := false
	for s in giong:
		bi_ha = bi_ha or s.to_lower().contains("bị hạ") or s.to_lower().contains("chết")
	t.check(not bi_ha, "Gióng thua: không chữ 'bị hạ' / 'chết'")
	var lq := _ket_qua_thua(t, RunState.LAC_LONG_QUAN)
	t.check(lq.has(UiKit.tr_or("ui.ket_qua.thua", "THUA")), "Long Quân thua: vẫn THUA như cũ")
	# Chữ vi / en đọc thẳng csv (ngôn ngữ của tiến trình test tùy test chạy trước).
	var vi := ""
	var en := ""
	for line in FileAccess.get_file_as_string("res://localization/chuoi.csv").split("\n"):
		if line.begins_with(RunOverlay.GIONG_DEFEAT_KEY + ","):
			vi = line.get_slice(",", 1)
			en = line.get_slice(",", 2)
	t.eq(vi, "Trận chưa thành", "chữ vi")
	t.eq(en, "The battle is not yet won", "chữ en")
	return true


# --- Truyện chương 5 -----------------------------------------------------------------------------------------------

func test_chuoi_truyen_chuong_5(t: Object) -> bool:
	TranhTruyen.clear_cache()
	var p := _profile()
	t.eq(TranhTruyen.chain(p, "truoc_chuong_5"), PackedStringArray(["t13_ong_lao", "t14_cau_be"]), "trước chương 5: t13 → t14")
	t.eq(TranhTruyen.chain(p, "thang_chuong_5"), PackedStringArray(["t15_thien_tuong", "t16_nui_soc", "ket_3"]),
		"thắng chương 5: t15 → t16 → ket_3")
	t.eq(TranhTruyen.chain(p, "thang_chuong_4"), PackedStringArray(["t11_ben_yen", "t12_xam_minh", "ket_2"]), "chuỗi chương 4 giữ nguyên")
	t.eq(TranhTruyen.ENDINGS.get("thang_chuong_5", ""), "ket_3", "ENDINGS thang_chuong_5 → ket_3")
	var e := TranhTruyen.entry("ket_3")
	t.eq(str(e.get("nhan", "")), "sang_tao", "ket_3: sang_tao")
	t.eq(str(e.get("khoa_cam_on", "")), "ui.ket.cam_on_3", "ket_3: dòng cảm ơn riêng")
	t.check(UiKit.tr_or("ui.ket.cam_on_3", "") != "", "có khóa ui.ket.cam_on_3")
	for id: String in ["t13_ong_lao", "t14_cau_be", "t15_thien_tuong", "t16_nui_soc"]:
		var en := TranhTruyen.entry(id)
		t.eq(str(en.get("nhan", "")), "tuong_truyen", "%s: tuong_truyen" % id)
		t.eq(str(en.get("beta", "")), "1.2", "%s: beta 1.2" % id)
		t.check(TranhTruyen.image_path(en) != "", "%s: có hình" % id)
	var mo := {"t13_ong_lao": ["van_hoa_giac_an"], "t14_cau_be": ["van_hoa_thanh_giong", "van_hoa_ngua_sat"],
		"t15_thien_tuong": ["van_hoa_tre_nga"], "t16_nui_soc": ["van_hoa_den_giong"]}
	for id: String in mo:
		TranhTruyen.mark_seen(p, id)
		for pg: String in mo[id]:
			t.check(ThuTich.is_unlocked(p, pg), "xem %s mở trang %s" % [id, pg])
	TranhTruyen.mark_seen(p, "ket_3")
	t.check(TranhTruyen.seen_ids(p).has("ket_3"), "Thư Tịch › Tranh truyện có ket_3 khi đã xem")
	t.eq(TranhTruyen.chain(p, "thang_chuong_5").size(), 0, "đã xem: không hiện lại")
	return true


func test_tat_1_2_thi_khong_co_truyen_trang_thanh_tuu_1_2(t: Object) -> bool:
	TinhNangBeta.ep_mot("1.2", false)
	TranhTruyen.clear_cache()
	t.eq(TranhTruyen.pictures().size(), 12, "12 tranh (1.0 + 1.1)")
	t.eq(TranhTruyen.chain(_profile(), "thang_chuong_5"), PackedStringArray(), "không chuỗi chương 5")
	t.check(not TranhTruyen.ending_ids().has("ket_3"), "không thẻ kết ket_3")
	t.eq(Array(TranhTruyen.chain(_profile(), "thang_chuong_4")), ["t11_ben_yen", "t12_xam_minh", "ket_2"], "chương 4 không đổi")
	t.eq(ThuTich.total(), 41, "Thư Tịch 41 trang")
	t.eq(ThanhTuu.ids().size(), 28, "28 thành tựu")
	TinhNangBeta.ep(true)
	t.eq(TranhTruyen.pictures().size(), 16, "bật lại: 16 tranh")
	t.eq(ThuTich.total(), 53, "bật lại: 53 trang")
	t.eq(ThanhTuu.ids().size(), 31, "bật lại: 31 thành tựu")
	return true


func test_viewer_ket_3_la_the_loi_ket(t: Object) -> bool:
	var v := StoryViewer.new()
	v.ids = PackedStringArray(["t16_nui_soc", "ket_3"])
	(t as SceneTree).root.add_child(v)
	if not v.is_node_ready():
		v.call("_ready")
	t.eq(v.screen_name(), "tranh", "t16: thẻ tranh")
	v.advance(true)
	t.eq(v.current_id(), "ket_3", "sang ket_3")
	t.eq(v.screen_name(), "ket", "ket_3: thẻ lời kết")
	var cam := v.find_child("CamOn", true, false) as Label
	t.check(cam != null and cam.text == UiKit.tr_or("ui.ket.cam_on_3", "?"), "thẻ kết: dòng cảm ơn của chương 5")
	(t as SceneTree).root.remove_child(v)
	v.free()
	return true


# --- Thư Tịch + thành tựu --------------------------------------------------------------------------------------

func test_thu_tich_12_trang_chuong_5(t: Object) -> bool:
	var van_hoa := ["van_hoa_thanh_giong", "van_hoa_ngua_sat", "van_hoa_tre_nga", "van_hoa_giac_an", "van_hoa_den_giong"]
	var sang_tao := ["trum_yeu_khoi_binh", "trum_phu_chau_chau_chua", "quai_loc_lua", "quai_bu_nhin_rom", "quai_chau_chau_lua",
		"quai_qua_khoi", "quai_moi_dat"]
	var n := 0
	for p: Variant in ThuTich.pages():
		if str((p as Dictionary).get("beta", "")) == "1.2":
			n += 1
			t.eq(int((p as Dictionary).get("chuong", 0)), 5, "%s: chương 5" % (p as Dictionary)["id"])
	t.eq(n, 12, "12 trang beta 1.2")
	for id: String in van_hoa:
		t.eq(str(ThuTich.page(id).get("nhan", "")), "tuong_truyen", "%s: tuong_truyen" % id)
	for id: String in sang_tao:
		t.eq(str(ThuTich.page(id).get("nhan", "")), "sang_tao", "%s: sang_tao" % id)
	var tre := ThuTich.text(ThuTich.page("van_hoa_tre_nga").get("chu"), "vi")
	t.check(tre.contains("gươm") and tre.contains("bản kể phổ biến"), "trang tre ngà: LNCQ chép gươm, tre ngà của bản kể phổ biến")
	t.check(ThuTich.text(ThuTich.page("van_hoa_giac_an").get("chu"), "vi").contains("đây là truyền thuyết, không phải sử chép")
		or ThuTich.text(ThuTich.page("van_hoa_giac_an").get("chu"), "vi").contains("Đây là truyền thuyết, không phải sử chép"),
		"trang giặc Ân: truyền thuyết, không phải sử chép")
	return true


func test_thanh_tuu_chuong_5(t: Object) -> bool:
	var p := _profile({"chuong_thang": [1, 2, 3, 4]})
	t.check(not ThanhTuu.met_by_profile(p, "tt29"), "chưa thắng chương 5: tt29 chưa xong")
	p["chuong_thang"] = [1, 2, 3, 4, 5]
	t.check(ThanhTuu.met_by_profile(p, "tt29"), "thắng chương 5: tt29")
	t.check(not ThanhTuu.met_by_profile(p, "tt30"), "tt30 cần Ác Mộng")
	p["ac_mong_thang"] = [5]
	t.check(ThanhTuu.met_by_profile(p, "tt30"), "thắng chương 5 Ác Mộng: tt30")
	for id: String in ["tt29", "tt30", "tt31"]:
		t.eq(str(ThanhTuu.def(id).get("beta", "")), "1.2", "%s: beta 1.2" % id)
	return true


func test_tt31_dem_tre_nga_trong_luot(t: Object) -> bool:
	var td := TheoDoiLuot.new()
	td.feed([{"type": TheoDoiLuot.TRE_NGA_TAKEN, "kind": "yeu_khoi_binh"}, {"type": TheoDoiLuot.TRE_NGA_TAKEN, "kind": "yeu_khoi_binh"},
		{"type": Events.HINH_RONG_TAKEN, "kind": "giao_long"}])
	var tk := td.tong_ket(null, "thua")
	t.eq(int(tk["dem"]["tre_nga"]), 2, "đếm 2 lần Tre Ngà")
	t.eq(int(tk["dem"]["hinh_rong"]), 1, "Hình Rồng đếm riêng")
	var p := _profile()
	t.check(not ThanhTuu.record_run(p, tk).has("tt31"), "2 lần: chưa xong tt31")
	td.feed([{"type": TheoDoiLuot.TRE_NGA_TAKEN, "kind": "yeu_khoi_binh"}])
	t.check(ThanhTuu.record_run(p, td.tong_ket(null, "thua")).has("tt31"), "3 lần trong một lượt: xong tt31")
	return true


## TheoDoiLuot viết tên sự kiện tại chỗ (Events.TRE_NGA_TAKEN của A chưa có ở worktree C) — khi Events có hằng, hai tên phải trùng.
func test_tre_nga_cung_ten_su_kien_voi_events(t: Object) -> bool:
	var m: Dictionary = (Events as Script).get_script_constant_map()
	t.eq(TheoDoiLuot.TRE_NGA_TAKEN, "tre_nga_taken", "tên sự kiện đếm tt31")
	if m.has("TRE_NGA_TAKEN"):
		t.eq(str(m["TRE_NGA_TAKEN"]), TheoDoiLuot.TRE_NGA_TAKEN, "trùng Events.TRE_NGA_TAKEN")
	return true


# --- Từ cấm 1.2 ---------------------------------------------------------------------------------------------------

func test_tu_cam_1_2_khop_ca_tu(t: Object) -> bool:
	t.check(co_tu_cam("Bọn giặc Tàu kéo tới", "giặc tàu"), "'giặc Tàu' trúng")
	t.check(co_tu_cam("thuyền Tàu", "tàu"), "'Tàu' đứng một mình trúng (danh sách chương 5)")
	t.check(not co_tu_cam("con tàu thủy", "người tàu"), "'tàu' không trúng 'người tàu'")
	t.check(not co_tu_cam("Northwest", "north"), "'Northwest' không trúng 'north'")
	t.check(not co_tu_cam("Yinyang", "yin"), "khớp cả từ")
	t.check(co_tu_cam("三年之後，北賊將來", "北賊"), "北賊 trúng")
	return true


func _chu_cua(d: Variant, out: PackedStringArray, chi_12: bool) -> void:
	if d is Array:
		for x: Variant in d:
			if not chi_12 or (x is Dictionary and str((x as Dictionary).get("beta", "")) == "1.2"):
				_chu_trong(x, out)
	elif d is Dictionary:
		if not chi_12 or str((d as Dictionary).get("beta", "")) == "1.2":
			_chu_trong(d, out)


func _quet(chu: PackedStringArray, ds: PackedStringArray) -> PackedStringArray:
	var trung := PackedStringArray()
	for s in chu:
		for tu in ds:
			if co_tu_cam(s, tu):
				trung.append("%s ← %s" % [tu, s.left(60)])
	return trung


func test_khong_tu_cam_1_2(t: Object) -> bool:
	var toan_bo := PackedStringArray()
	var c5 := PackedStringArray()
	for path: String in ["res://assets/data/truyen.json", "res://assets/data/thu_tich.json", "res://assets/data/meo.json",
			"res://assets/data/thanh_tuu.json"]:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		t.check(d is Dictionary, "đọc được %s" % path)
		if not (d is Dictionary):
			continue
		var dd: Dictionary = d
		for k: String in dd:
			if k.begins_with("_") or k == "nguon":
				continue
			_chu_cua(dd[k], toan_bo, false)
			_chu_cua(dd[k], c5, true)
	for line in FileAccess.get_file_as_string("res://localization/chuoi.csv").split("\n"):
		toan_bo.append(line)
		for pre in KHOA_12_TIEN_TO:
			if line.begins_with(pre):
				c5.append(line)
				break
	t.check(toan_bo.size() > 700, "đọc được chữ (%d chuỗi)" % toan_bo.size())
	t.check(c5.size() >= 40, "đọc được chữ chương 5 (%d chuỗi)" % c5.size())
	t.eq(_quet(toan_bo, TU_CAM_12_TOAN_BO), PackedStringArray(), "không có từ cấm 1.2 trong toàn bộ chữ (docs/11 §2 #15)")
	t.eq(_quet(c5, TU_CAM_12_CHUONG_5), PackedStringArray(), "không có từ cấm 1.2 trong chữ chương 5 (docs/11 §2 #15)")
	return true


# --- Bot: --nhan-vat ----------------------------------------------------------------------------------------------

func test_bot_ep_nhan_vat_trong_tieu_de(t: Object) -> bool:
	var h := BotSim.make_header({"chuong": 5, "seed": 3, "nhan_vat": "lac_long_quan"})
	t.eq(str(h.get("nhan_vat", "")), "lac_long_quan", "ép Long Quân: tiêu đề ghi rõ (không suy từ chương)")
	var h2 := BotSim.make_header({"chuong": 1, "seed": 3})
	t.check(not h2.has("nhan_vat"), "không ép: tiêu đề như cũ (băm c1–c4 không đổi)")
	t.eq(BotSim.make_header({"chuong": 1, "seed": 3}), h2, "tất định")
	var h3 := BotSim.make_header({"chuong": 1, "seed": 3, "nhan_vat": "au_co"})
	t.eq(str(h3.get("nhan_vat", "")), "au_co", "ép Âu Cơ ở chương 1")
	t.eq(ChuoiLuot.ep_nhan_vat({"chuong": 2}, ""), {"chuong": 2}, "chuỗi lượt không ép: giữ nguyên opts")
	t.eq(ChuoiLuot.ep_nhan_vat({"chuong": 2}, "thanh_giong"), {"chuong": 2, "nhan_vat": "thanh_giong"}, "chuỗi lượt ép")
	t.check(ChuoiLuot.nhan_vat_hop_le("lac_long_quan") and ChuoiLuot.nhan_vat_hop_le("au_co"), "id có sẵn hợp lệ")
	t.check(not ChuoiLuot.nhan_vat_hop_le("son_tinh"), "id lạ: không hợp lệ")
	var w := World.new()
	w.start(h3)
	t.eq(w.state.nhan_vat, "au_co", "World nhận nhân vật ép")
	return true
