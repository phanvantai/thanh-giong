class_name RunOverlay
extends CanvasLayer
## Lớp phủ của lượt chơi (docs/07 §3.3): chọn thẻ (CardPick), Miếu (ShrinePick), Tạm dừng, Hồi sinh?, Kết quả (05 §4.5–§4.8).
## Nghe `rc.decision_requested` / `rc.run_finished` / `rc.events_emitted`; mọi lựa chọn → `rc.submit_decision(...)`.
## - Tạm dừng: lưới biểu tượng kỹ năng đang có (chạm xem tên + mô tả + số chồng), Thần khí, chỉ số (công, tốc đánh, chí mạng,
##   giảm sát thương); Tiếp tục, Bỏ lượt (hai lần chạm). Cài đặt / Lưu và về Làng: M2 (chưa có Làng).
## - Kết quả (tối thiểu M1): THẮNG / THUA / BỎ LƯỢT hoặc "QUA PHÒNG 10" (hết lát cắt M1), chương + phòng xa nhất, thời gian, quái hạ,
##   vỏ sò (chạy số); khi thua: "Bị hạ bởi: <quái> (<đòn>)" + một mẹo theo nguyên nhân (`data/meo.json`); nút Chơi lại.
## - Hết lát cắt M1 (`slice_end_room`, mặc định 10; main.gd `--het-sau=N`, 0 = chơi tiếp): vào phòng N+1 thì bỏ lượt và hiện Kết quả.

signal restart_requested

const TIPS_PATH := "res://data/meo.json"
const SLICE_END_DEFAULT := 10

var rc: RunController
var card_pick: CardPick
var shrine_pick: ShrinePick
var slice_end_room: int = SLICE_END_DEFAULT
var _root: Control
var _panel: PanelContainer
var _panel_kind: String = ""        # "" | "tam_dung" | "hoi_sinh" | "ket_qua"
var _last_hit: Dictionary = {}      # sự kiện player_hit cuối cùng ("Bị hạ bởi")
var _last_hit_source: String = ""
var _abandon_armed: bool = false
var _kills: int = 0
var _slice_done: bool = false
var _detail: Label                  # Tạm dừng: mô tả kỹ năng đang chọn
var _count_label: Label             # Kết quả: vỏ sò chạy số
var _count_target: int = 0
var _count_t: float = 0.0


func _ready() -> void:
	layer = 10
	if rc == null:
		rc = get_parent() as RunController
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	card_pick = CardPick.new()
	card_pick.name = "CardPick"
	card_pick.rc = rc
	_root.add_child(card_pick)
	shrine_pick = ShrinePick.new()
	shrine_pick.name = "ShrinePick"
	shrine_pick.rc = rc
	_root.add_child(shrine_pick)
	if rc != null:
		rc.decision_requested.connect(_on_decision)
		rc.run_finished.connect(_on_finished)
		rc.events_emitted.connect(_on_events)


## Tên màn hiện tại cho lệnh kịch bản `kiem man_hinh`.
func screen_name() -> String:
	if _panel_kind != "":
		return _panel_kind
	var w := rc.world if rc != null else null
	if w != null and w.is_awaiting():
		match w.awaiting_kind:
			RunDecision.CARD:
				return "chon_the"
			RunDecision.SHRINE:
				return "mieu"
		return "hoi_sinh"
	return "phong"


func _process(delta: float) -> void:
	# Quyết định đến từ nguồn khác (kịch bản, bot, phím) thì đóng bảng Hồi sinh.
	if _panel_kind == "hoi_sinh" and rc != null and rc.world != null and not (rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE):
		_close_panel()
	if _count_label != null and is_instance_valid(_count_label) and _count_t < 1.0:
		_count_t = minf(1.0, _count_t + delta / 0.8)
		_count_label.text = UiKit.trf("ui.ket_qua.vo_so", "Vỏ sò: %d", [roundi(_count_target * _count_t)])


