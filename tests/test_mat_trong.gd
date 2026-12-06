extends RefCounted
## Test Mặt Trống Đồng + Lò Đúc (story 004 phần 2; docs/04 §3, §4; 05 §4.9, §4.10; 02 §6). Quy ước tests/run_tests.gd.
## Luật khắc / nâng ở MatTrong, LoDuc (thuần dữ liệu trên Dictionary hồ sơ); hiệu ứng vào lượt sau qua Profile.run_profile() → tiêu đề →
## World (MetaEffects / weapon_level). Màn dựng trong cây (headless) và bấm nút như kịch bản.

const HO_SO_DIR := "user://test_mat_trong/"


func _profile(extra: Dictionary = {}) -> Dictionary:
	var d := Profile.defaults()
	d["so_luot"] = 1
	d.merge(extra, true)
	return d


## World đầu lượt dựng từ hồ sơ như main.gd::_make_header (seed cố định, vũ khí `weapon`).
func _world_from(profile: Dictionary, weapon: String = "lao_dong") -> World:
	var st := RunState.new()
	st.seed_value = 7
	st.weapon_id = weapon
	st.profile = {"mat_trong": (profile["mat_trong"] as Dictionary).duplicate(true),
		"vu_khi": (profile["vu_khi"] as Dictionary).duplicate(true), "ky_nang_mo": []}
	var w := World.new()
	w.start(st.to_header())
	return w


# --- Dữ liệu -----------------------------------------------------------------------------------------------

## 04 §3: 4 vòng 8/8/8/4 ô × 3/2/1/1 cấp, giá từng cấp, tổng 69.200 vỏ sò; điều kiện mở vòng 12 / 10 / 6.
func test_du_lieu_28_o_dung_bang_04(t: Object) -> bool:
	t.eq(MatTrong.ids().size(), 28, "28 ô")
	var counts := {1: 8, 2: 8, 3: 8, 4: 4}
	var caps := {1: 3, 2: 2, 3: 1, 4: 1}
	var total := 0
	for ring: int in counts:
		t.eq(MatTrong.ring_ids(ring).size(), counts[ring], "vòng %d: %d ô" % [ring, counts[ring]])
		for id in MatTrong.ring_ids(ring):
			t.eq(MatTrong.max_level(id), caps[ring], "%s: %d cấp" % [id, caps[ring]])
			var p := _profile()
			for i in MatTrong.max_level(id):
				total += MatTrong.next_cost(p, id)
				(p["mat_trong"] as Dictionary)[id] = i + 1
	t.eq(total, 90800, "tổng 90.800 vỏ sò (29/10 story 006 AC5: vòng 2–4 đắt hơn; trước 69.200)")
	t.eq(MatTrong.next_cost(_profile(), "mt_mau"), 150, "Thân Rồng cấp 1: 150")
	t.eq(MatTrong.next_cost(_profile({"mat_trong": {"mt_mau": 2}}), "mt_mau"), 500, "cấp 3: 500")
	t.eq(MatTrong.next_cost(_profile({"mat_trong": {"mt_mau": 3}}), "mt_mau"), -1, "đủ cấp: -1")
	t.eq(MatTrong.ring_rule(2).get("tong_cap"), 12, "vòng 2 cần 12 cấp vòng 1")
	t.eq(MatTrong.ring_rule(3).get("tong_cap"), 10, "vòng 3 cần 10 cấp vòng 2")
	t.eq(MatTrong.ring_rule(4).get("tong_cap"), 6, "vòng 4 cần 6 cấp vòng 3")
	# Ô có trong khung_hinh.json (màn vẽ được mọi ô).
	var cells: Dictionary = UiKit.meta_of("res://assets/ui/man/mat_trong.png").get("o", {})
	for id in MatTrong.ids():
		t.check(cells.has(id), "khung_hinh có ô %s" % id)
	return true


# --- Khắc --------------------------------------------------------------------------------------------------

