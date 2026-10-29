extends RefCounted
## Test sửa sau chơi thử chương 2 trên Pixel 3 (29/10/2026, `bao-cao/2026-10-29-choi-thu-story005-a.md`, `-b.md`):
##   1. nước dâng pha 3 Hồ Tinh được vẽ (WorldView) + báo trước cột kế 0,5 s;
##   2. lửa cáo (đạn lái) vẽ như đạn địch: đĩa lõi hồng to một hàng + vầng lửa cáo + đuôi dài;
##   3. làn vồ của quái hiện tối thiểu 96 px (tới chỗ bị chặn);
##   6. Hồ Tinh / Cáo Ba Đuôi không đứng yên mãi lúc nghỉ (kẹt giữa cột, lùi vào tường, ngồi trong nước);
##   7. `--phong=N` chương 2: sơ đồ theo N (chương 1 không đổi);
##   8. sự kiện lõi mở trang Thư Tịch Hồ Ly / Yêu Binh / Hồ Tinh.

const TC := preload("res://tests/test_trum_c2.gd")
const KG := preload("res://tests/test_giao_dien_kg.gd")
const DT := 1.0 / 60.0


static func _map_at(chapter: int, seed_v: int, room: int) -> String:
	var st := RunState.new()
	st.seed_value = seed_v
	st.chapter = chapter
	st.debug = {"phong_dau": room}
	var w := World.new()
	w.start(st.to_header(), RulesData.get_default())
	return w.room.map_id if w.room != null else ""


# ---------------------------------------------------------------- 7

func test_phong_n_chuong_2_so_do_doi_theo_n(t: Object) -> bool:
	for sd: int in [3, 4]:
		var seen := {}
		for n: int in [3, 4, 6, 7, 8, 9]:
			seen[_map_at(2, sd, n)] = true
		t.check(seen.size() >= 4, "seed %d: phòng 3,4,6–9 chương 2 ra ≥ 4 sơ đồ khác nhau (%d: %s)" % [sd, seen.size(), seen.keys()])
	t.eq(_map_at(2, 10, 4), "c2_03", "kịch bản cong_lang: seed 10 phòng 4 = c2_03")
	# Chương 1 giữ nguyên (kịch bản / bản phát lại chương 1): số ghi 29/10 trước khi sửa.
	t.eq(_map_at(1, 3, 4), "c1_07", "chương 1 seed 3 phòng 4 không đổi")
	t.eq(_map_at(1, 4, 7), "c1_06", "chương 1 seed 4 phòng 7 không đổi")
	return true


# ---------------------------------------------------------------- 6

## Trùm đứng giữa hai cột (124,166) ở mép khoảng giữ với người chơi (56,300): trước khi sửa nhích 1 px qua lại suốt 40 s.
func test_ho_tinh_nghi_khong_ket_giua_cot(t: Object) -> bool:
	var w := TC.world_at(20, 1, false, true)
	TC.to_phase(w, 3)
	var b := w.get_boss()
	var lo := b.pos
	var hi := b.pos
	for i in World.steps(20.0):
		w.player.pos = Vector2(56, 300)
		w.step(InputFrame.new())
		lo = Vector2(minf(lo.x, b.pos.x), minf(lo.y, b.pos.y))
		hi = Vector2(maxf(hi.x, b.pos.x), maxf(hi.y, b.pos.y))
	t.check((hi - lo).length() > 48.0, "20 s: Hồ Tinh đi lại được (khung bao %s)" % [hi - lo])
	return true


## Người chơi đứng sát mép trái trong nước: lúc nghỉ trùm không ngồi lì trong nước (đếm bước nghỉ trong nước).
func test_ho_tinh_pha_3_nghi_roi_nuoc(t: Object) -> bool:
	var w := TC.world_at(20, 1, false, true)
	TC.to_phase(w, 3)
	var b := w.get_boss()
	var ai := TC.ho_ai(w)
	b.pos = Vector2(28, 324)
	BT_run_with_player(w, Vector2(40, 360), World.steps(14.0))   # cho nước lấn đủ 3 cột
	var rest := 0
	var wet := 0
	for i in World.steps(20.0):
		w.player.pos = Vector2(40, 360)
		w.step(InputFrame.new())
		if ai.current == "":
			rest += 1
			if w.grid.is_shallow(Grid.cell_of(b.pos)):
				wet += 1
	t.check(rest > 0, "có bước nghỉ")
	t.check(float(wet) <= 0.5 * float(rest), "lúc nghỉ trong nước ≤ 50%% (%d/%d)" % [wet, rest])
	return true


