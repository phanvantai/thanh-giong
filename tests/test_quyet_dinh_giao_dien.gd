extends RefCounted
## Mọi quyết định lõi đều có giao diện (chốt chống "World chờ mà không có màn nào hỏi"): lần thứ hai một quyết định lõi thiếu giao diện —
## story 002 thiếu bảng Chợ (MARKET), story 006 thiếu Hành Trang (START_BONUS, chơi thử 29/10: phòng 1 trống, không đi được, nhạc không lên,
## "Lưu và về Làng" mất lượt). Bot, kịch bản `chon` và DemoPilot tự trả lời quyết định nên các test cũ không thấy lỗi.
##
## `test_moi_quyet_dinh_lo_deu_co_giao_dien` duyệt **mọi hằng** của `src/core/run_decision.gd` (`get_script_constant_map`, không danh sách
## tay): mỗi loại lõi tự nêu ra (`_begin_decision` / `begin_decision_with` trong `src/`) phải có một cảnh trong `CANH` — dựng RunController +
## RunOverlay thật (`run.tscn`), **không nguồn quyết định nào** (không bot, không kịch bản, `override_source = null`), đưa World tới chỗ chờ
## loại đó bằng đường lõi thật, rồi bấm qua **giao diện đang hiện** (thẻ / thẻ Miếu / bảng Chợ / nút bảng) và đòi World nhận quyết định.
## Thêm hằng mới mà không thêm cảnh (hoặc miễn trừ có lý do) → test hỏng.
##
## Hành Trang (Mặt Trống `mt_khoi_dau`, 04 §3): màn chọn đầu lượt, lưu / tiếp tục lúc đang chọn.

const DT := 1.0 / 60.0
const SCAN_DIR := "res://src"

## Loại quyết định lõi KHÔNG BAO GIỜ tự nêu ra (không có `_begin_decision(RunDecision.X…)`) — miễn trừ, kèm lý do. Test kiểm lại bằng cách
## quét mã: loại miễn trừ mà lõi lại nêu ra → hỏng.
const MIEN_TRU := {
	"REROLL": "câu trả lời khác cho lúc đang chờ CARD (World._apply_reroll chỉ nhận khi awaiting_kind == CARD) — nút Đổi thẻ của CardPick, "
		+ "test_giao_dien::test_chon_the_chong_cham_nham_va_doi",
	"QUIT": "người chơi tự nêu (Tạm dừng › Bỏ lượt, Làng › Bỏ lượt, hết lát cắt) — World nhận bất cứ lúc nào, không có trạng thái chờ QUIT",
}

## Cảnh đưa World tới chỗ chờ từng loại (tên hằng → tên hàm `_canh_<...>` của file này).
const CANH := {
	"CARD": "_canh_the",
	"SHRINE": "_canh_mieu",
	"MARKET": "_canh_cho",
	"REVIVE": "_canh_hoi_sinh",
	"START_BONUS": "_canh_hanh_trang",
}


# =====================================================================================================
# Dựng lượt có hình (headless) — như test_giao_dien.gd
# =====================================================================================================

func _make_run(t: Object) -> RunController:
	var tree := t as SceneTree
	var ps := load("res://scenes/run.tscn") as PackedScene
	if tree == null or ps == null:
		return null
	var rc := ps.instantiate() as RunController
	rc.save_enabled = false
	rc.record_to_disk = false
	(rc.get_node("WorldView") as WorldView).sound_enabled = false
	tree.root.add_child(rc)
	if not rc.is_node_ready():
		for n: Node in [rc.get_node("WorldView"), rc.get_node("HUD"), rc.get_node("Overlay"), rc]:
			n.call("_ready")
	return rc


func _free_run(t: Object, rc: RunController) -> void:
	if rc == null:
		return
	(t as SceneTree).root.remove_child(rc)
	rc.free()
	UiKit.clear_cache()


func _header(seed_value: int, debug: Dictionary = {}, profile: Dictionary = {}, rule_settings: Dictionary = {}) -> Dictionary:
	var st := RunState.new()
	st.seed_value = seed_value
	st.debug = debug.duplicate(true)
	st.profile.merge(profile.duplicate(true), true)
	st.rule_settings.merge(rule_settings.duplicate(true), true)
	return st.to_header()