## Khắc: trừ đúng giá, tăng cấp; lần sau giá cấp kế.
func test_khac_tru_vo_so_va_tang_cap(t: Object) -> bool:
	var p := _profile({"vo_so": 1000})
	t.eq(MatTrong.state(p, "mt_mau"), MatTrong.OK, "đủ sò: khắc được")
	t.check(MatTrong.carve(p, "mt_mau"), "khắc cấp 1")
	t.eq(int(p["vo_so"]), 850, "trừ 150")
	t.eq(MatTrong.level(p, "mt_mau"), 1, "cấp 1")
	t.check(MatTrong.carve(p, "mt_mau"), "khắc cấp 2")
	t.eq(int(p["vo_so"]), 550, "trừ 300")
	t.check(MatTrong.carve(p, "mt_mau"), "khắc cấp 3")
	t.eq(int(p["vo_so"]), 50, "trừ 500")
	t.eq(MatTrong.state(p, "mt_mau"), MatTrong.MAXED, "đủ 3 cấp")
	t.check(not MatTrong.carve(p, "mt_mau"), "không khắc quá tối đa")
	t.eq(int(p["vo_so"]), 50, "không trừ thêm")
	t.eq(MatTrong.summary(p), "mt_mau:3", "tóm tắt kiem mat_trong")
	return true


## Thiếu vỏ sò: không khắc, không trừ, hồ sơ không đổi.
func test_khong_du_vo_so_khong_khac_duoc(t: Object) -> bool:
	var p := _profile({"vo_so": 149})
	t.eq(MatTrong.state(p, "mt_mau"), MatTrong.NO_SHELLS, "149 < 150: thiếu sò")
	t.check(not MatTrong.carve(p, "mt_mau"), "khắc bị từ chối")
	t.eq(int(p["vo_so"]), 149, "vỏ sò giữ nguyên")
	t.eq(MatTrong.level(p, "mt_mau"), 0, "ô chưa khắc")
	t.eq(MatTrong.summary(p), "-", "chưa ô nào")
	return true


## Vòng trong khóa tới khi vòng trước đủ tổng cấp (04 §3): vòng 2 cần 12 cấp vòng 1.
func test_vong_trong_mo_theo_tong_cap_vong_truoc(t: Object) -> bool:
	var drum := {}
	for id in MatTrong.ring_ids(1):
		drum[id] = 1
	drum["mt_mau"] = 3
	drum["mt_cong"] = 2                            # 8 + 2 + 1 = 11 cấp
	var p := _profile({"vo_so": 100000, "mat_trong": drum})
	t.eq(MatTrong.ring_total(p, 1), 11, "vòng 1: 11 cấp")
	t.check(not MatTrong.ring_open(p, 2), "11 < 12: vòng 2 khóa")
	t.eq(MatTrong.state(p, "mt_doi_the"), MatTrong.LOCKED, "ô vòng 2: khoa")
	t.check(not MatTrong.carve(p, "mt_doi_the"), "không khắc được ô vòng khóa")
	t.eq(int(p["vo_so"]), 100000, "không trừ")
	t.check(MatTrong.carve(p, "mt_cong"), "khắc thêm 1 cấp vòng 1 (= 12)")
	t.check(MatTrong.ring_open(p, 2), "vòng 2 mở")
	t.check(MatTrong.carve(p, "mt_doi_the"), "khắc Gieo Quẻ")
	var gieo_que := int((RulesData.get_default().drum["mt_doi_the"]["gia"] as Array)[0])   # 29/10 AC5: 800 → 1.100 (đọc data, không chép số)
	t.eq(int(p["vo_so"]), 100000 - 500 - gieo_que, "trừ 500 + %d" % gieo_que)
	t.check(not MatTrong.ring_open(p, 3), "vòng 3 còn khóa (vòng 2 mới 1 cấp)")
	t.check(not MatTrong.ring_open(p, 4), "vòng 4 khóa")
	return true


