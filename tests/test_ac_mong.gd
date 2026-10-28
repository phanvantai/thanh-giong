extends RefCounted
## Bảng màu đêm Ác Mộng (docs/02 §6, docs/06 §2 dòng 117; src/view/ac_mong.gd, assets/shaders/ac_mong.gdshader):
## chỉ gắn khi lượt chơi `do_kho = ac_mong`; phủ lớp nền + quái (chương 2: chỉ nền, `ap_quai: false`), KHÔNG phủ đạn, báo trước, HUD; thông số theo chương từ chuong.json
## và khớp công thức CPU của tools/kiem_mau.py. Headless không vẽ được — chỉ kiểm cách gắn (ảnh thật: Pixel 3, kiem_doc_duoc.py).

const DT := 1.0 / 60.0
## Lớp phải KHÔNG BAO GIỜ kế thừa material Ác Mộng (con trực tiếp của WorldView).
const KHONG_NHUOM: PackedStringArray = ["Telegraphs", "TelegraphsTop", "FxUnder", "Shadows", "LoRen", "SatNung", "Pickups",
	"PlayerBullets", "Guards", "NguoiChoiTren", "VoDauChay", "Overlay", "FxOver", "Popups"]


func _make_run(t: Object) -> RunController:
	var tree := t as SceneTree
	var ps := load("res://scenes/run.tscn") as PackedScene
	if tree == null or ps == null:
		return null
	var rc := ps.instantiate() as RunController
	rc.save_enabled = false
	rc.record_to_disk = false
	tree.root.add_child(rc)
	if not rc.is_node_ready():
		for n: Node in [rc.get_node("WorldView"), rc.get_node("WorldView/AcMong"), rc.get_node("HUD"), rc.get_node("Overlay"), rc]:
			n.call("_ready")
	return rc


func _free_run(t: Object, rc: RunController) -> void:
	if rc == null:
		return
	(t as SceneTree).root.remove_child(rc)
	rc.free()
	UiKit.clear_cache()


func _start(rc: RunController, do_kho: String, chuong: int) -> void:
	var st := RunState.new()
	st.seed_value = 5
	st.chapter = chuong
	st.difficulty = do_kho
	st.debug = {"bat_tu": true}
	rc.start_new(st.to_header())
	for i in 90:
		rc.advance(DT)
		(rc.get_node("WorldView") as WorldView)._process(DT)
		(rc.get_node("WorldView/AcMong") as AcMong)._process(DT)


func _dem_ke_thua(n: Node) -> int:
	var k := 1 if (n is CanvasItem and (n as CanvasItem).use_parent_material) else 0
	for c in n.get_children():
		k += _dem_ke_thua(c)
	return k


