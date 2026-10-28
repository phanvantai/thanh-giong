class_name MarketPick
extends Control
## Bảng Chợ phiên — phòng 11 (docs/05 §4.6, 02 §1.3, 04 §3 Bạn Chài / Chợ Lớn) theo phong cách Khắc gỗ & Mực như Miếu / chọn thẻ:
## phòng tối mực dưới xà HUD, dải tiêu đề "Chợ phiên", Ông Lão Chài (`nhan_vat/ong_lao_chai.png` ô "ngoi") + một câu thoại trong khung
## giấy (8 câu xoay vòng theo số lượt đã chơi, có câu tục ngữ — `ui.cho.thoai_1..8`), dòng "Đang có N vỏ sò", rồi 3–4 hàng món (giấy in:
## biểu tượng, tên, mô tả, giá + ốc tiền). Món đã mua: đóng triện "Đã mua", tắt. Thiếu sò: tắt + mờ, giá đỏ son, ghi "Thiếu N sò". Dưới
## cùng nút "Đi tiếp".
## Mọi lựa chọn → `rc.submit_decision("market", id | "leave")` (cùng đường phím / kịch bản `mua` / bot → bản ghi phát lại giữ nguyên).
## Mua xong World mở lại Chợ (sự kiện decision_needed mới) → bảng dựng lại với số sò mới; món "Kỹ năng Quý" mở màn chọn 2 thẻ Quý rồi
## quay lại Chợ. Chống chạm nhầm như thẻ (TapGuard, 0,3 s sau khi bảng hiện xong). Tự đóng khi World không còn chờ Chợ.

const SHOW_TIME := 0.12                  # bảng trượt + hiện
const GUARD_TIME := 0.3
const REFRESH_GUARD := 0.25              # dựng lại sau khi mua: đủ để một cú chạm đúp không mua luôn món kế
const TAP_GUARD := CardPick.TAP_GUARD
const ROW_SIZE := Vector2(238, 50)
const ROW_GAP := 6.0
const LEAVE_SIZE := Vector2(180, 44)
const PORTRAIT := 56.0
const FISHER_TEX := "res://assets/nhan_vat/ong_lao_chai.png"
const COIN_TEX := "res://assets/ui/tien.png"
const LINES := 8

var rc: RunController
var top_inset: float = 44.0              # như CardPick: lớp tối không phủ xà HUD
var _dim: ColorRect
var _title: Label
var _title_bg: Control
var _body: Control                       # mọi thứ dựng theo lần mở (xóa khi dựng lại)
var _rows: Array[Button] = []
var _values: PackedStringArray = PackedStringArray()
var _leave: Button
var _quote: Label
var _ready_at: float = 0.0
var _clock: float = 0.0
var _tap := TapGuard.new()


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _title != null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.color = Color(UiKit.MUC * 0.5, CardPick.DIM)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_title_bg = CardPick.title_panel()
	add_child(_title_bg)
	_title = UiKit.label(UiKit.tr_or("ui.cho.tieu_de", "Chợ phiên"), 20, UiKit.GIAY, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_title)
	visible = false


func _process(delta: float) -> void:
	_clock += delta
	if not visible:
		return
	if rc == null or rc.world == null or not (rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.MARKET):
		close()


