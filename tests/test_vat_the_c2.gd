extends RefCounted
## Test vật tương tác chương 2 (story 005; THIET_KE_MAN §4.1 lớp vỏ theo chương, §4.3 ba yếu tố chữ ký, §3.6 công bằng; luật đầu
## src/core/props.gd; số assets/data/vat_the.json `cong`, `bay_kep`, `lau_chay`, `theo_chuong.2`):
## cửa cống `=` → ruộng `t` ngập (quái cạn chậm 40%, người chơi +20% tốc đánh), tự ngắm bắn cống khi đứng sát, bẫy kẹp `k` (Trói người chơi /
## quái đi bộ, kẹp Cáo Lửa đang lao 1,5 s), đèn dầu đổ làm cỏ lau cháy lan (báo trước từng ô, tối đa 3 ô, cháy 3 s rồi thành sàn), lồng chim
## luôn mở, hệ số sát thương chương, băm chương 1 không đổi, sơ đồ c2_* dùng đủ cơ chế.

const VT := preload("res://tests/test_core_vat_the.gd")


## Sân thử chương 2: lưới `rows`, Props dựng theo chương 2 (theo_chuong.2) với hàng sơ đồ `room_row`.
static func sandbox_c2(rows: Array, room_row: Dictionary = {"san": "cat"}, chapter: int = 2) -> World:
	var w := VT.sandbox_rows(rows)
	w.state.chapter = chapter
	w.props = Props.new()
	w.props.setup(w, room_row)
	w.player.cooldown = 1.0e6   # không tự đánh (đo riêng vật)
	return w


## Lưới có ao trái (cột 1–2 hàng 9–11), cửa cống (3,11), ruộng `t` hàng 12–14 cột 1–6.
static func rows_cong() -> Array:
	return VT.rows_with({9: "#~~............#", 10: "#~~............#", 11: "#~~=...........#",
		12: "#tttttt........#", 13: "#tttttt........#", 14: "#tttttt........#"})


# ---------------------------------------------------------------- cống làng

func test_cong_chi_dan_nguoi_choi_ba_don_thi_ruong_ngap(t: Object) -> bool:
	var w := sandbox_c2(rows_cong())
	var gate := Vector2i(3, 11)
	t.check(w.props.ext_on, "phòng có cống → phần băm chương 2 bật")
	t.check(not w.props.tide_on, "chương 2: ô `t` không chạy nhịp triều")
	VT.run(w, 900)
	t.check(not w.grid.tide_wet, "15 s chưa bắn cống: ruộng vẫn khô (không theo nhịp 14 s)")
	VT.shoot_cell(w, gate, "enemy")
	t.eq(int(w.props.hp[gate.y * Grid.W + gate.x]), 3, "đạn địch chặn ở cống nhưng không tính đòn")
	VT.shoot_cell(w, gate, "player")
	VT.shoot_cell(w, gate, "player")
	t.eq(w.grid.tile(gate), Grid.SLUICE, "2 đòn: cống còn")
	var ev := VT.shoot_cell(w, gate, "player")
	t.eq(w.grid.tile(gate), Grid.SHALLOW, "3 đòn: cống vỡ, lòng cống thành nước nông")
	var tc := VT.first_of(ev, Events.TIDE_CHANGED)
	t.eq(str(tc.get("state", "")), "bao_truoc", "ruộng báo trước (bọt) trước khi ngập")
	t.check(bool(tc.get("cong", false)), "sự kiện ngập ghi cong = true")
	ev.append_array(VT.run(w, 31))
	t.check(w.grid.tide_wet, "≈ 0,5 s sau: ruộng `t` ngập")
	t.check(w.grid.is_shallow(Vector2i(2, 13)), "ô `t` thành nước nông")
	w.props.on_room_cleared(w)
	t.check(w.grid.tide_wet, "sạch phòng: ruộng vẫn ngập (nước cống không rút)")
	return true


