extends RefCounted
## Test Làng + Chọn chương (story 004 phần 1; docs/05 §2, §4.2, §4.3, §7.1, §7.2; 02 §9). Quy ước tests/run_tests.gd.
## Luật mở dần / mở chương ở Unlocks (thuần dữ liệu); màn dựng trong cây (headless) và bấm nút như kịch bản.


func _profile(so_luot: int, extra: Dictionary = {}) -> Dictionary:
	var d := Profile.defaults()
	d["so_luot"] = so_luot
	d.merge(extra, true)
	return d


## 05 §7.2: lượt 0 chỉ thuyền; sau lượt 1 Mặt Trống + Thư Tịch; lượt 2 thêm Thử thách / Thành tựu / Trang phục; lượt 3 Cửa hàng + Rương.
func test_mo_dan_tinh_nang_theo_so_luot(t: Object) -> bool:
	t.eq(Array(Unlocks.features(_profile(0))), ["chon_chuong"], "lượt 0: chỉ Lên đường")
	t.eq(Array(Unlocks.features(_profile(1))), ["chon_chuong", "mat_trong", "thu_tich"], "sau lượt 1")
	t.eq(Array(Unlocks.features(_profile(2))), ["chon_chuong", "mat_trong", "thu_tich", "thanh_tuu", "trang_phuc", "thu_thach"],
		"sau lượt 2")
	t.eq(Array(Unlocks.features(_profile(3))), ["chon_chuong", "mat_trong", "thu_tich", "thanh_tuu", "trang_phuc", "thu_thach",
		"ruong", "cua_hang"], "sau lượt 3")
	return true


## Lò Đúc (05 §7.2): mở Nỏ, hoặc có vũ khí cấp > 1, hoặc ≥ 600 vỏ sò.
func test_lo_duc_mo_khi_nang_duoc_vu_khi(t: Object) -> bool:
	t.check(not Unlocks.forge_open(_profile(5, {"vo_so": 599})), "599 sò, chỉ Lao cấp 1: chưa mở")
	t.check(Unlocks.forge_open(_profile(0, {"vo_so": 600})), "600 sò: mở")
	t.check(Unlocks.forge_open(_profile(0, {"vu_khi": {"lao_dong": 1, "no_dong": 1}})), "mở Nỏ: mở")
	t.check(Unlocks.forge_open(_profile(0, {"vu_khi": {"lao_dong": 2}})), "Lao cấp 2: mở")
	t.check(Unlocks.features(_profile(1, {"vo_so": 700})).has("lo_duc"), "features có lo_duc")
	return true


## 02 §9: chương 1 có sẵn, chương n+1 mở khi thắng chương n (Thường); đã mở mà chưa có nội dung (chuong.json) → "sap_co".
func test_mo_chuong_theo_chuong_thang(t: Object) -> bool:
	# Fork: chương duy nhất (5) luôn mở (checklist §4 — khóa chương gỡ).
	var trong := _profile(0)
	t.eq(Unlocks.chapter_state(trong, 5), "mo", "chương 5 có sẵn (luôn mở)")
	t.check(not Unlocks.nightmare_available(trong, 5), "chưa thắng → không có công tắc Ác Mộng")
	var sau_c5 := _profile(4, {"chuong_thang": [5]})
	t.eq(Unlocks.chapter_state(sau_c5, 5), "mo", "thắng chương 5 → vẫn mở")
	t.check(Unlocks.nightmare_available(sau_c5, 5), "thắng chương 5 → công tắc Ác Mộng chương 5")
	t.check(Unlocks.built_chapters().has(5) and Unlocks.built_chapters().size() == 1, "chuong.json chỉ có chương 5")
	return true


## 05 §2, §7.1: lần mở đầu (0 lượt, không lượt dở) vào thẳng lượt; đã chơi hoặc có lượt dở → Làng.
func test_mo_app_lan_dau_vao_thang_luot(t: Object) -> bool:
	t.eq(Unlocks.boot_target(_profile(0), false), "luot", "lần đầu: không menu")
	t.eq(Unlocks.boot_target(_profile(0), true), "lang", "lượt đầu bị tắt giữa chừng → Làng (thẻ Tiếp tục)")
	t.eq(Unlocks.boot_target(_profile(1), false), "lang", "đã chơi 1 lượt → Làng")
	return true


