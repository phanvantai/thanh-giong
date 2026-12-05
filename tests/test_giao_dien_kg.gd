extends RefCounted
## Test giao diện / view lượt sửa M1 Khắc gỗ (luồng F, 19/10/2026 tối): đạn địch vẽ 1 : 1 theo tờ D lượt 2 + ô vừa khít, tờ 16 hướng
## đọc `cot`, rào chắn nền nướng lệch lưới, chấm vòng chạm rồng gom lô, giấy dùng texture nhiễu, Long Quân bị che có bản nhìn xuyên,
## bảng in (răng cưa / triện), Hồi sinh thiếu Ngọc nói lý do, Miếu máu đầy, mẹo Thuồng Luồng khớp phòng, Kết quả hết lát cắt chưa gặp trùm.
## Headless như test_giao_dien_m1.gd (gọi `_ready` / `_process` bằng tay).

const DT := 1.0 / 60.0


class StandStill:
	extends InputSource

	func next_frame(_world: World) -> InputFrame:
		return InputFrame.new(Vector2.ZERO)


func _make_run(t: Object) -> RunController:
	var tree := t as SceneTree
	var ps := load("res://scenes/run.tscn") as PackedScene
	if tree == null or ps == null:
		return null
	var rc := ps.instantiate() as RunController
	rc.save_enabled = false
	rc.record_to_disk = false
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


func _header(seed_value: int, dbg: Dictionary = {"bat_tu": true}) -> Dictionary:
	var st := RunState.new()
	st.seed_value = seed_value
	st.debug = dbg
	return st.to_header()


func _frame(rc: RunController, dt: float = DT) -> void:
	rc.advance(dt)
	(rc.get_node("WorldView") as WorldView)._process(dt)
	(rc.get_node("HUD") as Hud)._process(dt)
	var ov := rc.get_node("Overlay") as RunOverlay
	ov._process(dt)
	ov.card_pick._process(dt)
	ov.shrine_pick._process(dt)


func _labels(root: Node) -> String:
	var texts := PackedStringArray()
	for n in root.find_children("*", "Label", true, false):
		texts.append((n as Label).text)
	return " | ".join(texts)


## D lượt 2 mục F.1: tờ đạn địch vẽ đúng cỡ mockup → `ti_le_hien` 1 (không còn ×1,4); quad = ô vừa khít `khung_theo_hang` × ti_le.
func test_dan_dich_ve_1_1_o_vua_khit(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(3))
	var wv := rc.get_node("WorldView") as WorldView
	var bv := wv._bullets
	var info: Dictionary = wv.frames.get(BulletView.ENEMY_SHEETS[0], {})
	t.near(bv.enemy_vis_scale, float(info.get("ti_le_hien", 1.0)), 0.0001, "hệ số vẽ đĩa = ti_le_hien của tờ (%.2f)" % bv.enemy_vis_scale)
	var tight: Array = info.get("khung_theo_hang", [])
	var k := UiKit.ti_le(info)
	for row in mini(tight.size(), bv._enemy_sizes.size()):
		# story 007 vòng 2: một MultiMesh đĩa trên atlas — quad đơn vị × cỡ của hàng (`_disc_size`), khung = ô UV trong atlas
		var want := float(tight[row]) * k * bv.enemy_vis_scale
		var got: float = bv._disc_size[row].x
		t.near(got, want, 0.01, "hàng %d: quad %.1f px logic = ô vừa khít %d × %.2f" % [row, got, int(tight[row]), k])
		var o_khung: PackedVector4Array = (bv._disc_mm.material as ShaderMaterial).get_shader_parameter("o_khung")
		var r: Vector4 = o_khung[bv._disc_base[row]]
		t.eq(roundi(r.z * bv._disc_mm.texture.get_width()), int(tight[row]), "hàng %d: khung cắt giữa ô cỡ %d trong atlas" % [row, int(tight[row])])
	_free_run(t, rc)
	return true


