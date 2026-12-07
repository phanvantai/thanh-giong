class_name ChapterSelect
extends Control
## Chọn chương (docs/05 §4.3, §2). Story 004 phần 1.
## Nền chung màn meta `ui/man/man_nen.png` (×2, phủ 304 × 624 logic, căn giữa). Trên: nút quay lại (`ui/nut_nho.png › quay_lai`) +
## tiêu đề. Giữa: 3 thẻ chương `ui/man/chon_chuong.png` (160 × 240 logic; thẻ giữa 1×, hai bên 0,82× lệch ra mép) — vuốt ngang hoặc chạm
## thẻ bên để đổi; số chương trong ô mộc son (`o_so_px`), tên + "Xa nhất: phòng n" trong băng mực (`vung_chu_px`); dấu ✓ đã thắng
## Thường / Ác Mộng (`chon_chuong_phu.png`). Chương chưa mở: bản `_khoa` + "Thắng chương trước để mở" (02 §9: chương n+1 mở khi thắng
## chương n ở Thường). Chương đã mở theo luật mà chưa có nội dung (M2: chương 2–3): "Sắp có", nút VÀO tắt.
## Công tắc Thường / Ác Mộng chỉ hiện khi chương đã thắng Thường. Hàng vũ khí 4 ô (02 §6): đã mở có cấp và chọn được, chưa mở là bóng
## (`ui/man/vu_khi_lon.png › <id>_khoa`; chạm thì dòng mô tả nói điều kiện mở). Nút **VÀO** → `start_requested({chuong, do_kho, vu_khi})`.
##
## Thẻ = Unlocks.card_chapters() (chương có nội dung, lọc theo công tắc beta — docs/10 §11). Thẻ IV có hình riêng từ 1.1.0 (story 009:
## Giao Long trên bến sông Phong Châu, ô 4 của chon_chuong.png); bản 1.2: thẻ V dùng lại hình thẻ I nhuộm ấm (CARD_REUSE). Chương chưa có
## hàng trong chuong.json → không có thẻ.
##
## Ví dụ (main.gd):
##   var cs := ChapterSelect.new(); cs.safe_top = _safe_top; cs.choice = {"chuong": 1, "do_kho": "thuong", "vu_khi": "lao_dong"}
##   cs.start_requested.connect(func(c: Dictionary) -> void: ...); cs.back_requested.connect(...); add_child(cs)

signal start_requested(choice: Dictionary)
signal back_requested

const NEN := "res://assets/ui/man/man_nen.png"
const THE := "res://assets/ui/man/chon_chuong.png"
const THE_THEM := "res://assets/ui/man/chon_chuong_them.png"   # thẻ IV trở đi (1.1.0, story 009), cùng bố cục ô với THE
const PHU := "res://assets/ui/man/chon_chuong_phu.png"
const VK_NHO := "res://assets/ui/bieu_tuong_vu_khi.png"
const VK_LON := "res://assets/ui/man/vu_khi_lon.png"
const NUT_NHO := "res://assets/ui/nut_nho.png"
const K := 0.25
const CARD := Vector2(160, 240)
const SIDE_SCALE := 0.82
const SIDE_DX := 122.0                  # tâm thẻ bên cách tâm thẻ giữa (px logic) — thẻ bên lộ ≈ 1/3 ở màn 270
const SWIPE_PX := 24.0
const ROMAN: PackedStringArray = ["I", "II", "III", "IV", "V", "VI"]
## Có 4 hình thẻ: chuong_1..3 ở THE (3 cột), chuong_4 ở THE_THEM (vẽ riêng ở 1.1.0, story 009 — trước đó dùng lại thẻ rừng chương 3
## nhuộm chàm, docs/10 §4 #14); mỗi tờ hàng 0 mở, hàng 1 _khoa. Hình chọn theo SỐ CHƯƠNG, không theo vị trí thẻ. Chương sau dùng lại hình của chương có sẵn, nhuộm khác (bản 1.2, docs/11 §2 #11: Vũ Ninh ban ngày dùng lại thẻ biển
## chương 1, nhuộm ấm lửa binh đao). n → [ô gốc 0-based, màu nhuộm]. Số La Mã theo số chương (thẻ V cả khi 1.1 tắt).
const CARD_ART_COUNT := 4
const CARD_ART_MAIN := 3                 # số hình trong THE; hình thứ CARD_ART_MAIN trở đi ở THE_THEM
const CARD_REUSE := {5: [0, Color(1.0, 0.84, 0.66)]}
const SLOT := Vector2(44, 44)

