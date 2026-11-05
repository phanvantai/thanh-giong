class_name StoryViewer
extends Control
## Tranh truyện toàn màn (docs/05 §4.13; 03 §1.3; 05 §7.1 bước 1) + lời kết gặp Âu Cơ (story 006 AC2). Dữ liệu: TranhTruyen
## (`assets/data/truyen.json`). Mỗi thẻ: tên tranh, tranh 256 × 192 ở giữa (chưa có hình — họa sĩ vẽ sau — thì thẻ chữ: tờ giấy có tên
## tranh), nhãn nguồn của chính tranh đó ở góc dưới phải (*Tương truyền* / *Sáng tạo của game*...; bản dev: chữ đỏ *Bản nháp* nếu
## `chua_doi_chieu`), lời dưới 12 px. **Chạm để sang** (lọc TapGuard như thẻ kỹ năng: ngón đặt sau lúc thẻ hiện + GUARD_S, chạm ngắn,
## không kéo — một cú chạm "Về Làng" / cú kéo né không lật tranh); nút **Bỏ qua** góc trên phải bỏ cả chuỗi. Thẻ lời kết (`ket`):
## tên, hình (nếu có), lời của luồng R, lời cảm ơn + ghi công (chuoi.csv `ui.ket.*`), nút "Về Làng".
## Hiển thị thôi: báo `seen(id)` khi rời một thẻ (chạm sang / Bỏ qua — cả các thẻ còn lại) — main.gd ghi `tranh_da_xem`; `finished` khi hết.
## Kịch bản / bàn phím: `advance(true)` / `skip()` (main.gd `nut Tiếp` / `nut Bỏ qua`; Enter / Space sang, Esc bỏ qua).
##
## Ví dụ (main.gd):
##   var v := StoryViewer.new(); v.ids = TranhTruyen.chain(Profile.data(), "khoi_dong"); v.safe_top = _safe_top
##   v.seen.connect(...); v.finished.connect(...); add_child(v)

signal seen(id: String)
signal card_shown(id: String)
signal finished(skipped: bool)

const PIC := Vector2(256, 192)
const GUARD_S := 0.35              # chống chạm nhầm sau khi thẻ hiện (lần chạm lật thẻ trước / nút Về Làng không lật luôn thẻ sau)

var ids: PackedStringArray = PackedStringArray()
var safe_top: float = 0.0
var replay: bool = false           # xem lại từ Thư Tịch: nút cuối "Quay lại" thay "Về Làng"

var _index: int = -1
var _clock: float = 0.0
var _ready_at: float = 0.0
var _tap := TapGuard.new()
var _card: Control
var _next: Button
var _skip: Button
var _done: bool = false


func _ready() -> void:
	name = "TranhTruyen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	var bg := ColorRect.new()
	bg.name = "Nen"
	bg.color = UiKit.MUC
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_next = Button.new()
	_next.name = "NutTiep"
	_next.flat = true
	_next.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		_next.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_next.tooltip_text = UiKit.tr_or("ui.tranh.tiep", "Tiếp")
	_next.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_next.pressed.connect(_on_next_pressed)
	add_child(_next)
	var vp := UiKit.view_size(self)
	_skip = UiKit.button(UiKit.tr_or("ui.tranh.bo_qua", "Bỏ qua"), Vector2(72, 36))
	_skip.name = "NutBoQua"
	_skip.position = Vector2(vp.x - 76.0, safe_top + 4.0)
	_skip.pressed.connect(func() -> void:
		if _clock < _ready_at - GUARD_S + 0.15:
			return   # chạm từ màn trước còn đè (nhấc ngón ngay khung đầu)
		UiKit.ui_sound(self)
		skip())
	add_child(_skip)
	if ids.is_empty():
		_finish.call_deferred(false)
		return
	_show(0)


func _process(delta: float) -> void:
	_clock += delta
	if _leave_left >= 0:
		_leave_left -= 1
		if _leave_left < 0:
			advance(true)


func _input(ev: InputEvent) -> void:
	if visible:
		_tap.feed(ev, _clock)


