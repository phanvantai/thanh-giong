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
func test_du_lieu_41_trang_5_nhom(t: Object) -> bool:
	t.eq(ThuTich.pages().size(), 53, "53 trang (bản 1.1: +11 trang chương 4, docs/10 §4 #11; bản 1.2: +12 trang chương 5, docs/11 §2 #13)")
	t.eq(ThuTich.total(), 53, "total() theo dữ liệu")
	var want := {"quai": 25, "trum_phu": 5, "trum": 5, "vu_khi": 4, "van_hoa": 14}
	t.eq(ThuTich.groups().size(), 5, "5 nhóm")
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
	t.eq(ThuTich.sync(p), PackedStringArray(["vu_khi_lao_dong"]), "hồ sơ trống: chỉ Lao Đồng")
	t.eq(ThuTich.sync(p), PackedStringArray(), "lần 2: không mở lại")
	t.eq(ThuTich.summary(p), "1/53,moi:1", "1/53, 1 mới")
	(p["vu_khi"] as Dictionary)["no_dong"] = 1
	(p["mat_trong"] as Dictionary)["mt_mau"] = 1
	(p["tranh_da_xem"] as Array).append("t1_len_bo")
	var got := ThuTich.sync(p)
	t.check(got.has("vu_khi_no_dong"), "mở Nỏ → trang Nỏ Đồng")
	t.check(got.has("van_hoa_trong_dong"), "khắc ô → Trống đồng")
	t.check(got.has("van_hoa_lac_long_quan"), "xem tranh t1 → Lạc Long Quân")
	t.check(not got.has("van_hoa_chim_lac"), "vòng 2 chưa mở → chưa Chim Lạc")
	var full := _profile()
	for id in MatTrong.ring_ids(1):
		(full["mat_trong"] as Dictionary)[id] = MatTrong.max_level(id)
	t.check(MatTrong.ring_open(full, 2), "đủ vòng 1 → vòng 2 mở")
	t.check(ThuTich.sync(full).has("van_hoa_chim_lac"), "mở vòng 2 Mặt Trống → Chim Lạc")
	return true


## Mở theo sự kiện lõi: gặp quái lần đầu, hạ trùm phụ / trùm (không phải gặp), nhặt vỏ sò, lấy Chim Lạc Lửa.
func test_mo_theo_su_kien(t: Object) -> bool:
	var p := _profile()
	var ev: Array = [
		{"type": Events.ENEMY_SPAWN_STARTED, "kind": "tom_binh"},
		{"type": Events.ENEMY_SPAWN_STARTED, "kind": "tom_binh"},
		{"type": Events.ENEMY_SPAWN_STARTED, "kind": "oc_con"},          # quái phụ không có trang
		{"type": Events.BOSS_APPEARED, "kind": "thuong_luong", "sub_boss": true},
		{"type": Events.PICKUP_COLLECTED, "kind": "vo_so", "amount": 3},
	]
	t.eq(ThuTich.record_events(p, ev), PackedStringArray(["quai_tom_binh", "van_hoa_oc_tien"]), "Tôm Binh + Ốc tiền; gặp trùm chưa mở")
	t.eq(ThuTich.record_events(p, [{"type": Events.BOSS_DEFEATED, "kind": "thuong_luong", "sub_boss": true}]),
		PackedStringArray(["trum_phu_thuong_luong"]), "hạ Thuồng Luồng → trang trùm phụ")
	t.eq(ThuTich.record_events(p, [{"type": Events.BOSS_DEFEATED, "kind": "ngu_tinh", "sub_boss": false}]),
		PackedStringArray(["trum_ngu_tinh"]), "hạ Ngư Tinh → trang trùm")
	t.eq(ThuTich.record_events(p, [{"type": Events.SKILL_TAKEN, "id": "hoa_chim_lac", "stacks": 1}]),
		PackedStringArray(["van_hoa_chim_lac"]), "lấy Chim Lạc Lửa → trang Chim Lạc")
	t.eq(ThuTich.record_events(p, ev), PackedStringArray(), "lặp lại: không mở thêm")
	t.eq(ThuTich.summary(p), "5/53,moi:5", "5 trang, 5 mới")
	t.check(ThuTich.mark_seen(p, "quai_tom_binh"), "xem trang → bỏ mới")
	t.check(not ThuTich.mark_seen(p, "quai_tom_binh"), "xem lần 2: không đổi")
	t.check(ThuTich.is_unlocked(p, "quai_tom_binh") and not ThuTich.is_new(p, "quai_tom_binh"), "vẫn mở, hết mới")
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
		t.check(id.begins_with("quai_") or id == "van_hoa_oc_tien", "%s: trang quái / ốc tiền" % id)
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
	var old := _with_profile({"so_luot": 1, "thu_tich": ["quai_tom_binh"], "thu_tich_moi": ["quai_tom_binh"]})
	var c := Codex.new()
	_add(t, c)
	t.check(c.find_child("TrangMoDau", true, false) != null, "có trang mở đầu")
	t.eq(c.find_children("O_*", "Button", true, false).size(), 53, "53 ô")
	t.eq(ThuTich.summary(Profile.data()), "2/53,moi:2", "mở màn: sync thêm Lao Đồng")
	var tb := _button(c, "Tôm Binh")
	t.check(tb != null, "ô Tôm Binh có tên")
	t.check(_button(c, "Cáo Lửa") == null, "trang chưa mở không lộ tên")
	tb.pressed.emit()
	t.check(c.is_page_open(), "mở trang")
	t.eq(c.selected_text(), "quai_tom_binh:mo,nhan=sang_tao", "trang Tôm Binh")
	t.check(c.find_child("NhanNguon", true, false) != null, "có nhãn nguồn")
	t.check(not ThuTich.is_new(Profile.data(), "quai_tom_binh"), "đã xem: bỏ mới")
	t.check(FileAccess.file_exists(Profile.path()), "lưu hồ sơ")
	var back := [0]
	c.back_requested.connect(func() -> void: back[0] += 1)
	c.go_back()
	t.check(not c.is_page_open() and back[0] == 0, "Back: đóng trang, chưa về Làng")
	_button(c, "quai_cao_lua").pressed.emit()
	t.eq(c.selected_text(), "quai_cao_lua:khoa,nhan=sang_tao", "trang chưa mở (chương 2 đã ký, M3)")
	var hint := c.find_child("GoiY", true, false) as Label
	t.check(hint != null and hint.text == "Gặp quái này lần đầu (chương 2)", "gợi ý cách mở")
	c.close_page()
	_button(c, "quai_nam_doc").pressed.emit()
	t.eq(c.selected_text(), "quai_nam_doc:khoa,nhan=sang_tao", "trang chưa mở (chương 3 đã ký, M4)")
	var grp := c.find_child("TenNhom", true, false) as Label
	t.check(grp != null and grp.text == "Quái thường", "tên nhóm")
	_button(c, "Đóng").pressed.emit()
	t.eq(c.selected_text(), "-", "Đóng → lưới")
	_button(c, "Về những truyền thuyết này").pressed.emit()
	t.eq(c.selected_text(), "mo_dau:mo,nhan=-", "trang mở đầu không nhãn")
	c.close_page()
	c.go_back()
	t.eq(back[0], 1, "Back ở lưới → Làng")
	for id: String in ["quai_tom_binh", "trum_ngu_tinh", "trum_phu_thuong_luong", "vu_khi_lao_dong", "van_hoa_oc_tien"]:
		t.check(Codex.page_texture(ThuTich.page(id)) != null, "%s: có hình" % id)
	(t as SceneTree).root.remove_child(c)
	c.free()
	_restore(old)
	return true


