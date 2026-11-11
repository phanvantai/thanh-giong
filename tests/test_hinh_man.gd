extends RefCounted
## Test hình màn meta M2 (luồng D, phần Làng / meta / UI; docs/05 §4, 06 §0): tờ `assets/ui/man/*` + `nhan_vat/ong_lao_chai.png` có đủ,
## đúng cỡ khai trong khung_hinh.json, ≤ 2048 px (07 §10), Mặt Trống đủ 28 ô đúng 04 §3 (8 + 8 + 8 + 4, ô nằm trong mặt trống, không
## chồng nhau), mỗi ô có hình khắc phac_/khac_, nhà Làng nằm trong tờ cảnh và không chồng nhau, màn khởi động đúng cỡ splash.
## Sinh lại: python3 tools/sinh_hinh/kgd_man.py (xem thử: kgd_xem_man.py). Quy ước run_tests.gd: test_*(t), t.check / t.eq, trả true.

const KHUNG_JSON := "res://assets/khung_hinh.json"
const TO := ["ui/man/lang_nen.png", "ui/man/lang_nha.png", "ui/man/lang_bien.png", "ui/man/lang_dai.png", "ui/man/lang_o.png",
		"ui/man/man_nen.png", "ui/man/mat_trong.png", "ui/man/mat_trong_o.png", "ui/man/mat_trong_phu.png", "ui/man/lo_duc_nen.png",
		"ui/man/vu_khi_lon.png", "ui/man/lo_duc.png", "ui/man/cho.png", "ui/man/cho_ong_lao.png", "ui/man/ket_qua.png",
		"ui/man/hoi_sinh.png", "ui/man/chon_chuong.png", "ui/man/chon_chuong_them.png", "ui/man/chon_chuong_phu.png", "ui/man/thu_tich.png", "ui/man/khoi_dong.png",
		"ui/man/khoi_dong_trong.png", "nhan_vat/ong_lao_chai.png"]
## 04 §3: id theo vòng (ngoài → trong)
const MT_VONG := {
	1: ["mt_mau", "mt_cong", "mt_toc_danh", "mt_toc_chay", "mt_giap", "mt_hoi_phong", "mt_nhat_so", "mt_chi_mang"],
	2: ["mt_doi_the", "mt_khoi_dau", "mt_long_khi_dau", "mt_phuc_mieu", "mt_cho_re", "mt_sat_trum", "mt_rua_che", "mt_ne_sat"],
	3: ["mt_the_than", "mt_bon_the", "mt_rong_lau", "mt_mau_lon", "mt_cong_lon", "mt_hoi_trum_phu", "mt_tinh_anh_so", "mt_cho_them"],
	4: ["mt_long_mach", "mt_ngu_hanh", "mt_trong_ho_menh", "mt_long_huyet"],
}


func _khung() -> Dictionary:
	if not FileAccess.file_exists(KHUNG_JSON):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(KHUNG_JSON))
	return d if d is Dictionary else {}


func _anh(rel: String) -> Image:
	var p := ProjectSettings.globalize_path("res://assets/" + rel)
	if not FileAccess.file_exists(p):
		return null
	return Image.load_from_file(p)


## Mọi tờ có trên đĩa, có mục khung_hinh.json (ti_le HD), cỡ ảnh = cỡ khai (khung × cot/hang hoặc khung_px), ≤ 2048 px mỗi cạnh.
func test_to_man_du_va_dung_co(t: Object) -> bool:
	var k := _khung()
	t.check(not k.is_empty(), "khung_hinh.json đọc được")
	for rel: String in TO:
		var img := _anh(rel)
		t.check(img != null, "%s: thiếu (python3 tools/sinh_hinh/kgd_man.py)" % rel)
		t.check(k.has(rel), "%s: thiếu mục khung_hinh.json" % rel)
		if img == null or not k.has(rel):
			continue
		var e: Dictionary = k[rel]
		t.check(e.has("ti_le"), "%s: tờ HD phải có ti_le" % rel)
		t.check(img.get_width() <= 2048 and img.get_height() <= 2048 or rel.begins_with("ui/man/khoi_dong") or rel == "ui/man/lang_nen.png",
				"%s: %d × %d vượt 2048 px" % [rel, img.get_width(), img.get_height()])
		if e.has("cot") and e.has("khung_px") and e.has("hang"):
			var kp: Array = e["khung_px"]
			t.check(img.get_width() >= int(kp[0]) * int(e["cot"]) and img.get_height() >= int(kp[1]) * int(e["hang"]),
					"%s: tờ nhỏ hơn khung × cot/hang khai báo" % rel)
	# cảnh Làng / khởi động: cỡ cố định (cùng cỡ nen_phong; splash 1080 × 2400)
	var ln := _anh("ui/man/lang_nen.png")
	if ln != null:
		t.eq(Vector2i(ln.get_width(), ln.get_height()), Vector2i(1216, 2496), "lang_nen cùng cỡ nen_phong (304 × 624 logic ×4)")
	var kd := _anh("ui/man/khoi_dong.png")
	if kd != null:
		t.eq(Vector2i(kd.get_width(), kd.get_height()), Vector2i(1080, 2400), "khoi_dong 1080 × 2400")
	return true


