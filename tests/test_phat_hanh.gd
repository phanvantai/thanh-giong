extends RefCounted
## Bản phát hành 1.0 = Stub TẮT (story 008; chủ dự án 30/10, docs/08 §6): ở bản release không có lối vào quảng cáo / mua nào — hồi sinh
## bằng quảng cáo, "+50% vỏ sò (quảng cáo)", rương xem quảng cáo, đổi thẻ trả phí bằng quảng cáo, hộp "Giả lập mua", "Khôi phục giao dịch",
## "Lựa chọn quảng cáo" — Cửa hàng chỉ "Sắp có" + liên kết chính sách; liên kết chính sách / hỗ trợ mở URL thật ở mọi bản.
## Giả lập bản release bằng cách ép thẻ tính năng (`KiemTien.ep_the = KiemTien.THE_RELEASE`) và dựng autoload `Monetization` thật (script
## src/monetization/monetization.gd), giao provider của nó cho màn như main.gd giao qua /root (run_tests chạy trong `_init`: chưa có
## autoload, cây chưa chạy nên màn không tự tìm /root/Monetization). Mỗi kiểm "release không có X" đi kèm kiểm "debug CÓ X" cùng đường dựng —
## bỏ qua chế độ thì test hỏng (không phải test chỉ từng thấy đạt). Trình duyệt bị chặn: `KiemTien.mo_url` ghi lại URL. Quy ước tests/run_tests.gd.

const DIR := "user://test_phat_hanh/"
const MON := "res://src/monetization/monetization.gd"
const QD := "res://tests/test_quyet_dinh_giao_dien.gd"
const PLACEMENTS: PackedStringArray = ["hoi_sinh", "doi_the", "ruong_ngay", "thuong_them"]

var _opened: Array = []
var _old_dir: String = ""
var _loc: String = ""


# --- Dựng / dọn --------------------------------------------------------------------------------------------------

## Ép chế độ (release / debug), chặn trình duyệt, dựng autoload Monetization thật. Trả node Monetization (`ads`, `store`).
func _mode(t: Object, release: bool, profile: Dictionary = {}) -> Node:
	_loc = TranslationServer.get_locale()
	TranslationServer.set_locale("vi")
	_old_dir = SaveIO.base_dir
	SaveIO.base_dir = DIR
	Profile.reset()
	Profile.data().merge({"so_luot": 3}, true)
	Profile.data().merge(profile, true)
	KiemTien.ep_the = KiemTien.THE_RELEASE if release else KiemTien.THE_DEBUG
	_opened.clear()
	KiemTien.mo_url = func(u: String) -> void: _opened.append(u)
	var m := (load(MON) as GDScript).new() as Node
	m.name = "Monetization"
	(t as SceneTree).root.add_child(m)
	return m