## Một khung "có vẽ": RunController bước + view / HUD / lớp phủ chạy _process (headless không tự gọi). Không nguồn quyết định nào.
func _frame(rc: RunController) -> void:
	rc.advance(DT)
	(rc.get_node("WorldView") as WorldView)._process(DT)
	(rc.get_node("HUD") as Hud)._process(DT)
	var ov := rc.get_node("Overlay") as RunOverlay
	ov._process(DT)
	ov.card_pick._process(DT)
	ov.shrine_pick._process(DT)
	ov.market_pick._process(DT)


func _awaits(rc: RunController, kind: String) -> bool:
	return rc.world != null and rc.world.is_awaiting() and rc.world.awaiting_kind == kind


## Chạy khung tới khi World chờ `kind` (mỗi khung gọi `nudge` nếu có — chỉ dời / hạ đối tượng lõi, không gửi quyết định). Trả true nếu tới.
func _run_until(rc: RunController, kind: String, frames: int, nudge: Callable = Callable()) -> bool:
	for i in frames:
		if _awaits(rc, kind):
			return true
		if rc.world.is_over():
			return false
		if nudge.is_valid():
			nudge.call(rc.world)
		_frame(rc)
	return _awaits(rc, kind)


## Bấm qua giao diện ĐANG HIỆN (bất kể loại): thẻ kỹ năng → `choose(0)`; thẻ Miếu → thẻ đầu; Chợ → "Đi tiếp"; bảng của lớp phủ
## (Hồi sinh?...) → nút bật cuối cùng. Chờ hết chống chạm nhầm như người. Trả mô tả giao diện đã dùng, "" nếu không có giao diện nào.
func _press_visible_ui(rc: RunController) -> String:
	var ov := rc.get_node("Overlay") as RunOverlay
	for i in 90:   # ≤ 1,5 s: thẻ lật xong + chống chạm nhầm 0,3 s
		_frame(rc)
	# "Đang hiện" = hiện VÀ có nội dung (màn chưa mở lần nào vẫn `visible` mặc định của Control, nhưng không có thẻ / nút nào).
	if ov.card_pick.visible and not ov.card_pick.card_ids().is_empty():
		return "card_pick" if ov.card_pick.choose(0) else ""
	if ov.shrine_pick.visible and not ov.shrine_pick.values().is_empty():
		return "shrine_pick" if ov.shrine_pick.choose_value(ov.shrine_pick.value_at(0)) else ""
	if ov.market_pick.visible and not ov.market_pick.values().is_empty():
		return "market_pick" if ov.market_pick.choose_value(Market.LEAVE) else ""
	if ov._panel_kind != "" and ov._panel != null and is_instance_valid(ov._panel) and ov._panel.visible:
		var last: Button = null
		# Cả lớp tối của bảng (cha của tờ bảng): nút Thôi của Hồi sinh? nằm ở đáy màn, ngoài tờ (duyệt RC 30/10 N1).
		for n in ov._panel.get_parent().find_children("*", "Button", true, false):
			var b := n as Button
			if b != null and b.visible and not b.disabled:
				last = b
		if last != null:
			var kind := ov._panel_kind
			last.pressed.emit()
			if is_instance_valid(last) and ov._panel_kind == kind and str(last.name) == "NutThoi":
				last.pressed.emit()   # Thôi cần hai chạm
			return "panel:" + kind
	return ""


# --- Cảnh từng loại: chỉ đường lõi thật, không quyết định nào được gửi ---------------------------------------------------------

## CARD: sạch phòng 1 (hạ mọi quái còn sống mỗi khung) → World mời chọn thẻ.
func _canh_the(rc: RunController) -> bool:
	rc.start_new(_header(5, {"bat_tu": true}))
	return _run_until(rc, RunDecision.CARD, 3000, func(w: World) -> void:
		for e in w.enemies:
			if e.alive:
				w.kill_enemy(e))


## SHRINE: phòng 5 chương 1 là Miếu — đứng trong vùng dâng hương.
func _canh_mieu(rc: RunController) -> bool:
	rc.start_new(_header(5, {"bat_tu": true, "phong_dau": 5}))
	return _run_until(rc, RunDecision.SHRINE, 600, func(w: World) -> void:
		if w.room != null and w.room.shrine_pos.is_finite():
			w.player.pos = w.room.shrine_pos)


## MARKET: phòng 11 chương 1 là Chợ phiên (lát cắt tắt) — đứng cạnh thúng.
func _canh_cho(rc: RunController) -> bool:
	(rc.get_node("Overlay") as RunOverlay).slice_end_room = 0
	rc.start_new(_header(5, {"bat_tu": true, "phong_dau": 11, "vo_so": 150}, {}, {"het_sau": 0}))
	return _run_until(rc, RunDecision.MARKET, 600, func(w: World) -> void:
		if w.room != null and w.room.market_pos.is_finite():
			w.player.pos = w.room.market_pos)