## Khắc xong → lượt sau có hiệu ứng: Thân Rồng +10 máu tối đa, Mũi Đồng +4% công (qua Profile.run_profile() như main.gd).
func test_o_da_khac_ap_vao_luot_sau(t: Object) -> bool:
	var old := SaveIO.base_dir
	SaveIO.base_dir = HO_SO_DIR
	Profile.reset()
	Profile.data()["vo_so"] = 1000
	var before := _world_from(Profile.data())
	t.check(MatTrong.carve(Profile.data(), "mt_mau"), "khắc Thân Rồng")
	t.check(MatTrong.carve(Profile.data(), "mt_cong"), "khắc Mũi Đồng")
	Profile.save()
	Profile.unload()                               # đọc lại từ đĩa như mở app lần sau
	t.eq(int(Profile.data()["vo_so"]), 700, "hồ sơ lưu: 1000 − 150 − 150")
	var hs := Profile.run_profile()
	t.eq(MatTrong.summary({"mat_trong": hs["mat_trong"]}), "mt_mau:1,mt_cong:1", "tiêu đề lượt mang ô đã khắc")
	var after := _world_from(Profile.data())
	t.eq(after.player.hp_max, before.player.hp_max + 10, "máu tối đa +10")
	t.near(float(after.player.stats["atk_pct"]) - float(before.player.stats["atk_pct"]), 0.02, 0.0001, "công +2% (Mũi Đồng cấp 1, 28/10 lượt 2)")
	Profile.reset()
	Profile.unload()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(HO_SO_DIR))
	SaveIO.base_dir = old
	return true


# --- Lò Đúc -------------------------------------------------------------------------------------------------

## 04 §4: nâng Lao Đồng 600 / 1.200 / 2.200 / 3.500, tối đa cấp 5; thiếu sò không nâng.
func test_nang_lao_dong_tru_vo_so(t: Object) -> bool:
	var p := _profile({"vo_so": 599})
	t.eq(LoDuc.state(p, "lao_dong"), LoDuc.NO_SHELLS, "599: thiếu sò")
	t.check(not LoDuc.upgrade(p, "lao_dong"), "không nâng")
	t.eq(LoDuc.level(p, "lao_dong"), 1, "vẫn cấp 1")
	p["vo_so"] = 9900
	var paid := []
	while LoDuc.state(p, "lao_dong") == LoDuc.CAN_UPGRADE:
		var before := int(p["vo_so"])
		t.check(LoDuc.upgrade(p, "lao_dong"), "nâng")
		paid.append(before - int(p["vo_so"]))
	t.eq(paid, [600, 1600, 3000, 4700], "giá cấp 2..5 (29/10 AC5; trước 600 / 1.200 / 2.200 / 3.500)")
	t.eq(LoDuc.level(p, "lao_dong"), 5, "cấp 5")
	t.eq(int(p["vo_so"]), 0, "tiêu hết 9.900")
	t.eq(LoDuc.state(p, "lao_dong"), LoDuc.MAXED, "tối đa")
	t.eq(LoDuc.summary(p), "lao_dong:5", "tóm tắt")
	return true