## D lượt 2 mục F.2: tờ 16 hướng đọc `cot` — xếp 8 × 2 thì khung 9 ở hàng 2 cột 1 (không còn cắt `d × w` một hàng).
func test_to_16_huong_doc_cot(t: Object) -> bool:
	var cv := ChainView.new()
	var sh := {"tex": null, "k": 0.25, "manh": {"dot": {"x": 0, "y": 100, "khung": [32, 32], "so_khung": 16, "cot": 8, "hang": 2}}}
	cv._items.clear()
	# hướng khung 9 = 9 × 22,5° (theo chiều kim đồng hồ màn hình)
	cv._add_piece(sh, "dot", Vector2.ZERO, Vector2.RIGHT.rotated(9.0 * TAU / 16.0), false, 6.0, Color.WHITE)
	t.eq(cv._items.size(), 1, "gom một mảnh")
	if cv._items.size() == 1:
		var src: Rect2 = cv._items[0]["src"]
		t.eq(src.position, Vector2(32, 132), "khung 9 của tờ 8 × 2 ở (1 × 32, 100 + 1 × 32)")
	var sh1 := {"tex": null, "k": 0.25, "manh": {"dot": {"x": 0, "y": 0, "khung": [32, 32], "so_khung": 16}}}
	cv._items.clear()
	cv._add_piece(sh1, "dot", Vector2.ZERO, Vector2.RIGHT.rotated(9.0 * TAU / 16.0), false, 6.0, Color.WHITE)
	if cv._items.size() == 1:
		t.eq((cv._items[0]["src"] as Rect2).position, Vector2(9 * 32, 0), "thiếu `cot` = 16 × 1 như cũ")
	cv.free()
	return true


## D2 lượt 2 mục F.1: `phong.json › so_do.luoi` lệch lưới đang chơi → không dùng nền nướng (tile dự phòng), có ghi nhận.
func test_nen_nuong_lech_luoi_khong_dung(t: Object) -> bool:
	var rows := ["####", "#..#", "####"]
	t.check(WorldView.baked_matches_grid({"so_do": {"luoi": rows.duplicate()}}, rows), "khớp từng hàng → dùng")
	t.check(not WorldView.baked_matches_grid({"so_do": {"luoi": ["####", "#.~#", "####"]}}, rows), "lệch một ô → không dùng")
	t.check(not WorldView.baked_matches_grid({"so_do": {"luoi": ["####", "#..#"]}}, rows), "lệch số hàng → không dùng")
	t.check(WorldView.baked_matches_grid({}, rows), "bộ nướng cũ không ghi so_do → coi như khớp")
	t.check(WorldView.baked_matches_grid({"so_do": {"luoi": rows}}, []), "phòng dự phòng không lưới → khớp")
	# Mọi nền nướng hiện có khớp sơ đồ của nó (nếu đỏ: G đổi sơ đồ mà chưa chạy kgd_phong.py — D2 lượt 2 mục G).
	var rd := RulesData.get_default()
	for id: String in ["c1_01", "c1_02", "c1_03", "c1_04", "c1_05", "c1_06", "c1_07", "c1_08", "c1_09", "c1_phu", "chung_mieu"]:
		var path := WorldView.ROOM_ART % id + "phong.json"
		if not FileAccess.file_exists(path) or not rd.has_room(id):
			continue
		var pj: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		t.check(pj is Dictionary and WorldView.baked_matches_grid(pj, rd.room(id).get("luoi", [])), "nền %s khớp sơ đồ" % id)
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(3))
	var wv := rc.get_node("WorldView") as WorldView
	_frame(rc)
	t.check(wv.uses_baked_room() and not wv.stale_art_rooms.has(rc.world.room.map_id), "phòng đầu dùng nền nướng (%s)" % rc.world.room.map_id)
	_free_run(t, rc)
	return true


## Pixel 3 lượt 0 §4: Hóa Rồng đẩy draw call lên 139–160 — chấm vòng chạm là texture chung (gom một lô), không còn draw_circle.
func test_vong_cham_rong_mot_texture(t: Object) -> bool:
	var cv := ChainView.new()
	var a := cv.halo_dot_texture()
	t.check(a != null and a.get_width() == 16, "texture chấm 16 × 16")
	t.check(cv.halo_dot_texture() == a, "sinh một lần, dùng lại")
	if a != null:
		var img := a.get_image()
		var c := img.get_pixel(8, 8)
		var e := img.get_pixel(15, 8)
		t.check(c.a > 0.85 and c.b > c.r, "lõi chàm đặc (%s)" % c)
		t.check(e.a < 0.8 and e.a > 0.05, "vành điệp mờ ở mép (%s)" % e)
		t.check(img.get_pixel(0, 0).a == 0.0, "góc trong suốt")
	var src := FileAccess.get_file_as_string("res://src/view/chain_view.gd")
	var body := src.substr(src.find("func _draw_items"))
	t.check(body.find("halo_dot_texture()") >= 0 and body.substr(0, body.find("if it.has(\"circle\")")).find("draw_circle") < 0,
		"vòng chạm vẽ bằng texture, không draw_circle")
	cv.free()
	return true