static func BT_run_with_player(w: World, p: Vector2, n: int) -> void:
	for i in n:
		w.player.pos = p
		w.step(InputFrame.new())


# ---------------------------------------------------------------- 8

func test_thu_tich_mo_trang_quai_trum_chuong_2(t: Object) -> bool:
	for k: String in ["ho_ly", "yeu_binh", "cao_lua", "ma_troi", "doi_dem"]:
		var ids := ThuTich.event_ids({"type": Events.ENEMY_SPAWN_STARTED, "kind": k})
		t.check(ids.has("quai_" + k), "gặp %s → trang quai_%s" % [k, k])
	var hb := ThuTich.event_ids({"type": Events.BOSS_DEFEATED, "kind": "ho_tinh", "sub_boss": false})
	t.check(hb.has("trum_ho_tinh"), "hạ Hồ Tinh → trang trum_ho_tinh")
	# Lõi phát ENEMY_SPAWN_STARTED cho Hồ Ly / Yêu Binh trong lượt chương 2 thật (phòng 12–19).
	var kinds := {}
	for room: int in [12, 13, 14, 16, 17, 18]:
		var st := RunState.new()
		st.seed_value = 5
		st.chapter = 2
		st.debug = {"phong_dau": room, "bat_tu": true}
		var w := World.new()
		w.start(st.to_header(), RulesData.get_default())
		for i in World.steps(12.0):
			for e in w.step(InputFrame.new()):
				if str(e["type"]) == Events.ENEMY_SPAWN_STARTED:
					kinds[str(e["kind"])] = true
	t.check(kinds.has("ho_ly") or kinds.has("yeu_binh"), "phòng 12–18 chương 2 có Hồ Ly / Yêu Binh hiện (%s)" % [kinds.keys()])
	return true


# ---------------------------------------------------------------- view: 1, 2, 3

func _run_c2(t: Object, room: int, seed_v: int) -> RunController:
	var kg: RefCounted = KG.new()
	var rc: RunController = kg.call("_make_run", t)
	if rc == null:
		return null
	var st := RunState.new()
	st.seed_value = seed_v
	st.chapter = 2
	st.debug = {"bat_tu": true, "phong_dau": room}
	rc.start_new(st.to_header())
	return rc


func _frame(rc: RunController) -> void:
	rc.advance(DT)
	(rc.get_node("WorldView") as WorldView)._process(DT)


func test_nuoc_dang_ho_tinh_duoc_ve_va_bao_truoc(t: Object) -> bool:
	var rc := _run_c2(t, 20, 5)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	var wv := rc.get_node("WorldView") as WorldView
	for i in 30:
		_frame(rc)
	var w := rc.world
	var b := w.get_boss()
	t.check(b != null and b.kind == "ho_tinh", "phòng 20 chương 2 là Hồ Tinh")
	wv.update_flood_state(w)
	t.eq(wv.risen_water_count(), 0, "pha 1: chưa có nước dâng")
	TC.to_phase(w, 3)
	_frame(rc)
	wv.update_flood_state(w)
	var ai := b.ai[0] as HoTinhAI
	t.check(ai.flood_on and ai.flood_cols == 1, "pha 3: cột 1 ngập")
	t.check(wv.risen_water_count() >= 10, "view vẽ ô nước dâng cột 1 hai bên (%d ô)" % wv.risen_water_count())
	var before := wv.risen_water_count()
	# Tới 0,5 s trước lần dâng kế: báo trước cột 2.
	var guard := 0
	while ai.flood_warn_col() < 0 and guard < 60 * 8:
		w.step(InputFrame.new())
		guard += 1
	wv.update_flood_state(w)
	t.eq(wv.flood_warn_drawn, 2, "báo trước cột 2")
	t.check(ai.flood_steps <= World.steps(0.5) and ai.flood_steps >= World.steps(0.5) - 1, "báo trước đúng 0,5 s (%d bước)" % ai.flood_steps)
	guard = 0
	while ai.flood_cols < 2 and guard < 60:
		w.step(InputFrame.new())
		guard += 1
	wv.update_flood_state(w)
	t.check(wv.risen_water_count() > before, "cột 2 ngập → view vẽ thêm (%d > %d)" % [wv.risen_water_count(), before])
	KG.new().call("_free_run", t, rc)
	return true


