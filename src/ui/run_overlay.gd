class_name RunOverlay
extends CanvasLayer
## Lớp phủ của lượt chơi (docs/07 §3.3): chọn thẻ (CardPick; cả Hành Trang đầu lượt), Miếu (ShrinePick), Chợ phiên (MarketPick), Tạm dừng, Hồi sinh?, Kết quả (05 §4.5–§4.8).
## Phong cách Khắc gỗ & Mực (06 §0): phòng tối mực 68%, bảng = tờ giấy dó in khung mực (`ui/khung_9.png` qua StyleBoxHD), chữ mực, nút
## giấy in (`ui/nut.png`), dải tiêu đề nghệ trên nền tối; Tạm dừng có bánh xe Ngũ hành thắp các hành đang có.
## Nghe `rc.decision_requested` / `rc.run_finished` / `rc.events_emitted`; mọi lựa chọn → `rc.submit_decision(...)`.
## - Tạm dừng: lưới biểu tượng kỹ năng đang có (chạm xem tên + mô tả + số chồng), Thần khí, chỉ số (công, tốc đánh, chí mạng,
##   giảm sát thương); Tiếp tục, **Lưu và về Làng** (story 004: ghi ngay bản lưu đầu phòng `rc.save_now()` rồi `village_requested`; chỉ hiện
##   khi lượt có lưu — `rc.save_enabled`), Bỏ lượt (hai lần chạm). Cài đặt: phần sau story 004.
## - Kết quả (tối thiểu M1): THẮNG / THUA / BỎ LƯỢT hoặc "QUA PHÒNG 10" (hết lát cắt M1), chương + phòng xa nhất, thời gian, quái hạ,
##   vỏ sò (chạy số); khi thua: "Bị hạ bởi: <quái> (<đòn>)" + một mẹo theo nguyên nhân (`assets/data/meo.json`); nút **Về Làng**
##   (05 §4.8 → `village_requested`; main.gd dựng Làng). `restart_requested` giữ cho mã cũ (không còn nút nào phát).
## - Hết lát cắt M1 (`slice_end_room`, mặc định 10; main.gd `--het-sau=N`, 0 = chơi tiếp): vào phòng N+1 thì bỏ lượt và hiện Kết quả.
##   Hạ trùm ở phòng N (Thuồng Luồng phòng 10): KHÔNG đi tiếp sang phòng N+1 nữa (GĐMT + nc lượt 3: Kết quả hiện trên nền phòng khác sau
##   6 s đi bộ trong phòng trống) — giữ phòng trùm làm nền, chờ khoảnh khắc hạ trùm BOSS_CEREMONY_S (khựng + chớp trắng, đốt vỡ chìm, mực
##   loang, triện TRỪ YÊU — WorldView / ChainView / Juice) rồi mới bỏ lượt và hiện bảng. Màn chọn thẻ của trùm phụ không mở nữa.
##   Trùm chương (thắng lượt): bảng Kết quả cũng chờ hết khoảnh khắc này.
## - Story 007: TheoDoiLuot đọc sự kiện suốt lượt; hết lượt có lưu → KetThucLuot.apply (đếm cộng dồn, lần đầu hạ trùm, kỹ năng mở, Ác Mộng
##   lần đầu, thưởng thử thách ngày, mốc Thư Tịch, thành tựu) trước record_chapter_win; Kết quả thêm dải "Phần thưởng" (ngọc, thành tựu mới,
##   trang phục, kỹ năng mở). Thử thách ngày (`state.challenge`): không tính thắng chương / kỷ lục phòng (chế độ riêng), dòng "Thử thách
##   ngày · <ngày>". Luyện trùm (`cai_dat_luat.luyen_trum`): không Hồi sinh? (tự trả "Thôi"), không ghi hồ sơ, tiêu đề LUYỆN XONG / THUA,
##   nút "Về Thư Tịch".

signal restart_requested
signal village_requested

const TIPS_PATH := "res://assets/data/meo.json"
const SLICE_END_DEFAULT := 10
const SEAL_TEX := "res://assets/ui/dau_trien.png"
const REVIVE_GEMS := 30                  # giá hồi sinh bằng Ngọc (05 §4.7, chuỗi ui.hoi_sinh.ngoc "30 Ngọc")
const BOSS_CEREMONY_S := WorldView.BOSS_CEREMONY_S
## Chống chạm nhầm cho bảng do TRẬN mở (Hồi sinh? lúc chết, Kết quả lúc hết lượt) — chơi thử B 29/10 lỗi 1: cú chạm đúp Hóa Rồng đúng lúc
## chết rơi vào nút Thôi → mất quyền hồi sinh. Chạm tay thật (Button `pressed` ngay sau một lần nhấc ngón thật) chỉ nhận khi là chạm đúng
## nghĩa (TapGuard) và ngón ĐẶT XUỐNG sau lúc bảng mở + PANEL_TAP_GUARD. Bảng người chơi tự mở (Tạm dừng, Gợi ý) không lọc. Kịch bản
## (`nut`, `chon_hoi_sinh`) và test bấm thẳng (`pressed.emit()` không kèm lần nhấc ngón nào) không qua lọc này.
const PANEL_TAP_GUARD := 0.45
const GUARDED_PANELS: PackedStringArray = ["hoi_sinh", "ket_qua"]
const CEREMONY_HOLD_AT := 0.9      # hết lát cắt ở phòng trùm: giây thứ 0,9 dừng mô phỏng (vỏ sò đã bay về, chưa tới màn thẻ / cửa) —
                                   # bot / người chơi không đi sang phòng 11 trong lúc triện TRỪ YÊU còn đứng

var rc: RunController
var card_pick: CardPick
var shrine_pick: ShrinePick
var market_pick: MarketPick
var slice_end_room: int = SLICE_END_DEFAULT
var safe_top: float = 0.0:          # đệm vùng an toàn (main.gd) — lớp tối của màn chọn thẻ / Miếu bắt đầu dưới xà HUD
	set(v):
		safe_top = v
		if card_pick != null:
			card_pick.top_inset = v + Hud.BAND_H + 4.0
		if shrine_pick != null:
			shrine_pick.top_inset = v + Hud.BAND_H + 4.0
		if market_pick != null:
			market_pick.top_inset = v + Hud.BAND_H + 4.0
