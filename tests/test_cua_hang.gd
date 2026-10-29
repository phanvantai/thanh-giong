extends RefCounted
## Test Cửa hàng + Monetization Stub (story 004; docs/04 §7, 05 §4.8, §4.12, 07 §11). Quy ước tests/run_tests.gd.
## CuaHang (cấp phần mua, khôi phục) thuần trên Dictionary hồ sơ; StubAdsProvider / StubStoreProvider dùng hồ sơ riêng
## (`profile_override`), quảng cáo `duration = 0` (trả thưởng ngay), mua `auto_answer`. Màn Shop dựng trong cây (headless).

const HO_SO_DIR := "user://test_cua_hang/"
const CORE := "res://tests/test_core.gd"

var _loc: String = ""


func _profile(extra: Dictionary = {}) -> Dictionary:
	var d := Profile.defaults()
	d["so_luot"] = 3
	d.merge(extra, true)
	return d


func _ads(p: Dictionary) -> StubAdsProvider:
	var a := StubAdsProvider.new()
	a.enabled = true
	a.duration = 0.0
	a.profile_override = p
	return a


func _store(p: Dictionary, answer: String) -> StubStoreProvider:
	var s := StubStoreProvider.new()
	s.enabled = true
	s.auto_answer = answer
	s.profile_override = p
	return s


# --- CuaHang -------------------------------------------------------------------------------------------------

## 04 §7.2: 3 sản phẩm; gói ngọc cộng 120 / 650 mỗi lần; Ấn Thủy Phủ: quyền + 300 ngọc + trang phục, mua lại không cấp lại.
func test_cap_phan_mua_dung_bang_04(t: Object) -> bool:
	t.eq(CuaHang.ids(), PackedStringArray(["llq_an_thuy_phu", "llq_ngoc_120", "llq_ngoc_650"]), "3 sản phẩm")
	var p := _profile()
	t.eq(CuaHang.grant(p, "llq_ngoc_120"), 120, "+120")
	t.eq(CuaHang.grant(p, "llq_ngoc_120"), 120, "tiêu hao: mua lại +120")
	t.eq(CuaHang.grant(p, "llq_ngoc_650"), 650, "+650")
	t.eq(int(p["ngoc_trai"]), 890, "890 ngọc")
	t.eq(CuaHang.summary(p), "-", "chưa có quyền")
	t.eq(CuaHang.grant(p, CuaHang.AN_THUY_PHU), 300, "Ấn Thủy Phủ +300")
	t.check(CuaHang.owns_an_thuy_phu(p), "có quyền Ấn Thủy Phủ")
	t.check((p["trang_phuc_co"] as Array).has("tp_long_vuong"), "trang phục Long Vương Giáp (04 §6 id tp_long_vuong)")
	t.eq(CuaHang.grant(p, CuaHang.AN_THUY_PHU), 0, "mua lại: không cấp lại")
	t.eq(int(p["ngoc_trai"]), 1190, "ngọc không nhân đôi")
	t.eq(CuaHang.grant(p, "llq_la"), -1, "id lạ")
	t.eq(CuaHang.summary(p), "llq_an_thuy_phu", "kiem quyen_mua")
	return true


## Khôi phục giao dịch (máy mới): cấp lại quyền không tiêu hao chưa có; gói ngọc (tiêu hao) không khôi phục.
func test_khoi_phuc_giao_dich(t: Object) -> bool:
	var p := _profile()
	t.eq(CuaHang.restore(p, ["llq_an_thuy_phu", "llq_ngoc_120"]), PackedStringArray(["llq_an_thuy_phu"]), "chỉ khôi phục Ấn Thủy Phủ")
	t.eq(int(p["ngoc_trai"]), 300, "khôi phục cấp 300 ngọc lần đầu trên máy")
	t.eq(CuaHang.restore(p, ["llq_an_thuy_phu"]), PackedStringArray(), "đã có: không khôi phục lại")
	t.eq(int(p["ngoc_trai"]), 300, "không cộng thêm")
	t.check(not CuaHang.visible_for("VN"), "storefront VN + iap_tat_o_vn → ẩn Cửa hàng")
	t.check(CuaHang.visible_for("US") and CuaHang.visible_for(""), "nơi khác / không biết → hiện")
	t.check(CuaHang.visible_for("VN", false), "tắt iap_tat_o_vn → hiện ở VN")
	return true


# --- Stub quảng cáo / mua ---------------------------------------------------------------------------------------