## 02 §6: Nỏ Đồng mở khi thắng chương 1 (Thường), miễn phí, cấp 1; chưa thắng thì khóa; Rìu Xéo (story 005) khóa tới khi thắng chương 2;
## (fork Gióng: Nỏ ← thắng chương 5 Thường, Rìu ← thắng chương 5 Ác Mộng; Long Châu ← xong thành tựu tt31 — xem test_mo_long_chau_khi_xong_tt31).
func test_mo_no_dong_khi_thang_chuong_5(t: Object) -> bool:
	var p := _profile({"vo_so": 5000})
	t.eq(LoDuc.state(p, "no_dong"), LoDuc.LOCKED, "chưa thắng chương 5: khóa")
	t.check(not LoDuc.unlock(p, "no_dong"), "không mở được")
	t.check(not LoDuc.upgrade(p, "no_dong"), "không nâng vũ khí chưa mở")
	p["ac_mong_thang"] = [5]
	t.eq(LoDuc.state(p, "no_dong"), LoDuc.LOCKED, "thắng Ác Mộng không thay cho Thường (mo_khoa.do_kho)")
	p["chuong_thang"] = [5]
	t.eq(LoDuc.state(p, "no_dong"), LoDuc.CAN_UNLOCK, "thắng chương 5 Thường: mở được")
	t.check(Unlocks.forge_open(_profile({"chuong_thang": [5]})), "Nỏ mở được → Lò Đúc hiện ở Làng (05 §7.2)")
	t.check(LoDuc.unlock(p, "no_dong"), "mở Nỏ")
	t.eq(int(p["vo_so"]), 5000, "mở không tốn vỏ sò (không bán)")
	t.eq(LoDuc.level(p, "no_dong"), 1, "Nỏ cấp 1")
	t.eq(LoDuc.state(p, "no_dong"), LoDuc.CAN_UPGRADE, "Nỏ nâng được")
	t.eq(LoDuc.state(p, "riu_xeo"), LoDuc.CAN_UNLOCK, "Rìu: mở được (ac_mong_thang [5] đã set ở trên — remap fork)")
	t.eq(LoDuc.state(p, "long_chau"), LoDuc.LOCKED, "Long Châu: khóa (chưa có thành tựu tt31)")
	t.eq(LoDuc.summary(p), "lao_dong:1,no_dong:1", "tóm tắt")
	return true


## 02 §6 / 04 §4: Rìu Xéo mở khi thắng chương 2 ở Thường (Ác Mộng không thay), miễn phí, cấp 1, nâng theo gia_nang.
func test_mo_riu_xeo_khi_thang_chuong_5_ac_mong(t: Object) -> bool:
	var p := _profile({"vo_so": 5000, "chuong_thang": [5]})
	t.eq(LoDuc.state(p, "riu_xeo"), LoDuc.LOCKED, "thắng chương 5 Thường chưa đủ (Rìu cần Ác Mộng — remap fork)")
	p["chuong_thang"] = []
	p["ac_mong_thang"] = [5]
	t.eq(LoDuc.state(p, "riu_xeo"), LoDuc.CAN_UNLOCK, "thắng chương 5 Ác Mộng: mở được")
	t.check(LoDuc.unlock(p, "riu_xeo"), "mở Rìu")
	t.eq(int(p["vo_so"]), 5000, "mở không tốn vỏ sò")
	t.eq(LoDuc.level(p, "riu_xeo"), 1, "Rìu cấp 1")
	t.eq(LoDuc.next_cost(p, "riu_xeo"), 600, "giá lên cấp 2 = 600 (04 §4)")
	t.check(LoDuc.upgrade(p, "riu_xeo"), "nâng Rìu")
	t.eq(LoDuc.level(p, "riu_xeo"), 2, "Rìu cấp 2")
	var w := _world_from(p, "riu_xeo")
	t.eq(w.state.weapon_id, "riu_xeo", "lượt với Rìu")
	t.near(float(w.player.stats["w_dmg"]), 1.1, 0.0001, "Rìu ×1,1 sát thương")
	t.eq(int(w.player.stats["bullet_kind"]), 2, "đạn Rìu (dan.hinh 2)")
	return true