func _done(t: Object, m: Node) -> void:
	(t as SceneTree).root.remove_child(m)
	m.free()
	KiemTien.ep_the = PackedStringArray()
	KiemTien.mo_url = Callable()
	Profile.reset()
	Profile.unload()
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR.path_join(f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	SaveIO.base_dir = _old_dir
	UiKit.clear_cache()
	TranslationServer.set_locale(_loc)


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


func _named(root: Node, n: String) -> Node:
	return root.find_child(n, true, false)


static func _buy_buttons(root: Node) -> int:
	return root.find_children("Mua_*", "Button", true, false).size()


# --- KiemTien: một chỗ quyết định ---------------------------------------------------------------------------------

## Thẻ tính năng → chế độ: debug (template_debug / editor) = Stub giả lập; release Android / iOS = tắt; không ép = theo OS thật.
func test_che_do_theo_the_tinh_nang(t: Object) -> bool:
	KiemTien.ep_the = KiemTien.THE_DEBUG
	t.check(KiemTien.gia_lap() and not KiemTien.la_ban_phat_hanh(), "debug: giả lập bật")
	t.check(KiemTien.hien_khoi_phuc() and KiemTien.hien_lua_chon_quang_cao(), "debug: có Khôi phục, Lựa chọn quảng cáo")
	t.eq(KiemTien.mo_ta(), "debug_stub", "mô tả debug")
	KiemTien.ep_the = KiemTien.THE_RELEASE
	t.check(not KiemTien.gia_lap() and KiemTien.la_ban_phat_hanh(), "release Android: giả lập tắt")
	t.check(not KiemTien.hien_khoi_phuc() and not KiemTien.hien_lua_chon_quang_cao(), "release: không Khôi phục, không Lựa chọn quảng cáo")
	t.eq(KiemTien.mo_ta(), "release", "mô tả release")
	KiemTien.ep_the = PackedStringArray(["mobile", "ios", "template", "release", "template_release"])
	t.check(KiemTien.la_ban_phat_hanh(), "release iOS: tắt")
	KiemTien.ep_the = PackedStringArray()
	t.eq(KiemTien.la_ban_phat_hanh(), not OS.is_debug_build(), "không ép: theo OS.is_debug_build")
	t.check(KiemTien.PRIVACY_URL.begins_with("https://") and KiemTien.PRIVACY_URL.ends_with("/privacy.html"), "URL chính sách")
	t.check(KiemTien.SUPPORT_URL.begins_with("https://") and KiemTien.SUPPORT_URL.ends_with("/support.html"), "URL hỗ trợ")
	return true


## Provider Stub ở bản release: tắt sẵn, và kể cả bị đặt `enabled = true` vẫn không có quảng cáo / hộp mua giả lập nào (không còn đường stub).
func test_ban_phat_hanh_provider_khong_mo_hop_gia_lap(t: Object) -> bool:
	var m := _mode(t, true)
	var ads := m.get("ads") as StubAdsProvider
	var store := m.get("store") as StubStoreProvider
	t.check(not ads.enabled and not store.enabled, "Monetization release: provider tắt")
	for p in PLACEMENTS:
		t.check(not bool(m.call("ads_available", p)), "release: không quảng cáo %s" % p)
	ads.enabled = true
	store.enabled = true
	t.check(not ads.is_available("hoi_sinh") and not store.is_available(), "enabled bị đặt true: vẫn tắt ở release")
	var got: Array = []
	ads.rewarded.connect(func(pl: String, ok: bool) -> void: got.append([pl, ok]))
	ads.show_rewarded("hoi_sinh")
	t.eq(got, [["hoi_sinh", false]], "show_rewarded trả false ngay")
	t.check(_named(m, "HopQuangCaoGia") == null, "không hộp [Quảng cáo giả lập]")
	var bought: Array = []
	store.purchase_finished.connect(func(id: String, ok: bool) -> void: bought.append([id, ok]))
	store.purchase("llq_ngoc_120")
	t.eq(bought, [["llq_ngoc_120", false]], "purchase trả false ngay")
	t.check(_named(m, "HopMuaGia") == null and not store.is_pending(), "không hộp Giả lập mua")
	var restored: Array = []
	Profile.data()["quyen_mua"] = ["llq_an_thuy_phu"]
	store.restored.connect(func(ids: Array) -> void: restored.append(ids))
	store.restore()
	t.eq(restored, [[]], "restore không trả quyền giả")
	_done(t, m)
	# Đối chứng: cùng đường dựng ở debug → có quảng cáo
	m = _mode(t, false)
	for p in PLACEMENTS:
		t.check(bool(m.call("ads_available", p)), "debug: có quảng cáo %s" % p)
	t.check((m.get("store") as StubStoreProvider).is_available(), "debug: store giả lập")
	_done(t, m)
	return true


# --- Trong trận: hồi sinh, đổi thẻ, Kết quả ---------------------------------------------------------------------

## Bảng Hồi sinh? (mở lại bản lưu đang chờ hồi sinh): release không có nút "Xem quảng cáo", debug có.
func test_ban_phat_hanh_hoi_sinh_khong_nut_quang_cao(t: Object) -> bool:
	var qd: Object = (load(QD) as GDScript).new()
	for release: bool in [false, true]:
		var m := _mode(t, release)
		var ad_text := TranslationServer.translate("ui.hoi_sinh.qc")   # sau _mode: ngôn ngữ vi
		var rc: RunController = qd.call("_make_run", t)
		t.check(rc != null, "dựng run.tscn")
		if rc == null:
			_done(t, m)
			return true
		rc.ads_provider = m.get("ads") as Object
		rc.start_new(qd.call("_header", 11))
		var snap: Dictionary = rc.world.room_snapshot.duplicate(true)
		snap["cho_hoi_sinh"] = true
		qd.call("_free_run", t, rc)
		rc = qd.call("_make_run", t)
		rc.ads_provider = m.get("ads") as Object
		var ov := rc.get_node("Overlay") as RunOverlay
		rc.resume(snap)
		qd.call("_frame", rc)
		t.eq(ov.screen_name(), "hoi_sinh", "bảng Hồi sinh? mở")
		var tag := "release" if release else "debug"
		t.eq(_button(ov, ad_text) != null, not release, "%s: nút quảng cáo hồi sinh %s" % [tag, "không có" if release else "có"])
		t.check(_button(ov, TranslationServer.translate("ui.hoi_sinh.ngoc")) != null or _named(ov, "ThieuNgoc") != null, "%s: vẫn có hồi sinh bằng Ngọc" % tag)
		t.eq(rc.ad_available("hoi_sinh"), not release, "%s: RunController.ad_available(hoi_sinh)" % tag)
		t.eq(bool(ov.call("_ads_ready", "thuong_them")), not release, "%s: Kết quả +50%% vỏ sò (quảng cáo)" % tag)
		qd.call("_free_run", t, rc)
		_done(t, m)
	return true


## Đổi thẻ khi hết lượt miễn phí: debug = lượt trả phí bằng quảng cáo ("ad"); release = không có quảng cáo (0 ngọc → ẩn nút).
func test_ban_phat_hanh_doi_the_khong_quang_cao(t: Object) -> bool:
	var qd: Object = (load(QD) as GDScript).new()
	for release: bool in [false, true]:
		var m := _mode(t, release, {"ngoc_trai": 0})
		var rc: RunController = qd.call("_make_run", t)
		if rc == null:
			t.check(false, "dựng run.tscn")
			_done(t, m)
			return true
		rc.ads_provider = m.get("ads") as Object
		t.check(bool(qd.call("_canh_the", rc)), "tới màn chọn thẻ")
		for i in 10:
			qd.call("_frame", rc)
		var cp := (rc.get_node("Overlay") as RunOverlay).card_pick
		rc.world.state.rerolls_free = 0
		cp.call("_update_reroll")
		var tag := "release" if release else "debug"
		if release:
			t.check(cp._reroll_value != "ad", "release: đổi thẻ không qua quảng cáo")
			t.check(not cp._reroll.visible, "release, 0 ngọc: không nút Đổi thẻ")
		else:
			t.eq(cp._reroll_value, "ad", "%s: đổi thẻ trả phí bằng quảng cáo" % tag)
		qd.call("_free_run", t, rc)
		_done(t, m)
	return true


# --- Màn meta: Cửa hàng, Cài đặt, Rương ----------------------------------------------------------------------------

## Cửa hàng release: "Sắp có" + ghi chú + liên kết chính sách (mở URL thật); không nút mua, không Khôi phục, không dải "Bản thử".
func test_ban_phat_hanh_cua_hang_sap_co(t: Object) -> bool:
	var m := _mode(t, true)
	var s := Shop.new()
	s.store = m.get("store") as Object
	_add(t, s)
	t.check(_named(s, "SapCo") != null and _named(s, "SapCoGhiChu") != null, "release: Sắp có + ghi chú")
	t.eq(_buy_buttons(s), 0, "release: không nút mua")
	t.check(_named(s, "NutKhoiPhuc") == null, "release: không Khôi phục giao dịch")
	t.check(_named(s, "DaiBanThu") == null, "release: không dải Bản thử")
	var pl := _button(s, "Chính sách quyền riêng tư")
	t.check(pl != null, "release: có liên kết chính sách")
	if pl != null:
		pl.pressed.emit()
	t.eq(_opened, [KiemTien.PRIVACY_URL], "liên kết mở trang chính sách")
	_free(t, s)
	_done(t, m)
	m = _mode(t, false)
	s = Shop.new()
	s.store = m.get("store") as Object
	_add(t, s)
	t.check(_named(s, "SapCo") == null and _named(s, "DaiBanThu") != null, "debug: Cửa hàng Stub")
	t.eq(_buy_buttons(s), 3, "debug: 3 nút mua")
	_button(s, "Chính sách quyền riêng tư").pressed.emit()
	t.eq(_opened, [KiemTien.PRIVACY_URL], "debug: liên kết cũng mở trang chính sách")
	_free(t, s)
	_done(t, m)
	return true


## Cài đặt release: không nhóm Mua hàng (Khôi phục), không "Lựa chọn quảng cáo" (có dòng không thu thập dữ liệu); Chính sách + Hỗ trợ mở URL.
func test_ban_phat_hanh_cai_dat(t: Object) -> bool:
	var m := _mode(t, true)
	var s := Settings.new()
	s.store = m.get("store") as Object
	s.ads = m.get("ads") as Object
	_add(t, s)
	t.check(_named(s, "NutKhoiPhuc") == null and _named(s, "Nhom_mua_hang") == null, "release: không Khôi phục giao dịch")
	t.check(_named(s, "NutDongYQuangCao") == null, "release: không Lựa chọn quảng cáo")
	t.check(_named(s, "KhongThuThap") != null, "release: dòng không thu thập dữ liệu")
	(_named(s, "NutChinhSach") as Button).pressed.emit()
	(_named(s, "NutHoTro") as Button).pressed.emit()
	t.eq(_opened, [KiemTien.PRIVACY_URL, KiemTien.SUPPORT_URL], "Chính sách → privacy.html, Hỗ trợ → support.html")
	_free(t, s)
	_done(t, m)
	m = _mode(t, false)
	s = Settings.new()
	s.store = m.get("store") as Object
	s.ads = m.get("ads") as Object
	_add(t, s)
	t.check(_named(s, "NutKhoiPhuc") != null and _named(s, "NutDongYQuangCao") != null, "debug: còn Khôi phục, Lựa chọn quảng cáo")
	(_named(s, "NutChinhSach") as Button).pressed.emit()
	t.eq(_opened, [KiemTien.PRIVACY_URL], "debug: Chính sách cũng mở URL")
	_free(t, s)
	_done(t, m)
	return true


## Rương ngày release: "Mở" miễn phí (04 §7.1: quảng cáo không khả dụng → mở miễn phí), không "Mở (xem quảng cáo)".
func test_ban_phat_hanh_ruong_mo_mien_phi(t: Object) -> bool:
	for release: bool in [false, true]:
		var m := _mode(t, release)
		var c := DailyChest.new()
		c.ngay = "20261029"
		c.ads = m.get("ads") as Object
		_add(t, c)
		var b := _named(c, "NutMo") as Button
		var want := UiKit.tr_or("ui.ruong.mo", "Mở") if release else UiKit.tr_or("ui.ruong.mo_qc", "Mở (xem quảng cáo)")
		t.eq(b.text if b != null else "", want, "%s: nút rương" % ("release" if release else "debug"))
		_free(t, c)
		_done(t, m)
	return true