## Pixel 3 lượt 0 §4: giấy toàn màn ≈ 12 ms vì ~29 sin() mỗi pixel → shader đọc texture nhiễu 64 × 64 (tất định), không còn sin().
func test_giay_doc_texture_nhieu(t: Object) -> bool:
	var a := PaperOverlay.noise_texture()
	var b := PaperOverlay.noise_texture()
	t.eq(a.get_width(), PaperOverlay.NOISE_SIZE, "cỡ texture nhiễu")
	t.check(a.get_image().get_data() == b.get_image().get_data(), "tất định theo NOISE_SEED")
	var code := PaperOverlay.SHADER_CODE
	var frag := code.substr(code.find("void fragment()"))
	t.check(frag.find("sin(") < 0, "fragment không gọi sin()")
	t.check(code.find("uniform sampler2D nhieu_tex") >= 0 and frag.find("texelFetch") >= 0, "đọc texture nhiễu + hạt theo px máy")
	var po := PaperOverlay.new()
	po._ready()
	var m := po.rect.material as ShaderMaterial
	t.check(m.get_shader_parameter("nhieu_tex") is Texture2D, "gán texture nhiễu vào vật liệu")
	po.free()
	return true


## GĐMT lượt 1 C3: quái đứng sát dưới chân (vẽ sau trong lớp xếp theo y) che Long Quân → bản nhìn xuyên của người chơi bật.
func test_nguoi_choi_bi_che_nhin_xuyen(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(3))
	rc.override_source = StandStill.new()
	var wv := rc.get_node("WorldView") as WorldView
	_frame(rc)
	var w := rc.world
	w.enemies.clear()
	w.room.cleared = true
	w.room.card_delay_steps = -1
	wv._update_player(w, 0.0)
	wv._update_enemies(w, 0.0)
	wv._update_see_through()
	t.check(not wv.player_ghost_visible(), "không quái nào che → tắt")
	# Ô P đầu phòng có thể nằm sát hàng đá đáy (y 409,5): quái +6 px sẽ bị kẹp lại trên người chơi → kéo người chơi lên trước.
	w.player.pos.y = minf(w.player.pos.y, 380.0)
	# Chân sprite người chơi thấp hơn tâm hitbox; Lốc Lửa (khung hiển thị 62×58 như Cua Đá cũ) đặt 12 px dưới để chân nó thấp hơn.
	var e := Spawner.make_enemy(w, "loc_lua", w.player.pos + Vector2(0, 12), false)
	e.spawn_steps = 0
	e.hp = 1.0e9
	e.hp_max = 1.0e9
	e.speed = 0.0
	w.add_enemy(e)
	wv._update_player(w, 0.0)
	wv._update_enemies(w, 0.0)
	wv._update_see_through()
	var cov := wv.player_cover()
	var es := wv._enemy_sprites[0]
	t.check(cov >= WorldView.XUYEN_RATIO, "Lốc Lửa sát dưới chân che ≥ 30%% (%.2f; người %s %s, quái %s %s hiện=%s)" % [cov,
		wv._player.position, WorldView._sprite_rect(wv._player), es.position, WorldView._sprite_rect(es), es.visible])
	t.check(wv.player_ghost_visible(), "bản nhìn xuyên người chơi bật")
	if wv.player_ghost_visible():
		t.check(wv._player_ghost.get_parent().get_index() > wv._entities.get_index(), "vẽ trên Entities")
		t.check(wv._player_ghost.texture == wv._player.texture and wv._player_ghost.frame == wv._player.frame, "chép đúng khung người chơi")
	e.pos = w.player.pos + Vector2(0, -70)
	wv._update_enemies(w, 0.0)
	wv._update_see_through()
	t.check(not wv.player_ghost_visible(), "quái ra xa → tắt")
	_free_run(t, rc)
	return true


