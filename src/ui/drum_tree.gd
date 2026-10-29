class_name DrumTree
extends Control
## Mặt Trống Đồng (docs/05 §4.9, 04 §3). Story 004 phần 2.
## Nền chung `ui/man/man_nen.png`; trên: nút quay lại + tiêu đề + vỏ sò đang có. Giữa: mặt trống `ui/man/mat_trong.png` 256 × 256 logic,
## 28 ô tại `khung_hinh.json › ui/man/mat_trong.png › o[id].tam_px` (ô vòng 4 thu nhỏ × r_px / 46). Mỗi ô vẽ `ui/man/mat_trong_o.png`:
## `phac_<id>` (chưa khắc) / `khac_<id>` (≥ cấp 1) + `cap_<n>` + `du_tien` (nhấp 2 Hz khi khắc được) / `dang_chon` / `khoa` (vòng chưa mở).
## Vòng chưa mở: phủ `ui/man/mat_trong_phu.png › vong_n_khoa`; đủ 28 ô: `mat_troi_sang`.
## Chạm ô → bảng dưới: tên, mô tả, cấp, giá, nút **Khắc** (khắc: hình `khac_` hiện dần 0,4 s + tiếng trống). Thiếu vỏ sò: nút vẫn bấm được,
## tiếng chạm + nút rung ngang 3 px (05 §6), không trừ gì. Vòng chưa mở: dòng điều kiện, nút tắt.
## Luật ở `MatTrong` (src/meta/mat_trong.gd); màn chỉ gọi `MatTrong.carve` rồi `Profile.save()`. Hiệu ứng ô vào lượt sau qua
## `Profile.run_profile()` (main.gd `_make_header`).
##
## Ví dụ (main.gd):
##   var d := DrumTree.new(); d.safe_top = _safe_top; d.back_requested.connect(...); add_child(d)

signal back_requested

const NEN := "res://assets/ui/man/man_nen.png"
const TRONG := "res://assets/ui/man/mat_trong.png"
const O := "res://assets/ui/man/mat_trong_o.png"
const PHU := "res://assets/ui/man/mat_trong_phu.png"
const NUT_NHO := "res://assets/ui/nut_nho.png"
const TIEN := "res://assets/ui/tien.png"
const K := 0.25
const DRUM := 256.0
const CELL_R_PX := 46.0
const HIT := 30.0                       # vùng chạm ô (px logic; ô vẽ 24 — 05 §4.9; ô cách nhau ≥ 40)
const CARVE_S := 0.4
const PANEL_H := 150.0

var safe_top: float = 0.0

var _drum: Control
var _cells: Dictionary = {}             # id → {root, base, cap, glow, sel, lock, button}
var _ring_locks: Dictionary = {}        # vòng → TextureRect
var _sun: TextureRect
var _selected: String = ""
var _shells: Label
var _name: Label
var _desc: Label
var _info: Label
var _carve: Button
var _t: float = 0.0
var _shake_left: float = 0.0


func _ready() -> void:
	name = "MatTrong"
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
	_build_top(vp)
	# Khối mặt trống + bảng (cao PANEL_H) căn giữa phần dưới dải trên; máy ngắn (270 × 480) thì bảng giãn tới đáy.
	var free_y := maxf(0.0, vp.y - safe_top - 50.0 - (DRUM + 6.0 + PANEL_H))
	var drum_y := safe_top + 42.0 + roundf(free_y / 2.0)
	_build_drum(vp, drum_y)
	_build_panel(vp, drum_y + DRUM + 6.0)
	_refresh()


