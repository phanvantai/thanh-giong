class_name CardPick
extends Control
## Màn chọn kỹ năng (docs/05 §4.5, 02 §7.1, §12) theo `mockup_the.png` (Khắc gỗ & Mực, 06 §0.2): phòng tối mực 68% + tia nghệ xoay chậm
## (`ui/tia_nen.png`), dải tiêu đề "Chọn kỹ năng" (`ui/bang_tieu_de.png`) + dòng phụ nghệ, 3 thẻ giấy 220 × 78 (`ui/the_ky_nang.png`:
## Thường mộc / Quý vành chàm / Thần vành nghệ + nhũ lấp lánh luân phiên hàng 2 ↔ 3 ở 2,5 Hz) lật lần lượt cách 0,08 s. Mỗi thẻ:
## nhãn bậc trên mộc (THƯỜNG/QUÝ/THẦN), biểu tượng đĩa 68 px (`ui/bieu_tuong_ky_nang.png`, ô 128 → 272 px texture), tên 13 px mực, mô tả
## 2 dòng 7 px (dài quá thì 6 px — bản Anh dài hơn 30%), ký hiệu hành + "Hành Kim" ở chân, phải: "Lần 2/3" hoặc "» đủ cặp <Song Kỹ>" son.
## Nút Đổi thẻ giấy in (`ui/nut.png` + biểu tượng `ky_quay`): miễn phí trước, rồi một lượt trả phí (quảng cáo nếu Monetization có, không
## thì 10 ngọc). Bánh xe Ngũ hành nhỏ góc dưới-phải sáng các hành đã có. Chống chạm nhầm 0,3 s sau khi thẻ cuối hiện.
## Chạm thẻ một lần là chọn → `rc.submit_decision("card", i)`; thẻ vừa chọn được đóng **dấu triện son** (scale 1,4 → 1 / 0,12 s) rồi mờ
## đi trên một lớp "bóng" ngoài màn này (màn đóng ngay, World chạy tiếp — kịch bản/test thấy màn đóng tức thì).
## Mọi quyết định đi qua RunController (UI không sửa World). Tự ẩn khi World không còn chờ chọn thẻ (kịch bản `chon N`, phím 1/2/3).
## `kind` (tham số `open`): `RunDecision.CARD` (thẻ sạch phòng / trùm phụ / Chợ / phòng 0) hoặc `RunDecision.START_BONUS` — Hành Trang đầu lượt
## (Mặt Trống `mt_khoi_dau`, 04 §3): tiêu đề "Hành Trang — mang theo một phép", dòng phụ theo bậc, **không** Đổi thẻ (World chỉ nhận
## `reroll` khi chờ CARD); chọn → `rc.submit_decision("start_bonus", i)` rồi World mới dựng phòng 1.
## Âm: lật `AmThanh.play_card_flip(bac)` (Quý chuông ngọc, Thần trống đồng — luồng E), chạm chọn `sfx_chon_the`.

const CARD_SIZE := Vector2(220, 78)       # 880 × 312 px texture × 0,25 (6 px trên là nhãn bậc)
const CARD_GAP := 9.5
const FLIP_GAP := 0.08
const FLIP_TIME := 0.12
const GUARD_TIME := 0.3
## Chạm tay thật (Button `pressed`) chỉ nhận khi ngón ĐẶT XUỐNG sau lúc thẻ cuối lật xong + TAP_GUARD và là chạm đúng nghĩa (TapGuard:
## nhấc ≤ 300 ms, xê dịch ≤ 8 px) — chơi thử M1 lượt 3 C1: cú né / chạm đúp của trận không được chọn thẻ hộ. `choose(i)` (kịch bản, phím,
## bot) giữ chống chạm nhầm GUARD_TIME như cũ.
const TAP_GUARD := 0.4
const DIM := 0.68
const CARD_SHEET := "res://assets/ui/the_ky_nang.png"
const TITLE_TEX := "res://assets/ui/bang_tieu_de.png"
const RAYS_TEX := "res://assets/ui/tia_nen.png"
const SEAL_TEX := "res://assets/ui/dau_trien.png"
const WHEEL_TEX := "res://assets/ui/banh_xe_ngu_hanh.png"
const BUTTON_TEX := "res://assets/ui/nut.png"
const TIER_ROW := {"thuong": 0, "quy": 1, "than": 2}
const SHINE_ROW := 3
const SHINE_HZ := 2.5
const RAYS_DEG_S := 5.0                   # ≤ 6°/s (khung_hinh.json › tia_nen)
const TIER_LABEL := {"thuong": "bac.thuong", "quy": "bac.quy", "than": "bac.than"}

var rc: RunController
var top_inset: float = 44.0               # mép dưới xà HUD (safe_top + 44): lớp tối không phủ HUD (mockup_the — HUD vẫn sáng)
var _dim: ColorRect
var _cards: Array[Button] = []
var _title: Label
var _subtitle: Label
var _title_bg: Control
var _rays: Control
var _reroll: Button
var _reroll_main: Label
var _reroll_sub: Label
var _wheel: Control
var _reroll_value: String = ""
var _reroll_queued: bool = false          # chạm Đổi thẻ lúc thẻ còn lật: giữ lại, đổi ngay khi lật xong (không bỏ im lặng)
var _reroll_nudge_t: float = -1.0         # _clock lúc chạm sớm (nút rung + dòng "đợi thẻ lật")
var _ready_at: float = 0.0
var _clock: float = 0.0
var _options: PackedStringArray = PackedStringArray()
## Loại quyết định màn đang hỏi (`open(options, kind)`): RunDecision.CARD hoặc RunDecision.START_BONUS.
var kind: String = RunDecision.CARD
var _shine: Array[AtlasTexture] = []      # nền thẻ Thần (đổi hàng 2 ↔ 3)
var _flip_tweens: Array[Tween] = []       # tween lật của bộ thẻ đang hiện — hủy khi đóng / đổi thẻ (không lật "ma" sau khi chọn)
var _rays_center: Vector2 = Vector2(135, 358)
var _tap := TapGuard.new()