var safe_top: float = 0.0
var choice: Dictionary = {"chuong": 5, "do_kho": "thuong", "vu_khi": "lao_dong"}

var _index: int = 0                     # chương đang ở giữa − 1
var _cards: Array[Button] = []
var _cards_root: Control
var _card_y: float = 0.0
var _drag_from: float = NAN
var _toggle_row: Control
var _toggle_btn: Button
var _weapon_buttons: Dictionary = {}    # id → Button
var _desc: Label
var _go: Button
var _tween: Tween


func _ready() -> void:
	name = "ChonChuong"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	var vp := UiKit.view_size(self)
	var fill := ColorRect.new()
	fill.color = UiKit.CHAM
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)
	var nen := _tex(NEN)
	if nen != null:
		var r := UiKit.icon_rect(nen, Vector2(304, 624))
		r.position = Vector2(roundf((vp.x - 304.0) / 2.0), roundf((vp.y - 624.0) / 2.0))
		add_child(r)
	choice = choice.duplicate()
	if Unlocks.chapter_state(Profile.data(), int(choice.get("chuong", 1))) != "mo":
		choice["chuong"] = 1
	_index = maxi(0, Unlocks.card_chapters().find(int(choice.get("chuong", 5))))
	_build_top(vp)
	_card_y = safe_top + 44.0 + roundf(maxf(0.0, vp.y - safe_top - 480.0) * 0.35)   # máy dài: dời khối xuống, bớt khoảng trống trên VÀO
	_build_cards(vp)
	var y := _card_y + CARD.y + 6.0
	_build_toggle(vp, y)
	y += 34.0
	_build_weapons(vp, y)
	_go = UiKit.button(UiKit.tr_or("ui.chon_chuong.vao", "VÀO"), Vector2(180, 40))
	_go.name = "NutVao"
	_go.add_theme_font_size_override("font_size", 14)
	_go.position = Vector2(roundf((vp.x - 180.0) / 2.0), vp.y - 52.0)
	_go.size = Vector2(180, 40)
	_go.pressed.connect(_on_go)
	add_child(_go)
	_refresh(false)


