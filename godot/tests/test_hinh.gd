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
	for khoa: String in ["san", "nuoc", "gai"]:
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