func test_lua_cao_ve_nhu_dan_dich(t: Object) -> bool:
	# Vầng lửa cáo: có màu lửa cáo ở vành, KHÔNG có màu lõi đạn (lõi là đĩa hồng vẽ đè), không màu nghệ của vũ khí người chơi.
	var img := BulletView.fox_corona_image(0)
	var fire := 0
	var bad := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			if absf(c.r - BulletView.FOX_FIRE.r) + absf(c.g - BulletView.FOX_FIRE.g) + absf(c.b - BulletView.FOX_FIRE.b) < 0.05:
				fire += 1
			for core: Color in [Color("#FF3C8E"), Color("#B8FF2E"), Color("#E7A321")]:
				if absf(c.r - core.r) + absf(c.g - core.g) + absf(c.b - core.b) < 0.15:
					bad += 1
	t.check(fire > 200, "vầng có màu lửa cáo (%d px)" % fire)
	t.eq(bad, 0, "vầng không có màu lõi đạn / nghệ")
	var rc := _run_c2(t, 10, 8)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	var wv := rc.get_node("WorldView") as WorldView
	_frame(rc)
	var w := rc.world
	w.enemy_bullets.clear()
	var bi := w.spawn_enemy_bullet(Vector2(128, 200), Vector2(60, 0), 4.0, 14.0, 0, BulletManager.F_HOMING, 0, "lua_cao")
	w.spawn_enemy_bullet(Vector2(128, 260), Vector2(60, 0), 4.0, 14.0, 0, 0, 0, "x")
	t.check(bi >= 0, "sinh được viên lửa cáo")
	wv._bullets.update_bullets(w, 0.0, DT)
	t.eq(wv._bullets.fox_count(), 1, "chỉ viên lái có vầng lửa cáo")
	var bv := wv._bullets
	var rows := bv._enemy_sizes.size()
	# story 007 vòng 2: một MultiMesh đĩa trên atlas (khung theo INSTANCE_CUSTOM — renderer headless không giữ dữ liệu instance) → kiểm nhóm đĩa
	t.eq(bv._disc_mm.multimesh.visible_instance_count, 2, "2 đĩa đạn địch")
	t.eq(bv.disc_group(4.0, 0, true), 2, "lửa cáo r 4 vẽ hàng cỡ 10 px (lõi hồng to hơn)")
	t.eq(bv.disc_group(4.0, 0, false), 1, "đạn thường r 4 vẫn hàng 8 px")
	t.check(rows == 3, "3 hàng cỡ")
	KG.new().call("_free_run", t, rc)
	return true


func test_lan_vo_toi_thieu_96_px(t: Object) -> bool:
	var w := TC.world_at(20, 1, false, true)
	var tv := TelegraphView.new()
	tv.world = w
	var b := w.get_boss()
	var open := Vector2(128, 200)
	var tl := Telegraph.line(open, Vector2.DOWN, 20.0, 26.0, 0.6, b.uid, 24.0)
	t.near(tv.line_length(tl), 96.0, 0.01, "làn vồ 20 px ở chỗ trống → vẽ 96 px")
	var wall := Telegraph.line(Vector2(24, 200), Vector2.LEFT, 4.0, 26.0, 0.6, b.uid, 24.0)
	t.check(tv.line_length(wall) < 20.0, "sát tường trái: không vẽ xuyên vách (%.1f)" % tv.line_length(wall))
	var noowner := Telegraph.line(open, Vector2.DOWN, 20.0, 26.0, 0.6, 0, 24.0)
	t.near(tv.line_length(noowner), 20.0, 0.01, "làn không chủ giữ nguyên")
	tv.free()
	return true