## Fork Gióng 06/12: Long Châu mở khi xong thành tựu tt31 "Tre đằng ngà" (nhổ Tre Ngà 3 lần trong một lượt) — thay thắng chương 3
## đã cắt (02 §6 gốc). Thắng chương 5 (Thường hay Ác Mộng) KHÔNG mở Long Châu.
func test_mo_long_chau_khi_xong_tt31(t: Object) -> bool:
	var p := _profile({"vo_so": 5000, "chuong_thang": [5], "ac_mong_thang": [5]})
	t.eq(LoDuc.state(p, "long_chau"), LoDuc.LOCKED, "thắng chương 5 không mở Long Châu")
	t.check(not LoDuc.unlock(p, "long_chau"), "không mở được khi chưa xong tt31")
	p["thanh_tuu"] = {"tt31": {"xong": false, "nhan": false}}
	t.eq(LoDuc.state(p, "long_chau"), LoDuc.LOCKED, "tt31 chưa xong: khóa")
	(p["thanh_tuu"] as Dictionary)["tt31"] = {"xong": true, "nhan": false}
	t.eq(LoDuc.state(p, "long_chau"), LoDuc.CAN_UNLOCK, "xong tt31: mở được")
	var hint := LoDuc.unlock_hint("long_chau")
	t.check(hint.contains("Tre đằng ngà") or hint.contains("Ivory Bamboo"), "gợi ý điều kiện nói tên thành tựu tt31 (%s)" % hint)
	t.check(not hint.contains("chương 3") and not hint.contains("chapter 3"), "gợi ý không nhắc chương 3 đã cắt")
	t.check(LoDuc.unlock(p, "long_chau"), "mở Long Châu")
	t.eq(int(p["vo_so"]), 5000, "mở không tốn vỏ sò")
	t.eq(LoDuc.level(p, "long_chau"), 1, "Long Châu cấp 1")
	t.eq(LoDuc.next_cost(p, "long_chau"), 600, "giá lên cấp 2 = 600 (04 §4)")
	var w := _world_from(p, "long_chau")
	t.eq(w.state.weapon_id, "long_chau", "lượt với Long Châu")
	t.near(float(w.player.stats["w_dmg"]), 0.8, 0.0001, "Long Châu ×0,8 sát thương")
	t.eq(int(w.player.stats["bullet_kind"]), 3, "đạn Long Châu (dan.hinh 3)")
	return true


## Cấp vũ khí vào lượt sau: Lao cấp 2 → stats.weapon_level 2, sát thương đòn > cấp 1.
func test_cap_vu_khi_ap_vao_luot_sau(t: Object) -> bool:
	var p := _profile({"vo_so": 600})
	var w1 := _world_from(p)
	t.check(LoDuc.upgrade(p, "lao_dong"), "nâng Lao")
	var w2 := _world_from(p)
	t.eq(w2.state.weapon_level(), 2, "tiêu đề: Lao cấp 2")
	t.eq(int(w2.player.stats["weapon_level"]), 2, "stats.weapon_level 2")
	t.near(w2.player.attack_value() / w1.player.attack_value(), 1.08 / 1.0, 0.02, "ATK tăng theo he_so_moi_cap (%.2f → %.2f)" % [
		w1.player.attack_value(), w2.player.attack_value()])
	p["chuong_thang"] = [5]
	LoDuc.unlock(p, "no_dong")
	var w3 := _world_from(p, "no_dong")
	t.eq(w3.state.weapon_id, "no_dong", "lượt với Nỏ")
	t.eq(int(w3.player.stats["bullet_kind"]), 1, "đạn Nỏ (dan.hinh 1)")
	return true


## Thắng chương ghi chuong_thang (mở Nỏ ở Lò Đúc); Ác Mộng ghi ac_mong_thang; không trùng.
func test_ghi_thang_chuong(t: Object) -> bool:
	var old := SaveIO.base_dir
	SaveIO.base_dir = HO_SO_DIR
	Profile.reset()
	Profile.record_chapter_win(5, "thuong")
	Profile.record_chapter_win(5, "thuong")
	Profile.record_chapter_win(5, "ac_mong")
	t.eq(Profile.data()["chuong_thang"], [5], "chuong_thang [5], không trùng")
	t.eq(Profile.data()["ac_mong_thang"], [5], "ac_mong_thang [5]")
	Profile.reset()
	Profile.unload()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(HO_SO_DIR))
	SaveIO.base_dir = old
	return true


# --- Màn trong cây cảnh -------------------------------------------------------------------------------------

func _with_profile(d: Dictionary) -> String:
	var old := SaveIO.base_dir
	SaveIO.base_dir = HO_SO_DIR
	Profile.reset()
	Profile.data().merge(d, true)
	return old