# --- Màn trong cây cảnh --------------------------------------------------------------------------------

func _with_profile(d: Dictionary) -> String:
	var old := SaveIO.base_dir
	SaveIO.base_dir = "user://test_lang/"
	Profile.reset()
	Profile.data().merge(d, true)
	return old


func _restore(old: String) -> void:
	Profile.reset()
	Profile.unload()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_lang"))
	SaveIO.base_dir = old
	UiKit.clear_cache()


func _add(t: Object, n: Control) -> void:
	(t as SceneTree).root.add_child(n)
	if not n.is_node_ready():
		n.call("_ready")


func _free(t: Object, n: Node) -> void:
	(t as SceneTree).root.remove_child(n)
	n.free()


func _button(root: Node, text: String) -> Button:
	for n in root.find_children("*", "Button", true, false):
		var b := n as Button
		if b != null and b.visible and not b.disabled and (b.text == text or b.tooltip_text == text):
			return b
	return null


## Làng hồ sơ trống: chỉ thuyền bấm được, nhà chưa mở vẽ bản khóa, không ô lưới; thuyền → chapter_select_requested;
## Thư Tịch (đã mở sau lượt 1) → screen_requested("thu_tich") (màn: test_thu_tich; Mặt Trống / Lò Đúc: test_mat_trong).
func test_lang_ho_so_trong_chi_co_thuyen(t: Object) -> bool:
	var old := _with_profile({})
	var v := Village.new()
	_add(t, v)
	t.check(_button(v, Village.feature_name("chon_chuong")) != null, "có thuyền Lên đường")
	t.check(_button(v, Village.feature_name("mat_trong")) == null, "Mặt Trống chưa bấm được")
	t.check(v.find_child("Khoa_mat_trong", true, false) != null, "Mặt Trống vẽ bản khóa")
	t.check(v.find_child("LuoiO", true, false) == null, "không có lưới ô dưới (05 §4.2: ô chưa mở không hiện)")
	t.check(v.find_child("TheTiepTuc", true, false) == null, "không lượt dở → không thẻ Tiếp tục")
	var got := [0]
	v.chapter_select_requested.connect(func() -> void: got[0] += 1)
	_button(v, Village.feature_name("chon_chuong")).pressed.emit()
	t.eq(got[0], 1, "thuyền → Chọn chương")
	_free(t, v)
	Profile.data()["so_luot"] = 2
	v = Village.new()
	_add(t, v)
	var mt := _button(v, Village.feature_name("mat_trong"))
	t.check(mt != null, "sau lượt 1: Mặt Trống bấm được")
	var th := _button(v, Village.feature_name("thu_tich"))
	t.check(th != null, "sau lượt 1: Thư Tịch bấm được")
	if th != null:
		var asked: Array = []
		v.screen_requested.connect(func(id: String) -> void: asked.append(id))
		th.pressed.emit()
		t.eq(asked, ["thu_tich"], "Thư Tịch → màn Thư Tịch (story 004 phần 4; trước: sắp có)")
	t.check(v.find_child("O_thanh_tuu", true, false) != null, "sau lượt 2: ô Thành tựu")
	t.check(v.find_child("O_cua_hang", true, false) == null, "chưa tới lượt 3: không ô Cửa hàng")
	_free(t, v)
	_restore(old)
	return true