## StubAds: trả thưởng, đếm trần 8/ngày; hết trần → không khả dụng; Ấn Thủy Phủ → nhận ngay, không đếm; tắt (release) → không có.
func test_stub_quang_cao_tran_8_ngay(t: Object) -> bool:
	var p := _profile()
	var a := _ads(p)
	var got: Array = []
	a.rewarded.connect(func(pl: String, ok: bool) -> void: got.append([pl, ok]))
	t.check(a.is_available("hoi_sinh"), "khả dụng")
	for i in 8:
		a.show_rewarded("thuong_them")
	t.eq(got.size(), 8, "8 lần thưởng")
	t.check(got.all(func(x: Array) -> bool: return bool(x[1])), "đều ok")
	t.eq(a.watched_today(), 8, "đếm 8 hôm nay")
	t.eq(str((p["quang_cao_hom_nay"] as Dictionary)["ngay"]), StubAdsProvider.today(), "ghi ngày hôm nay")
	t.check(not a.is_available("hoi_sinh"), "hết trần → không khả dụng")
	a.show_rewarded("hoi_sinh")
	t.eq(got[got.size() - 1], ["hoi_sinh", false], "hết trần: thưởng false")
	p["quang_cao_hom_nay"] = {"ngay": "19990101", "so": 8}
	t.eq(a.watched_today(), 0, "ngày cũ → 0")
	p["quang_cao_hom_nay"] = {"ngay": StubAdsProvider.today(), "so": 8}
	CuaHang.grant(p, CuaHang.AN_THUY_PHU)
	t.check(a.is_available("hoi_sinh"), "Ấn Thủy Phủ: bỏ trần")
	a.show_rewarded("hoi_sinh")
	t.eq(got[got.size() - 1], ["hoi_sinh", true], "Ấn Thủy Phủ: nhận ngay")
	t.eq(a.watched_today(), 8, "không đếm thêm")
	a.enabled = false
	t.check(not a.is_available("hoi_sinh"), "bản release chưa plugin: không quảng cáo")
	a.free()
	return true


## StubStore: Đồng ý → purchase_finished(id, true); Hủy → false; tắt → false; restore trả bộ đệm quyen_mua; giá tham khảo.
func test_stub_mua_dong_y_huy(t: Object) -> bool:
	var p := _profile()
	var s := _store(p, "dong_y")
	var got: Array = []
	s.purchase_finished.connect(func(id: String, ok: bool) -> void: got.append([id, ok]))
	s.purchase("llq_ngoc_120")
	t.eq(got, [["llq_ngoc_120", true]], "Đồng ý → ok")
	t.eq(int(p["ngoc_trai"]), 0, "Stub không tự cấp (người gọi CuaHang.grant)")
	s.auto_answer = "huy"
	s.purchase("llq_ngoc_650")
	t.eq(got[1], ["llq_ngoc_650", false], "Hủy → false")
	s.purchase("llq_la")
	t.eq(got[2], ["llq_la", false], "id lạ → false")
	var prods: Array = []
	s.products_ready.connect(func(l: Array) -> void: prods.append_array(l))
	s.query_products(["llq_ngoc_120", "llq_la"])
	t.eq(prods.size(), 1, "chỉ sản phẩm có thật")
	t.eq(str((prods[0] as Dictionary)["price_text"]), CuaHang.price_text("llq_ngoc_120"), "giá tham khảo")
	t.eq(CuaHang.price_text("llq_ngoc_120", "vi"), "25.000đ", "giá VN")
	t.eq(CuaHang.price_text("llq_an_thuy_phu", "en"), "US$2.99", "giá US")
	var rest: Array = []
	s.restored.connect(func(ids: Array) -> void: rest.append_array(ids))
	CuaHang.grant(p, CuaHang.AN_THUY_PHU)
	s.restore()
	t.eq(rest, ["llq_an_thuy_phu"], "restore trả quyền đang có")
	t.check(s.owns(CuaHang.AN_THUY_PHU), "owns")
	t.eq(s.storefront_country(), "", "Stub: storefront không biết")
	s.enabled = false
	s.purchase("llq_ngoc_120")
	t.eq(got[got.size() - 1], ["llq_ngoc_120", false], "tắt → false")
	s.free()
	return true


