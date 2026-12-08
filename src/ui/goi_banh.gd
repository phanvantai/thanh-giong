class_name GoiBanh
extends Control
## Prototype minigame gói bánh (Lang Liêu chương 6, concept v0.2 §5.2) — scene độc lập ngoài luồng World/lượt chạy.
## Luật v0: gấp lá dong thành bánh vuông qua 3 bước — (1) Đặt lá: xếp lá theo mẫu (dài trước, ngắn sau; lá khuyết bỏ qua);
## (2) Gấp nếp: gấp đúng góc có mũi tên; (3) Buộc lạt: giữ nút rồi thả tay trong vùng xanh (quá lỏng bung bánh, quá chặt vỡ lá).
## 3 mức khó theo mùa; lá xáo trộn + góc gấp ngẫu nhiên mỗi lần chơi. Chơi thử bằng người thật (tiêu chí pass/fail R&D 03/12,
## chốt kickoff 05/12: P3 mức 1 ≥ 80% / mức 3 ≤ 50% hoàn thành; ≥ 5 người, ≥ 3 người chưa đọc thiết kế; không dùng bot).
## Mọi lượt chơi xong (xong hoặc hỏng) ghi một dòng JSON vào `log_path` để đo P3: thời gian + lỗi từng bước, lực buộc, điểm Tay nghề.
## Chạy trực tiếp: GODOT --path . scenes/goi_banh.tscn (không vào luồng game chính; tắt prototype thì game như cũ).

const LEVELS := {
	1: {"la": 3, "khuyet": 0, "gap": 2, "vung": [55.0, 85.0], "len": 1.6},
	2: {"la": 4, "khuyet": 1, "gap": 3, "vung": [60.0, 80.0], "len": 1.3},
	3: {"la": 5, "khuyet": 2, "gap": 4, "vung": [64.0, 76.0], "len": 1.0},
}
const LEN_ORDER := ["dai", "vua", "ngan"]   # thứ tự xếp mẫu: dài trước, ngắn sau
const CORNERS := ["tren_trai", "tren_phai", "duoi_trai", "duoi_phai"]
const TIES_PER_CAKE := 2
const MAX_ERRORS_PER_PHASE := 3   # 3 lỗi trong một bước → bánh hỏng, gói lại
const ERROR_SCORE := 8            # mỗi lỗi trừ 8 điểm Tay nghề
const BG := Color("#221D18")
const LEAF_GREEN := Color("#4A7C3A")
const LEAF_BAD := Color("#7A5A38")

var log_path := "user://goi_banh_playtest.jsonl"
var level := 0
var phase := ""            # "chon_muc" | "dat_la" | "gap_nep" | "buoc_lat" | "xong"
var leaves: Array = []     # {id, len, khuyet, dat}
var target_seq: Array = [] # dãy độ dài cần xếp (dài → ngắn)
var placed := 0
var fold_seq: Array = []   # dãy góc cần gấp
var fold_idx := 0
var ties_done := 0
var tie_force := 0.0
var tying := false
var errors := {"dat_la": 0, "gap_nep": 0, "buoc_lat": 0}
var attempts := 1
var score := 100
var tie_forces: Array = []
var t_start := 0
var t_phase := 0
var times := {"dat_la": 0.0, "gap_nep": 0.0, "buoc_lat": 0.0}
var rng := RandomNumberGenerator.new()

var _title: Label
var _instr: Label
var _status: Label
var _panel_muc: Control
var _panel_dat: Control
var _panel_gap: Control
var _panel_buoc: Control
var _panel_ket: Control
var _mau: Label
var _tray: GridContainer
var _leaf_buttons: Array = []
var _square: ColorRect
var _marker: ColorRect
var _flap_layer: Control
var _corner_buttons := {}
var _meter_bar: ColorRect
var _meter_zone: ColorRect
var _meter_needle: ColorRect
var _tie_button: Button
var _tie_label: Label
var _feedback: Label
var _result: Label


