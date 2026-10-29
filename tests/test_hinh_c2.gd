extends RefCounted
## Test hình chương 2 — Long Biên (đêm) của luồng D (M3, story 005): 5 quái + bóng giả Hồ Ly, trùm phụ Cáo Ba Đuôi, trùm Hồ Tinh chín đuôi
## (thân không xoay + chuỗi đuôi, hóa người, đuôi lửa cáo bản thật), Rìu Xéo (đạn xoay, tay cầm, biểu tượng, ô Lò Đúc). Kiểm hợp đồng
## khung_hinh.json mà view đọc (WorldView._info_for, ChainView._add_fox), cỡ khung logic khớp docs/03 §2.2 / §4, DẤU HIỆU BẢN THẬT (lửa cáo
## LUA_CAO chỉ có ở bản thật, còn đọc được ở 50% — luật Hồ Tinh của kiem_doc_duoc.py), và phần ChainView thuần hiển thị (nối đốt đuôi,
## tư thế, bản giả). Cỡ PNG / mipmap / chạm mép chung: tests/test_hinh_kg.gd (TO_D, CHUOI_D). Sinh lại: python3 tools/sinh_hinh/tat_ca.py --chi=D.

const KHUNG_JSON: String = "res://assets/khung_hinh.json"
const LUA_CAO := Color("#D8642E")      # tools/sinh_hinh/kg_mau.py LUA_CAO (06 §2 nhóm chương 2)
## docs/03 §2.2: id → [rộng, cao] khung logic
const QUAI_C2: Dictionary = {"cao_lua": [16, 12], "ma_troi": [12, 16], "doi_dem": [16, 12], "ho_ly": [16, 16], "yeu_binh": [16, 20]}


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


## Số px đặc (a > 0,5) gần màu c (khoảng cách RGB < 0,12 — LUA_CAO cách son 0,2+, cách nghệ 0,3+ theo RGB).
func _dem_mau(o: Image, c: Color, tol: float = 0.12) -> int:
	var n := 0
	for y in o.get_height():
		for x in o.get_width():
			var p := o.get_pixel(x, y)
			if p.a > 0.5 and Vector3(p.r - c.r, p.g - c.g, p.b - c.b).length() < tol:
				n += 1
	return n


func test_quai_c2_hop_dong(t: Object) -> bool:
	var k := _khung()
	var rules: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/quai.json"))
	var quai: Dictionary = {}
	if rules is Dictionary:
		for q: Variant in (rules as Dictionary).get("quai", []) as Array:
			quai[str((q as Dictionary).get("id", ""))] = q
	for id: String in QUAI_C2:
		var rel := "quai/c2_%s.png" % id
		var e: Dictionary = k.get(rel, {}) as Dictionary
		var img := _anh(rel)
		t.check(not e.is_empty() and img != null, "thiếu " + rel)
		if e.is_empty() or img == null:
			continue
		t.eq(_v2(e.get("khung")), _v2(QUAI_C2[id]), "%s: khung logic = docs/03 §2.2" % id)
		var co := _v2(e["khung_px"])
		var tam := _v2(e["tam_px"])
		t.eq(tam.x, co.x / 2, "%s: tam_px giữa khung theo chiều ngang (lật ngang không xô)" % id)
		t.eq(str(e.get("huong_ve", "")), "phai", "%s vẽ nhìn phải" % id)
		t.eq((e.get("mau_hat_hex", []) as Array).size(), 2, "%s: 2 màu hạt (nổ khi chết)" % id)
		var hc: Dictionary = e.get("hoat_canh", {}) as Dictionary
		t.check(hc.has("di") and hc.has("ra_don"), "%s: hoat_canh di + ra_don (view: windup/attack → ra_don)" % id)
		var cot := int(e["cot"])
		for i in cot:
			t.check(not _o(img, co, cot, i).is_invisible(), "%s khung %d rỗng" % [id, i])
		# hình to Q_TI (1,6) lần khung logic như chương 1 — đọc được ở 33% (chơi thử lượt 3)
		t.check(float(co.x) * 0.25 >= float((QUAI_C2[id] as Array)[0]) * 1.4, "%s: ô hình ≥ 1,4 × khung logic" % id)
		if e.has("neo_ban"):
			var np := _v2(e["neo_ban_px"])
			t.eq(np, tam + (_v2(e["neo_ban"]) - _v2(e["tam"])) * 4, "%s: neo_ban_px = tam_px + 4 × (neo_ban − tam)" % id)
			var rd: int = int((hc.get("ra_don", [0]) as Array)[0])
			var o := _o(img, co, cot, rd)
			var gan := false
			for dy in range(-12, 13):
				for dx in range(-12, 13):
					var q := np + Vector2i(dx, dy)
					if q.x >= 0 and q.y >= 0 and q.x < co.x and q.y < co.y and o.get_pixel(q.x, q.y).a > 0.1:
						gan = true
			t.check(gan, "%s: khung ra đòn có hình (miệng) ở neo bắn %s" % [id, str(np)])
		var ps: Dictionary = (quai.get(id, {}) as Dictionary).get("tham_so_ai", {}) as Dictionary
		if ps.has("tam"):
			t.eq(ps.get("tam"), e.get("tam"), "%s: tam logic khớp quai.json" % id)
		if ps.has("khung"):
			t.eq(ps.get("khung"), e.get("khung"), "%s: khung logic khớp quai.json" % id)
	t.check(bool((k.get("quai/c2_ma_troi.png", {}) as Dictionary).get("bay", false)), "Ma Trơi bay (không bóng chân)")
	t.check(bool((k.get("quai/c2_doi_dem.png", {}) as Dictionary).get("bay", false)), "Dơi Đêm bay")
	return true


