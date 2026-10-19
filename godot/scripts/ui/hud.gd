class_name Hud
extends CanvasLayer
## HUD trong lượt (docs/05 §3): dải trên 40 px + đệm vùng an toàn.
##   Trái, hàng 1: thanh máu 84 × 8 (đỏ son, viền đồng; phần vừa mất nhạt dần — "vệt máu") + số "72/120" (phông số pixel) NGAY BÊN PHẢI
##     thanh (không đè thanh). Máu ≤ 25%: thanh nhấp.
##   Trái, hàng 2: thanh Long Khí 84 × 5 (xanh ngọc); đầy thì nhấp sáng + rồng nhỏ + "×2" (gợi ý chạm đúp). Chạm đúp khi chưa đầy
##     (`ultimate_denied`): thanh rung ngang 0,15 s, ửng đỏ.
##   Giữa: "Phòng 7/20" (10 px; dịch sang phải khi khung hẹp để không chạm số máu) + hàng 2: biểu tượng chương + tên chương (8 px).
##   Phải: vỏ sò trong lượt (`ui/tien.png` + số, nảy khi nhặt) + nút ≡ (`ui/nut_nho.png`, vùng chạm 36 × 36, nằm trong
##     `rc.touch.excluded_rects`).
## Ngoài dải: thanh máu trùm đè **hàng tường 0** của phòng (16 px: tên 10 px + thanh 240 × 6, nền đen 50%, vạch đồng ở ngưỡng pha,
## phần vừa mất nhạt dần, chớp khi trùm bất tử chuyển pha) — chỉ khi trùm/trùm phụ còn sống; dải chữ thông báo giữa màn (12 px, nền đen
## 60%, 2,5 s, không chặn chạm): tên trùm khi xuất hiện, tên pha, Thần khí / Song Kỹ vừa nhận, gợi ý lần đầu (Hóa Rồng, Miếu).
## Lớp phủ màn (đọc `WorldView.juice`): tối 30% khi Hóa Rồng, viền đỏ khi trúng đòn, **đỏ viền cận chết** (máu ≤ 25%, nhấp nhịp tim),
## chớp trắng khi trùm chết.
## Cửa đồng nhô 8 px lên dải HUD (khung_hinh.json, luồng D): dải đục che mất phần đó nên HUD vẽ lại phần cửa nằm trong dải (`_door_top`).
## Cần điều khiển nổi (JoystickView) là con của lớp này để không rung theo màn.

signal pause_pressed

const BAND_H := 40.0
const HP_BAR := Rect2(6, 7, 84, 8)
const LK_BAR := Rect2(6, 21, 84, 5)
const GAP := 4.0
const BANNER_TIME := 2.5
const BANNER_BIG_TIME := 2.0
const DENY_TIME := 0.15
const CHIP_DELAY := 0.35            # vệt máu đứng yên rồi mới tụt
const CHIP_SPEED := 0.9             # tỉ lệ thanh / giây
const BOSS_BAR_W := 240.0
const BOSS_BAR_H := 6.0
const KEY_TIEN := "res://assets/ui/tien.png"
const KEY_HUD := "res://assets/ui/hud.png"
const KEY_NUT := "res://assets/ui/nut_nho.png"

var rc: RunController
var world_view: WorldView
var safe_top: float = 0.0

var _root: Control
var _screen_fx: Control
var _band: ColorRect
var _door_top: Control
var _bars: Control
var _boss: Control
var _hp_label: Label
var _room_label: Label
var _chapter_label: Label
var _shell_label: Label
var _lk_hint: Label
var _pause_btn: Button
var _edge: Control
var _banner: PanelContainer
var _banner_label: Label
var joystick_view: JoystickView
var _t: float = 0.0