## REVIVE: cờ lõi `chet_o_phong = 1` (cùng `bat_tu`): đòn đầu tiên của quái phòng 1 hạ người chơi (trong bước mô phỏng thật) → Hồi sinh?.
func _canh_hoi_sinh(rc: RunController) -> bool:
	rc.start_new(_header(5, {"bat_tu": true, "chet_o_phong": 1}))
	return _run_until(rc, RunDecision.REVIVE, 3600)


## START_BONUS: hồ sơ có Hành Trang (Mặt Trống `mt_khoi_dau` cấp 1) → đầu lượt chờ chọn trước khi dựng phòng 1.
func _canh_hanh_trang(rc: RunController) -> bool:
	rc.start_new(_header(5, {"bat_tu": true}, {"mat_trong": {"mt_khoi_dau": 1}}))
	return _awaits(rc, RunDecision.START_BONUS)


# =====================================================================================================
# Chốt hệ thống
# =====================================================================================================

## Tên hằng loại quyết định (giá trị String) của run_decision.gd — đọc từ script, không danh sách tay.
static func decision_kinds() -> Dictionary:
	var out := {}
	var m: Dictionary = (load("res://src/core/run_decision.gd") as GDScript).get_script_constant_map()
	for k: String in m:
		if m[k] is String:
			out[k] = m[k]
	return out


## Tên hằng mà mã trong `src/` tự nêu ra bằng `_begin_decision(RunDecision.X` / `begin_decision_with(RunDecision.X`.
static func raised_kinds() -> PackedStringArray:
	var re := RegEx.create_from_string("(?:_begin_decision|begin_decision_with)\\(\\s*RunDecision\\.([A-Z_]+)")
	var out := PackedStringArray()
	for path in _gd_files(SCAN_DIR):
		for mt in re.search_all(FileAccess.get_file_as_string(path)):
			var name := mt.get_string(1)
			if not out.has(name):
				out.append(name)
	return out