func _build_top(vp: Vector2) -> void:
	var back := Button.new()
	back.name = "NutQuayLai"
	back.flat = true
	back.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		back.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	back.tooltip_text = UiKit.tr_or("ui.chon_chuong.quay_lai", "Quay lại")
	back.position = Vector2(4, safe_top + 2)
	back.size = Vector2(36, 36)
	var ic := UiKit.cell(NUT_NHO, 2)       # quay_lai
	if ic != null:
		var r := UiKit.icon_rect(ic, Vector2(28, 28))
		r.position = Vector2(4, 4)
		back.add_child(r)
	back.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		back_requested.emit())
	add_child(back)
	var t := UiKit.label(UiKit.tr_or("ui.chon_chuong.tieu_de", "Chọn chương"), 16, UiKit.GIAY, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(40, safe_top + 8)
	t.size = Vector2(vp.x - 80.0, 24)
	add_child(t)


# --- Thẻ chương -------------------------------------------------------------------------------------------

func _build_cards(vp: Vector2) -> void:
	_cards_root = Control.new()
	_cards_root.name = "TheChuong"
	_cards_root.position = Vector2(0, _card_y)
	_cards_root.size = Vector2(vp.x, CARD.y)
	_cards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cards_root)
	var profile := Profile.data()
	var cards := Unlocks.card_chapters()
	for i in cards.size():
		var n: int = cards[i]
		var st := Unlocks.chapter_state(profile, n)
		var b := Button.new()
		b.name = "The_%d" % n
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		for s: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.tooltip_text = chapter_name(n)
		b.size = CARD
		b.pivot_offset = CARD / 2.0
		var art := n - 1
		var tint := Color.WHITE
		if CARD_REUSE.has(n) or art >= CARD_ART_COUNT:
			var reuse: Array = CARD_REUSE.get(n, [CARD_ART_COUNT - 1, Color.WHITE])
			art = int(reuse[0])
			tint = reuse[1]
		var cell := card_cell(art, st == "khoa")
		if cell != null:
			var art_rect := UiKit.icon_rect(cell, CARD)
			art_rect.name = "HinhThe"
			art_rect.self_modulate = tint
			b.add_child(art_rect)
		var meta := UiKit.meta_of(THE)
		var o := _r2(meta.get("o_so_px", [44, 44, 110, 106]))
		var num := UiKit.label(ROMAN[n - 1] if n - 1 < ROMAN.size() else str(n), 14, UiKit.GIAY, true)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.position = o.position * K
		num.size = o.size * K
		b.add_child(num)
		var v := _r2(meta.get("vung_chu_px", [26, 750, 588, 184]))
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 0)
		box.position = v.position * K
		box.size = v.size * K
		var nm := UiKit.label(chapter_name(n), 12, UiKit.GIAY, true)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(nm)
		var line := UiKit.label(_card_line(profile, n, st), 8, UiKit.SON_NHAT if st == "khoa" else UiKit.GIAY_TOI)
		line.name = "DongPhu"
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size = Vector2(v.size.x * K - 8.0, 0)
		box.add_child(line)
		b.add_child(box)
		var ticks := HBoxContainer.new()
		ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ticks.add_theme_constant_override("separation", -6)
		var phu := _tex(PHU)
		var pm: Dictionary = UiKit.meta_of(PHU).get("vung", {})
		if phu != null:
			if Unlocks.chapter_won(profile, n):
				ticks.add_child(_region(phu, _r2(pm.get("tick_thuong", [0, 120, 128, 128])), "Tick_thuong"))
			if Unlocks.nightmare_won(profile, n):
				ticks.add_child(_region(phu, _r2(pm.get("tick_ac_mong", [128, 120, 128, 128])), "Tick_ac_mong"))
		ticks.position = Vector2(CARD.x - 36.0, 4)
		b.add_child(ticks)
		b.pressed.connect(_on_card_pressed.bind(i))
		_cards_root.add_child(b)
		_cards.append(b)


func _card_line(profile: Dictionary, n: int, st: String) -> String:
	match st:
		"khoa":
			return UiKit.tr_or("ui.chon_chuong.khoa", "Thắng chương trước để mở")
		"sap_co":
			return UiKit.tr_or("ui.chon_chuong.sap_co", "Sắp có")
	var best := Unlocks.best_room(profile, n)
	if best <= 0:
		return UiKit.tr_or("ui.chon_chuong.chua_di", "Chưa đi lần nào")
	return UiKit.trf("ui.chon_chuong.ky_luc", "Xa nhất: phòng %d", [best])


func _layout_cards(animate: bool) -> void:
	var vp_x := UiKit.view_size(self).x
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if animate and is_inside_tree():
		_tween = create_tween().set_parallel(true)
	for i in _cards.size():
		var b := _cards[i]
		var d := i - _index
		var sc := 1.0 if d == 0 else SIDE_SCALE
		var cx := vp_x / 2.0 + float(d) * SIDE_DX
		var pos := Vector2(roundf(cx - CARD.x / 2.0), 0.0)
		var col := Color.WHITE if d == 0 else Color(0.7, 0.7, 0.7)
		b.visible = absi(d) <= 1
		b.z_index = 1 if d == 0 else 0
		if animate and _tween != null:
			_tween.tween_property(b, "position", pos, 0.18)
			_tween.tween_property(b, "scale", Vector2(sc, sc), 0.18)
			_tween.tween_property(b, "modulate", col, 0.18)
		else:
			b.position = pos
			b.scale = Vector2(sc, sc)
			b.modulate = col