func _restore(old: String) -> void:
	Profile.reset()
	Profile.unload()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(HO_SO_DIR))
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


## Màn Mặt Trống: 28 ô bấm được theo tên; chọn ô → bảng; Khắc trừ sò + lưu; ô thiếu sò bấm Khắc không đổi gì; ô vòng khóa nút tắt.
func test_man_mat_trong_khac_o(t: Object) -> bool:
	var old := _with_profile({"so_luot": 1, "vo_so": 400})
	var d := DrumTree.new()
	_add(t, d)
	var n := 0
	for id in MatTrong.ids():
		n += 1 if _button(d, DrumTree.cell_name(id)) != null else 0
	t.eq(n, 28, "28 ô bấm được")
	t.eq(d.selected_text(), "-", "chưa chọn ô")
	t.check(_button(d, UiKit.tr_or("ui.mat_trong.khac", "Khắc")) == null, "chưa chọn: không nút Khắc")
	_button(d, DrumTree.cell_name("mt_mau")).pressed.emit()
	t.eq(d.selected_text(), "mt_mau:cap=0/3,gia=150,trang_thai=du_tien", "chọn Thân Rồng")
	_button(d, UiKit.tr_or("ui.mat_trong.khac", "Khắc")).pressed.emit()
	t.eq(int(Profile.data()["vo_so"]), 250, "Khắc: 400 − 150")
	t.eq(d.selected_text(), "mt_mau:cap=1/3,gia=300,trang_thai=thieu_so", "cấp 1, cấp kế 300 > 250")
	_button(d, UiKit.tr_or("ui.mat_trong.khac", "Khắc")).pressed.emit()
	t.eq(int(Profile.data()["vo_so"]), 250, "thiếu sò: không trừ")
	t.eq(MatTrong.level(Profile.data(), "mt_mau"), 1, "vẫn cấp 1")
	Profile.unload()
	t.eq(MatTrong.summary(Profile.data()), "mt_mau:1", "đã lưu đĩa")
	_button(d, DrumTree.cell_name("mt_long_mach")).pressed.emit()
	t.eq(d.selected_text(), "mt_long_mach:cap=0/1,gia=8000,trang_thai=khoa", "vòng 4 khóa")
	t.check(_button(d, UiKit.tr_or("ui.mat_trong.khac", "Khắc")) == null, "vòng khóa: nút Khắc tắt")
	t.check((d.find_child("VongKhoa_2", true, false) as CanvasItem).visible, "phủ vòng 2 khóa")
	t.check(not (d.find_child("VongKhoa_1", true, false) as CanvasItem).visible, "vòng 1 không phủ")
	var back := [0]
	d.back_requested.connect(func() -> void: back[0] += 1)
	_button(d, UiKit.tr_or("ui.chon_chuong.quay_lai", "Quay lại")).pressed.emit()
	t.eq(back[0], 1, "Quay lại")
	_free(t, d)
	_restore(old)
	return true