func _ready() -> void:
	rng.randomize()
	_build()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_title = UiKit.label(UiKit.tr_or("ui.goi_banh.tieu_de", "Gói bánh — Prototype"), 13, UiKit.GIAY, true)
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	# PRESET_CENTER_TOP: anchor x = 0.5 → position.x là độ lệch so với giữa viewport (270 px);
	# nhãn rộng 250 px nên x = -125 để mép trái ở 10 px, mép phải ở 260 px (x = 10 cũ đẩy nhãn
	# tới 145–395 px, tràn mép phải — lỗi phát hiện khi Producer quay clip 07/12).
	_title.position = Vector2(-125, 8)
	_title.size = Vector2(250, 20)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_instr = UiKit.label("", 10, UiKit.NGHE_NHAT)
	_instr.position = Vector2(10, 32)
	_instr.size = Vector2(250, 30)
	_instr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_instr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_instr)
	_status = UiKit.label("", 8, UiKit.GIAY)
	_status.position = Vector2(10, 64)
	_status.size = Vector2(250, 14)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_status)
	_build_muc()
	_build_dat()
	_build_gap()
	_build_buoc()
	_build_ket()
	_show_only(_panel_muc)
	_set_instr(UiKit.tr_or("ui.goi_banh.chon_muc", "Chọn mức khó để bắt đầu"))


func _build_muc() -> void:
	_panel_muc = Control.new()
	_panel_muc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel_muc)
	var y := 150.0
	for n: int in [1, 2, 3]:
		var b := UiKit.button(_level_name(n), Vector2(180, 36))
		b.position = Vector2(45, y)
		b.pressed.connect(_on_level.bind(n))
		_panel_muc.add_child(b)
		y += 52.0


## Tên mức khó (chuỗi qua tr() — test_ngon_ngu cấm chữ cứng trong src/ui).
static func _level_name(n: int) -> String:
	match n:
		1:
			return UiKit.tr_or("ui.goi_banh.muc_ten_1", "Mức 1 · Bánh đầu tay")
		2:
			return UiKit.tr_or("ui.goi_banh.muc_ten_2", "Mức 2 · Bánh thành thạo")
		_:
			return UiKit.tr_or("ui.goi_banh.muc_ten_3", "Mức 3 · Bánh khéo tay")


static func _len_label(do_dai: String) -> String:
	match do_dai:
		"dai":
			return UiKit.tr_or("ui.goi_banh.la_dai", "Lá dài")
		"vua":
			return UiKit.tr_or("ui.goi_banh.la_vua", "Lá vừa")
		_:
			return UiKit.tr_or("ui.goi_banh.la_ngan", "Lá ngắn")


static func _corner_label(c: String) -> String:
	match c:
		"tren_trai":
			return UiKit.tr_or("ui.goi_banh.goc_tren_trai", "trên-trái")
		"tren_phai":
			return UiKit.tr_or("ui.goi_banh.goc_tren_phai", "trên-phải")
		"duoi_trai":
			return UiKit.tr_or("ui.goi_banh.goc_duoi_trai", "dưới-trái")
		_:
			return UiKit.tr_or("ui.goi_banh.goc_duoi_phai", "dưới-phải")


func _build_dat() -> void:
	_panel_dat = Control.new()
	_panel_dat.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel_dat)
	_mau = UiKit.label("", 10, UiKit.GIAY, true)
	_mau.position = Vector2(10, 92)
	_mau.size = Vector2(250, 20)
	_mau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_dat.add_child(_mau)
	_tray = GridContainer.new()
	_tray.columns = 3
	_tray.position = Vector2(16, 150)
	_tray.add_theme_constant_override("h_separation", 8)
	_tray.add_theme_constant_override("v_separation", 8)
	_panel_dat.add_child(_tray)


