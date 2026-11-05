extends RefCounted
## Hình tranh truyện (03 §1.3, 05 §4.13, 06 §5): cả 8 tranh đã có lời ký (t1–t8) phải có hình `assets/<hinh>` của truyen.json,
## 1024 × 768 px (256 × 192 logic ×4), đăng ký trong khung_hinh.json như t1 (ti_le 0,25, khung_px, lõi khac_go_hd), nhập giống t1
## (không nén mất mát, không mipmap). Sinh bằng tools/sinh_hinh/kgd_tranh.py (t3–t4: story 005; t5–t8: story 006).
## Lời kết (`ket`) không có hình (hinh = null, thẻ chữ của story_viewer).

const CO := Vector2i(1024, 768)
const CO_HINH: PackedStringArray = ["t1_len_bo", "t2_ba_khuc", "t3_hang_cao", "t4_dam_xac_cao", "t5_cay_quy", "t6_chieng_trong",
		"t7_day_dan", "t8_au_co", "t9_chia_con", "t10_phong_chau", "t11_ben_yen", "t12_xam_minh"]   # t9–t12: bản 1.1, kgd_tranh_c4.py
const MAU_IMPORT := "res://assets/tranh/t1_len_bo.png.import"
const KHOA_IMPORT: PackedStringArray = ["compress/mode", "mipmaps/generate", "process/fix_alpha_border", "detect_3d/compress_to"]


func _hang(path: String) -> Dictionary:
	var out := {}
	for dong in FileAccess.get_file_as_string(path).split("\n"):
		var i := dong.find("=")
		if i > 0:
			out[dong.substr(0, i)] = dong.substr(i + 1)
	return out


func test_tranh_t1_t8_co_hinh_dung_co_va_dang_ky(t: Object) -> bool:
	var truyen: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/truyen.json"))
	var khung: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/khung_hinh.json"))
	t.check(truyen is Dictionary and khung is Dictionary, "đọc được truyen.json và khung_hinh.json")
	if not (truyen is Dictionary and khung is Dictionary):
		return true
	var hinh := {}
	for e: Variant in (truyen as Dictionary).get("tranh", []):
		if e is Dictionary:
			hinh[str(e.get("id", ""))] = str(e.get("hinh", ""))
	t.check((truyen as Dictionary).get("ket", {}).get("hinh", "x") == null, "lời kết ket: hinh = null (thẻ chữ, không tranh)")
	var mau := _hang(MAU_IMPORT)
	for id: String in CO_HINH:
		var rel: String = hinh.get(id, "")
		t.eq(rel, "tranh/%s.png" % id, "%s: truyen.json trỏ tranh/<id>.png" % id)
		var p := "res://assets/" + rel
		var tex := load(p) as Texture2D if ResourceLoader.exists(p) else null
		t.check(tex != null, "%s: nạp được %s (đã --import)" % [id, p])
		if tex != null:
			t.eq(Vector2i(tex.get_width(), tex.get_height()), CO, "%s: 1024 × 768 px" % id)
		var k: Dictionary = (khung as Dictionary).get(rel, {})
		t.near(float(k.get("ti_le", 0.0)), 0.25, 1e-6, "%s: khung_hinh ti_le 0,25" % id)
		t.eq(k.get("khung_px", []), [1024.0, 768.0], "%s: khung_hinh khung_px" % id)
		t.eq(str(k.get("loi", "")), "khac_go_hd", "%s: lõi Khắc gỗ HD" % id)
		var imp := _hang(p + ".import")
		for key: String in KHOA_IMPORT:
			t.eq(imp.get(key, "?"), mau.get(key, "!"), "%s: .import %s giống t1" % [id, key])
	return true
