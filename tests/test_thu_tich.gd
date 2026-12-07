extends RefCounted
## Test Thư Tịch (story 004; docs/04 §5.1, 05 §4.11, 03 §1.2). Quy ước tests/run_tests.gd.
## Luật mở trang ở ThuTich (thuần dữ liệu trên Dictionary hồ sơ); màn Codex dựng trong cây (headless), bấm ô như kịch bản.

const HO_SO_DIR := "user://test_thu_tich/"


func _profile(extra: Dictionary = {}) -> Dictionary:
	var d := Profile.defaults()
	d["so_luot"] = 1
	d.merge(extra, true)
	return d


# --- Dữ liệu -----------------------------------------------------------------------------------------------

## 04 §5.1: 30 trang, 5 nhóm 15/3/3/4/5, trang mở đầu không đánh số; chương 1–3 đã ký (có chữ, nhãn khác chua_doi_chieu;
## chương 3 ký ở M4, doi-chieu-lncq.md §9); mọi trang có gợi ý.
func test_du_lieu_13_trang_4_nhom(t: Object) -> bool:
	t.eq(ThuTich.pages().size(), 13, "13 trang (chương 5 của fork + Binh Khói Phòng 0, docs/11 §2 #13)")
	t.eq(ThuTich.total(), 13, "total() theo dữ liệu")
	var want := {"quai": 6, "trum_phu": 1, "trum": 1, "van_hoa": 5, "vu_khi": 0}
	t.eq(ThuTich.groups().size(), 5, "5 nhóm định nghĩa (nhóm vũ khí không còn trang nào)")
	for g: String in want:
		t.eq(ThuTich.group_pages(g).size(), want[g], "nhóm %s: %d trang" % [g, want[g]])
	t.eq(str(ThuTich.intro().get("id", "")), "mo_dau", "trang mở đầu")
	t.check(ThuTich.is_unlocked(_profile(), "mo_dau"), "trang mở đầu luôn mở")
	t.check(not ThuTich.text(ThuTich.intro().get("chu")).is_empty(), "trang mở đầu có chữ")
	for p: Variant in ThuTich.pages():
		var pd: Dictionary = p
		var id := str(pd["id"])
		t.check(str(pd.get("nhan", "")) in ThuTich.LABELS, "%s: nhãn hợp lệ" % id)
		t.check(not ThuTich.text(pd.get("goi_y")).is_empty(), "%s: có gợi ý cách mở" % id)
		if int(pd.get("chuong", 0)) in [1, 2, 3, 4, 5]:
			t.check(str(pd["nhan"]) != "chua_doi_chieu", "%s: chương %d đã ký" % [id, int(pd["chuong"])])
			t.check(not ThuTich.text(pd.get("chu"), "vi").is_empty(), "%s: chương %d có chữ vi" % [id, int(pd["chuong"])])
	return true


## 03 §1.2: nhãn hiển thị theo từng trang; chua_doi_chieu chỉ hiện "Bản nháp" ở bản dev.
func test_nhan_nguon(t: Object) -> bool:
	var loc := TranslationServer.get_locale()
	TranslationServer.set_locale("vi")
	t.eq(ThuTich.label_text("tuong_truyen"), "Tương truyền", "tuong_truyen")
	t.eq(ThuTich.label_text("khao_co"), "Theo khảo cổ", "khao_co")
	t.eq(ThuTich.label_text("sang_tao"), "Sáng tạo của game", "sang_tao")
	t.eq(ThuTich.label_text("chua_doi_chieu", true), "Bản nháp", "dev: Bản nháp")
	t.eq(ThuTich.label_text("chua_doi_chieu", false), "", "release: không hiện")
	t.eq(ThuTich.label_text(null), "", "trang mở đầu: không nhãn")
	TranslationServer.set_locale(loc)
	return true


# --- Luật mở ------------------------------------------------------------------------------------------------

