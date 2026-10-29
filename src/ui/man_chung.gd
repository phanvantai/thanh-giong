class_name ManChung
extends RefCounted
## Phần dựng chung của các màn meta story 007 (Thành tựu, Trang phục, Thử thách ngày, Rương ngày, Cài đặt — docs/05 §4.11, §4.12, §5):
## nền `ui/man/man_nen.png` trên lòng chàm, nút quay lại (con dấu `nut_nho › quay_lai`, tooltip "Quay lại" cho kịch bản), tiêu đề, chip tiền,
## dải thông báo, khung giấy dó (UiKit.frame_style). Cùng nét với Cửa hàng / Thư Tịch (story 004). Hàm tĩnh, không giữ trạng thái.
##
## Ví dụ:
##   ManChung.background(self); ManChung.back_button(self, safe_top, func(): back_requested.emit())
##   var chip := ManChung.money_chip(self, safe_top); ManChung.set_money(chip, Profile.data())

const NEN := "res://assets/ui/man/man_nen.png"
const NUT_NHO := "res://assets/ui/nut_nho.png"
const TIEN := "res://assets/ui/tien.png"
const TOP_H := 40.0


static func background(root: Control) -> void:
	var vp := UiKit.view_size(root)
	var fill := ColorRect.new()
	fill.name = "LongCham"
	fill.color = UiKit.CHAM
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)
	var nen := load(NEN) as Texture2D if ResourceLoader.exists(NEN) else null
	if nen != null:
		var r := UiKit.icon_rect(nen, Vector2(304, 624))
		r.name = "Nen"
		r.position = Vector2(roundf((vp.x - 304.0) / 2.0), roundf((vp.y - 624.0) / 2.0))
		root.add_child(r)


static func flat(b: Button) -> Button:
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	return b


static func back_button(root: Control, safe_top: float, on_back: Callable) -> Button:
	var back := flat(Button.new())
	back.name = "NutQuayLai"
	back.tooltip_text = UiKit.tr_or("ui.chon_chuong.quay_lai", "Quay lại")
	back.position = Vector2(4, safe_top + 2)
	back.size = Vector2(36, 36)
	var ic := UiKit.cell(NUT_NHO, 2)
	if ic != null:
		var r := UiKit.icon_rect(ic, Vector2(28, 28))
		r.position = Vector2(4, 4)
		back.add_child(r)
	back.pressed.connect(func() -> void:
		UiKit.ui_sound(root)
		on_back.call())
	root.add_child(back)
	return back


static func title(root: Control, text: String, safe_top: float) -> Label:
	var vp := UiKit.view_size(root)
	var t := UiKit.label(text, 16, UiKit.GIAY, true)
	t.name = "TieuDe"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(40, safe_top + 8)
	t.size = Vector2(vp.x - 80.0, 24)
	root.add_child(t)
	return t


## Chip vỏ sò + ngọc góc phải trên (như Làng). Trả chip; `set_money` cập nhật số.
static func money_chip(root: Control, safe_top: float, show_shells: bool = true) -> PanelContainer:
	var vp := UiKit.view_size(root)
	var chip := PanelContainer.new()
	chip.name = "ChipTien"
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
	for pair: Array in [[0, "VoSo"], [1, "NgocTrai"]]:
		if int(pair[0]) == 0 and not show_shells:
			continue
		var ic := UiKit.cell(TIEN, int(pair[0]))
		if ic != null:
			var cc := CenterContainer.new()
			cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cc.add_child(UiKit.icon_rect(ic, Vector2(14, 14)))
			row.add_child(cc)
		var l := UiKit.label("0", 10, UiKit.GIAY, true)
		l.name = str(pair[1])
		l.custom_minimum_size = Vector2(22, 0)
		row.add_child(l)
	root.add_child(chip)
	chip.reset_size()
	chip.position = Vector2(vp.x - 4.0 - chip.size.x, safe_top + 10)
	fit_title(root, chip)
	return chip


## Tiêu đề nằm giữa nút quay lại và chip tiền (chip hai loại tiền rộng ~ 110 px: tiêu đề dài như "Rương ngày" đè chip — ảnh Pixel 3
## 29/10): căn giữa trong khoảng trống, chữ không vừa thì hạ cỡ 16 → 12.
static func fit_title(root: Control, chip: Control) -> void:
	var t := root.get_node_or_null("TieuDe") as Label
	if t == null or chip == null:
		return
	var left := 40.0
	var right := chip.position.x - 4.0
	t.position.x = left
	t.size.x = maxf(40.0, right - left)
	for fs: int in [16, 14, 12]:
		t.add_theme_font_size_override("font_size", fs)
		if t.get_minimum_size().x <= t.size.x or fs == 12:
			break