func _on_card_pressed(i: int) -> void:
	if i == _index:
		return
	set_index(i)


## Đổi thẻ ở giữa (vuốt / chạm thẻ bên / kịch bản `nut <tên chương>`).
func set_index(i: int) -> void:
	var j := clampi(i, 0, Unlocks.chapter_count() - 1)
	if j == _index:
		return
	UiKit.ui_sound(self)
	_index = j
	if Unlocks.chapter_state(Profile.data(), j + 1) == "mo":
		choice["chuong"] = j + 1
	if not Unlocks.nightmare_available(Profile.data(), j + 1):
		choice["do_kho"] = "thuong"
	_refresh(true)


func _input(ev: InputEvent) -> void:
	# Vuốt bắt đầu trên một thẻ (Button nuốt sự kiện): theo dõi ở đây, đủ xa thì đổi thẻ và bỏ lượt chạm của nút.
	if ev is InputEventScreenDrag or ev is InputEventMouseMotion:
		return
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := ev as InputEventMouseButton
		var inside := Rect2(_cards_root.global_position, _cards_root.size).has_point(mb.position)
		if mb.pressed and inside:
			_drag_from = mb.position.x
		elif not mb.pressed and not is_nan(_drag_from):
			var dx := mb.position.x - _drag_from
			_drag_from = NAN
			if absf(dx) >= SWIPE_PX:
				set_index(_index + (1 if dx < 0.0 else -1))
				get_viewport().set_input_as_handled()


# --- Công tắc Thường / Ác Mộng ----------------------------------------------------------------------------

func _build_toggle(vp: Vector2, y: float) -> void:
	_toggle_row = HBoxContainer.new()
	_toggle_row.name = "CongTac"
	_toggle_row.add_theme_constant_override("separation", 6)
	_toggle_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var l1 := UiKit.label(Village.difficulty_name("thuong"), 10, UiKit.GIAY, true)
	l1.name = "Thuong"
	_toggle_row.add_child(l1)
	_toggle_btn = Button.new()
	_toggle_btn.name = "NutCongTac"
	_toggle_btn.flat = true
	_toggle_btn.focus_mode = Control.FOCUS_NONE
	for s: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		_toggle_btn.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	# Vùng chạm 90 × 36 (05 §1: nút ≥ 36 px), hình công tắc 90 × 30 giữa vùng (dời 3 px xuống; hàng dời 3 px lên — hình không đổi chỗ).
	_toggle_btn.custom_minimum_size = Vector2(90, 36)
	_toggle_btn.tooltip_text = Village.difficulty_name("ac_mong")
	_toggle_btn.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		choice["do_kho"] = "thuong" if str(choice.get("do_kho", "thuong")) == "ac_mong" else "ac_mong"
		_refresh(false))
	_toggle_row.add_child(_toggle_btn)
	var l2 := UiKit.label(Village.difficulty_name("ac_mong"), 10, UiKit.GIAY, true)
	l2.name = "AcMong"
	_toggle_row.add_child(l2)
	add_child(_toggle_row)
	_toggle_row.reset_size()
	_toggle_row.position = Vector2(roundf((vp.x - _toggle_row.size.x) / 2.0), y - 3.0)


# --- Hàng vũ khí ------------------------------------------------------------------------------------------