## Mở / dựng lại bảng theo `options` (id món còn mua được + "leave"). Giá, đã mua, đủ sò đọc từ Market.stall (chỉ đọc).
func open(options: Variant) -> void:
	_ensure_built()
	var refresh := visible
	_clear_body()
	var opts := PackedStringArray(options) if options != null else PackedStringArray([Market.LEAVE])
	var w := rc.world if rc != null else null
	var vp := UiKit.view_size(self)
	_dim.offset_top = top_inset
	_body = Control.new()
	_body.name = "Than"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_body)
	var items: Array[Dictionary] = Market.stall(w) if w != null else []
	var n := items.size()
	var block_h := 24.0 + 8.0 + PORTRAIT + 6.0 + 14.0 + 6.0 + n * (ROW_SIZE.y + ROW_GAP) - ROW_GAP + 12.0 + LEAVE_SIZE.y
	var avail := vp.y - top_inset
	var y := roundf(top_inset + maxf(8.0, (avail - block_h) / 2.0))
	# Tiêu đề
	var tw := 150.0
	_title_bg.position = Vector2(roundf((vp.x - tw) / 2.0), y + 1.0)
	_title_bg.size = Vector2(tw, 24)
	_title.position = Vector2(0, y)
	_title.size = Vector2(vp.x, 24)
	y += 24.0 + 8.0
	# Ông Lão Chài + một câu thoại
	var x0 := roundf((vp.x - ROW_SIZE.x) / 2.0)
	var fisher := UiKit.cell(FISHER_TEX, 0)
	if fisher != null:
		var pr := UiKit.icon_rect(fisher, Vector2(PORTRAIT, PORTRAIT))
		pr.name = "OngLaoChai"
		pr.position = Vector2(x0 - 2.0, y)
		_body.add_child(pr)
	var bub := Panel.new()
	bub.name = "Thoai"
	bub.add_theme_stylebox_override("panel", UiKit.frame_style(UiKit.Frame.DONG))
	bub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bub.position = Vector2(x0 + PORTRAIT + 2.0, y + 2.0)
	bub.size = Vector2(ROW_SIZE.x - PORTRAIT - 2.0, PORTRAIT - 4.0)
	_body.add_child(bub)
	var who := UiKit.label(UiKit.tr_or("ui.cho.ong_lao", "Ông Lão Chài").to_upper(), 6, UiKit.SON, true)
	who.position = Vector2(9, 8)
	bub.add_child(who)
	_quote = UiKit.label(fisher_line(_line_index(w)), 8, UiKit.CHU_MO_TA)
	_quote.name = "Cau"
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.position = Vector2(9, 17)
	_quote.size = Vector2(bub.size.x - 16.0, bub.size.y - 20.0)
	_quote.clip_text = true
	bub.add_child(_quote)
	y += PORTRAIT + 6.0
	# Đang có N vỏ sò
	var shells := w.state.shells if w != null else 0
	var have := UiKit.label(UiKit.trf("ui.cho.dang_co", "Đang có %d vỏ sò", [shells]), 9, UiKit.NGHE, true)
	have.name = "DangCo"
	have.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	have.position = Vector2(0, y)
	have.size = Vector2(vp.x, 14)
	_body.add_child(have)
	y += 14.0 + 6.0
	# Các món
	for it in items:
		var id := str(it["id"])
		var row := _make_row(it, w, opts.has(id))
		row.position = Vector2(x0, y)
		_body.add_child(row)
		if not row.disabled:
			row.pressed.connect(func() -> void:
				if tap_ok():
					choose_value(id))
			_rows.append(row)
			_values.append(id)
		y += ROW_SIZE.y + ROW_GAP
	y += 12.0 - ROW_GAP
	_leave = UiKit.button(UiKit.tr_or("ui.cho.di_tiep", "Đi tiếp"), LEAVE_SIZE)
	_leave.name = "DiTiep"
	_leave.size = LEAVE_SIZE
	_leave.position = Vector2(roundf((vp.x - LEAVE_SIZE.x) / 2.0), y)
	_leave.add_theme_font_size_override("font_size", 12)
	_leave.pressed.connect(func() -> void:
		if tap_ok():
			choose_value(Market.LEAVE))
	_body.add_child(_leave)
	_rows.append(_leave)
	_values.append(Market.LEAVE)
	if is_inside_tree() and not refresh:
		_body.modulate.a = 0.0
		_body.position.y = 6.0
		var t := create_tween().set_parallel(true)
		t.tween_property(_body, "modulate:a", 1.0, SHOW_TIME)
		t.tween_property(_body, "position:y", 0.0, SHOW_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_ready_at = _clock + (REFRESH_GUARD if refresh else SHOW_TIME + GUARD_TIME)
	visible = true


## Một hàng món 238 × 50: khung giấy theo bậc (Quý chàm ngọc, Thần khí nghệ), biểu tượng 32, tên + mô tả, giá + ốc tiền bên phải.
## `buyable` = còn trong awaiting_options. Nút tắt khi đã mua hoặc thiếu sò (kịch bản `nut` không bấm được nút tắt).
func _make_row(it: Dictionary, w: World, buyable: bool) -> Button:
	var id := str(it["id"])
	var price := int(it["price"])
	var bought := bool(it["bought"])
	var afford := bool(it["can_buy"])
	var b := Button.new()
	b.name = "Mon_" + id
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = ROW_SIZE
	b.size = ROW_SIZE
	var frame: int = {"ky_nang_quy": UiKit.Frame.XANH_NGOC, Market.RELIC_ITEM: UiKit.Frame.VANG}.get(id, UiKit.Frame.DONG)
	var sb := UiKit.frame_style(frame)
	for st: String in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(st, sb)
	var sp := UiKit.frame_style(frame).duplicate() as StyleBox
	if sp is StyleBoxHD:
		(sp as StyleBoxHD).fill = UiKit.GIAY_TOI
	for st: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, sp)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var name_text := item_name(id, w, str(it.get("relic", "")))
	b.tooltip_text = name_text
	# biểu tượng
	var icon: Control = null
	match id:
		"ky_nang_quy":
			var wh := CardPick.element_wheel()
			wh.set_meta("lit", PackedStringArray(["kim", "thuy", "moc", "hoa", "tho"]))
			wh.size = Vector2(32, 32)
			icon = wh
		"hoi_mau":
			icon = UiKit.icon_rect(UiKit.skill_icon("heal"), Vector2(32, 32))
		"doi_the":
			icon = UiKit.icon_rect(UiKit.cell(CardPick.BUTTON_TEX, 2), Vector2(32, 24))
			icon.position.y = 4.0
		Market.RELIC_ITEM:
			var tex := UiKit.skill_icon(str(it.get("relic", "")))
			if tex != null:
				icon = UiKit.icon_rect(tex, Vector2(32, 32))
	if icon != null:
		icon.name = "Icon"
		icon.position += Vector2(8, 9)
		b.add_child(icon)
	var nl := UiKit.label(name_text, 10, UiKit.MUC, true)
	nl.name = "Ten"
	nl.position = Vector2(46, 7)
	nl.size = Vector2(130, 14)
	nl.clip_text = true
	b.add_child(nl)
	var dl := UiKit.label(item_desc(id, w, str(it.get("relic", ""))), 7, UiKit.CHU_MO_TA)
	dl.name = "MoTa"
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.position = Vector2(46, 22)
	dl.size = Vector2(134, 22)
	dl.clip_text = true
	b.add_child(dl)
	# giá: số + ốc tiền, phải (đã mua: thay bằng triện + "Đã mua", không che số)
	if not bought:
		var pl := UiKit.number_label(str(price), UiKit.TRANG if afford else UiKit.SON_NHAT)
		pl.name = "Gia"
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pl.position = Vector2(ROW_SIZE.x - 64.0, 10)
		pl.size = Vector2(40, 16)
		b.add_child(pl)
	var coin := UiKit.cell(COIN_TEX, 0) if not bought else null
	if coin != null:
		var cr := UiKit.icon_rect(coin, Vector2(13, 13))
		cr.position = Vector2(ROW_SIZE.x - 22.0, 11)
		b.add_child(cr)
	if bought:
		b.disabled = true
		b.modulate = Color(0.8, 0.8, 0.8, 1.0)
		var seal := UiKit.cell(CardPick.SEAL_TEX, 0)
		if seal != null:
			var s := UiKit.icon_rect(seal, Vector2(26, 26))
			s.position = Vector2(ROW_SIZE.x - 44.0, 5)
			s.rotation_degrees = -8.0
			b.add_child(s)
		var sold := UiKit.label(UiKit.tr_or("ui.cho.da_mua", "Đã mua"), 7, UiKit.SON, true)
		sold.name = "DaMua"
		b.add_child(sold)
		_pin_right(sold, 33.0)
	elif not afford or not buyable:
		b.disabled = true
		b.modulate = Color(0.62, 0.62, 0.62, 0.9)
		var short := UiKit.label(UiKit.trf("ui.cho.thieu", "Thiếu %d sò", [maxi(0, price - (w.state.shells if w != null else 0))]), 7,
			UiKit.SON, true)
		short.name = "Thieu"
		b.add_child(short)
		_pin_right(short, 31.0)
	return b