## GĐMT lượt 1 T6 + nc2 §3.6: bảng Hồi sinh là tờ in (lớp răng cưa / nét đục / triện) và nói rõ vì sao nút "30 Ngọc" mờ.
func test_hoi_sinh_thieu_ngoc_va_to_in(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(8, {}))
	rc.override_source = StandStill.new()
	var ov := rc.get_node("Overlay") as RunOverlay
	var had := int(Profile.data().get("ngoc_trai", 0))
	Profile.data()["ngoc_trai"] = 0
	rc.world.player.hp = 1
	var opened := false
	for i in 3600:
		_frame(rc)
		if rc.world.is_awaiting() and rc.world.awaiting_kind == RunDecision.REVIVE:
			opened = true
			break
		if rc.world.is_over():
			break
	t.check(opened, "chết → World chờ Hồi sinh")
	if opened:
		ov._show_revive(rc.world.awaiting_options)
		var joined := _labels(ov)
		if "gem" in Array(rc.world.awaiting_options):
			t.check(ov.find_child("ThieuNgoc", true, false) != null, "có dòng thiếu Ngọc: %s" % joined)
			t.check(joined.find("0") >= 0 and joined.find(str(RunOverlay.REVIVE_GEMS)) >= 0, "ghi đang có 0, cần 30")
		var deco := ov.find_child("InTo", true, false) as Control
		t.check(deco != null, "bảng có lớp in đè (răng cưa, nét đục, triện)")
		t.eq(ov._panel_seal, 0, "Hồi sinh đóng triện vuông")
	Profile.data()["ngoc_trai"] = had
	_free_run(t, rc)
	return true


## nc1 N3: Miếu khi máu đầy — thẻ Hồi máu ghi "Máu đã đầy", in nhạt, vẫn chọn được (hết Thần khí thì là lựa chọn duy nhất).
func test_mieu_mau_day(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(4, {"bat_tu": true, "phong_dau": 5}))
	var ov := rc.get_node("Overlay") as RunOverlay
	var sp := ov.shrine_pick
	rc.world.player.hp = rc.world.player.hp_max
	sp.open(PackedStringArray(["heal"]))
	var joined := _labels(sp)
	t.check(joined.find(UiKit.tr_or("ui.mieu.mau_day", "Máu đã đầy — không hồi thêm.")) >= 0, "ghi máu đã đầy: %s" % joined)
	t.check(sp._cards.size() == 1 and bool(sp._cards[0].get_meta("mau_day", false)) and sp._cards[0].modulate.r < 1.0, "thẻ in nhạt")
	rc.world.player.hp = maxi(1, rc.world.player.hp_max / 2)
	sp.open(PackedStringArray(["heal"]))
	# (thẻ cũ chỉ queue_free — đọc nhãn của thẻ mới)
	t.check(sp._cards.size() == 1 and _labels(sp._cards[0]).find(UiKit.tr_or("ui.mieu.mau_day", "Máu đã đầy — không hồi thêm.")) < 0
		and not bool(sp._cards[0].get_meta("mau_day", false)), "máu chưa đầy → mô tả hồi máu thường")
	sp.close()
	_free_run(t, rc)
	return true


## nc1 N2 + nc2 §3.7: mẹo Thuồng Luồng khớp phòng c1_phu (không có "bốn tảng đá"; chạm thân trên bờ không nói "bóng đen dưới nước").
func test_meo_thuong_luong_khop_phong(t: Object) -> bool:
	for atk: String in ["boi_vong", "quay_duoi", "cham", "lan_troi", "phun_nuoc", ""]:
		for salt in 3:
			var tip := RunOverlay.tip_for({"source": "cham:thuong_luong", "owner_kind": "thuong_luong", "attack": atk}, salt)
			t.check(tip != "", "có mẹo (%s)" % atk)
			t.check(tip.find("bốn tảng") < 0 and tip.find("four rocks") < 0, "không nhắc bốn tảng đá (%s): %s" % [atk, tip])
	var touch := RunOverlay.tip_for({"source": "cham:thuong_luong", "owner_kind": "thuong_luong", "attack": "cham"}, 0)
	t.check(touch.find("Bóng đen dưới nước") < 0, "chạm thân: không nói bóng đen dưới nước: %s" % touch)
	return true