func _build_gap() -> void:
	_panel_gap = Control.new()
	_panel_gap.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel_gap)
	_square = ColorRect.new()
	_square.color = LEAF_GREEN
	_square.position = Vector2(75, 140)
	_square.size = Vector2(120, 120)
	_panel_gap.add_child(_square)
	_marker = ColorRect.new()
	_marker.color = UiKit.NGHE
	_marker.size = Vector2(16, 16)
	_panel_gap.add_child(_marker)
	_flap_layer = Control.new()
	_flap_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_gap.add_child(_flap_layer)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(25, 290)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_panel_gap.add_child(grid)
	for c: String in CORNERS:
		var b := UiKit.button(_corner_label(c), Vector2(106, 32))
		b.pressed.connect(_on_corner.bind(c))
		grid.add_child(b)
		_corner_buttons[c] = b


func _build_buoc() -> void:
	_panel_buoc = Control.new()
	_panel_buoc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel_buoc)
	_tie_label = UiKit.label("", 10, UiKit.GIAY, true)
	_tie_label.position = Vector2(10, 100)
	_tie_label.size = Vector2(250, 18)
	_tie_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_buoc.add_child(_tie_label)
	_meter_bar = ColorRect.new()
	_meter_bar.color = Color("#3A332A")
	_meter_bar.position = Vector2(48, 130)
	_meter_bar.size = Vector2(24, 160)
	_panel_buoc.add_child(_meter_bar)
	_meter_zone = ColorRect.new()
	_meter_zone.color = Color("#3A7C3A")
	_panel_buoc.add_child(_meter_zone)
	_meter_needle = ColorRect.new()
	_meter_needle.color = UiKit.NGHE
	_panel_buoc.add_child(_meter_needle)
	_tie_button = UiKit.button(UiKit.tr_or("ui.goi_banh.buoc", "Giữ để buộc"), Vector2(120, 48))
	_tie_button.position = Vector2(110, 190)
	_tie_button.button_down.connect(_on_tie_down)
	_tie_button.button_up.connect(_on_tie_up)
	_panel_buoc.add_child(_tie_button)
	_feedback = UiKit.label("", 11, UiKit.GIAY, true)
	_feedback.position = Vector2(10, 300)
	_feedback.size = Vector2(250, 20)
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_buoc.add_child(_feedback)


func _build_ket() -> void:
	_panel_ket = Control.new()
	_panel_ket.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel_ket)
	_result = UiKit.label("", 11, UiKit.GIAY, true)
	_result.position = Vector2(10, 170)
	_result.size = Vector2(250, 60)
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_ket.add_child(_result)
	var again := UiKit.button(UiKit.tr_or("ui.goi_banh.choi_lai", "Chơi lại"), Vector2(120, 36))
	again.position = Vector2(75, 250)
	again.pressed.connect(_on_replay)
	_panel_ket.add_child(again)
	var change := UiKit.button(UiKit.tr_or("ui.goi_banh.doi_muc", "Đổi mức"), Vector2(120, 36))
	change.position = Vector2(75, 298)
	change.pressed.connect(_on_change_level)
	_panel_ket.add_child(change)


func _show_only(panel: Control) -> void:
	for p: Control in [_panel_muc, _panel_dat, _panel_gap, _panel_buoc, _panel_ket]:
		p.visible = (p == panel)


func _set_instr(s: String) -> void:
	_instr.text = s


func _refresh_status() -> void:
	_status.text = UiKit.trf("ui.goi_banh.trang_thai", "Lỗi: %d · Lần thử: %d · Tay nghề: %d",
		[int(errors["dat_la"]) + int(errors["gap_nep"]) + int(errors["buoc_lat"]), attempts, score])


# --- Luật chơi --------------------------------------------------------------------------------------------

func _on_level(n: int) -> void:
	start_level(n)


func start_level(n: int) -> void:
	level = n
	attempts = 1
	score = 100
	errors = {"dat_la": 0, "gap_nep": 0, "buoc_lat": 0}
	tie_forces = []
	times = {"dat_la": 0.0, "gap_nep": 0.0, "buoc_lat": 0.0}
	t_start = Time.get_ticks_msec()
	_begin_attempt()


func _begin_attempt() -> void:
	placed = 0
	fold_idx = 0
	ties_done = 0
	tie_force = 0.0
	tying = false
	_make_leaves()
	_make_folds()
	_begin_phase("dat_la")