var _hp_chip: float = 1.0           # tỉ lệ vệt máu (nhạt dần về tỉ lệ thật)
var _hp_chip_hold: float = 0.0
var _hp_last: float = -1.0          # -1 = chưa có khung nào (lượt mở lại với máu thiếu không vẽ vệt từ 100%)
var _boss_uid: int = 0
var _boss_chip: float = 1.0
var _boss_chip_hold: float = 0.0
var _boss_last: float = 1.0
var _deny_left: float = 0.0
var _shell_pop: float = 0.0
var _banners: Array[Dictionary] = []    # hàng đợi {text, big, time}
var _banner_left: float = 0.0
var _banner_total: float = 0.0
var _hints_shown: Dictionary = {}       # gợi ý đã hiện trong lượt này (05 §7.3: mỗi gợi ý một lần)


func _ready() -> void:
	layer = 5
	if rc == null:
		rc = get_parent() as RunController
	if world_view == null and rc != null:
		world_view = rc.get_node_or_null("WorldView") as WorldView
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	# Lớp phủ màn dưới dải HUD (tối khi Hóa Rồng, đỏ viền cận chết): vẽ trước dải để chữ HUD vẫn rõ.
	_screen_fx = _full_rect_control("ScreenFx")
	_screen_fx.draw.connect(_draw_screen_fx)
	_band = ColorRect.new()
	_band.color = UiKit.C_DEN
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_band)
	_door_top = _full_rect_control("DoorTop")
	_door_top.draw.connect(_draw_door_top)
	_bars = Control.new()
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	_root.add_child(_bars)
	_boss = _full_rect_control("BossBar")
	_boss.draw.connect(_draw_boss)
	_hp_label = UiKit.number_label("")
	_root.add_child(_hp_label)
	_lk_hint = UiKit.number_label("×2", UiKit.C_NGOC)
	_root.add_child(_lk_hint)
	_room_label = UiKit.label("", 10, UiKit.C_GIAY)   # thường (không đậm): "Phòng 20/20" + "120/120" vừa khung 270 px
	# Ghi rõ phông (đo bề rộng đúng cả ngoài cây cảnh); nét thường 10 px dấu cách hẹp → thêm 1 px nữa cho "Phòng 7/20" khỏi dính.
	var room_font := FontVariation.new()
	room_font.base_font = UiKit.regular()
	room_font.spacing_space = 1
	_room_label.add_theme_font_override("font", room_font)
	_room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_room_label)
	_chapter_label = UiKit.label("", 8, UiKit.C_XAM_SANG)
	_root.add_child(_chapter_label)
	_shell_label = UiKit.number_label("0", UiKit.C_GIAY)
	_root.add_child(_shell_label)
	_pause_btn = Button.new()
	_pause_btn.name = "NutTamDung"
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.custom_minimum_size = Vector2(36, 36)
	_pause_btn.size = Vector2(36, 36)
	_pause_btn.flat = true
	_pause_btn.tooltip_text = "≡"
	_pause_btn.draw.connect(_draw_pause_icon)
	_pause_btn.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		pause_pressed.emit())
	_root.add_child(_pause_btn)
	_banner = PanelContainer.new()
	_banner.name = "Banner"
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 5
	_banner.add_theme_stylebox_override("panel", sb)
	_banner_label = UiKit.label("", 12, UiKit.C_GIAY, true)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.add_child(_banner_label)
	_banner.visible = false
	_root.add_child(_banner)
	_edge = _full_rect_control("Edge")
	_edge.draw.connect(_draw_edge)
	joystick_view = JoystickView.new()
	joystick_view.name = "Joystick"
	joystick_view.rc = rc
	add_child(joystick_view)
	if rc != null:
		rc.events_emitted.connect(_on_events)
	_layout()


func _full_rect_control(n: String) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(c)
	return c


## Ô của nút ≡ (px logic) — main.gd đưa vào `rc.touch.excluded_rects`.
func pause_rect() -> Rect2:
	return Rect2(_pause_btn.position, _pause_btn.size)


