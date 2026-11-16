extends RefCounted
## Test hình HD Khắc gỗ & Mực của luồng D (docs/06 §0, HUONG.md): Long Quân, vũ khí cầm tay, quái chương 1, Thuồng Luồng + rồng nước,
## đạn, hiệu ứng, shader. Kiểm số liệu khung_hinh.json khớp PNG thật, neo nằm trong khung, khung không rỗng, mảnh 16 hướng không chạm mép,
## hợp đồng neo bắn với lõi (B) không đổi, đĩa đạn 3 vòng đúng màu dành riêng, mipmap + nén VRAM bật, cỡ tờ trong trần atlas,
## hiệu ứng mực/nổ ĐẶC mọi khung (06 §0.1: không mờ dần), nổ nhũ sáng hơn nổ thường, Cua Đá giơ càng đọc được, shader biên dịch +
## đúng màu son, và tools/kiem_mau.py ĐẠT (07 §9.1). Sinh lại hình: python3 tools/sinh_hinh/tat_ca.py --chi=D (rồi --import).
## Giới hạn: test chạy --headless (renderer Dummy không vẽ) nên KHÔNG dựng được shader ra ảnh; shader được kiểm bằng biên dịch +
## uniform + hằng số khớp mô phỏng CPU (kg_xem._tinh_anh → tools/out/xem_tinh_anh_cpu.png). Ảnh GPU thật: chụp trên Pixel 3
## (tools/pixel3.sh choi --canh=tinh_anh --anh=...), KHÔNG mở cửa sổ Godot trên Mac.
## Quy ước tests/run_tests.gd: hàm test_*(t) gọi t.check / t.eq, trả true ở cuối.

const KHUNG_JSON: String = "res://assets/khung_hinh.json"
const TI_LE: float = 0.25
const DAN_A: String = "FF3C8E"
const DAN_B: String = "B8FF2E"
## Tờ HD của luồng D (cỡ khung px texture).
const TO_D: PackedStringArray = [
	"nhan_vat/long_quan.png", "nhan_vat/vu_khi_tay.png", "fx/vong_nguoi_choi.png",
	"quai/c1_tom_binh.png", "quai/c1_cua_da.png", "quai/c1_sua_lua.png", "quai/c1_ca_kiem.png", "quai/c1_oc_muon_hon.png", "quai/c1_oc_con.png",
	"dan/dan_dich_a.png", "dan/dan_dich_b.png", "dan/lao.png", "dan/lao_sat_nung.png",
	"fx/trung.png", "fx/chet.png", "fx/no.png", "fx/long_khi.png", "fx/nhat.png", "fx/song_nuoc.png", "fx/vet_nuoc.png", "fx/bong_lan.png",
	"fx/bao_truoc.png", "fx/gach_son.png", "fx/dau_trang_thai.png", "fx/xoay_nuoc.png", "vat_pham/vo_so.png", "ho_ve/ran_nuoc.png", "ho_ve/chim_lac.png",
	"fx/no_vo_dau.png", "fx/chay_sem.png", "fx/bot_troi.png",
	# M2 (luồng D): Ngư Tinh pha 3, Nỏ, kỹ năng Mộc / Thổ / Song Kỹ, đòn Ngư Tinh
	"vat_the/lo_ren.png", "dan/sat_nung.png", "dan/no.png", "dan/no_sat_nung.png", "dan/manh_dong.png", "ho_ve/rua_vang.png",
	"fx/khien_dat.png", "fx/rung_dat.png", "fx/hoi_mau.png", "fx/re_troi.png", "fx/mua_bac.png", "fx/dung_nham.png", "fx/hut.png",
	"fx/song_quet.png", "fx/gach_cham.png", "fx/chem.png",
	# M3 (luồng D): quái chương 2 + bóng giả Hồ Ly, Rìu Xéo bay (chi tiết: tests/test_hinh_c2.gd)
	"quai/c2_cao_lua.png", "quai/c2_ma_troi.png", "quai/c2_doi_dem.png", "quai/c2_ho_ly.png", "quai/c2_ho_ly_gia.png", "quai/c2_yeu_binh.png",
	"dan/riu.png",
	# M4 (luồng D, story 006): quái chương 3 + Mầm Gỗ, trống đồng trên giá, dùi, Long Châu bay (chi tiết: tests/test_hinh_c3.gd)
	"quai/c3_nam_doc.png", "quai/c3_re_quy.png", "quai/c3_ong_vo_ve.png", "quai/c3_khi_nem.png", "quai/c3_moc_nhan.png", "quai/c3_mam_go.png",
	"vat_the/trong_dong.png", "nhan_vat/dui_trong.png", "dan/long_chau.png",
]
const CHUOI_D: PackedStringArray = ["trum/thuong_luong.png", "nhan_vat/rong_nuoc.png", "trum/ngu_tinh.png", "trum/cao_ba_duoi.png", "trum/ho_tinh.png",
	"trum/ret_tinh.png", "trum/moc_tinh.png"]
## Thư mục asset của luồng D: mọi PNG trong đó phải có mục khung_hinh.json (06: mọi hình sinh bằng code — mục json do mã sinh ghi).
const THU_MUC_D: PackedStringArray = ["nhan_vat", "quai", "trum", "dan", "fx", "ho_ve", "vat_pham"]
## Thư mục nén VRAM (khớp tools/sinh_hinh/kg_import.py NEN_VRAM_THU_MUC; dan/ để nguyên — view cắt khung, màu lõi đạn dành riêng).
const THU_MUC_NEN: PackedStringArray = ["nhan_vat", "quai", "trum", "fx", "ho_ve", "vat_pham", "ui", "vat_the", "tranh", "thu_tich"]
## Trần cạnh tờ (HUONG §11: atlas 2048²) — mọi tờ của D, kể cả tờ 16 hướng (view F đọc `cot`/`hang`: lao 8 × 2, chuỗi đốt xếp theo khối).
const CANH_TOI_DA: int = 2048
## Tờ chuỗi đốt được in thưa hơn ×4 để vừa 2048² (`px_logic`, ti_le = 1 / px_logic) — không dưới 3 px/logic (Pixel 3 vẽ 4 px/logic).
const PX_LOGIC_TOI_THIEU: float = 3.0
const DATA_NGUOI_CHOI: String = "res://assets/data/nguoi_choi.json"


func _khung() -> Dictionary:
	if not FileAccess.file_exists(KHUNG_JSON):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(KHUNG_JSON))
	return v as Dictionary if v is Dictionary else {}


func _anh(rel: String) -> Image:
	var p: String = ProjectSettings.globalize_path("res://assets/" + rel)
	return Image.load_from_file(p) if FileAccess.file_exists(p) else null


func _v2(a: Variant) -> Vector2i:
	return Vector2i(int((a as Array)[0]), int((a as Array)[1]))