func test_ruong_ngap_quai_cham_40_nguoi_choi_danh_nhanh_20(t: Object) -> bool:
	var w := sandbox_c2(rows_cong())
	var e := VT.dummy(w, Grid.cell_center(Vector2i(4, 13)), 5000.0)
	VT.run(w, 1)
	t.near(e.terrain_mult, 1.0, 0.001, "ruộng khô: quái không chậm")
	t.near(w.props.attack_speed_mult(w.grid, Grid.cell_center(Vector2i(4, 13))), 1.0, 0.001, "ruộng khô: tốc đánh thường")
	w.props.flood(w)
	VT.run(w, 31)
	t.near(e.terrain_mult, 0.6, 0.001, "ruộng ngập: quái cạn chậm 40% (§3.4 chương 2–3, theo_chuong.2.nuoc_nong.quai_cham)")
	t.near(w.props.attack_speed_mult(w.grid, Grid.cell_center(Vector2i(4, 13))), 1.2, 0.001, "ruộng ngập: người chơi +20% tốc đánh")
	t.near(w.props.player_speed_mult(w.grid, Grid.cell_center(Vector2i(4, 13))), 0.75, 0.001, "ruộng ngập: người chơi chạy 75%")
	# Chương 1 giữ luật cũ: quái biển không chậm trong nước nông.
	var w1 := sandbox_c2(VT.rows_with({13: "#,,,,,,,.......#"}), {}, 1)
	var e1 := VT.dummy(w1, Grid.cell_center(Vector2i(4, 13)), 5000.0)
	VT.run(w1, 1)
	t.near(e1.terrain_mult, 1.0, 0.001, "chương 1: quái không chậm trong nước nông")
	return true


func test_tu_ngam_ban_cong_khi_dung_sat_48px(t: Object) -> bool:
	var w := sandbox_c2(rows_cong())
	var e := VT.dummy(w, Grid.cell_center(Vector2i(8, 6)), 5000.0)
	var near_pos := Grid.cell_center(Vector2i(5, 12))      # cách tâm cống ≈ 36 px
	var aim := w.select_aim(near_pos)
	t.check(aim != null and aim.cell == Vector2i(3, 11), "đứng sát cống (≤ 48 px): tự ngắm chọn cống trước quái")
	var far_pos := Grid.cell_center(Vector2i(8, 13))       # cách cống ≈ 82 px
	aim = w.select_aim(far_pos)
	t.check(aim != null and aim.enemy == e, "xa cống: tự ngắm chọn quái như thường")
	w.grid.set_tile(Vector2i(3, 11), Grid.SHALLOW)
	aim = w.select_aim(near_pos)
	t.check(aim != null and aim.enemy == e, "cống đã vỡ: không còn là mục tiêu")
	return true


# ---------------------------------------------------------------- bẫy kẹp

func test_bay_kep_troi_nguoi_choi_06s_mat_8(t: Object) -> bool:
	var w := sandbox_c2(VT.rows_with({18: "#.......k......#"}))
	t.eq(w.grid.walk_cost(Vector2i(8, 18), false, 2, 6), 6, "trường dòng: bẫy kẹp chi phí như gai (quái đi bộ tránh)")
	t.check(w.grid.is_hazard(Vector2i(8, 18)), "bẫy là ô gây hại (AI, bot)")
	t.check(not w.grid.blocks_walk(Vector2i(8, 18)) and not w.grid.blocks_bullet(Vector2i(8, 18)), "bẫy đi được, không chặn đạn")
	var up := InputFrame.new()
	up.move = Vector2(0, -1)
	w.player.pos = Grid.cell_center(Vector2i(8, 20))
	var hp0 := w.player.hp
	var ev: Array[Dictionary] = []
	for i in 120:
		ev.append_array(w.step(up))
		if w.grid.tile(Vector2i(8, 18)) != Grid.TRAP:
			break
	t.eq(w.grid.tile(Vector2i(8, 18)), Grid.FLOOR, "người chơi dẫm vào: bẫy sập thành sàn")
	var br := VT.first_of(ev, Events.PROP_BROKEN)
	t.eq(str(br.get("kind", "")), "bay_kep", "sự kiện bẫy sập")
	t.eq(str(br.get("who", "")), "player", "ai dẫm: người chơi")
	t.eq(hp0 - w.player.hp, 8, "mất 6 × hệ số chương 2 1,25 = 7,5 → 8")
	var y0 := w.player.pos.y
	VT.run(w, 35, up)
	t.near(w.player.pos.y, y0, 0.01, "Trói 0,6 s: giữ cần cũng không đi")
	VT.run(w, 10, up)
	t.check(w.player.pos.y < y0 - 2.0, "hết Trói: đi tiếp")
	return true