## Nhãn nhỏ dưới giá: neo mép phải hàng (lề 10 px), dài ra về bên trái — không tràn khỏi hàng dù chữ dài (en, số to).
static func _pin_right(l: Label, y: float) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	l.offset_right = -10.0
	l.offset_left = -90.0
	l.offset_top = y
	l.offset_bottom = y + 10.0


## Tên món (cũng là tooltip — kịch bản `nut <tên món>`).
static func item_name(id: String, w: World, relic: String = "") -> String:
	match id:
		"ky_nang_quy":
			return UiKit.tr_or("ui.cho.ky_nang_quy", "Kỹ năng Quý")
		"hoi_mau":
			var pct := roundi(100.0 * (w.rules.econ("cho/hoi_mau/ti_le", 0.3) if w != null else 0.3))
			return UiKit.trf("ui.mieu.hoi_mau", "Hồi %d%% máu", [pct])
		"doi_the":
			return UiKit.tr_or("ui.cho.doi_the", "+1 lượt đổi thẻ")
		Market.RELIC_ITEM:
			return UiKit.skill_name(relic) if relic != "" else UiKit.tr_or("ui.chon_the.than_khi", "Thần khí")
	return id


static func item_desc(id: String, w: World, relic: String = "") -> String:
	match id:
		"ky_nang_quy":
			var n := roundi(w.rules.econ("cho/ky_nang_quy/so_the", 2.0)) if w != null else 2
			return UiKit.trf("ui.cho.ky_nang_quy_mo_ta", "Chọn 1 trong %d phép bậc Quý.", [n])
		"hoi_mau":
			if w != null and w.player != null and w.player.hp >= w.player.hp_max:
				return UiKit.tr_or("ui.mieu.mau_day", "Máu đã đầy — không hồi thêm.")
			var amt := roundi(float(w.player.hp_max) * w.rules.econ("cho/hoi_mau/ti_le", 0.3)) if w != null and w.player != null else 0
			return UiKit.trf("ui.mieu.hoi_mau_mo_ta", "Hồi %d máu ngay.", [amt])
		"doi_the":
			return UiKit.tr_or("ui.cho.doi_the_mo_ta", "Thêm một lần đổi thẻ miễn phí trong lượt này.")
		Market.RELIC_ITEM:
			return UiKit.skill_desc(relic, w.rules if w != null else null) if relic != "" else ""
	return ""


