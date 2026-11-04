extends RefCounted
## Test tranh truyện + lời kết (story 006 AC2/AC3; docs/03 §1.3, 05 §2, §4.13, §7.1). Quy ước tests/run_tests.gd.
## Luật lúc hiện ở TranhTruyen (thuần dữ liệu trên Dictionary hồ sơ); StoryViewer / Codex dựng trong cây (headless).

const HO_SO_DIR := "user://test_tranh_truyen/"
const MAIN_SCRIPT := "res://src/main.gd"

var _loc: String = ""


func _profile(extra: Dictionary = {}) -> Dictionary:
	var d := Profile.defaults()
	d.merge(extra, true)
	return d


func _add(t: Object, n: Control) -> void:
	(t as SceneTree).root.add_child(n)
	if not n.is_node_ready():
		n.call("_ready")


func _free(n: Node) -> void:
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	n.free()


# --- Luật lúc hiện ---------------------------------------------------------------------------------------------

## 05 §7.1 bước 1: lần mở đầu tiên → t1; đã xem → không hiện lại; xem t1 mở trang văn hóa Lạc Long Quân (mo_trang).
func test_khoi_dong_t1_mot_lan_va_mo_trang(t: Object) -> bool:
	TranhTruyen.clear_cache()
	var p := _profile()
	t.eq(Array(TranhTruyen.chain(p, "khoi_dong")), ["t1_len_bo"], "hồ sơ trống: t1")
	t.check(TranhTruyen.mark_seen(p, "t1_len_bo"), "ghi đã xem")
	t.check(not TranhTruyen.mark_seen(p, "t1_len_bo"), "ghi lần hai: không đổi")
	t.eq(Array(p["tranh_da_xem"]), ["t1_len_bo"], "tranh_da_xem")
	t.check(ThuTich.is_unlocked(p, "van_hoa_lac_long_quan"), "mở trang Thư Tịch văn hóa Lạc Long Quân")
	t.eq(TranhTruyen.chain(p, "khoi_dong").size(), 0, "đã xem: không hiện lại")
	t.eq(TranhTruyen.summary(p), "t1_len_bo", "kiem tranh_da_xem")
	t.eq(TranhTruyen.summary(_profile()), "-", "chưa xem: -")
	return true


## 03 §1.3: t2 thắng chương 1, t3 trước chương 2, t4 thắng chương 2, t5 trước chương 3; thắng chương 3 → t6 → t7 → t8 → lời kết.
func test_chuoi_theo_thoi_diem(t: Object) -> bool:
	TranhTruyen.clear_cache()
	var p := _profile()
	t.eq(Array(TranhTruyen.chain(p, "thang_chuong_1")), ["t2_ba_khuc"], "thắng chương 1")
	t.eq(Array(TranhTruyen.chain(p, "truoc_chuong_1")), [], "trước chương 1: không (t1 ở khởi động)")
	t.eq(Array(TranhTruyen.chain(p, "truoc_chuong_2")), ["t3_hang_cao"], "trước chương 2")
	t.eq(Array(TranhTruyen.chain(p, "thang_chuong_2")), ["t4_dam_xac_cao"], "thắng chương 2 (không lời kết)")
	t.eq(Array(TranhTruyen.chain(p, "truoc_chuong_3")), ["t5_cay_quy"], "trước chương 3")
	t.eq(Array(TranhTruyen.chain(p, "thang_chuong_3")), ["t6_chieng_trong", "t7_day_dan", "t8_au_co", "ket"], "thắng chương 3 + lời kết")
	p["tranh_da_xem"] = ["t7_day_dan"]
	t.eq(Array(TranhTruyen.chain(p, "thang_chuong_3")), ["t6_chieng_trong", "t8_au_co", "ket"], "đã xem t7: bỏ t7, giữ chuỗi")
	p["tranh_da_xem"] = ["t6_chieng_trong", "t7_day_dan", "t8_au_co", "ket"]
	t.eq(TranhTruyen.chain(p, "thang_chuong_3").size(), 0, "thắng lần hai: không hiện")
	t.check(TranhTruyen.is_ending_part("t7_day_dan") and TranhTruyen.is_ending_part("ket"), "t7 / ket là lời kết (nhạc kết)")
	t.check(not TranhTruyen.is_ending_part("t6_chieng_trong"), "t6 không phải lời kết")
	t.eq(str(TranhTruyen.entry("ket").get("id", "")), "ket", "entry ket luôn có id")
	return true