func _ready() -> void:
	_ensure_built()
	start_preload()


## Duyệt RC 30/10 N9 (Pixel 3, bản release): lần chọn thẻ đầu của lượt có một khung 112 ms (`tex` 48,7 → 54,7 MB — nạp tờ thẻ, biểu
## tượng kỹ năng / hành đồng bộ lúc dựng thẻ). Nay nạp ở luồng nền ngay khi lượt bắt đầu (CardPick dựng cùng RunOverlay) — trận phòng 1
## kéo dài vài giây, đủ xong trước màn chọn thẻ; `_collect_preload` lấy kết quả không chờ và đưa vào bộ đệm UiKit (`UiKit.cell` /
## `skill_icon` không nạp lại). Thoát sớm thì `drain_preload` lấy nốt (không để LoadToken rò lúc tắt).
const PRELOAD: PackedStringArray = [CARD_SHEET, TITLE_TEX, RAYS_TEX, SEAL_TEX, WHEEL_TEX, BUTTON_TEX, UiKit.SKILL_ICONS,
	UiKit.ELEMENT_ICONS, UiKit.HEAL_ICON]
var _preload_req: PackedStringArray = PackedStringArray()


func start_preload() -> void:
	for p: String in PRELOAD:
		if UiKit._cache.has(p) or _preload_req.has(p) or not ResourceLoader.exists(p):
			continue
		if ResourceLoader.has_cached(p):
			UiKit._res(p)
			continue
		if ResourceLoader.load_threaded_request(p, "Texture2D") == OK:
			_preload_req.append(p)


## Tờ nạp nền đang chờ (test / đo).
func preload_pending() -> PackedStringArray:
	return _preload_req


func _collect_preload(wait: bool = false) -> void:
	for i in range(_preload_req.size() - 1, -1, -1):
		var p := _preload_req[i]
		var st := ResourceLoader.load_threaded_get_status(p)
		if wait or st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var res: Resource = ResourceLoader.load_threaded_get(p)
			if res != null and not UiKit._cache.has(p):
				UiKit._cache[p] = res
			_preload_req.remove_at(i)


func drain_preload() -> void:
	_collect_preload(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE or what == NOTIFICATION_EXIT_TREE:
		drain_preload()


## Dựng khung màn (một lần). Gọi từ _ready hoặc open() (khi màn được dựng ngoài cây cảnh, vd. test headless).
func _ensure_built() -> void:
	if _title != null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.color = Color(UiKit.MUC * 0.5, DIM)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_rays = Control.new()
	_rays.name = "Tia"
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rays.clip_contents = true
	_rays.draw.connect(_draw_rays)
	add_child(_rays)
	_title_bg = title_panel()
	add_child(_title_bg)
	_title = UiKit.label(tr("ui.chon_the.tieu_de"), 20, UiKit.GIAY, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_title)
	_subtitle = UiKit.label("", 7, UiKit.NGHE)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_subtitle)
	_reroll = UiKit.button("", Vector2(100, 36))
	_reroll.name = "DoiThe"
	_reroll.tooltip_text = UiKit.tr_or("ui.chon_the.doi_the", "Đổi thẻ")
	_reroll.add_theme_constant_override("h_separation", 0)
	_reroll.pressed.connect(_on_reroll)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = UiKit.cell(BUTTON_TEX, 2)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(4, 7)
	icon.size = Vector2(28, 21)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reroll.add_child(icon)
	_reroll_main = UiKit.label("", 10, UiKit.MUC, true)
	_reroll_main.position = Vector2(32, 5)
	_reroll.add_child(_reroll_main)
	_reroll_sub = UiKit.label("", 6, UiKit.CHU_LAN)
	_reroll_sub.position = Vector2(32, 19)
	_reroll.add_child(_reroll_sub)
	add_child(_reroll)
	_wheel = element_wheel()
	add_child(_wheel)
	visible = false


## Cỡ chữ tiêu đề vừa bề ngang màn `vp_w` (20 px như "Chọn kỹ năng"; tiêu đề dài như "Hành Trang — mang theo một phép" hạ dần tới 11 px).
## Trả bề rộng dải tiêu đề (≥ 192 px, chữ + 24 px mỗi bên, không quá màn − 8 px).
func _fit_title(vp_w: float) -> float:
	var max_text := vp_w - 8.0 - 48.0
	var fs := 20
	_title.add_theme_font_size_override("font_size", fs)
	while fs > 11 and label_size(_title).x > max_text:
		fs -= 1
		_title.add_theme_font_size_override("font_size", fs)
	return clampf(label_size(_title).x + 48.0, 192.0, vp_w - 8.0)