func _trong(p: Vector2i, co: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < co.x and p.y < co.y


## Ô i của lưới khung đều.
func _o(img: Image, co: Vector2i, cot: int, i: int) -> Image:
	return img.get_region(Rect2i((i % cot) * co.x, (i / cot) * co.y, co.x, co.y))


## Có pixel alpha > 0,1 trong bán kính r quanh p?
func _co_hinh_gan(o: Image, p: Vector2i, r: int) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := p + Vector2i(dx, dy)
			if _trong(q, o.get_size()) and o.get_pixel(q.x, q.y).a > 0.1:
				return true
	return false


func _cham_mep(o: Image) -> bool:
	for x in o.get_width():
		if o.get_pixel(x, 0).a > 0.1 or o.get_pixel(x, o.get_height() - 1).a > 0.1:
			return true
	for y in o.get_height():
		if o.get_pixel(0, y).a > 0.1 or o.get_pixel(o.get_width() - 1, y).a > 0.1:
			return true
	return false


func test_to_hd_dung_co(t: Object) -> bool:
	var k: Dictionary = _khung()
	t.check(not k.is_empty(), "thiếu khung_hinh.json (python3 tools/sinh_hinh/tat_ca.py --chi=D)")
	for rel: String in TO_D:
		var e: Dictionary = k.get(rel, {}) as Dictionary
		t.check(not e.is_empty(), "khung_hinh.json thiếu %s" % rel)
		if e.is_empty():
			continue
		t.eq(float(e.get("ti_le", 0.0)), TI_LE, "%s: ti_le 0,25 (texture ×4, 06 §0.3)" % rel)
		var img: Image = _anh(rel)
		t.check(img != null, "không đọc được %s" % rel)
		var tex: Texture2D = load("res://assets/" + rel) as Texture2D
		t.check(tex != null, "không nạp được %s (chạy --import)" % rel)
		if img == null or not e.has("khung_px"):
			continue
		var co := _v2(e["khung_px"])
		var cot: int = int(e.get("cot", 1))
		var hang: int = int(e.get("hang", 1))
		t.eq(img.get_size(), Vector2i(co.x * cot, co.y * hang), "%s: cỡ PNG = khung_px × cot/hang" % rel)
		if not rel.begins_with("quai/"):
			t.eq(_v2(e["khung"]), co, "%s: khung = khung_px (tờ không phải quai/*)" % rel)
		var hc: Dictionary = e.get("hoat_canh", {}) as Dictionary
		for ten: String in hc:
			for i: Variant in hc[ten] as Array:
				t.check(int(i) >= 0 and int(i) < cot * hang, "%s: hoat_canh.%s khung %d ngoài tờ" % [rel, ten, int(i)])
		# mọi ô dùng tới đều có hình
		var n: int = cot * hang if hc.is_empty() else 0
		for ten: String in hc:
			for i: Variant in hc[ten] as Array:
				n = maxi(n, int(i) + 1)
		for i in n:
			t.check(not _o(img, co, cot, i).is_invisible(), "%s: khung %d rỗng" % [rel, i])
	return true


func test_long_quan_hd(t: Object) -> bool:
	var e: Dictionary = _khung().get("nhan_vat/long_quan.png", {}) as Dictionary
	var img: Image = _anh("nhan_vat/long_quan.png")
	t.check(not e.is_empty() and img != null, "thiếu long_quan")
	if e.is_empty() or img == null:
		return true
	var co := _v2(e["khung_px"])
	# chơi thử lượt 2: hình ×1,4 (mockup ~2,5 ô), hitbox giữ 4 logic — khung 272 px (68 logic)
	t.eq(co, Vector2i(312, 312), "khung Long Quân 312 px (hình ×1,6 — chơi thử lượt 3)")
	var cao := float(_v2(e["chan"]).y - _v2(e["tam_hitbox"]).y) * TI_LE
	t.check(cao >= 16.0, "ngực cách chân ≥ 16 logic (hình to ×1,4): %.1f" % cao)
	var hc: Dictionary = e["hoat_canh"] as Dictionary
	var dem: int = 0
	for ten: String in hc:
		dem += (hc[ten] as Array).size()
	t.eq(dem, 24, "đủ 24 khung (06 §3.1)")
	t.eq(int(e["ban_kinh_hitbox"]), 4, "hitbox bán kính 4 logic")
	t.check(_trong(_v2(e["tam_hitbox"]), co) and _trong(_v2(e["chan"]), co), "tâm hitbox, chân trong khung")
	var neo: Array = e["neo_tay"] as Array
	t.eq(neo.size(), 24, "mỗi khung một neo tay")
	for i in 20:
		var o := _o(img, co, int(e["cot"]), i)
		t.check(not _cham_mep(o), "Long Quân khung %d chạm mép" % i)
		t.check(_co_hinh_gan(o, _v2(neo[i]), 8), "neo tay khung %d không nằm trên hình (bàn tay)" % i)
		# hình đứng trên chân: có hình ngay trên điểm chân
		t.check(_co_hinh_gan(o, _v2(e["chan"]) - Vector2i(0, 6), 14), "khung %d không có chân ở `chan`" % i)
	for i in range(20, 24):
		t.check(not _cham_mep(_o(img, co, int(e["cot"]), i)), "Long Quân khung chết %d chạm mép" % i)
	var vk: Dictionary = _khung().get("nhan_vat/vu_khi_tay.png", {}) as Dictionary
	t.eq((vk.get("neo_cam", []) as Array).size(), 2, "vu_khi_tay: neo_cam cho 2 cột")
	return true


## Hợp đồng lõi: khóa logic của quai/* không đổi (B chép vào assets/data/quai.json) và hình HD vẽ mũi kìm đúng chỗ lõi sinh đạn.
func test_quai_hd_neo(t: Object) -> bool:
	var k: Dictionary = _khung()
	var rules: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/quai.json"))
	var quai: Dictionary = {}
	if rules is Dictionary:
		for q: Variant in (rules as Dictionary).get("quai", []) as Array:
			quai[str((q as Dictionary).get("id", ""))] = q
	for id: String in ["tom_binh", "cua_da", "sua_lua", "ca_kiem", "oc_muon_hon", "oc_con"]:
		var rel := "quai/c1_%s.png" % id
		var e: Dictionary = k.get(rel, {}) as Dictionary
		var img: Image = _anh(rel)
		if e.is_empty() or img == null:
			t.check(false, "thiếu " + rel)
			continue
		var co := _v2(e["khung_px"])
		var tam := _v2(e["tam_px"])
		t.eq(tam.x, co.x / 2, "%s: tam_px giữa khung theo chiều ngang (lật ngang không xô)" % id)
		t.eq(str(e.get("huong_ve", "")), "phai", "%s vẽ nhìn phải" % id)
		t.eq((e.get("mau_hat_hex", []) as Array).size(), 2, "%s: 2 màu hạt" % id)
		var cot: int = int(e["cot"])
		for i in cot:
			t.check(not _cham_mep(_o(img, co, cot, i)), "%s khung %d chạm mép" % [id, i])
		var ps: Dictionary = (quai.get(id, {}) as Dictionary).get("tham_so_ai", {}) as Dictionary
		if not ps.is_empty():
			t.eq(ps.get("tam"), e.get("tam"), "%s: tam logic khớp quai.json" % id)
			t.eq(ps.get("khung"), e.get("khung"), "%s: khung logic khớp quai.json" % id)
		var lt := _v2(e["tam"])
		var neo_ds: Array = []
		if e.has("neo_ban"):
			neo_ds = [[e["neo_ban"], e["neo_ban_px"]]]
		elif e.has("neo_ban_ds"):
			for j in (e["neo_ban_ds"] as Array).size():
				neo_ds.append([(e["neo_ban_ds"] as Array)[j], (e["neo_ban_ds_px"] as Array)[j]])
		for cap: Array in neo_ds:
			var nl := _v2(cap[0])
			var np := _v2(cap[1])
			t.eq(np, tam + (nl - lt) * 4, "%s: neo_ban_px = tam_px + 4 × (neo_ban − tam)" % id)
			t.check(_trong(np, co), "%s: neo_ban_px trong khung" % id)
			t.check(_co_hinh_gan(_o(img, co, cot, 2), np, 10), "%s: khung ra đòn có hình (kìm/càng) ở neo bắn %s" % [id, str(np)])
	return true


## Chơi thử lượt 2: tờ chuỗi đốt là tờ MỘT HƯỚNG (`kieu` "xoay": ChainView xoay mảnh theo hướng, lật dọc khi `lat` và sang trái) — in ở
## 4 px/logic (nét 1 : 1 trên Pixel 3), nhẹ hơn tờ 16 hướng ~10 lần. Rồng: đầu + DẢI THÂN LIỀN (view uốn theo vết + sóng chữ S) + mây.
func test_chuoi_mot_huong(t: Object) -> bool:
	var k: Dictionary = _khung()
	for rel: String in CHUOI_D:
		var e: Dictionary = k.get(rel, {}) as Dictionary
		var img: Image = _anh(rel)
		t.check(not e.is_empty() and img != null, "thiếu " + rel)
		if e.is_empty() or img == null:
			continue
		t.eq(str(e.get("kieu", "")), "xoay", "%s: tờ một hướng (kieu xoay)" % rel)
		var px: float = float(e.get("px_logic", 1.0 / maxf(0.0001, float(e.get("ti_le", TI_LE)))))
		t.check(px >= PX_LOGIC_TOI_THIEU and px <= 4.0 + 0.001, "%s: px_logic %.2f ngoài [3, 4]" % [rel, px])
		t.near(float(e.get("ti_le", 0.0)) * px, 1.0, 0.001, "%s: ti_le = 1 / px_logic" % rel)
		var manh: Dictionary = e["manh"] as Dictionary
		for ten: String in manh:
			var m: Dictionary = manh[ten] as Dictionary
			var co := _v2(m["khung"])
			var r := Rect2i(int(m["x"]), int(m["y"]), co.x, co.y)
			t.check(Rect2i(Vector2i.ZERO, img.get_size()).encloses(r), "%s %s: vùng ngoài ảnh" % [rel, ten])
			t.check(_trong(_v2(m.get("tam", [-1, -1])), co), "%s %s: tam (gốc mảnh) trong ô" % [rel, ten])
			if not Rect2i(Vector2i.ZERO, img.get_size()).encloses(r):
				continue
			var o: Image = img.get_region(r)
			t.check(not o.is_invisible(), "%s %s rỗng" % [rel, ten])
			t.check(not _cham_mep(o), "%s %s chạm mép" % [rel, ten])
	var tl: Dictionary = k.get("trum/thuong_luong.png", {}) as Dictionary
	t.eq(tl.get("ban_kinh_goi_y", {}), {"dau": 9.0, "dot": 6.0, "duoi": 5.0}, "Thuồng Luồng: hb gợi ý khớp assets/data/trum (B)")
	for ten: String in ["dau_ngam", "dau_ha", "dot", "duoi"]:
		t.check((tl.get("manh", {}) as Dictionary).has(ten), "Thuồng Luồng: có mảnh %s" % ten)
	var dau_tl := _v2(((tl.get("manh", {}) as Dictionary).get("dau_ngam", {"khung": [0, 0]}) as Dictionary)["khung"])
	t.check(float(dau_tl.y) * TI_LE >= 72.0, "Thuồng Luồng: đầu + mào ≥ 72 logic (×1,3 — chơi thử lượt 2): %.0f" % (float(dau_tl.y) * TI_LE))
	var rg: Dictionary = k.get("nhan_vat/rong_nuoc.png", {}) as Dictionary
	t.eq(int(rg.get("ban_kinh_cham", 0)), 14, "rồng: bán kính chạm 14 (02 §3)")
	var rm: Dictionary = rg.get("manh", {}) as Dictionary
	for ten: String in ["dau_ngam", "dau_gam", "than_dai", "may_a", "may_b"]:
		t.check(rm.has(ten), "rồng: có mảnh %s" % ten)
	var td: Dictionary = rg.get("than_dai", {}) as Dictionary
	t.eq(str(td.get("manh", "")), "than_dai", "rồng: than_dai trỏ mảnh dải thân")
	t.check(float(td.get("s_cuoi", 0.0)) > float(td.get("s_dau", 0.0)) + 96.0 and int(td.get("so_doan", 0)) >= 16,
		"rồng: dải thân dài ≥ 6 ô, ≥ 16 đoạn lưới")
	if rm.has("than_dai"):
		# dải đủ dài cho s_dau..s_cuoi (x = tam.x − s × px_logic nằm trong ô)
		var m: Dictionary = rm["than_dai"] as Dictionary
		var x_cuoi := float((m["tam"] as Array)[0]) - float(td.get("s_cuoi", 0.0)) * float(rg.get("px_logic", 4.0))
		t.check(x_cuoi >= 0.0, "rồng: dải thân chứa tới s_cuoi (x %.0f)" % x_cuoi)
	# chơi thử lượt 2: "rồng 3–4 ô" → 8–10 ô; đầu cỡ đầu trùm
	t.check(float(rg.get("dai_logic", 0.0)) >= 128.0, "rồng: dài ≥ 8 ô (128 logic): %.0f" % float(rg.get("dai_logic", 0.0)))
	var dau_rg := _v2((rm.get("dau_ngam", {"khung": [0, 0]}) as Dictionary)["khung"])
	t.check(float(dau_rg.x) * TI_LE >= 80.0, "rồng: ô đầu ≥ 80 logic (đầu ≈ 55 logic kể bờm)")
	for key: String in ["bien_do", "buoc_song", "tan_so", "tu_s", "du_s"]:
		t.check((rg.get("song", {}) as Dictionary).has(key), "rồng: song.%s" % key)
	return true


## Rồng bản 3 trong ChainView (D sửa phần vẽ rồng): vết lướt đủ dài, dải thân thành lưới tam giác đúng cỡ, UV trong tờ, rồng duỗi
## thẳng dài ≈ s_cuoi sau đầu, phóng bật 0,65 → 1. Mảnh tờ một hướng xoay + lật dọc khi sang trái.
func test_rong_ve_theo_vet(t: Object) -> bool:
	var k: Dictionary = _khung()
	var cv := ChainView.new()
	cv._frames = k
	var sh: Dictionary = cv._sheet("nhan_vat/rong_nuoc.png")
	t.check(bool(sh.get("xoay", false)), "rồng: ChainView nhận tờ một hướng")
	var meta: Dictionary = sh.get("meta", {}) as Dictionary
	var td: Dictionary = meta.get("than_dai", {}) as Dictionary
	var head := Vector2(100, 300)
	cv._dragon_track(head, Vector2.UP, float(td.get("s_cuoi", 120.0)) * 1.25 + 24.0, 0.0)
	t.check(cv._dr_len[cv._dr_len.size() - 1] >= float(td.get("s_cuoi", 120.0)), "vết đủ dài cho cả thân")
	var song := PackedFloat32Array([0.0, 120.0, 1.1, 12.0, 46.0])   # biên độ 0: thân thẳng
	var m: Dictionary = (sh.get("manh", {}) as Dictionary).get("than_dai", {}) as Dictionary
	var st: Dictionary = cv._dragon_strip(sh, m, td, song, 1.0)
	t.check(not st.is_empty(), "dựng được dải thân")
	if not st.is_empty():
		var n := int(td.get("so_doan", 30))
		var pts: PackedVector2Array = st["pts"]
		var uvs: PackedVector2Array = st["uvs"]
		t.eq(pts.size(), 2 * (n + 1), "2 điểm mỗi mặt cắt")
		t.eq((st["idx"] as PackedInt32Array).size(), 6 * n, "2 tam giác mỗi đoạn")
		var ok_uv := true
		for uv in uvs:
			ok_uv = ok_uv and uv.x >= -0.001 and uv.x <= 1.001 and uv.y >= -0.001 and uv.y <= 1.001
		t.check(ok_uv, "UV trong tờ")
		var duoi := (pts[pts.size() - 1] + pts[pts.size() - 2]) / 2.0
		t.near(duoi.y - head.y, float(td.get("s_cuoi", 0.0)), 2.0, "thân duỗi thẳng sau đầu (lướt lên → thân phía dưới)")
		t.near(duoi.x, head.x, 2.0, "thân thẳng khi biên độ sóng 0")
		t.check(pts[0].distance_to(pts[1]) * 0.5 >= float(meta.get("ban_kinh_than", 10.0)), "dải đủ dày (≥ bán kính thân)")
	t.near(ChainView.dragon_pop(0.0), 0.65, 0.001, "phóng bật: bắt đầu 0,65")
	t.near(ChainView.dragon_pop(ChainView.DRAGON_POP_TIME), 1.0, 0.001, "phóng bật: về 1 sau 0,32 s")
	t.check(ChainView.dragon_pop(0.14) > 1.1, "phóng bật: vượt 1,1 lúc 0,14 s")
	# mảnh xoay: đầu (lat) sang trái lật dọc, thân không lật
	cv._items.clear()
	var dau: Dictionary = (sh.get("manh", {}) as Dictionary).get("dau_ngam", {}) as Dictionary
	cv._add_rot_piece(sh, dau, Vector2.ZERO, Vector2.LEFT, 0.25, false)
	cv._add_rot_piece(sh, m, Vector2.ZERO, Vector2.LEFT, 0.25, false)
	if cv._items.size() == 2:
		t.check(float(cv._items[0]["ky"]) < 0.0, "đầu sang trái: lật dọc")
		t.check(float(cv._items[1]["ky"]) > 0.0, "thân không lật")
		t.near(float(cv._items[0]["rot"]), PI, 0.001, "xoay theo hướng")
	cv.free()
	return true


## HUONG §6.1: đạn địch là đĩa 3 vòng — tâm lõi đúng màu dành riêng, vòng ngoài cùng là mực tối, giữa là quầng sáng.
func test_dan_dia_3_vong(t: Object) -> bool:
	var k: Dictionary = _khung()
	for cap: Array in [["dan/dan_dich_a.png", DAN_A], ["dan/dan_dich_b.png", DAN_B]]:
		var e: Dictionary = k.get(str(cap[0]), {}) as Dictionary
		var img: Image = _anh(str(cap[0]))
		if e.is_empty() or img == null:
			t.check(false, "thiếu " + str(cap[0]))
			continue
		var co := _v2(e["khung_px"])
		var bk: Array = e["ban_kinh_theo_hang"] as Array
		t.eq(e.get("co_theo_hang"), [6.0, 8.0, 10.0], "%s: hàng cỡ 6/8/10 (đường kính logic)" % cap[0])
		for h in 3:
			var o := _o(img, co, 2, h * 2)
			var c := co / 2
			t.eq(o.get_pixel(c.x + 1, c.y + 1).to_html(false).to_upper(), str(cap[1]), "%s hàng %d: tâm lõi đúng màu" % [cap[0], h])
			var r := int(((e.get("ban_kinh_ngoai_px_theo_hang", []) as Array) + [int(bk[h]) * 4 + 6])[h])
			t.eq(r, int(bk[h]) * 4 + 6, "%s hàng %d: bán kính ngoài = 4r + 6 px (cỡ mockup, vành + quầng ngoài hitbox)" % [cap[0], h])
			var vanh: Color = o.get_pixel(c.x + r - 1, c.y)
			t.check(vanh.get_luminance() < 0.2 and vanh.a > 0.8, "%s hàng %d: vành ngoài là mực" % [cap[0], h])
			var quang: Color = o.get_pixel(c.x + r - 5, c.y)
			t.check(quang.get_luminance() > 0.8, "%s hàng %d: quầng điệp sáng giữa vành và lõi" % [cap[0], h])
			var vua: int = int((e.get("khung_theo_hang", [co.x, co.x, co.x]) as Array)[h])
			t.check(vua >= 2 * r + 2 and vua <= co.x, "%s hàng %d: ô vừa khít %d chứa đĩa bán kính %d" % [cap[0], h, vua, r])
		t.eq(float(e.get("ti_le_hien", 0.0)), 1.0, "%s: vẽ 1 : 1 (không nhân thêm hệ số hiển thị)" % cap[0])
	for rel: String in ["dan/lao.png", "dan/lao_sat_nung.png", "dan/no.png", "dan/no_sat_nung.png", "dan/manh_dong.png"]:
		var e2: Dictionary = k.get(rel, {}) as Dictionary
		t.eq(int(e2.get("so_huong", 0)), 16, "%s: 16 hướng" % rel)
	# 06 §3.2: dan/sat_nung.png = Khối Sắt Nung ném vào miệng Ngư Tinh (M2, kg_ngu_tinh) — lao kỹ năng là dan/lao_sat_nung.png
	t.check((k.get("dan/sat_nung.png", {}) as Dictionary).has("hoat_canh") and not (k.get("dan/sat_nung.png", {}) as Dictionary).has("so_huong"),
			"dan/sat_nung.png là khối sắt Ngư Tinh (mang / bay / tan), không phải lao 16 hướng")
	# đòn ta không dùng son (HUONG §4/§6.3: son = nguy hiểm): lao / tên nỏ sắt nung không có pixel son
	for rel_n: String in ["dan/lao_sat_nung.png", "dan/no_sat_nung.png"]:
		var ln: Image = _anh(rel_n)
		if ln == null:
			continue
		var son := Color("#BE3A26")
		var dem_son: int = 0
		for y in range(0, ln.get_height(), 2):
			for x in range(0, ln.get_width(), 2):
				var c: Color = ln.get_pixel(x, y)
				if c.a > 0.5 and absf(c.r - son.r) + absf(c.g - son.g) + absf(c.b - son.b) < 0.18:
					dem_son += 1
		t.eq(dem_son, 0, "%s: không có pixel son (đòn ta = nghệ/trắng)" % rel_n)
	return true


## Mọi PNG trong thư mục của D có mục khung_hinh.json (mục do mã sinh ghi — PNG mồ côi = không còn mã sinh, review 19/10).
func test_png_co_muc_khung(t: Object) -> bool:
	var k: Dictionary = _khung()
	for tm: String in THU_MUC_D:
		var d := DirAccess.open("res://assets/" + tm)
		if d == null:
			continue
		for f: String in d.get_files():
			if f.get_extension() == "png":
				t.check(k.has(tm + "/" + f), "%s/%s không có mục trong khung_hinh.json (không có mã sinh?)" % [tm, f])
	return true


func test_mipmap_bat(t: Object) -> bool:
	for rel: String in TO_D + CHUOI_D:
		var p := "res://assets/%s.import" % rel
		if not FileAccess.file_exists(p):
			t.check(false, "%s chưa nhập (--import)" % rel)
			continue
		var imp: String = FileAccess.get_file_as_string(p)
		t.check(imp.find("mipmaps/generate=true") >= 0,
				"%s: chưa bật mipmap (python3 tools/sinh_hinh/kg_import.py rồi --import)" % rel)
		# HUONG §11 / review 19/10 mục 8: tờ HD nén VRAM (BPTC máy tính / ASTC điện thoại), trừ dan/. Story 007 (kg_import mục 6): Basis
		# UASTC (mode 4) — chuyển mã ASTC 4×4 trên điện thoại, cùng bộ nhớ, tệp APK nhỏ hơn nhiều; ASTC thô (mode 2 + hq) vẫn nhận.
		if THU_MUC_NEN.has(rel.get_slice("/", 0)):
			t.check(imp.find("compress/mode=4") >= 0 or (imp.find("compress/mode=2") >= 0 and imp.find("compress/high_quality=true") >= 0),
					"%s: chưa nén VRAM chất lượng cao / Basis (python3 tools/sinh_hinh/kg_import.py rồi --import)" % rel)
	return true


## Tồn M1 (Pixel 3 PSS 432 MB > 250, 07 §10) → M2: `nen.png` + `dao_cu.png` nén VRAM (`compress/mode=2`: ETC2 4/8 bit/px hoặc ASTC 4×4
## 8 bit/px) KHI bản đã giải vẫn đạt kiem_mau, không thì lossless (kg_import.py mục 5; test_nen_phong_vram_giai kiểm bản đã giải);
## truoc / trieu lossless (APK ≤ 80 MB); tắt mipmap mọi lớp.
func test_nen_phong_vram(t: Object) -> bool:
	var goc := "res://assets/nen_phong/"
	var dem := 0
	for d: String in DirAccess.get_directories_at(goc):
		for f: String in DirAccess.get_files_at(goc + d):
			if f.get_extension() != "png":
				continue
			var p := goc + d + "/" + f + ".import"
			if not FileAccess.file_exists(p):
				t.check(false, "nen_phong/%s/%s chưa nhập (--import)" % [d, f])
				continue
			var imp: String = FileAccess.get_file_as_string(p)
			if f == "nen.png" and imp.find('importer="llq.astc8"') >= 0:
				# story 007 vòng 2: ASTC 8×8 + vá khối (addons/llq_astc8, kgd_astc8.py) — không mipmap; vá phải khớp md5 PNG hiện tại
				dem += 1
				var md5 := RegEx.create_from_string('md5="([0-9a-f]*)"').search(imp)
				t.check(md5 != null and md5.get_string(1) == FileAccess.get_md5(goc + d + "/" + f),
						"nen_phong/%s/nen.png: vá ASTC 8×8 tính trên PNG cũ (python3 tools/sinh_hinh/kgd_astc8.py rồi --import)" % d)
				continue
			t.check(imp.find("mipmaps/generate=false") >= 0, "nen_phong/%s/%s: tắt mipmap (kg_import.py)" % [d, f])
			if f == "nen.png" or f == "dao_cu.png":
				dem += 1 if f == "nen.png" else 0
				t.check(imp.find("compress/mode=2") >= 0 or imp.find("compress/mode=4") >= 0 or imp.find("compress/mode=0") >= 0,
						"nen_phong/%s/%s: chỉ VRAM / Basis hoặc lossless (python3 tools/sinh_hinh/kg_import.py rồi --import)" % [d, f])
			else:
				t.check(imp.find("compress/mode=0") >= 0,
						"nen_phong/%s/%s: lớp phụ phải lossless (python3 tools/sinh_hinh/kg_import.py rồi --import)" % [d, f])
	t.check(dem > 0, "không thấy nen.png nào trong nen_phong/")
	return true


## Review chéo M2: kiem_mau chỉ quét PNG gốc, mà ETC2 của nền kéo lõi đạn A từ ΔE00 26,6 xuống 14,8 (07 §9.1 không đo texture chạy trên
## Pixel 3). Giải `.ctex` điện thoại (ETC2 / ASTC) của mọi lớp nen_phong nén VRAM (tools/sinh_hinh/giai_vram.gd › giai_ctex) ra
## user://kiem_vram/ rồi `kiem_mau.py --tep`: luật 1 (lõi A/B, cả sau Ác Mộng) + luật 2 (tách nền) trên BẢN ĐÃ GIẢI, ngưỡng 20, không điểm
## ảnh nào trượt. Không có Python: như test_kiem_mau_hd.
func test_nen_phong_vram_giai(t: Object) -> bool:
	var goc_tools: String = ProjectSettings.globalize_path("res://").path_join("tools").simplify_path()
	var py: String = goc_tools.path_join("kiem_mau.py")
	var gv: String = goc_tools.path_join("sinh_hinh/giai_vram.gd")
	if not FileAccess.file_exists(py) or not FileAccess.file_exists(gv):
		push_warning("bỏ qua kiểm nền VRAM đã giải: thiếu " + py + " / " + gv)
		return true
	var giai: Script = load(gv) as Script
	t.check(giai != null, "không nạp được giai_vram.gd")
	if giai == null:
		return true
	var ra: String = ProjectSettings.globalize_path("user://kiem_vram")
	var ds: PackedStringArray = []
	var goc := "res://assets/nen_phong/"
	for d: String in DirAccess.get_directories_at(goc):
		for f: String in ["nen.png", "dao_cu.png"]:
			var res := goc + d + "/" + f
			var imp_t := FileAccess.get_file_as_string(res + ".import") if FileAccess.file_exists(res + ".import") else ""
			if imp_t.find("compress/mode=2") < 0 and imp_t.find("compress/mode=4") < 0 and imp_t.find('importer="llq.astc8"') < 0:   # mode 4 = Basis (story 007); llq.astc8 = ASTC 8×8 + vá (vòng 2)
				continue
			var img: Variant = giai.call("giai_ctex", res)
			t.check(img is Image, "nen_phong/%s/%s: không giải được .ctex: %s" % [d, f, str(img)])
			if img is Image:
				var p := ra.path_join("nen_phong/%s/%s" % [d, f])
				DirAccess.make_dir_recursive_absolute(p.get_base_dir())
				(img as Image).save_png(p)
				ds.append(p)
	if ds.is_empty():
		return true    # mọi lớp đều lossless — luật màu trên PNG gốc (test_kiem_mau_hd) là đủ
	var out: Array = []
	var code: int = OS.execute("python3", PackedStringArray([py, "--tep"]) + ds, out, true)
	if code == -1 or (out.size() > 0 and str(out[0]).find("ModuleNotFoundError") >= 0):
		if OS.get_environment("CI") != "":
			t.check(false, "CI: không chạy được python3 tools/kiem_mau.py --tep (kiểm nền VRAM đã giải bắt buộc)")
		else:
			push_warning("bỏ qua kiểm nền VRAM đã giải: không chạy được python3 / thiếu Pillow, numpy")
		return true
	var kq: Variant = JSON.parse_string(str(out[0]) if out.size() > 0 else "")
	t.check(kq is Dictionary, "kiem_mau.py --tep không in JSON hợp lệ: %s" % str(out).left(400))
	if kq is Dictionary:
		for p: String in ds:
			var v: Dictionary = (kq as Dictionary).get(p, {}) as Dictionary
			t.check(bool(v.get("dat", false)), "%s: bản VRAM ĐÃ GIẢI trượt kiem_mau (%s) — chạy python3 tools/sinh_hinh/kg_import.py (chọn lại ETC2 → ASTC → lossless) rồi --import"
					% [p.trim_prefix(ra + "/"), JSON.stringify(v)])
	return true


## Ngư Tinh (03 §3.3, M2): đủ mảnh 3 pha (đầu khép / hé / há / báo trước C, choáng, đốt chân rết 2 khung, đuôi) + Ác Mộng G; bí danh cho
## ChainView; pha khác nhau NHÌN THẤY (≥ 8% điểm ảnh đặc của đầu khép đổi giữa các pha); hình KHỚP HITBOX lõi (review chéo M2 / tồn M1 "hình to
## hơn hitbox"): ≥ 60% mảng mực đặc của đầu nằm trong hb đầu, ≥ 70% của đốt / đuôi trong hb 12 (hb đọc từ assets/data/trum/ngu_tinh.json); hợp đồng B/F.
func test_ngu_tinh(t: Object) -> bool:
	var k: Dictionary = _khung()
	var e: Dictionary = k.get("trum/ngu_tinh.png", {}) as Dictionary
	t.check(not e.is_empty(), "thiếu trum/ngu_tinh.png (python3 tools/sinh_hinh/kg_ngu_tinh.py)")
	if e.is_empty():
		return true
	var manh: Dictionary = e["manh"] as Dictionary
	for h: String in ["", "_p2", "_p3"]:
		for g: String in ["dau_khep", "dau_he", "dau_ha", "dau_ha_bao", "dau_choang", "dot_a", "dot_b", "duoi"]:
			t.check(manh.has(g + h), "Ngư Tinh: thiếu mảnh %s%s" % [g, h])
	for ten: String in ["dau_choang", "dot_nhay", "dau_ngam", "dot"]:
		t.check(manh.has(ten), "Ngư Tinh: thiếu mảnh %s" % ten)
	t.eq((e.get("ti_ve_dot", []) as Array).size(), 10, "Ngư Tinh: ti_ve_dot cho 10 đốt (03)")
	t.eq((e.get("mieng_logic", []) as Array).size(), 2, "Ngư Tinh: mieng_logic (điểm yếu miệng ×3)")
	var img: Image = _anh("trum/ngu_tinh.png")
	if img == null:
		return true
	var dau := _v2((manh["dau_khep"] as Dictionary)["khung"])
	t.eq((e.get("mieng_khung", {}) as Dictionary).get("bao_c", ""), "dau_ha_bao", "Ngư Tinh: mieng_khung.bao_c (báo trước C ≠ dau_ha)")
	var hb := _hb_ngu_tinh(e)
	for ten: String in ["dau_khep", "dau_khep_p2", "dau_khep_p3", "dau_ha", "dau_ha_p3"]:
		var tl := _mang_trong_hb(img, manh[ten] as Dictionary, hb.x)
		t.check(tl >= 0.6, "Ngư Tinh: %s chỉ %.0f%% mảng mực đặc trong hitbox đầu r %.0f (cần ≥ 60%%)" % [ten, 100.0 * tl, hb.x])
	for ten: String in ["dot_a", "dot_a_p3", "duoi"]:
		var tl := _mang_trong_hb(img, manh[ten] as Dictionary, hb.y)
		t.check(tl >= 0.7, "Ngư Tinh: %s chỉ %.0f%% mảng mực đặc trong hitbox r %.0f (cần ≥ 70%%)" % [ten, 100.0 * tl, hb.y])
	var goc: Image = img.get_region(Rect2i(int(manh["dau_khep"]["x"]), int(manh["dau_khep"]["y"]), dau.x, dau.y))
	for h: String in ["_p2", "_p3"]:
		var m: Dictionary = manh["dau_khep" + h] as Dictionary
		var co := _v2(m["khung"])
		var o: Image = img.get_region(Rect2i(int(m["x"]), int(m["y"]), co.x, co.y))
		var khac := 0
		var dac := 0
		var tx := int((manh["dau_khep"]["tam"] as Array)[0]) - int((m["tam"] as Array)[0])
		var ty := int((manh["dau_khep"]["tam"] as Array)[1]) - int((m["tam"] as Array)[1])
		for y in range(0, co.y, 3):
			for x in range(0, co.x, 3):
				var c := o.get_pixel(x, y)
				if c.a < 0.5:
					continue
				dac += 1
				var gx := x + tx
				var gy := y + ty
				var c0 := goc.get_pixel(gx, gy) if gx >= 0 and gy >= 0 and gx < dau.x and gy < dau.y else Color(0, 0, 0, 0)
				if c0.a < 0.5 or absf(c.r - c0.r) + absf(c.g - c0.g) + absf(c.b - c0.b) > 0.25:
					khac += 1
		t.check(dac > 0 and float(khac) / float(dac) >= 0.08, "Ngư Tinh: pha %s khác pha 1 chưa đủ (%.1f%%)" % [h, 100.0 * khac / maxf(1.0, dac)])
	var lr: Dictionary = k.get("vat_the/lo_ren.png", {}) as Dictionary
	for ten: String in ["nguoi", "chay", "hoi"]:
		t.check((lr.get("hoat_canh", {}) as Dictionary).has(ten), "lò rèn: hoat_canh.%s" % ten)
	var sn: Dictionary = k.get("dan/sat_nung.png", {}) as Dictionary
	for ten: String in ["mang", "bay", "tan"]:
		t.check((sn.get("hoat_canh", {}) as Dictionary).has(ten), "khối sắt nung: hoat_canh.%s" % ten)
	var vk: Dictionary = k.get("nhan_vat/vu_khi_tay.png", {}) as Dictionary
	t.eq((vk.get("vu_khi", []) as Array).slice(0, 2), ["lao_dong", "no_dong"], "vu_khi_tay: hàng 0 lao, hàng 1 nỏ (M3 thêm hàng 2 riu_xeo)")
	return true


## Bán kính hitbox (đầu, đốt) của Ngư Tinh theo lõi (assets/data/trum/ngu_tinh.json, luồng B); thiếu thì theo gợi ý trong tờ.
func _hb_ngu_tinh(e: Dictionary) -> Vector2:
	var goi_y: Dictionary = e.get("ban_kinh_goi_y", {}) as Dictionary
	var hb := Vector2(float(goi_y.get("dau", 20)), float(goi_y.get("dot", 12)))
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/trum/ngu_tinh.json")) if FileAccess.file_exists("res://assets/data/trum/ngu_tinh.json") else null
	if d is Dictionary:
		for m: Variant in (d as Dictionary).get("manh", []) as Array:
			var md := m as Dictionary
			if str(md.get("loai", "")) == "chinh":
				hb.x = float(md.get("hb", hb.x))
			elif str(md.get("loai", "")) == "dot":
				hb.y = float(md.get("hb", hb.y))
	return hb


## Tỉ lệ điểm ảnh MỰC ĐẶC (đục, tối, và ±5 px bốn phía cũng mực — bỏ nét mảnh: gai, râu, chân rết, viền vây) của một mảnh nằm trong vòng
## bán kính `r_logic` quanh gốc mảnh (= tâm hitbox).
func _mang_trong_hb(img: Image, m: Dictionary, r_logic: float) -> float:
	var co := _v2(m["khung"])
	var o: Image = img.get_region(Rect2i(int(m["x"]), int(m["y"]), co.x, co.y))
	var tam := Vector2(float((m["tam"] as Array)[0]), float((m["tam"] as Array)[1]))
	var r2 := (r_logic / TI_LE) * (r_logic / TI_LE)
	var toi := func(x: int, y: int) -> bool:
		if x < 0 or y < 0 or x >= co.x or y >= co.y:
			return false
		var c := o.get_pixel(x, y)
		return c.a > 0.5 and maxf(c.r, maxf(c.g, c.b)) < 110.0 / 255.0
	var dac := 0
	var trong := 0
	for y in range(0, co.y, 2):
		for x in range(0, co.x, 2):
			if toi.call(x, y) and toi.call(x - 5, y) and toi.call(x + 5, y) and toi.call(x, y - 5) and toi.call(x, y + 5):
				dac += 1
				if Vector2(x, y).distance_squared_to(tam) <= r2:
					trong += 1
	return float(trong) / float(maxi(1, dac))


func test_co_to_trong_tran(t: Object) -> bool:
	for rel: String in TO_D + CHUOI_D:
		var img: Image = _anh(rel)
		if img == null:
			continue
		t.check(img.get_width() <= CANH_TOI_DA and img.get_height() <= CANH_TOI_DA,
			"%s: tờ %s vượt %d px" % [rel, str(img.get_size()), CANH_TOI_DA])
	return true


## Đo một khung: {hinh, mo_trong, sang} — hinh = số px a > 0,1; mo_trong = số px 0,1 < a < 0,9 KHÔNG có px trong suốt (a < 0,1)
## trong 2 px quanh (mờ giữa khối, không phải mép khử răng cưa); sang = độ sáng trung bình px a > 0,5.
func _do_khung(img: Image, r: Rect2i) -> Dictionary:
	var o: Image = img.get_region(r)
	o.convert(Image.FORMAT_RGBA8)
	var d: PackedByteArray = o.get_data()
	var w: int = o.get_width()
	var h: int = o.get_height()
	var hinh: int = 0
	var mo_trong: int = 0
	var tong_sang: float = 0.0
	var dem_sang: int = 0
	var lan: Array[Vector2i] = []
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if absi(dx) + absi(dy) <= 2 and (dx != 0 or dy != 0):
				lan.append(Vector2i(dx, dy))
	for y in h:
		for x in w:
			var i: int = (y * w + x) * 4
			var a: int = d[i + 3]
			if a <= 25:
				continue
			hinh += 1
			if a > 127:
				tong_sang += (0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2]) / 255.0
				dem_sang += 1
			if a >= 230:
				continue
			var mep := false
			for q: Vector2i in lan:
				var xx: int = x + q.x
				var yy: int = y + q.y
				if xx < 0 or yy < 0 or xx >= w or yy >= h or d[(yy * w + xx) * 4 + 3] < 25:
					mep = true
					break
			if not mep:
				mo_trong += 1
	return {"hinh": hinh, "mo_trong": mo_trong, "sang": tong_sang / maxf(1.0, float(dem_sang))}


