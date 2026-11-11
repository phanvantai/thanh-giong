extends RefCounted
## Test lời truyện (luồng R): assets/data/truyen.json (16 tranh: 8 của 03 §1.3 + t9–t12 bản 1.1, docs/10 §8 + t13–t16 bản 1.2, docs/11 §4)
## và phần chữ của assets/data/thu_tich.json (53 trang + trang mở đầu, 04 §5.1 + docs/10 §4 #11 + docs/11 §2 #13).
## Kiểm: nhãn hợp lệ (03 §1.2); mọi mục chương 1–3 và lời kết đã đối chiếu (không còn chua_doi_chieu, đủ vi + en; tiêu chí M2 (6), docs/08 §1);
## lời tranh ≤ 40 chữ (03 §1.1) và ≤ 4 dòng 12 px ở bề rộng 256 px đo bằng font thật, cả vi và en (05 §4.13); bản en dài hơn bản vi tối đa 30% (05 §9); trang Thư Tịch 2–4 câu; đủ 30 trang đúng 5 nhóm;
## mã nguồn đều có trong khóa nguon; không có chuỗi cấm (07 §9.1). Đối chiếu: docs/nghien-cuu/doi-chieu-lncq.md.
## Quy ước tests/run_tests.gd: hàm test_*(t) gọi t.check / t.eq, trả true ở cuối.

const NHAN: PackedStringArray = ["tuong_truyen", "khao_co", "sang_tao", "chua_doi_chieu"]
const TRANH: PackedStringArray = ["t1_len_bo", "t2_ba_khuc", "t3_hang_cao", "t4_dam_xac_cao",
	"t5_cay_quy", "t6_chieng_trong", "t7_day_dan", "t8_au_co", "t9_chia_con", "t10_phong_chau", "t11_ben_yen", "t12_xam_minh",
	"t13_ong_lao", "t14_cau_be", "t15_thien_tuong", "t16_nui_soc"]
## Tranh đã ký: t1–t2 ở M2 (chương 1), t3–t4 ở M3 (chương 2), t5–t8 + lời kết ở M4 (chương 3, doi-chieu-lncq.md §9) — tức cả 8.
## Bản 1.1: t9–t12 + ket_2 ký 04/11/2026 (doi-chieu-lncq.md §10). Bản 1.2: t13–t16 + ket_3 ký 04/11/2026 (doi-chieu-lncq.md §11).
const TRANH_C1: PackedStringArray = ["t1_len_bo", "t2_ba_khuc", "t3_hang_cao", "t4_dam_xac_cao",
	"t5_cay_quy", "t6_chieng_trong", "t7_day_dan", "t8_au_co", "t9_chia_con", "t10_phong_chau", "t11_ben_yen", "t12_xam_minh",
	"t13_ong_lao", "t14_cau_be", "t15_thien_tuong", "t16_nui_soc"]
## Số trang mỗi nhóm (04 §5.1).
## Bản 1.1 (docs/10 §4 #11): +5 quái, +1 trùm phụ, +1 trùm, +4 văn hóa. Bản 1.2 (docs/11 §2 #13): +5 quái, +1, +1, +5 văn hóa.
const SO_TRANG_NHOM: Dictionary = {"quai": 25, "trum_phu": 5, "trum": 5, "vu_khi": 4, "van_hoa": 14}
const CHU_TOI_DA_TRANH: int = 40
## Bản en / bản vi theo số ký tự: 05 §9 cho phép tiếng Anh dài hơn tới 30%.
const TI_LE_EN_TOI_DA: float = 1.30
## Màn tranh (05 §4.13): lời 12 px, tối đa 4 dòng; tranh 256 logic nên khung chữ lấy bề rộng 256 (màn 270, chừa lề).
const FONT_LOI: String = "res://assets/phong/BeVietnamPro-Regular.ttf"
const CO_CHU_LOI: int = 12
const RONG_LOI: int = 256
const DONG_TOI_DA: int = 4
## Chuỗi cấm: tên sai / lệch nguồn đã sửa trong đối chiếu (doi-chieu-lncq.md §3 dòng 3, 4, 9, 10) và 07 §9.1.
## Chương 2 (doi-chieu-lncq.md §8): không dùng trope cáo Nhật / hồ ly tinh quyến rũ (06 §4), không "giữa Hà Nội" (Hồ Tây ở tây bắc).
const CHUOI_CAM: PackedStringArray = ["South China Sea", "Archero", "Mạn Cấu", "nuốt thuyền", "swallowed boats",
	"đảo Bạch Long Vĩ", "Bạch Long Vĩ Island", "fathom", "kitsune", "gumiho", "hồ ly tinh", "quyến rũ", "seduc",
	"giữa Hà Nội",
	# Chương 3 (doi-chieu-lncq.md §9): tên pháp sư theo N1 là Văn Du Tường; không có "Ngài dặn" (ghép nguồn), không gặp Âu Cơ "giữa núi rừng"
	# (không có nguồn), không "dựng đền thờ" ở lời kết (đền thờ yêu bằng tế người, 03 §1.3); không dịch 蠻 thành từ miệt thị (06 §4).
	"Du Văn Tường", "Ngài dặn", "giữa núi rừng", "dựng đền thờ", "người mọi", "dân mọi", "savage", "Savage", "barbarian", "Barbarian",
	# Bản 1.1 (docs/10 §3, §4 #12–#13): chữ 山蠻 của nguyên văn không vào game; sửa chữ dùng "vẽ mình" → châm mực / xăm mình.
	"山蠻", "man di", "mọi rợ", "vẽ mình"]