func _unhandled_input(ev: InputEvent) -> void:
	if _done or ev.is_echo():
		return
	if ev.is_action_pressed("ui_accept"):
		advance(true)
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("ui_cancel"):
		skip()
		get_viewport().set_input_as_handled()


## Tranh truyện nhận chạm giữ lâu hơn thẻ kỹ năng (≤ TAP_HOLD_S thay 0,3 s): ở đây không có cú né nào cần lọc — chỉ cần bỏ cú chạm của màn
## trước (`_ready_at`) và cú kéo. Duyệt RC 30/10 N4: cú chạm "Chạm để tiếp" đầu tiên ở t1 (~2 s sau khi hiện) bị bỏ — khung đầu của lượt
## mở app nặng (nạp tranh, nhạc) nên lúc đặt / nhấc ngón cách nhau > 0,3 s theo đồng hồ khung dù ngón chạm nhanh.
const TAP_HOLD_S := 1.0


func _on_next_pressed() -> void:
	var why := _tap.reject_reason(_ready_at, _clock, TAP_HOLD_S)
	if why != "":
		if OS.is_debug_build():
			print("TRANH: bỏ chạm (%s) lúc %.2f s, mốc %.2f s" % [why, _clock, _ready_at])
		return
	UiKit.ui_sound(self, "sfx_ui_cham")
	if _index + 1 >= ids.size() and not _done and _clock >= _ready_at:
		_leave_visibly()
		return
	advance()


## Chạm (ngón thật) ở thẻ cuối: báo đã nhận NGAY (thẻ mờ, "Chạm để tiếp" đổi "…") rồi mới `finished` sau LEAVE_FRAMES khung — màn sau (vd.
## t1 → phòng 0) có thể nạp vài giây ở luồng chính; trước đây thẻ đứng nguyên, người chơi tưởng chạm bị bỏ (duyệt RC 30/10 N4: "cú chạm đầu
## ở t1 bị bỏ" — log Pixel 3: chạm ĐÃ nhận lúc 2,2 s, phòng 0 hiện 3 s sau). Kịch bản / phím (`advance(true)`) đi thẳng như cũ.
const LEAVE_FRAMES := 2
var _leave_left: int = -1


func _leave_visibly() -> void:
	if _card != null and is_instance_valid(_card):
		_card.modulate = Color(1, 1, 1, 0.45)
		var hint := _card.find_child("GoiYCham", true, false) as Label
		if hint != null:
			hint.text = "…"
	_skip.visible = false
	_leave_left = LEAVE_FRAMES


## Đang rời thẻ cuối (đã nhận chạm, chờ vẽ phản hồi) — test.
func is_leaving() -> bool:
	return _leave_left >= 0


## Sang thẻ sau (thẻ cuối → `finished(false)`). `force`: kịch bản / phím — bỏ qua lọc chạm và mốc chống chạm nhầm.
func advance(force: bool = false) -> bool:
	if _done or _index < 0:
		return false
	if not force and _clock < _ready_at:
		return false
	seen.emit(ids[_index])
	if _index + 1 >= ids.size():
		_finish(false)
	else:
		_show(_index + 1)
	return true


## Bỏ qua cả chuỗi: mọi thẻ còn lại (kể cả thẻ đang xem) tính là đã xem — chỉ hiện lần đầu (03 §1.3).
func skip() -> void:
	if _done:
		return
	for i in range(maxi(0, _index), ids.size()):
		seen.emit(ids[i])
	_finish(true)


func _finish(skipped: bool) -> void:
	if _done:
		return
	_done = true
	finished.emit(skipped)


func current_id() -> String:
	return ids[_index] if _index >= 0 and _index < ids.size() else ""


## `kiem man_hinh`: "ket" ở thẻ lời kết, còn lại "tranh".
func screen_name() -> String:
	return "ket" if TranhTruyen.is_ending(current_id()) else "tranh"