## Hình chưa có (t5–t8 họa sĩ vẽ sau) → image_path rỗng → thẻ chữ. Lời kết thiếu khóa `ket` → vẫn có mục rỗng.
func test_thieu_hinh_va_thieu_ket(t: Object) -> bool:
	TranhTruyen.use_data({"tranh": [
		{"id": "t1_len_bo", "thu_tu": 1, "luc_hien": "khoi_dong", "hinh": "tranh/t1_len_bo.png", "nhan": "tuong_truyen"},
		{"id": "t9_mau", "thu_tu": 2, "luc_hien": "thang_chuong_3", "hinh": "tranh/khong_co_hinh.png", "nhan": "chua_doi_chieu",
			"ten": {"vi": "Mẫu"}, "loi": {"vi": "Lời mẫu."}}]})
	t.eq(TranhTruyen.image_path(TranhTruyen.entry("t1_len_bo")), "res://assets/tranh/t1_len_bo.png", "t1 có hình")
	t.eq(TranhTruyen.image_path(TranhTruyen.entry("t9_mau")), "", "không có tệp → thẻ chữ")
	t.check(not TranhTruyen.has_ending_entry(), "không có khóa ket")
	t.eq(Array(TranhTruyen.chain(_profile(), "thang_chuong_3")), ["t9_mau", "ket"], "lời kết vẫn hiện khi thiếu khóa")
	var v := StoryViewer.new()
	v.ids = PackedStringArray(["t9_mau", "ket"])
	_add(t, v)
	t.eq(v.state_text(), "t9_mau:1/2,nhan=chua_doi_chieu,hinh=khong", "kiem tranh: thẻ chữ")
	t.check(v.find_child("TheChu", true, false) != null, "thẻ chữ: tên tranh trong khung")
	t.check(v.find_child("HinhTranh", true, false) == null, "không có hình")
	t.check(v.find_child("BanNhap", true, false) != null, "chua_doi_chieu: chữ đỏ Bản nháp (bản dev)")
	v.advance(true)
	t.eq(v.screen_name(), "ket", "thẻ lời kết")
	t.check(v.find_child("CamOn", true, false) != null, "lời cảm ơn")
	t.check(not v.skip_button().visible, "lời kết: không có Bỏ qua")
	_free(v)
	TranhTruyen.clear_cache()
	return true


# --- StoryViewer -----------------------------------------------------------------------------------------------

