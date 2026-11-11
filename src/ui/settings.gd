class_name Settings
extends Control
## Cài đặt (docs/05 §5; hồ sơ `cai_dat`, 04 §8). Story 007. Mở từ bánh răng ở Làng.
## Danh sách cuộn theo nhóm: **Âm thanh** (Nhạc, Hiệu ứng 0–100% bước 10, Rung bật/tắt); **Điều khiển** (Bán kính cần 24–40 bước 2, Ẩn cần,
## Hóa Rồng tự động); **Hiển thị** (Hiện số sát thương, Rung màn 0 / 50 / 100%, Giảm chuyển động — mũi tên Làng, nhịp ô Mặt Trống, xoay
## Trang phục, rung màn trong trận đứng yên); **Ngôn ngữ** (Tiếng Việt / English — đổi ngay, main.gd dựng lại màn); **Mua hàng** (Khôi phục
## giao dịch — bản debug / Stub và bản 1.0.1 có store thật; bản phát hành 1.0 không có nhóm này: KiemTien); **Quyền riêng tư** (bản debug
## và 1.0.1 AdMob thật: "Lựa chọn quảng cáo" — form tùy chọn UMP khi người dùng EEA/UK cần, nơi khác báo "không cần"; Stub ghi chú;
## bản phát hành 1.0: dòng "không quảng cáo, không thu thập dữ liệu"; nút Chính sách quyền riêng tư mở
## KiemTien.PRIVACY_URL ở mọi bản); **Dữ liệu** ("Tiến trình lưu trên máy này", Xóa dữ liệu — xác nhận hai lần); **Giới thiệu** (phiên
## bản, ghi công, Hỗ trợ — mở KiemTien.SUPPORT_URL).
## Mỗi thay đổi ghi hồ sơ ngay (Profile.set_setting). Âm lượng áp ngay vào AmThanh. Nút có tooltip = "<mục>" / "<mục> −" / "<mục> +"
## (kịch bản: `nut Giảm chuyển động`, `nut Nhạc -`, `nut English`; dấu trừ ASCII trong tooltip).
##
## Ví dụ (main.gd):
##   var s := Settings.new(); s.language_changed.connect(...); s.data_cleared.connect(...); add_child(s)

signal back_requested
signal language_changed(lang: String)
signal data_cleared

const VOL_STEP := 0.1
const RADIUS_MIN := 24
const RADIUS_MAX := 40
const SHAKES: Array[float] = [0.0, 0.5, 1.0]

var safe_top: float = 0.0
## StoreProvider / AdsProvider (test thay); null = autoload Monetization.
var store: Object = null
var ads: Object = null

var _col: VBoxContainer
var _w: float = 0.0
var _values: Dictionary = {}            # khóa cài đặt → Label / Button hiển thị giá trị
var _toast: Label
var _wipe_armed: int = 0
var _beta_box: VBoxContainer
var _beta_buttons: Dictionary = {}     # id bản beta → Button công tắc
var _beta_taps: int = 0
var _beta_last_ms: int = -100000
## Số lần chạm liên tiếp vào dòng phiên bản để đảo tính năng beta; hai lần chạm cách nhau quá BETA_GAP_MS thì đếm lại.
const BETA_TAPS := 7
const BETA_GAP_MS := 1500


func _ready() -> void:
	name = "CaiDat"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	var m := get_node_or_null("/root/Monetization") if is_inside_tree() else null
	if m != null:
		if store == null:
			store = m.get("store") as Object
		if ads == null:
			ads = m.get("ads") as Object
	ManChung.background(self)
	ManChung.back_button(self, safe_top, func() -> void: back_requested.emit())
	ManChung.title(self, UiKit.tr_or("ui.lang.cai_dat", "Cài đặt"), safe_top)
	var sc := ManChung.scroll(self, safe_top)
	_w = sc.size.x - 6.0
	_col = VBoxContainer.new()
	_col.name = "Cot"
	_col.add_theme_constant_override("separation", 6)
	_col.custom_minimum_size = Vector2(_w, 0)
	sc.add_child(_col)
	_build()
	ManChung.drag_through(sc)
	_toast = ManChung.toast(self)
	if store != null and store.has_signal("restored"):
		store.connect("restored", _on_restored)


func _exit_tree() -> void:
	if store != null and is_instance_valid(store) and store.has_signal("restored") and store.is_connected("restored", _on_restored):
		store.disconnect("restored", _on_restored)