## Mặt Trống: đủ 28 ô đúng vòng (8 + 8 + 8 + 4), tâm ô trong mặt trống, hai ô không chồng nhau; tờ ô có phac_ / khac_ cho mọi id và
## khung trạng thái; ô khắc (khac_) đặc hơn ô phác ở tâm (đã khắc = sáng màu đồng vàng, 04 §3).
func test_mat_trong_28_o(t: Object) -> bool:
	var k := _khung()
	if not k.has("ui/man/mat_trong.png"):
		t.check(false, "thiếu ui/man/mat_trong.png trong khung_hinh.json")
		return true
	var e: Dictionary = k["ui/man/mat_trong.png"]
	var o: Dictionary = e.get("o", {})
	t.eq(o.size(), 28, "Mặt Trống đủ 28 ô")
	var c := Vector2(512, 512)
	var r_o := float(e.get("ban_kinh_o_px", 46))
	var tam: Array[Vector2] = []
	for v: int in MT_VONG:
		for id: String in MT_VONG[v]:
			t.check(o.has(id), "Mặt Trống thiếu ô %s" % id)
			if not o.has(id):
				continue
			t.eq(int((o[id] as Dictionary)["vong"]), v, "%s ở vòng %d" % [id, v])
			var p: Array = (o[id] as Dictionary)["tam_px"]
			var q := Vector2(float(p[0]), float(p[1]))
			t.check(q.distance_to(c) + r_o <= 512.0, "%s: ô tràn khỏi mặt trống" % id)
			tam.append(q)
	for i in tam.size():
		for j in range(i + 1, tam.size()):
			t.check(tam[i].distance_to(tam[j]) >= 2.0 * r_o, "hai ô Mặt Trống chồng nhau (%s – %s)" % [tam[i], tam[j]])
	# review chéo M2: ô phải nằm TRONG dải vòng của nó (|tâm − c| ± r_o ⊂ dai_px) — trước đây ô vòng 4 (r 46 ở 128) tràn 82–174 > 90–168
	var vong: Dictionary = e.get("vong", {})
	for id: String in o:
		var od: Dictionary = o[id]
		# JSON của Godot trả mọi số là float (1 → 1.0): khoá vòng phải đổi qua int, str(1.0) = "1.0" không trùng khoá "1"
		var vk := str(int(od.get("vong", 0)))
		var vd: Dictionary = vong.get(vk, {})
		t.check(vd.has("dai_px"), "Mặt Trống: vòng %s thiếu dai_px" % vk)
		if not vd.has("dai_px"):
			continue
		var dai: Array = vd["dai_px"]
		var r_i := float(od.get("r_px", r_o))
		var p2: Array = od["tam_px"]
		var dc := Vector2(float(p2[0]), float(p2[1])).distance_to(c)
		t.check(dc - r_i >= float(dai[0]) - 1.0 and dc + r_i <= float(dai[1]) + 1.0,
				"%s: ô (r %.0f, %.0f–%.0f) tràn dải vòng %s–%s" % [id, r_i, dc - r_i, dc + r_i, str(dai[0]), str(dai[1])])
	var eo: Dictionary = k.get("ui/man/mat_trong_o.png", {})
	var tt: Array = eo.get("thu_tu", [])
	for s: String in ["khoa", "du_tien", "dang_chon", "cap_1", "cap_2", "cap_3"]:
		t.check(tt.has(s), "mat_trong_o thiếu khung %s" % s)
	var img := _anh("ui/man/mat_trong_o.png")
	for v: int in MT_VONG:
		for id: String in MT_VONG[v]:
			t.check(tt.has("phac_" + id) and tt.has("khac_" + id), "mat_trong_o thiếu hình %s" % id)
			if img == null or not tt.has("khac_" + id) or not tt.has("phac_" + id):
				continue
			var a_k := _alpha_tam(img, tt.find("khac_" + id), 8)
			var a_p := _alpha_tam(img, tt.find("phac_" + id), 8)
			t.check(a_k > a_p, "%s: ô đã khắc phải đặc hơn ô phác (%.2f ≤ %.2f)" % [id, a_k, a_p])
	return true


func _alpha_tam(img: Image, i: int, cot: int) -> float:
	var x0 := (i % cot) * 128
	var y0 := (i / cot) * 128
	var s := 0.0
	var n := 0
	for y in range(y0 + 34, y0 + 94, 6):
		for x in range(x0 + 34, x0 + 94, 6):
			s += img.get_pixel(x, y).a
			n += 1
	return s / maxf(1, n)