## 06 §0.1 (review 19/10 mục 1): ván khắc không in được mực/màu mờ dần — mọi khung nổ và mực loang ĐẶC (alpha ≥ 0,9) trừ mép
## khử răng cưa; khung tan = lỗ thủng / vỡ. Mục 2: hàng nhũ ('than') sáng hơn hàng thường ('chay') — nhũ là khoảnh khắc "đã".
func test_fx_dac_va_nhu_sang(t: Object) -> bool:
	var k: Dictionary = _khung()
	var sang: Dictionary = {}
	for rel: String in ["fx/no.png", "fx/chet.png"]:
		var e: Dictionary = k.get(rel, {}) as Dictionary
		var img: Image = _anh(rel)
		if e.is_empty() or img == null:
			t.check(false, "thiếu " + rel)
			continue
		var co := _v2(e["khung_px"])
		var cot: int = int(e["cot"])
		var hc: Dictionary = e.get("hoat_canh", {}) as Dictionary
		for ten: String in hc:
			var ds: Array = hc[ten] as Array
			var tong: float = 0.0
			for j in ds.size():
				var i: int = int(ds[j])
				var kq := _do_khung(img, Rect2i((i % cot) * co.x, (i / cot) * co.y, co.x, co.y))
				var ti: float = float(kq["mo_trong"]) / maxf(1.0, float(kq["hinh"]))
				t.check(ti <= 0.02, "%s %s khung %d: %.1f%% px có hình bị MỜ giữa khối (alpha < 0,9 không ở mép) — in đặc, tan bằng lỗ/vỡ"
						% [rel, ten, i, ti * 100.0])
				tong += float(kq["sang"])
				sang["%s/%s/%d" % [rel, ten, j]] = kq["sang"]
			sang["%s/%s" % [rel, ten]] = tong / float(maxi(1, ds.size()))
	if sang.has("fx/no.png/than") and sang.has("fx/no.png/chay"):
		t.check(float(sang["fx/no.png/than"]) >= float(sang["fx/no.png/chay"]),
				"nổ nhũ (than, TB %.3f) phải sáng hơn nổ thường (chay, TB %.3f)" % [float(sang["fx/no.png/than"]), float(sang["fx/no.png/chay"])])
		for j in 6:
			if sang.has("fx/no.png/than/%d" % j) and sang.has("fx/no.png/chay/%d" % j):
				t.check(float(sang["fx/no.png/than/%d" % j]) >= float(sang["fx/no.png/chay/%d" % j]) - 0.01,
						"nổ nhũ khung %d tối hơn nổ thường" % j)
	return true