func test_bay_kep_quai_di_bo_troi_06_cao_lua_dang_lao_kep_15(t: Object) -> bool:
	var w := sandbox_c2(VT.rows_with({10: "#...k.......k..#"}))
	w.player.pos = Grid.cell_center(Vector2i(8, 22))
	var walker := VT.dummy(w, Grid.cell_center(Vector2i(4, 10)), 500.0)
	VT.run(w, 1)
	t.eq(w.grid.tile(Vector2i(4, 10)), Grid.FLOOR, "quái đi bộ đứng lên bẫy: bẫy sập")
	t.check(walker.root_steps >= 34 and walker.root_steps <= 36, "quái đi bộ bị Trói 0,6 s (%d bước)" % walker.root_steps)
	t.near(walker.hp, 492.0, 0.001, "quái mất 8")
	# Cáo Lửa đang lao (RushAI DASH) từ ô (10,10) sang phải trúng bẫy (12,10).
	var fox := Spawner.make_enemy(w, "cao_lua", Grid.cell_center(Vector2i(10, 10)), false)
	fox.spawn_steps = 0
	fox.hp = 500.0
	fox.hp_max = 500.0
	w.add_enemy(fox)
	var rush: RushAI = null
	for a in fox.ai:
		if a is RushAI:
			rush = a
	t.check(rush != null, "Cáo Lửa dùng AI lao")
	if rush == null:
		return true
	rush.mode = RushAI.Mode.DASH
	rush.dash_dir = Vector2.RIGHT
	rush.timer = 120
	for i in 30:
		w.step(InputFrame.new())
		if w.grid.tile(Vector2i(12, 10)) != Grid.TRAP:
			break
	t.eq(w.grid.tile(Vector2i(12, 10)), Grid.FLOOR, "Cáo Lửa lao trúng bẫy: bẫy sập")
	t.check(fox.root_steps >= 85, "Cáo Lửa đang lao bị kẹp 1,5 s (%d bước)" % fox.root_steps)
	return true


# ---------------------------------------------------------------- đèn dầu đổ + cỏ lau cháy lan