func _build_weapons(vp: Vector2, y: float) -> void:
	var row := HBoxContainer.new()
	row.name = "HangVuKhi"
	row.add_theme_constant_override("separation", 6)
	var profile := Profile.data()
	var small_order: Array = UiKit.meta_of(VK_NHO).get("thu_tu", [])
	var big_order: Array = UiKit.meta_of(VK_LON).get("thu_tu", [])
	if Unlocks.weapon_level(profile, str(choice.get("vu_khi", "lao_dong"))) <= 0:
		choice["vu_khi"] = "lao_dong"
	for id in Unlocks.WEAPONS:
		var lv := Unlocks.weapon_level(profile, id)
		var b := Button.new()
		b.name = "VuKhi_" + id
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = SLOT
		b.tooltip_text = weapon_name(id)
		var tex: Texture2D = null
		if lv > 0 and small_order.has(id):
			tex = UiKit.cell(VK_NHO, small_order.find(id))
		elif big_order.has(id + ("_mo" if lv > 0 else "_khoa")):
			tex = UiKit.cell(VK_LON, big_order.find(id + ("_mo" if lv > 0 else "_khoa")))
		if tex != null:
			var r := UiKit.icon_rect(tex, Vector2(34, 34))
			r.position = Vector2(5, 3)
			b.add_child(r)
		if lv > 0:
			var lvl := UiKit.label(str(lv), 8, UiKit.MUC, true)
			lvl.position = Vector2(34, 30)
			b.add_child(lvl)
		b.pressed.connect(_on_weapon.bind(id))
		row.add_child(b)
		_weapon_buttons[id] = b
	add_child(row)
	row.reset_size()
	row.position = Vector2(roundf((vp.x - row.size.x) / 2.0), y)
	_desc = UiKit.label("", 8, UiKit.GIAY)
	_desc.name = "MoTaVuKhi"
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.position = Vector2(12, y + SLOT.y + 4.0)
	_desc.size = Vector2(vp.x - 24.0, 0)
	add_child(_desc)


func _on_weapon(id: String) -> void:
	UiKit.ui_sound(self)
	var profile := Profile.data()
	if Unlocks.weapon_level(profile, id) <= 0:
		_desc.text = locked_weapon_hint(profile, id)
		return
	choice["vu_khi"] = id
	_refresh(false)


# --- Cập nhật -------------------------------------------------------------------------------------------

func _refresh(animate: bool) -> void:
	_layout_cards(animate)
	var profile := Profile.data()
	var n := _chuong_giua()
	var st := Unlocks.chapter_state(profile, n)
	_toggle_row.visible = st == "mo" and Unlocks.nightmare_available(profile, n)
	var nightmare := str(choice.get("do_kho", "thuong")) == "ac_mong"
	var pm: Dictionary = UiKit.meta_of(PHU).get("vung", {})
	for c in _toggle_btn.get_children():
		c.queue_free()
	var phu := _tex(PHU)
	if phu != null:
		var reg := _r2(pm.get("cong_tac_ac_mong" if nightmare else "cong_tac_thuong", [0, 0, 360, 120]))
		var r := _region(phu, reg, "CongTacHinh")
		r.position = Vector2(0, 3)
		_toggle_btn.add_child(r)
	(_toggle_row.get_node("Thuong") as Label).modulate = Color(1, 1, 1, 0.5 if nightmare else 1.0)
	(_toggle_row.get_node("AcMong") as Label).modulate = Color(1, 1, 1, 1.0 if nightmare else 0.5)
	var wid := str(choice.get("vu_khi", "lao_dong"))
	for id: String in _weapon_buttons:
		var b: Button = _weapon_buttons[id]
		var sel := id == wid
		var sb := UiKit.frame_style(UiKit.Frame.VANG if sel else UiKit.Frame.DONG)
		for s: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			b.add_theme_stylebox_override(s, sb)
		b.modulate = Color.WHITE if Unlocks.weapon_level(profile, id) > 0 else Color(0.75, 0.75, 0.75)
	var lv := Unlocks.weapon_level(profile, wid)
	_desc.text = "%s · %s — %s" % [weapon_name(wid), UiKit.trf("ui.chon_chuong.cap", "Cấp %d", [lv]),
		UiKit.tr_or("vk.%s.mo_ta" % wid, "")]
	_go.disabled = st != "mo"


func _on_go() -> void:
	if Unlocks.chapter_state(Profile.data(), _chuong_giua()) != "mo":
		return
	UiKit.ui_sound(self)
	var c := choice.duplicate()
	c["chuong"] = _chuong_giua()
	start_requested.emit(c)


