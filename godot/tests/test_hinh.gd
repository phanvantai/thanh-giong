extends RefCounted
## Test hình (luồng D): mọi tờ sprite trong assets/khung_hinh.json nạp được và đúng kích thước khung,
## bang_mau.png đúng 32 màu theo thứ tự 06 §2, chỉ số khung/ô và điểm neo trong khung_hinh.json nằm trong tờ,
## vùng bóng nằm trong ảnh, phông Be Vietnam Pro + phông số đủ ký tự, màu đạn dành riêng (tools/kiem_mau.py, 06 §2).
## Quy ước tests/run_tests.gd: hàm test_*(t) gọi t.check / t.eq, trả true ở cuối.

const KHUNG_JSON: String = "res://assets/khung_hinh.json"
const CHU_THU: String = "Thủy, Hỏa, Ngư Tinh, Mộc Tinh, Lạc Long Quân, Trừ Yêu, Đầm Xác Cáo"
const CHU_SO: String = "0123456789+-/%×.Né!Độn "
## 32 màu bảng chủ theo đúng thứ tự bảng 06 §2 (chép từ tài liệu, không đọc từ bang_mau.py).
const BANG_HEX: PackedStringArray = [
	"EFE6CF", "1E1A16", "B23A2A", "E0A93A", "3F6E6A",
	"4A3524", "8C6A3F", "C9A25A", "F0D58C", "4E8C7E",
	"F7F3EA", "A9A39A", "5B5650", "D9A27A",
	"12395B", "1F6F8B", "3FB5A8", "CDEFE7", "E3C98F", "D97A63",
	"1B1530", "3A2A5C", "6B4C8F", "9C93B8", "D8642E", "7CF2C8",
	"1F3B24", "3E6B35", "7FA645", "6B4A2E", "9E3B2A", "E8C547",
]


## Đọc PNG gốc (không qua import) để so pixel chính xác.
func _anh(rel: String) -> Image:
	var p: String = ProjectSettings.globalize_path("res://assets/" + rel)
	if not FileAccess.file_exists(p):
		return null
	return Image.load_from_file(p)


## Số khung (hoặc số ô) của một tờ trong khung_hinh.json.
func _so_o(e: Dictionary) -> int:
	return int(e.get("cot", 1)) * int(e.get("hang", 1))


## Điểm [x, y] nằm trong khung w × h.
func _trong(p: Variant, w: int, h: int) -> bool:
	if not p is Array or (p as Array).size() != 2:
		return false
	var x: int = int((p as Array)[0])
	var y: int = int((p as Array)[1])
	return x >= 0 and y >= 0 and x < w and y < h


func _khung() -> Dictionary:
	if not FileAccess.file_exists(KHUNG_JSON):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(KHUNG_JSON))
	return v as Dictionary if v is Dictionary else {}


func test_khung_hinh_nap_duoc(t: Object) -> bool:
	var k: Dictionary = _khung()
	t.check(not k.is_empty(), "thiếu assets/khung_hinh.json (chạy tools/sinh_hinh/tat_ca.py)")
	for rel: String in k:
		var e: Dictionary = k[rel] as Dictionary
		var tex: Texture2D = load("res://assets/" + rel) as Texture2D
		t.check(tex != null, "không nạp được %s (chạy --import?)" % rel)
		if tex == null:
			continue
		var w: int = 0
		var h: int = 0
		if e.has("khung"):
			var kh: Array = e["khung"] as Array
			w = int(kh[0]) * int(e.get("cot", 1))
			h = int(kh[1]) * int(e.get("hang", 1))
		elif e.has("o"):
			w = int(e["o"]) * int(e["cot"])
			h = int(e["o"]) * int(e["hang"])
		if w > 0:
			t.eq(tex.get_width(), w, "%s: rộng" % rel)
			t.eq(tex.get_height(), h, "%s: cao" % rel)
	return true