var _root: Control
var _panel: PanelContainer
var _panel_deco: Control            # lớp in đè tờ bảng: răng cưa mép, nét đục, triện son (GĐMT lượt 1 T6 — bảng "kiểu web")
var _panel_seal: int = -1           # ô của ui/dau_trien.png (0 vuông chim Lạc, 1 tròn mặt trời); −1 = không đóng triện
var _panel_kind: String = ""        # "" | "tam_dung" | "hoi_sinh" | "ket_qua"
## Bản 1.2 (docs/11 §2 #5): Kết quả khi Thánh Gióng thua — tiêu đề "Trận chưa thành", dòng nguyên nhân "Bị cản bởi: …" (không "chết" /
## "bị hạ").
const GIONG_DEFEAT_KEY := "ui.ket_qua.thua_giong"
const GIONG_HELD_KEY := "ui.ket_qua.bi_can"

var _last_hit: Dictionary = {}      # sự kiện player_hit cuối cùng ("Bị hạ bởi")
var _last_hit_source: String = ""
var _abandon_armed: bool = false
var _kills: int = 0
var _boss_killed: bool = false     # đã hạ trùm / trùm phụ trong lượt (dòng "Thuồng Luồng đã bị trừ" chỉ hiện khi đúng)
var _boss_killed_kind: String = "" # loại trùm vừa hạ (dòng "<trùm> đã bị trừ" ở Kết quả hết lát cắt)
var _slice_done: bool = false
var _detail: Label                  # Tạm dừng: mô tả kỹ năng đang chọn
var _count_label: Label             # Kết quả: vỏ sò chạy số
var _count_target: int = 0
var _count_t: float = 0.0
var _ceremony_left: float = 0.0     # giây thật còn lại của khoảnh khắc hạ trùm trước khi hiện Kết quả
var _ceremony_slice: bool = false   # hết khoảnh khắc → bỏ lượt (hết lát cắt ở phòng trùm)
var _ceremony_held: bool = false    # đã dừng mô phỏng ở CEREMONY_HOLD_AT
var _pending_finish: Array = []     # [result, record] của run_finished đến trong lúc khoảnh khắc chưa hết
var _new_pages: PackedStringArray = PackedStringArray()   # trang Thư Tịch mở trong lượt này (thẻ nhỏ ở Kết quả, 05 §4.8)
var _bonus_button: Button           # Kết quả: "+50% vỏ sò (quảng cáo)" (04 §7.1 `thuong_them`, 1/lượt)
var _bonus_done: bool = false
var _home_shells: int = 0   # vỏ sò mang về của lượt vừa xong (MatTrong.shells_home: lượt đầu đời có sàn 150, 04 §2.1)
var _clock: float = 0.0             # giây thật của lớp phủ (đồng hồ của TapGuard)
var _panel_ready_at: float = -INF   # bảng trong GUARDED_PANELS: mốc nhận chạm tay; −INF = bảng không lọc
var _tap := TapGuard.new()
var _tracker: TheoDoiLuot          # story 007: theo dõi lượt cho thành tựu / đếm / lần đầu hạ trùm (tạo khi có sự kiện đầu tiên)
var _rewards: Dictionary = {}      # KetThucLuot.apply của lượt vừa xong (dải Phần thưởng ở Kết quả; test đọc)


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
	card_pick.start_preload()   # tờ thẻ nạp nền từ lúc lượt bắt đầu (duyệt RC 30/10 N9: khung 112 ms ở lần chọn thẻ đầu)
	shrine_pick = ShrinePick.new()
	shrine_pick.name = "ShrinePick"
	shrine_pick.rc = rc
	_root.add_child(shrine_pick)
	market_pick = MarketPick.new()
	market_pick.name = "MarketPick"
	market_pick.rc = rc
	market_pick.top_inset = safe_top + Hud.BAND_H + 4.0
	_root.add_child(market_pick)
	if rc != null:
		rc.decision_requested.connect(_on_decision)
		rc.run_finished.connect(_on_finished)
		rc.events_emitted.connect(SpikeTrace.wrap("ev_overlay", _on_events))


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
			RunDecision.MARKET:
				return "cho"
			RunDecision.START_BONUS:
				return "hanh_trang"
		return "hoi_sinh"
	return "phong"


func _process(delta: float) -> void:
	_clock += delta
	_tick_decline()
	# Quyết định đến từ nguồn khác (kịch bản, bot, phím) thì đóng bảng Hồi sinh.
	if _panel_kind == "hoi_sinh" and rc != null and rc.world != null and not (rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE):
		_close_panel()
	if _ceremony_left > 0.0:
		_ceremony_left -= delta
		if _ceremony_slice and not _ceremony_held and BOSS_CEREMONY_S - _ceremony_left >= CEREMONY_HOLD_AT and rc != null:
			_ceremony_held = true
			rc.set_paused(true)
		if _ceremony_left <= 0.0:
			_ceremony_left = 0.0
			if _ceremony_slice:
				_ceremony_slice = false
				if _ceremony_held and rc != null:
					_ceremony_held = false
					rc.set_paused(false)
				_end_slice()
			if not _pending_finish.is_empty():
				var pf := _pending_finish
				_pending_finish = []
				_on_finished(str(pf[0]), pf[1])
	if _count_label != null and is_instance_valid(_count_label) and _count_t < 1.0:
		_count_t = minf(1.0, _count_t + delta / 0.8)
		_count_label.text = UiKit.trf("ui.ket_qua.vo_so", "Vỏ sò: %d", [roundi(_count_target * _count_t)])


func _on_decision(kind: String, options: Variant) -> void:
	match kind:
		RunDecision.CARD:
			if _ceremony_slice:
				return   # hết lát cắt ở phòng trùm: lượt sắp bỏ, không mở màn chọn thẻ của trùm phụ
			card_pick.open(options as PackedStringArray)
		RunDecision.SHRINE:
			shrine_pick.open(options)
		RunDecision.MARKET:
			market_pick.open(options)
		RunDecision.START_BONUS:
			# Hành Trang (Mặt Trống `mt_khoi_dau`, 04 §3): đầu lượt, trước phòng 1 — cùng màn thẻ, không Đổi thẻ (chơi thử 29/10: thiếu nhánh
			# này thì phòng 1 không bao giờ dựng; tests/test_quyet_dinh_giao_dien.gd chốt mọi loại quyết định đều có màn).
			card_pick.open(options as PackedStringArray, RunDecision.START_BONUS)
		RunDecision.REVIVE:
			if is_practice():
				# Luyện trùm (02 §9): không có bảng Hồi sinh? — thua là về Thư Tịch.
				rc.submit_decision(RunDecision.REVIVE, "no")
				return
			_show_revive(options)


