class_name Forge
extends Control
## Lò Đúc (docs/05 §4.10, 04 §4, 02 §6). Story 004 phần 2.
## Nền chung `ui/man/man_nen.png`; trên: nút quay lại + tiêu đề + vỏ sò. Nửa trên: `ui/man/lo_duc_nen.png` (304 × 280 logic) ngay dưới dải
## trên, lửa nồi nấu `vat_the/lua.png` × 1,8 nhấp 8 fps tại `lua_px`. Dưới: 4 thẻ vũ khí `ui/man/lo_duc.png` (thuong / dang_chon / khoa,
## 64 × 84 logic; hình `ui/man/vu_khi_lon.png` trong `o_hinh_px`, tên + cấp trong `vung_chu_px`), bảng vũ khí đang chọn (hình lớn, cấp,
## mô tả, đặc tính cấp 3 / 5), nút **Nâng · giá** (tooltip "Nâng") hoặc **Mở** (vũ khí đủ điều kiện mở: miễn phí, 02 §6 "không bán").
## Thiếu vỏ sò: nút rung ngang 3 px, không trừ gì (05 §6). Luật ở `LoDuc` (src/meta/lo_duc.gd); màn chỉ gọi upgrade/unlock rồi
## `Profile.save()`. Cấp vũ khí vào lượt sau qua `Profile.run_profile()`.
##
## Ví dụ (main.gd):
##   var f := Forge.new(); f.safe_top = _safe_top; f.back_requested.connect(...); add_child(f)

signal back_requested

const NEN := "res://assets/ui/man/man_nen.png"
const LO := "res://assets/ui/man/lo_duc_nen.png"
const THE := "res://assets/ui/man/lo_duc.png"
const VK_LON := "res://assets/ui/man/vu_khi_lon.png"
const LUA := "res://assets/vat_the/lua.png"
const NUT_NHO := "res://assets/ui/nut_nho.png"
const K := 0.25
const CARD := Vector2(64, 84)
const BG := Vector2(304, 280)

var safe_top: float = 0.0
var selected: String = "lao_dong"

var _shells: Label
var _cards: Dictionary = {}              # id → {button, frame, img, lv}
var _big: TextureRect
var _name: Label
var _level: Label
var _desc: Label
var _cap3: Label
var _cap5: Label
var _action: Button
var _fire: TextureRect
var _t: float = 0.0
var _shake_left: float = 0.0
var _action_x: float = 0.0