func _on_decision(kind: String, options: Variant) -> void:
	match kind:
		RunDecision.CARD:
			card_pick.open(options as PackedStringArray)
		RunDecision.SHRINE:
			shrine_pick.open(options)
		RunDecision.REVIVE:
			_show_revive(options)


func _on_events(events: Array[Dictionary]) -> void:
	for e in events:
		match str(e["type"]):
			Events.PLAYER_HIT:
				_last_hit = e
				_last_hit_source = str(e.get("source", ""))
			Events.ENEMY_KILLED:
				_kills += 1
			Events.ROOM_STARTED:
				if slice_end_room > 0 and int(e.get("room", 0)) > slice_end_room and not _slice_done and rc != null:
					_slice_done = true
					_end_slice.call_deferred()


## Hết lát cắt M1 (docs/08 §1: phòng 1–10): bỏ lượt (bản ghi + lưu đóng đúng luật) và hiện Kết quả "Qua phòng 10".
func _end_slice() -> void:
	if rc != null and rc.world != null and not rc.world.is_over():
		rc.submit_decision(RunDecision.QUIT, "abandon")


func is_slice_done() -> bool:
	return _slice_done


# --- Tạm dừng ---------------------------------------------------------------------------------------

func open_pause() -> void:
	if rc == null or rc.world == null or rc.world.is_over() or _panel_kind != "":
		return
	rc.set_paused(true)
	_abandon_armed = false
	var box := _open_panel("tam_dung", tr("ui.tam_dung.tieu_de"))
	_build_pause_body(box)
	_add_button(box, tr("ui.tam_dung.tiep_tuc"), close_pause)
	var quit_btn := _add_button(box, tr("ui.tam_dung.bo_luot"), Callable())
	quit_btn.pressed.connect(func() -> void:
		if not _abandon_armed:
			_abandon_armed = true
			quit_btn.text = tr("ui.tam_dung.bo_luot_chac")
			UiKit.ui_sound(self)
			return
		_close_panel()
		rc.set_paused(false)
		rc.submit_decision(RunDecision.QUIT, "abandon"))


## Thân bảng Tạm dừng (05 §4.7): lưới kỹ năng + Thần khí (chạm xem mô tả) và 4 chỉ số.
func _build_pause_body(box: VBoxContainer) -> void:
	var w := rc.world
	var ids := PackedStringArray()
	for id: String in w.skills.stacks:
		ids.append(id)
	box.add_child(_section(UiKit.tr_or("ui.tam_dung.ky_nang", "Kỹ năng")))
	if ids.is_empty():
		box.add_child(UiKit.label(UiKit.tr_or("ui.tam_dung.chua_co", "Chưa có kỹ năng"), 8, UiKit.C_XAM_SANG))
	else:
		box.add_child(_icon_grid(ids, w))
	if not w.state.relics.is_empty():
		box.add_child(_section(UiKit.tr_or("ui.tam_dung.than_khi", "Thần khí")))
		box.add_child(_icon_grid(PackedStringArray(w.state.relics), w))
	_detail = UiKit.label(UiKit.tr_or("ui.tam_dung.cham_xem", "Chạm biểu tượng để xem"), 8, UiKit.C_XAM_SANG)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(196, 22)
	box.add_child(_detail)
	box.add_child(_section(UiKit.tr_or("ui.tam_dung.chi_so", "Chỉ số")))
	var st := w.player.stats
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 0)
	var reduce := minf(float(st.get("reduce_pct", 0.0)), float(st.get("reduce_cap", 0.6)))
	for pair: Array in [
		[UiKit.tr_or("ui.chi_so.cong", "Công"), str(roundi(w.player.attack_value()))],
		[UiKit.tr_or("ui.chi_so.toc_danh", "Tốc đánh"), "%.2f/s" % float(st.get("attack_speed", 1.2))],
		[UiKit.tr_or("ui.chi_so.chi_mang", "Chí mạng"), "%d%%" % roundi(100.0 * float(st.get("crit_chance", 0.05)))],
		[UiKit.tr_or("ui.chi_so.giam", "Giảm sát thương"), "%d%%" % roundi(100.0 * reduce)],
		[UiKit.tr_or("ui.chi_so.mau", "Máu"), "%d/%d" % [maxi(0, w.player.hp), w.player.hp_max]],
		[UiKit.tr_or("ui.chi_so.vo_so", "Vỏ sò"), str(w.state.shells)]]:
		var k := UiKit.label(str(pair[0]), 8, UiKit.C_XAM_SANG)
		var v := UiKit.label(str(pair[1]), 10, UiKit.C_GIAY, true)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.custom_minimum_size = Vector2(52, 0)
		grid.add_child(k)
		grid.add_child(v)
	box.add_child(grid)