## `kiem tranh`: "<id>:<i>/<n>,nhan=<nhãn|->,hinh=co|khong" — vd. "t5_cay_quy:1/1,nhan=chua_doi_chieu,hinh=khong".
func state_text() -> String:
	var id := current_id()
	if id == "":
		return "-"
	var e := TranhTruyen.entry(id)
	var nhan: Variant = e.get("nhan")
	return "%s:%d/%d,nhan=%s,hinh=%s" % [id, _index + 1, ids.size(), "-" if nhan == null else str(nhan),
		"co" if TranhTruyen.image_path(e) != "" else "khong"]


## Kịch bản `nut <chữ>` trúng một nút của màn này: làm đúng việc của nút, bỏ lọc chạm (như `CardPick.choose(i, true)`). false nếu
## không phải nút của màn.
func press(b: Button) -> bool:
	if b == null or not is_ancestor_of(b):
		return false
	if b == _skip:
		skip()
	else:
		advance(true)
	return true


func next_button() -> Button:
	return _next


func skip_button() -> Button:
	return _skip


## Giây còn lại của chống chạm nhầm (test / kịch bản).
func time_until_ready() -> float:
	return maxf(0.0, _ready_at - _clock)


func tap_guard() -> TapGuard:
	return _tap


func clock() -> float:
	return _clock


# --- Dựng thẻ ----------------------------------------------------------------------------------------------------

func _show(i: int) -> void:
	_index = i
	_ready_at = _clock + GUARD_S
	if _card != null and is_instance_valid(_card):
		remove_child(_card)
		_card.queue_free()
	var id := ids[i]
	var e := TranhTruyen.entry(id)
	_card = _build_ending(e) if TranhTruyen.is_ending(id) else _build_picture(e)
	add_child(_card)
	move_child(_card, _skip.get_index())   # trên lớp chạm (chỉ nút của thẻ nhận chạm), dưới nút Bỏ qua
	_skip.visible = not TranhTruyen.is_ending(id)
	card_shown.emit(id)


func _column(vp: Vector2) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.name = "The"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	col.position = Vector2(roundf((vp.x - PIC.x) / 2.0), safe_top + 44.0)
	col.size = Vector2(PIC.x, vp.y - safe_top - 44.0 - 24.0)
	return col


func _build_picture(e: Dictionary) -> Control:
	var vp := UiKit.view_size(self)
	var root := Control.new()
	root.name = "Tranh_" + str(e.get("id", ""))
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := _column(vp)
	root.add_child(col)
	var name_text := ThuTich.text(e.get("ten"))
	var tex_path := TranhTruyen.image_path(e)
	var title := UiKit.label(name_text, 16, UiKit.GIAY, true)
	title.name = "TenTranh"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size = Vector2(PIC.x, 0)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	col.add_child(_picture_box(tex_path, name_text))
	var tag := _label_tag(e.get("nhan"))
	if tag != null:
		col.add_child(tag)
	var cap := UiKit.label(ThuTich.text(e.get("loi")), 12, UiKit.GIAY)
	cap.name = "LoiTranh"
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.custom_minimum_size = Vector2(PIC.x, 0)
	col.add_child(cap)
	root.add_child(_footer(vp))
	return root


## Khung tranh 256 × 192: hình (HD ×4) hoặc — chưa có hình — tờ giấy ghi tên tranh (thẻ chữ).
func _picture_box(tex_path: String, name_text: String) -> Control:
	var holder := Control.new()
	holder.name = "KhungTranh"
	holder.custom_minimum_size = PIC
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.GIAY_TOI
	sb.border_color = UiKit.CHU_LAN
	sb.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", sb)
	frame.position = Vector2(-2, -2)
	frame.size = PIC + Vector2(4, 4)
	holder.add_child(frame)
	if tex_path != "":
		var r := UiKit.icon_rect(load(tex_path) as Texture2D, PIC)
		r.name = "HinhTranh"
		r.stretch_mode = TextureRect.STRETCH_SCALE
		holder.add_child(r)
	else:
		var l := UiKit.label(name_text, 24, UiKit.CHU_LAN, true)
		l.name = "TheChu"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector2(12, 12)
		l.size = PIC - Vector2(24, 24)
		holder.add_child(l)
	return holder