## 03 §2 cua_da: khung giơ càng (mất giáp 1 s) là tín hiệu duy nhất — càng dựng cao hơn khung đi ≥ 8 px logic (review 19/10 mục 6).
func test_cua_da_gio_cang(t: Object) -> bool:
	var e: Dictionary = _khung().get("quai/c1_cua_da.png", {}) as Dictionary
	var img: Image = _anh("quai/c1_cua_da.png")
	if e.is_empty() or img == null:
		t.check(false, "thiếu quai/c1_cua_da.png")
		return true
	var co := _v2(e["khung_px"])
	var cot: int = int(e["cot"])
	var dinh: Array[int] = []
	for i in cot:
		var o := _o(img, co, cot, i)
		var y0: int = co.y
		for y in co.y:
			for x in range(0, co.x, 2):
				if o.get_pixel(x, y).a > 0.1:
					y0 = y
					break
			if y0 < co.y:
				break
		dinh.append(y0)
	var di: int = mini(dinh[0], dinh[1])
	var ra: int = dinh[int(((e["hoat_canh"] as Dictionary)["ra_don"] as Array)[0])]
	t.check(di - ra >= 32, "Cua Đá: đỉnh khung giơ càng (y %d) phải cao hơn khung đi (y %d) ≥ 8 logic = 32 px texture" % [ra, di])
	return true