func _make_leaves() -> void:
	var p: Dictionary = LEVELS[level]
	var multiset: Array = []
	match level:
		1:
			multiset = ["dai", "vua", "ngan"]
		2:
			multiset = ["dai", "dai", "vua", "ngan"]
		_:
			multiset = ["dai", "dai", "vua", "vua", "ngan"]
	leaves = []
	var i := 0
	for do_dai: String in multiset:
		leaves.append({"id": i, "len": do_dai, "khuyet": false, "dat": false})
		i += 1
	for k in int(p["khuyet"]):
		leaves.append({"id": i, "len": multiset[rng.randi_range(0, multiset.size() - 1)], "khuyet": true, "dat": false})
		i += 1
	leaves.shuffle()
	# Mẫu: xếp theo độ dài giảm dần (dài trước, ngắn sau) — lá khuyết không có trong mẫu.
	target_seq = []
	var counts := {}
	for do_dai: String in multiset:
		counts[do_dai] = int(counts.get(do_dai, 0)) + 1
	for do_dai: String in LEN_ORDER:
		for j: int in int(counts.get(do_dai, 0)):
			target_seq.append(do_dai)
	_refresh_tray()
	_mau.text = UiKit.tr_or("ui.goi_banh.mau", "Mẫu:") + " " + ", ".join(_seq_labels(target_seq))


func _seq_labels(seq: Array) -> Array:
	var out: Array = []
	for do_dai: String in seq:
		out.append(_len_label(do_dai))
	return out


func _refresh_tray() -> void:
	for c: Node in _tray.get_children():
		c.queue_free()
	_leaf_buttons = []
	for leaf: Dictionary in leaves:
		var text := UiKit.tr_or("ui.goi_banh.la_khuyet", "Lá khuyết") if bool(leaf["khuyet"]) \
			else _len_label(str(leaf["len"]))
		var b := UiKit.button(text, Vector2(76, 40))
		b.disabled = bool(leaf["dat"])
		b.pressed.connect(_on_leaf.bind(int(leaf["id"])))
		_tray.add_child(b)
		_leaf_buttons.append(b)


func _make_folds() -> void:
	var p: Dictionary = LEVELS[level]
	fold_seq = []
	var prev := ""
	for i: int in int(p["gap"]):
		var c: String = CORNERS[rng.randi_range(0, CORNERS.size() - 1)]
		while c == prev:
			c = CORNERS[rng.randi_range(0, CORNERS.size() - 1)]
		fold_seq.append(c)
		prev = c
	for c: String in CORNERS:
		(_corner_buttons[c] as Button).disabled = false
	for m: Node in _flap_layer.get_children():
		m.queue_free()
	_place_marker(str(fold_seq[0]))


## Dấu chỉ góc cần gấp trên hình vuông (ô nghệ 16 px ở góc đó).
func _place_marker(c: String) -> void:
	var pos := {"tren_trai": Vector2(75, 140), "tren_phai": Vector2(179, 140),
		"duoi_trai": Vector2(75, 244), "duoi_phai": Vector2(179, 244)}
	_marker.position = pos[c]
	_marker.visible = true


func _begin_phase(ph: String) -> void:
	phase = ph
	t_phase = Time.get_ticks_msec()
	match ph:
		"dat_la":
			_show_only(_panel_dat)
			_set_instr(UiKit.tr_or("ui.goi_banh.hd_dat_la", "Xếp lá theo mẫu: dài trước, ngắn sau. Lá khuyết thì bỏ qua."))
		"gap_nep":
			_show_only(_panel_gap)
			_set_instr(_fold_instr())
		"buoc_lat":
			_show_only(_panel_buoc)
			_tie_label.text = UiKit.trf("ui.goi_banh.tie_so", "Lạt %d/%d", [ties_done + 1, TIES_PER_CAKE])
			_feedback.text = ""
			_update_meter()
			_set_instr(UiKit.tr_or("ui.goi_banh.hd_buoc_lat", "Giữ nút để buộc — thả tay trong vùng xanh."))
	_refresh_status()