## Hàng 8: đèn dầu (4,8), vệt lau (5..12, 8). Ô (5,8), (6,8) chạm vòng nổ 28 px (mép gần ô (6,8) cách tâm đèn 24 px); lan 1 ô / 0,5 s
## tới ô thứ 3 tính từ đó → (9,8); (10,8) không cháy.
func test_den_dau_lau_chay_lan_bao_truoc_toi_da_3_o(t: Object) -> bool:
	var w := sandbox_c2(VT.rows_with({8: "#...x^^^^^^^^..#"}))
	w.player.pos = Grid.cell_center(Vector2i(8, 20))
	VT.shoot_cell(w, Vector2i(4, 8), "player")
	VT.shoot_cell(w, Vector2i(4, 8), "player")
	t.eq(w.grid.tile(Vector2i(4, 8)), Grid.FLOOR, "đèn dầu vỡ, cháy âm ỉ")
	t.check(w.props.is_burn_warned(Vector2i(5, 8)), "ô lau chạm vòng nổ có vòng đỏ ngay từ lúc đèn cháy âm ỉ")
	t.check(w.props.is_burn_warned(Vector2i(6, 8)), "ô (6,8) chạm vòng nổ cũng báo")
	t.check(not w.props.is_burn_warned(Vector2i(7, 8)), "ô lau ngoài vòng nổ chưa báo")
	var warn: Telegraph = null
	for tg in w.telegraphs:
		if tg.kind == Telegraph.RING and tg.pos == Grid.cell_center(Vector2i(5, 8)):
			warn = tg
	t.check(warn != null and warn.time_total >= 0.45, "báo trước ô lau ≥ 0,45 s (02 §5)")
	var ev := VT.run(w, 40)
	t.check(VT.count_type(ev, Events.PROP_EXPLODED) >= 1, "đèn nổ")
	t.check(w.props.is_burning(Vector2i(5, 8)), "ô lau chạm vòng nổ cháy lúc nổ")
	t.check(w.props.is_burn_warned(Vector2i(7, 8)), "ô kề có vòng đỏ 0,5 s trước khi cháy")
	ev = VT.run(w, 31)
	t.check(w.props.is_burning(Vector2i(7, 8)), "0,5 s sau: lan sang ô kề")
	ev.append_array(VT.run(w, 62))
	t.check(w.props.is_burning(Vector2i(9, 8)), "ô thứ 3 cháy")
	ev.append_array(VT.run(w, 40))
	t.check(not w.props.is_burning(Vector2i(10, 8)) and not w.props.is_burn_warned(Vector2i(10, 8)), "tối đa 3 ô: ô thứ 4 không cháy")
	ev.append_array(VT.run(w, 200))
	t.eq(w.grid.tile(Vector2i(5, 8)), Grid.FLOOR, "cháy 3 s: lau cháy hết thành sàn")
	t.eq(w.grid.tile(Vector2i(10, 8)), Grid.SPIKE, "ô ngoài tầm lan còn lau")
	t.check(VT.count_type(ev, Events.REED_BURNT) >= 1, "sự kiện lau cháy hết")
	return true


func test_lau_chay_dot_nguoi_choi_10_quai_20_thay_gai(t: Object) -> bool:
	var w := sandbox_c2(VT.rows_with({8: "#...x^^^^^^^^..#"}))
	w.player.pos = Grid.cell_center(Vector2i(8, 20))
	VT.shoot_cell(w, Vector2i(4, 8), "player")
	VT.shoot_cell(w, Vector2i(4, 8), "player")
	VT.run(w, 40)
	t.check(w.props.is_burning(Vector2i(5, 8)), "ô (5,8) đang cháy")
	var e := VT.dummy(w, Grid.cell_center(Vector2i(6, 8)), 1000.0)   # ô cháy khác (không chạm thân người chơi)
	w.player.pos = Grid.cell_center(Vector2i(5, 8)) + Vector2(0, 4)
	w.player.invuln_steps = 0
	var hp0 := w.player.hp
	VT.run(w, 1)
	t.eq(hp0 - w.player.hp, 10, "người chơi trên ô cháy mất 8 × 1,25 = 10 (không cộng gai 8)")
	t.near(e.hp, 980.0, 0.001, "quái đi bộ trên ô cháy mất 16 × 1,25 = 20 (không cộng gai)")
	return true


func test_den_dau_phong_hang_mang_da_khong_chay(t: Object) -> bool:
	var w := sandbox_c2(VT.rows_with({8: "#...x^^^^^^^^..#"}), {"san": "hang"})
	w.player.pos = Grid.cell_center(Vector2i(8, 20))
	VT.shoot_cell(w, Vector2i(4, 8), "player")
	VT.shoot_cell(w, Vector2i(4, 8), "player")
	VT.run(w, 100)
	t.check(not w.props.is_burning(Vector2i(5, 8)) and w.grid.tile(Vector2i(5, 8)) == Grid.SPIKE, "sàn hang: `^` là măng đá, không cháy")
	var w1 := sandbox_c2(VT.rows_with({8: "#...x^^^^^^^^..#"}), {}, 1)
	w1.player.pos = Grid.cell_center(Vector2i(8, 20))
	VT.shoot_cell(w1, Vector2i(4, 8), "player")
	VT.shoot_cell(w1, Vector2i(4, 8), "player")
	VT.run(w1, 100)
	t.eq(w1.grid.tile(Vector2i(5, 8)), Grid.SPIKE, "chương 1: vò dầu không đốt gai")
	return true


