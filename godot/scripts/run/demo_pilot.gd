class_name DemoPilot
extends InputSource
## "Người lái" tất định rất đơn giản (KHÔNG phải bot cân bằng — bot là `scripts/bot/`, luồng C): dùng để sinh bản ghi
## phát lại (`tools/phat_lai.gd --tao`), đo hiệu năng (`tools/do_hieu_nang.gd`) và test tất định.
## Đánh: chạy 0,5 s theo hướng xoay dần rồi đứng bắn 1,5 s; mục tiêu bị đá che thì đi theo BFS tới gần nó.
## Sạch phòng / Miếu: đi theo BFS tới `room.goal_point` (bàn thờ, cửa). Chọn thẻ: (bước mod số thẻ). Miếu: máu < 50% thì hồi, không
## thì Thần khí. Long Khí đầy và còn quái thì Hóa Rồng (để bản ghi phủ cả rồng).
## Đổi thẻ miễn phí một lần ở lần chọn thẻ đầu tiên (để bản ghi có quyết định `reroll`). Hồi sinh: `revive_choice` ("no" mặc định).
## M2: Chợ — mua món rẻ nhất mua được chưa mua (kỹ năng Quý thì chọn thẻ đầu), hết thì "leave"; Hành Trang: thẻ 0.

const CYCLE_STEPS := 120
const MOVE_STEPS := 30

var use_reroll: bool = true
var revive_choice: String = "no"   # "no" | "ad" | "gem" (bản ghi trọn chương có hồi sinh dùng "ad")
var _rerolled: bool = false


func next_frame(world: World) -> InputFrame:
	var p := world.player
	# Long Khí đầy và còn quái → Hóa Rồng (không lái: rồng tự lao về chỗ đông quái) — để bản ghi phủ cả Hóa Rồng.
	var ult := LongKhi.is_full(p) and world.select_target(p.pos) != null
	if p.state == Player.State.DRAGON:
		return InputFrame.new()
	var goal := world.room.goal_point(world)
	if goal.is_finite():
		return InputFrame.new(_path_dir(world, Grid.cell_of(goal)))
	var t := world.select_target(p.pos)
	if t != null and not world.grid.line_of_sight(p.pos, t.aim_point_from(world.grid, p.pos)):
		return InputFrame.new(_path_dir(world, Grid.cell_of(t.aim_point())), ult)
	var s := world.step_index
	var phase := s % CYCLE_STEPS
	if phase < MOVE_STEPS:
		var k := floori(float(s) / CYCLE_STEPS)
		var dir := Vector2.RIGHT.rotated(float(k) * 2.4)
		# Giữ trong nửa dưới phòng cho dễ thấy; quay đầu nếu sát tường.
		if world.grid.circle_blocked(p.pos + dir * 12.0, 5.0):
			dir = -dir
		return InputFrame.new(dir, ult)
	return InputFrame.new(Vector2.ZERO, ult)


func poll_decision(world: World) -> RunDecision:
	match world.awaiting_kind:
		RunDecision.CARD:
			if use_reroll and not _rerolled and world.state.rerolls_free > 0 and world.room.card_context != "co_dinh":
				_rerolled = true
				return RunDecision.new(world.step_index, RunDecision.REROLL, "free")
			var opts: PackedStringArray = world.awaiting_options
			return RunDecision.new(world.step_index, RunDecision.CARD, world.step_index % maxi(1, opts.size()))
		RunDecision.SHRINE:
			var sopts: PackedStringArray = world.awaiting_options
			var low := world.player.hp * 2 < world.player.hp_max
			return RunDecision.new(world.step_index, RunDecision.SHRINE, "heal" if low or sopts.size() < 2 else "relic")
		RunDecision.REVIVE:
			return RunDecision.new(world.step_index, RunDecision.REVIVE, revive_choice)
		RunDecision.START_BONUS:
			return RunDecision.new(world.step_index, RunDecision.START_BONUS, 0)
		RunDecision.MARKET:
			var best := Market.LEAVE
			var best_p := 1 << 30
			for it in Market.stall(world):
				if bool(it["can_buy"]) and int(it["price"]) < best_p:
					best_p = int(it["price"])
					best = str(it["id"])
			return RunDecision.new(world.step_index, RunDecision.MARKET, best)
	return null