## GĐMT lượt 1 §5: hết lát cắt mà chưa hạ trùm (`--het-sau=9`) → không ghi "Thuồng Luồng đã bị trừ"; HUD "Phòng x/N" theo lát cắt.
func test_het_lat_cat_chua_gap_trum(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(6, {"bat_tu": true, "phong_dau": 2}))
	var ov := rc.get_node("Overlay") as RunOverlay
	var hud := rc.get_node("HUD") as Hud
	ov.slice_end_room = 2
	hud.room_total = 2
	rc.override_source = DemoPilot.new()
	_frame(rc)
	t.check(hud._room_label.text.find("2/2") >= 0, "HUD theo lát cắt: '%s'" % hud._room_label.text)
	for i in 60 * 200:
		_frame(rc)
		if rc.world.is_over() or ov.is_slice_done():
			break
	if not rc.world.is_over() and ov.is_slice_done():
		ov._end_slice()
		_frame(rc)
	t.check(ov.is_slice_done(), "đã qua phòng 2")
	var joined := _labels(ov)
	t.check(joined.find("Thuồng Luồng đã bị trừ") < 0 and joined.find("River Wyrm is slain") < 0, "không nói đã trừ trùm: %s" % joined)
	t.check(hud._room_label.text.find("3/") < 0, "HUD không nhảy quá lát cắt: '%s'" % hud._room_label.text)
	_free_run(t, rc)
	return true


## GĐMT lượt 1 C1: nhấp nháy bất tử không bao giờ ẩn Long Quân — mọi khung trong 0,6 s bất tử sprite còn vẽ, alpha ≥ BLINK_ALPHA,
## và có ít nhất một khung ở nhịp mờ (vẫn là nhấp nháy).
func test_bat_tu_khong_an_nguoi_choi(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(3))
	rc.override_source = StandStill.new()
	var wv := rc.get_node("WorldView") as WorldView
	_frame(rc)
	var w := rc.world
	var lowest := 1.0
	var hidden := 0
	for i in 36:
		w.player.invuln_steps = 36
		wv._t += 1.0 / 60.0
		wv._update_player(w, 0.0)
		var a := wv.player_sprite_alpha()
		if a <= 0.0:
			hidden += 1
		lowest = minf(lowest, a)
	t.eq(hidden, 0, "không khung nào ẩn sprite")
	t.check(lowest >= WorldView.BLINK_ALPHA - 0.001, "alpha thấp nhất %.2f ≥ %.2f" % [lowest, WorldView.BLINK_ALPHA])
	t.check(lowest < 0.99, "vẫn nhấp nháy (có nhịp mờ)")
	_free_run(t, rc)
	return true


## Người chơi 2 lượt 1 §3.6: hai đòn cùng quái, cùng kiểu trong 0,1 s gộp thành MỘT số (15 + 15 = 30), không "15" đè "15";
## quá 0,1 s hoặc quái khác thì số riêng.
func test_so_cung_quai_gop(t: Object) -> bool:
	var wv := WorldView.new()
	wv._ready()
	var a := wv.popup_damage(15, Vector2(100, 200), "thuong", 7)
	var b := wv.popup_damage(15, Vector2(100, 200), "thuong", 7)
	t.eq(b, a, "cùng ô số")
	t.eq(wv.popup_text(a), "30", "cộng dồn")
	t.eq(wv.popups_alive_for(7), 1, "một số sống cho quái 7")
	var c := wv.popup_damage(15, Vector2(100, 200), "thuong", 8)
	t.check(c != a and not wv.popup_rect(c).intersects(wv.popup_rect(a)), "quái khác: số riêng, không đè")
	wv._update_popups(WorldView.POPUP_MERGE_S + 0.01)
	var d := wv.popup_damage(15, Vector2(100, 200), "thuong", 7)
	t.check(d != a, "quá 0,1 s: số mới")
	t.check(not wv.popup_rect(d).intersects(wv.popup_rect(a)), "số mới không đè số cũ")
	wv.free()
	return true