## Lượt Luyện trùm (02 §9; `cai_dat_luat.luyen_trum`).
func is_practice() -> bool:
	return rc != null and rc.world != null and LuyenTrum.is_practice(rc.world.state.rule_settings)


## Lượt thử thách ngày (`thu_thach` trong tiêu đề).
func is_daily() -> bool:
	return rc != null and rc.world != null and rc.world.state.challenge != null


## Phần thưởng của lượt vừa xong (KetThucLuot.apply) — {} nếu chưa hết lượt / lượt không lưu.
func rewards() -> Dictionary:
	return _rewards


func _on_events(events: Array[Dictionary]) -> void:
	if rc != null and rc.world != null and not is_practice():
		if _tracker == null:
			_tracker = TheoDoiLuot.new(rc.world.rules, int((Profile.data().get("dem", {}) as Dictionary).get("khong_xuoc_lien", 0)))
		_tracker.feed(events)
	# Thư Tịch (04 §5.1): gặp quái / hạ trùm / nhặt vỏ sò / lấy Chim Lạc Lửa lần đầu → mở trang. Chỉ lượt có lưu (như so_luot); Luyện trùm không.
	if rc != null and rc.save_enabled and not is_practice():
		var got := ThuTich.record_events(Profile.data(), events)
		if not got.is_empty():
			_new_pages.append_array(got)
			Profile.save_async()
	for e in events:
		match str(e["type"]):
			Events.PLAYER_HIT:
				_last_hit = e
				_last_hit_source = str(e.get("source", ""))
			Events.ENEMY_KILLED:
				_kills += 1
				if bool(e.get("boss", false)):
					_boss_killed = true
					_boss_killed_kind = str(e.get("kind", ""))
			Events.BOSS_DEFEATED:
				var room := rc.world.state.room_index if rc != null and rc.world != null else 0
				if slice_end_room > 0 and room >= slice_end_room and not _slice_done and rc != null:
					_slice_done = true
					_ceremony_slice = true
					_ceremony_left = BOSS_CEREMONY_S
				elif not bool(e.get("sub_boss", false)):
					_ceremony_left = BOSS_CEREMONY_S
			Events.ROOM_STARTED:
				if slice_end_room > 0 and int(e.get("room", 0)) > slice_end_room and not _slice_done and rc != null:
					_slice_done = true
					_end_slice.call_deferred()


## Hết lát cắt M1 (docs/08 §1: phòng 1–10): bỏ lượt (bản ghi + lưu đóng đúng luật) và hiện Kết quả "Qua phòng 10".
func _end_slice() -> void:
	if rc != null and rc.world != null and not rc.world.is_over():
		rc.submit_decision(RunDecision.QUIT, "abandon")


## Giây còn lại của khoảnh khắc hạ trùm trước khi hiện Kết quả (0 = không chờ) — test.
func ceremony_left() -> float:
	return _ceremony_left


func is_slice_done() -> bool:
	return _slice_done


# --- Tạm dừng ---------------------------------------------------------------------------------------

func open_pause() -> void:
	if _panel_kind == "goi_y":
		_close_panel()   # Back ở Tạm dừng › Gợi ý: về bảng Tạm dừng
	if rc == null or rc.world == null or rc.world.is_over() or _panel_kind != "":
		return
	rc.set_paused(true)
	_abandon_armed = false
	var box := _open_panel("tam_dung", tr("ui.tam_dung.tieu_de"))
	var wheel := CardPick.element_wheel()
	wheel.set_meta("lit", CardPick.owned_elements(rc.world))
	wheel.custom_minimum_size = Vector2(52, 52)
	wheel.size = Vector2(52, 52)
	var wc := CenterContainer.new()
	wc.add_child(wheel)
	box.add_child(wc)
	_build_pause_body(box)
	_add_button(box, tr("ui.tam_dung.tiep_tuc"), close_pause)
	# Phòng 0 hướng dẫn không lưu đầu phòng (RunController._in_tutorial_room) — không có "Lưu và về Làng".
	if rc.save_enabled and not rc._in_tutorial_room():
		_add_button(box, UiKit.tr_or("ui.tam_dung.ve_lang", "Lưu và về Làng"), func() -> void:
			rc.save_now()
			_close_panel()
			village_requested.emit())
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
	# Gợi ý đã hiện (05 §7.3: "xem lại trong Tạm dừng › Gợi ý") — chỉ khi đã có ít nhất một.
	var hints := _seen_hints()
	if not hints.is_empty():
		var hb := _add_button(box, UiKit.trf("ui.goi_y.nut", "Gợi ý (%d)", [hints.size()]), _show_hints)
		hb.tooltip_text = UiKit.tr_or("ui.goi_y.tieu_de", "Gợi ý")


## Thân bảng Tạm dừng (05 §4.7): lưới kỹ năng + Thần khí (chạm xem mô tả) và 4 chỉ số.
func _build_pause_body(box: VBoxContainer) -> void:
	var w := rc.world
	var ids := PackedStringArray()
	for id: String in w.skills.stacks:
		ids.append(id)
	box.add_child(_section(UiKit.tr_or("ui.tam_dung.ky_nang", "Kỹ năng")))
	if ids.is_empty():
		box.add_child(UiKit.label(UiKit.tr_or("ui.tam_dung.chua_co", "Chưa có kỹ năng"), 8, UiKit.CHU_LAN))
	else:
		box.add_child(_icon_grid(ids, w))
	if not w.state.relics.is_empty():
		box.add_child(_section(UiKit.tr_or("ui.tam_dung.than_khi", "Thần khí")))
		box.add_child(_icon_grid(PackedStringArray(w.state.relics), w))
	_detail = UiKit.label(UiKit.tr_or("ui.tam_dung.cham_xem", "Chạm biểu tượng để xem"), 8, UiKit.CHU_LAN)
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
		[UiKit.tr_or("ui.chi_so.toc_danh", "Tốc đánh"), UiKit._fmt_num(snappedf(float(st.get("attack_speed", 1.2)), 0.01), false,
			TranslationServer.get_locale().begins_with("vi")) + "/s"],
		[UiKit.tr_or("ui.chi_so.chi_mang", "Chí mạng"), "%d%%" % roundi(100.0 * float(st.get("crit_chance", 0.05)))],
		[UiKit.tr_or("ui.chi_so.giam", "Giảm sát thương"), "%d%%" % roundi(100.0 * reduce)],
		[UiKit.tr_or("ui.chi_so.mau", "Máu"), "%d/%d" % [maxi(0, w.player.hp), w.player.hp_max]],
		[UiKit.tr_or("ui.chi_so.vo_so", "Vỏ sò"), str(w.state.shells)]]:
		var k := UiKit.label(str(pair[0]), 8, UiKit.CHU_MO_TA)
		var v := UiKit.label(str(pair[1]), 10, UiKit.MUC, true)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.custom_minimum_size = Vector2(52, 0)
		grid.add_child(k)
		grid.add_child(v)
	box.add_child(grid)