func test_shader_khac_go(t: Object) -> bool:
	var ta: Shader = load("res://assets/shaders/tinh_anh.gdshader") as Shader
	var ct: Shader = load("res://assets/shaders/chop_trang.gdshader") as Shader
	t.check(ta != null and ct != null, "không nạp được shader của D")
	if ta == null or ct == null:
		return true
	for khoa: String in ["instance uniform vec2 khung_px", "instance uniform float chop", "instance uniform float pha",
			"tan_so = 2.0", "0.74510, 0.22745, 0.14902", "const float NOI"]:
		t.check(ta.code.find(khoa) >= 0, "tinh_anh.gdshader thiếu '%s'" % khoa)
	for cap: Array in [[ta, ["mau_vien", "mau_muc", "mau_chop", "tan_so", "day_vien", "day_muc", "lech", "muc_chop"]], [ct, ["muc", "mau", "nguong_muc"]]]:
		var sh: Shader = cap[0] as Shader
		var ten: PackedStringArray = []
		for u: Dictionary in sh.get_shader_uniform_list():
			ten.append(str(u["name"]))
		for can: String in cap[1] as Array:
			t.check(ten.has(can), "%s: không biên dịch được hoặc thiếu uniform '%s' (có: %s)" % [sh.resource_path, can, str(ten)])
	# 06 §0.1: không phát sáng kỹ thuật số — shader không dùng blend cộng
	t.check(ta.code.find("blend_add") < 0 and ct.code.find("blend_add") < 0, "shader không dùng blend_add")
	# Tham số shader = tham số mô phỏng CPU (tools/sinh_hinh/kg_xem.py, tờ soát xem_tinh_anh_cpu.png)
	var so := func(re_s: String, code: String) -> float:
		var m0: RegExMatch = RegEx.create_from_string(re_s).search(code)
		return float(m0.get_string(1)) if m0 != null else -1.0
	var khe: float = so.call("float day_khe = ([0-9.]+)", ta.code)
	var vien: float = so.call("float day_vien = ([0-9.]+)", ta.code)
	var muc: float = so.call("float day_muc = ([0-9.]+)", ta.code)
	var noi: float = so.call("const float NOI = ([0-9.]+)", ta.code)
	var tam: float = float(so.call("const int SO_BAN_KINH = ([0-9]+)", ta.code)) * so.call("const float BUOC = ([0-9.]+)", ta.code)
	t.check(khe > 0.0 and vien > 0.0 and muc > 0.0, "tinh_anh: thiếu day_khe/day_vien/day_muc")
	# NOI đủ cho khe + son + mực + lệch bản (trừ ~2 px hình bóng làm mịn nằm trong mép thật); tầm tìm phủ hết vòng ngoài
	t.check(noi >= khe + vien + muc + 2.24 - 2.0, "NOI quá nhỏ cho khe + viền son + mực + lệch bản")
	t.check(tam >= khe + vien * 1.2 + muc, "tầm tìm SO_BAN_KINH × BUOC nhỏ hơn vòng mực ngoài")
	var py: String = ProjectSettings.globalize_path("res://").path_join("tools/sinh_hinh/kg_xem.py").simplify_path()
	if FileAccess.file_exists(py):
		var code_py: String = FileAccess.get_file_as_string(py)
		var m1: RegExMatch = RegEx.create_from_string("TA_KHE, TA_VIEN, TA_TOI_THIEU, TA_MUC = ([0-9.]+), ([0-9.]+), ([0-9.]+), ([0-9.]+)").search(code_py)
		t.check(m1 != null, "kg_xem.py thiếu hằng TA_* (mô phỏng Tinh Anh)")
		if m1 != null:
			t.eq([float(m1.get_string(1)), float(m1.get_string(2)), float(m1.get_string(4))], [khe, vien, muc],
					"kg_xem._tinh_anh khớp tinh_anh.gdshader (khe, viền, mực)")
			t.eq(float(m1.get_string(3)), so.call("float day_toi_thieu = ([0-9.]+)", ta.code), "kg_xem: day_toi_thieu khớp shader")
		t.eq(so.call("TA_NOI = ([0-9.]+)", code_py), noi, "kg_xem: TA_NOI = NOI")
		t.eq(so.call("TA_HUONG, TA_BUOC, TA_SO_BK = [0-9]+, ([0-9.]+)", code_py), so.call("const float BUOC = ([0-9.]+)", ta.code), "kg_xem: bước = BUOC")
	return true