## Người chơi 1 / 2 lượt 1 (T5): màn cao hơn 480 logic (Pixel 3: 270 × 540) — vùng dưới hàng đá đáy phủ vách mực tới mép màn;
## vách là lớp sau nền phòng + lớp trước, trước Overlay. Viền báo trước (TelegraphsTop) vẽ trên nổ nhũ.
func test_vach_muc_duoi_phong(t: Object) -> bool:
	var off := Vector2(7, 40)
	var r := WorldView.bottom_wall_rect(Vector2(270, 540), off)
	t.eq(r.position.y, float(WorldView.ROOM_H), "bắt đầu ở chân hàng đá đáy")
	t.check(r.end.y + off.y >= 540.0, "phủ tới mép dưới màn Pixel 3 (%.1f)" % (r.end.y + off.y))
	t.check(r.position.x + off.x <= 0.0 and r.end.x + off.x >= 270.0, "phủ hết bề ngang")
	var tall := WorldView.bottom_wall_rect(Vector2(270, 585), off)
	t.check(tall.end.y + off.y >= 585.0, "máy 19,5:9 cũng phủ")
	t.check(WorldView.bottom_wall_rect(Vector2(270, 440), off).size.y == 0.0, "màn không thừa → rỗng")
	var wv := WorldView.new()
	wv._ready()
	var wall := wv.get_node("VachDuoi")
	t.check(wall.get_index() > wv.get_node("Front").get_index() and wall.get_index() > wv.get_node("RoomArt").get_index(), "vẽ trên nền + lớp trước")
	t.check(wall.get_index() < wv.get_node("Overlay").get_index(), "dưới Overlay / hiệu ứng / số")
	t.check(wv.get_node("TelegraphsTop").get_index() > wv.get_node("FxOver").get_index(), "viền báo trước vẽ trên nổ nhũ (nc2 lượt 1)")
	wv.free()
	return true


## GĐMT lượt 1 C2 + nc2: kích hoạt Hóa Rồng có khoảnh khắc — chậm khung 0,15 s, tối 30% 0,1 s, băng "HÓA RỒNG" 0,6 s ở ĐÁY màn
## (trồi lên rồi tụt xuống); trúng đòn là vệt son góc, không còn viền gradient.
func test_hoa_rong_khoanh_khac(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(3))
	rc.override_source = StandStill.new()
	var wv := rc.get_node("WorldView") as WorldView
	_frame(rc)
	var ev: Array[Dictionary] = [{"type": Events.DRAGON_STARTED, "pos": rc.world.player.pos, "seconds": 3.0}]
	wv._on_events(ev)
	var j := wv.juice
	t.check(absf(j.dragon_band_left - Juice.DRAGON_BAND_S) < 0.001, "băng chữ đứng %.1f s" % Juice.DRAGON_BAND_S)
	t.check(Juice.DRAGON_BAND_S >= 0.8 and Juice.DRAGON_BAND_S <= 1.2, "băng chữ 0,8–1,2 s (GĐMT / Q lượt 2)")
	t.check(j.dark_left > 0.0, "tối màn")
	t.near(j.dark_alpha(), 1.0, 0.001, "màn tối đủ 30% lúc đầu")
	t.check(rc._slow_left > 0.0 and rc._slow_scale < 1.0, "chậm khung")
	var vp := Vector2(270, 540)
	t.eq(Hud.dragon_band_rect(vp, Juice.DRAGON_BAND_S).position.y, vp.y, "khung đầu: còn dưới mép màn")
	var mid := Hud.dragon_band_rect(vp, 0.3)
	t.eq(mid.position.y, vp.y - Hud.DRAGON_BAND_H, "giữa: trồi đủ")
	t.check(mid.end.y <= vp.y + 0.01, "nằm ở đáy màn")
	t.check(Hud.dragon_band_rect(vp, 0.0).size.y == 0.0, "hết giờ: tắt")
	# Pixel 3 (270 × 540, đáy phòng 456): băng neo mép trên vào đáy phòng, phủ hết chân tranh tới mép màn.
	var rb := 40.0 + float(WorldView.ROOM_H)
	var anchored := Hud.dragon_band_rect(vp, 0.5, rb)
	t.check(anchored.position.y <= rb and anchored.position.y >= rb - Hud.DRAGON_ROOM_OVERLAP - 0.01, "băng liền đáy phòng (y %.1f)" % anchored.position.y)
	t.check(anchored.end.y >= vp.y, "băng phủ tới mép màn")
	var short := Hud.dragon_band_rect(Vector2(270, 480), 0.5, rb)
	t.eq(short.size.y, Hud.DRAGON_BAND_H, "màn 16:9: cao tối thiểu như mockup")
	# Nhịp: giữ tối 0,1 s, CHƯA rung; rồi rung nhẹ.
	t.check(j.dragon_shake_in > 0.0, "rung chờ sau màn tối")
	j.update(Juice.DRAGON_DARK_HOLD * 0.5)
	t.near(j.dark_alpha(), 1.0, 0.001, "giữa lúc giữ: vẫn tối đủ")
	j.update(Juice.DRAGON_SHAKE_DELAY)
	t.eq(j.last_level, Juice.Level.VUA, "sau màn tối: rung nhẹ 2 px")
	t.check(j.dark_alpha() < 1.0, "màn tối đang nhạt")
	j.update(0.95)
	t.eq(j.dragon_band_left, 0.0, "đếm lùi về 0")
	var src := FileAccess.get_file_as_string("res://src/ui/hud.gd")
	var edge := src.substr(src.find("func _draw_edge"))
	t.check(edge.find("_vignette(") < 0 and edge.find("draw_ink_blot") >= 0, "trúng đòn: vệt son góc, không viền gradient")
	_free_run(t, rc)
	return true