## 03 §2.2: bản thật Hồ Ly có đốm lửa cáo nhấp 4 Hz ở chóp đuôi, bóng giả KHÔNG — đổi tờ không được xô hình (cùng khung/tâm/khung hình).
func test_ho_ly_that_gia(t: Object) -> bool:
	var k := _khung()
	var e: Dictionary = k.get("quai/c2_ho_ly.png", {}) as Dictionary
	var g: Dictionary = k.get("quai/c2_ho_ly_gia.png", {}) as Dictionary
	var a := _anh("quai/c2_ho_ly.png")
	var b := _anh("quai/c2_ho_ly_gia.png")
	t.check(not e.is_empty() and not g.is_empty() and a != null and b != null, "thiếu tờ Hồ Ly / bóng giả")
	if e.is_empty() or g.is_empty() or a == null or b == null:
		return true
	for key: String in ["khung_px", "tam_px", "chan_px", "cot", "hang", "hoat_canh", "fps_goi_y", "khung", "tam"]:
		t.eq(g.get(key), e.get(key), "bóng giả cùng %s với bản thật" % key)
	var di: Array = (e["hoat_canh"] as Dictionary)["di"]
	t.eq(di.size(), 4, "Hồ Ly đi 4 khung (bước × lửa nhấp)")
	t.eq(int((e["fps_goi_y"] as Dictionary)["di"]), 8, "fps 8 → lửa đổi 8 lần/s = nhấp 4 Hz")
	var co := _v2(e["khung_px"])
	var cot := int(e["cot"])
	var hinh_lua: Array[int] = []
	for i in cot:
		var nt := _dem_mau(_o(a, co, cot, i), LUA_CAO)
		var ng := _dem_mau(_o(b, co, cot, i), LUA_CAO)
		hinh_lua.append(nt)
		t.check(nt >= 120, "Hồ Ly thật khung %d: có lửa cáo (%d px LUA_CAO)" % [i, nt])
		t.eq(ng, 0, "Hồ Ly giả khung %d: không có lửa cáo" % i)
	t.check(hinh_lua[0] != hinh_lua[1], "lửa nhấp: khung 0 và 1 khác dáng lửa")
	return true