## Mở theo hồ sơ: Lao Đồng có sẵn → trang vu_khi_lao_dong; mở Nỏ → trang Nỏ; khắc ô → Trống đồng; xem tranh t1 → Lạc Long Quân;
## mở vòng 2 Mặt Trống → Chim Lạc. Mỗi trang mở một lần, vào cả `thu_tich_moi`.
func test_mo_theo_ho_so(t: Object) -> bool:
	var p := _profile()
	t.eq(ThuTich.sync(p), PackedStringArray(), "hồ sơ trống: chưa mở trang nào (fork không có trang vũ khí)")
	t.eq(ThuTich.summary(p), "0/13,moi:0", "0/13, 0 mới")
	(p["tranh_da_xem"] as Array).append("t14_cau_be")
	var got := ThuTich.sync(p)
	t.check(got.has("van_hoa_thanh_giong"), "xem tranh t14 → Thánh Gióng")
	t.check(got.has("van_hoa_ngua_sat"), "xem tranh t14 → Ngựa sắt")
	t.check(not got.has("van_hoa_tre_nga"), "chưa xem t15 → chưa Tre ngà")
	(p["tranh_da_xem"] as Array).append("t13_ong_lao")
	t.check(ThuTich.sync(p).has("van_hoa_giac_an"), "xem tranh t13 → Giặc Ân")
	t.eq(ThuTich.sync(p), PackedStringArray(), "sync lại: không mở lại")
	return true


## Mở theo sự kiện lõi: gặp quái lần đầu, hạ trùm phụ / trùm (không phải gặp), nhặt vỏ sò, lấy Chim Lạc Lửa.
func test_mo_theo_su_kien(t: Object) -> bool:
	var p := _profile()
	var ev: Array = [
		{"type": Events.ENEMY_SPAWN_STARTED, "kind": "loc_lua"},
		{"type": Events.ENEMY_SPAWN_STARTED, "kind": "loc_lua"},
		{"type": Events.ENEMY_SPAWN_STARTED, "kind": "rom_chay"},          # quái phụ không có trang
		{"type": Events.BOSS_APPEARED, "kind": "chau_chau_chua", "sub_boss": true},
		{"type": Events.PICKUP_COLLECTED, "kind": "vo_so", "amount": 3},
	]
	t.eq(ThuTich.record_events(p, ev), PackedStringArray(["quai_loc_lua"]), "gặp Lốc Lửa mở trang quái; gặp trùm chưa mở")
	t.eq(ThuTich.record_events(p, [{"type": Events.BOSS_DEFEATED, "kind": "chau_chau_chua", "sub_boss": true}]),
		PackedStringArray(["trum_phu_chau_chau_chua"]), "hạ Châu Chấu Chúa → trang trùm phụ")
	t.eq(ThuTich.record_events(p, [{"type": Events.BOSS_DEFEATED, "kind": "yeu_khoi_binh", "sub_boss": false}]),
		PackedStringArray(["trum_yeu_khoi_binh"]), "hạ Yêu Khói Binh → trang trùm")
	t.eq(ThuTich.record_events(p, [{"type": Events.SKILL_TAKEN, "id": "hoa_chim_lac", "stacks": 1}]),
		PackedStringArray(), "kỹ năng không mở trang nào trong fork")
	t.eq(ThuTich.record_events(p, ev), PackedStringArray(), "lặp lại: không mở thêm")
	t.eq(ThuTich.summary(p), "3/13,moi:3", "3 trang, 3 mới")
	t.check(ThuTich.mark_seen(p, "quai_loc_lua"), "xem trang → bỏ mới")
	t.check(not ThuTich.mark_seen(p, "quai_loc_lua"), "xem lần 2: không đổi")
	t.check(ThuTich.is_unlocked(p, "quai_loc_lua") and not ThuTich.is_new(p, "quai_loc_lua"), "vẫn mở, hết mới")
	t.check(not ThuTich.unlock(p, "khong_co"), "id lạ không mở")
	return true


## Lượt thật (World headless, seed cố định): sự kiện phòng 1 mở trang quái chương 1 đã gặp.
func test_luot_that_mo_trang_quai(t: Object) -> bool:
	var st := RunState.new()
	st.seed_value = 5
	st.debug = {"bat_tu": true}
	var w := World.new()
	w.start(st.to_header())
	var p := _profile()
	var opened := ThuTich.record_events(p, w.take_events())
	for i in 240:
		opened.append_array(ThuTich.record_events(p, w.step(InputFrame.new())))
	t.check(not opened.is_empty(), "phòng 1 mở ít nhất một trang quái (%s)" % ",".join(opened))
	for id in opened:
		t.check(id.begins_with("quai_"), "%s: trang quái" % id)
	return true