## GĐMT lượt 2 (CHẶN) + nc2: Thuồng Luồng trồi sát bờ đè lên Long Quân → người chơi in lại ĐỦ MÀU + viền nghệ trên lớp trùm (z người
## chơi > quái / trùm); chỉ đạo cụ che thì bóng mực viền nghệ.
func test_nguoi_choi_tren_trum(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(5, {"bat_tu": true, "phong_dau": 10}))
	rc.override_source = StandStill.new()
	var wv := rc.get_node("WorldView") as WorldView
	_frame(rc)
	var w := rc.world
	var b := w.get_boss()
	t.check(b != null and b.chain != null, "phòng 10 có Thuồng Luồng chuỗi đốt")
	if b == null or b.chain == null:
		_free_run(t, rc)
		return true
	for e: Enemy in w.enemies.duplicate():
		if e != b:
			w.enemies.erase(e)
	var ch := b.chain
	for i in ch.size():
		ch.pos[i] = w.player.pos + Vector2(float(i) * 3.0, -6.0)
		ch.enabled[i] = 1
	b.spawn_steps = 0
	b.vel = Vector2.ZERO
	wv._update_player(w, 0.0)
	wv._update_enemies(w, 0.0)
	wv._chains.update_chains(w, 0.0, DT, {})
	wv._update_see_through()
	t.check(wv.enemy_cover() >= WorldView.PLAYER_TOP_RATIO, "đầu trùm che Long Quân (%.2f)" % wv.enemy_cover())
	t.eq(wv.player_ghost_mode(), "tren", "in lại Long Quân đủ màu trên trùm")
	var layer := wv._player_ghost.get_parent()
	for n: String in ["Entities", "Chains", "Guards", "Front", "XuyenDaoCu"]:
		t.check(layer.get_index() > wv.get_node(n).get_index(), "lớp Long Quân trên %s" % n)
	# nc1 lượt 3 T3: vò dầu đang cháy (nhỏ, sắp nổ) in TRÊN cả bản in lại Long Quân — đứng sát vò vẫn thấy vò + lửa
	t.check(wv.get_node("VoDauChay").get_index() > layer.get_index(), "VoDauChay trên lớp Long Quân in lại")
	t.check(layer.get_index() < wv.get_node("Overlay").get_index(), "dưới Overlay / số / hiệu ứng")
	t.check(wv._player_ghost.material == wv._player_top_mat, "vật liệu đủ màu + viền nghệ")
	t.near(float(wv._player_top_mat.get_shader_parameter("giu_mau")), 1.0, 0.001, "giữ màu hình")
	t.check((wv._player_top_mat.get_shader_parameter("vien_mau") as Color).is_equal_approx(UiKit.NGHE), "viền nghệ")
	for i in ch.size():
		ch.pos[i] = w.player.pos + Vector2(120.0, -200.0)
	wv._chains.update_chains(w, 0.0, DT, {})
	wv._update_see_through()
	t.eq(wv.player_ghost_mode(), "", "trùm ra xa → tắt")
	_free_run(t, rc)
	return true