## Lựa chọn hiện tại cho kịch bản `kiem lua_chon`: thẻ đang ở giữa + trạng thái (Unlocks.chapter_state), độ khó, vũ khí —
## "the=1:mo,do_kho=thuong,vu_khi=lao_dong"; thẻ chương 2 chưa mở: "the=2:khoa,...".
func choice_text() -> String:
	var n := _chuong_giua()
	return "the=%d:%s,do_kho=%s,vu_khi=%s" % [n, Unlocks.chapter_state(Profile.data(), n), str(choice.get("do_kho", "thuong")),
		str(choice.get("vu_khi", "lao_dong"))]


func centered_chapter() -> int:
	return _chuong_giua()


## Chương của thẻ đang ở giữa (thẻ theo Unlocks.card_chapters(): tính năng beta tắt có thể bỏ trống số, vd [1, 2, 3, 5]).
func _chuong_giua() -> int:
	var cards := Unlocks.card_chapters()
	return int(cards[clampi(_index, 0, cards.size() - 1)]) if not cards.is_empty() else 1


static func chapter_name(n: int) -> String:
	return UiKit.tr_or("ui.hud.chuong_%d" % n, UiKit.trf("ui.chuong.so", "Chương %d", [n]))


## Dòng mô tả khi chạm vũ khí chưa mở. Đã đủ điều kiện (LoDuc "mo_duoc") thì chỉ tới Lò Đúc — vũ khí mở bằng tay ở đó, miễn phí
## (story 009: người chơi thắng chương 1 mà không biết mở Nỏ ở đâu); chưa đủ thì nói điều kiện (Nỏ: thắng chương 1, Rìu: 2, Long Châu: 3 — 02 §6;
## fork Gióng: Long Châu mở khi xong thành tựu tt31 "Tre đằng ngà", không còn theo chương).
static func locked_weapon_hint(profile: Dictionary, id: String) -> String:
	if LoDuc.state(profile, id) == LoDuc.CAN_UNLOCK:
		return UiKit.trf("ui.chon_chuong.vk_mo_duoc", "%s · vào Lò Đúc ở Làng để mở", [weapon_name(id)])
	var c := LoDuc.unlock_rule(id)
	if c.has("thanh_tuu"):
		return UiKit.trf("ui.chon_chuong.vk_khoa_thanh_tuu", "%s · hoàn thành thành tựu “%s” để mở",
			[weapon_name(id), ThanhTuu.title(str(c.get("thanh_tuu", "")))])
	var n := int(c.get("thang_chuong", maxi(1, Unlocks.WEAPONS.find(id))))
	if str(c.get("do_kho", "thuong")) == "ac_mong":
		return UiKit.trf("ui.chon_chuong.vk_khoa_ac_mong", "%s · thắng chương %d (Ác Mộng) để mở", [weapon_name(id), n])
	return UiKit.trf("ui.chon_chuong.vk_khoa", "%s · thắng chương %d (Thường) để mở", [weapon_name(id), n])


## Ô hình thẻ thứ `art` (0-based theo chương: 0 = chương 1): 0–2 ở THE, 3 trở đi ở THE_THEM; `khoa` = hàng dưới (bản chưa mở).
static func card_cell(art: int, khoa: bool) -> Texture2D:
	if art < CARD_ART_MAIN:
		return UiKit.cell(THE, art + (CARD_ART_MAIN if khoa else 0))
	var cols := maxi(1, int(UiKit.meta_of(THE_THEM).get("cot", 1)))
	return UiKit.cell(THE_THEM, art - CARD_ART_MAIN + (cols if khoa else 0))


static func weapon_name(id: String) -> String:
	return UiKit.tr_or("vk.%s.ten" % id, id)


func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _region(sheet: Texture2D, region: Rect2, n: String) -> TextureRect:
	var at := AtlasTexture.new()
	at.atlas = sheet
	at.region = region
	var r := UiKit.icon_rect(at, region.size * K)
	r.name = n
	return r


static func _r2(a: Variant) -> Rect2:
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3])) if a is Array and (a as Array).size() >= 4 else Rect2()