func test_kiem_mau_hd(t: Object) -> bool:
	# 07 §9.1: tools/kiem_mau.py (bảng Khắc gỗ, luật tách nền HUONG §6.1; mặc định ΔE00 thuần như 06 §2). Không có Python → bỏ
	# qua có cảnh báo trên máy dev, LỖI trên CI.
	var script: String = ProjectSettings.globalize_path("res://").path_join("tools/kiem_mau.py").simplify_path()
	if not FileAccess.file_exists(script):
		push_warning("bỏ qua kiểm màu: không thấy " + script)
		return true
	var out: Array = []
	var code: int = OS.execute("python3", PackedStringArray([script, "--json"]), out, true)
	if code == -1 or (out.size() > 0 and str(out[0]).find("ModuleNotFoundError") >= 0):
		# Máy CI (biến môi trường CI) PHẢI có Python + Pillow + numpy + scipy: thiếu là lỗi, không được lặng lẽ bỏ qua.
		if OS.get_environment("CI") != "":
			t.check(false, "CI: không chạy được python3 tools/kiem_mau.py (thiếu python3 / Pillow / numpy) — kiểm màu 07 §9.1 bắt buộc")
			return true
		push_warning("bỏ qua kiểm màu: không chạy được python3 / thiếu Pillow, numpy (trên CI sẽ là lỗi)")
		return true
	var kq: Variant = JSON.parse_string(str(out[0]) if out.size() > 0 else "")
	t.check(kq is Dictionary, "kiem_mau.py không in JSON hợp lệ: %s" % str(out))
	t.eq(code, 0, "kiem_mau.py KHÔNG ĐẠT (python3 tools/kiem_mau.py để xem)")
	if kq is Dictionary:
		# in lý do (luật trượt, PNG đang ghi, PNG hỏng) — trước đây chỉ "dat = false", không biết lỗi thật hay tệp luồng khác ghi dở
		var ly_do: PackedStringArray = []
		for m: Variant in (kq as Dictionary).get("muc", []) as Array:
			var md := m as Dictionary
			if not bool(md.get("dat", true)):
				ly_do.append("%s %s" % [md.get("ten", ""), JSON.stringify((md.get("truot", []) as Array).slice(0, 3))])
		for k: String in ["vi_pham_mau_rieng", "loi_doc", "png_dang_ghi"]:
			if not ((kq as Dictionary).get(k, []) as Array).is_empty():
				ly_do.append("%s %s" % [k, JSON.stringify(((kq as Dictionary)[k] as Array).slice(0, 5))])
		t.check(bool((kq as Dictionary).get("dat", false)), "kiem_mau.py: dat = false (lần quét %s): %s"
				% [str((kq as Dictionary).get("lan_quet", 1)), "; ".join(ly_do)])
		var ten: PackedStringArray = []
		for m: Variant in (kq as Dictionary).get("muc", []) as Array:
			ten.append(str((m as Dictionary).get("ten", "")))
		t.check(ten.has("tach_nen"), "kiem_mau.py thiếu luật tách nền HD")
	return true