func _section(text: String) -> Label:
	return UiKit.label(text.to_upper(), 7, UiKit.SON, true)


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
			var ic := UiKit.icon_rect(tex, Vector2(32, 32))
			ic.name = "Icon"
			b.add_child(ic)
		else:
			b.text = CardPick._initials(UiKit.skill_name(id))
			b.add_theme_color_override("font_color", UiKit.MUC)
		var n := w.skills.count(id)
		if n > 1:
			var c := UiKit.number_label("×%d" % n, UiKit.TRANG, "vang")
			c.position = Vector2(19, 20)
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
	_detail.add_theme_color_override("font_color", UiKit.MUC)


func _hud() -> Hud:
	return rc.get_node_or_null("HUD") as Hud if rc != null else null


func _seen_hints() -> PackedStringArray:
	var h := _hud()
	return h.seen_hints() if h != null else PackedStringArray()


## Tạm dừng › Gợi ý (05 §7.3): danh sách gợi ý đã hiện, "Quay lại" về bảng Tạm dừng (trận vẫn dừng).
func _show_hints() -> void:
	var box := _open_panel("goi_y", UiKit.tr_or("ui.goi_y.tieu_de", "Gợi ý"))
	for id in _seen_hints():
		var l := UiKit.label("• " + Hud.hint_text(id), 9, UiKit.MUC)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(196, 0)
		box.add_child(l)
	_add_button(box, UiKit.tr_or("ui.chon_chuong.quay_lai", "Quay lại"), func() -> void:
		_close_panel()
		open_pause())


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
	if "ad" in opts and rc != null and rc.ad_available("hoi_sinh"):   # bản phát hành 1.0 (KiemTien): không có
		_add_button(box, tr("ui.hoi_sinh.qc"), _revive_ad)
	if "gem" in opts:
		var b := _add_button(box, tr("ui.hoi_sinh.ngoc"), func() -> void: _revive("gem"))
		var have := int(Profile.data().get("ngoc_trai", 0))
		b.disabled = have < REVIVE_GEMS
		if b.disabled:
			# Chơi thử nc2 §3.6: nút mờ mà không nói vì sao — ghi rõ đang có bao nhiêu Ngọc.
			var why := UiKit.label(UiKit.trf("ui.hoi_sinh.thieu_ngoc", "Đang có %d Ngọc — cần %d", [have, REVIVE_GEMS]), 8, UiKit.SON)
			why.name = "ThieuNgoc"
			why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(why)
	_add_decline()


## Duyệt RC 30/10 N1: "Thôi" từng nằm giữa bảng — đúng chỗ người chơi chạm đúp Hóa Rồng; cú chạm 2,7 s sau khi bảng mở bỏ mất quyền hồi
## sinh. Nay "Thôi" là nút phụ ở ĐÁY màn (cách đáy DECLINE_BOTTOM px, ngoài tờ bảng — quảng cáo / ngọc vẫn là hai nút lớn giữa màn) và cần
## HAI chạm: chạm 1 đổi chữ thành "Chạm lần nữa để bỏ hồi sinh", chạm 2 (cách chạm 1 ≥ DECLINE_GAP s nếu là ngón thật — cú thứ hai của
## một chạm đúp không tính; trong DECLINE_WINDOW s, quá thì về lại "Thôi") mới bỏ. Tooltip luôn "Thôi" (kịch bản `nut Thôi` hai lần).
const DECLINE_GAP := 0.3
const DECLINE_WINDOW := 4.0
const DECLINE_BOTTOM := 24.0
var _decline: Button = null
var _decline_armed_at: float = -INF


func _add_decline() -> void:
	var dim := _root.get_node_or_null("Dim") as Control
	if dim == null:
		return
	var b := UiKit.button(tr("ui.hoi_sinh.thoi"), Vector2(176, 36))
	b.name = "NutThoi"
	b.tooltip_text = tr("ui.hoi_sinh.thoi")
	b.add_theme_font_size_override("font_size", 10)
	b.modulate = Color(1, 1, 1, 0.82)
	_decline = b
	_decline_armed_at = -INF
	b.pressed.connect(_on_decline)
	dim.add_child(b)
	_center_panel.call_deferred()


func _on_decline() -> void:
	if _decline == null or not panel_tap_ok():
		return
	var real := _tap.just_released(_clock)
	if _decline_armed_at == -INF or _clock - _decline_armed_at > DECLINE_WINDOW:
		_decline_armed_at = _clock
		_decline.text = UiKit.tr_or("ui.hoi_sinh.thoi_chac", "Chạm lần nữa để bỏ hồi sinh")
		_decline.modulate = Color(1, 1, 1, 1)
		UiKit.ui_sound(self)
		return
	if real and _clock - _decline_armed_at < DECLINE_GAP:
		return
	UiKit.ui_sound(self)
	_revive("no")


## Chữ nút Thôi đang hiện ("" khi không có bảng Hồi sinh?) — test, kịch bản `kiem`.
func decline_text() -> String:
	return _decline.text if _decline != null and is_instance_valid(_decline) else ""


func _tick_decline() -> void:
	if _decline != null and is_instance_valid(_decline) and _decline_armed_at != -INF and _clock - _decline_armed_at > DECLINE_WINDOW:
		_decline_armed_at = -INF
		_decline.text = tr("ui.hoi_sinh.thoi")
		_decline.modulate = Color(1, 1, 1, 0.82)


## Hồi sinh bằng quảng cáo (04 §7.1 `hoi_sinh`): xin qua RunController (07 §7: "ad" chỉ ghi khi quảng cáo trả ok). Đóng bảng trong lúc
## xem; quảng cáo hỏng / bị đóng mà World còn chờ → mở lại bảng.
func _revive_ad() -> void:
	if rc == null:
		return
	_close_panel()
	if not rc.ad_finished.is_connected(_on_revive_ad_finished):
		rc.ad_finished.connect(_on_revive_ad_finished)
	if not rc.request_revive_ad() and rc.world != null and rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE:
		_show_revive(rc.world.awaiting_options)