func _section(text: String) -> Label:
	return UiKit.label(text, 8, UiKit.C_DONG_SANG, true)


## Lưới biểu tượng 32 × 32 (6 cột); số chồng ở góc; chạm → tên + mô tả ở `_detail`.
func _icon_grid(ids: PackedStringArray, w: World) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 2)
	g.add_theme_constant_override("v_separation", 2)
	for id in ids:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		b.custom_minimum_size = Vector2(32, 32)
		for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.add_theme_font_size_override("font_size", 10)
		b.tooltip_text = UiKit.skill_name(id)
		var tex := UiKit.skill_icon(id)
		if tex != null:
			b.icon = tex
			b.expand_icon = false
		else:
			b.text = CardPick._initials(UiKit.skill_name(id))
		var n := w.skills.count(id)
		if n > 1:
			var c := UiKit.number_label("×%d" % n, UiKit.C_DONG_BONG)
			c.position = Vector2(18, 21)
			b.add_child(c)
		b.pressed.connect(func() -> void: _show_detail(id, w))
		g.add_child(b)
	return g


func _show_detail(id: String, w: World) -> void:
	if _detail == null or not is_instance_valid(_detail):
		return
	UiKit.ui_sound(self)
	var n := w.skills.count(id)
	var head := UiKit.skill_name(id)
	if n > 0 and w.rules.skills.has(id):
		head += "  " + UiKit.trf("ui.chon_the.lan", "Lần %d/%d", [n, int((w.rules.skills[id] as Dictionary).get("chong_toi_da", 1))])
	_detail.text = "%s — %s" % [head, UiKit.skill_desc(id, w.rules)]
	_detail.add_theme_color_override("font_color", UiKit.C_GIAY)


func close_pause() -> void:
	if _panel_kind == "tam_dung":
		_close_panel()
		rc.set_paused(false)


func is_paused_open() -> bool:
	return _panel_kind == "tam_dung"


# --- Hồi sinh? ----------------------------------------------------------------------------------------

func _show_revive(options: Variant) -> void:
	var opts: Array = Array(options) if options != null else []
	var box := _open_panel("hoi_sinh", tr("ui.hoi_sinh.tieu_de"))
	var mon := get_node_or_null("/root/Monetization") if is_inside_tree() else null
	if "ad" in opts and mon != null and mon.has_method("ads_available") and bool(mon.call("ads_available", "hoi_sinh")):
		_add_button(box, tr("ui.hoi_sinh.qc"), func() -> void: _revive("ad"))
	if "gem" in opts:
		var b := _add_button(box, tr("ui.hoi_sinh.ngoc"), func() -> void: _revive("gem"))
		b.disabled = int(Profile.data().get("ngoc_trai", 0)) < 30
	_add_button(box, tr("ui.hoi_sinh.thoi"), func() -> void: _revive("no"))


func _revive(v: String) -> void:
	if rc == null:
		return
	# Đóng bảng TRƯỚC khi gửi: "Thôi" kết thúc lượt ngay trong submit_decision → run_finished mở bảng Kết quả.
	_close_panel()
	if rc.submit_decision(RunDecision.REVIVE, v):
		if v == "gem":
			Profile.data()["ngoc_trai"] = int(Profile.data()["ngoc_trai"]) - 30
			Profile.save()
	elif rc.world != null and rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE:
		_show_revive(rc.world.awaiting_options)


# --- Kết quả --------------------------------------------------------------------------------------------