## Màn Lò Đúc: Nâng Lao Đồng (trừ 600, lưu); Nỏ (đã thắng chương 1) → Mở (miễn phí); Rìu sắp có (nút tắt).
func test_man_lo_duc_nang_va_mo(t: Object) -> bool:
	var old := _with_profile({"so_luot": 3, "vo_so": 700, "chuong_thang": [5]})
	var f := Forge.new()
	_add(t, f)
	t.eq(f.selected_text(), "lao_dong:cap=1/5,gia=600,trang_thai=nang_duoc", "Lao chọn sẵn")
	_button(f, UiKit.tr_or("ui.lo_duc.nang", "Nâng")).pressed.emit()
	t.eq(int(Profile.data()["vo_so"]), 100, "Nâng: 700 − 600")
	t.eq(f.selected_text(), "lao_dong:cap=2/5,gia=1600,trang_thai=thieu_so", "Lao cấp 2")
	# Duyệt RC 30/10 N12: thiếu sò → nút trông như tắt (mờ) + nói rõ cần / thiếu bao nhiêu, chữ vừa nút ở cả hai ngôn ngữ.
	var nb := f.find_child("NutNang", true, false) as Button
	t.check(nb.modulate.a < 0.8, "thiếu sò: nút mờ như tắt (a = %.2f)" % nb.modulate.a)
	t.eq(nb.text, UiKit.trf("ui.lo_duc.thieu_vo_so", "", [1600, 1500]), "thiếu sò: 'Cần 1600 vỏ sò · thiếu 1500'")
	var old_loc := TranslationServer.get_locale()
	for lang: String in ["vi", "en"]:
		TranslationServer.set_locale(lang)
		f.call("_refresh")
		var fw := UiKit.bold().get_string_size(nb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, nb.get_theme_font_size("font_size")).x
		t.check(fw <= nb.size.x - 12.0, "%s: chữ thiếu sò vừa nút (%.0f / %.0f px): %s" % [lang, fw, nb.size.x, nb.text])
	TranslationServer.set_locale(old_loc)
	f.call("_refresh")
	_button(f, UiKit.tr_or("ui.lo_duc.nang", "Nâng")).pressed.emit()
	t.eq(int(Profile.data()["vo_so"]), 100, "thiếu sò: không trừ")
	_button(f, ChapterSelect.weapon_name("no_dong")).pressed.emit()
	t.eq(f.selected_text(), "no_dong:cap=0/5,gia=-,trang_thai=mo_duoc", "Nỏ mở được")
	_button(f, UiKit.tr_or("ui.lo_duc.mo", "Mở")).pressed.emit()
	t.eq(LoDuc.summary(Profile.data()), "lao_dong:2,no_dong:1", "Nỏ đã mở")
	t.eq(int(Profile.data()["vo_so"]), 100, "mở miễn phí")
	_button(f, ChapterSelect.weapon_name("riu_xeo")).pressed.emit()
	t.check(_button(f, UiKit.tr_or("ui.lo_duc.nang", "Nâng")) == null and _button(f, UiKit.tr_or("ui.lo_duc.mo", "Mở")) == null,
		"Rìu: không Nâng / Mở")
	Profile.unload()
	t.eq(LoDuc.summary(Profile.data()), "lao_dong:2,no_dong:1", "đã lưu đĩa")
	_free(t, f)
	_restore(old)
	return true


## Làng: Mặt Trống / Lò Đúc phát screen_requested (không còn "sắp có").
func test_lang_mo_man_mat_trong_lo_duc(t: Object) -> bool:
	var old := _with_profile({"so_luot": 1, "vo_so": 600})
	var v := Village.new()
	_add(t, v)
	var got: Array = []
	v.screen_requested.connect(func(id: String) -> void: got.append(id))
	_button(v, Village.feature_name("mat_trong")).pressed.emit()
	_button(v, Village.feature_name("lo_duc")).pressed.emit()
	t.eq(got, ["mat_trong", "lo_duc"], "hai nhà mở màn riêng")
	t.eq(v.toast_text(), "", "không dải sắp có")
	_free(t, v)
	_restore(old)
	return true


## 29/10 (story 006 AC5, 04 §2.1 "lượt đầu tiên mang về tối thiểu 150 — đủ khắc ô đầu tiên").
func test_san_vo_so_luot_dau_doi(t: Object) -> bool:
	var rd := RulesData.get_default()
	t.eq(MatTrong.first_carve_cost(rd), 150, "ô rẻ nhất từ hồ sơ trống: 150 (04 §3 vòng 1 cấp 1)")
	t.eq(MatTrong.shells_home(63, 0, rd), 150, "lượt đầu đời 63 → 150")
	t.eq(MatTrong.shells_home(584, 0, rd), 584, "lượt đầu đời nhiều hơn sàn: giữ số nhặt")
	t.eq(MatTrong.shells_home(63, 1, rd), 63, "từ lượt 2: không sàn")
	t.eq(MatTrong.shells_home(-5, 3, rd), 0, "không âm")
	return true