## Có lượt dở (04 §8): thẻ Tiếp tục ghi chương · phòng; thuyền không mở Chọn chương; Bỏ lượt cần hai lần chạm.
func test_lang_luot_do_tiep_tuc_va_bo_luot(t: Object) -> bool:
	var old := _with_profile({"so_luot": 1})
	var v := Village.new()
	v.has_saved_run = true
	v.saved_run_info = {"chuong": 1, "phong": 7}
	_add(t, v)
	var go := v.find_child("NutTiepTuc", true, false) as Button
	t.check(go != null, "có nút Tiếp tục")
	if go != null:
		t.eq(go.text, Village.continue_text(1, 7), "chữ thẻ Tiếp tục")
		t.check(go.text.contains("7"), "thẻ Tiếp tục ghi phòng 7")
	var cont := [0, 0, 0]
	v.continue_requested.connect(func() -> void: cont[0] += 1)
	v.abandon_requested.connect(func() -> void: cont[1] += 1)
	v.chapter_select_requested.connect(func() -> void: cont[2] += 1)
	if go != null:
		go.pressed.emit()
	t.eq(cont[0], 1, "Tiếp tục → continue_requested")
	_button(v, Village.feature_name("chon_chuong")).pressed.emit()
	t.eq(cont[2], 0, "còn lượt dở: thuyền không mở Chọn chương")
	t.check(v.toast_text() != "", "thuyền báo còn lượt dở")
	var ab := v.find_child("NutBoLuot", true, false) as Button
	ab.pressed.emit()
	t.eq(cont[1], 0, "Bỏ lượt lần 1 chưa bỏ")
	ab.pressed.emit()
	t.eq(cont[1], 1, "Bỏ lượt lần 2 → abandon_requested")
	t.check(Array(v.visible_features()).has("tiep_tuc"), "visible_features có tiep_tuc")
	_free(t, v)
	_restore(old)
	return true


## Chọn chương: chương 1 VÀO được (lựa chọn mặc định Thường + Lao Đồng); thẻ chương 2 khóa → VÀO tắt; không công tắc Ác Mộng khi
## chưa thắng; vũ khí chưa mở không chọn được (dòng mô tả nói điều kiện); thắng chương 1 → công tắc hiện, chọn Ác Mộng vào header.
func test_chon_chuong_khoa_va_vao(t: Object) -> bool:
	var old := _with_profile({})
	var cs := ChapterSelect.new()
	_add(t, cs)
	var go := cs.find_child("NutVao", true, false) as Button
	t.check(go != null and not go.disabled, "chương 5: VÀO bật")
	t.check(not (cs.find_child("CongTac", true, false) as Control).visible, "chưa thắng: không công tắc Ác Mộng")
	t.eq(cs.choice_text(), "the=5:mo,do_kho=thuong,vu_khi=lao_dong", "lua_chon thẻ 5 (thẻ duy nhất của fork)")
	(cs.find_child("VuKhi_no_dong", true, false) as Button).pressed.emit()
	t.eq(str(cs.choice["vu_khi"]), "lao_dong", "Nỏ chưa mở: không chọn được")
	t.check((cs.find_child("MoTaVuKhi", true, false) as Label).text.contains(ChapterSelect.weapon_name("no_dong")), "mô tả nói Nỏ")
	var got: Array = []
	cs.start_requested.connect(func(c: Dictionary) -> void: got.append(c))
	go.pressed.emit()
	t.eq(got.size(), 1, "VÀO → start_requested")
	if not got.is_empty():
		t.eq(got[0], {"chuong": 5, "do_kho": "thuong", "vu_khi": "lao_dong"}, "lựa chọn gửi đi")
	_free(t, cs)
	Profile.data()["chuong_thang"] = [5]
	Profile.data()["vu_khi"] = {"lao_dong": 2, "no_dong": 1}
	cs = ChapterSelect.new()
	_add(t, cs)
	t.check((cs.find_child("CongTac", true, false) as Control).visible, "thắng chương 5: có công tắc")
	(cs.find_child("NutCongTac", true, false) as Button).pressed.emit()
	(cs.find_child("VuKhi_no_dong", true, false) as Button).pressed.emit()
	t.eq(cs.choice_text(), "the=5:mo,do_kho=ac_mong,vu_khi=no_dong", "Ác Mộng + Nỏ Đồng")
	t.check(cs.find_child("Tick_thuong", true, false) != null, "dấu ✓ đã thắng Thường")
	_free(t, cs)
	_restore(old)
	return true


## 05 §7.1 bước 6: sau lượt đầu, chưa khắc ô nào → mũi tên trên biển Mặt Trống; đã khắc → không; hồ sơ trống → không.
func test_lang_mui_ten_buoc_6_chi_mat_trong_sau_luot_dau(t: Object) -> bool:
	var old := _with_profile({"so_luot": 1})
	var v := Village.new()
	_add(t, v)
	t.check(v.find_child("MuiTen_mat_trong", true, false) != null, "sau lượt 1, chưa khắc: có mũi tên trên Mặt Trống")
	_free(t, v)
	Profile.data()["mat_trong"] = {"mt_mau": 1}
	v = Village.new()
	_add(t, v)
	t.check(v.find_child("MuiTen_mat_trong", true, false) == null, "đã khắc ô: thôi chỉ")
	_free(t, v)
	Profile.reset()
	v = Village.new()
	_add(t, v)
	t.check(v.find_child("MuiTen_*", true, false) == null, "hồ sơ trống: không mũi tên")
	_free(t, v)
	_restore(old)
	return true