func test_long_quan_du_khung(t: Object) -> bool:
	var e: Dictionary = _khung().get("nhan_vat/long_quan.png", {}) as Dictionary
	t.check(not e.is_empty(), "thiếu mục long_quan")
	if e.is_empty():
		return true
	t.eq(int((e["khung"] as Array)[0]), 24, "khung Long Quân 24 px (06 §1)")
	var hc: Dictionary = e["hoat_canh"] as Dictionary
	var dem: int = 0
	for ten: String in hc:
		dem += (hc[ten] as Array).size()
	t.eq(dem, 24, "đủ 24 khung: 2 hướng × (2 đứng + 4 chạy + 3 ném + 1 trúng) + 4 chết (06 §3.1)")
	t.eq((e["neo_tay"] as Array).size(), 24, "mỗi khung có neo tay")
	t.eq(int(e["ban_kinh_hitbox"]), 4, "hitbox bán kính 4 px")
	return true


func test_phong_chu_du_dau(t: Object) -> bool:
	for ten: String in ["BeVietnamPro-Regular.ttf", "BeVietnamPro-Bold.ttf"]:
		var f: FontFile = load("res://assets/phong/" + ten) as FontFile
		t.check(f != null, "không nạp được phông " + ten)
		if f == null:
			continue
		for i: int in CHU_THU.length():
			var c: int = CHU_THU.unicode_at(i)
			t.check(f.has_char(c), "%s thiếu ký tự '%s'" % [ten, CHU_THU[i]])
	t.check(FileAccess.file_exists("res://assets/phong/OFL.txt"), "thiếu OFL.txt kèm phông (05 §8)")
	var so: FontFile = load("res://assets/phong/so.fnt") as FontFile
	t.check(so != null, "không nạp được phông số so.fnt")
	if so != null:
		for i: int in CHU_SO.length():
			t.check(so.has_char(CHU_SO.unicode_at(i)), "so.fnt thiếu '%s'" % CHU_SO[i])
	return true


func test_mau_dan_danh_rieng(t: Object) -> bool:
	# 07 §9.1: gọi tools/kiem_mau.py nếu có Python 3, không có thì bỏ qua có cảnh báo.
	var script: String = ProjectSettings.globalize_path("res://").path_join("../tools/kiem_mau.py").simplify_path()
	if not FileAccess.file_exists(script):
		push_warning("bỏ qua kiểm màu: không thấy " + script)
		return true
	var out: Array = []
	var code: int = OS.execute("python3", PackedStringArray([script, "--json"]), out, true)
	if code == -1 or (out.size() > 0 and str(out[0]).find("ModuleNotFoundError") >= 0):
		push_warning("bỏ qua kiểm màu: không chạy được python3 / thiếu Pillow, numpy")
		return true
	var kq: Variant = JSON.parse_string(str(out[0]) if out.size() > 0 else "")
	t.check(kq is Dictionary, "kiem_mau.py không in JSON hợp lệ: %s" % str(out))
	t.eq(code, 0, "kiem_mau.py: màu đạn dành riêng KHÔNG ĐẠT (chạy python3 tools/kiem_mau.py để xem)")
	if kq is Dictionary:
		t.check(bool((kq as Dictionary).get("dat", false)), "kiem_mau.py: dat = false")
	return true


func test_bang_mau_32_mau(t: Object) -> bool:
	var img: Image = _anh("bang_mau.png")
	t.check(img != null, "không đọc được assets/bang_mau.png")
	if img == null:
		return true
	t.eq(img.get_width(), 32, "bang_mau.png rộng 32")
	t.eq(img.get_height(), 1, "bang_mau.png cao 1")
	t.eq(BANG_HEX.size(), 32, "danh sách đối chiếu có 32 màu")
	for i: int in mini(img.get_width(), BANG_HEX.size()):
		var c: Color = img.get_pixel(i, 0)
		t.eq(c.to_html(false).to_upper(), BANG_HEX[i], "bang_mau.png pixel %d (thứ tự 06 §2)" % i)
		t.eq(c.a8, 255, "bang_mau.png pixel %d đặc" % i)
	return true