## Dải tiêu đề 9-slice HD (`ui/bang_tieu_de.png`: thoi + gạch nghệ hai đầu, lề 128/32 px texture) — dùng chung cho Miếu, Tạm dừng,
## Kết quả. Vẽ trong `_draw` của Control (StyleBoxHD).
static func title_panel() -> Control:
	var p := Control.new()
	p.name = "BangTieuDe"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TITLE_TEX):
		var tex := load(TITLE_TEX) as Texture2D
		var meta := UiKit.meta_of(TITLE_TEX)
		var le: Dictionary = meta.get("le_9_slice", {"trai": 128, "phai": 128, "tren": 32, "duoi": 32})
		var m := Vector4(float(le.get("trai", 128)), float(le.get("tren", 32)), float(le.get("phai", 128)), float(le.get("duoi", 32)))
		var k := UiKit.ti_le(meta)
		p.draw.connect(func() -> void:
			StyleBoxHD.draw_nine_on(p, tex, Rect2(Vector2.ZERO, tex.get_size()), Rect2(Vector2.ZERO, p.size), m, k))
	return p


## Bánh xe Ngũ hành nhỏ (`ui/banh_xe_ngu_hanh.png`: nền + lớp sáng của hành đã có kỹ năng). `world` null = chỉ nền.
static func element_wheel() -> Control:
	var c := Control.new()
	c.name = "BanhXe"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(46, 46)
	c.set_meta("lit", PackedStringArray())
	c.draw.connect(func() -> void:
		var base := UiKit.cell(WHEEL_TEX, 0)
		if base == null:
			return
		var r := Rect2(Vector2.ZERO, c.size)
		c.draw_texture_rect(base, r, false)
		var order: Array = UiKit.meta_of(WHEEL_TEX).get("thu_tu", ["nen", "sang_kim", "sang_thuy", "sang_moc", "sang_hoa", "sang_tho"])
		for h: String in c.get_meta("lit", PackedStringArray()):
			var i := order.find("sang_" + h)
			if i > 0:
				c.draw_texture_rect(UiKit.cell(WHEEL_TEX, i), r, false))
	return c


## Hành đã có kỹ năng (để thắp bánh xe).
static func owned_elements(world: World) -> PackedStringArray:
	var out := PackedStringArray()
	if world == null:
		return out
	for id: String in world.skills.stacks:
		if world.rules.skills.has(id):
			var h := Skills.element_of(world.rules, id)
			if h != "" and not out.has(h):
				out.append(h)
	return out


func _process(delta: float) -> void:
	_clock += delta
	if not _preload_req.is_empty():
		_collect_preload()
	if not visible or _title == null:
		return
	if not _build_queue.is_empty():
		_build_card(_build_queue.pop_front())
	var row := SHINE_ROW if int(_clock * SHINE_HZ * 2.0) % 2 == 1 else int(TIER_ROW["than"])
	for at in _shine:
		at.region = Rect2(0, row * at.region.size.y, at.region.size.x, at.region.size.y)
	_rays.queue_redraw()
	if rc == null or rc.world == null or not (rc.world.is_awaiting() and rc.world.awaiting_kind == kind):
		close()
		return
	_update_nudge()
	if _reroll_queued and reroll_wait() <= 0.0:
		_reroll_queued = false
		_do_reroll()


## Mở màn với bộ thẻ `options` cho quyết định `p_kind` (RunDecision.CARD / RunDecision.START_BONUS).
func open(options: PackedStringArray, p_kind: String = RunDecision.CARD) -> void:
	drain_preload()   # nạp nền chưa xong (phòng rất ngắn): chờ nốt ở đây thay vì nạp đồng bộ lần hai
	_ensure_built()
	kind = p_kind
	_options = options
	_kill_flips()
	for c in _cards:
		c.queue_free()
	_cards.clear()
	_shine.clear()
	var vp := UiKit.view_size(self)
	_dim.offset_top = top_inset
	_rays.offset_top = top_inset
	var block_h := options.size() * (CARD_SIZE.y + CARD_GAP) - CARD_GAP
	var top := roundf(maxf(118.0, (vp.y - block_h) / 2.0 + 28.0))
	_title.text = tr("ui.chon_the.tieu_de")
	var room := rc.world.state.room_index if rc != null and rc.world != null else 1
	if kind == RunDecision.START_BONUS:
		_title.text = UiKit.tr_or("ui.hanh_trang.tieu_de", "Hành Trang — mang theo một phép")
		var tier := MetaEffects.start_bonus_tier(rc.world.rules, rc.world.state) if rc != null and rc.world != null else Skills.THUONG
		_subtitle.text = UiKit.trf("ui.hanh_trang.phu_de", "Mặt Trống ban %d phép bậc %s · mang vào lượt này",
			[options.size(), UiKit.tr_or("bac." + tier, tier)])
	elif rc != null and rc.world != null and rc.world.room.card_context == "market":
		# Món "Kỹ năng Quý" ở Chợ phiên: không phải thẻ sạch phòng (Pixel 3 28/10: dòng phụ ghi "Phòng 11 đã sạch").
		_subtitle.text = UiKit.trf("ui.chon_the.phu_de_cho", "Ông Lão Chài bày %d phép Quý · chọn một", [options.size()])
	else:
		_subtitle.text = UiKit.trf("ui.chon_the.phu_de", "Phòng %d đã sạch · lấy một phép cho lượt này", [room])
	var tw := _fit_title(vp.x)
	_title_bg.position = Vector2(roundf((vp.x - tw) / 2.0), top - 49.0)
	_title_bg.size = Vector2(tw, 24)
	_title.position = Vector2(0, top - 50.0)
	_title.size = Vector2(vp.x, 24)
	_subtitle.position = Vector2(0, top - 23.0)
	_subtitle.size = Vector2(vp.x, 10)
	# perf/giat-khung (Pixel 3 16/11: mở bảng 11–19 ms lúc sạch phòng): dựng thẻ đầu ngay, các thẻ sau mỗi khung một thẻ — thẻ i lật sau
	# FLIP_GAP·i (≥ 80 ms) nên dựng trễ 1–2 khung không đổi gì trên màn. Mọi đường cần đủ thẻ (`choose`, `card_index`, đổi thẻ) gọi
	# `_finish_build()` trước.
	_build_queue.clear()
	_build_top = top
	_build_vp = vp
	_open_clock = _clock
	_build_card(0)
	for i in range(1, options.size()):
		_build_queue.append(i)
	_rays_center = Vector2(vp.x / 2.0, top + block_h - CARD_SIZE.y / 2.0)
	_ready_at = _clock + FLIP_GAP * maxi(0, options.size() - 1) + FLIP_TIME + GUARD_TIME
	_reroll.size = Vector2(100, 36)
	_reroll.position = Vector2(roundf((vp.x - 100.0) / 2.0), top + block_h + 16.0)
	# góc dưới phải, cách thẻ cuối 22 px (review M1 F: 12 px trông dính vào thẻ 3); 06 §0 bảng "Giữ bố cục: bánh xe Ngũ hành".
	_wheel.position = Vector2(vp.x - 52.0, top + block_h + 22.0)
	_wheel.set_meta("lit", owned_elements(rc.world if rc != null else null))
	_wheel.queue_redraw()
	_reroll_queued = false
	_reroll_nudge_t = -1.0
	_update_reroll()
	visible = true