## Làng: có trang mới → chấm đỏ ở biển Thư Tịch; xem hết → không chấm.
func test_lang_cham_do_thu_tich(t: Object) -> bool:
	var old := _with_profile({"so_luot": 1})
	var v := Village.new()
	_add(t, v)
	t.check(v.find_child("ChamDo_thu_tich", true, false) != null, "Lao Đồng mới mở → chấm đỏ")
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
func test_trang_chuong_2_mo_theo_su_kien_loi(t: Object) -> bool:
	var chuong: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chuong.json"))
	var quai: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/quai.json"))
	for q: Dictionary in quai["quai"]:
		if int(q.get("chuong", 0)) > 2 or str(q["id"]) == "oc_con":
			continue
		var got := ThuTich.event_ids({"type": Events.ENEMY_SPAWN_STARTED, "uid": 1, "kind": str(q["id"]), "elite": false, "boss": false})
		t.eq(",".join(got), "quai_%s" % q["id"], "gặp %s mở trang quái" % q["id"])
	for c: Dictionary in chuong["chuong"]:
		if int(c["id"]) > 2:
			continue
		var sub := ThuTich.event_ids({"type": Events.BOSS_DEFEATED, "uid": 1, "kind": str(c["trum_phu"]), "sub_boss": true})
		t.eq(",".join(sub), "trum_phu_%s" % c["trum_phu"], "hạ trùm phụ chương %d" % int(c["id"]))
		var boss := ThuTich.event_ids({"type": Events.BOSS_DEFEATED, "uid": 1, "kind": str(c["trum"]), "sub_boss": false})
		t.eq(",".join(boss), "trum_%s" % c["trum"], "hạ trùm chương %d" % int(c["id"]))
	# Lượt thật: chương 2 vào thẳng phòng 20 (như --phong=20 trum_ho_tinh.txt), bất tử, bot demo đánh tới khi hạ Hồ Tinh.
	var st := RunState.new()
	st.seed_value = 5
	st.chapter = 2
	st.debug = {"bat_tu": true, "phong_dau": 20, "ky_nang": "tr_toc_danh,tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_chi_mang," +
		"tr_tram_yeu,kim_da_tia,kim_da_tia,kim_xuyen_giap,kim_lien_xa,hoa_lua_thieu"}
	var w := World.new()
	w.start(st.to_header())
	var p := _profile()
	var opened := ThuTich.record_events(p, w.take_events())
	var pilot := DemoPilot.new()
	for i in 60 * 400:
		if w.is_over() or opened.has("trum_ho_tinh"):
			break
		if w.is_awaiting():
			var d := pilot.poll_decision(w)
			if d == null or not w.apply_decision(d):
				break
			opened.append_array(ThuTich.record_events(p, w.take_events()))
			continue
		opened.append_array(ThuTich.record_events(p, w.step(pilot.next_frame(w))))
	t.check(opened.has("trum_ho_tinh"), "lượt thật hạ Hồ Tinh mở trang trum_ho_tinh (%s, %d s)" % [",".join(opened), w.step_index / 60])
	return true