func _on_revive_ad_finished(kind: String, _placement: String, ok: bool) -> void:
	if kind != RunDecision.REVIVE or ok or rc == null or rc.world == null:
		return
	if rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE:
		_show_revive(rc.world.awaiting_options)


func _revive(v: String) -> void:
	if rc == null:
		return
	# Đóng bảng TRƯỚC khi gửi: "Thôi" kết thúc lượt ngay trong submit_decision → run_finished mở bảng Kết quả.
	_close_panel()
	if rc.submit_decision(RunDecision.REVIVE, v):
		if v == "gem":
			Profile.data()["ngoc_trai"] = int(Profile.data()["ngoc_trai"]) - REVIVE_GEMS
			Profile.save()
	elif rc.world != null and rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE:
		_show_revive(rc.world.awaiting_options)


# --- Kết quả --------------------------------------------------------------------------------------------

func _on_finished(result: String, _record: Dictionary) -> void:
	if _ceremony_left > 0.0:
		_pending_finish = [result, _record]
		return
	card_pick.close()
	shrine_pick.close()
	market_pick.close()
	_close_panel()
	var w := rc.world
	# Lõi hết lát cắt ngay ở phòng cuối (A, chơi thử M1 lượt 3 C2: `cai_dat_luat.het_sau`) → kết quả `het_lat_cat`, nền vẫn là phòng trùm.
	# Đường cũ (vào phòng N+1 thì bỏ lượt, ở `_on_events`) chỉ còn cho bản lưu cũ không có khóa `het_sau`.
	if result == World.RESULT_SLICE:
		_slice_done = true
		if w.state.slice_end_room() > 0:
			slice_end_room = w.state.slice_end_room()
	# Lượt không lưu (bot --tu-dong, ảnh chụp, đo hiệu năng, test) không được tính vào hồ sơ: so_luot mở dần tính năng (05 §7.2).
	# Lượt kiểm thử có lưu (kịch bản) ghi vào thư mục kiểm thử của main.gd, không phải hồ sơ thật.
	var room := w.state.room_index
	if _slice_done:
		room = mini(room, slice_end_room)
	# 04 §2.1: lượt đầu đời mang về tối thiểu giá ô Mặt Trống đầu tiên (MatTrong.shells_home) — tính trước record_run_end (tăng so_luot).
	_home_shells = MatTrong.shells_home(w.state.shells, int(Profile.data().get("so_luot", 0))) if rc.save_enabled else w.state.shells
	var practice := is_practice()
	var daily := is_daily()
	if practice:
		_home_shells = 0   # Luyện trùm: không thưởng vỏ sò (02 §9)
	_rewards = {}
	if rc.save_enabled and not practice:
		# Story 007: phần hồ sơ sau lượt — TRƯỚC record_chapter_win (lần đầu thắng Ác Mộng).
		var won := result == "thang" and not _slice_done
		var tk := _tracker.tong_ket(w.state, "thang" if won else result) if _tracker != null else {}
		_rewards = KetThucLuot.apply(Profile.data(), tk, {"che_do": "thu_thach" if daily else "thuong", "chuong": w.state.chapter,
			"do_kho": w.state.difficulty, "ket_qua": "thang" if won else result, "phong": room, "ngay": str(w.state.challenge),
			"doi_the_du_tru_da_dung": w.state.rerolls_reserve_used}, w.rules)
		Profile.record_run_end(w.state.chapter, room, "thu_thach" if daily else w.state.difficulty)
		if won and not daily:
			Profile.record_chapter_win(w.state.chapter, w.state.difficulty)
			for id in ThanhTuu.sync(Profile.data()):
				(_rewards["thanh_tuu"] as Array).append(id)
		# Vỏ sò nhặt trong lượt về hồ sơ (04 §2.1 — phần thưởng đường xa / thắng: M2, Kết quả đầy đủ).
		Profile.data()["vo_so"] = int(Profile.data().get("vo_so", 0)) + _home_shells
		Profile.save()
	var title := tr({"thang": "ui.ket_qua.thang", "thua": "ui.ket_qua.thua", "bo": "ui.ket_qua.bo"}.get(result, "ui.ket_qua.thua") as String)
	var title_size := 24
	var giong_lost := result == "thua" and Hud.is_thanh_giong(w.state.nhan_vat)
	if giong_lost:
		# Bản 1.2 (docs/11 §2 #5): Gióng là Thánh — thua không ghi THUA / "Bị hạ", chỉ "Trận chưa thành" (cỡ nhỏ hơn cho vừa khung en).
		title = UiKit.tr_or(GIONG_DEFEAT_KEY, "Trận chưa thành")
		title_size = 16
	var title_col := UiKit.MUC
	if practice:
		title = UiKit.tr_or("ui.ket_qua.luyen_xong", "LUYỆN XONG") if result == "thang" or _slice_done else title
		title_col = UiKit.SON if result == "thua" else UiKit.CHAM
	elif _slice_done:
		title = UiKit.trf("ui.ket_qua.qua_phong", "QUA PHÒNG %d", [slice_end_room])
		title_col = UiKit.CHAM
	elif result == "thua":
		title_col = UiKit.SON
	var box := _open_panel("ket_qua", title, title_size, title_col)
	if result == "thang" or _slice_done:
		_panel_seal = 1   # thắng / qua lát cắt: triện tròn mặt trời (thua: vuông chim Lạc)
	if practice:
		var kind := str(w.state.rule_settings.get("luyen_trum", ""))
		var sub := UiKit.trf("ui.ket_qua.luyen_trum", "Luyện trùm · %s · không nhận thưởng", [killer_name(kind)])
		box.add_child(_center(UiKit.label(sub, 8, UiKit.CHU_LAN)))
	elif daily:
		var dl := UiKit.trf("ui.ket_qua.thu_thach", "Thử thách ngày · %s", [Lich.hien_thi(str(w.state.challenge))])
		box.add_child(_center(UiKit.label(dl, 8, UiKit.CHAM, true)))
	if _slice_done and not practice:
		# GĐMT lượt 1 §5: `--het-sau=9` ghi "Thuồng Luồng đã bị trừ" khi chưa gặp trùm — chỉ ghi khi thật sự đã hạ trùm phụ / trùm.
		# Tên trùm theo con vừa hạ (chơi thử story 005: chương 2 ghi "Thuồng Luồng" dù vừa hạ Cáo Ba Đuôi); thiếu thì `trum_phu` của chương.
		var sub := UiKit.tr_or("ui.ket_qua.het_lat_cat_chua_trum", "Hết bản thử")
		if _boss_killed:
			sub = UiKit.trf("ui.ket_qua.het_lat_cat", "Hết bản thử — %s đã bị trừ", [killer_name(slain_boss_kind(w))])
		box.add_child(_center(UiKit.label(sub, 8, UiKit.CHU_LAN)))
	box.add_child(_center(UiKit.label(UiKit.trf("ui.ket_qua.phong", "Chương %d · phòng %d", [w.state.chapter, room]), 10, UiKit.MUC)))
	var secs := int(float(w.step_index) / float(World.STEPS_PER_SECOND))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	for pair: Array in [
		[UiKit.tr_or("ui.ket_qua.thoi_gian", "Thời gian"), "%d:%02d" % [secs / 60, secs % 60]],
		[UiKit.tr_or("ui.ket_qua.quai_ha", "Quái hạ"), str(_kills)]]:
		var k := UiKit.label(str(pair[0]), 8, UiKit.CHU_MO_TA)
		var v := UiKit.label(str(pair[1]), 10, UiKit.MUC, true)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.custom_minimum_size = Vector2(60, 0)
		grid.add_child(k)
		grid.add_child(v)
	var gc := CenterContainer.new()
	gc.add_child(grid)
	box.add_child(gc)
	_count_target = _home_shells
	_count_t = 0.0 if is_inside_tree() else 1.0
	_count_label = _center(UiKit.label(UiKit.trf("ui.ket_qua.vo_so", "Vỏ sò: %d", [_count_target if _count_t >= 1.0 else 0]), 12, UiKit.MUC, true))
	box.add_child(_count_label)
	if result == "thua" and not _last_hit.is_empty():
		var by_key := GIONG_HELD_KEY if giong_lost else "ui.ket_qua.bi_ha"
		var by := _center(UiKit.label(UiKit.trf(by_key, "Bị hạ bởi: %s", [killer_text(_last_hit)]), 10, UiKit.SON, true))
		box.add_child(by)
		var tip := tip_for(_last_hit, w.step_index)
		if tip != "":
			var tl := _center(UiKit.label(tip, 8, UiKit.CHU_MO_TA))
			tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tl.custom_minimum_size = Vector2(196, 0)
			box.add_child(tl)
	if not _new_pages.is_empty():
		box.add_child(_new_pages_row())
	var rw := _rewards_row()
	if rw != null:
		box.add_child(rw)
	_bonus_button = null
	_bonus_done = false
	if rc.save_enabled and _home_shells > 0 and _ads_ready("thuong_them"):
		_bonus_button = _add_button(box, UiKit.tr_or("ui.ket_qua.thuong_them", "+50% vỏ sò (quảng cáo)"), _on_bonus)
		_bonus_button.name = "NutThuongThem"
	var back_text := UiKit.tr_or("ui.ket_qua.ve_thu_tich", "Về Thư Tịch") if practice else UiKit.tr_or("ui.ket_qua.ve_lang", "Về Làng")
	_add_button(box, back_text, func() -> void: village_requested.emit())