func _doc(duong_dan: String) -> Dictionary:
	var f := FileAccess.open(duong_dan, FileAccess.READ)
	if f == null:
		return {}
	var v: Variant = JSON.parse_string(f.get_as_text())
	return v as Dictionary if v is Dictionary else {}


func _so_cau(s: String) -> int:
	# Đếm câu: dấu . ! ? đứng cuối câu (theo sau là khoảng trắng hoặc hết chuỗi), bỏ dấu trong ngoặc kép.
	var re := RegEx.new()
	re.compile("[.!?](?=\\s|$)(?![^“]*”)")
	return re.search_all(s.strip_edges()).size()


## Số dòng khi xuống dòng theo từ ở bề rộng RONG_LOI (như Label autowrap).
func _so_dong(f: Font, s: String) -> int:
	var kt: Vector2 = f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, RONG_LOI, CO_CHU_LOI)
	return roundi(kt.y / f.get_height(CO_CHU_LOI))


func _kiem_chuoi_cam(t: Object, ten: String, s: String) -> void:
	for c: String in CHUOI_CAM:
		t.check(not s.contains(c), "%s không chứa '%s'" % [ten, c])


func test_truyen_tranh(t: Object) -> bool:
	var d := _doc("res://assets/data/truyen.json")
	t.check(not d.is_empty(), "đọc được assets/data/truyen.json")
	if d.is_empty():
		return true
	var nguon: Dictionary = d.get("nguon", {})
	var tranh: Array = d.get("tranh", [])
	t.eq(tranh.size(), 16, "truyen.json có 16 tranh")
	var font: Font = load(FONT_LOI) as Font
	t.check(font != null, "nạp được font lời tranh %s" % FONT_LOI)
	var ids: Array = []
	for x: Variant in tranh:
		var e: Dictionary = x
		var id: String = e.get("id", "")
		ids.append(id)
		var nhan: String = e.get("nhan", "")
		t.check(nhan in NHAN, "%s: nhãn hợp lệ (%s)" % [id, nhan])
		t.check(e.get("loi") is Dictionary and e.get("ten") is Dictionary, "%s: có loi, ten" % id)
		t.check(str(e.get("hinh", "")).begins_with("tranh/%s" % id), "%s: hình tranh/<id>.png" % id)
		var khoa: Dictionary = e.get("khoa", {})
		var n: int = int(e.get("thu_tu", 0))
		t.eq(khoa.get("loi", ""), "truyen.t%d.loi" % n, "%s: khóa dịch theo 05 §9" % id)
		for m: Variant in e.get("nguon", []):
			t.check(nguon.has(m), "%s: mã nguồn %s có trong nguon" % [id, m])
		var loi: Dictionary = e.get("loi", {})
		var vi: String = str(loi.get("vi", ""))
		t.check(vi.split(" ", false).size() <= CHU_TOI_DA_TRANH, "%s: lời ≤ %d chữ (%d)" % [id, CHU_TOI_DA_TRANH, vi.split(" ", false).size()])
		# Số dòng: mọi tranh có lời (cả bản nháp), vi và en (05 §4.13).
		if font != null:
			for ngu: String in ["vi", "en"]:
				var s: Variant = loi.get(ngu)
				if s is String and not str(s).is_empty():
					var so_dong: int = _so_dong(font, str(s))
					t.check(so_dong <= DONG_TOI_DA, "%s: lời %s ≤ %d dòng %d px ở %d px (%d dòng)" % [id, ngu, DONG_TOI_DA, CO_CHU_LOI, RONG_LOI, so_dong])
		if id in TRANH_C1:
			t.check(nhan != "chua_doi_chieu", "%s: đã đối chiếu (tiêu chí M2 (6))" % id)
			var en: Variant = loi.get("en")
			t.check(en is String and not str(en).is_empty(), "%s: có lời tiếng Anh" % id)
			var ten: Dictionary = e.get("ten", {})
			t.check(ten.get("en") is String, "%s: có tên tiếng Anh" % id)
			if en is String and not vi.is_empty():
				t.check(float(str(en).length()) / float(vi.length()) <= TI_LE_EN_TOI_DA,
					"%s: bản en không dài hơn bản vi quá %d%%" % [id, roundi((TI_LE_EN_TOI_DA - 1.0) * 100.0)])
		var en_cam: Variant = loi.get("en")
		_kiem_chuoi_cam(t, id, vi + (" " + str(en_cam) if en_cam is String else ""))
	t.eq(ids, Array(TRANH), "đủ 16 tranh đúng thứ tự 03 §1.3 + docs/10 §8 + docs/11 §4")
	# Lời t2 theo kết quả đối chiếu (doi-chieu-lncq.md §3 dòng 9–10): Mạn Cầu, da phủ lên núi (không phải đảo).
	var t2: Dictionary = tranh[1] if tranh.size() > 1 else {}
	var loi2: String = str((t2.get("loi", {}) as Dictionary).get("vi", ""))
	t.check(loi2.contains("Mạn Cầu") and loi2.contains("núi") and not loi2.contains("đảo"), "t2: địa danh đúng nguồn")
	# Chương 3 (doi-chieu-lncq.md §9): cảnh Long Quân dùng trống đuổi Mộc Tinh không có trong nguồn → t6 mang sang_tao.
	var t6: Dictionary = tranh[5] if tranh.size() > 5 else {}
	t.eq(str(t6.get("nhan", "")), "sang_tao", "t6: nhãn sang_tao (nguồn: pháp sư thời Đinh dùng chiêng trống, không phải Long Quân)")
	# Lời kết (khóa ket, thẻ cuối của StoryViewer): đã ký, vi + en, ≤ 4 dòng như tranh, nguồn có trong nguon.
	var ket: Dictionary = d.get("ket", {}) if d.get("ket") is Dictionary else {}
	t.check(not ket.is_empty(), "truyen.json có lời kết (ket)")
	if not ket.is_empty():
		t.check(str(ket.get("nhan", "")) in NHAN and str(ket.get("nhan", "")) != "chua_doi_chieu", "ket: đã đối chiếu")
		var kl: Dictionary = ket.get("loi", {}) if ket.get("loi") is Dictionary else {}
		for ngu: String in ["vi", "en"]:
			var ks: Variant = kl.get(ngu)
			t.check(ks is String and not str(ks).is_empty(), "ket: có lời %s" % ngu)
			if font != null and ks is String:
				t.check(_so_dong(font, str(ks)) <= DONG_TOI_DA, "ket: lời %s ≤ %d dòng" % [ngu, DONG_TOI_DA])
			if ks is String:
				_kiem_chuoi_cam(t, "ket", str(ks))
		for m: Variant in ket.get("nguon", []):
			t.check(nguon.has(m), "ket: mã nguồn %s có trong nguon" % m)
	# 1.1.0 (story 009): chương 4 đã phát hành → câu "Còn tiếp" chỉ sang chương 4 có thật, không hứa một bản chưa có.
	t.check(str(ket.get("loi", {}).get("vi", "")).ends_with("Truyện còn tiếp ở chương 4: Phong Châu."), "ket: còn tiếp ở chương 4 (vi)")
	t.check(str(ket.get("loi", {}).get("en", "")).ends_with("Continued in Chapter 4: Phong Châu."), "ket: còn tiếp ở chương 4 (en)")
	# Lời kết chương 4 (ket_2, docs/10 §4 #10, §8): sang_tao, vi + en, ≤ 4 dòng, không hứa bản sau.
	var k2: Dictionary = d.get("ket_2", {}) if d.get("ket_2") is Dictionary else {}
	t.check(not k2.is_empty(), "truyen.json có ket_2")
	if not k2.is_empty():
		t.eq(str(k2.get("nhan", "")), "sang_tao", "ket_2: sang_tao")
		var l2: Dictionary = k2.get("loi", {}) if k2.get("loi") is Dictionary else {}
		for ngu: String in ["vi", "en"]:
			var s2: Variant = l2.get(ngu)
			t.check(s2 is String and not str(s2).is_empty(), "ket_2: có lời %s" % ngu)
			if s2 is String:
				t.check(not str(s2).contains("Còn tiếp") and not str(s2).contains("continued"), "ket_2: không hứa bản sau (%s)" % ngu)
				_kiem_chuoi_cam(t, "ket_2", str(s2))
				if font != null:
					t.check(_so_dong(font, str(s2)) <= DONG_TOI_DA, "ket_2: lời %s ≤ %d dòng" % [ngu, DONG_TOI_DA])
		for m: Variant in k2.get("nguon", []):
			t.check(nguon.has(m), "ket_2: mã nguồn %s có trong nguon" % m)
	# Nhãn chương 4 (docs/10 §4 #10).
	var want_nhan := {"t9_chia_con": "tuong_truyen", "t10_phong_chau": "tuong_truyen", "t11_ben_yen": "sang_tao", "t12_xam_minh": "tuong_truyen"}
	for x: Variant in tranh:
		var id2 := str((x as Dictionary).get("id", ""))
		if want_nhan.has(id2):
			t.eq(str((x as Dictionary).get("nhan", "")), want_nhan[id2], "%s: nhãn theo docs/10 §4 #10" % id2)
	return true


