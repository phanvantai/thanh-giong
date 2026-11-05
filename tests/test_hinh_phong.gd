extends RefCounted
## Test hình HD luồng D2 (Khắc gỗ & Mực, 06 §0.3): nền phòng nướng sẵn `assets/nen_phong/<id>/` cho MỌI sơ đồ assets/data/phong và
## theo ĐÚNG sơ đồ hiện tại, mảnh xếp theo y nằm trong tờ ghép và đúng luật y_sap, không che cửa, hình khớp ô va chạm, lớp trước
## không che vùng chơi (không bao giờ che đạn) mà vẫn thấy được trong khung 270 × 480, điểm nhấn chính mỗi phòng, vật tương tác
## (vò, vò dầu, sò, lưới, cửa trống đồng, lửa) đủ khung theo trạng thái lõi (API §16), giao diện HD mới, phông số MSDF có viền.
## Sinh lại: python3 tools/sinh_hinh/tat_ca.py --chi=D2 (hoặc kgd_phong.py / kgd_vat_the.py / kgd_giao_dien.py / kgd_so.py).
## Quy ước tests/run_tests.gd: hàm test_*(t) gọi t.check / t.eq, trả true ở cuối.

const DIR_PHONG := "res://assets/data/phong/"
const DIR_NEN := "res://assets/nen_phong/"
const KHUNG_JSON := "res://assets/khung_hinh.json"
const CO_PX := Vector2i(1216, 2496)          # (256 + 2·24) × (416 + 64 + 144) px logic ×4
const GOC := Vector2i(-24, -64)


func _json(p: String) -> Variant:
	if not FileAccess.file_exists(p):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(p))


func _anh(res: String) -> Image:
	var p: String = ProjectSettings.globalize_path(res)
	if not FileAccess.file_exists(p):
		return null
	return Image.load_from_file(p)


func _cac_so_do() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f: String in DirAccess.get_files_at(DIR_PHONG):
		if not f.ends_with(".json"):
			continue
		var d: Variant = _json(DIR_PHONG + f)
		if d is Dictionary and (d as Dictionary).has("luoi"):
			out.append(d as Dictionary)
	return out


