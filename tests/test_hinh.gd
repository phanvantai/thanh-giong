extends RefCounted
## Test hình (luồng D/D2): mọi tờ sprite trong assets/khung_hinh.json nạp được và đúng kích thước khung,
## bang_mau.png đúng 32 màu theo thứ tự 06 §2, chỉ số khung/ô và điểm neo trong khung_hinh.json nằm trong tờ,
## vùng bóng nằm trong ảnh, phông Be Vietnam Pro + phông số đủ ký tự. Hình HD của luồng D (nhân vật, quái, trùm, đạn, hiệu ứng,
## shader, kiem_mau.py) kiểm ở tests/test_hinh_kg.gd; phần tile/giao diện ở đây do D2 tiếp quản (giao-viec 19/10).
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
		if e.has("fnt"):
			# atlas của phông bitmap: importer="skip", chỉ nạp qua .fnt (bản clone sạch không có texture riêng)
			t.check(load("res://assets/" + str(e["fnt"])) is FontFile, "không nạp được %s (chạy --import?)" % e["fnt"])
			continue
		var tex: Texture2D = load("res://assets/" + rel) as Texture2D
		t.check(tex != null, "không nạp được %s (chạy --import?)" % rel)
		if tex == null:
			continue
		var w: int = 0
		var h: int = 0
		if e.has("khung") or e.has("khung_px"):
			# tờ HD: khung_px = px texture (quai/* giữ `khung` logic cho lõi)
			var kh: Array = (e["khung_px"] if e.has("khung_px") else e["khung"]) as Array
			w = int(kh[0]) * int(e.get("cot", 1))
			h = int(kh[1]) * int(e.get("hang", 1))
		elif e.has("o"):
			w = int(e["o"]) * int(e["cot"])
			h = int(e["o"]) * int(e["hang"])
		if w > 0:
			t.eq(tex.get_width(), w, "%s: rộng" % rel)
			t.eq(tex.get_height(), h, "%s: cao" % rel)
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


## Biểu tượng kỹ năng HD (ô 128 px): 40 ô theo thứ tự cố định; M2 (08 §1, luồng D) đủ 30 kỹ năng + 5 Song Kỹ + 5 Thần khí, mọi ô không rỗng;
## mọi kỹ năng ra thẻ (trong_so > 0) đều đã có hình; biểu tượng vũ khí Lò Đúc (Lao, Nỏ).
func test_bieu_tuong_ky_nang(t: Object) -> bool:
	var e: Dictionary = _khung().get("ui/bieu_tuong_ky_nang.png", {}) as Dictionary
	t.check(not e.is_empty(), "thiếu ui/bieu_tuong_ky_nang.png")
	var img: Image = _anh("ui/bieu_tuong_ky_nang.png")
	if e.is_empty() or img == null:
		return true
	var o: int = int((e.get("khung_px", e["khung"]) as Array)[0])
	t.eq(o, 128, "ô biểu tượng HD 128 px (×4 của 32 px logic)")
	t.eq(float(e.get("ti_le", 0.0)), 0.25, "ti_le 0,25")
	var chi: Dictionary = e["chi_so"] as Dictionary
	t.eq(chi.size(), 40, "40 ô biểu tượng (06 §3.6)")
	var da_ve: Array = e["da_ve"] as Array
	var du_lieu: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/ky_nang.json"))
	if du_lieu is Dictionary:
		for kn: Variant in (du_lieu as Dictionary).get("ky_nang", []) as Array:
			var d: Dictionary = kn as Dictionary
			t.check(chi.has(str(d["id"])), "ky_nang.json có %s mà bảng biểu tượng không có" % d["id"])
			if float(d.get("trong_so", 0.0)) > 0.0:
				t.check(da_ve.has(str(d["id"])), "kỹ năng %s ra thẻ ở M1 nhưng chưa có biểu tượng" % d["id"])
	var dem_m1: int = 0
	var dem_tr: int = 0
	var dem_tk: int = 0
	for id: Variant in da_ve:
		var s: String = str(id)
		if s.begins_with("kim_") or s.begins_with("thuy_") or s.begins_with("hoa_"):
			dem_m1 += 1
		if s.begins_with("tr_"):
			dem_tr += 1
		if s.begins_with("tk_"):
			dem_tk += 1
		var i: int = int(chi[s])
		var oi: Image = img.get_region(Rect2i((i % 8) * o, (i / 8) * o, o, o))
		t.check(not oi.is_invisible(), "biểu tượng %s (ô %d) rỗng" % [s, i])
	t.eq(dem_m1, 15, "15 biểu tượng Kim/Thủy/Hỏa")
	t.eq(dem_tr, 5, "5 biểu tượng trung tính tr_*")
	t.eq(dem_tk, 5, "M2: đủ 5 Thần khí (02 §7.5)")
	t.eq(da_ve.size(), 40, "M2: đủ 40 ô (30 kỹ năng + 5 Song Kỹ + 5 Thần khí)")
	var vk: Dictionary = _khung().get("ui/bieu_tuong_vu_khi.png", {}) as Dictionary
	t.eq(vk.get("thu_tu", []), ["lao_dong", "no_dong", "riu_xeo", "long_chau"], "biểu tượng vũ khí Lò Đúc: lao_dong, no_dong (M2), riu_xeo (M3), long_chau (M4)")
	var ivk: Image = _anh("ui/bieu_tuong_vu_khi.png")
	if ivk != null:
		for i in 3:
			t.check(not ivk.get_region(Rect2i(i * 128, 0, 128, 128)).is_invisible(), "biểu tượng vũ khí ô %d rỗng" % i)
	return true