func test_chi_so_khung_nam_trong_to(t: Object) -> bool:
	var k: Dictionary = _khung()
	for rel: String in k:
		var e: Dictionary = k[rel] as Dictionary
		var n: int = _so_o(e)
		var dung: int = 0          # số khung thực dùng = chỉ số lớn nhất trong hoat_canh + 1
		if e.has("hoat_canh"):
			var hc: Dictionary = e["hoat_canh"] as Dictionary
			for ten: String in hc:
				for i: Variant in hc[ten] as Array:
					t.check(int(i) >= 0 and int(i) < n, "%s: hoat_canh.%s có khung %d ngoài tờ (%d khung)" % [rel, ten, int(i), n])
					dung = maxi(dung, int(i) + 1)
		if not e.has("khung"):
			continue
		var w: int = int((e["khung"] as Array)[0])
		var h: int = int((e["khung"] as Array)[1])
		for diem: String in ["tam", "tam_hitbox", "chan", "neo_ban"]:
			if e.has(diem):
				t.check(_trong(e[diem], w, h), "%s: %s %s nằm ngoài khung %d×%d" % [rel, diem, str(e[diem]), w, h])
		if e.has("neo_ban_ds"):
			for p: Variant in e["neo_ban_ds"] as Array:
				t.check(_trong(p, w, h), "%s: neo_ban_ds %s ngoài khung" % [rel, str(p)])
		if e.has("neo_tay"):
			var neo: Array = e["neo_tay"] as Array
			t.eq(neo.size(), dung, "%s: neo_tay đủ mỗi khung dùng một điểm" % rel)
			for p: Variant in neo:
				t.check(_trong(p, w, h), "%s: neo_tay %s ngoài khung" % [rel, str(p)])
	return true


func test_chi_so_o_tile_nam_trong_to(t: Object) -> bool:
	var e: Dictionary = _khung().get("tiles/c1_tiles.png", {}) as Dictionary
	t.check(not e.is_empty(), "thiếu mục tiles/c1_tiles.png")
	if e.is_empty():
		return true
	var n: int = _so_o(e)
	var ds: Array[int] = []
	for khoa: String in ["san", "nuoc", "gai", "san_mieu"]:
		for i: Variant in e[khoa] as Array:
			ds.append(int(i))
	for khoa: String in ["goc_trong", "vien_ngoai", "bo_nuoc"]:
		var d: Dictionary = e[khoa] as Dictionary
		for ten: String in d:
			ds.append(int(d[ten]))
	var goc: int = int(e["tuong_goc"])
	ds.append(goc)
	ds.append(goc + 15)            # mặt nạ 4 hướng: 16 ô liền nhau
	for i: int in ds:
		t.check(i >= 0 and i < n, "c1_tiles: chỉ số ô %d ngoài tờ (%d ô)" % [i, n])
	var san: Array = e["san"] as Array
	var bang: Array = e["chon_san_bang"] as Array
	t.eq(bang.size(), 8, "chon_san_bang 8 phần tử (bam_o % 8)")
	for b: Variant in bang:
		t.check(int(b) >= 0 and int(b) < san.size(), "chon_san_bang trỏ biến thể sàn %d không có" % int(b))
	return true


func test_vung_bong_nam_trong_anh(t: Object) -> bool:
	var e: Dictionary = _khung().get("fx/bong.png", {}) as Dictionary
	t.check(not e.is_empty(), "thiếu mục fx/bong.png")
	var tex: Texture2D = load("res://assets/fx/bong.png") as Texture2D
	t.check(tex != null, "không nạp được fx/bong.png")
	if e.is_empty() or tex == null:
		return true
	var vung: Array = e["vung"] as Array
	var co: Array = e["co"] as Array
	t.eq(vung.size(), 4, "bóng 4 cỡ (06 §1)")
	for i: int in vung.size():
		var v: Array = vung[i] as Array
		var r := Rect2i(int(v[0]), int(v[1]), int(v[2]), int(v[3]))
		t.check(r.size.x > 0 and r.size.y > 0, "bong vung %d rỗng" % i)
		t.check(Rect2i(0, 0, tex.get_width(), tex.get_height()).encloses(r),
				"bong vung %d %s ngoài ảnh %d×%d" % [i, str(r), tex.get_width(), tex.get_height()])
		if i < co.size():
			t.eq(r.size, Vector2i(int((co[i] as Array)[0]), int((co[i] as Array)[1])), "bong vung %d khớp cỡ" % i)
	return true


# --- M1 (luồng D) -----------------------------------------------------------------------------