# --- Dải trên --------------------------------------------------------------------------------------------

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
	var t := UiKit.label(UiKit.tr_or("ui.mat_trong.tieu_de", "Mặt Trống Đồng"), 16, UiKit.GIAY, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(40, safe_top + 8)
	t.size = Vector2(vp.x - 80.0, 24)
	add_child(t)
	_shells = _shell_chip(self, Vector2(vp.x - 4.0, safe_top + 10))


## Ô vỏ sò góc phải trên (dùng chung với Lò Đúc): biểu tượng `ui/tien.png › vo_so` + số; neo mép phải tại `right_top`.
static func _shell_chip(parent: Control, right_top: Vector2) -> Label:
	var chip := PanelContainer.new()
	chip.name = "VoSoChip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.MUC, 0.78)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 5
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	chip.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	var ic := UiKit.cell(TIEN, 0)
	if ic != null:
		var cc := CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.add_child(UiKit.icon_rect(ic, Vector2(14, 14)))
		row.add_child(cc)
	var l := UiKit.label("0", 10, UiKit.GIAY, true)
	l.name = "VoSo"
	l.custom_minimum_size = Vector2(28, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(l)
	parent.add_child(chip)
	chip.reset_size()
	chip.position = Vector2(right_top.x - chip.size.x, right_top.y)
	chip.resized.connect(func() -> void: chip.position.x = right_top.x - chip.size.x)
	return l


# --- Mặt trống ---------------------------------------------------------------------------------------------

func _build_drum(vp: Vector2, y: float) -> void:
	_drum = Control.new()
	_drum.name = "MatTrongDong"
	_drum.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drum.position = Vector2(roundf((vp.x - DRUM) / 2.0), y)
	_drum.size = Vector2(DRUM, DRUM)
	add_child(_drum)
	var tex := _tex(TRONG)
	if tex != null:
		_drum.add_child(UiKit.icon_rect(tex, Vector2(DRUM, DRUM)))
	var phu_order: Array = UiKit.meta_of(PHU).get("thu_tu", [])
	for n: int in [1, 2, 3, 4]:
		var c := UiKit.cell(PHU, phu_order.find("vong_%d_khoa" % n))
		if c != null:
			var r := UiKit.icon_rect(c, Vector2(DRUM, DRUM))
			r.name = "VongKhoa_%d" % n
			_drum.add_child(r)
			_ring_locks[n] = r
	var sun := UiKit.cell(PHU, phu_order.find("mat_troi_sang"))
	if sun != null:
		_sun = UiKit.icon_rect(sun, Vector2(DRUM, DRUM))
		_sun.name = "MatTroi"
		_drum.add_child(_sun)
	var cells: Dictionary = UiKit.meta_of(TRONG).get("o", {})
	for id in MatTrong.ids():
		var m: Dictionary = cells.get(id, {})
		if m.is_empty():
			continue
		var c := Vector2(float(m["tam_px"][0]), float(m["tam_px"][1])) * K
		var sc := float(m.get("r_px", CELL_R_PX)) / CELL_R_PX
		_build_cell(id, c, sc)


func _build_cell(id: String, center: Vector2, sc: float) -> void:
	var size := UiKit.cell_size(O) * sc
	var root := Control.new()
	root.name = "O_" + id
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.position = (center - size / 2.0).round()
	root.size = size
	_drum.add_child(root)
	var parts := {}
	for key: String in ["base", "cap", "lock", "glow", "sel"]:
		var r := UiKit.icon_rect(null, size)
		r.name = key
		root.add_child(r)
		parts[key] = r
	var hit := HIT * maxf(sc, 0.87)
	var b := Button.new()
	b.name = "Nut_" + id
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.tooltip_text = cell_name(id)
	b.position = (center - Vector2(hit, hit) / 2.0).round()
	b.size = Vector2(hit, hit)
	b.pressed.connect(select.bind(id))
	_drum.add_child(b)
	parts["root"] = root
	parts["button"] = b
	_cells[id] = parts


static func _frame(name_: String) -> Texture2D:
	var order: Array = UiKit.meta_of(O).get("thu_tu", [])
	var i := order.find(name_)
	return UiKit.cell(O, i) if i >= 0 else null


# --- Bảng dưới -------------------------------------------------------------------------------------------

func _build_panel(vp: Vector2, y: float) -> void:
	var p := PanelContainer.new()
	p.name = "BangO"
	p.add_theme_stylebox_override("panel", UiKit.frame_style(UiKit.Frame.DONG))
	p.position = Vector2(8, y)
	p.size = Vector2(vp.x - 16.0, clampf(vp.y - y - 8.0, 120.0, PANEL_H))
	add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	p.add_child(box)
	_name = UiKit.label("", 12, UiKit.MUC, true)
	_name.name = "TenO"
	box.add_child(_name)
	_desc = UiKit.label("", 10, UiKit.CHU_MO_TA)
	_desc.name = "MoTaO"
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(vp.x - 36.0, 0)
	box.add_child(_desc)
	_info = UiKit.label("", 10, UiKit.CHU_CHAN, true)
	_info.name = "CapGia"
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(vp.x - 36.0, 0)
	box.add_child(_info)
	var cc := CenterContainer.new()
	box.add_child(cc)
	_carve = UiKit.button(UiKit.tr_or("ui.mat_trong.khac", "Khắc"), Vector2(140, 40))
	_carve.name = "NutKhac"
	_carve.add_theme_font_size_override("font_size", 14)
	_carve.pressed.connect(_on_carve)
	cc.add_child(_carve)


# --- Tương tác ---------------------------------------------------------------------------------------------

## Chọn ô (chạm / kịch bản `nut <tên ô>`).
func select(id: String) -> void:
	if not _cells.has(id):
		return
	UiKit.ui_sound(self)
	_selected = id
	_refresh()


func _on_carve() -> void:
	if _selected == "":
		return
	var profile := Profile.data()
	if MatTrong.state(profile, _selected) == MatTrong.NO_SHELLS:
		UiKit.ui_sound(self)
		_shake_left = 0.3
		return
	if not MatTrong.carve(profile, _selected):
		return
	Profile.save()
	UiKit.ui_sound(self, "sfx_trong_danh")
	_refresh()
	var base: TextureRect = _cells[_selected]["base"]
	base.modulate.a = 0.0
	if is_inside_tree():
		create_tween().tween_property(base, "modulate:a", 1.0, CARVE_S)
	else:
		base.modulate.a = 1.0


func _refresh() -> void:
	var profile := Profile.data()
	_shells.text = str(int(profile.get("vo_so", 0)))
	for n: int in _ring_locks:
		(_ring_locks[n] as CanvasItem).visible = not MatTrong.ring_open(profile, n)
	if _sun != null:
		_sun.visible = MatTrong.complete(profile)
	for id: String in _cells:
		var parts: Dictionary = _cells[id]
		var lv := MatTrong.level(profile, id)
		var st := MatTrong.state(profile, id)
		(parts["base"] as TextureRect).texture = _frame(("khac_" if lv > 0 else "phac_") + id)
		(parts["cap"] as TextureRect).texture = _frame("cap_%d" % lv) if lv > 0 else null
		(parts["lock"] as TextureRect).texture = _frame("khoa") if st == MatTrong.LOCKED else null
		(parts["glow"] as TextureRect).texture = _frame("du_tien") if st == MatTrong.OK else null
		(parts["sel"] as TextureRect).texture = _frame("dang_chon") if id == _selected else null
	_refresh_panel(profile)


func _refresh_panel(profile: Dictionary) -> void:
	if _selected == "":
		_name.text = UiKit.tr_or("ui.mat_trong.tieu_de", "Mặt Trống Đồng")
		_desc.text = UiKit.tr_or("ui.mat_trong.goi_y", "Chạm một ô để xem. Khắc ô bằng vỏ sò; hiệu quả có từ lượt sau.")
		_info.text = ""
		_carve.visible = false
		return
	var id := _selected
	var lv := MatTrong.level(profile, id)
	var mx := MatTrong.max_level(id)
	var st := MatTrong.state(profile, id)
	_name.text = cell_name(id)
	_desc.text = UiKit.tr_or("mt.%s.mo_ta" % id, "")
	var line := UiKit.trf("ui.mat_trong.cap", "Cấp %d/%d", [lv, mx])
	match st:
		MatTrong.LOCKED:
			var rule := MatTrong.ring_rule(MatTrong.ring_of(id))
			var prev := int(rule.get("vong_truoc", 1))
			line = UiKit.trf("ui.mat_trong.vong_khoa", "Vòng %d mở khi vòng %d đủ %d cấp (đang %d)", [MatTrong.ring_of(id), prev,
				int(rule.get("tong_cap", 0)), MatTrong.ring_total(profile, prev)])
		MatTrong.MAXED:
			line += " · " + UiKit.tr_or("ui.mat_trong.toi_da", "Đã khắc đủ")
		_:
			line += " · " + UiKit.trf("ui.mat_trong.gia", "Giá %d vỏ sò", [MatTrong.next_cost(profile, id)])
			if st == MatTrong.NO_SHELLS:
				line += " · " + UiKit.tr_or("ui.mat_trong.thieu", "Thiếu vỏ sò")
	_info.text = line
	_info.add_theme_color_override("font_color", UiKit.SON if st == MatTrong.NO_SHELLS or st == MatTrong.LOCKED else UiKit.CHU_CHAN)
	_carve.visible = true
	_carve.disabled = st == MatTrong.LOCKED or st == MatTrong.MAXED


func _process(delta: float) -> void:
	_t += delta
	# Giảm chuyển động (Cài đặt, story 007): ô gợi ý sáng đứng, không nhịp.
	var a := 0.85 if Profile.reduced_motion() else 0.55 + 0.45 * sin(_t * TAU * 2.0)
	for id: String in _cells:
		(_cells[id]["glow"] as CanvasItem).modulate.a = a
	if _shake_left > 0.0:
		_shake_left -= delta
		# Nút nằm giữa CenterContainer: tính lại chỗ giữa mỗi khung (vị trí lúc bấm có thể chưa được xếp).
		var base_x := roundf(((_carve.get_parent() as Control).size.x - _carve.size.x) / 2.0)
		_carve.position.x = base_x + (3.0 * sin(_t * TAU * 20.0) if _shake_left > 0.0 else 0.0)


# --- Kịch bản -----------------------------------------------------------------------------------------------

## `kiem o_chon`: "<id>:cap=<n>/<tối đa>,gia=<giá|->,trang_thai=<du_tien|thieu_so|khoa|toi_da>"; "-" khi chưa chọn ô.
func selected_text() -> String:
	if _selected == "":
		return "-"
	var p := Profile.data()
	var cost := MatTrong.next_cost(p, _selected)
	return "%s:cap=%d/%d,gia=%s,trang_thai=%s" % [_selected, MatTrong.level(p, _selected), MatTrong.max_level(_selected),
		str(cost) if cost >= 0 else "-", MatTrong.state(p, _selected)]


static func cell_name(id: String) -> String:
	return UiKit.tr_or("mt.%s.ten" % id, id)


func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null
