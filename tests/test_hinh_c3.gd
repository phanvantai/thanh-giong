extends RefCounted
## Test hình chương 3 — Rừng Thiêng của luồng D (M4, story 006): 5 quái + Mầm Gỗ (Rễ Quỷ thêm khung chui), trùm phụ Rết Tinh (chuỗi:
## chân bước, đốt nháy, đầu ngẩng, ụ đất khi chui), trùm Mộc Tinh (thân phẳng theo tư thế, cành, giáp vỡ, rễ trồi), trống đồng trên giá
## (4 trạng thái), dùi trống, Long Châu (đạn xoáy, tay cầm, biểu tượng, ô Lò Đúc). Kiểm hợp đồng khung_hinh.json mà view đọc
## (WorldView._info_for / drum_state, ChainView._add_centipede / _add_tree, BulletView ngọc), cỡ khung logic khớp docs/03 §2.3 / §5, và
## phần view thuần hiển thị. Cỡ PNG / mipmap / chạm mép chung: tests/test_hinh_kg.gd (TO_D, CHUOI_D). Sinh lại: python3 tools/sinh_hinh/tat_ca.py --chi=D.

const KHUNG_JSON: String = "res://assets/khung_hinh.json"
const SON := Color("#BE3A26")
const NGHE := Color("#E7A321")
const GIAY_TOI := Color("#D9C9A3")
const DAN_A := Color("#FF3C8E")
const DAN_B := Color("#B8FF2E")
## docs/03 §2.3: id → [rộng, cao] khung logic
const QUAI_C3: Dictionary = {"nam_doc": [16, 16], "re_quy": [16, 16], "ong_vo_ve": [10, 10], "khi_nem": [16, 16], "moc_nhan": [24, 24],
	"mam_go": [12, 12]}


func _khung() -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(KHUNG_JSON)) if FileAccess.file_exists(KHUNG_JSON) else null
	return v as Dictionary if v is Dictionary else {}


func _anh(rel: String) -> Image:
	var p: String = ProjectSettings.globalize_path("res://assets/" + rel)
	if not FileAccess.file_exists(p):
		return null
	var img := Image.load_from_file(p)
	if img != null:
		img.convert(Image.FORMAT_RGBA8)
	return img


func _v2(a: Variant) -> Vector2i:
	return Vector2i(int((a as Array)[0]), int((a as Array)[1]))


func _o(img: Image, co: Vector2i, cot: int, i: int) -> Image:
	return img.get_region(Rect2i((i % cot) * co.x, (i / cot) * co.y, co.x, co.y))


func _manh(img: Image, m: Dictionary) -> Image:
	var co := _v2(m["khung"])
	return img.get_region(Rect2i(int(m["x"]), int(m["y"]), co.x, co.y))


## Số px đặc (a > 0,5) gần màu c (khoảng cách RGB < tol).
func _dem_mau(o: Image, c: Color, tol: float = 0.12) -> int:
	var n := 0
	for y in o.get_height():
		for x in o.get_width():
			var p := o.get_pixel(x, y)
			if p.a > 0.5 and Vector3(p.r - c.r, p.g - c.g, p.b - c.b).length() < tol:
				n += 1
	return n


func _sang_tb(o: Image) -> float:
	var s := 0.0
	var n := 0
	for y in o.get_height():
		for x in o.get_width():
			var p := o.get_pixel(x, y)
			if p.a > 0.5:
				s += p.get_luminance()
				n += 1
	return s / float(maxi(1, n))