## 06 §3.3: 5 quái chương 1 + Ốc Con, đúng cỡ khung, đủ hoạt cảnh đi (+ ra đòn trừ Ốc Con), vẽ nhìn phải, có màu hạt.
const QUAI_M1: Dictionary = {
	"quai/c1_tom_binh.png": [16, 16, 3], "quai/c1_cua_da.png": [20, 16, 3], "quai/c1_sua_lua.png": [16, 16, 3],
	"quai/c1_ca_kiem.png": [24, 12, 3], "quai/c1_oc_muon_hon.png": [16, 16, 3], "quai/c1_oc_con.png": [10, 10, 2],
}


func test_quai_chuong_1_du(t: Object) -> bool:
	var k: Dictionary = _khung()
	for rel: String in QUAI_M1:
		var e: Dictionary = k.get(rel, {}) as Dictionary
		t.check(not e.is_empty(), "thiếu %s trong khung_hinh.json" % rel)
		if e.is_empty():
			continue
		var c: Array = QUAI_M1[rel] as Array
		t.eq(int((e["khung"] as Array)[0]), int(c[0]), "%s: rộng khung (06 §3.3)" % rel)
		t.eq(int((e["khung"] as Array)[1]), int(c[1]), "%s: cao khung (06 §3.3)" % rel)
		t.eq(int(e["cot"]), int(c[2]), "%s: số khung" % rel)
		# cỡ PNG thật = khung × cột / hàng (đọc file gốc, không tin khung_hinh.json)
		var img: Image = _anh(rel)
		t.check(img != null, "không đọc được %s" % rel)
		if img != null:
			t.eq(img.get_size(), Vector2i(int(c[0]) * int(e["cot"]), int(c[1]) * int(e.get("hang", 1))), "%s: cỡ PNG" % rel)
		var hc: Dictionary = e.get("hoat_canh", {}) as Dictionary
		t.eq((hc.get("di", []) as Array).size(), 2, "%s: 2 khung đi" % rel)
		if int(c[2]) == 3:
			t.eq((hc.get("ra_don", []) as Array).size(), 1, "%s: 1 khung ra đòn" % rel)
		t.eq(str(e.get("huong_ve", "")), "phai", "%s: vẽ nhìn phải" % rel)
		t.eq((e.get("mau_hat", []) as Array).size(), 2, "%s: 2 màu hạt khi chết" % rel)
		t.eq((e.get("mau_hat_hex", []) as Array).size(), 2, "%s: mau_hat_hex" % rel)
	return true


## Mảnh chuỗi (Thuồng Luồng, rồng nước): mỗi mảnh 16 hướng, vùng nằm trong ảnh, cỡ đúng 06 §3.1/§3.4.
func _kiem_manh(t: Object, rel: String, can: Dictionary) -> void:
	var e: Dictionary = _khung().get(rel, {}) as Dictionary
	t.check(not e.is_empty(), "thiếu %s" % rel)
	var img: Image = _anh(rel)
	t.check(img != null, "không đọc được %s" % rel)
	if e.is_empty() or img == null:
		return
	var manh: Dictionary = e["manh"] as Dictionary
	for ten: String in can:
		t.check(manh.has(ten), "%s thiếu mảnh %s" % [rel, ten])
		if not manh.has(ten):
			continue
		var m: Dictionary = manh[ten] as Dictionary
		var kh: Array = m["khung"] as Array
		t.eq(Vector2i(int(kh[0]), int(kh[1])), can[ten] as Vector2i, "%s %s: cỡ mảnh" % [rel, ten])
		t.eq(int(m["so_khung"]), 16, "%s %s: 16 hướng" % [rel, ten])
		var r := Rect2i(int(m["x"]), int(m["y"]), int(kh[0]) * int(m["so_khung"]), int(kh[1]))
		t.check(Rect2i(0, 0, img.get_width(), img.get_height()).encloses(r), "%s %s: vùng %s ngoài ảnh" % [rel, ten, str(r)])
		# mỗi hướng có hình, và không chạm mép khung (viền không bị cắt)
		for i: int in int(m["so_khung"]):
			var o: Image = img.get_region(Rect2i(r.position.x + i * int(kh[0]), r.position.y, int(kh[0]), int(kh[1])))
			t.check(not o.is_invisible(), "%s %s hướng %d rỗng" % [rel, ten, i])
			var mep := false
			for x: int in o.get_width():
				mep = mep or o.get_pixel(x, 0).a > 0.0 or o.get_pixel(x, o.get_height() - 1).a > 0.0
			for y: int in o.get_height():
				mep = mep or o.get_pixel(0, y).a > 0.0 or o.get_pixel(o.get_width() - 1, y).a > 0.0
			t.check(not mep, "%s %s hướng %d chạm mép khung" % [rel, ten, i])