func _layout() -> void:
	var vp := UiKit.view_size(_root)
	var top := safe_top
	_band.position = Vector2.ZERO
	_band.size = Vector2(vp.x, BAND_H + top)
	_bars.position = Vector2(0, top)
	_bars.size = Vector2(vp.x, BAND_H)
	# Số máu bên phải thanh, cùng hàng (05 §3 "Trái, hàng 1"); phông số cao 10 px, thanh 8 px → lệch lên 1 px cho cùng tâm.
	var hp_w := _text_w(_hp_label)
	_hp_label.position = Vector2(HP_BAR.end.x + GAP, top + HP_BAR.position.y - 1.0)
	_lk_hint.position = Vector2(LK_BAR.end.x + GAP + 14.0, top + LK_BAR.position.y - 3.0)
	# "Phòng N/20": giữa màn nếu đủ chỗ, không thì giữa khoảng trống từ số máu tới biểu tượng vỏ sò.
	var room_w := _text_w(_room_label)
	var left := HP_BAR.end.x + GAP + hp_w + GAP
	var right := shell_icon_center(vp.x).x - 4.0 - GAP
	var cx := clampf(vp.x / 2.0, left + room_w / 2.0, maxf(left + room_w / 2.0, right - room_w / 2.0))
	_room_label.position = Vector2(roundf(cx - room_w / 2.0), top + 6)
	_room_label.size = Vector2(room_w, 14)
	# Hàng 2 giữa: biểu tượng chương (12 px chừa trái) + tên chương 8 px, cùng tâm với chữ phòng.
	var ch_w := _text_w(_chapter_label)
	var row2_w := 14.0 + ch_w
	_chapter_label.position = Vector2(roundf(cx - row2_w / 2.0 + 14.0), top + 22)
	_pause_btn.position = Vector2(vp.x - 38, top + 2)
	var sc := 1.0 + 0.35 * _shell_pop
	_shell_label.pivot_offset = Vector2(0, 5)
	_shell_label.scale = Vector2(sc, sc)
	_shell_label.position = Vector2(vp.x - 56, top + 13)
	if _banner.visible:
		_layout_banner(vp)


## Dải thông báo: rộng theo chữ (tối đa 240 px, quá thì xuống dòng), giữa ngang, ở 36% chiều cao màn.
func _layout_banner(vp: Vector2) -> void:
	var bw := minf(vp.x - 24.0, 240.0)
	var f := _banner_label.get_theme_font("font")
	var natural := 120.0
	if f != null:
		natural = f.get_string_size(_banner_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _banner_label.get_theme_font_size("font_size")).x + 22.0
	var w := ceilf(minf(bw, natural))
	_banner_label.custom_minimum_size = Vector2(w - 20.0, 0)
	_banner_label.size = Vector2(w - 20.0, 0)
	_banner.size = Vector2(w, 0)
	_banner.reset_size()
	_banner.size.x = w
	_banner.position = Vector2(roundf((vp.x - _banner.size.x) / 2.0), roundf(vp.y * 0.36))


## Tâm biểu tượng vỏ sò (px logic, chưa cộng đệm an toàn — vẽ trong _bars đã dời xuống `safe_top`).
static func shell_icon_center(view_w: float) -> Vector2:
	return Vector2(view_w - 64, 18)


## Bề rộng chữ đo bằng chính phông + cỡ của nhãn (đúng cả khi nhãn ngoài cây cảnh, lúc get_minimum_size chưa có theme).
static func _text_w(l: Label) -> float:
	var f := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	if f == null:
		return l.get_minimum_size().x
	return ceilf(f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)


## Ô (px logic) chữ thật của số máu và chữ phòng — test kiểm không đè thanh máu / không chạm nhau.
func hp_label_rect() -> Rect2:
	return Rect2(_hp_label.position, Vector2(_text_w(_hp_label), 10))


func room_label_rect() -> Rect2:
	return Rect2(_room_label.position, Vector2(_text_w(_room_label), 12))