## Bot lượt 2: đứng sát vò dầu đang cháy thì hình Long Quân che hết vò + lửa → vò đang cháy lên lớp trên nhân vật, nổ xong về sàn.
func test_vo_dau_chay_tren_nguoi_choi(t: Object) -> bool:
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(1, {"bat_tu": true, "phong_dau": 3}))
	rc.override_source = StandStill.new()
	var wv := rc.get_node("WorldView") as WorldView
	_frame(rc)
	var w := rc.world
	var jar := Vector2i(-1, -1)
	for y in Grid.H:
		for x in Grid.W:
			if w.grid.tile(Vector2i(x, y)) == Grid.OIL_JAR and wv._props.has(Vector2i(x, y)):
				jar = Vector2i(x, y)
	t.check(jar.x >= 0, "phòng 3 có vò dầu")
	if jar.x < 0:
		_free_run(t, rc)
		return true
	var i := jar.y * Grid.W + jar.x
	t.eq(wv.lit_jar_count(), 0, "chưa cháy: vò trong lớp xếp theo y")
	# Như Props: vò ăn đủ đòn → ô thành sàn (vỡ) + châm ngòi; nổ → ngòi 0.
	w.grid.set_tile(jar, Grid.FLOOR)
	w.props.fuse[i] = 20
	wv._update_props(w, DT)
	t.eq(wv.lit_jar_count(), 1, "vỡ + đang cháy: vò lên lớp VoDauChay (Pixel 3 lượt sửa 2: ô đã là sàn)")
	t.check(wv.get_node("VoDauChay").get_index() > wv._entities.get_index(), "VoDauChay trên Entities (Long Quân, quái)")
	var spr: Sprite2D = wv._props[jar]["spr"]
	w.props.fuse[i] = 0
	wv._update_props(w, DT)
	t.eq(wv.lit_jar_count(), 0, "nổ xong: rời lớp VoDauChay")
	t.check(spr.get_parent() == wv._floor, "mảnh vò / vết cháy về lớp sàn")
	_free_run(t, rc)
	return true


## Q / nc2 / GĐMT lượt 2: dải dưới phòng trên màn 18:9 là chân tranh (lề giấy + khung + băng hoa văn), màn 16:9 chỉ khung; vệt son góc
## dưới neo đáy phòng; "×2" không sát chữ vùng.
func test_chan_tranh_va_hud(t: Object) -> bool:
	var off := Vector2(7, 40)
	var r := WorldView.bottom_wall_rect(Vector2(270, 540), off)
	var g := WorldView.chan_tranh_geom(r, 540.0 - off.y)
	t.check(float(g["giay"]) > r.position.y and float(g["giay"]) < r.position.y + 8.0, "lề giấy ngay dưới mép mực răng đục")
	var fr: Rect2 = g["bang"]
	t.check(fr.size.y >= WorldView.CHAN_TRANH_MIN_FRIEZE, "Pixel 3: có băng hoa văn (%.1f px)" % fr.size.y)
	t.check(fr.end.y < 540.0 - off.y, "băng hoa văn trong màn")
	t.eq((g["nep_dam"] as Array).size(), 2, "khung trên + dưới")
	var r2 := WorldView.bottom_wall_rect(Vector2(270, 480), off)
	var g2 := WorldView.chan_tranh_geom(r2, 480.0 - off.y)
	t.check((g2["bang"] as Rect2).size.y < WorldView.CHAN_TRANH_MIN_FRIEZE, "16:9: không chèn hoa văn vào 24 px")
	var rc := _make_run(t)
	if rc == null:
		t.check(false, "dựng được run.tscn")
		return true
	rc.start_new(_header(5, {"bat_tu": true, "long_khi": 100}))
	rc.override_source = StandStill.new()
	_frame(rc)
	var hud := rc.get_node("HUD") as Hud
	var wv := rc.get_node("WorldView") as WorldView
	_frame(rc)
	t.check(hud._lk_hint.visible, "Long Khí đầy: hiện ×2")
	var hr := hud.lk_hint_rect()
	var cr := hud.chapter_label_rect()
	t.check(hr.end.x + 8.0 <= cr.position.x, "×2 cách chữ vùng ≥ 8 px (×2 tới %.1f, vùng từ %.1f)" % [hr.end.x, cr.position.x])
	t.check(hr.end.x <= Hud.LK_BAR.end.x, "×2 nằm trong thanh Long Khí")
	var vp := Vector2(270, 540)
	t.near(hud.fx_bottom(vp), wv.room_offset.y + float(WorldView.ROOM_H), 0.001, "vệt son góc dưới neo đáy phòng")
	t.check(hud.dragon_subtitle() != "", "băng HÓA RỒNG có dòng phụ son")
	_free_run(t, rc)
	return true