func test_trum_cao_hop_dong(t: Object) -> bool:
	var k := _khung()
	for rel: String in ["trum/cao_ba_duoi.png", "trum/ho_tinh.png"]:
		var e: Dictionary = k.get(rel, {}) as Dictionary
		var img := _anh(rel)
		t.check(not e.is_empty() and img != null, "thiếu " + rel)
		if e.is_empty() or img == null:
			continue
		t.eq(str(e.get("kieu", "")), "xoay", "%s: tờ một hướng" % rel)
		t.eq(str(e.get("kieu_than", "")), "cao", "%s: kieu_than cao (ChainView._add_fox)" % rel)
		var manh: Dictionary = e.get("manh", {}) as Dictionary
		var can: Array[String] = ["dau_ngam"]
		for v: Variant in (e.get("tu_the", {}) as Dictionary).values():
			if v is Array:
				for x: Variant in v as Array:
					can.append(str(x))
			else:
				can.append(str(v))
		for v: Variant in (e.get("duoi_manh", {}) as Dictionary).values():
			if v is Array:
				for x: Variant in v as Array:
					can.append(str(x))
			else:
				can.append(str(v))
		for ten: String in can:
			t.check(manh.has(ten), "%s: có mảnh %s (tu_the / duoi_manh trỏ tới)" % [rel, ten])
		t.eq(int(e.get("so_dot_duoi", 0)), 3, "%s: mỗi đuôi 3 đốt (03 §4)" % rel)
		t.check((e.get("neo_duoi_logic", []) as Array).size() == 2, "%s: neo_duoi_logic" % rel)
		# chóp bản thật có lửa cáo, chóp bản giả không
		var lua0 := _dem_mau(_manh(img, manh.get("duoi_chop_lua_0", manh["dau_ngam"]) as Dictionary), LUA_CAO)
		var gia := _dem_mau(_manh(img, manh.get("duoi_chop", manh["dau_ngam"]) as Dictionary), LUA_CAO)
		t.check(lua0 >= 150, "%s: chóp đuôi bản thật có lửa cáo (%d px)" % [rel, lua0])
		t.eq(gia, 0, "%s: chóp đuôi bản giả không lửa" % rel)
	var cb: Dictionary = k.get("trum/cao_ba_duoi.png", {}) as Dictionary
	t.eq(int(cb.get("so_duoi", 0)), 3, "Cáo Ba Đuôi: 3 đuôi")
	t.eq(_v2(cb.get("khung_dot_logic")), Vector2i(10, 10), "Cáo Ba Đuôi: đốt đuôi 10 × 10")
	var ht: Dictionary = k.get("trum/ho_tinh.png", {}) as Dictionary
	t.eq(int(ht.get("so_duoi", 0)), 9, "Hồ Tinh: 9 đuôi")
	t.eq(_v2(ht.get("khung_than_logic")), Vector2i(64, 48), "Hồ Tinh: thân 64 × 48")
	t.eq(_v2(ht.get("khung_dot_logic")), Vector2i(12, 12), "Hồ Tinh: đốt đuôi 12 × 12")
	var than := _v2(((ht.get("manh", {}) as Dictionary).get("than_di_a", {"khung": [0, 0]}) as Dictionary)["khung"])
	t.check(float(than.x) * 0.25 >= 64.0, "Hồ Tinh: thân rộng ≥ 64 logic (%.0f)" % (float(than.x) * 0.25))
	return true


## 03 §4.3 D / 08 M3 (3): chỉ bản thật lộ đuôi lửa cáo (3 lưỡi LUA_CAO, viền trắng điệp 1 px, nhấp 3 Hz) — còn ≥ 2 px màu lửa cáo ở 50%
## (luật Hồ Tinh của kiem_doc_duoc.py); bóng người (dùng cho cả bản giả) không có px lửa nào.
func test_ho_tinh_hoa_nguoi(t: Object) -> bool:
	var k := _khung()
	var e: Dictionary = k.get("trum/ho_tinh.png", {}) as Dictionary
	var img := _anh("trum/ho_tinh.png")
	if e.is_empty() or img == null:
		t.check(false, "thiếu trum/ho_tinh.png")
		return true
	var manh: Dictionary = e["manh"]
	var ng: Dictionary = e.get("nguoi", {}) as Dictionary
	t.eq(_v2(ng.get("khung", [0, 0])), Vector2i(16, 24), "bóng người khung 16 × 24 (06 §3.4)")
	var fl: Array = ng.get("lua_lung", [])
	t.eq(fl.size(), 3, "đuôi lửa 3 khung nhấp")
	t.eq(int(ng.get("lua_hz", 0)), 3, "nhấp 3 Hz")
	t.check((ng.get("neo_lua_lung", []) as Array).size() == 2, "neo_lua_lung (logic, so với tâm người)")
	for ten: String in ["nguoi_a", "nguoi_b"]:
		t.check(manh.has(ten), "có mảnh " + ten)
		if manh.has(ten):
			t.eq(_dem_mau(_manh(img, manh[ten]), LUA_CAO), 0, "%s: bóng người không có lửa (bản giả dùng đúng mảnh này)" % ten)
	for ten: Variant in fl:
		var m: Dictionary = manh.get(str(ten), {}) as Dictionary
		t.check(not m.is_empty(), "có mảnh %s" % str(ten))
		if m.is_empty():
			continue
		var o := _manh(img, m)
		t.check(_dem_mau(o, LUA_CAO) >= 400, "%s: lửa cáo đủ lớn (%d px)" % [str(ten), _dem_mau(o, LUA_CAO)])
		t.check(_dem_mau(o, Color("#FAF4E4"), 0.06) >= 150, "%s: có viền trắng điệp" % str(ten))
		var nho := o.duplicate() as Image
		nho.resize(maxi(1, o.get_width() / 2), maxi(1, o.get_height() / 2), Image.INTERPOLATE_BILINEAR)
		t.check(_dem_mau(nho, LUA_CAO, 0.14) >= 2, "%s: còn ≥ 2 px lửa cáo ở 50%%" % str(ten))
	return true