func test_he_so_st_chuong_2_nhan_vo_dau(t: Object) -> bool:
	var w := sandbox_c2(VT.open_rows())
	t.near(w.props.dmg_coef, 1.25, 0.0001, "theo_chuong.2.he_so_st = 1,25")
	t.near(w.props.oil_dmg_player, 18.0, 0.001, "đèn dầu: người chơi 14 × 1,25 → 18 (vòng đỏ 0,6 s ≥ 0,45 s cho đòn > 15)")
	t.near(w.props.oil_dmg_enemy, 75.0, 0.001, "đèn dầu: quái 60 × 1,25 = 75")
	var w1 := sandbox_c2(VT.open_rows(), {}, 1)
	t.near(w1.props.oil_dmg_player, 14.0, 0.001, "chương 1 giữ 14")
	t.near(w1.props.oil_dmg_enemy, 60.0, 0.001, "chương 1 giữ 60")
	t.check(not w1.props.ext_on, "chương 1, không vật chương 2: không thêm phần băm")
	t.eq(w1.props.hash_parts().size(), 11, "băm Props chương 1 giữ 11 phần (bản ghi phát lại chương 1 vẫn khớp)")
	return true


# ---------------------------------------------------------------- lồng chim

func test_long_chim_luon_mo_mot_don_tha_chim_8_long_khi(t: Object) -> bool:
	var w := sandbox_c2(VT.rows_with({8: "#.......z......#"}))
	var c := Vector2i(8, 8)
	t.eq(w.props.clam_state, Props.Clam.OPEN, "lồng chim luôn mở")
	VT.run(w, 400)
	t.eq(w.props.clam_state, Props.Clam.OPEN, "không khép theo nhịp sò")
	t.check(w.props.is_aim_target(w.grid, c), "lồng là mục tiêu tự ngắm")
	VT.shoot_cell(w, c, "enemy")
	t.eq(int(w.props.clam_used[c.y * Grid.W + c.x]), 0, "đạn địch không thả chim")
	var lk0 := w.player.long_khi
	var ev := VT.shoot_cell(w, c, "player")
	var pe := VT.first_of(ev, Events.CLAM_PEARL)
	t.eq(str(pe.get("kind", "")), "long_chim", "sự kiện thả chim")
	t.check(w.player.long_khi > lk0, "+Long Khí")
	t.check(not w.props.is_aim_target(w.grid, c), "mỗi lồng một lần")
	t.eq(w.grid.tile(c), Grid.CLAM, "lồng vẫn đứng (che đạn)")
	return true


# ---------------------------------------------------------------- sơ đồ