## Story 009: chạm vũ khí chưa mở ở Chọn chương — đã đủ điều kiện thì chỉ tới Lò Đúc (mở bằng tay, miễn phí), chưa đủ thì nói điều kiện.
func test_chon_chuong_goi_y_mo_vu_khi(t: Object) -> bool:
	var p := Profile.defaults()
	t.check(ChapterSelect.locked_weapon_hint(p, "no_dong").contains("5"), "chưa thắng chương 5: nói điều kiện chương 5")
	t.check(not ChapterSelect.locked_weapon_hint(p, "no_dong").contains("Lò Đúc") and not ChapterSelect.locked_weapon_hint(p, "no_dong").contains("Forge"),
		"chưa đủ điều kiện: không chỉ tới Lò Đúc")
	t.check(ChapterSelect.locked_weapon_hint(p, "riu_xeo").contains("5"), "Rìu: chương 5 (Ác Mộng)")
	# Fork Gióng 07/12: Rìu mở khi thắng chương 5 Ác Mộng — gợi ý phải nói Ác Mộng, không ghi (Thường) sai như trước;
	# Nỏ mở khi thắng Thường nên vẫn ghi (Thường).
	t.check(ChapterSelect.locked_weapon_hint(p, "riu_xeo").contains("Ác Mộng") or ChapterSelect.locked_weapon_hint(p, "riu_xeo").contains("Nightmare"),
		"Rìu: nói Ác Mộng (%s)" % ChapterSelect.locked_weapon_hint(p, "riu_xeo"))
	t.check(not ChapterSelect.locked_weapon_hint(p, "riu_xeo").contains("(Thường)") and not ChapterSelect.locked_weapon_hint(p, "riu_xeo").contains("(Normal)"),
		"Rìu: không ghi (Thường) sai")
	t.check(LoDuc.unlock_hint("riu_xeo").contains("Ác Mộng") or LoDuc.unlock_hint("riu_xeo").contains("Nightmare"),
		"Lò Đúc: Rìu nói Ác Mộng (%s)" % LoDuc.unlock_hint("riu_xeo"))
	t.check(LoDuc.unlock_hint("no_dong").contains("(Thường)") or LoDuc.unlock_hint("no_dong").contains("(Normal)"),
		"Lò Đúc: Nỏ vẫn (Thường) (%s)" % LoDuc.unlock_hint("no_dong"))
	# Fork Gióng 06/12: Long Châu mở theo thành tựu tt31 — gợi ý nói tên thành tựu, không nói chương 3 đã cắt.
	var hl := ChapterSelect.locked_weapon_hint(p, "long_chau")
	t.check(hl.contains("Tre đằng ngà") or hl.contains("Ivory Bamboo"), "Long Châu: nói thành tựu tt31 (%s)" % hl)
	t.check(not hl.contains("chương 3") and not hl.contains("chapter 3"), "Long Châu: không nhắc chương 3 đã cắt")
	p["thanh_tuu"] = {"tt31": {"xong": true, "nhan": false}}
	var hl2 := ChapterSelect.locked_weapon_hint(p, "long_chau")
	t.check(hl2.contains("Lò Đúc") or hl2.contains("Forge"), "xong tt31: chỉ tới Lò Đúc (%s)" % hl2)
	p["chuong_thang"] = [5]
	t.eq(LoDuc.state(p, "no_dong"), LoDuc.CAN_UNLOCK, "thắng chương 5: Nỏ mở được")
	var h := ChapterSelect.locked_weapon_hint(p, "no_dong")
	t.check(h.contains("Lò Đúc") or h.contains("Forge"), "thắng chương 5: chỉ tới Lò Đúc (%s)" % h)
	t.check(ChapterSelect.locked_weapon_hint(p, "riu_xeo").contains("5"), "Rìu vẫn chờ chương 5 Ác Mộng")
	return true