func test_thuong_luong_va_rong_nuoc(t: Object) -> bool:
	_kiem_manh(t, "trum/thuong_luong.png", {"dau_ngam": Vector2i(24, 24), "dau_ha": Vector2i(24, 24),
		"dot": Vector2i(16, 16), "duoi": Vector2i(16, 16)})
	_kiem_manh(t, "nhan_vat/rong_nuoc.png", {"dau_ngam": Vector2i(16, 16), "dau_gam": Vector2i(16, 16),
		"than": Vector2i(12, 12), "duoi": Vector2i(12, 12)})
	return true


## Biểu tượng kỹ năng: 40 ô theo thứ tự cố định; M1 có đủ 15 Kim/Thủy/Hỏa + 2 Thần khí và ô đó không rỗng.
func test_bieu_tuong_ky_nang(t: Object) -> bool:
	var e: Dictionary = _khung().get("ui/bieu_tuong_ky_nang.png", {}) as Dictionary
	t.check(not e.is_empty(), "thiếu ui/bieu_tuong_ky_nang.png")
	var img: Image = _anh("ui/bieu_tuong_ky_nang.png")
	if e.is_empty() or img == null:
		return true
	var chi: Dictionary = e["chi_so"] as Dictionary
	t.eq(chi.size(), 40, "40 ô biểu tượng (06 §3.6)")
	var du_lieu: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/ky_nang.json"))
	if du_lieu is Dictionary:
		for kn: Variant in (du_lieu as Dictionary).get("ky_nang", []) as Array:
			t.check(chi.has(str((kn as Dictionary)["id"])), "ky_nang.json có %s mà bảng biểu tượng không có" % (kn as Dictionary)["id"])
	var da_ve: Array = e["da_ve"] as Array
	var dem_m1: int = 0
	var dem_tk: int = 0
	for id: Variant in da_ve:
		var s: String = str(id)
		if s.begins_with("kim_") or s.begins_with("thuy_") or s.begins_with("hoa_"):
			dem_m1 += 1
		if s.begins_with("tk_"):
			dem_tk += 1
		var i: int = int(chi[s])
		var o: Image = img.get_region(Rect2i((i % 8) * 32, (i / 8) * 32, 32, 32))
		t.check(not o.is_invisible(), "biểu tượng %s (ô %d) rỗng" % [s, i])
	t.eq(dem_m1, 15, "M1: 15 biểu tượng Kim/Thủy/Hỏa")
	t.eq(dem_tk, 2, "M1: đúng 2 Thần khí cho Miếu phòng 5 (08 §1)")
	# ô chưa vẽ (M2+) phải trong suốt — không lẫn hình dở
	for id: Variant in chi:
		if not da_ve.has(id):
			var i: int = int(chi[id])
			t.check(img.get_region(Rect2i((i % 8) * 32, (i / 8) * 32, 32, 32)).is_invisible(), "ô %s (chưa vẽ) không trong suốt" % str(id))
	return true


