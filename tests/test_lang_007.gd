extends RefCounted
## Màn meta story 007 dựng trong cây (headless) và bấm nút như kịch bản (docs/05 §4.2, §4.3, §4.11, §4.12, §5; 04 §5.2, §6, §7.1; 02 §9).
## Chốt (giống tinh thần tests/test_quyet_dinh_giao_dien.gd): **Làng không còn tính năng "sắp có"** — mọi nhà / ô / nút đã mở đều mở một màn
## thật, main.gd có nhánh đổi màn cho từng id. Quy ước tests/run_tests.gd.

const DIR := "user://test_lang_007/"


func _with_profile(d: Dictionary) -> String:
	var old := SaveIO.base_dir
	SaveIO.base_dir = DIR
	Profile.reset()
	Profile.data().merge(d, true)
	return old


func _restore(old: String) -> void:
	Profile.reset()
	Profile.unload()
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR.path_join(f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	SaveIO.base_dir = old
	UiKit.clear_cache()
	Lich.ngay_gia = ""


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


func _texts(root: Node) -> String:
	var parts := PackedStringArray()
	for n in root.find_children("*", "Label", true, false):
		parts.append((n as Label).text)
	for n in root.find_children("*", "Button", true, false):
		parts.append((n as Button).text)
	return "\n".join(parts)


# --- Chốt: Làng không còn "sắp có" ------------------------------------------------------------------------------

## Hồ sơ đủ mọi tính năng (sau lượt 3, Lò Đúc mở): bấm từng nhà / ô / bánh răng → `screen_requested(id)` đúng id, KHÔNG dải "sắp có";
## main.gd có nhánh `_do_go` cho mọi id. Thêm tính năng Làng mà quên màn → test hỏng.
func test_lang_khong_con_tinh_nang_sap_co(t: Object) -> bool:
	var old := _with_profile({"so_luot": 5, "vo_so": 700})
	var v := Village.new()
	_add(t, v)
	var asked: Array = []
	v.screen_requested.connect(func(id: String) -> void: asked.append(id))
	var ids := Array(Unlocks.features(Profile.data()))
	ids.erase("chon_chuong")
	ids.append("cai_dat")
	t.check(ids.size() >= 9, "đủ tính năng: %s" % str(ids))
	var soon := UiKit.trf("ui.lang.sap_co", "%s: sắp có", [""]).strip_edges()
	for id: String in ids:
		var b := v.find_child("Nha_" + id, true, false) as Button
		if b == null:
			b = v.find_child("O_" + id, true, false) as Button
		if b == null and id == "cai_dat":
			b = v.find_child("NutCaiDat", true, false) as Button
		t.check(b != null, "có nút %s" % id)
		if b == null:
			continue
		asked.clear()
		b.pressed.emit()
		t.eq(asked, [id], "%s → màn riêng" % id)
		t.check(not v.toast_text().contains(soon), "%s không 'sắp có'" % id)
		t.check(Village.SCREENS.has(id), "Village.SCREENS có %s" % id)
	_free(t, v)
	var main_src := FileAccess.get_file_as_string("res://src/main.gd")
	for id: String in ids:
		t.check(main_src.contains('\t\t"%s":\n' % id), "main.gd::_do_go có nhánh \"%s\"" % id)
	_restore(old)
	return true


## Chấm đỏ ô lưới (05 §4.2): Thành tựu xong chưa nhận, Rương hôm nay chưa mở; mở rương / nhận xong → hết chấm.
func test_lang_cham_do_thanh_tuu_ruong(t: Object) -> bool:
	var old := _with_profile({"so_luot": 3, "huong_dan_xong": true})
	Lich.ngay_gia = "20261029"
	var v := Village.new()
	_add(t, v)
	t.check(v.find_child("ChamDo_thanh_tuu", true, false) != null, "Lên bờ xong chưa nhận → chấm Thành tựu")
	t.check(v.find_child("ChamDo_ruong", true, false) != null, "rương chưa mở → chấm Rương")
	_free(t, v)
	ThanhTuu.claim(Profile.data(), "tt01")
	RuongNgay.open(Profile.data(), "20261029")
	v = Village.new()
	_add(t, v)
	t.check(v.find_child("ChamDo_thanh_tuu", true, false) == null, "đã nhận → hết chấm")
	t.check(v.find_child("ChamDo_ruong", true, false) == null, "đã mở → hết chấm")
	var lq := v.find_child("LongQuan", true, false) as CanvasItem
	t.check(lq != null and lq.material == null, "trang phục mặc định: không shader")
	_free(t, v)
	TrangPhuc.grant(Profile.data(), "tp_hac_long")
	TrangPhuc.equip(Profile.data(), "tp_hac_long")
	v = Village.new()
	_add(t, v)
	lq = v.find_child("LongQuan", true, false) as CanvasItem
	t.check(lq != null and lq.material == TrangPhuc.material("tp_hac_long"), "Long Quân ở Làng mặc Hắc Long")
	_free(t, v)
	_restore(old)
	return true


# --- Thành tựu ----------------------------------------------------------------------------------------------------

func test_man_thanh_tuu_nhan(t: Object) -> bool:
	var old := _with_profile({"so_luot": 2, "huong_dan_xong": true})
	var a := Achievements.new()
	_add(t, a)
	t.eq(a.find_child("DanhSach", true, false).get_child_count(), ThanhTuu.ids().size(), "mỗi thành tựu một thẻ (28 ở bản 1.1)")
	t.check(ThanhTuu.is_done(Profile.data(), "tt01"), "mở màn: sync xong Lên bờ")
	var b := _button(a, UiKit.trf("ui.thanh_tuu.nhan_tt", "Nhận %s", [ThanhTuu.title("tt01")]))
	t.check(b != null, "nút Nhận Lên bờ")
	if b != null:
		b.pressed.emit()
	t.eq(int(Profile.data()["ngoc_trai"]), 10, "+10 ngọc")
	t.check(ThanhTuu.is_claimed(Profile.data(), "tt01"), "đã nhận")
	t.check(a.toast_text() != "", "dải thông báo")
	_free(t, a)
	_restore(old)
	return true


# --- Trang phục ---------------------------------------------------------------------------------------------------

func test_man_trang_phuc_mua_hai_cham_va_dung(t: Object) -> bool:
	var old := _with_profile({"so_luot": 2, "ngoc_trai": 320})
	var w := Wardrobe.new()
	_add(t, w)
	var name_ds := TrangPhuc.title("tp_dong_son")
	var buy := _button(w, UiKit.trf("ui.trang_phuc.mua_tt", "Mua %s", [name_ds]))
	t.check(buy != null, "nút Mua Đông Sơn")
	t.check(_button(w, UiKit.trf("ui.trang_phuc.mua_tt", "Mua %s", [TrangPhuc.title("tp_long_vuong")])) == null, "Long Vương không bán")
	if buy != null:
		buy.pressed.emit()
		t.eq(int(Profile.data()["ngoc_trai"]), 320, "chạm 1: chưa trừ")
		_free(t, w)
		w = Wardrobe.new()
		w.preview_id = "tp_dong_son"
		w.set("_armed", "tp_dong_son")
		_add(t, w)
		buy = _button(w, UiKit.trf("ui.trang_phuc.mua_tt", "Mua %s", [name_ds]))
		t.check(buy != null and buy.text == UiKit.tr_or("ui.trang_phuc.chac_mua", "Chắc chắn mua?"), "chạm 1 → 'Chắc chắn mua?'")
		if buy != null:
			buy.pressed.emit()
	t.eq(int(Profile.data()["ngoc_trai"]), 20, "chạm 2: −300 ngọc")
	t.eq(TrangPhuc.equipped(Profile.data()), "tp_dong_son", "mua xong khoác luôn")
	t.check((w.find_child("LongQuan", true, false) as CanvasItem).material != null, "khung xem có bảng màu")
	_free(t, w)
	w = Wardrobe.new()
	_add(t, w)
	var wear := _button(w, UiKit.trf("ui.trang_phuc.dung_tt", "Dùng %s", [TrangPhuc.title("tp_mac_dinh")]))
	t.check(wear != null, "nút Dùng mặc định")
	if wear != null:
		wear.pressed.emit()
	t.eq(TrangPhuc.equipped(Profile.data()), "tp_mac_dinh", "về mặc định")
	_free(t, w)
	_restore(old)
	return true


# --- Thử thách ngày ---------------------------------------------------------------------------------------------

func test_man_thu_thach_vao(t: Object) -> bool:
	var old := _with_profile({"so_luot": 2, "vu_khi": {"lao_dong": 1, "no_dong": 1}})
	var d := DailyChallenge.new()
	d.ngay = "20261029"
	_add(t, d)
	for id in ThuThach.rules_for("20261029"):
		t.check(d.find_child("Luat_" + id, true, false) != null, "có luật %s" % id)
	t.check(d.find_child("KhongHoiSinh", true, false) != null, "dòng Không có Hồi sinh?")
	t.check(d.find_child("DaNhanHomNay", true, false) == null, "chưa nhận hôm nay")
	var got: Array = []
	d.start_requested.connect(func(w: String) -> void: got.append(w))
	(d.find_child("NutVao", true, false) as Button).pressed.emit()
	t.eq(got, [ThuThach.weapon_for(Profile.data(), "20261029", "lao_dong")], "VÀO → vũ khí của ngày")
	_free(t, d)
	ThuThach.apply_reward(Profile.data(), "20261029", 20, true)
	d = DailyChallenge.new()
	d.ngay = "20261029"
	d.has_saved_run = true
	_add(t, d)
	t.check(d.find_child("DaNhanHomNay", true, false) != null, "Đã nhận hôm nay")
	t.check((d.find_child("NutVao", true, false) as Button).disabled, "còn lượt dở: VÀO tắt")
	_free(t, d)
	_restore(old)
	return true


# --- Rương ngày -------------------------------------------------------------------------------------------------

## Có quảng cáo (Stub, 0 s): nút "Mở (xem quảng cáo)" → thưởng → mở; không quảng cáo: "Mở" mở thẳng (04 §7.1).
func test_man_ruong_mo_qua_quang_cao_va_mien_phi(t: Object) -> bool:
	var old := _with_profile({"so_luot": 3})
	var ads := StubAdsProvider.new()
	ads.enabled = true
	ads.duration = 0.0
	ads.save_profile = false
	var c := DailyChest.new()
	c.ngay = "20261029"
	c.ads = ads
	_add(t, c)
	var b := c.find_child("NutMo", true, false) as Button
	t.eq(b.text, UiKit.tr_or("ui.ruong.mo_qc", "Mở (xem quảng cáo)"), "có quảng cáo: nút xem quảng cáo")
	t.check(c.find_child("NoiDung", true, false).get_child_count() == 2, "nội dung thứ Năm hiện trước: 150 vỏ sò + 1 đổi thẻ")
	b.pressed.emit()
	t.eq(int(Profile.data()["vo_so"]), 150, "+150 vỏ sò")
	t.eq(int(Profile.data()["doi_the_du_tru"]), 1, "+1 lượt đổi dự trữ")
	t.check(not b.visible, "đã mở: ẩn nút")
	t.check((c.find_child("TrangThai", true, false) as Label).visible, "Đã mở hôm nay")
	_free(t, c)
	ads.free()
	c = DailyChest.new()
	c.ngay = "20261031"
	_add(t, c)
	b = c.find_child("NutMo", true, false) as Button
	if c.ads == null:
		t.eq(b.text, UiKit.tr_or("ui.ruong.mo", "Mở"), "không quảng cáo: Mở miễn phí")
		b.pressed.emit()
		t.eq(int(Profile.data()["ngoc_trai"]), 10, "thứ Bảy: +10 ngọc")
	_free(t, c)
	_restore(old)
	return true


# --- Cài đặt -----------------------------------------------------------------------------------------------------

func test_man_cai_dat_doi_va_luu(t: Object) -> bool:
	var old := _with_profile({"so_luot": 1})
	var s := Settings.new()
	_add(t, s)
	_button(s, UiKit.tr_or("ui.cai_dat.nhac", "Nhạc") + " -").pressed.emit()
	t.eq(snappedf(float(Profile.setting("nhac")), 0.01), 0.6, "Nhạc 70 → 60%")
	_button(s, UiKit.tr_or("ui.cai_dat.giam_chuyen_dong", "Giảm chuyển động")).pressed.emit()
	t.check(Profile.reduced_motion(), "Giảm chuyển động bật")
	_button(s, UiKit.tr_or("ui.cai_dat.ban_kinh_can", "Bán kính cần") + " +").pressed.emit()
	t.eq(int(Profile.setting("ban_kinh_can")), 30, "bán kính 28 → 30")
	var rm := s.find_child("CongTac_rung_man", true, false) as Button
	rm.pressed.emit()
	t.eq(float(Profile.setting("rung_man")), 0.0, "rung màn 100% → 0%")
	var langs: Array = []
	s.language_changed.connect(func(l: String) -> void: langs.append(l))
	var cur := str(Profile.setting("ngon_ngu"))
	var other := "en" if cur == "vi" else "vi"
	(s.find_child("NgonNgu_" + other, true, false) as Button).pressed.emit()
	t.eq(langs, [other], "đổi ngôn ngữ")
	t.eq(str(Profile.setting("ngon_ngu")), other, "ghi hồ sơ")
	TranslationServer.set_locale(cur)
	var cleared := [0]
	s.data_cleared.connect(func() -> void: cleared[0] += 1)
	Profile.data()["vo_so"] = 99
	var wipe := s.find_child("NutXoaDuLieu", true, false) as Button
	wipe.pressed.emit()
	wipe.pressed.emit()
	t.eq(cleared[0], 0, "hai chạm: chưa xóa")
	wipe.pressed.emit()
	t.eq(cleared[0], 1, "chạm 3: xóa")
	t.eq(int(Profile.data()["vo_so"]), 0, "hồ sơ trống")
	t.eq(str(Profile.setting("ngon_ngu")), other, "giữ ngôn ngữ đang chọn")
	t.check(Settings.summary().contains("giam_chuyen_dong=false"), "kiem cai_dat sau xóa")
	_free(t, s)
	_restore(old)
	return true


## Duyệt RC 30/10 S1: Cài đặt kéo nội dung lên không cuộn trên Pixel 3. PanelContainer (khung nhóm) và nút mặc định STOP nuốt cú kéo
## trước khi tới ScrollContainer → mọi khung / nút trong danh sách cuộn của các màn meta phải PASS (nút vẫn nhận chạm nhanh).
## Kiểm kéo thật qua Viewport: kịch bản chạm `cai_dat_cuon.txt` (`vuot`, `kiem cuon`).
func test_cuon_meta_khung_va_nut_khong_nuot_keo(t: Object) -> bool:
	var old := _with_profile({"so_luot": 3, "thanh_tuu": {}, "huong_dan_xong": true})
	var makers: Array = [
		["cai_dat", func() -> Control: return Settings.new()],
		["thanh_tuu", func() -> Control: return Achievements.new()],
		["trang_phuc", func() -> Control: return Wardrobe.new()],
		["thu_thach", func() -> Control: return DailyChallenge.new()],
	]
	for mk: Array in makers:
		var scr: Control = (mk[1] as Callable).call()
		_add(t, scr)
		var sc := scr.find_child("Cuon", true, false) as ScrollContainer
		t.check(sc != null, "%s: có danh sách cuộn" % mk[0])
		if sc != null:
			var stop := PackedStringArray()
			for n: Node in sc.find_children("*", "Control", true, false):
				var c := n as Control
				if c.mouse_filter == Control.MOUSE_FILTER_STOP and not c is ScrollBar:
					stop.append("%s(%s)" % [c.name, c.get_class()])
			t.eq(", ".join(stop), "", "%s: không control con nào STOP (nuốt kéo dọc)" % mk[0])
		if mk[0] == "thanh_tuu":
			# Nhận xong màn dựng lại hàng (call_deferred) — hàng mới cũng phải PASS.
			var nb := _button(scr, UiKit.trf("ui.thanh_tuu.nhan_tt", "Nhận %s", [ThanhTuu.title("tt01")]))
			t.check(nb != null, "thanh_tuu: có nút Nhận tt01")
			if nb != null:
				nb.pressed.emit()
				scr.call("_refresh")
				var left := 0
				for n: Node in sc.find_children("*", "Control", true, false):
					if (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP and not n is ScrollBar and not n.is_queued_for_deletion():
						left += 1
				t.eq(left, 0, "thanh_tuu: sau Nhận, hàng dựng lại vẫn không STOP")
		_free(t, scr)
	_restore(old)
	return true


## Duyệt RC 30/10 N11: chạm biển tên nhà ("Mặt Trống", "Lò Đúc"…) không mở — chỉ hình nhà là vùng chạm. Mỗi nhà đã mở: một nút trùm
## trọn biển (cao ≥ 36 px), bấm thì mở đúng màn của nhà đó.
func test_lang_bien_ten_nha_bam_duoc(t: Object) -> bool:
	var old := _with_profile({"so_luot": 5, "vu_khi": {"lao_dong": 1, "no_dong": 1}, "huong_dan_xong": true})
	var v := Village.new()
	_add(t, v)
	var asked: Array = []
	v.screen_requested.connect(func(id: String) -> void: asked.append(id))
	v.chapter_select_requested.connect(func() -> void: asked.append("chon_chuong"))
	var n := 0
	for id: String in Unlocks.HOUSES:
		var sign := v.find_child("Bien_" + id, true, false) as Control
		if sign == null:
			continue
		n += 1
		var b := v.find_child("BienNut_" + id, true, false) as Button
		t.check(b != null, "%s: có nút trên biển tên" % id)
		if b == null:
			continue
		var br := Rect2(b.position, b.size)
		t.check(br.encloses(Rect2(sign.position, sign.size).grow(-0.5)), "%s: nút trùm trọn biển (%s / %s)" % [id, br, Rect2(sign.position, sign.size)])
		t.check(b.size.y >= 36.0, "%s: nút biển cao ≥ 36 px" % id)
		t.eq(b.get_parent(), sign.get_parent(), "%s: cùng lớp với biển" % id)
		t.check(b.get_index() < sign.get_index(), "%s: nút nằm dưới biển (biển bỏ qua chạm → chạm rơi xuống nút)" % id)
		asked.clear()
		b.pressed.emit()
		t.eq(asked, [id], "%s: chạm biển mở đúng màn" % id)
	t.check(n >= 3, "Làng có ≥ 3 biển nhà (%d)" % n)
	_free(t, v)
	_restore(old)
	return true


## Duyệt RC 30/10 N13: Nhận xong, danh sách Thành tựu đổi chỗ ngay dưới ngón (ô đã nhận tụt xuống) → cú chạm thứ hai rơi vào ô khác.
## Thứ tự giữ nguyên tới khi mở lại màn; mở lại thì ô chờ nhận lên đầu như cũ.
func test_thanh_tuu_nhan_khong_doi_cho(t: Object) -> bool:
	var old := _with_profile({"so_luot": 3, "huong_dan_xong": true, "chuong_thang": [1]})
	var a := Achievements.new()
	_add(t, a)
	var rows := func(n: Node) -> PackedStringArray:
		var out := PackedStringArray()
		for c: Node in n.find_child("DanhSach", true, false).get_children():
			if not c.is_queued_for_deletion():
				out.append(str(c.name))
		return out
	var before: PackedStringArray = rows.call(a)
	t.check(before.size() >= 2 and before[0] == "TT_tt01" and before[1] == "TT_tt02", "mở màn: hai ô chờ nhận ở đầu (%s)" % ", ".join(before.slice(0, 3)))
	var nb := _button(a, UiKit.trf("ui.thanh_tuu.nhan_tt", "Nhận %s", [ThanhTuu.title("tt01")]))
	t.check(nb != null, "có nút Nhận tt01")
	if nb != null:
		nb.pressed.emit()
		a.call("_refresh")
		var after: PackedStringArray = rows.call(a)
		t.eq(after, before, "Nhận xong: thứ tự hàng không đổi")
		t.check(_button(a, UiKit.trf("ui.thanh_tuu.nhan_tt", "Nhận %s", [ThanhTuu.title("tt02")])) != null, "ô thứ hai vẫn còn nút Nhận ở chỗ cũ")
	_free(t, a)
	var b := Achievements.new()
	_add(t, b)
	var reopened: PackedStringArray = rows.call(b)
	t.eq(reopened[0], "TT_tt02", "mở lại màn: ô còn chờ nhận lên đầu")
	_free(t, b)
	_restore(old)
	return true


## Giảm chuyển động: mũi tên chỉ đường ở Làng đứng yên (không vẽ lại theo thời gian).
func test_giam_chuyen_dong_mui_ten_lang(t: Object) -> bool:
	var old := _with_profile({"so_luot": 1})
	Profile.set_setting("giam_chuyen_dong", true)
	var v := Village.new()
	_add(t, v)
	var arrow := v.find_child("MuiTen_mat_trong", true, false)
	t.check(arrow != null, "có mũi tên chỉ Mặt Trống")
	if arrow != null:
		arrow.call("_process", 0.5)
		t.eq(float(arrow.get("_t")), 0.0, "đồng hồ mũi tên không chạy")
	_free(t, v)
	_restore(old)
	return true


# --- Thư Tịch › Luyện trùm ----------------------------------------------------------------------------------------

func test_thu_tich_luyen_trum_chi_trum_da_gap(t: Object) -> bool:
	var old := _with_profile({"so_luot": 2, "trum_da_gap": ["thuong_luong"], "trum_da_ha": []})
	var c := Codex.new()
	_add(t, c)
	c.open_page("trum_phu_thuong_luong")
	var got: Array = []
	c.practice_requested.connect(func(k: String) -> void: got.append(k))
	var b := c.find_child("NutLuyenTrum", true, false) as Button
	t.check(b != null, "đã gặp Thuồng Luồng (chưa hạ): có Luyện trùm")
	t.check(c.find_child("KhongThuong", true, false) != null, "dòng Không nhận thưởng")
	if b != null:
		b.pressed.emit()
	t.eq(got, ["thuong_luong"], "→ practice_requested")
	c.open_page("trum_ngu_tinh")
	t.check(c.find_child("NutLuyenTrum", true, false) == null, "chưa gặp Ngư Tinh: không")
	c.open_page("quai_tom_binh")
	t.check(c.find_child("NutLuyenTrum", true, false) == null, "trang quái: không")
	_free(t, c)
	_restore(old)
	return true


# --- Ác Mộng mỗi chương ---------------------------------------------------------------------------------------

## 02 §9, 05 §4.3: công tắc Ác Mộng hiện ở MỌI chương đã thắng Thường, và chỉ chương đó.
func test_ac_mong_moi_chuong_sau_khi_thang(t: Object) -> bool:
	var old := _with_profile({"so_luot": 9, "chuong_thang": [1, 2]})
	var cs := ChapterSelect.new()
	_add(t, cs)
	var toggle := cs.find_child("CongTac", true, false) as Control
	for n: int in [1, 2, 3]:
		cs.set_index(n - 1)
		var expect: bool = n <= 2 and Unlocks.chapter_state(Profile.data(), n) == "mo"
		t.eq(toggle.visible, expect, "chương %d: công tắc %s" % [n, "hiện" if expect else "ẩn"])
	_free(t, cs)
	Profile.data()["chuong_thang"] = [1, 2, 3]
	cs = ChapterSelect.new()
	_add(t, cs)
	toggle = cs.find_child("CongTac", true, false) as Control
	cs.set_index(2)
	t.check(toggle.visible, "thắng chương 3: công tắc chương 3")
	(cs.find_child("NutCongTac", true, false) as Button).pressed.emit()
	t.check(cs.choice_text().contains("do_kho=ac_mong"), "chọn Ác Mộng chương 3: %s" % cs.choice_text())
	_free(t, cs)
	_restore(old)
	return true


# --- Lượt Luyện trùm có hình: không Hồi sinh?, không ghi hồ sơ ----------------------------------------------------

func test_luot_luyen_trum_khong_hoi_sinh_khong_ghi_ho_so(t: Object) -> bool:
	var old := _with_profile({"so_luot": 4, "trum_da_gap": ["thuong_luong"], "vo_so": 5})
	var tree := t as SceneTree
	var rc := (load("res://scenes/run.tscn") as PackedScene).instantiate() as RunController
	rc.save_enabled = false
	rc.record_to_disk = false
	(rc.get_node("WorldView") as WorldView).sound_enabled = false
	tree.root.add_child(rc)
	if not rc.is_node_ready():
		for n: Node in [rc.get_node("WorldView"), rc.get_node("HUD"), rc.get_node("Overlay"), rc]:
			n.call("_ready")
	var ov := rc.get_node("Overlay") as RunOverlay
	var h := LuyenTrum.make_header(Profile.run_profile(), "thuong_luong", 11, "lao_dong")
	h["go_loi"]["chet_o_phong"] = int(h["go_loi"]["phong_dau"])
	h["go_loi"]["bat_tu"] = true
	rc.start_new(h)
	t.check(ov.is_practice(), "overlay nhận Luyện trùm")
	var steps := 0
	while not rc.world.is_over() and steps < 60 * 90:
		if rc.world.is_awaiting():
			t.check(rc.world.awaiting_kind != RunDecision.REVIVE, "không bao giờ chờ Hồi sinh? quá một khung")
			if rc.world.awaiting_kind == RunDecision.START_BONUS or rc.world.awaiting_kind == RunDecision.CARD:
				rc.submit_decision(rc.world.awaiting_kind, 0)
		rc.advance(1.0 / 60.0)
		ov._process(1.0 / 60.0)
		steps += 1
	t.check(rc.world.is_over(), "lượt hết (chết hoặc hạ trùm)")
	t.eq(int(Profile.data()["so_luot"]), 4, "không tính lượt")
	t.eq(int(Profile.data()["vo_so"]), 5, "không thưởng vỏ sò")
	t.eq(ov.rewards(), {}, "không phần thưởng")
	t.check(_button(ov, UiKit.tr_or("ui.ket_qua.ve_thu_tich", "Về Thư Tịch")) != null or ov.screen_name() != "ket_qua",
		"Kết quả: Về Thư Tịch")
	tree.root.remove_child(rc)
	rc.free()
	_restore(old)
	return true