func _fold_instr() -> String:
	var c: String = fold_seq[fold_idx]
	return UiKit.trf("ui.goi_banh.hd_gap_goc", "Gấp góc %s.",
		[_corner_label(c)])


## Chạm một lá trong khay. Đúng = lá có độ dài mẫu đang cần, không khuyết; sai = lỗi (lá khuyết / sai thứ tự).
func tap_leaf(id: int) -> String:
	if phase != "dat_la":
		return "sai_buoc"
	var leaf: Dictionary = {}
	for l: Dictionary in leaves:
		if int(l["id"]) == id:
			leaf = l
	if leaf.is_empty() or bool(leaf["dat"]):
		return "sai_buoc"
	if bool(leaf["khuyet"]):
		_error("dat_la")
		return "khuyet"
	if str(leaf["len"]) != str(target_seq[placed]):
		_error("dat_la")
		return "sai_thu_tu"
	leaf["dat"] = true
	placed += 1
	_refresh_tray()
	_refresh_status()
	if placed >= target_seq.size():
		times["dat_la"] = _phase_secs()
		_begin_phase("gap_nep")
	return "dung"


func _on_leaf(id: int) -> void:
	tap_leaf(id)


## Chạm một góc để gấp. Đúng = góc mẫu đang chỉ; sai = lỗi.
func tap_corner(c: String) -> String:
	if phase != "gap_nep":
		return "sai_buoc"
	if c != str(fold_seq[fold_idx]):
		_error("gap_nep")
		return "sai_goc"
	var b: Button = _corner_buttons[c]
	b.disabled = true
	# Vết gấp: ô giấy nhạt ở góc vừa gấp (hình tạm — art thật vẽ sau khi luật PASS).
	var flap := ColorRect.new()
	flap.color = UiKit.GIAY_TOI
	flap.position = {"tren_trai": Vector2(75, 140), "tren_phai": Vector2(179, 140),
		"duoi_trai": Vector2(75, 244), "duoi_phai": Vector2(179, 244)}[c]
	flap.size = Vector2(16, 16)
	_flap_layer.add_child(flap)
	fold_idx += 1
	_refresh_status()
	if fold_idx >= fold_seq.size():
		_marker.visible = false
		times["gap_nep"] = _phase_secs()
		_begin_phase("buoc_lat")
	else:
		_place_marker(str(fold_seq[fold_idx]))
		_set_instr(_fold_instr())
	return "dung"


func _on_corner(c: String) -> void:
	tap_corner(c)


func _on_tie_down() -> void:
	if phase != "buoc_lat":
		return
	tying = true
	tie_force = 0.0


func _on_tie_up() -> void:
	if phase != "buoc_lat" or not tying:
		return
	tying = false
	tie_release()


## Đặt lực buộc trực tiếp (test headless / chơi bằng bàn phím) rồi thả.
func tie_set_force(v: float) -> void:
	tie_force = clampf(v, 0.0, 100.0)
	_update_meter()


## Thả tay: chốt lực buộc hiện tại. Trả "vua" (trong vùng) / "long" (quá lỏng) / "chat" (quá chặt).
func tie_release() -> String:
	if phase != "buoc_lat":
		return "sai_buoc"
	var zone: Array = (LEVELS[level] as Dictionary)["vung"]
	var lo := float(zone[0])
	var hi := float(zone[1])
	tie_forces.append(tie_force)
	var res := "vua"
	if tie_force < lo:
		res = "long"
		score = maxi(0, score - mini(20, int(ceil(lo - tie_force))))
		_feedback.text = UiKit.tr_or("ui.goi_banh.phan_hoi_long", "Quá lỏng — bánh bung!")
		_feedback.add_theme_color_override("font_color", Color("#E8A33D"))
	elif tie_force > hi:
		res = "chat"
		score = maxi(0, score - mini(20, int(ceil(tie_force - hi))))
		_feedback.text = UiKit.tr_or("ui.goi_banh.phan_hoi_chat", "Quá chặt — lá nứt!")
		_feedback.add_theme_color_override("font_color", Color("#E05A3A"))
	else:
		_feedback.text = UiKit.tr_or("ui.goi_banh.phan_hoi_tot", "Chặt vừa — tốt!")
		_feedback.add_theme_color_override("font_color", Color("#7CB87C"))
	ties_done += 1
	_refresh_status()
	if ties_done >= TIES_PER_CAKE:
		times["buoc_lat"] = _phase_secs()
		_finish_cake()
	else:
		_tie_label.text = UiKit.trf("ui.goi_banh.tie_so", "Lạt %d/%d", [ties_done + 1, TIES_PER_CAKE])
		tie_force = 0.0
		_update_meter()
	return res