## Câu thoại thứ i (0..7) của Ông Lão Chài.
static func fisher_line(i: int) -> String:
	return UiKit.tr_or("ui.cho.thoai_%d" % (posmod(i, LINES) + 1), "Có công mài sắt, có ngày nên kim.")


## Câu xoay vòng theo số lượt đã chơi + chương (mỗi lần ghé Chợ một câu, lượt sau câu kế). Chỉ đọc hồ sơ.
func _line_index(w: World) -> int:
	var runs := int(Profile.data().get("so_luot", 0))
	var ch := w.state.chapter if w != null else 1
	return posmod(runs + ch - 1, LINES)


func _clear_body() -> void:
	_rows.clear()
	_values.clear()
	_leave = null
	_quote = null
	if _body != null:
		# Có thể đang ở trong `pressed` của một nút con (mua xong World mở lại Chợ ngay): chỉ ẩn + đổi tên, giải phóng cuối khung.
		_body.visible = false
		_body.name = "ThanCu"
		_body.queue_free()
		_body = null


func close() -> void:
	visible = false
	_clear_body()


## Mua món `value` / "leave" như người chạm. `force` bỏ qua chống chạm nhầm.
func choose_value(value: String, force: bool = false) -> bool:
	if not visible or not _values.has(value):
		return false
	if not force and _clock < _ready_at:
		return false
	if rc != null and rc.submit_decision(RunDecision.MARKET, value):
		UiKit.ui_sound(self, "sfx_ui_cham" if value == Market.LEAVE else "sfx_chon_the")
		# Mua: World đã mở lại Chợ (decision_requested → open dựng lại). Đi tiếp / Kỹ năng Quý: _process đóng bảng.
		if rc.world == null or not (rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.MARKET):
			close()
		return true
	return false


func _input(ev: InputEvent) -> void:
	if visible:
		_tap.feed(ev, _clock)


## Lần nhấc ngón vừa rồi có được bấm không (TapGuard + mốc bảng hiện xong).
func tap_ok() -> bool:
	return _tap.is_tap(_ready_at - GUARD_TIME + TAP_GUARD, _clock)


func tap_guard() -> TapGuard:
	return _tap


func clock() -> float:
	return _clock


func time_until_ready() -> float:
	return maxf(0.0, _ready_at - _clock) if visible else 0.0


## Giá trị của các nút bấm được (id món, cuối là "leave") — test.
func values() -> PackedStringArray:
	return _values.duplicate() if visible else PackedStringArray()


## Chỉ số nút trong `values()`, −1 nếu `b` không phải nút bấm được của bảng.
func button_index(b: Button) -> int:
	return _rows.find(b) if visible else -1


func value_at(i: int) -> String:
	return _values[i] if i >= 0 and i < _values.size() else ""


## Câu thoại đang hiện — test.
func quote_text() -> String:
	return _quote.text if _quote != null else ""