## Hồi sinh bằng quảng cáo Stub qua RunController (07 §7: "ad" chỉ ghi khi quảng cáo trả ok): chết → xin quảng cáo → hồi sinh,
## bản ghi có revive ad, đếm 1 quảng cáo hôm nay.
func test_hoi_sinh_quang_cao_stub(t: Object) -> bool:
	var T: GDScript = load(CORE)
	var p := _profile()
	var a := _ads(p)
	var rc := RunController.new()
	rc.record_to_disk = false
	rc.save_enabled = false
	var h: Dictionary = T.call("header", 23, {})
	h["go_loi"] = {"phong_dau": 4}
	rc.start_new(h)
	rc.world.player.hp = 1
	rc.world.spawn_enemy_bullet(rc.world.player.pos, Vector2.ZERO, 3.0, 8.0)
	rc.advance(1.0 / 60.0)
	t.check(rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE, "chết → Hồi sinh?")
	rc.ads_provider = a
	t.check(rc.ad_available("hoi_sinh"), "Stub khả dụng")
	var fin: Array = []
	rc.ad_finished.connect(func(k: String, pl: String, ok: bool) -> void: fin.append([k, pl, ok]))
	t.check(rc.request_revive_ad(), "xin quảng cáo")
	t.eq(fin, [[RunDecision.REVIVE, "hoi_sinh", true]], "ad_finished ok")
	t.check(not rc.world.is_awaiting(), "đã hồi sinh")
	t.eq(rc.world.player.hp, rc.world.player.hp_max / 2, "hồi 50%")
	t.eq(str((rc.recorder.decisions[rc.recorder.decisions.size() - 1] as Array)[2]), "ad", "bản ghi revive ad")
	t.eq(a.watched_today(), 1, "đếm 1 quảng cáo")
	rc.free()
	a.free()
	return true


## +50% vỏ sò cuối lượt (04 §7.1 `thuong_them`): ⌊vỏ sò × 0,5⌋.
func test_thuong_them_50_phan_tram(t: Object) -> bool:
	t.eq(RunOverlay.bonus_shells(40), 20, "40 → +20")
	t.eq(RunOverlay.bonus_shells(37), 18, "37 → +18 (làm tròn xuống)")
	t.eq(RunOverlay.bonus_shells(0), 0, "0 → 0")
	return true


# --- Màn Cửa hàng ------------------------------------------------------------------------------------------------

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


## Màn Cửa hàng với Stub: dải "Bản thử", thẻ Ấn Thủy Phủ ghi "Không cộng chỉ số", 2 gói ngọc, Khôi phục, Chính sách quyền riêng tư;
## mua gói 120 → +120 ngọc, lưu hồ sơ; Hủy → không đổi; mua Ấn Thủy Phủ → "Đã có"; store tắt → "Sắp có".
func test_man_cua_hang_stub(t: Object) -> bool:
	var old := _with_profile({"so_luot": 3})
	var st := _store(Profile.data(), "dong_y")
	st.profile_override = null
	var s := Shop.new()
	s.store = st
	(t as SceneTree).root.add_child(s)
	if not s.is_node_ready():
		s.call("_ready")
	t.check(s.find_child("DaiBanThu", true, false) != null, "dải Bản thử")
	t.check(s.find_child("KhongCongChiSo", true, false) != null, "Không cộng chỉ số")
	t.check(_button(s, "Khôi phục giao dịch") != null, "nút Khôi phục giao dịch")
	t.check(_button(s, "Chính sách quyền riêng tư") != null, "liên kết quyền riêng tư")
	var b120 := _button(s, "120 Ngọc Trai")
	t.check(b120 != null and b120.text == "25.000đ", "gói 120: giá 25.000đ")
	b120.pressed.emit()
	t.eq(int(Profile.data()["ngoc_trai"]), 120, "mua 120 → 120 ngọc")
	t.check(FileAccess.file_exists(Profile.path()), "lưu hồ sơ")
	t.eq(s.toast_text(), "Đã nhận 120 Ngọc Trai", "thông báo")
	st.auto_answer = "huy"
	_button(s, "650 Ngọc Trai").pressed.emit()
	t.eq(int(Profile.data()["ngoc_trai"]), 120, "Hủy → không đổi")
	t.eq(s.toast_text(), "Đã hủy, không trừ gì", "thông báo hủy")
	st.auto_answer = "dong_y"
	_button(s, "Ấn Thủy Phủ").pressed.emit()
	t.eq(int(Profile.data()["ngoc_trai"]), 420, "Ấn Thủy Phủ +300")
	var atp := s.find_child("Mua_llq_an_thuy_phu", true, false) as Button
	t.check(atp.disabled and atp.text == "Đã có", "Ấn Thủy Phủ: Đã có")
	_button(s, "Khôi phục giao dịch").pressed.emit()
	t.eq(s.toast_text(), "Đã khôi phục 1 giao dịch", "khôi phục")
	t.eq(int(Profile.data()["ngoc_trai"]), 420, "khôi phục không cộng ngọc lại")
	(t as SceneTree).root.remove_child(s)
	s.free()
	st.enabled = false
	s = Shop.new()
	s.store = st
	(t as SceneTree).root.add_child(s)
	if not s.is_node_ready():
		s.call("_ready")
	t.check(s.find_child("SapCo", true, false) != null, "store không khả dụng → Sắp có")
	t.check(_button(s, "120 Ngọc Trai") == null, "không có nút mua")
	(t as SceneTree).root.remove_child(s)
	s.free()
	st.free()
	_restore(old)
	return true