func test_quai_c3_hop_dong(t: Object) -> bool:
	var k := _khung()
	var rules: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/quai.json"))
	var quai: Dictionary = {}
	if rules is Dictionary:
		for q: Variant in (rules as Dictionary).get("quai", []) as Array:
			quai[str((q as Dictionary).get("id", ""))] = q
	for id: String in QUAI_C3:
		var rel := "quai/c3_%s.png" % id
		var e: Dictionary = k.get(rel, {}) as Dictionary
		var img := _anh(rel)
		t.check(not e.is_empty() and img != null, "thiếu " + rel)
		if e.is_empty() or img == null:
			continue
		t.eq(_v2(e.get("khung")), _v2(QUAI_C3[id]), "%s: khung logic = docs/03 §2.3" % id)
		var co := _v2(e["khung_px"])
		t.eq(_v2(e["tam_px"]).x, co.x / 2, "%s: tam_px giữa khung theo chiều ngang (lật ngang không xô)" % id)
		t.eq(str(e.get("huong_ve", "")), "phai", "%s vẽ nhìn phải" % id)
		t.eq((e.get("mau_hat_hex", []) as Array).size(), 2, "%s: 2 màu hạt (nổ khi chết)" % id)
		var hc: Dictionary = e.get("hoat_canh", {}) as Dictionary
		t.check(hc.has("di"), "%s: hoat_canh di" % id)
		if id != "mam_go":
			t.check(hc.has("ra_don"), "%s: hoat_canh ra_don (view: windup/attack → ra_don)" % id)
		var cot := int(e["cot"])
		for i in cot:
			var o := _o(img, co, cot, i)
			t.check(not o.is_invisible(), "%s khung %d rỗng" % [id, i])
			t.eq(_dem_mau(o, DAN_A, 0.1) + _dem_mau(o, DAN_B, 0.1), 0, "%s khung %d: không màu lõi đạn địch (06 §2)" % [id, i])
		t.check(float(co.x) * 0.25 >= float((QUAI_C3[id] as Array)[0]) * 1.4, "%s: ô hình ≥ 1,4 × khung logic" % id)
		if e.has("neo_ban"):
			t.eq(_v2(e["neo_ban_px"]), _v2(e["tam_px"]) + (_v2(e["neo_ban"]) - _v2(e["tam"])) * 4, "%s: neo_ban_px = tam_px + 4 × (neo_ban − tam)" % id)
		var ps: Dictionary = (quai.get(id, {}) as Dictionary).get("tham_so_ai", {}) as Dictionary
		if ps.has("tam"):
			t.eq(ps.get("tam"), e.get("tam"), "%s: tam logic khớp quai.json" % id)
		if ps.has("khung"):
			t.eq(ps.get("khung"), e.get("khung"), "%s: khung logic khớp quai.json" % id)
	t.check(bool((k.get("quai/c3_ong_vo_ve.png", {}) as Dictionary).get("bay", false)), "Ong Vò Vẽ bay (bóng hạ thấp)")
	# Rễ Quỷ (03 §2.3 "thêm 1 khung chui"): khung chui thấp hơn hẳn khung đứng (chỉ ụ đất + chóp rễ)
	var rq: Dictionary = k.get("quai/c3_re_quy.png", {}) as Dictionary
	var ri := _anh("quai/c3_re_quy.png")
	if not rq.is_empty() and ri != null:
		var hc2: Dictionary = rq["hoat_canh"]
		t.check(hc2.has("chui"), "Rễ Quỷ: hoat_canh chui")
		var co2 := _v2(rq["khung_px"])
		var chui := _o(ri, co2, int(rq["cot"]), int((hc2.get("chui", [3]) as Array)[0])).get_used_rect()
		var dung := _o(ri, co2, int(rq["cot"]), 0).get_used_rect()
		t.check(chui.size.y * 2 < dung.size.y, "Rễ Quỷ: khung chui thấp (%d) < ½ khung đứng (%d)" % [chui.size.y, dung.size.y])
	return true


func test_ret_tinh_hop_dong(t: Object) -> bool:
	var k := _khung()
	var e: Dictionary = k.get("trum/ret_tinh.png", {}) as Dictionary
	var img := _anh("trum/ret_tinh.png")
	t.check(not e.is_empty() and img != null, "thiếu trum/ret_tinh.png")
	if e.is_empty() or img == null:
		return true
	t.eq(str(e.get("kieu", "")), "xoay", "Rết Tinh: tờ một hướng")
	t.eq(str(e.get("kieu_than", "")), "ret", "Rết Tinh: kieu_than ret (ChainView._add_centipede)")
	t.eq(str(e.get("lan", "")), "dat", "Rết Tinh chui ĐẤT (không bóng nước)")
	var manh: Dictionary = e["manh"]
	var can: Array[String] = ["dau_ngam", "duoi", "u_dat", str((e.get("nhay", {}) as Dictionary).get("manh", ""))]
	for v: Variant in (e.get("tu_the", {}) as Dictionary).values():
		can.append(str(v))
	for v: Variant in ((e.get("chan", {}) as Dictionary).get("manh", []) as Array):
		can.append(str(v))
	for ten: String in can:
		t.check(manh.has(ten), "Rết Tinh: có mảnh %s" % ten)
	t.eq(((e.get("chan", {}) as Dictionary).get("manh", []) as Array).size(), 2, "Rết Tinh: 2 nhịp chân (06 §3.4 'đốt 2 khung chân')")
	t.eq(_v2(e.get("khung_dau_logic")), Vector2i(24, 24), "Rết Tinh: đầu 24 × 24 (03 §5.2)")
	t.eq(_v2(e.get("khung_dot_logic")), Vector2i(14, 14), "Rết Tinh: đốt 14 × 14 (03 §5.2)")
	# đốt nháy đọc được: mai son, nhiều son hơn hẳn đốt thường
	if manh.has("dot_bao") and manh.has("dot_a"):
		var a := _dem_mau(_manh(img, manh["dot_a"]), SON, 0.14)
		var b := _dem_mau(_manh(img, manh["dot_bao"]), SON, 0.14)
		t.check(b > a * 2, "đốt nháy nhiều son hơn ×2 đốt thường (%d so với %d)" % [b, a])
	# hb gợi ý khớp dữ liệu B
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/trum/ret_tinh.json")) \
		if FileAccess.file_exists("res://assets/data/trum/ret_tinh.json") else null
	if d is Dictionary:
		var parts: Array = (d as Dictionary).get("manh", [])
		var bk: Dictionary = e.get("ban_kinh_goi_y", {})
		if parts.size() >= 2:
			t.eq(float(bk.get("dau", 0)), float((parts[0] as Dictionary).get("hb", -1)), "Rết Tinh: hb đầu khớp ret_tinh.json")
			t.eq(float(bk.get("dot", 0)), float((parts[1] as Dictionary).get("hb", -1)), "Rết Tinh: hb đốt khớp ret_tinh.json")
			t.eq(int(e.get("so_dot", 0)), parts.size() - 1, "Rết Tinh: số đốt khớp ret_tinh.json")
	return true