func _on_finished(result: String, _record: Dictionary) -> void:
	card_pick.close()
	shrine_pick.close()
	_close_panel()
	var w := rc.world
	# Lượt không lưu (bot --tu-dong, ảnh chụp, đo hiệu năng, test) không được tính vào hồ sơ: so_luot mở dần tính năng (05 §7.2).
	# Lượt kiểm thử có lưu (kịch bản) ghi vào thư mục kiểm thử của main.gd, không phải hồ sơ thật.
	var room := w.state.room_index
	if _slice_done:
		room = mini(room, slice_end_room)
	if rc.save_enabled:
		Profile.record_run_end(w.state.chapter, room, w.state.difficulty)
		# Vỏ sò nhặt trong lượt về hồ sơ (04 §2.1 — phần thưởng đường xa / thắng: M2, Kết quả đầy đủ).
		Profile.data()["vo_so"] = int(Profile.data().get("vo_so", 0)) + w.state.shells
		Profile.save()
	var title := tr({"thang": "ui.ket_qua.thang", "thua": "ui.ket_qua.thua", "bo": "ui.ket_qua.bo"}.get(result, "ui.ket_qua.thua") as String)
	var title_col := UiKit.C_DONG_BONG
	if _slice_done:
		title = UiKit.trf("ui.ket_qua.qua_phong", "QUA PHÒNG %d", [slice_end_room])
		title_col = UiKit.C_VANG
	elif result == "thua":
		title_col = UiKit.C_SAN_HO
	var box := _open_panel("ket_qua", title, 24, title_col)
	if _slice_done:
		box.add_child(_center(UiKit.label(UiKit.tr_or("ui.ket_qua.het_lat_cat", "Hết bản thử — Thuồng Luồng đã bị trừ"), 8, UiKit.C_XAM_SANG)))
	box.add_child(_center(UiKit.label(UiKit.trf("ui.ket_qua.phong", "Chương %d · phòng %d", [w.state.chapter, room]), 10)))
	var secs := int(float(w.step_index) / float(World.STEPS_PER_SECOND))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	for pair: Array in [
		[UiKit.tr_or("ui.ket_qua.thoi_gian", "Thời gian"), "%d:%02d" % [secs / 60, secs % 60]],
		[UiKit.tr_or("ui.ket_qua.quai_ha", "Quái hạ"), str(_kills)]]:
		var k := UiKit.label(str(pair[0]), 8, UiKit.C_XAM_SANG)
		var v := UiKit.label(str(pair[1]), 10, UiKit.C_GIAY, true)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.custom_minimum_size = Vector2(60, 0)
		grid.add_child(k)
		grid.add_child(v)
	var gc := CenterContainer.new()
	gc.add_child(grid)
	box.add_child(gc)
	_count_target = w.state.shells
	_count_t = 0.0 if is_inside_tree() else 1.0
	_count_label = _center(UiKit.label(UiKit.trf("ui.ket_qua.vo_so", "Vỏ sò: %d", [_count_target if _count_t >= 1.0 else 0]), 12, UiKit.C_DONG_BONG, true))
	box.add_child(_count_label)
	if result == "thua" and not _last_hit.is_empty():
		var by := _center(UiKit.label(UiKit.trf("ui.ket_qua.bi_ha", "Bị hạ bởi: %s", [killer_text(_last_hit)]), 10, UiKit.C_GIAY))
		box.add_child(by)
		var tip := tip_for(_last_hit, w.step_index)
		if tip != "":
			var tl := _center(UiKit.label(tip, 8, UiKit.C_XAM_SANG))
			tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tl.custom_minimum_size = Vector2(196, 0)
			box.add_child(tl)
	_add_button(box, tr("ui.ket_qua.choi_lai"), func() -> void: restart_requested.emit())