func test_so_do_c2_dung_co_che_chuong_2(t: Object) -> bool:
	var T: GDScript = load("res://tests/test_core.gd")
	var w: World = T.call("sandbox", 1)
	var rules := w.rules
	var want := {"c2_03": ["=", "t"], "c2_11": ["=", "t"], "c2_06": ["k"], "c2_07": ["k"], "c2_04": ["z"], "c2_05": ["z"]}
	for id: String in want:
		var rows: Array = rules.room(id).get("luoi", [])
		var g := Grid.from_rows(rows)
		for ch: String in want[id]:
			var n := 0
			for r: Variant in rows:
				n += str(r).count(ch)
			t.check(n >= 1, "%s có `%s`" % [id, ch])
		if (want[id] as Array).has("="):
			# Cửa cống đứng được sát (≤ 48 px) từ một ô đi được có đường bắn.
			var gate := Vector2i(-1, -1)
			for c in g.prop_cells:
				if g.tile(c) == Grid.SLUICE:
					gate = c
			var ok := false
			for y in Grid.H:
				for x in Grid.W:
					var c := Vector2i(x, y)
					if not g.blocks_walk(c) and Grid.cell_center(c).distance_to(Grid.cell_center(gate)) <= 44.0 \
							and g.line_of_sight(Grid.cell_center(c), Grid.cell_center(gate), true):
						ok = true
			t.check(ok, "%s: đứng sát cống bắn được" % id)
	# c2_09 Bãi Lau: đèn dầu chạm vệt lau (lau cháy lan được).
	var r9: Array = rules.room("c2_09").get("luoi", [])
	var g9 := Grid.from_rows(r9)
	var touch := false
	for c in g9.prop_cells:
		if g9.tile(c) != Grid.OIL_JAR:
			continue
		for y in Grid.H:
			for x in Grid.W:
				if g9.tile(Vector2i(x, y)) == Grid.SPIKE and Props._cell_touches(Vector2i(x, y), Grid.cell_center(c), 28.0):
					touch = true
	t.check(touch, "c2_09: đèn dầu chạm vệt lau")
	var mo: Dictionary = rules.chapter(2).get("yeu_to_tu_phong", {})
	for ch: String in ["=", "t", "k", "z"]:
		t.check(mo.has(ch), "chương 2 yeu_to_tu_phong có mốc '%s'" % ch)
	return true


# ---------------------------------------------------------------- giấy toàn màn (bằng chứng kiem_doc_duoc --ho-tinh)

## Nền chương 2 đã nhân sẵn sắc giấy chàm (phong.json giay_da_nuong): lượt giấy toàn màn chỉ nhân sắc ngà nhạt — quái, trùm, lửa cáo Hồ Tinh
## giữ màu (06 §0.2 "ánh sáng chỉ nhân vào nền"; ảnh Pixel 3 28/10 trước khi sửa: lửa cáo #8A5341, 0 px gần #D8642E → --ho-tinh TRƯỢT).
func test_giay_chuong_2_khong_nhan_lai_len_trum(t: Object) -> bool:
	var po := PaperOverlay.new()
	po._ready()
	var m := po.rect.material as ShaderMaterial
	po.set_chapter(2, true)
	var c: Variant = m.get_shader_parameter("to_mau")
	t.check(c is Vector3 and (c as Vector3).is_equal_approx(Vector3(PaperOverlay.TINTS[1].r, PaperOverlay.TINTS[1].g, PaperOverlay.TINTS[1].b)),
		"nền đã nướng sắc chàm: giấy toàn màn dùng sắc ngà (%s)" % str(c))
	po.set_chapter(2, false)
	c = m.get_shader_parameter("to_mau")
	t.check(c is Vector3 and absf((c as Vector3).x - 0.62) < 0.001, "phòng chưa nướng sắc chương (Miếu, Chợ dùng chung): giấy vẫn nhuộm chàm")
	po.free()
	return true


## Ác Mộng nhuộm lớp Chains (trùm) nhưng không nhuộm lửa cáo sau lưng bản thật Hồ Tinh: ChainView vẽ nó ở lớp con riêng `LuaThat` (vẽ trước
## lớp Normal → nằm sau thân) và AcMong bỏ qua nhánh đó (ảnh Pixel 3 Ác Mộng 28/10 trước khi sửa: lửa nâu xám, --ho-tinh TRƯỢT).
func test_ac_mong_khong_nhuom_lua_cao_ban_that(t: Object) -> bool:
	t.check(AcMong.BO_QUA.has("Chains/LuaThat"), "AcMong bỏ qua Chains/LuaThat")
	var cv := ChainView.new()
	cv.setup({}, null)
	var lua := cv.get_node_or_null("LuaThat")
	t.check(lua != null, "ChainView có lớp LuaThat")
	if lua != null:
		t.check(lua.get_index() < cv.get_node("Normal").get_index(), "LuaThat vẽ trước Normal (lửa sau thân)")
	cv.free()
	return true