## Chạm để sang: lọc TapGuard (ngón đặt sau GUARD_S, chạm ngắn, không kéo); Bỏ qua báo đã xem mọi thẻ còn lại.
func test_viewer_cham_loc_va_bo_qua(t: Object) -> bool:
	TranhTruyen.clear_cache()
	var seen: Array = []
	var ended: Array = []
	var v := StoryViewer.new()
	v.ids = PackedStringArray(["t6_chieng_trong", "t7_day_dan", "t8_au_co", "ket"])
	v.seen.connect(func(id: String) -> void: seen.append(id))
	v.finished.connect(func(skipped: bool) -> void: ended.append(skipped))
	_add(t, v)
	t.eq(v.current_id(), "t6_chieng_trong", "thẻ đầu t6")
	t.eq(v.screen_name(), "tranh", "man_hinh tranh")
	t.check(not v.advance(), "chạm ngay khi thẻ hiện: bỏ (chống chạm nhầm)")
	v.call("_process", 0.5)
	var c := v.clock()
	v.tap_guard().simulate(Vector2(135, 300), c - 0.2, c, Vector2(25, 0))
	v.call("_on_next_pressed")
	t.eq(v.current_id(), "t6_chieng_trong", "kéo 25 px: không sang")
	v.tap_guard().simulate(Vector2(135, 300), c - 0.1, c)
	v.call("_on_next_pressed")
	t.eq(v.current_id(), "t7_day_dan", "chạm ngắn sau mốc: sang t7")
	t.eq(seen, ["t6_chieng_trong"], "rời t6: báo đã xem")
	# Duyệt RC 30/10 N4: chạm đầu ở t1 bị bỏ — khung nặng lúc mở app kéo lần đặt / nhấc ngón cách nhau > 0,3 s theo đồng hồ khung.
	v.call("_process", 1.0)
	c = v.clock()
	v.tap_guard().simulate(Vector2(135, 300), c - 0.6, c)
	v.call("_on_next_pressed")
	t.eq(v.current_id(), "t8_au_co", "chạm giữ 0,6 s (khung chậm) sau mốc: vẫn sang")
	v.call("_process", 2.0)
	c = v.clock()
	v.tap_guard().simulate(Vector2(135, 300), c - 1.4, c)
	v.call("_on_next_pressed")
	t.eq(v.current_id(), "t8_au_co", "giữ 1,4 s: không sang (giữ ngón, không phải chạm)")
	t.check(v.press(v.next_button()), "nut Tiếp (kịch bản): nhận")
	t.eq(v.current_id(), "ket", "lời kết")
	v.press(v.skip_button())
	t.eq(seen, ["t6_chieng_trong", "t7_day_dan", "t8_au_co", "ket"], "Bỏ qua: lời kết tính đã xem")
	t.eq(ended, [true], "finished(skipped)")
	_free(v)
	return true


## Duyệt RC 30/10 N4 (Pixel 3: chạm qua t1 ĐÃ được nhận nhưng thẻ đứng nguyên ~3 s trong lúc nạp phòng 0 → người chơi tưởng bị bỏ, chạm lại):
## chạm ngón thật ở thẻ cuối → ngay khung đó thẻ mờ + "Chạm để tiếp" thành "…", Bỏ qua ẩn; `finished` sau LEAVE_FRAMES khung (đã kịp vẽ).
func test_viewer_cham_the_cuoi_bao_nhan_ngay(t: Object) -> bool:
	TranhTruyen.clear_cache()
	var ended: Array = []
	var v := StoryViewer.new()
	v.ids = PackedStringArray(["t6_chieng_trong"])
	v.finished.connect(func(skipped: bool) -> void: ended.append(skipped))
	_add(t, v)
	v.call("_process", 1.0)
	var c := v.clock()
	v.tap_guard().simulate(Vector2(135, 300), c - 0.1, c)
	v.call("_on_next_pressed")
	t.check(v.is_leaving(), "chạm thẻ cuối: đang rời (đã nhận)")
	t.eq(ended, [], "chưa finished ngay khung chạm (để kịp vẽ phản hồi)")
	var card := v.get("_card") as Control
	t.check(card != null and card.modulate.a < 0.6, "thẻ mờ ngay")
	var hint := v.find_child("GoiYCham", true, false) as Label
	t.check(hint != null and hint.text == "…", "'Chạm để tiếp' đổi thành '…'")
	t.check(not v.skip_button().visible, "ẩn Bỏ qua")
	for i in StoryViewer.LEAVE_FRAMES + 1:
		v.call("_process", 1.0 / 60.0)
	t.eq(ended, [false], "vài khung sau: finished(false)")
	_free(v)
	# Kịch bản / phím: đi thẳng, không chờ khung.
	ended.clear()
	var v2 := StoryViewer.new()
	v2.ids = PackedStringArray(["t6_chieng_trong"])
	v2.finished.connect(func(skipped: bool) -> void: ended.append(skipped))
	_add(t, v2)
	v2.press(v2.next_button())
	t.eq(ended, [false], "nut Tiếp (kịch bản): finished ngay")
	_free(v2)
	return true