func test_thu_tich_chu(t: Object) -> bool:
	var d := _doc("res://assets/data/thu_tich.json")
	t.check(not d.is_empty(), "đọc được assets/data/thu_tich.json")
	if d.is_empty():
		return true
	var nguon: Dictionary = d.get("nguon", {})
	var nhom_ids: Array = []
	for g: Variant in d.get("nhom", []):
		nhom_ids.append(str((g as Dictionary).get("id", "")))
	t.eq(nhom_ids, Array(SO_TRANG_NHOM.keys()), "5 nhóm đúng thứ tự 04 §5.1")
	var trang: Array = d.get("trang", [])
	t.eq(trang.size(), 53, "Thư Tịch có 53 trang (30 + 11 chương 4 + 12 chương 5)")
	var dem: Dictionary = {}
	var thay: Dictionary = {}
	for x: Variant in trang:
		var e: Dictionary = x
		var id: String = e.get("id", "")
		t.check(not thay.has(id), "id trang không trùng: %s" % id)
		thay[id] = true
		var nh: String = e.get("nhom", "")
		dem[nh] = int(dem.get(nh, 0)) + 1
		var nhan: String = e.get("nhan", "")
		t.check(nhan in NHAN, "%s: nhãn hợp lệ" % id)
		t.check(e.get("mo_khi") is Dictionary and e.get("goi_y") is Dictionary, "%s: có mo_khi, goi_y" % id)
		for m: Variant in e.get("nguon", []):
			t.check(nguon.has(m) or str(m).begins_with("docs/"), "%s: mã nguồn %s có trong nguon" % [id, m])
		var chu: Variant = e.get("chu")
		if int(e.get("chuong", 0)) in [1, 2, 3, 4]:
			t.check(nhan != "chua_doi_chieu", "%s (chương %d): đã đối chiếu" % [id, int(e["chuong"])])
			t.check(chu is Dictionary, "%s (chương %d): có chữ" % [id, int(e["chuong"])])
		if chu is Dictionary:
			var vi: String = str((chu as Dictionary).get("vi", ""))
			var en: String = str((chu as Dictionary).get("en", ""))
			var so: int = _so_cau(vi)
			t.check(so >= 2 and so <= 4, "%s: 2–4 câu (%d)" % [id, so])
			t.check(not en.is_empty() and (e.get("ten") as Dictionary).get("en") is String, "%s: có bản tiếng Anh" % id)
			t.check(float(en.length()) / float(maxi(vi.length(), 1)) <= TI_LE_EN_TOI_DA, "%s: bản en không quá dài" % id)
			_kiem_chuoi_cam(t, id, vi + " " + en)
		else:
			t.eq(nhan, "chua_doi_chieu", "%s: chưa có chữ thì mang chua_doi_chieu" % id)
	for k: String in SO_TRANG_NHOM:
		t.eq(int(dem.get(k, 0)), int(SO_TRANG_NHOM[k]), "nhóm %s đủ số trang" % k)
	var md: Dictionary = d.get("mo_dau", {})
	var md_chu: Dictionary = md.get("chu", {}) if md.get("chu") is Dictionary else {}
	t.check(not str(md_chu.get("vi", "")).is_empty() and not str(md_chu.get("en", "")).is_empty(), "trang mở đầu có chữ vi + en")
	# Tranh mở trang (04 §5.1): t1 → Lạc Long Quân, t4 → Hồ Tây.
	var tr := _doc("res://assets/data/truyen.json")
	for x: Variant in tr.get("tranh", []):
		var mo: Variant = (x as Dictionary).get("mo_trang")
		if mo is String:
			t.check(thay.has(mo), "truyen.json mo_trang %s có trong thu_tich.json" % mo)
	return true