# --- Dựng ------------------------------------------------------------------------------------------------------

func _build() -> void:
	var g := _group("ui.cai_dat.nhom.am_thanh", "Âm thanh")
	_volume_row(g, "nhac", "ui.cai_dat.nhac", "Nhạc", 0.7)
	_volume_row(g, "hieu_ung", "ui.cai_dat.hieu_ung", "Hiệu ứng", 0.9)
	_toggle_row(g, "rung", "ui.cai_dat.rung", "Rung", true)
	g = _group("ui.cai_dat.nhom.dieu_khien", "Điều khiển")
	_radius_row(g)
	_toggle_row(g, "an_can", "ui.cai_dat.an_can", "Ẩn cần", false)
	_toggle_row(g, "hoa_rong_tu_dong", "ui.cai_dat.hoa_rong_tu_dong", "Hóa Rồng tự động", false)
	g = _group("ui.cai_dat.nhom.hien_thi", "Hiển thị")
	_toggle_row(g, "hien_so", "ui.cai_dat.hien_so", "Hiện số sát thương", true)
	_shake_row(g)
	_toggle_row(g, "giam_chuyen_dong", "ui.cai_dat.giam_chuyen_dong", "Giảm chuyển động", false,
		UiKit.tr_or("ui.cai_dat.giam_chuyen_dong_ghi_chu", "Mũi tên, nhịp sáng, rung màn đứng yên"))
	g = _group("ui.cai_dat.nhom.ngon_ngu", "Ngôn ngữ")
	_language_row(g)
	if KiemTien.hien_khoi_phuc(store):   # 1.0 không bán gì → không có nhóm Mua hàng; 1.0.1 store thật → có (story 008, 07 §14)
		g = _group("ui.cai_dat.nhom.mua_hang", "Mua hàng")
		var restore := _wide_button(g, UiKit.tr_or("ui.cua_hang.khoi_phuc", "Khôi phục giao dịch"), "NutKhoiPhuc")
		restore.pressed.connect(_on_restore)
	g = _group("ui.cai_dat.nhom.quyen_rieng_tu", "Quyền riêng tư")
	if KiemTien.hien_lua_chon_quang_cao(ads):   # debug (Stub) / 1.0.1 AdMob thật: form tùy chọn quyền riêng tư của UMP
		var priv := _wide_button(g, UiKit.tr_or("ui.cai_dat.dong_y_qc", "Lựa chọn quảng cáo"), "NutDongYQuangCao")
		priv.pressed.connect(_on_privacy_options)
	else:
		var nd := ManChung.wrap_label(UiKit.tr_or("ui.cai_dat.khong_thu_thap", "Không có quảng cáo. Game không thu thập dữ liệu."), 8,
			UiKit.CHU_MO_TA, _w - 20.0)
		nd.name = "KhongThuThap"
		g.add_child(nd)
	var pol := _wide_button(g, UiKit.tr_or("ui.cua_hang.quyen_rieng_tu", "Chính sách quyền riêng tư"), "NutChinhSach")
	pol.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		KiemTien.mo_chinh_sach())
	g = _group("ui.cai_dat.nhom.du_lieu", "Dữ liệu")
	g.add_child(ManChung.wrap_label(UiKit.tr_or("ui.cai_dat.luu_tren_may", "Tiến trình lưu trên máy này. Gỡ game là mất."), 8,
		UiKit.CHU_MO_TA, _w - 20.0))
	var wipe := _wide_button(g, UiKit.tr_or("ui.cai_dat.xoa_du_lieu", "Xóa dữ liệu"), "NutXoaDuLieu")
	wipe.pressed.connect(_on_wipe.bind(wipe))
	g = _group("ui.cai_dat.nhom.gioi_thieu", "Giới thiệu")
	var ver := str(ProjectSettings.get_setting("application/config/version", ""))
	if ver == "":
		ver = "1.0"
	var vl := UiKit.label(UiKit.trf("ui.cai_dat.phien_ban", "Phiên bản %s", [ver + (" · debug" if OS.is_debug_build() else "")]), 8,
		UiKit.CHU_CHAN, true)
	vl.name = "PhienBan"
	g.add_child(vl)
	# Tính năng beta (docs/10 §11): chạm 7 lần liên tiếp vào dòng phiên bản để bật / tắt. Không có nút thấy được. Chỉ bản chưa phát
	# hành có công tắc (TinhNangBeta.ban_menu(); 1.0.2: chỉ "1.2" — "1.1" đã phát hành, luôn bật).
	vl.mouse_filter = Control.MOUSE_FILTER_STOP
	vl.gui_input.connect(_on_version_input)
	_beta_box = VBoxContainer.new()
	_beta_box.name = "NhomBeta"
	_beta_box.add_theme_constant_override("separation", 4)
	g.add_child(_beta_box)
	_beta_box.add_child(UiKit.label(UiKit.tr_or("ui.cai_dat.beta", "Tính năng beta"), 8, UiKit.CHAM, true))
	for id in TinhNangBeta.ban_menu():
		var khoa := "ui.cai_dat.beta." + id.replace(".", "_")
		var ten := UiKit.tr_or(khoa, "Bản %s" % id)
		var row := _row(_beta_box, ten)
		var b := _small("", ten, 76.0)
		b.name = "CongTacBeta_" + id.replace(".", "_")
		b.pressed.connect(func() -> void:
			UiKit.ui_sound(self)
			_show_toggle(b, TinhNangBeta.dao(id))
			Profile.save())
		row.add_child(b)
		_beta_buttons[id] = b
	_refresh_beta()
	g.add_child(ManChung.wrap_label(UiKit.tr_or("cai_dat.ghi_cong.loi", ""), 8, UiKit.CHU_LAN, _w - 20.0))
	g.add_child(ManChung.wrap_label(UiKit.tr_or("ui.cai_dat.ghi_cong", "Truyền thuyết theo Lĩnh Nam chích quái · Chữ: Be Vietnam Pro (SIL OFL 1.1) · Làm bằng Godot Engine (MIT)"),
		8, UiKit.CHU_MO_TA, _w - 20.0))
	var help := _wide_button(g, UiKit.tr_or("ui.cai_dat.ho_tro", "Hỗ trợ"), "NutHoTro")
	help.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		KiemTien.mo_ho_tro())