func _process(delta: float) -> void:
	_t += delta
	if rc == null or rc.world == null:
		return
	var w := rc.world
	var p := w.player
	_deny_left = maxf(0.0, _deny_left - delta)
	_shell_pop = maxf(0.0, _shell_pop - delta * 5.0)
	_hp_label.text = "%d/%d" % [maxi(0, p.hp), p.hp_max]
	var lk_max := float(p.stats.get("lk_max", 100.0))
	var full := p.long_khi >= lk_max - 0.001
	_lk_hint.visible = full
	# Nhấp nháy bằng độ sáng, alpha giữ 1 (alpha < 1 làm cột viền chung giữa "×" và "2" đậm thành vạch tối).
	var v := 0.55 + 0.45 * absf(sin(_t * 5.0))
	_lk_hint.modulate = Color(v, v, v, 1.0)
	_room_label.text = UiKit.trf("ui.hud.phong", "Phòng %d/%d", [w.state.room_index, int(w.rules.b("so_phong", 20.0))])
	_chapter_label.text = UiKit.tr_or("ui.hud.chuong_%d" % w.state.chapter, "Chương %d" % w.state.chapter)
	_shell_label.text = str(w.state.shells)
	_update_chips(delta, w)
	_update_banner(delta)
	_layout()
	_bars.queue_redraw()
	_boss.queue_redraw()
	_door_top.queue_redraw()
	_edge.queue_redraw()
	_screen_fx.queue_redraw()


## Vệt máu (người chơi, trùm): phần vừa mất đứng 0,35 s rồi tụt dần về tỉ lệ thật; hồi máu thì vệt theo ngay.
func _update_chips(delta: float, w: World) -> void:
	var p := w.player
	var k := clampf(float(p.hp) / maxf(1.0, float(p.hp_max)), 0.0, 1.0)
	if _hp_last < 0.0:
		_hp_last = k
		_hp_chip = k
	if k < _hp_last:
		_hp_chip_hold = CHIP_DELAY
		_hp_chip = maxf(_hp_chip, _hp_last)
	_hp_last = k
	_hp_chip_hold = maxf(0.0, _hp_chip_hold - delta)
	if _hp_chip < k:
		_hp_chip = k
	elif _hp_chip_hold <= 0.0:
		_hp_chip = move_toward(_hp_chip, k, CHIP_SPEED * delta)
	var b := w.get_boss()
	if b == null or not b.alive:
		_boss_uid = 0
		return
	var bk := clampf(b.hp / maxf(1.0, b.hp_max), 0.0, 1.0)
	if b.uid != _boss_uid:
		_boss_uid = b.uid
		_boss_chip = bk
		_boss_last = bk
	if bk < _boss_last:
		_boss_chip_hold = CHIP_DELAY
		_boss_chip = maxf(_boss_chip, _boss_last)
	_boss_last = bk
	_boss_chip_hold = maxf(0.0, _boss_chip_hold - delta)
	if _boss_chip_hold <= 0.0:
		_boss_chip = move_toward(_boss_chip, bk, CHIP_SPEED * 0.6 * delta)


# =====================================================================================================
# Sự kiện → thông báo, rung thanh
# =====================================================================================================

func _on_events(events: Array[Dictionary]) -> void:
	for e in events:
		match str(e["type"]):
			Events.ULTIMATE_DENIED:
				_deny_left = DENY_TIME
			Events.PICKUP_COLLECTED:
				_shell_pop = 1.0
			Events.LONG_KHI_FULL:
				hint_once("hoa_rong", UiKit.tr_or("ui.goi_y.hoa_rong", "Long Khí đầy — chạm nhanh hai lần để Hóa Rồng"))
			Events.BOSS_APPEARED:
				show_banner(UiKit.monster_name(str(e.get("kind", ""))).to_upper(), true)
			Events.PHASE_CHANGED:
				show_banner(_phase_text(e))
			Events.RELIC_GAINED:
				show_banner(UiKit.trf("ui.thong_bao.than_khi", "Thần khí: %s", [UiKit.skill_name(str(e.get("id", "")))]))
			Events.SKILL_TAKEN:
				if str(e.get("tier", "")) == "than":
					show_banner(UiKit.trf("ui.thong_bao.song_ky", "Song Kỹ: %s", [UiKit.skill_name(str(e.get("id", "")))]))
			Events.ROOM_STARTED:
				if str(e.get("room_type", "")) == "mieu":
					hint_once("mieu", UiKit.tr_or("ui.goi_y.mieu", "Miếu — đi tới bàn thờ để dâng hương"))


