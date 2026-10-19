class_name ShrinePick
extends Control
## Bảng Miếu (docs/05 §4.6, 02 §1.1, §7.5): dâng hương ở bàn thờ → 2 thẻ "Hồi 40% máu" (`fx/the_hoi_mau.png`, khung Thường)
## / Thần khí (khung Thần, vàng). Hết Thần khí (`awaiting_options` chỉ có "heal") thì chỉ có thẻ hồi máu.
## Chạm thẻ → `rc.submit_decision("shrine", "heal" | "relic")`; chống chạm nhầm 0,3 s sau khi thẻ lật xong (như màn chọn thẻ).
## Tự đóng khi World không còn chờ Miếu (phím 1/2, kịch bản `chon 1|2`).

const FLIP_GAP := 0.08
const FLIP_TIME := 0.12
const GUARD_TIME := 0.3

var rc: RunController
var _cards: Array[Button] = []
var _values: PackedStringArray = PackedStringArray()
var _title: Label
var _title_bg: Panel
var _note: Label
var _ready_at: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	_ensure_built()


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
	_title_bg = CardPick.title_panel()
	add_child(_title_bg)
	_title = UiKit.label(UiKit.tr_or("ui.mieu.tieu_de", "Miếu"), 16, UiKit.C_DONG_BONG, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_title)
	_note = UiKit.label("", 10, UiKit.C_XAM_SANG)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_note)
	visible = false


func _process(delta: float) -> void:
	_clock += delta
	if not visible:
		return
	if rc == null or rc.world == null or not (rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.SHRINE):
		close()


func open(options: Variant) -> void:
	_ensure_built()
	close()
	var opts := PackedStringArray(options) if options != null else PackedStringArray(["heal"])
	var w := rc.world if rc != null else null
	var vp := UiKit.view_size(self)
	var n := 1 + (1 if opts.size() > 1 else 0)
	var block_h := n * CardPick.CARD_SIZE.y + (n - 1) * CardPick.CARD_GAP
	var top := roundf(maxf(96.0, (vp.y - block_h) / 2.0 - 10.0))
	var tw := 120.0
	_title_bg.position = Vector2(roundf((vp.x - tw) / 2.0), top - 52)
	_title_bg.size = Vector2(tw, 24)
	_title.position = _title_bg.position + Vector2(0, -1)
	_title.size = _title_bg.size
	_note.text = UiKit.tr_or("ui.mieu.chu", "Dâng hương — chọn một")
	_note.position = Vector2(0, top - 24)
	_note.size = Vector2(vp.x, 14)
	var heal := w.shrine_heal_amount() if w != null else 0
	var pct := roundi(100.0 * (w.rules.p("mieu/hoi_mau", 0.4) if w != null else 0.4))
	var heal_card := CardPick.make_card("heal", null, {"bac": "thuong", "nhan": "",
		"ten": UiKit.trf("ui.mieu.hoi_mau", "Hồi %d%% máu", [pct]),
		"mo_ta": UiKit.trf("ui.mieu.hoi_mau_mo_ta", "Hồi %d máu ngay.", [heal])})
	_add(heal_card, "heal", vp, top, 0)
	if opts.size() > 1:
		var relic := opts[1]
		var rc_card := CardPick.make_card(relic, null, {"bac": "than", "nhan": UiKit.tr_or("ui.tam_dung.than_khi", "Thần khí")})
		_add(rc_card, "relic", vp, top + CardPick.CARD_SIZE.y + CardPick.CARD_GAP, 1)
	_ready_at = _clock + FLIP_GAP * float(_cards.size() - 1) + FLIP_TIME + GUARD_TIME
	visible = true


func _add(card: Button, value: String, vp: Vector2, y: float, i: int) -> void:
	card.position = Vector2(roundf((vp.x - CardPick.CARD_SIZE.x) / 2.0), y)
	card.pivot_offset = CardPick.CARD_SIZE / 2.0
	card.pressed.connect(func() -> void: choose_value(value))
	add_child(card)
	_cards.append(card)
	_values.append(value)
	if is_inside_tree():
		card.scale = Vector2(0, 1)
		var tw := create_tween()
		tw.tween_interval(FLIP_GAP * i)
		tw.tween_callback(func() -> void:
			var a := UiKit.audio(self)
			if a != null and a.has_method("play_card_flip"):
				a.call("play_card_flip", "than" if value == "relic" else "thuong"))
		tw.tween_property(card, "scale", Vector2.ONE, FLIP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close() -> void:
	visible = false
	for c in _cards:
		c.queue_free()
	_cards.clear()
	_values.clear()


## Chọn "heal" / "relic" như người chạm. `force` bỏ qua chống chạm nhầm.
func choose_value(value: String, force: bool = false) -> bool:
	if not visible or not _values.has(value):
		return false
	if not force and _clock < _ready_at:
		return false
	if rc != null and rc.submit_decision(RunDecision.SHRINE, value):
		UiKit.ui_sound(self, "sfx_chon_the")
		close()
		return true
	return false


func time_until_ready() -> float:
	return maxf(0.0, _ready_at - _clock) if visible else 0.0


## Giá trị của các thẻ đang hiện (test): ["heal"] hoặc ["heal", "relic"].
func values() -> PackedStringArray:
	return _values.duplicate() if visible else PackedStringArray()


func card_index(b: Button) -> int:
	return _cards.find(b) if visible else -1


func value_at(i: int) -> String:
	return _values[i] if i >= 0 and i < _values.size() else ""