func _door_dir(world: World) -> Vector2:
	var g := world.grid
	if g.door_cells.is_empty():
		return Vector2.ZERO
	return _path_dir(world, g.door_cells[int(g.door_cells.size() / 2.0)])


func _path_dir(world: World, goal_cell: Vector2i) -> Vector2:
	var g := world.grid
	var from := Grid.cell_of(world.player.pos)
	var goal := goal_cell
	if g.blocks_walk(goal):
		# Đích là vật thể (bàn thờ, thúng): đi tới ô kề đi được, ưu tiên phía dưới (người chơi vào từ mép dưới).
		for d: Vector2i in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
			if not g.blocks_walk(goal_cell + d):
				goal = goal_cell + d
				break
	var path := g.find_path(from, goal)
	var target := Grid.cell_center(goal)
	if path.size() >= 2:
		target = Grid.cell_center(path[1])
	var d := target - world.player.pos
	if d.length() < 0.5:
		return Vector2.UP
	return d.normalized()


## Chạy World tới khi hết lượt hoặc đủ `max_steps`, ghi vào recorder (nếu có). Trả số bước đã chạy.
static func drive(world: World, pilot: InputSource, max_steps: int, recorder: RunRecorder = null) -> int:
	var n := 0
	for _guard in max_steps * 4 + 1000:
		if world.is_over() or n >= max_steps:
			break
		if world.is_awaiting():
			var d := pilot.poll_decision(world)
			if d == null or not world.apply_decision(d):
				break
			if recorder != null:
				recorder.record_decision(d)
			continue
		var f := pilot.next_frame(world)
		if recorder != null:
			recorder.record_input(world.step_index, f)
		world.step(f)
		n += 1
	return n


## Sinh một bản ghi phát lại bằng người lái này dưới `rules` (null = data mặc định) — dùng cho `tools/phat_lai.gd --tao`
## và `--ghi-lai` (sinh lại sau khi đổi luật). Tham số sinh lưu ở khóa `tao_boi` của bản ghi (seed dạng chuỗi).
## `opts` (M2, lưu cả vào `tao_boi` để `--ghi-lai` sinh lại đúng): `ho_so` (Dictionary — hồ sơ của tiêu đề: mat_trong, vu_khi...),
## `vu_khi` (id vũ khí mang vào), `go_loi` (thêm vào go_loi, vd. {"chet_o_phong": 12}), `cai_dat_luat` (thêm), `hoi_sinh` ("no"|"ad"|"gem").
static func generate(seed_v: int, seconds: float, invulnerable: bool, rules: RulesData = null, opts: Dictionary = {}) -> Dictionary:
	var st := RunState.new()
	st.seed_value = seed_v
	if invulnerable:
		st.debug = {"bat_tu": true}
	if opts.get("go_loi") is Dictionary:
		st.debug.merge(opts["go_loi"] as Dictionary, true)
	if opts.get("ho_so") is Dictionary:
		st.profile.merge((opts["ho_so"] as Dictionary).duplicate(true), true)
	if opts.has("vu_khi"):
		st.weapon_id = str(opts["vu_khi"])
	if opts.get("cai_dat_luat") is Dictionary:
		st.rule_settings.merge(opts["cai_dat_luat"] as Dictionary, true)
	var h := st.to_header()
	var w := World.new()
	w.strict = true
	w.start(h, rules)
	var rec := RunRecorder.new()
	rec.begin(h)
	var pilot: DemoPilot = new()  # không viết DemoPilot.new() trong hàm tĩnh của chính lớp: Godot giữ tham chiếu vòng, rò lúc thoát
	pilot.revive_choice = str(opts.get("hoi_sinh", "no"))
	drive(w, pilot, World.steps(seconds), rec)
	var data := rec.finish(w)
	data["tao_boi"] = {"cong_cu": "DemoPilot", "seed": str(seed_v), "giay": seconds, "bat_tu": invulnerable}
	for k: String in ["ho_so", "vu_khi", "go_loi", "cai_dat_luat", "hoi_sinh"]:
		if opts.has(k):
			(data["tao_boi"] as Dictionary)[k] = opts[k]
	return data