## Thẻ kỹ năng 220 × 72 × 3 bậc; ô biểu tượng, ô hành, vùng chữ nằm trong thẻ và không đè nhau.
func test_the_ky_nang(t: Object) -> bool:
	var e: Dictionary = _khung().get("ui/the_ky_nang.png", {}) as Dictionary
	t.check(not e.is_empty(), "thiếu ui/the_ky_nang.png")
	if e.is_empty():
		return true
	t.eq((e["bien_the"] as Array).size(), 3, "3 bậc thẻ")
	var the := Rect2i(0, 0, 220, 72)
	var bt: Array = e["o_bieu_tuong"] as Array
	var hn: Array = e["o_hanh"] as Array
	var vc: Array = e["vung_chu"] as Array
	var r_bt := Rect2i(int(bt[0]), int(bt[1]), int(bt[2]), int(bt[3]))
	var r_hn := Rect2i(int(hn[0]), int(hn[1]), int(hn[2]), int(hn[3]))
	var r_vc := Rect2i(int(vc[0]), int(vc[1]), int(vc[2]), int(vc[3]))
	for r: Rect2i in [r_bt, r_hn, r_vc]:
		t.check(the.encloses(r), "vùng %s ngoài thẻ" % str(r))
	t.check(not r_bt.intersects(r_vc), "ổ biểu tượng đè vùng chữ")
	t.check(not r_hn.intersects(r_vc), "biểu tượng hành đè vùng chữ")
	# trong vung_chu mọi pixel đúng màu lòng thẻ (không hoa văn dưới chữ 10 px), ở cả 3 bậc
	var img: Image = _anh("ui/the_ky_nang.png")
	t.check(img != null, "không đọc được ui/the_ky_nang.png")
	if img == null:
		return true
	for hang: int in 3:
		var nen: Color = img.get_pixel(r_vc.position.x, hang * 72 + r_vc.position.y)
		var lech: int = 0
		for y: int in r_vc.size.y:
			for x: int in r_vc.size.x:
				if img.get_pixel(r_vc.position.x + x, hang * 72 + r_vc.position.y + y) != nen:
					lech += 1
		t.eq(lech, 0, "thẻ %s: %d pixel trang trí nằm trong vung_chu" % [str((e["bien_the"] as Array)[hang]), lech])
	return true


## Shader của luồng D nạp được và khai đủ tham số view dùng (06 §2).
func test_shader(t: Object) -> bool:
	var ta: Shader = load("res://shaders/tinh_anh.gdshader") as Shader
	t.check(ta != null, "không nạp được shaders/tinh_anh.gdshader")
	var ct: Shader = load("res://shaders/chop_trang.gdshader") as Shader
	t.check(ct != null, "không nạp được shaders/chop_trang.gdshader")
	if ta != null:
		var code: String = ta.code
		for khoa: String in ["instance uniform vec2 khung_px", "instance uniform float chop", "tan_so = 2.0", "0.87843, 0.66275, 0.22745"]:
			t.check(code.find(khoa) >= 0, "tinh_anh.gdshader thiếu '%s'" % khoa)
	# Biên dịch thật: kể cả renderer giả (--headless) cũng chạy ShaderLanguage; shader lỗi → danh sách uniform rỗng.
	for cap: Array in [[ta, ["mau_vien", "mau_toi", "tan_so", "vien_toi_thieu", "hao_quang", "muc_chop"]], [ct, ["muc", "mau"]]]:
		var sh: Shader = cap[0] as Shader
		if sh == null:
			continue
		var ten: PackedStringArray = []
		for u: Dictionary in sh.get_shader_uniform_list():
			ten.append(str(u["name"]))
		for can: String in cap[1] as Array:
			t.check(ten.has(can), "%s: không biên dịch được hoặc thiếu uniform '%s' (có: %s)" % [sh.resource_path, can, str(ten)])
	return true