func _ready() -> void:
	name = "LoDuc"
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
	_build_furnace(vp)
	_build_top(vp)
	var btn_y := vp.y - 48.0
	var panel_y := btn_y - 4.0 - 88.0
	var cards_y := panel_y - 4.0 - CARD.y
	_build_cards(vp, cards_y)
	_build_panel(vp, panel_y)
	_action = UiKit.button(UiKit.tr_or("ui.lo_duc.nang", "Nâng"), Vector2(180, 40))
	_action.name = "NutNang"
	_action.add_theme_font_size_override("font_size", 14)
	_action.position = Vector2(roundf((vp.x - 180.0) / 2.0), btn_y)
	_action.size = Vector2(180, 40)
	_action.pressed.connect(_on_action)
	add_child(_action)
	if LoDuc.level(Profile.data(), selected) <= 0:
		selected = "lao_dong"
	_refresh()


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
	var ic := UiKit.cell(NUT_NHO, 2)
	if ic != null:
		var r := UiKit.icon_rect(ic, Vector2(28, 28))
		r.position = Vector2(4, 4)
		back.add_child(r)
	back.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		back_requested.emit())
	add_child(back)
	var t := UiKit.label(UiKit.tr_or("ui.lang.lo_duc", "Lò Đúc"), 16, UiKit.GIAY, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(40, safe_top + 8)
	t.size = Vector2(vp.x - 80.0, 24)
	add_child(t)
	_shells = DrumTree._shell_chip(self, Vector2(vp.x - 4.0, safe_top + 10))


func _build_furnace(vp: Vector2) -> void:
	var tex := _tex(LO)
	if tex == null:
		return
	var root := Control.new()
	root.name = "LoNen"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.position = Vector2(roundf((vp.x - BG.x) / 2.0), safe_top + 44.0)
	root.size = BG
	add_child(root)
	root.add_child(UiKit.icon_rect(tex, BG))
	var lm := UiKit.meta_of(LO)
	var fire := UiKit.cell(LUA, 0)
	var spots: Array = lm.get("lua_px", [])
	if fire != null and not spots.is_empty():
		var fm := UiKit.meta_of(LUA)
		var sz := UiKit.cell_size(LUA) * 1.8
		var foot := Vector2(float(spots[0][0]), float(spots[0][1])) * K
		var chan: Array = fm.get("chan_px", [48, 136])
		var off := Vector2(float(chan[0]), float(chan[1])) * UiKit.ti_le(fm) * 1.8
		_fire = UiKit.icon_rect(fire, sz)
		_fire.name = "Lua"
		_fire.position = (foot - off).round()
		root.add_child(_fire)


# --- Thẻ vũ khí ----------------------------------------------------------------------------------------------

func _build_cards(vp: Vector2, y: float) -> void:
	var row := HBoxContainer.new()
	row.name = "HangVuKhi"
	row.add_theme_constant_override("separation", 2)
	var tm := UiKit.meta_of(THE)
	var o := _r2(tm.get("o_hinh_px", [28, 28, 200, 200]))
	var v := _r2(tm.get("vung_chu_px", [22, 240, 212, 74]))
	for id in Unlocks.WEAPONS:
		var b := Button.new()
		b.name = "The_" + id
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.custom_minimum_size = CARD
		b.tooltip_text = ChapterSelect.weapon_name(id)
		var frame := UiKit.icon_rect(null, CARD)
		b.add_child(frame)
		var img := UiKit.icon_rect(null, o.size * K)
		img.position = o.position * K
		b.add_child(img)
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", -3)
		# Ô chữ rộng gần hết thẻ (3 px mỗi bên) và tên hạ cỡ 8 → 6 px cho vừa: bản Anh "Bronze Crossbow" / "Bronze Javelin" dài hơn ô
		# 53 px của khung (tests/kiem_chu_man.gd: chữ tràn khỏi nút The_no_dong). Tên đủ cỡ 12 px nằm ở bảng dưới.
		box.position = Vector2(3.0, v.position.y * K)
		box.size = Vector2(CARD.x - 6.0, v.size.y * K)
		var nm_text := ChapterSelect.weapon_name(id)
		var nm := UiKit.label(nm_text, UiKit.fit_px(nm_text, 8, 6, CARD.x - 6.0), UiKit.GIAY, true)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(nm)
		var lv := UiKit.label("", 8, UiKit.GIAY_TOI)
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(lv)
		b.add_child(box)
		b.pressed.connect(select.bind(id))
		row.add_child(b)
		_cards[id] = {"button": b, "frame": frame, "img": img, "lv": lv}
	add_child(row)
	row.reset_size()
	row.position = Vector2(roundf((vp.x - row.size.x) / 2.0), y)


func _build_panel(vp: Vector2, y: float) -> void:
	var p := PanelContainer.new()
	p.name = "BangVuKhi"
	p.add_theme_stylebox_override("panel", UiKit.frame_style(UiKit.Frame.DONG))
	p.position = Vector2(6, y)
	p.size = Vector2(vp.x - 12.0, 88)
	add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	p.add_child(row)
	var cc := CenterContainer.new()
	row.add_child(cc)
	_big = UiKit.icon_rect(null, Vector2(64, 64))
	_big.name = "HinhLon"
	cc.add_child(_big)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	var w := vp.x - 12.0 - 16.0 - 64.0 - 6.0
	_name = UiKit.label("", 12, UiKit.MUC, true)
	box.add_child(_name)
	_level = UiKit.label("", 10, UiKit.CHU_CHAN, true)
	_level.name = "CapVuKhi"
	box.add_child(_level)
	for key: String in ["desc", "cap3", "cap5"]:
		var l := UiKit.label("", 8, UiKit.CHU_MO_TA)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(w, 0)
		box.add_child(l)
		match key:
			"desc": _desc = l
			"cap3": _cap3 = l
			"cap5": _cap5 = l


# --- Tương tác ---------------------------------------------------------------------------------------------

## Chọn thẻ vũ khí (chạm / kịch bản `nut <tên vũ khí>`).
func select(id: String) -> void:
	UiKit.ui_sound(self)
	selected = id
	_refresh()


func _on_action() -> void:
	var profile := Profile.data()
	match LoDuc.state(profile, selected):
		LoDuc.NO_SHELLS:
			UiKit.ui_sound(self)
			_shake_left = 0.3
			_action_x = _action.position.x
			return
		LoDuc.CAN_UPGRADE:
			if not LoDuc.upgrade(profile, selected):
				return
		LoDuc.CAN_UNLOCK:
			if not LoDuc.unlock(profile, selected):
				return
		_:
			return
	Profile.save()
	UiKit.ui_sound(self, "sfx_trong_danh")
	_refresh()


func _refresh() -> void:
	var profile := Profile.data()
	_shells.text = str(int(profile.get("vo_so", 0)))
	var big_order: Array = UiKit.meta_of(VK_LON).get("thu_tu", [])
	var the_order: Array = UiKit.meta_of(THE).get("thu_tu", ["thuong", "dang_chon", "khoa"])
	for id: String in _cards:
		var c: Dictionary = _cards[id]
		var lv := LoDuc.level(profile, id)
		var frame_name := "khoa" if lv <= 0 else ("dang_chon" if id == selected else "thuong")
		(c["frame"] as TextureRect).texture = UiKit.cell(THE, maxi(0, the_order.find(frame_name)))
		(c["img"] as TextureRect).texture = UiKit.cell(VK_LON, maxi(0, big_order.find(id + ("_mo" if lv > 0 else "_khoa"))))
		(c["lv"] as Label).text = UiKit.trf("ui.chon_chuong.cap", "Cấp %d", [lv]) if lv > 0 else "—"
		(c["button"] as Button).modulate = Color.WHITE if id == selected or lv > 0 else Color(0.8, 0.8, 0.8)
	var id := selected
	var lv := LoDuc.level(profile, id)
	var st := LoDuc.state(profile, id)
	_big.texture = UiKit.cell(VK_LON, maxi(0, big_order.find(id + ("_mo" if lv > 0 else "_khoa"))))
	_name.text = ChapterSelect.weapon_name(id)
	_desc.text = UiKit.tr_or("vk.%s.mo_ta" % id, "")
	if st == LoDuc.SOON:
		_level.text = UiKit.tr_or("ui.chon_chuong.sap_co", "Sắp có")
	elif lv <= 0:
		_level.text = UiKit.trf("ui.lo_duc.dieu_kien", "Thắng chương %d (Thường) để mở",
			[int(LoDuc.unlock_rule(id).get("thang_chuong", 1))])
	else:
		var pct := roundi(float(RulesData.get_default().weapon_meta.get("he_so_moi_cap", 0.08)) * 100.0)
		_level.text = UiKit.trf("ui.lo_duc.cap", "Cấp %d/%d · +%d%% sát thương mỗi cấp", [lv, LoDuc.max_level(id), pct])
	_cap3.text = UiKit.tr_or("vk.%s.cap3" % id, "")
	_cap5.text = UiKit.tr_or("vk.%s.cap5" % id, "")
	_cap3.modulate.a = 1.0 if lv >= 3 else 0.55
	_cap5.modulate.a = 1.0 if lv >= 5 else 0.55
	_action.disabled = false
	_action.modulate = Color.WHITE
	_action.add_theme_font_size_override("font_size", 14)
	match st:
		LoDuc.CAN_UPGRADE:
			_action.text = UiKit.trf("ui.lo_duc.nang_gia", "Nâng · %d", [LoDuc.next_cost(profile, id)])
			_action.tooltip_text = UiKit.tr_or("ui.lo_duc.nang", "Nâng")
		LoDuc.NO_SHELLS:
			# Duyệt RC 30/10 N12: "Nâng · 600" khi chỉ có 550 trông như bấm được. Nay mờ như nút tắt + nói rõ thiếu bao nhiêu (như Trang phục
			# "Cần 300 Ngọc"). Vẫn nhận chạm để rung ngang (05 §6) — không trừ gì.
			var cost := LoDuc.next_cost(profile, id)
			_action.text = UiKit.trf("ui.lo_duc.thieu_vo_so", "Cần %d vỏ sò · thiếu %d", [cost, maxi(0, cost - int(profile.get("vo_so", 0)))])
			_action.tooltip_text = UiKit.tr_or("ui.lo_duc.nang", "Nâng")
			_action.add_theme_font_size_override("font_size", 11)
			_action.modulate = Color(1, 1, 1, 0.55)
		LoDuc.CAN_UNLOCK:
			_action.text = UiKit.tr_or("ui.lo_duc.mo", "Mở")
			_action.tooltip_text = _action.text
		LoDuc.MAXED:
			_action.text = UiKit.tr_or("ui.lo_duc.toi_da", "Cấp tối đa")
			_action.tooltip_text = ""
			_action.disabled = true
		_:
			_action.text = UiKit.tr_or("ui.lo_duc.chua_mo", "Chưa mở")
			_action.tooltip_text = ""
			_action.disabled = true


func _process(delta: float) -> void:
	_t += delta
	if _fire != null and not Profile.reduced_motion():   # Giảm chuyển động: lửa lò đứng một khung
		var f := UiKit.cell(LUA, int(_t * 8.0) % 4)
		if f != null and _fire.texture != f:
			_fire.texture = f
	if _shake_left > 0.0:
		_shake_left -= delta
		_action.position.x = _action_x + (3.0 * sin(_t * TAU * 20.0) if _shake_left > 0.0 else 0.0)


## `kiem vk_chon`: "<id>:cap=<n>/<tối đa>,gia=<giá|->,trang_thai=<nang_duoc|thieu_so|toi_da|mo_duoc|khoa|sap_co>".
func selected_text() -> String:
	var p := Profile.data()
	var cost := LoDuc.next_cost(p, selected)
	var mx := LoDuc.max_level(selected) if RulesData.get_default().weapons.has(selected) else 0
	return "%s:cap=%d/%d,gia=%s,trang_thai=%s" % [selected, LoDuc.level(p, selected), mx, str(cost) if cost >= 0 else "-",
		LoDuc.state(p, selected)]


func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func _r2(a: Variant) -> Rect2:
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3])) if a is Array and (a as Array).size() >= 4 else Rect2()