## Tên pha trùm (khóa dịch `phase_changed.name` của luồng B); chưa có khóa thì "<Tên trùm> nổi giận".
func _phase_text(e: Dictionary) -> String:
	var key := str(e.get("name", ""))
	if key != "":
		var s := TranslationServer.translate(key)
		if s != key:
			return s
	return UiKit.trf("ui.thong_bao.pha", "%s nổi giận!", [UiKit.monster_name(str(e.get("kind", "")))])


## Dải chữ thông báo giữa màn (05 §3): 12 px, nền đen 60%, 2,5 s; `big` = tên trùm 24 px vàng 2 s. Xếp hàng tối đa 3.
func show_banner(text: String, big: bool = false) -> void:
	if text == "":
		return
	if _banners.size() >= 3:
		_banners.pop_front()
	_banners.append({"text": text, "big": big})
	if _banner_left <= 0.0:
		_next_banner()


## Gợi ý theo ngữ cảnh: mỗi loại một lần trong lượt (05 §7.3).
func hint_once(id: String, text: String) -> void:
	if _hints_shown.has(id):
		return
	_hints_shown[id] = true
	show_banner(text)


func _next_banner() -> void:
	if _banners.is_empty():
		_banner.visible = false
		_banner_left = 0.0
		return
	var b: Dictionary = _banners.pop_front()
	var big := bool(b["big"])
	_banner_label.text = str(b["text"])
	_banner_label.add_theme_font_size_override("font_size", 24 if big else 12)
	_banner_label.add_theme_color_override("font_color", UiKit.C_VANG if big else UiKit.C_GIAY)
	_banner_total = BANNER_BIG_TIME if big else BANNER_TIME
	_banner_left = _banner_total
	_banner.visible = true
	_banner.modulate.a = 0.0
	_layout_banner(UiKit.view_size(_root))


func _update_banner(delta: float) -> void:
	if _banner_left <= 0.0:
		return
	_banner_left -= delta
	if _banner_left <= 0.0:
		_next_banner()
		return
	var into := _banner_total - _banner_left
	_banner.modulate.a = clampf(minf(into / 0.15, _banner_left / 0.3), 0.0, 1.0)


## Chữ đang hiện trên dải thông báo ("" nếu không có) — test + kịch bản.
func banner_text() -> String:
	return _banner_label.text if _banner.visible else ""


# =====================================================================================================
# Vẽ
# =====================================================================================================

func _draw_bar(c: CanvasItem, at: Vector2, size: Vector2, k: float, fill: Color, chip: float = -1.0) -> void:
	c.draw_rect(Rect2(at - Vector2(1, 1), size + Vector2(2, 2)), UiKit.C_DONG_SANG)
	c.draw_rect(Rect2(at, size), UiKit.C_DONG_TOI)
	if chip > k:
		c.draw_rect(Rect2(at, Vector2(roundf(size.x * clampf(chip, 0.0, 1.0)), size.y)), UiKit.C_GIAY)
	var wpx := roundf(size.x * clampf(k, 0.0, 1.0))
	if wpx > 0.0:
		c.draw_rect(Rect2(at, Vector2(wpx, size.y)), fill)
		# gờ sáng 1 px trên cùng cho thanh có khối
		c.draw_rect(Rect2(at, Vector2(wpx, 1)), fill.lightened(0.3))


