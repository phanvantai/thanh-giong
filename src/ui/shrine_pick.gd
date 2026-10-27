class_name ShrinePick
extends Control
## Bảng Miếu (docs/05 §4.6, 02 §1.1, §7.5) theo phong cách Khắc gỗ & Mực (mockup_the): phòng tối mực, dải tiêu đề "Miếu", dòng phụ nghệ,
## dâng hương ở bàn thờ → 2 thẻ giấy "Hồi 40% máu" (`ui/bieu_tuong_hoi_mau.png`, thẻ Thường) / Thần khí (thẻ Thần vành nghệ + nhũ, nhãn
## "THẦN KHÍ"). Hết Thần khí (`awaiting_options` chỉ có "heal") thì chỉ có thẻ hồi máu.
## Chạm thẻ → `rc.submit_decision("shrine", "heal" | "relic")`; chống chạm nhầm 0,3 s sau khi thẻ lật xong (như màn chọn thẻ); thẻ đã chọn
## đóng dấu triện rồi mờ (CardPick.stamp_ghost). Tự đóng khi World không còn chờ Miếu (phím 1/2, kịch bản `chon 1|2`).

const FLIP_GAP := 0.08
const FLIP_TIME := 0.12
const GUARD_TIME := 0.3
const TAP_GUARD := CardPick.TAP_GUARD     # chạm tay thật: như màn chọn thẻ (TapGuard — ngón đi Miếu không được chọn hộ)

var rc: RunController
var top_inset: float = 44.0               # như CardPick: lớp tối không phủ xà HUD
var _dim: ColorRect
var _cards: Array[Button] = []
var _values: PackedStringArray = PackedStringArray()
var _title: Label
var _title_bg: Control
var _note: Label
var _shine: Array[AtlasTexture] = []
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
	_title = UiKit.label(UiKit.tr_or("ui.mieu.tieu_de", "Miếu"), 20, UiKit.GIAY, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_title)
	_note = UiKit.label("", 7, UiKit.NGHE)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_note)
	visible = false


func _process(delta: float) -> void:
	_clock += delta
	if not visible or _title == null:
		return
	var row := CardPick.SHINE_ROW if int(_clock * CardPick.SHINE_HZ * 2.0) % 2 == 1 else int(CardPick.TIER_ROW["than"])
	for at in _shine:
		at.region = Rect2(0, row * at.region.size.y, at.region.size.x, at.region.size.y)
	if rc == null or rc.world == null or not (rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.SHRINE):
		close()


func open(options: Variant) -> void:
	_ensure_built()
	close()
	var opts := PackedStringArray(options) if options != null else PackedStringArray(["heal"])
	var w := rc.world if rc != null else null
	var vp := UiKit.view_size(self)
	_dim.offset_top = top_inset
	var n := 1 + (1 if opts.size() > 1 else 0)
	var block_h := n * CardPick.CARD_SIZE.y + (n - 1) * CardPick.CARD_GAP
	var top := roundf(maxf(118.0, (vp.y - block_h) / 2.0 + 10.0))
	var tw := 150.0
	_title_bg.position = Vector2(roundf((vp.x - tw) / 2.0), top - 49.0)
	_title_bg.size = Vector2(tw, 24)
	_title.position = Vector2(0, top - 50.0)
	_title.size = Vector2(vp.x, 24)
	_note.text = UiKit.tr_or("ui.mieu.chu", "Dâng hương — chọn một")
	_note.position = Vector2(0, top - 23.0)
	_note.size = Vector2(vp.x, 10)
	var heal := w.shrine_heal_amount() if w != null else 0
	var pct := roundi(100.0 * (w.rules.p("mieu/hoi_mau", 0.4) if w != null else 0.4))
	# Chơi thử nc1 N3: máu đầy mà vẫn mời "Hồi 40% máu" — ghi rõ "Máu đã đầy" và in nhạt thẻ (vẫn chọn được: hết Thần khí thì đây là
	# lựa chọn duy nhất, không được khóa người chơi ở Miếu).
	var hp_full := w != null and w.player != null and w.player.hp >= w.player.hp_max
	var heal_desc := UiKit.tr_or("ui.mieu.mau_day", "Máu đã đầy — không hồi thêm.") if hp_full \
		else UiKit.trf("ui.mieu.hoi_mau_mo_ta", "Hồi %d máu ngay.", [heal])
	var heal_card := CardPick.make_card("heal", null, {"bac": "thuong",
		"ten": UiKit.trf("ui.mieu.hoi_mau", "Hồi %d%% máu", [pct]), "mo_ta": heal_desc})
	if hp_full:
		heal_card.modulate = Color(0.78, 0.78, 0.78, 1.0)
		heal_card.set_meta("mau_day", true)
	_add(heal_card, "heal", vp, top, 0)
	if opts.size() > 1:
		var relic := opts[1]
		var rc_card := CardPick.make_card(relic, null, {"bac": "than", "chan": UiKit.tr_or("ui.mieu.nhan_than_khi", "Thần khí")})
		_add(rc_card, "relic", vp, top + CardPick.CARD_SIZE.y + CardPick.CARD_GAP, 1)
	_ready_at = _clock + FLIP_GAP * float(_cards.size() - 1) + FLIP_TIME + GUARD_TIME
	visible = true


func _add(card: Button, value: String, vp: Vector2, y: float, i: int) -> void:
	card.position = Vector2(roundf((vp.x - CardPick.CARD_SIZE.x) / 2.0), y)
	card.pivot_offset = CardPick.CARD_SIZE / 2.0
	card.pressed.connect(func() -> void:
		if tap_ok():
			choose_value(value))
	add_child(card)
	var bg := card.get_node_or_null("Nen") as TextureRect
	if bg != null and bool(card.get_meta("than", false)) and bg.texture is AtlasTexture:
		_shine.append(bg.texture as AtlasTexture)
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
	_shine.clear()


## Chọn "heal" / "relic" như người chạm. `force` bỏ qua chống chạm nhầm.
func choose_value(value: String, force: bool = false) -> bool:
	if not visible or not _values.has(value):
		return false
	if not force and _clock < _ready_at:
		return false
	if rc != null and rc.submit_decision(RunDecision.SHRINE, value):
		UiKit.ui_sound(self, "sfx_chon_the")
		var i := _values.find(value)
		if i >= 0 and i < _cards.size():
			CardPick.stamp_ghost(self, _cards[i], "tron" if value == "relic" else "vuong")
			_cards.remove_at(i)
		close()
		return true
	return false


func _input(ev: InputEvent) -> void:
	if visible:
		_tap.feed(ev, _clock)


## Lần nhấc ngón vừa rồi có được chọn thẻ Miếu không (TapGuard + mốc lật xong) — test.
func tap_ok() -> bool:
	return _tap.is_tap(_ready_at - GUARD_TIME + TAP_GUARD, _clock)


func tap_guard() -> TapGuard:
	return _tap


func clock() -> float:
	return _clock


func time_until_ready() -> float:
	return maxf(0.0, _ready_at - _clock) if visible else 0.0


## Giá trị của các thẻ đang hiện (test): ["heal"] hoặc ["heal", "relic"].
func values() -> PackedStringArray:
	return _values.duplicate() if visible else PackedStringArray()


func card_index(b: Button) -> int:
	return _cards.find(b) if visible else -1


func value_at(i: int) -> String:
	return _values[i] if i >= 0 and i < _values.size() else ""