func test_moc_tinh_hop_dong(t: Object) -> bool:
	var k := _khung()
	var e: Dictionary = k.get("trum/moc_tinh.png", {}) as Dictionary
	var img := _anh("trum/moc_tinh.png")
	t.check(not e.is_empty() and img != null, "thiếu trum/moc_tinh.png")
	if e.is_empty() or img == null:
		return true
	t.eq(str(e.get("kieu_than", "")), "cay", "Mộc Tinh: kieu_than cay (ChainView._add_tree)")
	var manh: Dictionary = e["manh"]
	var tt: Dictionary = e.get("tu_the", {})
	# mọi tư thế MocTinhAI.hinh có mảnh (src/core/boss/moc_tinh.gd: dung | rung_tan | quet | nho_goc | chay | choang) + bỏ chạy
	for pose: String in ["dung", "rung_tan", "quet", "nho_goc", "chay", "choang", "bo_chay"]:
		t.check(tt.has(pose), "Mộc Tinh: tu_the có %s" % pose)
		var v: Variant = tt.get(pose, "")
		var ds: Array = v if v is Array else [v]
		for ten: Variant in ds:
			t.check(manh.has(str(ten)), "Mộc Tinh: có mảnh %s (tu_the.%s)" % [str(ten), pose])
	for j in range(1, 5):
		t.check(manh.has(str((e.get("canh_manh", {}) as Dictionary).get(str(j), ""))), "Mộc Tinh: có đốt cành %d" % j)
	for ten: String in ["giap_vo", "dau_ngam", "re_0", "re_1", "re_2", "manh_vo_0"]:
		t.check(manh.has(ten), "Mộc Tinh: có mảnh %s" % ten)
	t.eq(_v2(e.get("khung_than_logic")), Vector2i(96, 96), "Mộc Tinh: thân 96 × 96 (06 §3.4)")
	var than := _v2((manh.get("than_dung_a", {"khung": [0, 0]}) as Dictionary)["khung"])
	t.check(float(than.x) * 0.25 >= 96.0, "Mộc Tinh: thân vẽ rộng ≥ 96 logic (%.0f)" % (float(than.x) * 0.25))
	# hai khung mắt khác nhau (06 §3.4 "mắt 2 khung"), giáp vỡ lộ lõi gỗ giấy ố + nhựa son
	if manh.has("than_dung_a") and manh.has("than_dung_b"):
		var a := _manh(img, manh["than_dung_a"])
		var b := _manh(img, manh["than_dung_b"])
		t.check(a.get_size() == b.get_size() and a.get_data() != b.get_data(), "Mộc Tinh: dung_a ≠ dung_b (chớp mắt)")
	if manh.has("giap_vo"):
		var g := _manh(img, manh["giap_vo"])
		t.check(_dem_mau(g, GIAY_TOI, 0.15) >= 400, "giáp vỡ: lõi gỗ giấy ố đủ lớn (bản màu in có vân giấy — dung sai 0,15)")
		t.check(_dem_mau(g, SON, 0.14) >= 40, "giáp vỡ: nhựa son")
	# thân cây đúng một chỗ ở mọi tư thế → giap_vo chồng khít: tâm (tam) mọi mảnh thân cách mép trên ô như nhau ± tán / rễ
	var tam0 := _v2((manh.get("than_dung_a", {"tam": [0, 0]}) as Dictionary)["tam"])
	for ten: String in manh:
		if ten.begins_with("than_"):
			var m: Dictionary = manh[ten]
			t.check(_v2(m["tam"]).x >= 200 and _v2(m["khung"]).x - _v2(m["tam"]).x >= 200, "%s: thân ở giữa ô (tam %s)" % [ten, str(_v2(m["tam"]))])
	t.check(tam0 != Vector2i.ZERO, "Mộc Tinh: than_dung_a có tam")
	return true