func test_viewer_t1_co_hinh_nhan_nguon(t: Object) -> bool:
	TranhTruyen.clear_cache()
	_loc = TranslationServer.get_locale()
	TranslationServer.set_locale("vi")
	var v := StoryViewer.new()
	v.ids = PackedStringArray(["t1_len_bo"])
	_add(t, v)
	t.eq(v.state_text(), "t1_len_bo:1/1,nhan=tuong_truyen,hinh=co", "kiem tranh t1")
	t.check(v.find_child("HinhTranh", true, false) != null, "t1 có hình")
	var tag := v.find_child("NhanNguon", true, false) as Label
	t.check(tag != null and tag.text == "Tương truyền", "nhãn của chính tranh: Tương truyền")
	t.check(v.skip_button().visible and v.skip_button().text == "Bỏ qua", "nút Bỏ qua")
	var cap := v.find_child("LoiTranh", true, false) as Label
	t.check(cap != null and cap.text.begins_with("Lạc Long Quân"), "lời dưới tranh")
	_free(v)
	TranslationServer.set_locale(_loc)
	return true


# --- Thư Tịch: xem lại ------------------------------------------------------------------------------------------

func test_thu_tich_hang_tranh_xem_lai(t: Object) -> bool:
	TranhTruyen.clear_cache()
	_loc = TranslationServer.get_locale()
	TranslationServer.set_locale("vi")
	var old := SaveIO.base_dir
	SaveIO.base_dir = HO_SO_DIR
	Profile.reset()
	Profile.data().merge({"so_luot": 1, "tranh_da_xem": ["t1_len_bo", "ket"]}, true)
	var c := Codex.new()
	var asked: Array = []
	c.story_requested.connect(func(id: String) -> void: asked.append(id))
	_add(t, c)
	var b1 := c.find_child("Tranh_t1_len_bo", true, false) as Button
	var b2 := c.find_child("Tranh_t2_ba_khuc", true, false) as Button
	var bk := c.find_child("Tranh_ket", true, false) as Button
	t.check(b1 != null and not b1.disabled and b1.tooltip_text == "Lên bờ", "t1 đã xem: bấm được, tooltip tên tranh")
	t.check(b2 != null and b2.disabled, "t2 chưa xem: tắt")
	t.check(bk != null and not bk.disabled, "lời kết đã xem: có ô")
	b1.pressed.emit()
	t.eq(asked, ["t1_len_bo"], "chạm ô → story_requested")
	var head := c.find_child("TieuDeTranh", true, false) as Label
	t.check(head != null and head.text == "Tranh truyện · 1/16", "tiêu đề hàng: 1/16 (bản 1.1: t1–t12, bản 1.2: t13–t16)")
	_free(c)
	Profile.reset()
	Profile.unload()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(HO_SO_DIR.trim_suffix("/")))
	SaveIO.base_dir = old
	UiKit.clear_cache()
	TranslationServer.set_locale(_loc)
	return true


# --- main.gd: lát cắt, mở chương 3 -----------------------------------------------------------------------------

## AC3 "chơi được từ lần mở đầu tới lời kết": đường người chơi đi đủ 20 phòng; lần chạy kiểm thử giữ lát cắt M1 (10) trừ khi --het-sau.
func test_lat_cat_nguoi_choi_du_20_phong(t: Object) -> bool:
	var main: GDScript = load(MAIN_SCRIPT) as GDScript
	t.eq(int(main.call("slice_end_for", {}, false)), 0, "người chơi: 0 (đủ 20 phòng)")
	t.eq(int(main.call("slice_end_for", {"menu": ""}, false)), 0, "--menu trần: như người chơi")
	t.eq(int(main.call("slice_end_for", {}, true)), RunOverlay.SLICE_END_DEFAULT, "kiểm thử: 10 như M1")
	t.eq(int(main.call("slice_end_for", {"het-sau": "0"}, true)), 0, "--het-sau=0")
	t.eq(int(main.call("slice_end_for", {"het-sau": "15"}, false)), 15, "--het-sau=15")
	return true


func test_chuong_3_mo_sau_khi_thang_chuong_2(t: Object) -> bool:
	t.check(Unlocks.built_chapters().has(3), "chuong.json có chương 3")
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1]}), 3), "khoa", "chưa thắng chương 2: khóa")
	t.eq(Unlocks.chapter_state(_profile({"chuong_thang": [1, 2]}), 3), "mo", "thắng chương 2: chương 3 mở (không còn Sắp có)")
	return true