static func set_money(chip: PanelContainer, profile: Dictionary) -> void:
	if chip == null:
		return
	var vs := chip.find_child("VoSo", true, false) as Label
	if vs != null:
		vs.text = str(int(profile.get("vo_so", 0)))
	var nt := chip.find_child("NgocTrai", true, false) as Label
	if nt != null:
		nt.text = str(int(profile.get("ngoc_trai", 0)))
	chip.reset_size()
	var vp := UiKit.view_size(chip)
	chip.position.x = vp.x - 4.0 - chip.size.x
	var root := chip.get_parent() as Control
	if root != null:
		fit_title(root, chip)


## Khung giấy dó (UiKit.Frame) với lề trong. `MOUSE_FILTER_PASS`: PanelContainer mặc định STOP nuốt cú kéo dọc trước khi tới ScrollContainer
## (Cài đặt: kéo nội dung lên không cuộn 6/6 lần trên Pixel 3 — duyệt RC 30/10 S1; nhóm Cài đặt cao, gần như mọi điểm chạm rơi vào khung).
static func card(variant: int, margin: Vector4 = Vector4(10, 8, 10, 8)) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb := UiKit.frame_style(variant).duplicate() as StyleBox
	sb.content_margin_left = margin.x
	sb.content_margin_top = margin.y
	sb.content_margin_right = margin.z
	sb.content_margin_bottom = margin.w
	p.add_theme_stylebox_override("panel", sb)
	return p


static func wrap_label(text: String, size: int, color: Color, width: float, is_bold: bool = false) -> Label:
	# Chống lẻ một chữ ở dòng cuối ("…vẫn có tác / dụng)", "…dành cho lượt / sau." — ảnh duyệt 32 màn 30/10) như mô tả thẻ kỹ năng;
	# CardPick.no_widow đo bằng phông thường nên chỉ áp cho nhãn không đậm.
	var l := UiKit.label(text if is_bold else CardPick.no_widow(text, size, width - 2.0), size, color, is_bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


## Dải thông báo (ẩn) — `show_toast` hiện 2 s; màn gọi `tick_toast(delta)` trong `_process`.
static func toast(root: Control) -> Label:
	var l := UiKit.label("", 10, UiKit.TRANG, true)
	l.name = "DaiThongBao"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.72)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	l.add_theme_stylebox_override("normal", sb)
	l.visible = false
	l.z_index = 5
	root.add_child(l)
	return l


static func show_toast(l: Label, text: String, y_frac: float = 0.82) -> void:
	var vp := UiKit.view_size(l)
	l.text = text
	l.visible = true
	l.custom_minimum_size = Vector2(vp.x - 40.0, 0)   # chữ tự xuống dòng: đặt bề ngang trước rồi mới co chiều cao (không thì hộp đen cao quá)
	l.size = Vector2(vp.x - 40.0, 0)
	l.reset_size()
	l.set_deferred("size", Vector2(vp.x - 40.0, 0))   # khung sau: chiều cao theo số dòng thật ở bề ngang đã đặt
	l.position = Vector2(20, roundf(vp.y * y_frac))
	l.set_meta("con", 2.0)


static func tick_toast(l: Label, delta: float) -> void:
	if l == null or not l.visible:
		return
	var left := float(l.get_meta("con", 0.0)) - delta
	l.set_meta("con", left)
	if left <= 0.0:
		l.visible = false


static func toast_text(l: Label) -> String:
	return l.text if l != null and l.visible else ""


## Cho cú kéo dọc bắt đầu trên khung / nút / thanh tiến độ trong danh sách cuộn tới được ScrollContainer (duyệt RC 30/10 S1): PanelContainer,
## nút, Control / ColorRect trần mặc định `MOUSE_FILTER_STOP` nuốt sự kiện → kéo từ đó không cuộn. Với PASS, ScrollContainer nhận cú kéo; quá vùng chết thì nút KHÔNG nhận
## chạm (Godot huỷ nhấn khi danh sách bắt đầu cuộn), chạm nhanh vẫn bấm như cũ. Gọi sau mỗi lần dựng / dựng lại nội dung cuộn.
## Ví dụ: `_build(); ManChung.drag_through(sc)`.
static func drag_through(root: Node) -> void:
	if root == null:
		return
	for n: Node in root.find_children("*", "Control", true, false):
		var c := n as Control
		if c.mouse_filter == Control.MOUSE_FILTER_STOP and not c is ScrollBar:
			c.mouse_filter = Control.MOUSE_FILTER_PASS


## Cuộn dọc từ dưới dải trên tới đáy màn (trừ `bottom` px).
static func scroll(root: Control, safe_top: float, bottom: float = 8.0) -> ScrollContainer:
	var vp := UiKit.view_size(root)
	var sc := ScrollContainer.new()
	sc.name = "Cuon"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.position = Vector2(6, safe_top + TOP_H + 4.0)
	sc.size = Vector2(vp.x - 12.0, vp.y - (safe_top + TOP_H + 4.0) - bottom)
	root.add_child(sc)
	return sc