## Thẻ kỹ năng HD (mockup_the): 4 hàng (thuong, quy, than, than_lap_lanh), thẻ 880 × 288 px (= 220 × 72 logic); ô biểu tượng,
## ô hành, vùng tên / mô tả / chân nằm trong thẻ và không đè nhau; trong vùng chữ không có nét mực (chỉ lòng giấy vân gỗ).
func test_the_ky_nang(t: Object) -> bool:
	var e: Dictionary = _khung().get("ui/the_ky_nang.png", {}) as Dictionary
	t.check(not e.is_empty(), "thiếu ui/the_ky_nang.png")
	if e.is_empty():
		return true
	var bt_: Array = e["bien_the"] as Array
	t.eq(bt_.size(), 4, "3 bậc thẻ + khung nhũ lấp lánh của Thần")
	var kh: Array = e["khung_px"] as Array
	var ot: Array = e["o_the_px"] as Array
	var the := Rect2i(int(ot[0]), int(ot[1]), int(ot[2]), int(ot[3]))
	t.eq(the.size, Vector2i(880, 288), "thẻ 220 × 72 px logic ×4 (05 §4.5)")
	var ds: Dictionary = {}
	for khoa: String in ["o_hanh_px", "vung_ten_px", "vung_mo_ta_px", "vung_chan_px"]:
		var v: Array = e[khoa] as Array
		ds[khoa] = Rect2i(int(v[0]), int(v[1]), int(v[2]), int(v[3]))
		t.check(the.encloses(ds[khoa]), "%s %s ngoài thẻ" % [khoa, str(ds[khoa])])
	var bt: Array = e["o_bieu_tuong_tam_px"] as Array
	var r_dia := Rect2i(int(bt[0]) - 98, int(bt[1]) - 98, 196, 196)
	t.check(the.encloses(r_dia), "đĩa biểu tượng ngoài thẻ")
	for khoa: String in ["vung_ten_px", "vung_mo_ta_px", "vung_chan_px"]:
		t.check(not r_dia.intersects(ds[khoa]), "đĩa biểu tượng đè %s" % khoa)
	t.check(not (ds["vung_ten_px"] as Rect2i).intersects(ds["vung_mo_ta_px"]), "tên đè mô tả")
	t.check(not (ds["o_hanh_px"] as Rect2i).intersects(ds["vung_chan_px"]), "biểu tượng hành đè chữ chân")
	var img: Image = _anh("ui/the_ky_nang.png")
	t.check(img != null, "không đọc được ui/the_ky_nang.png")
	if img == null:
		return true
	t.eq(img.get_size(), Vector2i(int(kh[0]), int(kh[1]) * 4), "tờ thẻ 4 hàng")
	for hang: int in 4:
		for khoa: String in ["vung_ten_px", "vung_mo_ta_px"]:
			var r: Rect2i = ds[khoa]
			var toi: int = 0
			for y: int in range(0, r.size.y, 2):
				for x: int in range(0, r.size.x, 2):
					var c: Color = img.get_pixel(r.position.x + x, hang * int(kh[1]) + r.position.y + y)
					if c.a8 < 250 or c.get_luminance() < 0.55:
						toi += 1
			t.eq(toi, 0, "thẻ %s: %d pixel mực / trong suốt trong %s (chữ phải nằm trên lòng giấy)" % [str(bt_[hang]), toi, khoa])
	return true


## 06 §1: mỗi sprite ≤ 8 màu (trùm ≤ 12) — đếm từng khung (hoặc từng mảnh chuỗi) trên PNG thật.
const THU_MUC_8_MAU: PackedStringArray = ["vat_the/"]   # chỉ đạo cụ pixel cũ; hình HD (ti_le) không áp luật ≤ 8 màu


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
		if (k[rel] as Dictionary).has("ti_le"):
			continue   # tờ HD Khắc gỗ (06 §0): nhiều sắc độ in, luật pixel ≤ 8 màu không áp dụng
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
		if e.has("khung") or e.has("khung_px"):
			# tờ HD: khung_px = px texture (quai/* giữ `khung` logic cho lõi)
			var kh: Array = (e["khung_px"] if e.has("khung_px") else e["khung"]) as Array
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
