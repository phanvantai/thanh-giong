class_name CardPick
extends Control
## Màn chọn kỹ năng (docs/05 §4.5, 02 §7.1, §12): nền tối 60%, dải tiêu đề `ui/bang_tieu_de.png`, 3 thẻ dọc 220 × 72 (`ui/the_ky_nang.png`
## hàng theo bậc: Thường đồng / Quý xanh ngọc / Thần sơn son thếp vàng) lật lần lượt cách 0,08 s. Mỗi thẻ: biểu tượng 32 × 32
## (`ui/bieu_tuong_ky_nang.png`), tên 12 px, mô tả 1–2 dòng 10 px (dài quá thì 8 px — bản Anh dài hơn 30%), biểu tượng hành ở góc,
## dòng chân: bậc · "Lần 2/3" · "→ Song Kỹ: <tên>" nếu lấy thẻ này sẽ đủ cặp. Nút Đổi (miễn phí trước, rồi một lượt trả phí: quảng cáo
## nếu Monetization có, không thì 10 ngọc); chống chạm nhầm 0,3 s sau khi thẻ cuối hiện.
## Chạm thẻ một lần là chọn → `rc.submit_decision("card", i)`. Mọi quyết định đi qua RunController (UI không sửa World).
## Tự ẩn khi World không còn chờ chọn thẻ (kịch bản `chon N`, phím 1/2/3 cũng đóng màn này).
## Âm: lật `AmThanh.play_card_flip(bac)` (Quý chuông ngọc, Thần trống đồng — luồng E), chạm chọn `sfx_chon_the`.

const CARD_SIZE := Vector2(220, 72)
const CARD_GAP := 10.0
const FLIP_GAP := 0.08
const FLIP_TIME := 0.12
const GUARD_TIME := 0.3
const CARD_SHEET := "res://assets/ui/the_ky_nang.png"
const TITLE_TEX := "res://assets/ui/bang_tieu_de.png"
const TIER_ROW := {"thuong": 0, "quy": 1, "than": 2}

var rc: RunController
var _cards: Array[Button] = []
var _title: Label
var _title_bg: Panel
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
	_title_bg = title_panel()
	add_child(_title_bg)
	_title = UiKit.label(tr("ui.chon_the.tieu_de"), 16, UiKit.C_DONG_BONG, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_title)
	_reroll = UiKit.button("", Vector2(120, 36))
	_reroll.pressed.connect(_on_reroll)
	add_child(_reroll)
	visible = false


## Dải tiêu đề 9-slice (`ui/bang_tieu_de.png`, lề 16/8, giãn ngang) — dùng chung cho màn Miếu, Tạm dừng, Kết quả.
static func title_panel() -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TITLE_TEX):
		var sb := StyleBoxTexture.new()
		sb.texture = load(TITLE_TEX) as Texture2D
		sb.texture_margin_left = 16
		sb.texture_margin_right = 16
		sb.texture_margin_top = 8
		sb.texture_margin_bottom = 8
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		p.add_theme_stylebox_override("panel", sb)
	return p