## Trùm đã hạ trong lượt cho dòng "Hết bản thử — <trùm> đã bị trừ": loại trùm của sự kiện ENEMY_KILLED, không có thì `trum_phu` của chương.
func slain_boss_kind(w: World) -> String:
	if _boss_killed_kind != "":
		return _boss_killed_kind
	if w != null and w.rules != null and w.state != null:
		return str(w.rules.chapter(w.state.chapter).get("trum_phu", ""))
	return ""


## Dải "Phần thưởng" ở Kết quả (05 §4.8 "thành tựu mới hiện dạng thẻ nhỏ"): ngọc, thưởng thử thách ngày, thành tựu mới, trang phục,
## kỹ năng mở. null khi không có gì.
func _rewards_row() -> Control:
	if _rewards.is_empty():
		return null
	var lines := PackedStringArray()
	var tt: Dictionary = _rewards.get("thu_thach", {})
	if int(tt.get("vo_so", 0)) > 0 or int(tt.get("ngoc_trai", 0)) > 0:
		lines.append(UiKit.trf("ui.ket_qua.thuong_thu_thach", "Thử thách ngày: +%d vỏ sò, +%d Ngọc", [int(tt.get("vo_so", 0)),
			int(tt.get("ngoc_trai", 0))]))
	if int(_rewards.get("ngoc", 0)) > 0:
		lines.append(UiKit.trf("ui.ket_qua.ngoc_them", "+%d Ngọc Trai", [int(_rewards["ngoc"])]))
	var names := PackedStringArray()
	for id: Variant in _rewards.get("thanh_tuu", []):
		names.append(ThanhTuu.title(str(id)))
	if not names.is_empty():
		lines.append(UiKit.trf("ui.ket_qua.thanh_tuu_moi", "Thành tựu mới: %s", [", ".join(names)]))
	for id: Variant in _rewards.get("trang_phuc", []):
		lines.append(UiKit.trf("ui.ket_qua.trang_phuc_moi", "Trang phục mới: %s", [TrangPhuc.title(str(id))]))
	var sk := PackedStringArray()
	for id: Variant in _rewards.get("ky_nang", []):
		sk.append(UiKit.skill_name(str(id)))
	if not sk.is_empty():
		lines.append(UiKit.trf("ui.ket_qua.ky_nang_moi", "Kỹ năng mới mở: %s", [", ".join(sk)]))
	if lines.is_empty():
		return null
	var p := PanelContainer.new()
	p.name = "PhanThuong"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.NHU, 0.92)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	var l := UiKit.label("\n".join(lines), 8, UiKit.MUC, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(184, 0)
	p.add_child(l)
	return p


## Thẻ nhỏ "Trang Thư Tịch mới" ở Kết quả (05 §4.8): tên các trang mở trong lượt.
func _new_pages_row() -> Control:
	var names := PackedStringArray()
	for id in _new_pages:
		names.append(ThuTich.page_name(id))
	var p := PanelContainer.new()
	p.name = "TrangMoi"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.CHAM, 0.9)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	var l := UiKit.label(UiKit.trf("ui.ket_qua.trang_moi", "Thư Tịch mới: %s", [", ".join(names)]), 8, UiKit.GIAY, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(184, 0)
	p.add_child(l)
	return p


## Nhà cung cấp quảng cáo của lượt (RunController.ads — một đường cho hồi sinh, đổi thẻ, +50% vỏ sò; test thay `rc.ads_provider`).
func _ads() -> Object:
	return rc.ads() if rc != null else null


func _ads_ready(placement: String) -> bool:
	var a := _ads()
	return a != null and a.has_method("is_available") and bool(a.call("is_available", placement))


## "+50% vỏ sò (quảng cáo)" (04 §7.1 `thuong_them`, 1/lượt; Ấn Thủy Phủ nhận ngay): cộng ⌊vỏ sò lượt × 0,5⌋ vào hồ sơ SAU khi quảng
## cáo trả thưởng (07 §11).
func _on_bonus() -> void:
	var a := _ads()
	if _bonus_done or a == null or not a.has_signal("rewarded"):
		return
	_bonus_done = true
	if _bonus_button != null and is_instance_valid(_bonus_button):
		_bonus_button.disabled = true
	a.connect("rewarded", _on_bonus_rewarded, CONNECT_ONE_SHOT)
	a.call("show_rewarded", "thuong_them")


func _on_bonus_rewarded(placement: String, ok: bool) -> void:
	if placement != "thuong_them" or rc == null or rc.world == null:
		return
	if not ok:
		_bonus_done = false
		if _bonus_button != null and is_instance_valid(_bonus_button):
			_bonus_button.disabled = false
		return
	var shells := _home_shells
	var extra := bonus_shells(shells)
	Profile.data()["vo_so"] = int(Profile.data().get("vo_so", 0)) + extra
	Profile.save()
	if _count_label != null and is_instance_valid(_count_label):
		_count_t = 1.0
		_count_label.text = UiKit.trf("ui.ket_qua.vo_so_them", "Vỏ sò: %d + %d", [shells, extra])
	if _bonus_button != null and is_instance_valid(_bonus_button):
		_bonus_button.text = UiKit.tr_or("ui.ket_qua.da_nhan_them", "Đã nhận thêm")


## Phần thưởng thêm của nút +50% (04 §7.1): ⌊vỏ sò nhặt trong lượt × 0,5⌋.
static func bonus_shells(shells: int) -> int:
	return floori(float(shells) * 0.5)


func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## "Tôm Binh (đạn)", "Cá Kiếm (húc)" (05 §4.8): tên quái từ `owner_kind` (hoặc `cham:<kind>`), tên đòn từ `attack`
## (khóa `don.<quái>.<id>` rồi `don.<id>`), không có đòn thì theo nguồn (đạn / chạm thân / gai). Thiếu khóa thì tên chung ("đòn",
## "Yêu quái") — **không bao giờ in mã thô** (chơi thử story 005: "Hồ Tinh (mua_lua)", "Yêu Binh Khiên (dam_giao)").
static func killer_text(hit: Dictionary) -> String:
	var src := str(hit.get("source", ""))
	var kind := str(hit.get("owner_kind", ""))
	if kind == "" and src.begins_with("cham:"):
		kind = src.substr(5)
	var how := ""
	var atk := str(hit.get("attack", ""))
	if atk != "":
		how = attack_name(kind, atk)
	elif src == "dan":
		how = UiKit.tr_or("nguon.dan", "đạn")
	elif src.begins_with("cham:"):
		how = UiKit.tr_or("nguon.cham", "chạm thân")
	elif src == "gai":
		return UiKit.tr_or("nguon.gai_dai", "Ô gai")
	else:
		how = attack_name(kind, src)
	if kind == "":
		return how
	return "%s (%s)" % [killer_name(kind), how]


## Tên đòn cho "Bị hạ bởi": `don.<quái>.<id>` (vd. Ma Trơi "bắn quạt") → `don.<id>` → tên chung `nguon.don` ("đòn").
static func attack_name(kind: String, atk: String) -> String:
	if kind != "":
		var k := "don.%s.%s" % [kind, atk]
		var s := TranslationServer.translate(k)
		if s != k:
			return s
	return UiKit.tr_or("don.%s" % atk, UiKit.tr_or("nguon.don", "đòn"))


## Tên quái cho "Bị hạ bởi": `quai.<kind>.ten`; bản giả của trùm / bóng giả (`<kind>_gia`) mang tên bản thật; thiếu → "Yêu quái".
static func killer_name(kind: String) -> String:
	for k: String in [kind, kind.trim_suffix("_gia")]:
		var key := "quai.%s.ten" % k
		var s := TranslationServer.translate(key)
		if s != key:
			return s
	return UiKit.tr_or("nguon.yeu_quai", "Yêu quái")


## Mẹo theo nguyên nhân (05 §4.8, `assets/data/meo.json`): trùm → mẹo của trùm đó; quái có mục riêng (`quai.<id>`, chương 2) → mẹo
## của đòn đó; vật thể (`vat.<nguồn>`); gai; chạm thân; đòn có báo trước (vạch/vòng đỏ); đạn.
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
	if kind == "" and src.begins_with("cham:"):
		kind = src.substr(5)
	kind = kind.trim_suffix("_gia")
	# Trùm (`trum.<id>`) rồi quái thường (`quai.<id>`, story 005): mẹo theo đòn `don.<attack>`, không có thì mẹo chung của con đó.
	for section: String in ["trum", "quai"]:
		var sec: Dictionary = d.get(section, {})
		if kind == "" or not sec.has(kind):
			continue
		var tk: Dictionary = sec[kind]
		var by_attack: Dictionary = tk.get("don", {})
		var atk := str(hit.get("attack", ""))
		if atk == "" and src.begins_with("cham:"):
			atk = "cham"
		if by_attack.has(atk):
			var al: Array = (by_attack[atk] as Dictionary).get(lang, (by_attack[atk] as Dictionary).get("vi", []))
			if not al.is_empty():
				return str(al[posmod(salt, al.size())])
		var arr: Array = tk.get(lang, tk.get("vi", []))
		if not arr.is_empty():
			return str(arr[posmod(salt, arr.size())])
	# Vật thể không chủ (vò dầu, bẫy kẹp, lau cháy — source = id đòn): mẹo riêng `vat.<nguồn>`.
	var vat: Dictionary = d.get("vat", {})
	if kind == "" and vat.has(src):
		var vl: Array = (vat[src] as Dictionary).get(lang, (vat[src] as Dictionary).get("vi", []))
		if not vl.is_empty():
			return str(vl[posmod(salt, vl.size())])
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

func _open_panel(kind: String, title: String, title_size: int = 16, title_col: Color = UiKit.MUC) -> VBoxContainer:
	_close_panel()
	_panel_kind = kind
	_panel_ready_at = _clock + PANEL_TAP_GUARD if kind in GUARDED_PANELS else -INF
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(UiKit.MUC * 0.5, CardPick.DIM)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.z_index = CardPick.PANEL_Z   # trên các lớp z của thẻ (CardPick.CARD_Z — gom lô thẻ, story 007 vòng 2)
	_root.add_child(dim)
	_panel = PanelContainer.new()
	var sb := UiKit.frame_style(UiKit.Frame.DONG).duplicate() as StyleBox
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
	_panel_seal = PANEL_SEALS.get(kind, -1)
	_panel_deco = Control.new()
	_panel_deco.name = "InTo"
	_panel_deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_deco.draw.connect(_draw_panel_print.bind(_panel_deco))
	dim.add_child(_panel_deco)
	_center_panel.call_deferred()
	return box


## Triện đóng lên bảng theo loại: Hồi sinh / Thua = vuông chim Lạc, Tạm dừng không đóng. Kết quả thắng / qua lát cắt đổi sang tròn.
const PANEL_SEALS := {"hoi_sinh": 0, "ket_qua": 0}
const TOOTH_W := 6.0                 # răng cưa mép trên / dưới (px logic) — như mép xà HUD (hud_dai.png, mockup_tran)
const TOOTH_H := 3.0


## Tờ bảng in khắc gỗ: răng cưa mực ở mép trên + dưới (ngoài tờ — không che chữ), nét đục ngắn dọc trong viền, triện son góc phải
## trên (xoay −6°, lấn ra ngoài mép như dấu đóng tay). Vẽ bằng draw_primitive / draw_rect / một texture → vài draw call. Tất định
## (băm theo chỉ số) để ảnh chụp ổn định.
func _draw_panel_print(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	if w <= 0.0 or h <= 0.0:
		return
	var ink := UiKit.MUC
	var cols := PackedColorArray([ink, ink, ink])
	var n := int(w / TOOTH_W)
	var step := w / float(maxi(1, n))
	for i in n:
		var x0 := step * float(i)
		var j := _hash01(i) * 1.2
		# trên: chóp hướng lên; dưới: chóp hướng xuống (tờ bị xé theo răng ván in)
		c.draw_primitive(PackedVector2Array([Vector2(x0, 0.5), Vector2(x0 + step * 0.5, -TOOTH_H - j), Vector2(x0 + step, 0.5)]),
			cols, PackedVector2Array())
		c.draw_primitive(PackedVector2Array([Vector2(x0, h - 0.5), Vector2(x0 + step * 0.5, h + TOOTH_H + j), Vector2(x0 + step, h - 0.5)]),
			cols, PackedVector2Array())
	# nét đục: vạch mực ngắn dọc trong viền (cách mép 6 px), dài 2–6 px, thưa không đều
	var inset := 6.0
	var dash := Color(ink, 0.5)
	var x := inset + 2.0
	var k := 0
	while x < w - inset - 2.0:
		var ln := 2.0 + 4.0 * _hash01(k + 101)
		c.draw_rect(Rect2(x, inset, minf(ln, w - inset - x), 0.75), dash)
		c.draw_rect(Rect2(w - x - ln, h - inset - 0.75, minf(ln, w - inset - x), 0.75), dash)
		x += ln + 3.0 + 7.0 * _hash01(k + 37)
		k += 1
	var y := inset + 4.0
	while y < h - inset - 4.0:
		var ln := 2.0 + 4.0 * _hash01(k + 211)
		c.draw_rect(Rect2(inset, y, 0.75, minf(ln, h - inset - y)), dash)
		c.draw_rect(Rect2(w - inset - 0.75, h - y - ln, 0.75, minf(ln, h - inset - y)), dash)
		y += ln + 3.0 + 7.0 * _hash01(k + 59)
		k += 1
	if _panel_seal >= 0:
		var seal := UiKit.cell(SEAL_TEX, _panel_seal)
		if seal != null:
			var sz := Vector2(30, 30)
			c.draw_set_transform(Vector2(w - 12.0, 12.0), deg_to_rad(-6.0), Vector2.ONE)
			c.draw_texture_rect(seal, Rect2(-sz / 2.0, sz), false)
			c.draw_set_transform(Vector2.ZERO)


static func _hash01(i: int) -> float:
	return float(posmod(i * 2654435761, 1000)) / 1000.0


func _center_panel() -> void:
	if _panel == null:
		return
	var vp := UiKit.view_size(_root)
	_panel.reset_size()
	_panel.position = ((vp - _panel.size) / 2.0).round()
	if _decline != null and is_instance_valid(_decline):
		_decline.reset_size()
		_decline.position = Vector2(roundf((vp.x - _decline.size.x) / 2.0), roundf(vp.y - DECLINE_BOTTOM - _decline.size.y))
	if _panel_deco != null and is_instance_valid(_panel_deco):
		_panel_deco.position = _panel.position
		_panel_deco.size = _panel.size
		_panel_deco.queue_redraw()


func _add_button(box: VBoxContainer, text: String, cb: Callable) -> Button:
	var b := UiKit.button(text, Vector2(180, 36))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if cb.is_valid():
		b.pressed.connect(func() -> void:
			if not panel_tap_ok():
				return
			UiKit.ui_sound(self)
			cb.call())
	box.add_child(b)
	_center_panel.call_deferred()
	return b


func _input(ev: InputEvent) -> void:
	if _panel_kind != "":
		_tap.feed(ev, _clock)


## Nút của bảng vừa được bấm có nhận không: bảng không lọc, hoặc bấm không do một lần nhấc ngón thật (kịch bản / test `pressed.emit()`)
## → nhận; chạm tay thật → chỉ khi TapGuard cho là chạm đúng nghĩa, ngón đặt sau `_panel_ready_at`.
func panel_tap_ok() -> bool:
	if _panel_ready_at == -INF or not _tap.just_released(_clock):
		return true
	return _tap.is_tap(_panel_ready_at, _clock)


## Còn bao nhiêu giây bảng hiện tại chưa nhận chạm tay (0 = nhận ngay / bảng không lọc) — test, kịch bản.
func panel_time_until_ready() -> float:
	return maxf(0.0, _panel_ready_at - _clock) if _panel_kind != "" and _panel_ready_at != -INF else 0.0


func tap_guard() -> TapGuard:
	return _tap


func clock() -> float:
	return _clock


func _close_panel() -> void:
	_panel_kind = ""
	_panel_ready_at = -INF
	_detail = null
	_count_label = null
	var dim := _root.get_node_or_null("Dim")
	if dim != null:
		_root.remove_child(dim)
		dim.queue_free()
	_panel = null
	_panel_deco = null
	_panel_seal = -1
	_decline = null
	_decline_armed_at = -INF