func _group(key: String, fb: String) -> VBoxContainer:
	var card := ManChung.card(UiKit.Frame.DONG, Vector4(10, 6, 10, 8))
	card.name = "Nhom_" + key.get_slice(".", 3)
	card.custom_minimum_size = Vector2(_w, 0)
	_col.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var t := UiKit.label(UiKit.tr_or(key, fb), 10, UiKit.CHAM, true)
	box.add_child(t)
	return box


func _row(parent: Control, label: String, note: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER   # tên mục ngang giữa nút bên phải (ảnh duyệt 32 màn: chữ dính mép trên hàng)
	row.add_child(left)
	var l := UiKit.label(label, 10, UiKit.MUC, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(_w - 20.0 - 120.0, 0)
	left.add_child(l)
	if note != "":
		left.add_child(ManChung.wrap_label(note, 8, UiKit.CHU_LAN, _w - 20.0 - 120.0))
	parent.add_child(row)
	return row


func _small(text: String, tip: String, w: float = 30.0) -> Button:
	var b := UiKit.button(text, Vector2(w, 30))
	b.tooltip_text = tip
	b.add_theme_font_size_override("font_size", 10)
	return b


func _value_label(key: String, w: float = 40.0) -> Label:
	var v := UiKit.label("", 10, UiKit.MUC, true)
	v.name = "GiaTri_" + key
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.custom_minimum_size = Vector2(w, 0)
	_values[key] = v
	return v


func _volume_row(parent: Control, key: String, tkey: String, fb: String, def: float) -> void:
	var name_s := UiKit.tr_or(tkey, fb)
	var row := _row(parent, name_s)
	var minus := _small("−", name_s + " -")
	minus.pressed.connect(_step_volume.bind(key, -VOL_STEP, def))
	row.add_child(minus)
	row.add_child(_value_label(key))
	var plus := _small("+", name_s + " +")
	plus.pressed.connect(_step_volume.bind(key, VOL_STEP, def))
	row.add_child(plus)
	_show_volume(key, float(Profile.setting(key, def)))


func _show_volume(key: String, v: float) -> void:
	(_values[key] as Label).text = "%d%%" % roundi(v * 100.0)


func _step_volume(key: String, d: float, def: float) -> void:
	UiKit.ui_sound(self)
	var v := clampf(snappedf(float(Profile.setting(key, def)) + d, 0.1), 0.0, 1.0)
	Profile.set_setting(key, v)
	_show_volume(key, v)
	var a := UiKit.audio(self)
	if a != null:
		a.call("set_music_volume" if key == "nhac" else "set_sfx_volume", v)


func _toggle_row(parent: Control, key: String, tkey: String, fb: String, def: bool, note: String = "") -> void:
	var name_s := UiKit.tr_or(tkey, fb)
	var row := _row(parent, name_s, note)
	var b := _small("", name_s, 76.0)
	b.name = "CongTac_" + key
	b.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		var v := not bool(Profile.setting(key, def))
		Profile.set_setting(key, v)
		_show_toggle(b, v))
	row.add_child(b)
	_values[key] = b
	_show_toggle(b, bool(Profile.setting(key, def)))


func _show_toggle(b: Button, on: bool) -> void:
	b.text = UiKit.tr_or("ui.cai_dat.bat", "Bật") if on else UiKit.tr_or("ui.cai_dat.tat", "Tắt")
	b.modulate = Color(1, 1, 1, 1.0 if on else 0.7)


func _radius_row(parent: Control) -> void:
	var name_s := UiKit.tr_or("ui.cai_dat.ban_kinh_can", "Bán kính cần")
	var row := _row(parent, name_s)
	for spec: Array in [["−", -2, "-"], ["+", 2, "+"]]:
		var b := _small(str(spec[0]), "%s %s" % [name_s, spec[2]])
		b.pressed.connect(func() -> void:
			UiKit.ui_sound(self)
			var v := clampi(int(Profile.setting("ban_kinh_can", 28)) + int(spec[1]), RADIUS_MIN, RADIUS_MAX)
			Profile.set_setting("ban_kinh_can", v)
			(_values["ban_kinh_can"] as Label).text = "%d px" % v)
		row.add_child(b)
		if int(spec[1]) < 0:
			row.add_child(_value_label("ban_kinh_can"))
	(_values["ban_kinh_can"] as Label).text = "%d px" % int(Profile.setting("ban_kinh_can", 28))


func _shake_row(parent: Control) -> void:
	var name_s := UiKit.tr_or("ui.cai_dat.rung_man", "Rung màn")
	var row := _row(parent, name_s)
	var b := _small("", name_s, 76.0)
	b.name = "CongTac_rung_man"
	b.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		var cur := float(Profile.setting("rung_man", 1.0))
		var i := 0
		for k in SHAKES.size():
			if is_equal_approx(SHAKES[k], cur):
				i = k
		var v: float = SHAKES[(i + 1) % SHAKES.size()]
		Profile.set_setting("rung_man", v)
		b.text = "%d%%" % roundi(v * 100.0))
	row.add_child(b)
	_values["rung_man"] = b
	b.text = "%d%%" % roundi(float(Profile.setting("rung_man", 1.0)) * 100.0)