## Mỗi sơ đồ có nền nướng sẵn: phong.json đúng id, tờ nền đúng cỡ, texture nạp được (đã --import).
func test_moi_so_do_co_nen(t: Object) -> bool:
	var ds := _cac_so_do()
	t.check(ds.size() >= 11, "đủ sơ đồ chương 1 M1 (có %d)" % ds.size())
	for d: Dictionary in ds:
		var id: String = str(d["id"])
		var meta: Variant = _json(DIR_NEN + id + "/phong.json")
		t.check(meta is Dictionary, "%s: thiếu nen_phong/%s/phong.json (chạy kgd_phong.py)" % [id, id])
		if not meta is Dictionary:
			continue
		var m: Dictionary = meta as Dictionary
		t.eq(str(m["id"]), id, "%s: id phong.json" % id)
		t.eq(float(m["ti_le"]), 0.25, "%s: ti_le" % id)
		t.eq(Vector2i(int((m["goc"] as Array)[0]), int((m["goc"] as Array)[1])), GOC, "%s: gốc tờ nền" % id)
		# nền nướng phải theo ĐÚNG sơ đồ hiện tại (sơ đồ đổi sau lần nướng → vách vẽ lệch vách va chạm)
		var so_do: Variant = m.get("so_do")
		t.check(so_do is Dictionary, "%s: phong.json thiếu so_do (nướng bằng bản cũ — chạy python3 tools/sinh_hinh/kgd_phong.py)" % id)
		if so_do is Dictionary:
			t.check((so_do as Dictionary)["luoi"] == d["luoi"],
					"%s: nền nướng theo lưới CŨ — sơ đồ đã đổi, chạy python3 tools/sinh_hinh/kgd_phong.py %s" % [id, id])
			t.check((so_do as Dictionary)["diem_nhan"] == d.get("diem_nhan", []),
					"%s: nền nướng theo diem_nhan CŨ — chạy python3 tools/sinh_hinh/kgd_phong.py %s" % [id, id])
		var tex: Texture2D = load(DIR_NEN + id + "/" + str(m["nen"])) as Texture2D
		t.check(tex != null, "%s: không nạp được nền (chạy --import?)" % id)
		if tex != null:
			t.eq(Vector2i(tex.get_width(), tex.get_height()), CO_PX, "%s: cỡ tờ nền" % id)
		for khoa: String in ["dao_cu", "truoc", "trieu", "trieu_bot"]:
			if str(m.get(khoa, "")) != "":
				t.check(load(DIR_NEN + id + "/" + str(m[khoa])) != null, "%s: không nạp được %s" % [id, khoa])
		# có ô `t` thì phải có lớp bãi triều ngập + bọt báo trước — trừ chương 3: `t` là ĐẤT RỄ (rễ trồi thành tường tạm, sprite
		# vat_the/c3_re_troi.png của F), nướng vào sàn, không có lớp ngập
		var co_t := false
		for r: Variant in d["luoi"] as Array:
			if str(r).contains("t"):
				co_t = true
		if int(d.get("chuong", 1)) in [3, 4]:   # chương 4 (1.1) dùng lại bố cục + luật vật chương 3 (vat_the theo_chuong.4: rễ trồi)
			t.eq(str(m.get("trieu", "")), "", "%s: chương 3/4 — ô t là đất rễ, không lớp bãi triều" % id)
		else:
			t.eq(str(m.get("trieu", "")) != "", co_t, "%s: lớp bãi triều khớp ô t" % id)
		# mọi ảnh trong thư mục phòng phải được phong.json dùng (lớp cũ còn sót bị đóng gói + bị kiem_mau quét)
		var dung := {}
		for khoa: String in ["nen", "dao_cu", "truoc", "trieu", "trieu_bot"]:
			if str(m.get(khoa, "")) != "":
				dung[str(m[khoa])] = true
		for f: String in DirAccess.get_files_at(DIR_NEN + id):
			if f.ends_with(".png") or f.ends_with(".jpg") or f.ends_with(".webp"):
				t.check(dung.has(f), "%s: lớp %s còn sót, phong.json không dùng (chạy lại kgd_phong.py)" % [id, f])
	return true


## Mảnh xếp theo y: vùng nằm trong tờ ghép, y_sap = (hang + 1)·16, vị trí trong tờ nền, có ít nhất một mảnh (vách / đá).
func test_manh_xep_theo_y(t: Object) -> bool:
	for d: Dictionary in _cac_so_do():
		var id: String = str(d["id"])
		var meta: Variant = _json(DIR_NEN + id + "/phong.json")
		if not meta is Dictionary:
			continue
		var m: Dictionary = meta as Dictionary
		var manh: Array = m.get("manh", []) as Array
		t.check(manh.size() > 0, "%s: không có mảnh xếp theo y" % id)
		if manh.is_empty():
			continue
		var at: Image = _anh(DIR_NEN + id + "/" + str(m["dao_cu"]))
		t.check(at != null, "%s: không đọc được dao_cu.png" % id)
		if at == null:
			continue
		var khung := Rect2i(Vector2i.ZERO, at.get_size())
		var nen := Rect2(Vector2(GOC), Vector2(CO_PX) / 4.0)
		var truoc_y := -1
		for e: Variant in manh:
			var me: Dictionary = e as Dictionary
			var v: Array = me["vung"] as Array
			var r := Rect2i(int(v[0]), int(v[1]), int(v[2]), int(v[3]))
			t.check(khung.encloses(r), "%s: mảnh %s ngoài tờ ghép" % [id, str(r)])
			t.eq(int(me["y_sap"]), (int(me["hang"]) + 1) * 16, "%s: y_sap theo hàng ô" % id)
			var p := Vector2(float((me["vi_tri"] as Array)[0]), float((me["vi_tri"] as Array)[1]))
			t.check(nen.grow(0.5).encloses(Rect2(p, Vector2(r.size) / 4.0)), "%s: mảnh ở %s ngoài tờ nền" % [id, str(p)])
			t.check(int(me["y_sap"]) >= truoc_y, "%s: danh sách mảnh chưa sắp theo y_sap" % id)
			truoc_y = int(me["y_sap"])
	return true