## 06 §2: hào quang Tinh Anh 1–2 px phải có ở CẢ 4 phía hình bóng. Mô phỏng đúng thuật toán của tinh_anh.gdshader
## (quad nới NOI px mỗi phía, pixel trong suốt cách pixel đặc cùng khung ≤ 2 px theo Chebyshev) trên khung 0 của mỗi quái M1.
func test_hao_quang_tinh_anh_du_4_phia(t: Object) -> bool:
	var sh: Shader = load("res://shaders/tinh_anh.gdshader") as Shader
	if sh == null:
		return true
	var re := RegEx.create_from_string("const float NOI = ([0-9.]+)")
	var m: RegExMatch = re.search(sh.code)
	t.check(m != null, "tinh_anh.gdshader thiếu 'const float NOI'")
	var noi: int = int(float(m.get_string(1))) if m != null else 0
	for rel: String in QUAI_M1:
		var img: Image = _anh(rel)
		if img == null:
			continue
		var c: Array = QUAI_M1[rel] as Array
		var w: int = int(c[0])
		var h: int = int(c[1])
		var dac := func(x: int, y: int) -> bool:
			return x >= 0 and y >= 0 and x < w and y < h and img.get_pixel(x, y).a > 0.5
		var x0: int = w
		var x1: int = -1
		var y0: int = h
		var y1: int = -1
		for y: int in h:
			for x: int in w:
				if dac.call(x, y):
					x0 = mini(x0, x)
					x1 = maxi(x1, x)
					y0 = mini(y0, y)
					y1 = maxi(y1, y)
		var phia: Dictionary = {"trái": 0, "phải": 0, "trên": 0, "dưới": 0}
		for y: int in range(-noi, h + noi):
			for x: int in range(-noi, w + noi):
				if dac.call(x, y):
					continue
				var gan := false
				for dy: int in range(-2, 3):
					for dx: int in range(-2, 3):
						gan = gan or dac.call(x + dx, y + dy)
				if not gan:
					continue
				if x < x0:
					phia["trái"] += 1
				if x > x1:
					phia["phải"] += 1
				if y < y0:
					phia["trên"] += 1
				if y > y1:
					phia["dưới"] += 1
		for p: String in phia:
			t.check(int(phia[p]) >= 4, "%s Tinh Anh: hào quang phía %s chỉ %d pixel (quad chưa nới đủ, NOI = %d)" % [rel, p, int(phia[p]), noi])
	return true


## 06 §1: mỗi sprite ≤ 8 màu (trùm ≤ 12) — đếm từng khung (hoặc từng mảnh chuỗi) trên PNG thật.
const THU_MUC_8_MAU: PackedStringArray = ["quai/", "nhan_vat/", "vat_the/", "vat_pham/"]


func _dem_mau(o: Image) -> int:
	var mau: Dictionary = {}
	for y: int in o.get_height():
		for x: int in o.get_width():
			var px: Color = o.get_pixel(x, y)
			if px.a8 > 0:
				mau[Color(px.r, px.g, px.b).to_rgba32()] = true
	return mau.size()


func test_so_mau_moi_sprite(t: Object) -> bool:
	var k: Dictionary = _khung()
	for rel: String in k:
		var tran: int = 0
		if rel.begins_with("trum/"):
			tran = 12
		for tm: String in THU_MUC_8_MAU:
			if rel.begins_with(tm):
				tran = 8
		if tran == 0:
			continue
		var img: Image = _anh(rel)
		if img == null:
			continue
		var e: Dictionary = k[rel] as Dictionary
		var vung: Array[Rect2i] = []
		if e.has("khung"):
			var kh: Array = e["khung"] as Array
			for j: int in int(e.get("hang", 1)):
				for i: int in int(e.get("cot", 1)):
					vung.append(Rect2i(i * int(kh[0]), j * int(kh[1]), int(kh[0]), int(kh[1])))
		elif e.has("manh"):
			for ten: String in e["manh"] as Dictionary:
				var mh: Dictionary = (e["manh"] as Dictionary)[ten] as Dictionary
				var kh: Array = mh["khung"] as Array
				for i: int in int(mh["so_khung"]):
					vung.append(Rect2i(int(mh["x"]) + i * int(kh[0]), int(mh["y"]), int(kh[0]), int(kh[1])))
		for r: Rect2i in vung:
			var n: int = _dem_mau(img.get_region(r))
			t.check(n <= tran, "%s khung %s: %d màu (> %d, 06 §1)" % [rel, str(r.position), n, tran])
	return true


## 02 §12 mục 6: đạn địch cỡ 6 px có lõi 4 × 4 (≥ 12 pixel màu lõi) để thu 50% vẫn ra màu lõi (tools/sinh_hinh/dan.py tự kiểm ΔE).
func test_dan_6px_loi_du_lon(t: Object) -> bool:
	for p: Array in [["dan/dan_dich_a.png", "FF3C8E"], ["dan/dan_dich_b.png", "B8FF2E"]]:
		var img: Image = _anh(str(p[0]))
		if img == null:
			continue
		var dem: int = 0
		for y: int in 10:
			for x: int in 10:
				if img.get_pixel(x, y).to_html(false).to_upper() == str(p[1]):
					dem += 1
		t.check(dem >= 12, "%s cỡ 6: lõi chỉ %d pixel (cần ≥ 12)" % [str(p[0]), dem])
	return true