func _language_row(parent: Control) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var cur := str(Profile.setting("ngon_ngu", Profile.default_language()))
	for spec: Array in [["vi", "Tiếng Việt"], ["en", "English"]]:
		var b := UiKit.button(str(spec[1]), Vector2(100, 32))
		b.name = "NgonNgu_" + str(spec[0])
		b.add_theme_font_size_override("font_size", 10)
		b.modulate = Color(1, 1, 1, 1.0 if cur == str(spec[0]) else 0.55)
		var lang := str(spec[0])
		b.pressed.connect(func() -> void:
			UiKit.ui_sound(self)
			if str(Profile.setting("ngon_ngu", "")) == lang:
				return
			Profile.set_setting("ngon_ngu", lang)
			TranslationServer.set_locale(lang)
			language_changed.emit(lang))
		row.add_child(b)


func _wide_button(parent: Control, text: String, n: String) -> Button:
	var b := UiKit.button(text, Vector2(_w - 20.0, 32))
	b.name = n
	b.add_theme_font_size_override("font_size", 10)
	parent.add_child(b)
	return b


# --- Hành động ---------------------------------------------------------------------------------------------------

func _on_restore() -> void:
	UiKit.ui_sound(self)
	if store != null and store.has_method("is_available") and bool(store.call("is_available")):
		store.call("restore")
	else:
		ManChung.show_toast(_toast, UiKit.trf("ui.lang.sap_co", "%s: sắp có", [UiKit.tr_or("ui.cua_hang.khoi_phuc", "Khôi phục giao dịch")]))