func test_trong_dong(t: Object) -> bool:
	var k := _khung()
	var e: Dictionary = k.get("vat_the/trong_dong.png", {}) as Dictionary
	var img := _anh("vat_the/trong_dong.png")
	t.check(not e.is_empty() and img != null, "thiếu vat_the/trong_dong.png")
	if e.is_empty() or img == null:
		return true
	var hc: Dictionary = e["hoat_canh"]
	for s: String in ["tat", "sang", "rung", "nghi"]:
		t.check(hc.has(s), "trống: trạng thái %s" % s)
	t.check((e.get("chan_px", []) as Array).size() == 2, "trống: chan_px (WorldView._add_prop đặt gốc)")
	var co := _v2(e["khung_px"])
	var cot := int(e["cot"])
	var tat := _o(img, co, cot, int((hc["tat"] as Array)[0]))
	var sang := _o(img, co, cot, int((hc["sang"] as Array)[0]))
	var nghi := _o(img, co, cot, int((hc["nghi"] as Array)[0]))
	t.check(_dem_mau(sang, NGHE, 0.12) > _dem_mau(tat, NGHE, 0.12) + 1500, "trống sáng: đồng nghệ sáng hơn hẳn trống tắt")
	t.check(_sang_tb(nghi) < _sang_tb(tat) - 0.05, "trống nghỉ tối hơn trống tắt (không đánh được)")
	var dui: Dictionary = k.get("nhan_vat/dui_trong.png", {}) as Dictionary
	t.eq(int(dui.get("cot", 0)), 2, "dùi: 2 khung (giơ, gõ)")
	t.eq((dui.get("neo_cam", []) as Array).size(), 2, "dùi: neo_cam mỗi khung")
	return true


func test_long_chau(t: Object) -> bool:
	var k := _khung()
	var d: Dictionary = k.get("dan/long_chau.png", {}) as Dictionary
	var img := _anh("dan/long_chau.png")
	t.check(not d.is_empty() and img != null, "thiếu dan/long_chau.png")
	if not d.is_empty() and img != null:
		var co := _v2(d["khung_px"])
		var n := int(d.get("so_khung", 0))
		t.eq(n, 4, "Long Châu bay 4 khung xoáy")
		t.eq(img.get_size(), Vector2i(co.x * n, co.y), "tờ 4 × 1")
		for i in n:
			var o := _o(img, co, n, i)
			t.check(not o.is_invisible(), "Long Châu khung %d rỗng" % i)
			t.eq(_dem_mau(o, DAN_A, 0.1) + _dem_mau(o, DAN_B, 0.1), 0, "Long Châu khung %d: không màu lõi đạn địch" % i)
	var tay: Dictionary = k.get("nhan_vat/vu_khi_tay.png", {}) as Dictionary
	t.eq(tay.get("vu_khi", []), ["lao_dong", "no_dong", "riu_xeo", "long_chau"], "vu_khi_tay: hàng 3 = long_chau (hàng 0–2 giữ nguyên)")
	t.eq(int(tay.get("hang", 0)), 4, "vu_khi_tay 4 hàng")
	var nho: Dictionary = k.get("ui/bieu_tuong_vu_khi.png", {}) as Dictionary
	t.check((nho.get("thu_tu", []) as Array).has("long_chau"), "biểu tượng vũ khí có long_chau")
	t.eq((nho.get("thu_tu", []) as Array).find("lao_dong"), 0, "biểu tượng lao_dong vẫn ô 0")
	var lon: Dictionary = k.get("ui/man/vu_khi_lon.png", {}) as Dictionary
	t.check((lon.get("thu_tu", []) as Array).has("long_chau_mo"), "Lò Đúc có ô long_chau_mo")
	return true