func _draw_bars() -> void:
	if rc == null or rc.world == null:
		return
	var p := rc.world.player
	var hk := float(p.hp) / maxf(1.0, float(p.hp_max))
	var hcol := UiKit.C_DO_SON
	if hk <= Juice.NEAR_DEATH_RATIO and p.hp > 0:
		hcol = UiKit.C_DO_SON.lerp(UiKit.C_SAN_HO, 0.5 + 0.5 * sin(_t * 9.0))
	_draw_bar(_bars, HP_BAR.position, HP_BAR.size, hk, hcol, _hp_chip)
	var lk_max := float(p.stats.get("lk_max", 100.0))
	var k := p.long_khi / maxf(1.0, lk_max)
	var col := UiKit.C_NGOC
	var at := LK_BAR.position
	if p.state == Player.State.DRAGON:
		# Đang Hóa Rồng: thanh là thời gian rồng còn lại (cạn dần, bọt trắng).
		k = float(p.dragon_steps) / maxf(1.0, float(p.stats.get("dragon_steps", 120)))
		col = UiKit.C_BOT.lerp(UiKit.C_TRANG_NGA, 0.5 + 0.5 * sin(_t * 20.0))
	elif _deny_left > 0.0:
		at.x += roundf(sin(_deny_left * 120.0) * 2.0)
		col = UiKit.C_NGOC.lerp(UiKit.C_DO_SON, 0.6)
	elif k >= 0.999:
		col = UiKit.C_NGOC.lerp(UiKit.C_TRANG_NGA, 0.35 * absf(sin(_t * 5.0)))
	_draw_bar(_bars, at, LK_BAR.size, k, col)
	if k >= 0.999 and p.state != Player.State.DRAGON:
		var dragon := UiKit.cell(KEY_HUD, 0)
		if dragon != null:
			_bars.draw_texture(dragon, Vector2(LK_BAR.end.x + GAP - 2.0, LK_BAR.position.y - 6.0))
	# Biểu tượng chương (ui/hud.png ô 1) cạnh tên chương, hàng 2
	var chap := UiKit.cell(KEY_HUD, 1)
	if chap != null:
		_bars.draw_texture_rect(chap, Rect2(_chapter_label.position.x - 14.0, 19.0, 12, 12), false)
	var vp := UiKit.view_size(_root)
	var c := shell_icon_center(vp.x)
	var shell := UiKit.cell(KEY_TIEN, 0)
	if shell != null:
		_bars.draw_texture(shell, (c - Vector2(6, 6)).round())
	else:
		_bars.draw_circle(c, 4.0, UiKit.C_GIAY)


