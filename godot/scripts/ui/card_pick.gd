class_name CardPick
extends Control
## Màn chọn kỹ năng (docs/05 §4.5, 02 §7.1, §12) — bản M0b tối thiểu: nền tối 60%, 3 thẻ dọc 220 × 72 lật lần lượt cách 0,08 s,
## viền theo bậc (đồng / xanh ngọc / vàng), tên 12 px, hành · bậc 10 px, "Lần 2/3" nếu đã có; nút Đổi (miễn phí trước, rồi
## một lượt trả phí: quảng cáo nếu Monetization có, không thì 10 ngọc); chống chạm nhầm 0,3 s sau khi thẻ cuối hiện.
## Chạm thẻ một lần là chọn → `rc.submit_decision("card", i)`. Mọi quyết định đi qua RunController (UI không sửa World).
## Tự ẩn khi World không còn chờ chọn thẻ (kịch bản `chon N`, phím 1/2/3 cũng đóng màn này).
## M1: biểu tượng 32 × 32, mô tả 1–2 dòng có tham số, biểu tượng hành, dấu "→ Song Kỹ", thẻ thứ 4 (Bốn Phương).

const CARD_SIZE := Vector2(220, 72)
const FLIP_GAP := 0.08
const FLIP_TIME := 0.12
const GUARD_TIME := 0.3

var rc: RunController
var _cards: Array[Button] = []
var _title: Label
var _reroll: Button
var _reroll_value: String = ""
var _ready_at: float = 0.0
var _clock: float = 0.0
var _options: PackedStringArray = PackedStringArray()
var _glows: Array[Control] = []          # viền nhấp của thẻ Thần


func _ready() -> void:
	_ensure_built()