func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## "Tôm Binh (đạn)", "Cá Kiếm (húc)" (05 §4.8): tên quái từ `owner_kind` (hoặc `cham:<kind>`), tên đòn từ `attack`
## (khóa `don.<id>`), không có đòn thì theo nguồn (đạn / chạm thân / gai).
static func killer_text(hit: Dictionary) -> String:
	var src := str(hit.get("source", ""))
	var kind := str(hit.get("owner_kind", ""))
	if kind == "" and src.begins_with("cham:"):
		kind = src.substr(5)
	var how := ""
	var atk := str(hit.get("attack", ""))
	if atk != "":
		how = UiKit.tr_or("don.%s" % atk, atk)
	elif src == "dan":
		how = UiKit.tr_or("nguon.dan", "đạn")
	elif src.begins_with("cham:"):
		how = UiKit.tr_or("nguon.cham", "chạm thân")
	elif src == "gai":
		return UiKit.tr_or("nguon.gai_dai", "Ô gai")
	else:
		how = UiKit.tr_or("don.%s" % src, src)
	if kind == "":
		return how
	return "%s (%s)" % [UiKit.monster_name(kind), how]


## Mẹo theo nguyên nhân (05 §4.8, `data/meo.json`): trùm → mẹo của trùm đó; gai; chạm thân; đòn có báo trước (vạch/vòng đỏ); đạn.
## Xoay vòng theo `salt` (bước mô phỏng lúc chết). "" nếu không có bảng.
static func tip_for(hit: Dictionary, salt: int) -> String:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TIPS_PATH)) if FileAccess.file_exists(TIPS_PATH) else null
	if not parsed is Dictionary:
		return ""
	var d: Dictionary = parsed
	var lang := TranslationServer.get_locale().substr(0, 2)
	var src := str(hit.get("source", ""))
	var kind := str(hit.get("owner_kind", ""))
	var cause := "dan"
	var trum: Dictionary = d.get("trum", {})
	if kind != "" and trum.has(kind):
		var tk: Dictionary = trum[kind]
		var by_attack: Dictionary = tk.get("don", {})
		var atk := str(hit.get("attack", ""))
		if by_attack.has(atk):
			var al: Array = (by_attack[atk] as Dictionary).get(lang, (by_attack[atk] as Dictionary).get("vi", []))
			if not al.is_empty():
				return str(al[posmod(salt, al.size())])
		var arr: Array = tk.get(lang, tk.get("vi", []))
		if not arr.is_empty():
			return str(arr[posmod(salt, arr.size())])
	if src == "gai":
		cause = "gai"
	elif src.begins_with("cham:"):
		cause = "cham"
	elif src == "dan" or src == "":
		cause = "dan"
	else:
		cause = "vach_do"   # đòn vùng / húc có báo trước (source = id đòn)
	var group: Dictionary = d.get(cause, {})
	var list: Array = group.get(lang, group.get("vi", []))
	return str(list[posmod(salt, list.size())]) if not list.is_empty() else ""


# --- Bảng chung -----------------------------------------------------------------------------------------

func _open_panel(kind: String, title: String, title_size: int = 16, title_col: Color = UiKit.C_DONG_BONG) -> VBoxContainer:
	_close_panel()
	_panel_kind = kind
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	_panel = PanelContainer.new()
	var sb := UiKit.frame_style(UiKit.Frame.DONG).duplicate() as StyleBoxTexture
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.custom_minimum_size = Vector2(224, 0)
	dim.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	var t := UiKit.label(title, title_size, title_col, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	_center_panel.call_deferred()
	return box


func _center_panel() -> void:
	if _panel == null:
		return
	var vp := UiKit.view_size(_root)
	_panel.reset_size()
	_panel.position = ((vp - _panel.size) / 2.0).round()


func _add_button(box: VBoxContainer, text: String, cb: Callable) -> Button:
	var b := UiKit.button(text, Vector2(180, 36))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if cb.is_valid():
		b.pressed.connect(func() -> void:
			UiKit.ui_sound(self)
			cb.call())
	box.add_child(b)
	_center_panel.call_deferred()
	return b


func _close_panel() -> void:
	_panel_kind = ""
	_detail = null
	_count_label = null
	var dim := _root.get_node_or_null("Dim")
	if dim != null:
		_root.remove_child(dim)
		dim.queue_free()
	_panel = null