## Làng: 4 nhà (chon_chuong, mat_trong, lo_duc, thu_tich) nằm trong tờ cảnh, hộp chạm không chồng nhau, không lấn dải ô dưới (F đặt lưới),
## mỗi nhà đủ 3 vùng (mo / khoa / sang) nằm trong tờ lang_nha; chỗ Long Quân đứng trống (không trong hộp nhà nào).
func test_lang_nha(t: Object) -> bool:
	var k := _khung()
	var e: Dictionary = k.get("ui/man/lang_nha.png", {})
	var nen: Dictionary = k.get("ui/man/lang_nen.png", {})
	var nha: Dictionary = e.get("nha", {})
	t.eq(nha.size(), 4, "Làng có 4 nhà bấm được")
	var img := _anh("ui/man/lang_nha.png")
	var hop: Array[Rect2] = []
	var dai: Array = nen.get("dai_o_duoi_px", [0, 2112, 1216, 384])
	for ten: String in ["chon_chuong", "mat_trong", "lo_duc", "thu_tich"]:
		t.check(nha.has(ten), "Làng thiếu nhà %s" % ten)
		if not nha.has(ten):
			continue
		var m: Dictionary = nha[ten]
		for v: String in ["vung_mo_px", "vung_khoa_px", "vung_sang_px"]:
			var r: Array = m[v]
			t.check(img != null and int(r[0]) + int(r[2]) <= img.get_width() and int(r[1]) + int(r[3]) <= img.get_height(), "%s: %s ngoài tờ" % [ten, v])
		var c: Array = m["vung_cham_px"]
		var rc := Rect2(float(c[0]), float(c[1]), float(c[2]), float(c[3]))
		t.check(rc.position.x >= 0 and rc.end.x <= 1216 and rc.position.y >= 0, "%s: hộp chạm ngoài tờ cảnh" % ten)
		t.check(rc.end.y <= float(dai[1]) + 24.0, "%s: nhà lấn dải ô dưới của F" % ten)
		for r2 in hop:
			t.check(not rc.grow(-8).intersects(r2.grow(-8)), "%s: hộp chạm chồng nhà khác" % ten)
		hop.append(rc)
	var lq: Array = nen.get("lq_chan_px", [656, 2000])
	for r3 in hop:
		t.check(not r3.has_point(Vector2(float(lq[0]), float(lq[1]) - 40.0)), "chỗ Long Quân đứng nằm trong hộp một nhà")
	return true


## Chợ: mẹt 3 trạng thái + hình đủ món của lõi (ky_nang_quy, hoi_mau, doi_the, than_khi), thẻ giá + lời thoại; Ông Lão Chài 2 khung.
func test_cho_va_ong_lao(t: Object) -> bool:
	var k := _khung()
	var e: Dictionary = k.get("ui/man/cho.png", {})
	var tt: Array = e.get("thu_tu", [])
	for s: String in ["met", "met_het_tien", "met_da_mua", "ky_nang_quy", "hoi_mau", "doi_the", "than_khi"]:
		t.check(tt.has(s), "cho.png thiếu khung %s" % s)
	t.check((e.get("vung", {}) as Dictionary).has("the_gia") and (e.get("vung", {}) as Dictionary).has("bong_thoai"), "cho.png thiếu thẻ giá / lời thoại")
	var o: Dictionary = k.get("nhan_vat/ong_lao_chai.png", {})
	t.eq(int(o.get("cot", 0)), 2, "Ông Lão Chài 2 khung (06 §3.1)")
	var img := _anh("nhan_vat/ong_lao_chai.png")
	if img != null:
		# chân (chan_px) có hình ngay phía trên — không đặt lệch khung
		var ch: Array = o.get("chan_px", [128, 232])
		t.check(img.get_pixel(int(ch[0]), int(ch[1]) - 8).a > 0.5, "Ông Lão Chài: chân không có hình ngay trên chan_px")
	return true


## Review chéo M2: dải lụa nhóm của Thư Tịch (ui/man/thu_tich.png › vung.dai_<nhom>) phải đúng 5 nhóm `nhom[]` của assets/data/thu_tich.json
## (04 §5.1) — bản cũ truyen/trum/quai/ky_vat/dia_danh làm F không ánh xạ được.
func test_thu_tich_dai_khop_nhom(t: Object) -> bool:
	var k := _khung()
	var vung: Dictionary = (k.get("ui/man/thu_tich.png", {}) as Dictionary).get("vung", {})
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/thu_tich.json"))
	t.check(d is Dictionary, "assets/data/thu_tich.json đọc được")
	if not d is Dictionary:
		return true
	var nhom: PackedStringArray = []
	for n: Variant in (d as Dictionary).get("nhom", []) as Array:
		nhom.append(str((n as Dictionary).get("id", "")))
	t.check(nhom.size() == 5, "thu_tich.json có 5 nhóm")
	var dai: PackedStringArray = []
	for key: String in vung:
		if key.begins_with("dai_"):
			dai.append(key.trim_prefix("dai_"))
	for n: String in nhom:
		t.check(dai.has(n), "thu_tich.png thiếu dải dai_%s (nhóm của thu_tich.json)" % n)
	for n: String in dai:
		t.check(nhom.has(n), "thu_tich.png có dải dai_%s không thuộc nhóm nào của thu_tich.json" % n)
	return true