func _on_restored(ids: Array) -> void:
	if CuaHang.restore(Profile.data(), ids).size() > 0:
		Profile.save()
	ManChung.show_toast(_toast, UiKit.trf("ui.cua_hang.da_khoi_phuc", "Đã khôi phục %d giao dịch", [ids.size()]))


func _on_privacy_options() -> void:
	UiKit.ui_sound(self)
	if ads != null and ads.has_method("can_show_privacy_options") and bool(ads.call("can_show_privacy_options")):
		ads.call("show_privacy_options")
	elif ads is AdMobAds:
		var msg := UiKit.tr_or("ui.cai_dat.khong_can_lua_chon", "Khu vực của bạn không cần lựa chọn này. Quảng cáo không cá nhân hóa, chỉ hiện khi bạn bấm xem.")
		ManChung.show_toast(_toast, msg)
	else:
		ManChung.show_toast(_toast, UiKit.tr_or("ui.cai_dat.chua_co_qc", "Bản này chưa có quảng cáo thật — không thu thập dữ liệu"))


## Xóa dữ liệu: chạm 1 "Chắc chắn xóa?", chạm 2 "Xóa hết tiến trình — không lấy lại được", chạm 3 xóa (05 §5: xác nhận hai lần).
func _on_wipe(b: Button) -> void:
	UiKit.ui_sound(self)
	_wipe_armed += 1
	match _wipe_armed:
		1:
			b.text = UiKit.tr_or("ui.cai_dat.xoa_chac", "Chắc chắn xóa?")
		2:
			b.text = UiKit.tr_or("ui.cai_dat.xoa_chac_2", "Xóa hết — không lấy lại được")
		_:
			var lang := str(Profile.setting("ngon_ngu", Profile.default_language()))
			SaveIO.clear_run()
			Profile.reset()
			Profile.set_setting("ngon_ngu", lang)
			data_cleared.emit()


func _on_version_input(e: InputEvent) -> void:
	var down := (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed) \
		or (e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	if down:
		beta_tap(Time.get_ticks_msec())


## Một lần chạm vào dòng phiên bản lúc `now_ms`. Đủ BETA_TAPS lần liên tiếp → mở nhóm "Tính năng beta" (một công tắc cho mỗi bản
## mở rộng, docs/10 §11); nhóm đang mở thì đóng lại và TẮT mọi bản beta. Lưu hồ sơ, báo. true nếu vừa đảo.
func beta_tap(now_ms: int) -> bool:
	_beta_taps = _beta_taps + 1 if now_ms - _beta_last_ms <= BETA_GAP_MS else 1
	_beta_last_ms = now_ms
	if _beta_taps < BETA_TAPS:
		return false
	_beta_taps = 0
	var mo := not TinhNangBeta.menu_hien()
	if not mo:
		for id in TinhNangBeta.ban_menu():
			TinhNangBeta.dat(id, false)
	TinhNangBeta.dat_menu_hien(mo)
	Profile.save()
	UiKit.ui_sound(self)
	_refresh_beta()
	if _toast != null:
		ManChung.show_toast(_toast, UiKit.tr_or("ui.cai_dat.beta_mo", "Đã mở Tính năng beta") if mo
			else UiKit.tr_or("ui.cai_dat.beta_dong", "Đã tắt mọi tính năng beta"))
	return true


func _refresh_beta() -> void:
	if _beta_box == null:
		return
	_beta_box.visible = TinhNangBeta.menu_hien()
	for id: String in _beta_buttons:
		_show_toggle(_beta_buttons[id] as Button, TinhNangBeta.bat(id))


func toast_text() -> String:
	return ManChung.toast_text(_toast)


## `kiem cai_dat`: "nhac=0.7,hieu_ung=0.9,rung=true,…" theo thứ tự 05 §5 (+ giam_chuyen_dong).
static func summary() -> String:
	var parts := PackedStringArray()
	for k: String in ["nhac", "hieu_ung", "rung", "ban_kinh_can", "an_can", "hoa_rong_tu_dong", "hien_so", "rung_man", "ngon_ngu",
			"giam_chuyen_dong"]:
		var v: Variant = Profile.setting(k)
		parts.append("%s=%s" % [k, str(int(v)) if k == "ban_kinh_can" else (str(snappedf(float(v), 0.01)) if v is float else str(v))])
	return ",".join(parts)


func _process(delta: float) -> void:
	ManChung.tick_toast(_toast, delta)