# --- Màn Thư Tịch ------------------------------------------------------------------------------------------

var _loc: String = ""


func _add(t: Object, n: Control) -> void:
	(t as SceneTree).root.add_child(n)
	if not n.is_node_ready():
		n.call("_ready")


func _with_profile(d: Dictionary) -> String:
	_loc = TranslationServer.get_locale()
	TranslationServer.set_locale("vi")
	var old := SaveIO.base_dir
	SaveIO.base_dir = HO_SO_DIR
	Profile.reset()
	Profile.data().merge(d, true)
	return old


func _restore(old: String) -> void:
	Profile.reset()
	Profile.unload()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(HO_SO_DIR.trim_suffix("/")))
	SaveIO.base_dir = old
	UiKit.clear_cache()
	TranslationServer.set_locale(_loc)


func _button(root: Node, text: String) -> Button:
	for n in root.find_children("*", "Button", true, false):
		var b := n as Button
		if b != null and b.visible and not b.disabled and (b.text == text or b.tooltip_text == text):
			return b
	return null


## Lưới: trang mở đầu, 30 ô; trang đã mở có tên (tooltip) + khung o_moi; chạm → trang có tên, nhãn, chữ; bỏ chấm mới, lưu hồ sơ.
## Trang chưa mở: "?", tên nhóm, gợi ý; Back đóng trang trước rồi mới về Làng.
func test_man_thu_tich(t: Object) -> bool:
	var old := _with_profile({"so_luot": 1, "thu_tich": ["quai_loc_lua"], "thu_tich_moi": ["quai_loc_lua"]})
	var c := Codex.new()
	_add(t, c)
	t.check(c.find_child("TrangMoDau", true, false) != null, "có trang mở đầu")
	t.eq(c.find_children("O_*", "Button", true, false).size(), 13, "13 ô")
	t.eq(ThuTich.summary(Profile.data()), "1/13,moi:1", "mở màn: 1 trang đã mở")
	var tb := _button(c, "Lốc Lửa")
	t.check(tb != null, "ô Lốc Lửa có tên")
	t.check(_button(c, "Quạ Khói") == null, "trang chưa mở không lộ tên")
	tb.pressed.emit()
	t.check(c.is_page_open(), "mở trang")
	t.eq(c.selected_text(), "quai_loc_lua:mo,nhan=sang_tao", "trang Lốc Lửa")
	t.check(c.find_child("NhanNguon", true, false) != null, "có nhãn nguồn")
	t.check(not ThuTich.is_new(Profile.data(), "quai_loc_lua"), "đã xem: bỏ mới")
	t.check(FileAccess.file_exists(Profile.path()), "lưu hồ sơ")
	var back := [0]
	c.back_requested.connect(func() -> void: back[0] += 1)
	c.go_back()
	t.check(not c.is_page_open() and back[0] == 0, "Back: đóng trang, chưa về Làng")
	_button(c, "quai_qua_khoi").pressed.emit()
	t.eq(c.selected_text(), "quai_qua_khoi:khoa,nhan=sang_tao", "trang chưa mở")
	var hint := c.find_child("GoiY", true, false) as Label
	t.check(hint != null and hint.text == "Gặp quái này lần đầu (chương 5)", "gợi ý cách mở")
	c.close_page()
	_button(c, "quai_moi_dat").pressed.emit()
	t.eq(c.selected_text(), "quai_moi_dat:khoa,nhan=sang_tao", "trang chưa mở (Mối Đất)")
	var grp := c.find_child("TenNhom", true, false) as Label
	t.check(grp != null and grp.text == "Quái thường", "tên nhóm")
	_button(c, "Đóng").pressed.emit()
	t.eq(c.selected_text(), "-", "Đóng → lưới")
	_button(c, "Về những truyền thuyết này").pressed.emit()
	t.eq(c.selected_text(), "mo_dau:mo,nhan=-", "trang mở đầu không nhãn")
	c.close_page()
	c.go_back()
	t.eq(back[0], 1, "Back ở lưới → Làng")
	for id: String in ["quai_loc_lua", "trum_yeu_khoi_binh", "trum_phu_chau_chau_chua", "van_hoa_thanh_giong", "van_hoa_tre_nga"]:
		t.check(Codex.page_texture(ThuTich.page(id)) != null, "%s: có hình" % id)
	(t as SceneTree).root.remove_child(c)
	c.free()
	_restore(old)
	return true