## Lớp trước (lá dừa) không che ô nào người / quái / đạn có thể ở (alpha = 0 trên mọi ô không phải vách) — 06 §6.
func test_lop_truoc_khong_che_vung_choi(t: Object) -> bool:
	for d: Dictionary in _cac_so_do():
		var id: String = str(d["id"])
		var meta: Variant = _json(DIR_NEN + id + "/phong.json")
		if not meta is Dictionary or str((meta as Dictionary).get("truoc", "")) == "":
			continue
		var img: Image = _anh(DIR_NEN + id + "/truoc.png")
		if img == null:
			continue
		# lớp trước đã cắt theo hộp bao: góc trên-trái ở truoc_goc (px logic so với phòng)
		var g: Array = (meta as Dictionary).get("truoc_goc", [GOC.x, GOC.y]) as Array
		var goc := Vector2i(int(g[0]), int(g[1]))
		var luoi: Array = d["luoi"] as Array
		var lo := 0
		for y: int in luoi.size():
			var row: String = str(luoi[y])
			for x: int in row.length():
				if row[x] == "#" or row[x] == "D":
					continue
				# lấy mẫu 5 điểm trong ô (px lớp = (ô·16 + q − truoc_goc)·4)
				for q: Vector2i in [Vector2i(8, 8), Vector2i(2, 2), Vector2i(14, 2), Vector2i(2, 14), Vector2i(14, 14)]:
					var px := Vector2i((x * 16 + q.x - goc.x) * 4, (y * 16 + q.y - goc.y) * 4)
					if Rect2i(Vector2i.ZERO, img.get_size()).has_point(px) and img.get_pixelv(px).a8 > 8:
						lo += 1
		t.eq(lo, 0, "%s: lớp trước che %d điểm vùng chơi" % [id, lo])
		# lá dừa phải lọt khung nhìn thật 270 × 480 (lề trái/phải chỉ lộ 7 px logic, lề dưới không lộ) — review M1: 0–14%
		t.check(float((meta as Dictionary).get("truoc_thay", 0.0)) >= 0.3,
				"%s: lớp trước chỉ %.0f%% lọt khung nhìn 270 × 480 (lá vô hình)" % [id, 100.0 * float((meta as Dictionary).get("truoc_thay", 0.0))])
	return true


