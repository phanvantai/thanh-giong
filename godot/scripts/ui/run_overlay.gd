class_name RunOverlay
extends CanvasLayer
## Lớp phủ của lượt chơi (docs/07 §3.3): chọn thẻ (CardPick), Tạm dừng, Hồi sinh?, Kết quả — bản M0b tối thiểu (05 §4.5, §4.7, §4.8).
## Nghe `rc.decision_requested` / `rc.run_finished` / `rc.events_emitted`; mọi lựa chọn → `rc.submit_decision(...)`.
## M1–M2 tách thành pause.gd / revive.gd / result.gd đầy đủ (danh sách kỹ năng, chỉ số, vỏ sò chạy số, mẹo theo nguyên nhân, Về Làng).

signal restart_requested

var rc: RunController
var card_pick: CardPick
var _root: Control
var _panel: PanelContainer
var _panel_kind: String = ""        # "" | "tam_dung" | "hoi_sinh" | "ket_qua"
var _last_hit_source: String = ""
var _abandon_armed: bool = false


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
		return "chon_the" if w.awaiting_kind == RunDecision.CARD else "hoi_sinh"
	return "phong"


func _process(_delta: float) -> void:
	# Quyết định đến từ nguồn khác (kịch bản, bot, phím) thì đóng bảng Hồi sinh.
	if _panel_kind == "hoi_sinh" and rc != null and rc.world != null and not (rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE):
		_close_panel()


func _on_decision(kind: String, options: Variant) -> void:
	match kind:
		RunDecision.CARD:
			card_pick.open(options as PackedStringArray)
		RunDecision.REVIVE:
			_show_revive(options)


func _on_events(events: Array[Dictionary]) -> void:
	for e in events:
		if str(e["type"]) == Events.PLAYER_HIT:
			_last_hit_source = str(e.get("source", ""))


# --- Tạm dừng ---------------------------------------------------------------------------------------

func open_pause() -> void:
	if rc == null or rc.world == null or rc.world.is_over() or _panel_kind != "":
		return
	rc.set_paused(true)
	_abandon_armed = false
	var box := _open_panel("tam_dung", tr("ui.tam_dung.tieu_de"))
	_add_button(box, tr("ui.tam_dung.tiep_tuc"), close_pause)
	var quit_btn := _add_button(box, tr("ui.tam_dung.bo_luot"), Callable())
	quit_btn.pressed.connect(func() -> void:
		if not _abandon_armed:
			_abandon_armed = true
			quit_btn.text = tr("ui.tam_dung.bo_luot_chac")
			return
		_close_panel()
		rc.set_paused(false)
		rc.submit_decision(RunDecision.QUIT, "abandon"))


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
	_close_panel()
	var w := rc.world
	# Lượt không lưu (bot --tu-dong, ảnh chụp, đo hiệu năng, test) không được tính vào hồ sơ: so_luot mở dần tính năng (05 §7.2).
	# Lượt kiểm thử có lưu (kịch bản) ghi vào thư mục kiểm thử của main.gd, không phải hồ sơ thật.
	if rc.save_enabled:
		Profile.record_run_end(w.state.chapter, w.state.room_index, w.state.difficulty)
	var title_key := {"thang": "ui.ket_qua.thang", "thua": "ui.ket_qua.thua", "bo": "ui.ket_qua.bo"}.get(result, "ui.ket_qua.thua") as String
	var box := _open_panel("ket_qua", tr(title_key), 24)
	var info := UiKit.label(UiKit.trf("ui.ket_qua.phong", "Chương %d · phòng %d", [w.state.chapter, w.state.room_index]), 10)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(info)
	if result == "thua" and _last_hit_source != "":
		var by := UiKit.label(UiKit.trf("ui.ket_qua.bi_ha", "Bị hạ bởi: %s", [_source_name(_last_hit_source)]), 10, UiKit.C_XAM_SANG)
		by.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(by)
	_add_button(box, tr("ui.ket_qua.choi_lai"), func() -> void: restart_requested.emit())


## Nguồn sát thương cuối (sự kiện player_hit.source) → chữ cho "Bị hạ bởi" (M2: tên quái + tên đòn, mẹo theo nguyên nhân).
func _source_name(src: String) -> String:
	if src == "dan":
		return tr("nguon.dan")
	if src == "gai":
		return tr("nguon.gai")
	if src.begins_with("cham:"):
		return "%s (%s)" % [tr("quai.%s.ten" % src.substr(5)), tr("nguon.cham")]
	return src


# --- Bảng chung -----------------------------------------------------------------------------------------

func _open_panel(kind: String, title: String, title_size: int = 16) -> VBoxContainer:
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
	_panel.custom_minimum_size = Vector2(200, 0)
	dim.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	var t := UiKit.label(title, title_size, UiKit.C_DONG_BONG, true)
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
	if cb.is_valid():
		b.pressed.connect(func() -> void:
			UiKit.ui_sound(self)
			cb.call())
	box.add_child(b)
	_center_panel.call_deferred()
	return b


func _close_panel() -> void:
	_panel_kind = ""
	var dim := _root.get_node_or_null("Dim")
	if dim != null:
		_root.remove_child(dim)
		dim.queue_free()
	_panel = null