## Làng: có trang mới → chấm đỏ ở biển Thư Tịch; xem hết → không chấm.
func test_lang_cham_do_thu_tich(t: Object) -> bool:
	var old := _with_profile({"so_luot": 1, "thu_tich": ["quai_loc_lua"], "thu_tich_moi": ["quai_loc_lua"]})
	var v := Village.new()
	_add(t, v)
	t.check(v.find_child("ChamDo_thu_tich", true, false) != null, "có trang mới → chấm đỏ")
	(t as SceneTree).root.remove_child(v)
	v.free()
	Profile.data()["thu_tich_moi"] = []
	v = Village.new()
	_add(t, v)
	t.check(v.find_child("ChamDo_thu_tich", true, false) == null, "xem hết → không chấm")
	(t as SceneTree).root.remove_child(v)
	v.free()
	_restore(old)
	return true


## Chơi thử story 005 (người A, lỗi 6): sau lượt chương 2 Hồ Ly / Yêu Binh / Hồ Tinh vẫn "?". Lượt đó là bot (`--tu-dong`) → không lưu,
## không ghi Thư Tịch (có chủ ý, như so_luot — main.gd::run_saves). Ở đây kiểm luật mở trang cho mọi quái / trùm chương 1–2 khớp đúng sự
## kiện lõi phát ra, và một lượt thật chương 2 phòng 20 (World headless) hạ Hồ Tinh → mở trang trum_ho_tinh.
func test_trang_chuong_5_mo_theo_su_kien(t: Object) -> bool:
	var chuong: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chuong.json"))
	var quai: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/quai.json"))
	for q: Dictionary in quai["quai"]:
		if str(q["id"]) == "rom_chay":
			continue   # quái phụ (minion) không có trang — như oc_con ở bản gốc
		var got := ThuTich.event_ids({"type": Events.ENEMY_SPAWN_STARTED, "uid": 1, "kind": str(q["id"]), "elite": false, "boss": false})
		t.eq(",".join(got), "quai_%s" % q["id"], "gặp %s mở trang quái" % q["id"])
	for c: Dictionary in chuong["chuong"]:
		var sub := ThuTich.event_ids({"type": Events.BOSS_DEFEATED, "uid": 1, "kind": str(c["trum_phu"]), "sub_boss": true})
		t.eq(",".join(sub), "trum_phu_%s" % c["trum_phu"], "hạ trùm phụ chương %d" % int(c["id"]))
		var boss := ThuTich.event_ids({"type": Events.BOSS_DEFEATED, "uid": 1, "kind": str(c["trum"]), "sub_boss": false})
		t.eq(",".join(boss), "trum_%s" % c["trum"], "hạ trùm chương %d" % int(c["id"]))
	# Lượt thật: chương 5 vào thẳng phòng 20, bất tử, bot demo đánh tới khi hạ Yêu Khói Binh.
	var st := RunState.new()
	st.seed_value = 5
	st.chapter = 5
	st.debug = {"bat_tu": true, "phong_dau": 20, "ky_nang": "tr_toc_danh,tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_chi_mang," +
		"tr_tram_yeu,kim_da_tia,kim_da_tia,kim_xuyen_giap,kim_lien_xa,hoa_lua_thieu"}
	var w := World.new()
	w.start(st.to_header())
	var p := _profile()
	var opened := ThuTich.record_events(p, w.take_events())
	var pilot := DemoPilot.new()
	for i in 60 * 600:   # Yêu Khói Binh 7.000 máu + pha khói nửa đòn: pilot cần ~430 s (đo thật: 400 s còn 112 máu)
		if w.is_over() or opened.has("trum_yeu_khoi_binh"):
			break
		if w.is_awaiting():
			var d := pilot.poll_decision(w)
			if d == null or not w.apply_decision(d):
				break
			opened.append_array(ThuTich.record_events(p, w.take_events()))
			continue
		opened.append_array(ThuTich.record_events(p, w.step(pilot.next_frame(w))))
	t.check(opened.has("trum_yeu_khoi_binh"), "lượt thật hạ Yêu Khói Binh mở trang trum_yeu_khoi_binh (%s, %d s)" % [",".join(opened), w.step_index / 60])
	return true