## Nhãn nguồn của chính tranh (03 §1.2), góc dưới phải tranh. `chua_doi_chieu`: bản dev chữ đỏ "Bản nháp", release không hiện.
func _label_tag(nhan: Variant) -> Control:
	var text := ThuTich.label_text(nhan)
	if text == "":
		return null
	var draft := str(nhan) == "chua_doi_chieu"
	var l := UiKit.label(text, 8 if not draft else 10, UiKit.SON if draft else UiKit.GIAY_TOI, true)
	l.name = "BanNhap" if draft else "NhanNguon"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.custom_minimum_size = Vector2(PIC.x, 0)
	return l


func _footer(vp: Vector2) -> Control:
	var foot := HBoxContainer.new()
	foot.name = "Chan"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.position = Vector2(8, vp.y - 22.0)
	foot.size = Vector2(vp.x - 16.0, 16)
	var hint := UiKit.label(UiKit.tr_or("ui.tranh.cham_de_tiep", "Chạm để tiếp"), 8, UiKit.CHU_LAN)
	hint.name = "GoiYCham"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(hint)
	if ids.size() > 1:
		var n := UiKit.label("%d/%d" % [_index + 1, ids.size()], 8, UiKit.CHU_LAN, true)
		n.name = "SoTranh"
		foot.add_child(n)
	return foot


## Lời kết (gặp Âu Cơ; `ket_2` sau chương 4, bản 1.1): tên + hình (nếu có) + lời của luồng R (khóa `ket` / `ket_2` truyen.json) + cảm ơn
## (khóa `khoa_cam_on` của mục, mặc định `ui.ket.cam_on`) + ghi công + nút cuối.
func _build_ending(e: Dictionary) -> Control:
	var vp := UiKit.view_size(self)
	var root := Control.new()
	root.name = "LoiKet"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := _column(vp)
	col.add_theme_constant_override("separation", 5)
	root.add_child(col)
	var ten := ThuTich.text(e.get("ten"))
	var title := UiKit.label(ten if ten != "" else UiKit.tr_or("ui.ket.tieu_de", "Lời kết"), 16, UiKit.NGHE, true)
	title.name = "TenTranh"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size = Vector2(PIC.x, 0)
	col.add_child(title)
	var tex_path := TranhTruyen.image_path(e)
	if tex_path != "":
		col.add_child(_picture_box(tex_path, ten))
	var tag := _label_tag(e.get("nhan"))
	if tag != null:
		col.add_child(tag)
	var body := ThuTich.text(e.get("loi"))
	if body != "":
		var cap := UiKit.label(body, 12, UiKit.GIAY)
		cap.name = "LoiTranh"
		cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cap.custom_minimum_size = Vector2(PIC.x, 0)
		col.add_child(cap)
	var thanks_key := str(e.get("khoa_cam_on", "ui.ket.cam_on"))
	var thanks := UiKit.label(UiKit.tr_or(thanks_key, UiKit.tr_or("ui.ket.cam_on", "Cảm ơn bạn đã cùng Long Quân trừ yêu.")), 12,
		UiKit.NGHE_NHAT, true)
	thanks.name = "CamOn"
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thanks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	thanks.custom_minimum_size = Vector2(PIC.x, 0)
	col.add_child(thanks)
	var credits := UiKit.label(UiKit.tr_or("ui.ket.ghi_cong", "Lạc Long Quân: Trừ Yêu"), 8, UiKit.GIAY_TOI)
	credits.name = "GhiCong"
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits.custom_minimum_size = Vector2(PIC.x, 0)
	col.add_child(credits)
	var last_key := "ui.thu_tich.dong" if replay else "ui.ket_qua.ve_lang"
	var btn := UiKit.button(UiKit.tr_or(last_key, "Đóng" if replay else "Về Làng"), Vector2(140, 36))
	btn.name = "NutVeLang"
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func() -> void:
		if _clock < _ready_at:
			return
		UiKit.ui_sound(self)
		advance(true))
	col.add_child(btn)
	return root