## ChainView (thuần hiển thị) — Rết Tinh: đầu ngẩng theo AI / anim, chân bước theo quãng, đốt nháy xen; Mộc Tinh: cành nối về cha theo id,
## tư thế theo AI / Choáng, khung thân chạy cả khi đứng yên.
func test_chain_view_c3(t: Object) -> bool:
	var meta := {"chan": {"manh": ["dot_a", "dot_b"], "buoc_px": 6.0}, "nhay": {"manh": "dot_bao", "hz": 8}}
	t.eq(ChainView.centipede_segment(meta, 3, 0.0, 0.0, PackedInt32Array()), "dot_b", "đốt 3, quãng 0 → nhịp (0 + 3) % 2 = dot_b")
	t.eq(ChainView.centipede_segment(meta, 3, 6.0, 0.0, PackedInt32Array()), "dot_a", "bò thêm một bước 6 px → đổi chân")
	t.eq(ChainView.centipede_segment(meta, 9, 0.0, 0.0, PackedInt32Array([9, 10])), "dot_bao", "đốt trong flash_parts, nửa chu kỳ sáng → dot_bao")
	t.eq(ChainView.centipede_segment(meta, 9, 0.0, 1.0 / 16.0 + 0.001, PackedInt32Array([9, 10])), "dot_b", "nửa chu kỳ tối → đốt thường")
	var e := Enemy.new()
	e.kind = "ret_tinh"
	var tt := {"bo": "dau_ngam", "ngang": "dau_ha"}
	t.eq(ChainView.centipede_head(e, tt), "dau_ngam", "mặc định: dau_ngam")
	e.anim = "windup"
	t.eq(ChainView.centipede_head(e, tt), "dau_ha", "windup → dau_ha")
	var c := Chain.new()
	c.add_part("than", "chinh", 34.0, 1.0, 0.0, 0.0)
	for side: String in ["trai", "phai"]:
		for j in range(1, 5):
			c.add_part("canh_%s_%d" % [side, j], "canh", 7.0, 0.5, 0.0, 14.0)
	c.main_index = 0
	t.eq(ChainView.tree_branch_link(c, 1), Vector2i(1, 0), "canh_trai_1 → cha là thân")
	t.eq(ChainView.tree_branch_link(c, 4), Vector2i(4, 3), "canh_trai_4 → cha canh_trai_3")
	t.eq(ChainView.tree_branch_link(c, 5), Vector2i(1, 0), "canh_phai_1 → cha là thân (không nối vào ngọn cành trái)")
	var m := Enemy.new()
	m.kind = "moc_tinh"
	t.eq(ChainView.tree_pose(m), "dung", "không AI: dung")
	var ttc := {"dung": ["a", "a", "a", "b"], "choang": "c"}
	t.eq(ChainView.tree_body_piece(ttc, "dung", 0.0, 4.0), "a", "dung khung 0")
	t.eq(ChainView.tree_body_piece(ttc, "dung", 0.76, 4.0), "b", "dung chạy cả khi đứng yên: t 0,76 × 4 fps → khung 3 (nheo)")
	t.eq(ChainView.tree_body_piece(ttc, "la", 0.0, 4.0), "a", "tư thế lạ → dung")
	return true


class _TrongGia:
	extends RefCounted
	var drum_cells: Array[Vector2i] = [Vector2i(3, 12), Vector2i(12, 12)]
	var drum_until: PackedInt32Array = PackedInt32Array([0, 0])
	var swing_drum: int = -1
	var swing_steps: int = 0
	var ready: bool = true
	var lit: Array[bool] = [false, false]

	func drums_ready(_w: World) -> bool:
		return ready

	func drum_lit(i: int, _w: World) -> bool:
		return lit[i]


## WorldView.drum_state (thuần): tat / sang / rung (vừa vung dùi vào đúng trống) / nghi (nghỉ sau phá giáp).
func test_drum_state(t: Object) -> bool:
	var a := _TrongGia.new()
	t.eq(WorldView.drum_state(null, null, Vector2i(3, 12)), "tat", "không có trùm → tat")
	t.eq(WorldView.drum_state(a, null, Vector2i(3, 12)), "tat", "chưa đánh → tat")
	a.lit[0] = true
	t.eq(WorldView.drum_state(a, null, Vector2i(3, 12)), "sang", "đã đánh → sang")
	t.eq(WorldView.drum_state(a, null, Vector2i(12, 12)), "tat", "trống kia vẫn tắt")
	a.swing_drum = 0
	a.swing_steps = 3
	t.eq(WorldView.drum_state(a, null, Vector2i(3, 12)), "rung", "đang vung dùi vào trống 0 → rung")
	a.ready = false
	t.eq(WorldView.drum_state(a, null, Vector2i(3, 12)), "nghi", "nghỉ 10 s / đang phá giáp → nghi")
	return true