func test_thuong_khong_gan_shader(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	_start(rc, "thuong", 1)
	var wv := rc.get_node("WorldView") as WorldView
	var am := rc.get_node("WorldView/AcMong") as AcMong
	t.check(not am.bat, "Thường: AcMong tắt")
	t.check(wv.material == null, "Thường: WorldView không có material")
	t.eq(_dem_ke_thua(wv), 0, "Thường: không nút nào bật use_parent_material (pixel như cũ)")
	if wv._elite_mat != null:
		var g: Variant = wv._elite_mat.get_shader_parameter("ac_mong_giam")
		t.check(g == null or is_zero_approx(float(g)), "Thường: Tinh Anh không nhuộm")
	_free_run(t, rc)
	return true


func test_ac_mong_chuong_1_phu_nen_va_quai_khong_phu_dan_bao_truoc_hud(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	_start(rc, "ac_mong", 1)
	var wv := rc.get_node("WorldView") as WorldView
	var am := rc.get_node("WorldView/AcMong") as AcMong
	t.check(am.bat and am.chuong == 1, "Ác Mộng chương 1: AcMong bật")
	var m := wv.material as ShaderMaterial
	t.check(m != null and m.shader != null and m.shader.resource_path == AcMong.SHADER_PATH, "WorldView mang ac_mong.gdshader")
	for ten: String in ["Backdrop", "Legacy", "RoomArt", "RoomArt/Nen", "RoomArt/Trieu", "Floor", "Entities", "Chains", "Chains/Normal", "VachDuoi"]:
		var n := wv.get_node_or_null(ten) as CanvasItem
		t.check(n != null and n.use_parent_material, "lớp nền %s dùng material Ác Mộng" % ten)
	var fl := wv.get_node_or_null("Chains/Flash") as CanvasItem
	t.check(fl != null and not fl.use_parent_material and fl.material != null, "Chains/Flash giữ chớp trắng riêng")
	for ten in KHONG_NHUOM:
		var n := wv.get_node_or_null(ten) as CanvasItem
		t.check(n != null and _dem_ke_thua(n) == 0, "%s (và con) không nhuộm" % ten)
	var pl := wv.get_node_or_null("Entities/Player") as CanvasItem
	t.check(pl != null and _dem_ke_thua(pl) == 0, "Long Quân + lao không nhuộm")
	# Đạn địch: CanvasLayer riêng (không phải CanvasItem → không kế thừa material từ WorldView).
	var lop := wv.get_node_or_null("LopDanDich")
	t.check(lop is CanvasLayer and _dem_ke_thua(lop) == 0, "đạn địch (LopDanDich) không nhuộm")
	t.check(wv.paper is CanvasLayer, "giấy là CanvasLayer riêng")
	t.check(rc.get_node("HUD") is CanvasLayer and _dem_ke_thua(rc.get_node("HUD")) == 0, "HUD không nhuộm")
	# Bể quái: sprite có material riêng (chớp) thì không kế thừa (use_parent_material đè material riêng).
	var co_quai := false
	for s in wv._enemy_sprites:
		t.check(s.use_parent_material == (s.material == null), "sprite quái: use_parent_material ⇔ không có material riêng")
		co_quai = co_quai or s.visible
	t.check(co_quai, "phòng có quái hiện (để kiểm bể sprite)")
	_free_run(t, rc)
	return true


func test_ac_mong_thong_so_theo_chuong_tu_du_lieu(t: Object) -> bool:
	var rules := RulesData.get_default()
	for n: int in [1, 2]:
		var row: Dictionary = rules.chapters.get(n, {})
		t.check(row.get("ac_mong") is Dictionary, "chuong.json chương %d có khóa ac_mong" % n)
		var rc := _make_run(t)
		if rc == null:
			t.check(false, "dựng được run.tscn")
			return true
		_start(rc, "ac_mong", n)
		var wv := rc.get_node("WorldView") as WorldView
		var ts := AcMong.thong_so(row)
		var m := wv.material as ShaderMaterial
		t.check(m != null, "chương %d: có material" % n)
		if m != null:
			t.near(float(m.get_shader_parameter("giam_bao_hoa")), float(ts["giam_bao_hoa"]), 1e-6, "chương %d: giảm bão hòa từ data" % n)
			t.check((m.get_shader_parameter("nhan") as Color).is_equal_approx(ts["nhan"]), "chương %d: màu nhân từ data" % n)
		if wv._elite_mat != null:
			t.near(float(wv._elite_mat.get_shader_parameter("ac_mong_giam")), float(ts["giam_bao_hoa"]) if ts["ap_quai"] else 0.0, 1e-6,
				"chương %d: Tinh Anh nhuộm phần hình (chỉ khi ap_quai)" % n)
		_free_run(t, rc)
	return true


## Shader, data và bản CPU tools/kiem_mau.py (dùng để kiểm khoảng cách màu đạn sau Ác Mộng, 06 §2) phải cùng công thức. Mặc định
## (chuong.json thiếu khóa) = hằng của kiem_mau; thông số RIÊNG từng chương (duyệt mỹ thuật chương 2, 28/10) phải đúng bộ mà kiem_mau đọc
## từ chuong.json và kiểm màu đạn sau shader (`kiem_mau.py --ac-mong`) — nên cam kết khoảng cách màu đạn vẫn được kiểm cho TỪNG chương.
func test_ac_mong_khop_kiem_mau_va_06(t: Object) -> bool:
	var km := FileAccess.get_file_as_string("res://tools/kiem_mau.py")
	var re := RegEx.create_from_string("AC_MONG_GIAM_BAO_HOA = ([0-9.]+)")
	var r1 := re.search(km)
	var r2 := RegEx.create_from_string("AC_MONG_NHAN = \"(#[0-9A-Fa-f]{6})\"").search(km)
	t.check(r1 != null and r2 != null, "kiem_mau.py có hằng Ác Mộng")
	if r1 == null or r2 == null:
		return true
	t.near(AcMong.GIAM_MAC_DINH, float(r1.get_string(1)), 1e-6, "mặc định giảm bão hòa = kiem_mau (06 §2: 30%)")
	t.check(Color(AcMong.NHAN_MAC_DINH).is_equal_approx(Color(r2.get_string(1))), "mặc định màu nhân = kiem_mau (#6E7FB0)")
	var out: Array = []
	var code := OS.execute("python3", PackedStringArray([ProjectSettings.globalize_path("res://tools/kiem_mau.py"), "--ac-mong"]), out, true)
	t.eq(code, 0, "kiem_mau.py --ac-mong chạy được")
	var kq: Variant = JSON.parse_string(str(out[0]).strip_edges()) if code == 0 and not out.is_empty() else null
	t.check(kq is Dictionary, "kiem_mau.py --ac-mong in JSON")
	if not (kq is Dictionary):
		return true
	for n: int in [1, 2]:
		var ts := AcMong.thong_so(RulesData.get_default().chapters.get(n, {}))
		var km_n: Variant = (kq as Dictionary).get(str(n))
		t.check(km_n is Dictionary, "kiem_mau kiểm Ác Mộng chương %d" % n)
		if km_n is Dictionary:
			t.near(float(ts["giam_bao_hoa"]), float(km_n["giam_bao_hoa"]), 1e-6, "chương %d: giảm bão hòa data = bộ kiem_mau kiểm màu đạn" % n)
			t.check((ts["nhan"] as Color).is_equal_approx(Color(str(km_n["nhan"]))), "chương %d: màu nhân data = bộ kiem_mau" % n)
	var sh := FileAccess.get_file_as_string(AcMong.SHADER_PATH)
	t.check(sh.find("0.2126, 0.7152, 0.0722") >= 0, "shader dùng hệ số Y như kiem_mau.py")
	t.check(sh.find("hint_screen_texture") < 0 and sh.find("SCREEN_TEXTURE") < 0, "shader không đọc lại màn (rẻ, 07 §10)")
	return true


## 06 §0.2 (chương 2 "ánh sáng chỉ nhân vào nền, tối nhất 0,5"; duyệt mỹ thuật 28/10 mục 1): Ác Mộng chương 2 không làm sàn tối hơn
## một nửa (độ sáng Y của màu nhân sau giảm bão hòa ≥ 0,5) và chỉ nhuộm nền — quái, trùm (Chains), Tinh Anh giữ màu in.
func test_ac_mong_chuong_2_chi_nhuom_nen_khong_toi_qua_nua(t: Object) -> bool:
	var ts := AcMong.thong_so(RulesData.get_default().chapters.get(2, {}))
	var c: Color = ts["nhan"]
	t.check(0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b >= 0.5, "chương 2: màu nhân Ác Mộng có Y ≥ 0,5 (06 §0.2)")
	t.check(not bool(ts["ap_quai"]), "chương 2: ap_quai = false (chỉ nhuộm nền)")
	t.check(bool(AcMong.thong_so(RulesData.get_default().chapters.get(1, {}))["ap_quai"]), "chương 1: vẫn nhuộm cả quái (không đổi)")
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	_start(rc, "ac_mong", 2)
	var wv := rc.get_node("WorldView") as WorldView
	for ten: String in ["Backdrop", "RoomArt", "Floor", "VachDuoi"]:
		var n := wv.get_node_or_null(ten) as CanvasItem
		t.check(n != null and n.use_parent_material, "chương 2: lớp nền %s nhuộm" % ten)
	t.eq(_dem_ke_thua(wv.get_node("Chains")), 0, "chương 2: Chains (trùm) không nhuộm")
	var co_quai := false
	for s in wv._enemy_sprites:
		t.check(not s.use_parent_material, "chương 2: sprite quái không nhuộm")
		co_quai = co_quai or s.visible
	t.check(co_quai, "phòng có quái hiện (để kiểm bể sprite)")
	if wv._elite_mat != null:
		t.near(float(wv._elite_mat.get_shader_parameter("ac_mong_giam")), 0.0, 1e-6, "chương 2: Tinh Anh không nhuộm")
	_free_run(t, rc)
	return true