func test_riu_xeo(t: Object) -> bool:
	var k := _khung()
	var d: Dictionary = k.get("dan/riu.png", {}) as Dictionary
	var img := _anh("dan/riu.png")
	t.check(not d.is_empty() and img != null, "thiếu dan/riu.png")
	if not d.is_empty() and img != null:
		var co := _v2(d["khung_px"])
		t.eq(int(d.get("so_khung", 0)), 8, "rìu bay 8 khung xoay")
		t.eq(img.get_size(), Vector2i(co.x * 8, co.y), "tờ 8 × 1")
		for i in 8:
			t.check(not _o(img, co, 8, i).is_invisible(), "rìu khung %d rỗng" % i)
	var tay: Dictionary = k.get("nhan_vat/vu_khi_tay.png", {}) as Dictionary
	t.eq((tay.get("vu_khi", []) as Array).slice(0, 3), ["lao_dong", "no_dong", "riu_xeo"], "vu_khi_tay: hàng 2 = riu_xeo (hàng 0–1 giữ nguyên; M4 thêm hàng cuối)")
	t.check(int(tay.get("hang", 0)) >= 3, "vu_khi_tay ≥ 3 hàng")
	var nho: Dictionary = k.get("ui/bieu_tuong_vu_khi.png", {}) as Dictionary
	t.check((nho.get("thu_tu", []) as Array).has("riu_xeo"), "biểu tượng vũ khí có riu_xeo")
	t.eq((nho.get("thu_tu", []) as Array).find("lao_dong"), 0, "biểu tượng lao_dong vẫn ô 0")
	var lon: Dictionary = k.get("ui/man/vu_khi_lon.png", {}) as Dictionary
	t.check((lon.get("thu_tu", []) as Array).has("riu_xeo_mo"), "Lò Đúc có ô riu_xeo_mo")
	return true


## ChainView (thuần hiển thị): đốt đuôi nối về cha theo id `duoi_<k>_<j>` (đốt 1 → thân) hoặc theo thứ tự; tư thế theo AI `hinh`/vars/anim;
## bản giả theo vars.gia hoặc kind `_gia`.
func test_chain_view_cao(t: Object) -> bool:
	var c := Chain.new()
	c.add_part("than", "chinh", 14.0, 1.0, 0.0, 0.0)
	for kk in range(1, 3):
		for j in range(1, 4):
			c.add_part("duoi_%d_%d" % [kk, j], "duoi", 4.0, 1.0, 0.0, 9.0)
	c.main_index = 0
	t.eq(ChainView.fox_tail_link(c, 1, 3), Vector2i(1, 0), "duoi_1_1 → cha là thân")
	t.eq(ChainView.fox_tail_link(c, 3, 3), Vector2i(3, 2), "duoi_1_3 → cha duoi_1_2")
	t.eq(ChainView.fox_tail_link(c, 4, 3), Vector2i(1, 0), "duoi_2_1 → cha là thân (không nối vào chóp đuôi 1)")
	var c2 := Chain.make(7, Vector2.ZERO, Vector2.LEFT, 9.0, 4.0)
	t.eq(ChainView.fox_tail_link(c2, 4, 3), Vector2i(1, 0), "không có id: đốt 4 = đốt 1 đuôi 2 → thân")
	t.eq(ChainView.fox_tail_link(c2, 6, 3), Vector2i(3, 5), "không có id: đốt 6 = chóp đuôi 2")
	var e := Enemy.new()
	e.kind = "ho_tinh"
	t.eq(ChainView.fox_pose(e), "di", "mặc định: di")
	e.anim = "windup"
	t.eq(ChainView.fox_pose(e), "vo", "windup → vo")
	e.vars = {"hinh": "nguoi"}
	t.eq(ChainView.fox_pose(e), "nguoi", "vars.hinh thắng anim")
	t.check(not ChainView.is_decoy(e), "bản thật")
	e.vars["gia"] = true
	t.check(ChainView.is_decoy(e), "vars.gia → bản giả")
	var g := Enemy.new()
	g.kind = "cao_ba_duoi_gia"
	t.check(ChainView.is_decoy(g), "kind _gia → bản giả")
	return true