## Cửa trống đồng không bị mảnh xếp theo y nào che: mọi pixel của dao_cu.png nằm trong khung cửa (cua.vung) có alpha 0, và cửa
## vẽ trên mảnh hàng 0 (cua.y_sap > 16). Review M1: dải vách hàng 0 (y_sap 16) đè nửa trên mặt trống.
func test_cua_khong_bi_che(t: Object) -> bool:
	for d: Dictionary in _cac_so_do():
		var id: String = str(d["id"])
		var co_cua := str((d["luoi"] as Array)[0]).contains("D")
		var meta: Variant = _json(DIR_NEN + id + "/phong.json")
		if not meta is Dictionary:
			continue
		var m: Dictionary = meta as Dictionary
		var cua: Variant = m.get("cua")
		t.eq(cua is Dictionary, co_cua, "%s: phong.json › cua khớp ô D hàng 0" % id)
		if not cua is Dictionary:
			continue
		t.check(int((cua as Dictionary)["y_sap"]) > 16, "%s: cửa phải vẽ trên mảnh hàng 0 (y_sap > 16)" % id)
		var v: Array = (cua as Dictionary)["vung"] as Array
		var r := Rect2(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
		var at: Image = _anh(DIR_NEN + id + "/" + str(m.get("dao_cu", ""))) if str(m.get("dao_cu", "")) != "" else null
		if at == null:
			continue
		var lo := 0
		for e: Variant in m.get("manh", []) as Array:
			var me: Dictionary = e as Dictionary
			var vu: Array = me["vung"] as Array
			var p := Vector2(float((me["vi_tri"] as Array)[0]), float((me["vi_tri"] as Array)[1]))
			var giao := Rect2(p, Vector2(float(vu[2]), float(vu[3])) / 4.0).intersection(r)
			if giao.size.x <= 0.0 or giao.size.y <= 0.0:
				continue
			# quét pixel tờ ghép nằm trong phần giao (bước 2 px texture)
			var x0 := int(floor((giao.position.x - p.x) * 4.0))
			var y0 := int(floor((giao.position.y - p.y) * 4.0))
			var x1 := int(ceil((giao.end.x - p.x) * 4.0))
			var y1 := int(ceil((giao.end.y - p.y) * 4.0))
			for yy: int in range(y0, y1, 2):
				for xx: int in range(x0, x1, 2):
					if xx < int(vu[2]) and yy < int(vu[3]) and at.get_pixel(int(vu[0]) + xx, int(vu[1]) + yy).a8 > 8:
						lo += 1
		t.eq(lo, 0, "%s: mảnh xếp theo y có %d pixel đè lên khung cửa" % [id, lo])
	return true


## Hình vẽ khớp ô va chạm (review M1: thạch nhũ c1_05 chỉ là 3 măng mảnh, 60% ô `#` vẫn là sàn): bộ nướng đo trên chính mặt nạ
## đã in — ô `#` của cụm trong lòng phòng phủ ≥ 70%, ô vách mép lộ ra vùng chơi ≥ 50% (mép lởm chởm + đá vụn lấp khe).
func test_hinh_khop_o_chan(t: Object) -> bool:
	for d: Dictionary in _cac_so_do():
		var id: String = str(d["id"])
		var meta: Variant = _json(DIR_NEN + id + "/phong.json")
		if not meta is Dictionary:
			continue
		var cp: Variant = (meta as Dictionary).get("chan_phu")
		t.check(cp is Dictionary, "%s: phong.json thiếu chan_phu (nướng lại)" % id)
		if not cp is Dictionary:
			continue
		var c: Dictionary = cp as Dictionary
		t.check(float(c["trong_min"]) >= 0.7, "%s: cụm # trong phòng chỉ phủ %.0f%% ô va chạm" % [id, 100.0 * float(c["trong_min"])])
		t.check(float(c["vach_min"]) >= 0.5, "%s: vách mép chỉ phủ %.0f%% ô va chạm" % [id, 100.0 * float(c["vach_min"])])
		t.eq((c["thieu"] as Array).size(), 0, "%s: ô vẽ lệch va chạm %s" % [id, str(c["thieu"])])
	return true


## Mỗi phòng chiến đấu có một điểm nhấn chính (06 §0.3; sơ đồ không có thì bộ nướng tự sinh và ghi diem_nhan_tu_sinh);
## điểm nhấn động (dong[]) trỏ tới ảnh có thật (review M1: 'vat_the_hd/bong_ngu_tinh.png' không tồn tại).
func test_diem_nhan_va_dong(t: Object) -> bool:
	for d: Dictionary in _cac_so_do():
		var id: String = str(d["id"])
		var meta: Variant = _json(DIR_NEN + id + "/phong.json")
		if not meta is Dictionary:
			continue
		var m: Dictionary = meta as Dictionary
		if str(d.get("loai", "chien_dau")) != "mieu":
			var co_chinh := false
			for e: Variant in (d.get("diem_nhan", []) as Array) + (m.get("diem_nhan_tu_sinh", []) as Array):
				if (e as Dictionary).get("chinh", false):
					co_chinh = true
			t.check(co_chinh, "%s: không có điểm nhấn chính (sơ đồ lẫn tự sinh)" % id)
		for e: Variant in m.get("dong", []) as Array:
			var de: Dictionary = e as Dictionary
			if de.has("anh"):
				t.check(load("res://assets/" + str(de["anh"])) != null, "%s: dong.%s trỏ ảnh không nạp được: %s" % [id, str(de.get("loai", "")), str(de["anh"])])
	return true


## Vật tương tác + cửa + lửa: đủ khung cho từng trạng thái lõi (props.hp, fuse, clam_state, lưới 16 mặt nạ × 2), neo trong khung.
func test_vat_the_hd(t: Object) -> bool:
	var k: Variant = _json(KHUNG_JSON)
	t.check(k is Dictionary, "thiếu khung_hinh.json")
	if not k is Dictionary:
		return true
	var kh: Dictionary = k as Dictionary
	var can := {
		"vat_the/vo_sanh.png": ["hp3", "hp2", "hp1", "vo"],
		"vat_the/vo_dau.png": ["hp2", "hp1", "chay", "no"],
		"vat_the/so_tai_tuong.png": ["khep", "he", "mo", "mo_het_ngoc"],
		"vat_the/cua_trong.png": ["dong", "sang", "mo"],
		"vat_the/lua.png": ["chay"],
		# dự phòng Miếu chưa nướng — HD, không còn tờ pixel (review M1)
		"vat_the/mieu.png": ["nhang"],
		"vat_the/den_da.png": ["lua"],
		# vỏ chương 2 (THIET_KE_MAN §4.1; kgd_vat_the_c2.py) — cùng tên hoạt cảnh với tờ chương 1 mà mỗi tờ thay
		"vat_the/c2_thung_tre.png": ["hp3", "hp2", "hp1", "vo"],
		"vat_the/c2_den_dau.png": ["hp2", "hp1", "chay", "no"],
		"vat_the/c2_long_chim.png": ["khep", "he", "mo", "mo_het_ngoc"],
		"vat_the/c2_cong.png": ["hp3", "hp2", "hp1", "vo"],
		"vat_the/c2_bay_kep.png": ["mo", "sap"],
		# vỏ chương 3 (THIET_KE_MAN §4.1; kgd_vat_the_c3.py) — gốc cây mục, nấm phấn, tổ ong mật, chiêng rừng, rễ trồi
		"vat_the/c3_goc_muc.png": ["hp3", "hp2", "hp1", "vo"],
		"vat_the/c3_nam_phan.png": ["hp2", "hp1", "chay", "no"],
		"vat_the/c3_to_ong.png": ["khep", "he", "mo", "mo_het_ngoc"],
		"vat_the/c3_chieng.png": ["san_sang", "nghi", "danh"],
		"vat_the/c3_re_troi.png": ["nut", "troi", "tuong"],
	}
	for rel: String in can:
		t.check(kh.has(rel), "thiếu %s" % rel)
		if not kh.has(rel):
			continue
		var e: Dictionary = kh[rel] as Dictionary
		t.eq(float(e.get("ti_le", 0.0)), 0.25, "%s: ti_le" % rel)
		var hc: Dictionary = e.get("hoat_canh", {}) as Dictionary
		for ten: String in can[rel]:
			t.check(hc.has(ten), "%s: thiếu hoạt cảnh %s" % [rel, ten])
		var w: int = int((e["khung_px"] as Array)[0])
		var h: int = int((e["khung_px"] as Array)[1])
		var c: Array = e["chan_px"] as Array
		t.check(int(c[0]) >= 0 and int(c[0]) < w and int(c[1]) >= 0 and int(c[1]) < h, "%s: chan_px ngoài khung" % rel)
		var img: Image = _anh("res://assets/" + rel)
		if img == null:
			continue
		for i: int in int(e.get("cot", 1)):
			t.check(not img.get_region(Rect2i(i * w, 0, w, h)).is_invisible(), "%s: khung %d rỗng" % [rel, i])
	var tl: Dictionary = kh.get("vat_the/c2_tro_lau.png", {}) as Dictionary
	t.check(not tl.is_empty(), "thiếu vat_the/c2_tro_lau.png")
	if not tl.is_empty():
		t.check((tl.get("hoat_canh", {}) as Dictionary).has("chay") and (tl.get("hoat_canh", {}) as Dictionary).has("tro"), "c2_tro_lau: thiếu chay/tro")
		t.eq(Vector2i(int((tl["khung_px"] as Array)[0]), int((tl["khung_px"] as Array)[1])), Vector2i(64, 64), "c2_tro_lau: ô 64 px = 1 ô")
	var lu: Dictionary = kh.get("vat_the/luoi.png", {}) as Dictionary
	t.check(not lu.is_empty(), "thiếu vat_the/luoi.png")
	if not lu.is_empty():
		t.eq(int(lu["cot"]) * int(lu["hang"]), 32, "lưới: 16 mặt nạ × 2 trạng thái")
		t.eq(Vector2i(int((lu["khung_px"] as Array)[0]), int((lu["khung_px"] as Array)[1])), Vector2i(64, 64), "lưới: ô 64 px = 1 ô lưới")
	return true


## Bước nhập sau khi nướng (kgd_phong.py bat_mipmap) chỉ sửa `.import` của sơ đồ vừa nướng — lỗi 29/10: `kgd_phong.py c3_01` đổi kiểu nén
## nền MỌI phòng chương 1/2. Tự kiểm bằng python (`--kiem-pham-vi-nhap`: thay kg_import.nen_lossy bằng bản ghi, nướng-nhập "c1_01", mọi
## lớp truyền vào phải thuộc nen_phong/c1_01/). Thiếu python3 → bỏ qua có cảnh báo (như kiem_mau).
func test_buoc_nhap_chi_cham_phong_vua_nuong(t: Object) -> bool:
	var out: Array = []
	var code: int = OS.execute("python3", PackedStringArray([ProjectSettings.globalize_path("res://tools/sinh_hinh/kgd_phong.py"),
			"--kiem-pham-vi-nhap"]), out, true)
	var txt := "\n".join(out)
	if code != 0 and not txt.contains("kiem_pham_vi_nhap"):
		push_warning("bỏ qua kiểm phạm vi nhập: không chạy được python3 tools/sinh_hinh/kgd_phong.py")
		return true
	t.eq(code, 0, "kgd_phong.py --kiem-pham-vi-nhap: %s" % txt.strip_edges())
	return true


## Giao diện HD mới (mockup_the, mockup_tran): có tờ, ti_le 0,25, nạp được.
func test_giao_dien_hd(t: Object) -> bool:
	var kh_co := {"ui/bieu_tuong_ky_nang.png": Vector2(32, 32), "ui/bieu_tuong_hoi_mau.png": Vector2(32, 32),
			"ui/nut_nho.png": Vector2(24, 24)}
	var k: Variant = _json(KHUNG_JSON)
	if not k is Dictionary:
		return true
	var kh: Dictionary = k as Dictionary
	for rel: String in ["ui/the_ky_nang.png", "ui/hud_dai.png", "ui/thanh.png", "ui/hud.png", "ui/tien.png", "ui/nut_nho.png", "ui/nut.png",
			"ui/bang_tieu_de.png", "ui/khung_9.png", "ui/num_can.png", "ui/banh_xe_ngu_hanh.png", "ui/dau_trien.png", "ui/tia_nen.png",
			"ui/bieu_tuong_ky_nang.png", "ui/bieu_tuong_hanh.png", "ui/bieu_tuong_hoi_mau.png"]:
		t.check(kh.has(rel), "thiếu mục %s" % rel)
		if kh.has(rel):
			t.eq(float((kh[rel] as Dictionary).get("ti_le", 0.0)), 0.25, "%s: ti_le" % rel)
		t.check(load("res://assets/" + rel) != null, "không nạp được %s" % rel)
	# cỡ HIỂN THỊ (px logic) = khung_px × ti_le — hợp đồng với F (UiKit.cell phải nhân ti_le, giao việc F.7): biểu tượng kỹ năng
	# và Hồi máu 32 × 32 (05 §6), nút nhỏ 24 × 24 (vùng chạm 36 do F nới)
	for rel: String in kh_co:
		if kh.has(rel):
			var e: Dictionary = kh[rel] as Dictionary
			var kp: Array = e.get("khung_px", e.get("khung", [0, 0])) as Array
			var co := Vector2(float(kp[0]), float(kp[1])) * float(e.get("ti_le", 1.0))
			t.eq(co, kh_co[rel], "%s: cỡ hiển thị logic" % rel)
	var bx: Dictionary = kh.get("ui/banh_xe_ngu_hanh.png", {}) as Dictionary
	if not bx.is_empty():
		t.eq((bx["thu_tu"] as Array).size(), 6, "bánh xe: nền + 5 lớp sáng hành")
	return true


## Phông số vector có viền: so_vien.ttf nhập MSDF, đủ chữ số / dấu / "Né!", "Độn!", "Cháy"; LabelSettings có viền mực.
func test_phong_so_msdf(t: Object) -> bool:
	var f: FontFile = load("res://assets/phong/so_vien.ttf") as FontFile
	t.check(f != null, "không nạp được phong/so_vien.ttf")
	if f == null:
		return true
	t.check(f.multichannel_signed_distance_field, "so_vien.ttf phải nhập MSDF (multichannel_signed_distance_field)")
	var chu := "0123456789+-/%×.Né!Độn Cháy"
	for i: int in chu.length():
		t.check(f.has_char(chu.unicode_at(i)), "so_vien thiếu '%s'" % chu[i])
	for ten: String in ["so_vien_thuong", "so_vien_chi_mang", "so_vien_vang", "so_vien_ne", "so_vien_hud"]:
		var ls: LabelSettings = load("res://assets/phong/%s.tres" % ten) as LabelSettings
		t.check(ls != null, "không nạp được %s.tres" % ten)
		if ls != null:
			t.check(ls.font == f, "%s: font = so_vien.ttf" % ten)
			t.check(ls.outline_size >= 3, "%s: có viền" % ten)
			t.check(ls.outline_color.get_luminance() < 0.15, "%s: viền màu mực" % ten)
	return true


## Rết Tinh Ác Mộng D (story 006): vệt độc của lõi (`poison_pts`) thành vũng vẽ được ở WorldView (lớp Shadows) — bò A trong Ác Mộng
## phải ra ≥ 1 vũng có k > 0; Thường thì 0.
func test_vet_doc_ret_tinh_thanh_vung(t: Object) -> bool:
	for am: bool in [true, false]:
		var st := RunState.new()
		st.seed_value = 5
		st.chapter = 3
		st.difficulty = "ac_mong" if am else "thuong"
		st.debug = {"phong_dau": 10, "bat_tu": true}
		var w := World.new()
		w.start(st.to_header(), RulesData.load_dir(RulesData.DATA_DIR))
		var nhieu := 0
		for i in World.steps(12.0):
			w.step(InputFrame.new())
			nhieu = maxi(nhieu, WorldView.poison_blobs(w).size())
		if am:
			t.check(nhieu >= 4, "Ác Mộng: Rết Tinh bò để lại vũng độc (%d)" % nhieu)
		else:
			t.eq(nhieu, 0, "Thường: không vũng độc")
	return true