## Thanh máu trùm (05 §3): đè hàng tường 0 của phòng — nền đen 50%, tên 10 px, thanh 240 × 6, vạch đồng ở ngưỡng pha.
func _draw_boss() -> void:
	var b := current_boss()
	if b == null or world_view == null:
		return
	var o := world_view.room_offset
	var bg := Rect2(o.x, o.y, WorldView.ROOM_W, 16.0)
	_boss.draw_rect(bg, Color(0, 0, 0, 0.5))
	var f := UiKit.bold()
	var name := UiKit.monster_name(b.kind)
	if f != null:
		_boss.draw_string(f, Vector2(o.x + 8.0, o.y + 8.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiKit.C_DONG_BONG)
	var bar := Rect2(o.x + 8.0, o.y + 10.0, BOSS_BAR_W, BOSS_BAR_H - 2.0)
	var k := clampf(b.hp / maxf(1.0, b.hp_max), 0.0, 1.0)
	var col := UiKit.C_DO_SON
	if b.invuln_steps > 0:
		col = UiKit.C_DO_SON.lerp(UiKit.C_TRANG_NGA, 0.5 + 0.5 * sin(_t * 30.0))
	_draw_bar(_boss, bar.position, bar.size, k, col, _boss_chip if _boss_uid == b.uid else -1.0)
	for th in boss_marks(b):
		var x := roundf(bar.position.x + bar.size.x * th)
		_boss.draw_rect(Rect2(x, bar.position.y - 1.0, 1, bar.size.y + 2.0), UiKit.C_DONG_BONG)


## Trùm đang có thanh máu (null nếu không có / đã chết).
func current_boss() -> Enemy:
	if rc == null or rc.world == null or rc.world.is_room_pending():
		return null
	var b := rc.world.get_boss()
	return b if b != null and b.alive else null


## Vạch trên thanh máu trùm = ngưỡng pha thật của trùm (`phase_thresholds`, thường 66% / 33% — 05 §3). Trùm một pha (Thuồng Luồng)
## không có vạch: vạch giả sẽ khiến người chơi chờ một lần đổi pha không bao giờ tới (ghi chú luồng B M1).
static func boss_marks(b: Enemy) -> PackedFloat32Array:
	return b.phase_thresholds


## Phần cửa đồng nằm trong dải HUD (8 px hoa văn trống đồng trên cùng của cua_dong.png) — vẽ trên nền dải, dưới thanh/chữ.
func _draw_door_top() -> void:
	var r := door_top_rect()
	if r.size.y <= 0.0:
		return
	var info := world_view.door_draw_info()
	var src: Rect2 = info["src"]
	var dest: Rect2 = info["dest"]
	var k := src.size.y / maxf(1.0, dest.size.y)
	_door_top.draw_texture_rect_region(info["tex"] as Texture2D, r, Rect2(src.position, Vector2(src.size.x, r.size.y * k)))


## Ô (px logic) của phần cửa vẽ trong dải HUD; cỡ 0 nếu không có cửa hoặc cửa không nhô lên dải.
func door_top_rect() -> Rect2:
	if world_view == null:
		return Rect2()
	var info := world_view.door_draw_info()
	if info.is_empty():
		return Rect2()
	var dest: Rect2 = info["dest"]
	var band_bottom := BAND_H + safe_top
	var h := minf(dest.size.y, band_bottom - dest.position.y)
	if h <= 0.0:
		return Rect2()
	return Rect2(dest.position, Vector2(dest.size.x, h))


func _draw_pause_icon() -> void:
	var s := _pause_btn.size
	var icon := UiKit.cell(KEY_NUT, 1)
	if icon != null:
		_pause_btn.draw_texture(icon, ((s - Vector2(16, 16)) / 2.0).round())
		return
	for i in 3:
		var y := roundf(s.y / 2.0 - 5.0 + i * 5.0)
		_pause_btn.draw_rect(Rect2(s.x / 2.0 - 7.0, y, 14, 2), UiKit.C_GIAY)


## Viền đỏ mờ dần vào trong: `layers` dải, dải ngoài đậm nhất.
static func _vignette(c: CanvasItem, vp: Vector2, col: Color, depth: float, layers: int = 6) -> void:
	var step := depth / float(layers)
	for i in layers:
		var f := 1.0 - float(i) / float(layers)
		var a := col.a * f * (0.5 + 0.5 * f)
		var cc := Color(col, a)
		var d := step * i
		c.draw_rect(Rect2(0, d, vp.x, step), cc)
		c.draw_rect(Rect2(0, vp.y - d - step, vp.x, step), cc)
		c.draw_rect(Rect2(d, d + step, step, vp.y - 2.0 * (d + step)), cc)
		c.draw_rect(Rect2(vp.x - d - step, d + step, step, vp.y - 2.0 * (d + step)), cc)


## Dưới dải HUD: tối màn 30% đầu Hóa Rồng (0,1 s), đỏ viền cận chết nhấp theo nhịp tim (≈ 80 nhịp/phút, nhịp đôi).
func _draw_screen_fx() -> void:
	if world_view == null or world_view.juice == null:
		return
	var j := world_view.juice
	var vp := _screen_fx.size
	if j.dark_left > 0.0:
		_screen_fx.draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.3 * j.dark_left / j.dark_total))
	if j.near_death_k > 0.01:
		var beat := fmod(_t * 1.35, 1.0)
		var pulse := maxf(exp(-beat * 9.0), 0.7 * exp(-absf(beat - 0.22) * 14.0))
		var a := j.near_death_k * (0.55 + 0.35 * pulse)
		_vignette(_screen_fx, vp, Color(UiKit.C_DO_SON.darkened(0.15), a), 40.0, 10)


## Trên cùng: viền đỏ mép màn 0,2 s khi trúng đòn (02 §12), chớp trắng khi trùm chết.
func _draw_edge() -> void:
	if world_view == null or world_view.juice == null:
		return
	var j := world_view.juice
	var vp := _edge.size
	if j.red_edge_left > 0.0:
		_vignette(_edge, vp, Color(UiKit.C_DO_SON, 0.75 * j.red_edge_left / j.red_edge_total), 20.0, 6)
	if j.white_left > 0.0:
		_edge.draw_rect(Rect2(Vector2.ZERO, vp), Color(UiKit.C_TRANG_NGA, 0.45 * j.white_left / j.white_total))