func _process(delta: float) -> void:
	if tying and phase == "buoc_lat":
		var rise := float((LEVELS[level] as Dictionary)["len"])
		tie_force = minf(100.0, tie_force + 100.0 / rise * delta)
		_update_meter()


func _update_meter() -> void:
	if _meter_zone == null:
		return
	var zone: Array = (LEVELS[level] as Dictionary)["vung"] if level > 0 else [55.0, 85.0]
	var bar_y := 130.0
	var bar_h := 160.0
	var lo := float(zone[0])
	var hi := float(zone[1])
	_meter_zone.position = Vector2(48, bar_y + bar_h * (1.0 - hi / 100.0))
	_meter_zone.size = Vector2(24, bar_h * (hi - lo) / 100.0)
	_meter_needle.position = Vector2(44, bar_y + bar_h * (1.0 - tie_force / 100.0) - 1.5)
	_meter_needle.size = Vector2(32, 3)


func _error(ph: String) -> void:
	errors[ph] = int(errors[ph]) + 1
	score = maxi(0, score - ERROR_SCORE)
	_refresh_status()
	if int(errors[ph]) >= MAX_ERRORS_PER_PHASE:
		_fail_cake()


func _phase_secs() -> float:
	return float(Time.get_ticks_msec() - t_phase) / 1000.0


func _fail_cake() -> void:
	_log("hong", phase)
	_feedback.text = ""
	attempts += 1
	errors = {"dat_la": 0, "gap_nep": 0, "buoc_lat": 0}
	_begin_attempt()
	_set_instr(UiKit.tr_or("ui.goi_banh.hong", "Bánh hỏng — gói lại từ đầu!"))


func _finish_cake() -> void:
	phase = "xong"
	_show_only(_panel_ket)
	var total := float(Time.get_ticks_msec() - t_start) / 1000.0
	_result.text = UiKit.trf("ui.goi_banh.ket_qua", "Xong! Tay nghề %d/100 · %d giây · %d lỗi",
		[score, int(total), int(errors["dat_la"]) + int(errors["gap_nep"]) + int(errors["buoc_lat"])])
	_set_instr(UiKit.tr_or("ui.goi_banh.hd_xong", "Xong! Bánh vuông — xem điểm tay nghề."))
	_log("xong", "")
	_refresh_status()


func _on_replay() -> void:
	start_level(level)


func _on_change_level() -> void:
	level = 0
	phase = "chon_muc"
	_show_only(_panel_muc)
	_set_instr(UiKit.tr_or("ui.goi_banh.chon_muc", "Chọn mức khó để bắt đầu"))


func _log(result: String, failed_phase: String) -> void:
	var entry := {
		"muc": level,
		"lan_thu": attempts,
		"ket_qua": result,
		"hong_o": failed_phase,
		"thoi_gian_tong": float(Time.get_ticks_msec() - t_start) / 1000.0,
		"thoi_gian": times,
		"loi": errors,
		"luc_buoc": tie_forces,
		"diem": score,
	}
	var dir := ProjectSettings.globalize_path(log_path).get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	if not FileAccess.file_exists(log_path):
		# READ_WRITE không tạo file mới (lỗi 7) — tạo bằng WRITE trước.
		var fc := FileAccess.open(log_path, FileAccess.WRITE)
		if fc != null:
			fc.close()
	var f := FileAccess.open(log_path, FileAccess.READ_WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(JSON.stringify(entry))
	f.close()