var _build_queue: Array[int] = []
var _build_top: float = 0.0
var _build_vp: Vector2 = Vector2.ZERO
var _open_clock: float = 0.0


func _build_card(i: int) -> void:
	if i >= _options.size():
		return
	var card := make_card(_options[i], rc.world if rc != null else null)
	card.position = Vector2(roundf((_build_vp.x - CARD_SIZE.x) / 2.0), _build_top + i * (CARD_SIZE.y + CARD_GAP))
	card.pivot_offset = CARD_SIZE / 2.0
	card.scale = Vector2(0.0, 1.0)
	card.pressed.connect(_on_card.bind(i))
	add_child(card)
	_cards.append(card)
	var bg := card.get_node_or_null("Nen") as TextureRect
	if bg != null and bool(card.get_meta("than", false)) and bg.texture is AtlasTexture:
		_shine.append(bg.texture as AtlasTexture)
	if is_inside_tree():
		var twn := create_tween()
		twn.tween_interval(maxf(0.0, FLIP_GAP * i - (_clock - _open_clock)))
		twn.tween_callback(_flip_sound.bind(_options[i]))
		twn.tween_property(card, "scale", Vector2.ONE, FLIP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_flip_tweens.append(twn)
	else:
		card.scale = Vector2.ONE


## Dựng nốt các thẻ còn chờ (theo thứ tự) — trước khi chọn / tìm thẻ / đóng.
func _finish_build() -> void:
	while not _build_queue.is_empty():
		_build_card(_build_queue.pop_front())


func close() -> void:
	_build_queue.clear()
	visible = false
	_reroll_queued = false
	_kill_flips()
	for c in _cards:
		c.queue_free()
	_cards.clear()
	_shine.clear()


## Hủy tween lật còn chờ: chọn / đổi thẻ khi thẻ sau chưa lật thì tiếng lật của thẻ đã biến mất không phát nữa (sửa bởi E,
## bot lượt 3: lật "ma" sau khi chọn còn làm rò AudioStreamPlayback lúc thoát).
func _kill_flips() -> void:
	for t in _flip_tweens:
		if t != null and t.is_valid():
			t.kill()
	_flip_tweens.clear()


## Chọn thẻ thứ i (0..n-1) như người chạm. `force` bỏ qua chống chạm nhầm (kịch bản `chon N` khi GUI giữ quyết định).
func choose(i: int, force: bool = false) -> bool:
	if not visible or i < 0 or i >= _options.size():
		return false
	_finish_build()
	if not force and _clock < _ready_at:
		return false
	if rc != null and rc.submit_decision(kind, i):
		UiKit.ui_sound(self, "sfx_chon_the")
		if i < _cards.size():
			stamp_ghost(self, _cards[i], "tron" if bool(_cards[i].get_meta("than", false)) else "vuong")
			_cards.remove_at(i)
		close()
		return true
	return false


## Thẻ vừa chọn: tách khỏi màn (nút tắt, không bấm/không tìm thấy được nữa), đóng dấu triện son rồi mờ đi trong 0,4 s — trên lớp cha của
## màn (`host.get_parent()`), nên màn chọn thẻ đóng ngay mà người chơi vẫn thấy "đóng dấu".
static func stamp_ghost(host: Control, card: Button, seal: String) -> void:
	var parent := host.get_parent()
	if parent == null or not host.is_inside_tree():
		return
	var gpos := card.global_position
	host.remove_child(card)
	parent.add_child(card)
	card.global_position = gpos
	card.disabled = true
	card.tooltip_text = ""
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.scale = Vector2.ONE
	var tex := UiKit.cell(SEAL_TEX, 1 if seal == "tron" else 0)
	if tex != null:
		var s := TextureRect.new()
		s.texture = tex
		s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s.stretch_mode = TextureRect.STRETCH_SCALE
		s.size = Vector2(40, 40)
		s.pivot_offset = s.size / 2.0
		s.position = Vector2(CARD_SIZE.x - 50.0, CARD_SIZE.y - 44.0)
		s.rotation_degrees = -8.0
		s.scale = Vector2(1.4, 1.4)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(s)
		var ts := card.create_tween()
		ts.tween_property(s, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var tw := card.create_tween()
	tw.tween_interval(0.28)
	tw.tween_property(card, "modulate:a", 0.0, 0.14)
	tw.tween_callback(card.queue_free)


func _input(ev: InputEvent) -> void:
	if visible:
		_tap.feed(ev, _clock)


## Nút thẻ `pressed` (chạm / chuột thật): chỉ chạm đúng nghĩa, ngón đặt sau khi thẻ cuối lật xong + TAP_GUARD.
func _on_card(i: int) -> void:
	if not tap_ok():
		return
	choose(i)


## Lần nhấc ngón vừa rồi có được chọn thẻ không (TapGuard + mốc lật xong) — test.
func tap_ok() -> bool:
	return _tap.is_tap(_ready_at - GUARD_TIME + TAP_GUARD, _clock)


func tap_guard() -> TapGuard:
	return _tap


func clock() -> float:
	return _clock


## Còn bao nhiêu giây chống chạm nhầm (0 = chạm được ngay). main.gd dùng để giữ kịch bản `nut <tên thẻ>`.
func time_until_ready() -> float:
	return maxf(0.0, _ready_at - _clock) if visible else 0.0


## Chỉ số của nút thẻ đang hiện (0..n-1), −1 nếu `b` không phải thẻ của màn này.
func card_index(b: Button) -> int:
	_finish_build()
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


## Tia nghệ sau thẻ (mockup_the): `ui/tia_nen.png` alpha 0,35, xoay chậm ≤ 6°/s quanh thẻ cuối.
func _draw_rays() -> void:
	var tex := UiKit._res(RAYS_TEX) as Texture2D
	if tex == null:
		return
	var sz := Vector2(450, 450)
	_rays.draw_set_transform(_rays_center - Vector2(0, _rays.offset_top), deg_to_rad(_clock * RAYS_DEG_S), Vector2.ONE)
	_rays.draw_texture_rect(tex, Rect2(-sz / 2.0, sz), false, Color(1, 1, 1, 0.35))
	_rays.draw_set_transform(Vector2.ZERO)


## Nền thẻ theo bậc (`ui/the_ky_nang.png`, hàng theo bậc, 880 × 312 px texture → 220 × 78 px logic). null nếu thiếu hình.
static func card_texture(bac: String) -> AtlasTexture:
	var tex := UiKit._res(CARD_SHEET) as Texture2D
	if tex == null:
		return null
	var kp := UiKit.khung_px(UiKit.meta_of(CARD_SHEET), Vector2i(880, 312))
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(0, int(TIER_ROW.get(bac, 0)) * kp.y, kp.x, kp.y)
	return at


## Vùng `_px` của khung_hinh.json › ui/the_ky_nang.png → px logic (× ti_le); thiếu thì `fb` (đã là px logic).
static func _area(meta: Dictionary, key: String, fb: Rect2) -> Rect2:
	var v: Variant = meta.get(key, null)
	var k := UiKit.ti_le(meta)
	if v is Array and (v as Array).size() >= 4:
		return Rect2(float(v[0]) * k, float(v[1]) * k, float(v[2]) * k, float(v[3]) * k)
	return fb


## Một thẻ 220 × 78 cho id kỹ năng / Song Kỹ / Thần khí / "tr_hoi_15" / "heal" (Miếu). Dùng chung cho màn chọn thẻ và màn Miếu.
## `world` = null: không có "Lần 2/3", "» đủ cặp". `extra` (tuỳ chọn): {bac, ten, mo_ta, nhan (chữ nhãn bậc), chan (chữ chân trái)} ghi đè.
static func make_card(id: String, world: World, extra: Dictionary = {}) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = CARD_SIZE
	b.size = CARD_SIZE
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var rules := world.rules if world != null else null
	var bac := "thuong"
	if rules != null:
		var tb := Skills.tier_of(rules, id)
		bac = tb if tb != "" else ("than" if id.begins_with("tk_") or id.begins_with("sk_") else "thuong")
	elif id.begins_with("tk_") or id.begins_with("sk_"):
		bac = "than"
	bac = str(extra.get("bac", bac))
	b.set_meta("than", bac == "than")
	var meta := UiKit.meta_of(CARD_SHEET)
	var mau: Dictionary = meta.get("mau_chu", {})
	# bóng mực dưới thẻ (mockup: thẻ nổi trên phòng tối)
	var shadow := ColorRect.new()
	shadow.name = "Bong"
	shadow.color = Color(UiKit.MUC * 0.5, 0.6)
	var body := _area(meta, "o_the_px", Rect2(0, 6, 220, 72))
	shadow.position = body.position + Vector2(3.5, 4.5)
	shadow.size = body.size
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(shadow)
	var bg := TextureRect.new()
	bg.name = "Nen"
	bg.texture = card_texture(bac)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = CARD_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(bg)
	if bg.texture == null:
		var fallback := Panel.new()
		fallback.add_theme_stylebox_override("panel", UiKit.frame_style({"quy": UiKit.Frame.XANH_NGOC, "than": UiKit.Frame.VANG}.get(bac, UiKit.Frame.DONG)))
		fallback.position = body.position
		fallback.size = body.size
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(fallback)
	# nhãn bậc trên mộc
	var tab_rects: Dictionary = meta.get("o_nhan_px", {})
	var tab := Rect2(171, 0.5, 37.5, 12)
	if tab_rects.has(bac):
		var tv: Array = tab_rects[bac]
		var k := UiKit.ti_le(meta)
		tab = Rect2(float(tv[0]) * k, float(tv[1]) * k, float(tv[2]) * k, float(tv[3]) * k)
	var tier_text := str(extra.get("nhan", UiKit.tr_or(str(TIER_LABEL.get(bac, "bac.thuong")), bac))).to_upper()
	if tier_text != "":
		var tl := UiKit.label(tier_text, 6, Color(str(mau.get("nhan", "#EEE3C8"))), true)
		tl.name = "Bac"
		place_centered(tl, tab)
		b.add_child(tl)
	var o_icon := _area(meta, "o_bieu_tuong_px", Rect2(6, 8, 68, 68))
	var name_r := _area(meta, "vung_ten_px", Rect2(72.5, 17.5, 135, 16))
	var desc_r := _area(meta, "vung_mo_ta_px", Rect2(73, 34, 140, 21))
	var el_r := _area(meta, "o_hanh_px", Rect2(73, 57.5, 12, 12))
	var foot_r := _area(meta, "vung_chan_px", Rect2(88, 57.5, 120, 12))
	var icon_tex := UiKit.skill_icon(id)
	var hanh := Skills.element_of(rules, id) if rules != null and rules.skills.has(id) else ""
	var name_text := str(extra.get("ten", UiKit.skill_name(id)))
	b.tooltip_text = name_text   # lệnh kịch bản `nut <tên thẻ>` khớp theo chữ này
	if icon_tex != null:
		# ô 128 px → đĩa 272 px (×2,125 như mockup): vẽ vào o_bieu_tuong_px.
		var icon := UiKit.icon_rect(icon_tex, o_icon.size)
		icon.name = "Icon"
		icon.position = o_icon.position
		b.add_child(icon)
	else:
		var ab := UiKit.label(_initials(name_text), 18, UiKit.tier_color(bac), true)
		ab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ab.position = o_icon.position
		ab.size = o_icon.size
		b.add_child(ab)
	var title := UiKit.label(name_text, 13, Color(str(mau.get("ten", "#1C1814"))), true)
	title.name = "Ten"
	title.position = Vector2(name_r.position.x, name_r.position.y - 1.0)
	title.size = Vector2(CARD_SIZE.x - name_r.position.x - 10.0, name_r.size.y)
	title.clip_text = true
	# Tên dài (bản Anh dài hơn tới 30%, 05 §9: "Dragon Mother's Scale", "Đông Sơn Bronze Armour") hạ cỡ 13 → 10 px cho vừa ô, không cắt chữ.
	title.add_theme_font_size_override("font_size", UiKit.fit_px(name_text, 13, 10, CARD_SIZE.x - name_r.position.x - 10.0))
	b.add_child(title)
	var desc_text := str(extra.get("mo_ta", UiKit.skill_desc(id, rules)))
	# Đo hẹp hơn ô 2 px: Label ngắt dòng sớm hơn TextServer đo trần một chút (Pixel 3 30/10: "…chặn đạn / địch" dù đo vừa một dòng).
	var desc_fs := 7 if _line_count(desc_text, 7, desc_r.size.x - 2.0) <= 2 else 6
	desc_text = no_widow(desc_text, desc_fs, desc_r.size.x - 2.0)
	var desc := UiKit.label(desc_text, 7, Color(str(mau.get("mo_ta", "#3A3127"))))
	desc.name = "MoTa"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.position = desc_r.position
	desc.size = Vector2(desc_r.size.x, desc_r.size.y + 2.0)
	desc.custom_minimum_size = Vector2(desc_r.size.x, 0)
	desc.add_theme_constant_override("line_spacing", 0)
	if desc_fs != 7:
		desc.add_theme_font_size_override("font_size", desc_fs)
	b.add_child(desc)
	# chân thẻ: ký hiệu hành + tên hành / "Thần khí" — phải: Lần 2/3 hoặc » đủ cặp
	var el_key := hanh if hanh != "" else "tr"
	var el_tex := UiKit.element_icon(el_key)
	if el_tex != null:
		var el := UiKit.icon_rect(el_tex, el_r.size)
		el.name = "Hanh"
		el.position = el_r.position
		b.add_child(el)
	var left_text := str(extra.get("chan", ""))
	if left_text == "":
		if hanh != "" and hanh != "tr" and hanh != "trung_tinh":
			left_text = UiKit.trf("ui.chon_the.hanh", "Hành %s", [UiKit.tr_or("hanh.%s" % hanh, hanh.capitalize())])
		elif id.begins_with("tk_"):
			left_text = UiKit.tr_or("ui.chon_the.than_khi", "Thần khí")
		elif id == "heal" or id == "tr_hoi_15":
			left_text = UiKit.tr_or("ui.chon_the.hoi_mau", "Hồi máu")
		else:
			left_text = UiKit.tr_or("hanh.trung_tinh", "Trung tính")
	var lt := UiKit.label(left_text, 6, Color(str(mau.get("chan", "#4A3F31"))), true)
	lt.name = "HanhTen"
	place_centered(lt, Rect2(foot_r.position, Vector2(0, foot_r.size.y)), true)
	b.add_child(lt)
	var foot := PackedStringArray()
	var twin_name := ""
	if world != null and rules != null and rules.skills.has(id):
		var twin := Skills.completes_twin(rules, world.skills.stacks, id)
		if twin != "":
			twin_name = UiKit.skill_name(twin)
			foot.append(UiKit.trf("ui.chon_the.song_ky", "» đủ cặp %s", [twin_name]))
		var have := world.skills.count(id)
		var max_s := int((rules.skills[id] as Dictionary).get("chong_toi_da", 1))
		if have > 0 and twin_name == "":
			foot.append(UiKit.trf("ui.chon_the.lan", "Lần %d/%d", [have + 1, max_s]))
	if not foot.is_empty():
		var twin_col := twin_name != ""
		var f := UiKit.label(" · ".join(foot), 6, Color(str(mau.get("song_ky" if twin_col else "lan", "#BE3A26" if twin_col else "#6D5F45"))), true)
		f.name = "Chan"
		fit_footer(f, lt, foot_r, twin_name)
		b.add_child(f)
	# Story 007 vòng 2 (07 §10 draw call ≤ 60; bảng Miếu đo 86): lớp vẽ theo TEXTURE bằng z_index tương đối — mọi thẻ đang hiện vẽ bóng cùng
	# lúc, rồi nền thẻ, biểu tượng, ký hiệu hành, chữ theo phông → bảng 2–3 thẻ ~7 lô thay ~8 lô MỖI thẻ (mỗi lần đổi texture / phông là một
	# lô). Trong một thẻ các lớp không chồng nhau nên hình không đổi. Bảng khác của RunOverlay (`_open_panel`) đặt z cao hơn nên vẫn trên thẻ.
	for c: Node in b.get_children():
		if c is CanvasItem:
			(c as CanvasItem).z_index = int(CARD_Z.get(str(c.name), CARD_Z["Ten"]))
	return b


## Chữ phải chân thẻ (`f`: "» đủ cặp <Song Kỹ>" / "Lần 2/3") căn phải trong `foot_r`, KHÔNG lấn chữ hành bên trái (`lt`) — duyệt RC 30/10 S2:
## "Earth" + "» completes Đông Sơn Bronze Armour" đè nhau ("Eaxthcompletes…"). Không vừa thì lần lượt: bỏ tiền tố ("» Đông Sơn Bronze
## Armour"), hạ cỡ 6 → 5, cuối cùng cắt "…" trong bề rộng còn lại (chữ hành giữ nguyên). Khoảng hở tối thiểu FOOT_GAP px.
const FOOT_GAP := 4.0


static func fit_footer(f: Label, lt: Label, foot_r: Rect2, twin_name: String = "") -> void:
	var right := foot_r.end.x + 2.0
	var avail := right - (lt.position.x + label_size(lt).x + FOOT_GAP)
	var tries: Array = [[f.text, 6]]
	if twin_name != "":
		var short := UiKit.trf("ui.chon_the.song_ky_ngan", "» %s", [twin_name])
		tries.append([short, 6])
		tries.append([short, 5])
	else:
		tries.append([f.text, 5])
	var fm := Vector2.ZERO
	for tr: Array in tries:
		f.text = str(tr[0])
		f.add_theme_font_size_override("font_size", int(tr[1]))
		fm = label_size(f)
		if fm.x <= avail:
			break
	if fm.x > avail:
		f.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		f.clip_text = true
		fm.x = maxf(8.0, floorf(avail))
	f.size = fm
	f.position = Vector2(right - fm.x, foot_r.position.y + (foot_r.size.y - fm.y) / 2.0)


## z_index tương đối của lớp con trong thẻ (make_card) — gom lô theo texture / phông qua các thẻ.
const CARD_Z := {"Bong": 1, "Nen": 2, "Panel": 2, "Icon": 3, "Hanh": 4, "Bac": 5, "HanhTen": 5, "Chan": 5, "Ten": 6, "MoTa": 7}
## z của bảng RunOverlay (tạm dừng, hồi sinh, kết quả…) — trên mọi lớp của thẻ.
const PANEL_Z := 20


## Đặt nhãn đúng cỡ chữ, giữa ô `r` (hoặc chỉ giữa theo chiều dọc, mép trái tại r.x) — không dựa vào căn lề của Label (nhãn con của Button
## bị giãn cỡ khi vào cây, chữ lệch khỏi mộc nhãn bậc).
## Đo bằng phông + cỡ ghi đè của nhãn (ngoài cây cảnh `get_minimum_size` của Label còn dùng phông mặc định 16 px).
static func place_centered(l: Label, r: Rect2, left: bool = false) -> void:
	var m := label_size(l)
	l.size = m
	l.position = Vector2(r.position.x if left else r.position.x + (r.size.x - m.x) / 2.0, r.position.y + (r.size.y - m.y) / 2.0)


static func label_size(l: Label) -> Vector2:
	var f: Font = l.get_theme_font("font") if l.has_theme_font_override("font") else UiKit.regular()
	var fs := l.get_theme_font_size("font_size") if l.has_theme_font_size_override("font_size") else 10
	if f == null:
		return l.get_minimum_size()
	return Vector2(ceilf(f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x), ceilf(f.get_height(fs)))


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


## Các dòng của `text` khi ngắt theo bề rộng (phông thật, cùng cờ ngắt với `_line_count`).
static func wrap_lines(text: String, size: int, width: float) -> PackedStringArray:
	var out := PackedStringArray()
	var f := UiKit.regular()
	if f == null or text == "":
		out.append(text)
		return out
	var ts := TextServerManager.get_primary_interface()
	var rid := ts.create_shaped_text()
	ts.shaped_text_add_string(rid, text, f.get_rids(), size)
	var br := ts.shaped_text_get_line_breaks(rid, width, 0, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
	for i in range(0, br.size() - 1, 2):
		out.append(text.substr(br[i], br[i + 1] - br[i]).strip_edges())
	ts.free_rid(rid)
	return out


## Chống lẻ chữ dòng cuối (review M1 F: "…sát thương chí / mạng"): nếu dòng cuối chỉ còn MỘT chữ thì ngắt dòng cứng ("\n") trước chữ
## áp chót để kéo nó xuống cùng — chỉ khi không làm tăng số dòng. Tiếng Việt: một "chữ" = một âm tiết.
## 30/10 (ảnh duyệt 32 màn trên Pixel 3): bản trước nối hai chữ cuối bằng dấu cách không ngắt U+00A0 — chạy đúng trên Mac nhưng trên Android
## TextServer không có dữ liệu ICU, U+00A0 vẫn bị coi là chỗ ngắt ("…chặn đạn / địch", "…vẫn có tác / dụng)"); ngắt cứng thì máy nào cũng giữ.
static func no_widow(text: String, size: int, width: float) -> String:
	var lines := wrap_lines(text, size, width)
	if lines.size() < 2 or lines[lines.size() - 1].find(" ") >= 0:
		return text
	var t := text.rstrip(" ")
	var cut := t.rfind(" ")
	if cut <= 0:
		return text
	var cut2 := t.rfind(" ", cut - 1)
	if cut2 <= 0 or t.substr(cut2, cut - cut2).contains("\n"):
		return text
	var joined := t.substr(0, cut2) + "\n" + t.substr(cut2 + 1)
	if wrap_lines(joined, size, width).size() > lines.size():
		return text
	return joined


func _update_reroll() -> void:
	_reroll_value = ""
	if rc == null or rc.world == null or kind != RunDecision.CARD:
		_reroll.visible = false   # Hành Trang: không đổi thẻ (World chỉ nhận `reroll` khi chờ CARD)
		return
	if rc.world.room != null and rc.world.room.card_context == "co_dinh":
		_reroll.visible = false   # phòng 0: bộ thẻ cố định, không đổi thẻ (05 §7.1, API §19)
		return
	var st := rc.world.state
	var max_total := int(RulesData.num(rc.world.rules.player, "doi_the/toi_da", 4.0))
	_reroll_main.text = UiKit.tr_or("ui.chon_the.doi_the", "Đổi thẻ")
	if st.rerolls_used < max_total:
		if st.rerolls_free > 0:
			_reroll_value = "free"
			_reroll_sub.text = UiKit.trf("ui.chon_the.doi_mien_phi", "còn %d lượt miễn phí", [st.rerolls_free])
		elif not st.reroll_paid_used:
			# Quảng cáo chỉ qua RunController (một đường, test thay `ads_provider`; bản phát hành 1.0: KiemTien tắt → không có).
			if rc != null and rc.ad_available("doi_the"):
				_reroll_value = "ad"
				_reroll_sub.text = tr("ui.chon_the.doi_qc")
			elif int(Profile.data().get("ngoc_trai", 0)) >= 10:
				_reroll_value = "gem"
				_reroll_sub.text = tr("ui.chon_the.doi_ngoc")
	_reroll.visible = _reroll_value != ""


## Chạm Đổi thẻ. Thẻ còn đang lật (`reroll_wait() > 0`): KHÔNG bỏ im lặng (báo cáo bot lượt 1 — kết quả kịch bản đổi theo `--toc`,
## người chơi chạm không thấy gì) mà nhận chạm: nút rung nhẹ + dòng "đợi thẻ lật…", đổi ngay khi thẻ cuối lật xong.
func _on_reroll() -> void:
	if _reroll_value == "" or _reroll_queued:
		return
	if reroll_wait() > 0.0:
		_reroll_queued = true
		_reroll_nudge_t = _clock
		UiKit.ui_sound(self)
		return
	_do_reroll()


## Còn bao nhiêu giây tới khi Đổi thẻ có hiệu lực (thẻ cuối lật xong; không tính 0,3 s chống chạm nhầm của thẻ). 0 = đổi ngay.
func reroll_wait() -> float:
	return maxf(0.0, _ready_at - GUARD_TIME - _clock) if visible else 0.0


## Đã nhận chạm Đổi thẻ, đang chờ thẻ lật xong (test / main.gd).
func reroll_pending() -> bool:
	return _reroll_queued


## Nút Đổi thẻ (main.gd: lệnh kịch bản `nut Đổi thẻ` chờ đổi xong rồi mới chạy dòng sau).
func reroll_button() -> Button:
	return _reroll


func _update_nudge() -> void:
	if _reroll == null or _reroll_sub == null:
		return
	var el := _clock - _reroll_nudge_t
	if _reroll_nudge_t >= 0.0 and (_reroll_queued or el < 0.15):
		# rung ngang 2 px tắt dần trong 0,15 s (in khắc: dời bản, không mờ)
		var k := clampf(1.0 - el / 0.15, 0.0, 1.0)
		_reroll.pivot_offset = _reroll.size / 2.0
		_reroll.rotation = 0.0
		_reroll.position.x = roundf((UiKit.view_size(self).x - 100.0) / 2.0) + 2.0 * k * sin(el * 90.0)
		_reroll_sub.text = UiKit.tr_or("ui.chon_the.doi_cho", "đợi thẻ lật…")
	elif _reroll_nudge_t >= 0.0:
		_reroll_nudge_t = -1.0
		_reroll.position.x = roundf((UiKit.view_size(self).x - 100.0) / 2.0)
		_update_reroll()


func _do_reroll() -> void:
	if _reroll_value == "":
		return
	UiKit.ui_sound(self)
	var v := _reroll_value
	# Quảng cáo (story 004: Monetization Stub): xin qua RunController — chỉ ghi `ad` khi quảng cáo trả ok (07 §7).
	if v == "ad":
		if rc != null:
			rc.request_ad(RunDecision.REROLL, "doi_the")
		return
	if rc != null and rc.submit_decision(RunDecision.REROLL, v) and v == "gem":
		Profile.data()["ngoc_trai"] = int(Profile.data()["ngoc_trai"]) - 10
		Profile.save()