## Dựng khung màn (một lần). Gọi từ _ready hoặc open() (khi màn được dựng ngoài cây cảnh, vd. test headless).
func _ensure_built() -> void:
	if _title != null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_title = UiKit.label(tr("ui.chon_the.tieu_de"), 16, UiKit.C_DONG_BONG, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_reroll = UiKit.button("", Vector2(120, 36))
	_reroll.pressed.connect(_on_reroll)
	add_child(_reroll)
	visible = false


func _process(delta: float) -> void:
	_clock += delta
	if not visible:
		return
	for g in _glows:
		if is_instance_valid(g):
			g.modulate.a = 0.35 + 0.65 * absf(sin(_clock * PI * 2.0))   # 2 Hz như viền Tinh Anh (06)
	if rc == null or rc.world == null or not (rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.CARD):
		close()


func open(options: PackedStringArray) -> void:
	_ensure_built()
	_options = options
	for c in _cards:
		c.queue_free()
	_cards.clear()
	_glows.clear()
	var vp := UiKit.view_size(self)
	var top := maxf(110.0, vp.y * 0.5 - 150.0)
	_title.text = tr("ui.chon_the.tieu_de")
	_title.position = Vector2(0, top - 30)
	_title.size = Vector2(vp.x, 20)
	for i in options.size():
		var card := _make_card(options[i])
		card.position = Vector2(roundf((vp.x - CARD_SIZE.x) / 2.0), top + i * (CARD_SIZE.y + 10))
		card.pivot_offset = CARD_SIZE / 2.0
		card.scale = Vector2(0.0, 1.0)
		card.pressed.connect(_on_card.bind(i))
		add_child(card)
		_cards.append(card)
		if is_inside_tree():
			var tw := create_tween()
			tw.tween_interval(FLIP_GAP * i)
			tw.tween_callback(_flip_sound.bind(options[i]))
			tw.tween_property(card, "scale", Vector2.ONE, FLIP_TIME)
		else:
			card.scale = Vector2.ONE
	_ready_at = _clock + FLIP_GAP * maxi(0, options.size() - 1) + FLIP_TIME + GUARD_TIME
	_reroll.position = Vector2(roundf((vp.x - 120.0) / 2.0), top + options.size() * (CARD_SIZE.y + 10) + 6)
	_update_reroll()
	visible = true


func close() -> void:
	visible = false
	for c in _cards:
		c.queue_free()
	_cards.clear()
	_glows.clear()


## Chọn thẻ thứ i (0..n-1) như người chạm. `force` bỏ qua chống chạm nhầm (kịch bản `chon N` khi GUI giữ quyết định).
func choose(i: int, force: bool = false) -> bool:
	if not visible or i < 0 or i >= _options.size():
		return false
	if not force and _clock < _ready_at:
		return false
	if rc != null and rc.submit_decision(RunDecision.CARD, i):
		UiKit.ui_sound(self, "sfx_chon_the")
		close()
		return true
	return false


func _on_card(i: int) -> void:
	choose(i)


## Còn bao nhiêu giây chống chạm nhầm (0 = chạm được ngay). main.gd dùng để giữ kịch bản `nut <tên thẻ>`.
func time_until_ready() -> float:
	return maxf(0.0, _ready_at - _clock) if visible else 0.0


## Chỉ số của nút thẻ đang hiện (0..n-1), −1 nếu `b` không phải thẻ của màn này.
func card_index(b: Button) -> int:
	return _cards.find(b) if visible else -1


## Số thẻ đang hiện và id của chúng (test).
func card_ids() -> PackedStringArray:
	return _options.duplicate() if visible else PackedStringArray()


func _flip_sound(id: String) -> void:
	UiKit.ui_sound(self, "sfx_the_lat")
	var bac := _rarity(id)
	if bac == "quy" or bac == "than":
		UiKit.ui_sound(self, "sfx_the_hiem")


func _rarity(id: String) -> String:
	if rc == null or rc.world == null:
		return "thuong"
	return str((rc.world.rules.skills.get(id, {}) as Dictionary).get("bac", "thuong"))


func _make_card(id: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = CARD_SIZE
	b.size = CARD_SIZE
	var row: Dictionary = rc.world.rules.skills.get(id, {}) if rc != null and rc.world != null else {}
	var bac := str(row.get("bac", "thuong"))
	var variant := UiKit.Frame.DONG
	if bac == "quy":
		variant = UiKit.Frame.XANH_NGOC
	elif bac == "than":
		variant = UiKit.Frame.VANG
	var sb := UiKit.frame_style(variant)
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, sb)
	if bac == "than":
		# Khung vàng của luồng D còn gần khung đồng: thêm viền vàng hoa hoè 1 px nhấp sáng (đã báo D tăng tương phản biến thể vàng).
		var glow := Control.new()
		glow.name = "Glow"
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.position = Vector2(-1, -1)
		glow.size = CARD_SIZE + Vector2(2, 2)
		glow.draw.connect(func() -> void:
			glow.draw_rect(Rect2(Vector2(0.5, 0.5), glow.size - Vector2.ONE), UiKit.C_VANG, false, 1.0))
		b.add_child(glow)
		_glows.append(glow)
	var name_text := tr("kn.%s.ten" % id)
	b.tooltip_text = name_text   # lệnh kịch bản `nut <tên thẻ>` khớp theo chữ này
	var title := UiKit.label(name_text, 12, UiKit.C_GIAY, true)
	title.position = Vector2(12, 10)
	title.size = Vector2(CARD_SIZE.x - 24, 18)
	b.add_child(title)
	var sub_text := ""
	if not row.is_empty():
		sub_text = "%s · %s" % [tr("hanh." + str(row.get("hanh", ""))), tr("bac." + bac)]
	var sub := UiKit.label(sub_text, 10, UiKit.C_XAM_SANG)
	sub.position = Vector2(12, 32)
	b.add_child(sub)
	if rc != null and rc.world != null and not row.is_empty():
		var have := rc.world.skills.count(id)
		if have > 0:
			var lan := UiKit.label(UiKit.trf("ui.chon_the.lan", "Lần %d/%d", [have + 1, int(row.get("chong_toi_da", 1))]), 10, UiKit.C_DONG_BONG)
			lan.position = Vector2(12, 48)
			b.add_child(lan)
	return b


func _update_reroll() -> void:
	_reroll_value = ""
	if rc == null or rc.world == null:
		_reroll.visible = false
		return
	var st := rc.world.state
	var max_total := int(RulesData.num(rc.world.rules.player, "doi_the/toi_da", 4.0))
	if st.rerolls_used < max_total:
		if st.rerolls_free > 0:
			_reroll_value = "free"
			_reroll.text = UiKit.trf("ui.chon_the.doi", "Đổi (%d)", [st.rerolls_free])
		elif not st.reroll_paid_used:
			var mon := get_node_or_null("/root/Monetization") if is_inside_tree() else null
			if mon != null and mon.has_method("ads_available") and bool(mon.call("ads_available", "doi_the")):
				_reroll_value = "ad"
				_reroll.text = tr("ui.chon_the.doi_qc")
			elif int(Profile.data().get("ngoc_trai", 0)) >= 10:
				_reroll_value = "gem"
				_reroll.text = tr("ui.chon_the.doi_ngoc")
	_reroll.visible = _reroll_value != ""


func _on_reroll() -> void:
	if _reroll_value == "" or _clock < _ready_at - GUARD_TIME:
		return
	UiKit.ui_sound(self)
	var v := _reroll_value
	# M0b: quảng cáo chưa có (Stub) — chỉ ghi `ad` khi quảng cáo trả ok (07 §7); luồng M nối Monetization.show_rewarded ở M2.
	if rc != null and rc.submit_decision(RunDecision.REROLL, v) and v == "gem":
		Profile.data()["ngoc_trai"] = int(Profile.data()["ngoc_trai"]) - 10
		Profile.save()