static func _gd_files(dir_path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for sub in d.get_directories():
		out.append_array(_gd_files(dir_path.path_join(sub)))
	return out


func test_moi_quyet_dinh_lo_deu_co_giao_dien(t: Object) -> bool:
	var kinds := decision_kinds()
	t.check(kinds.size() >= 7, "đọc được các hằng loại quyết định (%d)" % kinds.size())
	var raised := raised_kinds()
	t.check(raised.has("CARD") and raised.has("MARKET"), "quét được chỗ lõi nêu quyết định (%s)" % ", ".join(raised))
	for name: String in raised:
		t.check(kinds.has(name), "lõi nêu RunDecision.%s — có trong run_decision.gd" % name)
	for name: String in kinds:
		var kind: String = kinds[name]
		if MIEN_TRU.has(name):
			t.check(not raised.has(name), "RunDecision.%s miễn trừ (%s) nhưng lõi lại nêu ra — cần cảnh + giao diện" % [name, MIEN_TRU[name]])
			continue
		t.check(CANH.has(name), "RunDecision.%s ('%s') không có cảnh kiểm giao diện — thêm vào CANH (hoặc MIEN_TRU kèm lý do)" % [name, kind])
		if not CANH.has(name):
			continue
		var rc := _make_run(t)
		if rc == null:
			t.check(false, "dựng được run.tscn")
			return true
		var reached: bool = call(str(CANH[name]), rc)
		t.check(reached, "%s: lõi tới chỗ chờ '%s' không cần nguồn quyết định nào" % [name, kind])
		if reached:
			t.check(rc.override_source == null, "%s: không bot / kịch bản" % name)
			var used := _press_visible_ui(rc)
			t.check(used != "", "%s: World chờ '%s' mà KHÔNG có giao diện nào hiện để người chơi trả lời (màn %s)" % [name, kind,
				(rc.get_node("Overlay") as RunOverlay).screen_name()])
			t.check(not _awaits(rc, kind), "%s: World nhận quyết định qua giao diện (%s)" % [name, used])
			var got := false
			for d: Variant in rc.recorder.decisions:
				got = got or (d is Array and str((d as Array)[1]) == kind)
			t.check(got, "%s: bản ghi có quyết định '%s' (đi qua RunController.submit_decision)" % [name, kind])
		_free_run(t, rc)
	return true


# =====================================================================================================
# Hành Trang (Mặt Trống `mt_khoi_dau`, 04 §3) — màn chọn đầu lượt
# =====================================================================================================

const HO_SO_HANH_TRANG := {"mat_trong": {"mt_khoi_dau": 1}}
const LUU_DIR := "user://test_hanh_trang/"


func _so_quai_song(w: World) -> int:
	var n := 0
	for e in w.enemies:
		if e.alive:
			n += 1
	return n


## Hồ sơ có `mt_khoi_dau: 1`, không nguồn quyết định nào: màn "hanh_trang" là CardPick đang hiện (3 thẻ bậc Thường, tiêu đề Hành Trang, không
## Đổi thẻ); World đứng yên chờ (phòng chưa dựng); chạm thẻ 1 qua màn → World nhận `start_bonus`, có kỹ năng, dựng phòng 1 có quái.
func test_hanh_trang_mo_man_chon_roi_dung_phong_1(t: Object) -> bool:
	var rc := _make_run(t)
	t.check(rc != null, "dựng được run.tscn")
	if rc == null:
		return true
	rc.start_new(_header(5, {"bat_tu": true}, HO_SO_HANH_TRANG))
	var ov := rc.get_node("Overlay") as RunOverlay
	var cp := ov.card_pick
	var w := rc.world
	t.check(_awaits(rc, RunDecision.START_BONUS), "đầu lượt chờ Hành Trang")
	t.eq(ov.screen_name(), "hanh_trang", "kiem man_hinh = hanh_trang")
	t.check(cp.visible, "màn chọn (CardPick) hiện")
	t.eq(cp.kind, RunDecision.START_BONUS, "CardPick hỏi start_bonus")
	var offer: PackedStringArray = w.awaiting_options
	t.eq(cp.card_ids(), offer, "thẻ trên màn = bộ thẻ lõi đưa ra")
	t.eq(offer.size(), 3, "3 thẻ")
	for id in offer:
		t.eq(Skills.tier_of(w.rules, id), Skills.THUONG, "Hành Trang cấp 1: bậc Thường (%s)" % id)
	t.eq(cp._title.text, TranslationServer.translate("ui.hanh_trang.tieu_de"), "tiêu đề Hành Trang")
	t.check(cp._title.text != "ui.hanh_trang.tieu_de" and cp._title.text.find("—") > 0, "chuỗi tiêu đề có trong chuoi.csv: '%s'" % cp._title.text)
	t.check(not cp._reroll.visible, "Hành Trang không có nút Đổi thẻ")
	t.check(CardPick.label_size(cp._title).x <= UiKit.view_size(cp).x - 8.0, "tiêu đề dài vừa bề ngang màn")
	t.check(not cp.choose(0), "chạm ngay lúc thẻ còn lật: bị bỏ (chống chạm nhầm)")
	var step0 := w.step_index
	for i in 120:
		_frame(rc)
	t.eq(w.step_index, step0, "World đứng yên trong lúc chọn (không bước)")
	t.check(w.is_room_pending() and w.enemies.is_empty(), "phòng 1 chưa dựng khi chưa chọn")
	t.check(cp.visible and _awaits(rc, RunDecision.START_BONUS), "màn vẫn mở, World vẫn chờ")
	t.check(cp.choose(0), "chạm thẻ 1 → World nhận start_bonus")
	t.check(not cp.visible, "màn đóng")
	t.check(not w.is_awaiting() and not w.is_room_pending(), "hết chờ, phòng đã dựng")
	t.eq(w.state.room_index, 1, "vào phòng 1")
	t.check(w.skills.has(offer[0]), "có kỹ năng Hành Trang %s" % offer[0])
	t.check(w.state.start_bonus_done, "đã chọn Hành Trang")
	t.eq(ov.screen_name(), "phong", "kiem man_hinh = phong")
	var spawned := _so_quai_song(w)
	for i in 240:
		if spawned > 0:
			break
		_frame(rc)
		spawned = _so_quai_song(w)
	t.check(spawned > 0, "phòng 1 có quái")
	for i in 30:
		_frame(rc)
	t.check(w.step_index > step0, "World chạy bước sau khi chọn")
	var d: Array = rc.recorder.decisions[0] if not rc.recorder.decisions.is_empty() else []
	t.eq(d, [step0, RunDecision.START_BONUS, 0], "bản ghi: [bước, start_bonus, 0]")
	_free_run(t, rc)
	return true


## Lưu lúc đang chọn Hành Trang: RunController tự lưu (như đầu phòng), "Lưu và về Làng" ghi được; `resume` hỏi lại ĐÚNG bộ thẻ đó (không rút
## lại), chọn xong trạng thái = lượt không bị ngắt; bản lưu phòng 1 không hỏi lại.
func test_hanh_trang_luu_luc_dang_chon_va_tiep_tuc(t: Object) -> bool:
	var old_base := SaveIO.base_dir
	SaveIO.base_dir = LUU_DIR
	Profile.reset()
	SaveIO.clear_run()
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		SaveIO.base_dir = old_base
		return true
	rc.save_enabled = true
	var h := _header(7, {"bat_tu": true}, HO_SO_HANH_TRANG)
	rc.start_new(h)
	var offer: PackedStringArray = rc.world.awaiting_options
	_frame(rc)
	t.check(SaveIO.has_run(), "đầu lượt chờ Hành Trang: đã tự lưu (tắt app lúc chọn không mất lượt)")
	# Tạm dừng › Lưu và về Làng
	var ov := rc.get_node("Overlay") as RunOverlay
	var went := [false]
	ov.village_requested.connect(func() -> void: went[0] = true)
	SaveIO.clear_run()
	ov.open_pause()
	var btn: Button = null
	for n in ov.find_children("*", "Button", true, false):
		var b := n as Button
		if b.visible and b.text == UiKit.tr_or("ui.tam_dung.ve_lang", "Lưu và về Làng"):
			btn = b
	t.check(btn != null, "Tạm dừng có 'Lưu và về Làng' lúc đang chọn Hành Trang")
	if btn != null:
		btn.pressed.emit()
	t.check(went[0], "về Làng")
	t.check(SaveIO.has_run(), "'Lưu và về Làng' ghi bản lưu")
	var snap := SaveIO.load_run()
	t.check(not bool(snap.get("hanh_trang_xong", true)), "bản lưu: chưa chọn Hành Trang")
	# Lượt gốc chạy tiếp (đối chứng): chọn thẻ 2.
	rc.set_paused(false)
	ov._close_panel()
	t.check(rc.submit_decision(RunDecision.START_BONUS, 1), "lượt gốc: chọn thẻ 2")
	var hash_goc := rc.world.state_hash()
	_free_run(t, rc)
	# Tiếp tục (Làng › Tiếp tục = RunController.resume(SaveIO.load_run())).
	var rc2 := _make_run(t)
	rc2.save_enabled = true
	rc2.resume(snap)
	var ov2 := rc2.get_node("Overlay") as RunOverlay
	t.check(_awaits(rc2, RunDecision.START_BONUS), "tiếp tục: vẫn chờ Hành Trang")
	t.eq(ov2.screen_name(), "hanh_trang", "tiếp tục: màn hanh_trang")
	t.eq(rc2.world.awaiting_options, offer, "tiếp tục: cùng bộ thẻ (không rút lại)")
	t.eq(ov2.card_pick.card_ids(), offer, "tiếp tục: màn hiện đúng bộ thẻ")
	t.check(rc2.world.is_room_pending(), "tiếp tục: phòng 1 chưa dựng")
	for i in 90:
		_frame(rc2)
	t.check(ov2.card_pick.choose(1), "tiếp tục: chạm thẻ 2 qua màn")
	t.eq(rc2.world.state.room_index, 1, "tiếp tục: vào phòng 1")
	t.eq(rc2.world.state_hash(), hash_goc, "tiếp tục rồi chọn = lượt không bị ngắt (cùng băm)")
	t.eq(rc2.world.room_serial, 1, "tiếp tục: room_serial như lượt mới")
	_frame(rc2)
	var snap1 := SaveIO.load_run()
	t.eq(int(snap1.get("phong", 0)), 1, "bản lưu đầu phòng 1")
	t.check(bool(snap1.get("hanh_trang_xong", false)), "bản lưu phòng 1: đã chọn Hành Trang")
	var w3 := World.new()
	w3.restore(snap1)
	t.check(not w3.is_awaiting() and not w3.is_room_pending(), "tải lại phòng 1: không hỏi Hành Trang lần nữa")
	_free_run(t, rc2)
	Profile.reset()
	SaveIO.clear_run()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LUU_DIR))
	SaveIO.base_dir = old_base
	return true