## perf/giat-khung (16/11): mỗi tờ mảnh đạo cụ có mặt nạ che nướng sẵn `dao_cu_che.res` (tools/sinh_mat_na_che.gd), cùng cỡ và md5 PNG
## khớp bản hiện hành — đổi dao_cu.png mà quên chạy lại thì WorldView đo độ che bằng mặt nạ cũ.
func test_mat_na_che_khop(t: Object) -> bool:
	var goc := "res://assets/nen_phong/"
	var dem := 0
	for d: String in DirAccess.get_directories_at(goc):
		var png := goc + d + "/dao_cu.png"
		if not FileAccess.file_exists(png):
			continue
		dem += 1
		var mp := goc + d + "/dao_cu_che.res"
		var bm := load(mp) as BitMap if ResourceLoader.exists(mp) else null
		t.check(bm != null, "%s có dao_cu_che.res (chạy tools/sinh_mat_na_che.gd)" % d)
		if bm == null:
			continue
		t.eq(str(bm.get_meta("md5", "")), FileAccess.get_md5(png), "%s: mặt nạ che khớp md5 dao_cu.png" % d)
		var tex := load(png) as Texture2D
		t.eq(bm.get_size(), Vector2i(tex.get_size()), "%s: mặt nạ che cùng cỡ tờ" % d)
	t.check(dem > 40, "có tờ mảnh đạo cụ để kiểm (%d)" % dem)
	return true