func _process(delta: float) -> void:
	_clock += delta
	if not visible:
		return
	for g in _glows:
		if is_instance_valid(g):
			g.modulate.a = 0.25 + 0.55 * absf(sin(_clock * PI * 2.0))   # 2 Hz như viền Tinh Anh (06)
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
	var block_h := options.size() * (CARD_SIZE.y + CARD_GAP) - CARD_GAP
	var top := roundf(maxf(84.0, (vp.y - block_h) / 2.0 - 10.0))
	_title.text = tr("ui.chon_the.tieu_de")
	var tw := 160.0
	_title_bg.position = Vector2(roundf((vp.x - tw) / 2.0), top - 36)
	_title_bg.size = Vector2(tw, 24)
	_title.position = _title_bg.position + Vector2(0, -1)
	_title.size = _title_bg.size
	for i in options.size():
		var card := make_card(options[i], rc.world if rc != null else null)
		card.position = Vector2(roundf((vp.x - CARD_SIZE.x) / 2.0), top + i * (CARD_SIZE.y + CARD_GAP))
		card.pivot_offset = CARD_SIZE / 2.0
		card.scale = Vector2(0.0, 1.0)
		card.pressed.connect(_on_card.bind(i))
		add_child(card)
		_cards.append(card)
		var glow := card.get_node_or_null("Glow") as Control
		if glow != null:
			_glows.append(glow)
		if is_inside_tree():
			var twn := create_tween()
			twn.tween_interval(FLIP_GAP * i)
			twn.tween_callback(_flip_sound.bind(options[i]))
			twn.tween_property(card, "scale", Vector2.ONE, FLIP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			card.scale = Vector2.ONE
	_ready_at = _clock + FLIP_GAP * maxi(0, options.size() - 1) + FLIP_TIME + GUARD_TIME
	_reroll.position = Vector2(roundf((vp.x - 120.0) / 2.0), top + block_h + 14)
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
	var a := UiKit.audio(self)
	if a != null and a.has_method("play_card_flip"):
		a.call("play_card_flip", _rarity(id))
	else:
		UiKit.ui_sound(self, "sfx_the_lat")


func _rarity(id: String) -> String:
	if rc == null or rc.world == null:
		return "thuong"
	var t := Skills.tier_of(rc.world.rules, id)
	return t if t != "" else "thuong"


## Nền thẻ theo bậc (`ui/the_ky_nang.png`, 3 hàng 220 × 72 vẽ đúng cỡ — không giãn). null nếu thiếu hình (dùng khung 9-slice).
static func card_style(bac: String) -> StyleBox:
	if not ResourceLoader.exists(CARD_SHEET):
		var variant := UiKit.Frame.DONG
		if bac == "quy":
			variant = UiKit.Frame.XANH_NGOC
		elif bac == "than":
			variant = UiKit.Frame.VANG
		return UiKit.frame_style(variant)
	var sb := StyleBoxTexture.new()
	sb.texture = load(CARD_SHEET) as Texture2D
	sb.region_rect = Rect2(0, int(TIER_ROW.get(bac, 0)) * CARD_SIZE.y, CARD_SIZE.x, CARD_SIZE.y)
	return sb


## Một thẻ 220 × 72 cho id kỹ năng / Song Kỹ / Thần khí / "tr_hoi_15" / "heal" (Miếu). Dùng chung cho màn chọn thẻ và màn Miếu.
## `world` = null: không có "Lần 2/3", "→ Song Kỹ". `extra` (tuỳ chọn): {bac, ten, mo_ta, nhan (chữ bậc ở chân thẻ)} ghi đè.
static func make_card(id: String, world: World, extra: Dictionary = {}) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = CARD_SIZE
	b.size = CARD_SIZE
	var rules := world.rules if world != null else null
	var bac := "thuong"
	if rules != null:
		var tb := Skills.tier_of(rules, id)
		bac = tb if tb != "" else ("than" if id.begins_with("tk_") or id.begins_with("sk_") else "thuong")
	bac = str(extra.get("bac", bac))
	var sb := card_style(bac)
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	if bac == "than":
		var glow := Control.new()
		glow.name = "Glow"
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.position = Vector2(-1, -1)
		glow.size = CARD_SIZE + Vector2(2, 2)
		glow.draw.connect(func() -> void:
			glow.draw_rect(Rect2(Vector2(0.5, 0.5), glow.size - Vector2.ONE), UiKit.C_VANG, false, 1.0))
		b.add_child(glow)
	var meta: Dictionary = UiKit.frames().get("ui/the_ky_nang.png", {})
	var o_icon: Array = meta.get("o_bieu_tuong", [10, 20, 32, 32])
	var o_el: Array = meta.get("o_hanh", [198, 8, 12, 12])
	var area: Array = meta.get("vung_chu", [52, 9, 144, 54])
	var icon_tex := UiKit.skill_icon(id)
	var hanh := Skills.element_of(rules, id) if rules != null and rules.skills.has(id) else ""
	if icon_tex == null:
		# Chưa có biểu tượng (luồng D mới vẽ 15 Kim/Thủy/Hỏa ở M1): chữ tắt trong vòng của thẻ.
		var ab := UiKit.label(_initials(str(extra.get("ten", UiKit.skill_name(id)))), 12, UiKit.tier_color(bac), true)
		ab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ab.position = Vector2(float(o_icon[0]), float(o_icon[1]))
		ab.size = Vector2(float(o_icon[2]), float(o_icon[3]))
		b.add_child(ab)
	if icon_tex != null:
		var icon := TextureRect.new()
		icon.texture = icon_tex
		icon.position = Vector2(float(o_icon[0]), float(o_icon[1]))
		icon.size = Vector2(float(o_icon[2]), float(o_icon[3]))
		icon.stretch_mode = TextureRect.STRETCH_KEEP
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.name = "Icon"
		b.add_child(icon)
	var el_tex := UiKit.element_icon(hanh)
	if el_tex != null:
		var el := TextureRect.new()
		el.texture = el_tex
		el.position = Vector2(float(o_el[0]), float(o_el[1]))
		el.size = Vector2(float(o_el[2]), float(o_el[3]))
		el.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(el)
	var ax := float(area[0])
	var ay := float(area[1])
	var aw := float(area[2])
	var name_text := str(extra.get("ten", UiKit.skill_name(id)))
	b.tooltip_text = name_text   # lệnh kịch bản `nut <tên thẻ>` khớp theo chữ này
	# Lòng thẻ (vung_chu) là đen than ở cả ba bậc → chữ sáng.
	var title := UiKit.label(name_text, 12, UiKit.C_TRANG_NGA, true)
	title.name = "Ten"
	title.position = Vector2(ax, ay - 2)
	title.size = Vector2(aw - (14.0 if el_tex != null else 0.0), 16)
	title.clip_text = true
	b.add_child(title)
	var desc_text := str(extra.get("mo_ta", UiKit.skill_desc(id, rules)))
	var desc := UiKit.label(desc_text, 10, UiKit.C_GIAY)
	desc.name = "MoTa"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.position = Vector2(ax, ay + 14)
	desc.size = Vector2(aw, 28)
	desc.custom_minimum_size = Vector2(aw, 0)
	desc.add_theme_constant_override("line_spacing", -2)
	if _line_count(desc_text, 10, aw) > 2:
		desc.add_theme_font_size_override("font_size", 8)
		desc.add_theme_constant_override("line_spacing", -2)
	b.add_child(desc)
	var foot := PackedStringArray()
	if world != null and rules != null and rules.skills.has(id):
		var have := world.skills.count(id)
		var max_s := int((rules.skills[id] as Dictionary).get("chong_toi_da", 1))
		if have > 0:
			foot.append(UiKit.trf("ui.chon_the.lan", "Lần %d/%d", [have + 1, max_s]))
		var twin := Skills.completes_twin(rules, world.skills.stacks, id)
		if twin != "":
			foot.append(UiKit.trf("ui.chon_the.song_ky", "→ Song Kỹ: %s", [UiKit.skill_name(twin)]))
	var tier_text := str(extra.get("nhan", UiKit.tr_or("bac." + bac, bac)))
	var tier_l := UiKit.label(tier_text, 8, UiKit.tier_color(bac), true)
	tier_l.position = Vector2(ax, ay + 43)
	b.add_child(tier_l)
	if not foot.is_empty():
		var tw := ceilf(UiKit.bold().get_string_size(tier_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) if UiKit.bold() != null else 30.0
		var f := UiKit.label("· " + " · ".join(foot), 8, UiKit.C_DONG_BONG, true)
		f.name = "Chan"
		f.position = Vector2(ax + tw + 3.0, ay + 43)
		f.size = Vector2(aw - tw - 3.0, 10)
		f.clip_text = true
		b.add_child(f)
	return b


## Chữ tắt 2 ký tự đầu của tên ("Bước Nhanh" → "BN").
static func _initials(name: String) -> String:
	var out := ""
	for w in name.split(" ", false):
		out += w.substr(0, 1)
		if out.length() >= 2:
			break
	return out.to_upper()


## Số dòng chữ khi ngắt theo bề rộng (đo bằng phông thật; dùng để hạ cỡ chữ mô tả dài).
static func _line_count(text: String, size: int, width: float) -> int:
	var f := UiKit.regular()
	if f == null or text == "":
		return 1
	var sz := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
	return maxi(1, roundi(sz.y / maxf(1.0, f.get_height(size))))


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
