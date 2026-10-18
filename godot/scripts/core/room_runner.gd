class_name RoomRunner
extends RefCounted
## Dựng và điều phối một phòng (docs/07 §6, docs/02 §1.2): chọn sơ đồ (luồng `map`), dựng Grid, đặt người chơi,
## hiện đợt 1 / đợt 2, phát hiện sạch phòng → mở cửa → mời chọn thẻ → chạm cửa là sang phòng.
## M0b: mọi loại phòng chạy như phòng chiến đấu (Miếu, Chợ, trùm phụ, trùm là việc M1–M2: thêm nhánh theo `room_type`).

const RECENT_LIMIT := 5

var room_type: String = "chien_dau"
var map_id: String = ""
var room_row: Dictionary = {}
var waves_total: int = 1
var wave_index: int = 0          # số đợt đã hiện
var wave_budgets: PackedInt32Array = PackedInt32Array()
var wave_steps: int = 0          # số bước kể từ đợt gần nhất
var cleared: bool = false
var card_delay_steps: int = -1   # đếm tới lúc mời chọn thẻ (-1 = không chờ)
var card_taken: bool = false
var placeholder: bool = false    # loại phòng chưa làm, đang chạy tạm như phòng chiến đấu


## Chọn sơ đồ cho phòng hiện tại của lượt.
static func pick_map(rules: RulesData, state: RunState, rng: RandomNumberGenerator) -> String:
	var ch := rules.chapter(state.chapter)
	if state.room_index == 1:
		return str(ch.get("so_do_phong_1", ""))
	var pool: Array = ch.get("so_do_chien_dau", [])
	var choices: Array = []
	for m: Variant in pool:
		if not state.recent_maps.has(m):
			choices.append(m)
	if choices.is_empty():
		choices = pool.duplicate()
	if choices.is_empty():
		return str(ch.get("so_do_phong_1", ""))
	return str(choices[rng.randi_range(0, choices.size() - 1)])


static func room_type_of(rules: RulesData, state: RunState) -> String:
	var order: Array = rules.chapter(state.chapter).get("thu_tu_phong", [])
	var i := state.room_index - 1
	if i >= 0 and i < order.size():
		return str(order[i])
	return "chien_dau"


## Dựng phòng vào World (gọi từ World._enter_room, sau khi đã chụp trạng thái đầu phòng).
func enter(world: World) -> void:
	var rules := world.rules
	var st := world.state
	room_type = room_type_of(rules, st)
	placeholder = not (room_type in ["chien_dau", "tinh_anh"])
	map_id = pick_map(rules, st, world.rng.map)
	st.recent_maps.append(map_id)
	while st.recent_maps.size() > RECENT_LIMIT:
		st.recent_maps.remove_at(0)
	room_row = rules.room(map_id)
	world.grid = Grid.from_rows(room_row.get("luoi", []))
	world.grid.door_open = false
	world.player.reset_for_room(Grid.cell_center(world.grid.player_start))
	var waves_cfg: Array = rules.chapter(st.chapter).get("so_dot", [])
	waves_total = 1
	if st.room_index - 1 < waves_cfg.size():
		waves_total = maxi(1, int(waves_cfg[st.room_index - 1]))
	wave_budgets = Spawner.wave_budgets(rules, st.room_index, room_type, waves_total)
	wave_index = 0
	wave_steps = 0
	cleared = false
	card_delay_steps = -1
	card_taken = false
	world.push_event(Events.ROOM_STARTED, {"room": st.room_index, "map_id": map_id, "room_type": room_type})
	_spawn_next_wave(world)


func _spawn_next_wave(world: World) -> void:
	if wave_index >= waves_total:
		return
	var rules := world.rules
	var kinds := Spawner.allowed_kinds(rules, rules.chapter(world.state.chapter), room_row)
	var units := Spawner.plan_wave(rules, kinds, room_row, wave_budgets[wave_index], world.rng.spawn)
	var n := Spawner.spawn_wave(world, units, room_row)
	wave_index += 1
	wave_steps = 0
	world.push_event(Events.WAVE_SPAWNED, {"wave": wave_index, "count": n})


## Mỗi bước (sau va chạm). Trả true nếu người chơi vừa đi vào cửa (World chuyển phòng).
func tick(world: World) -> bool:
	if not cleared:
		wave_steps += 1
		if wave_index < waves_total:
			var alive := world.alive_enemy_count(false)
			if alive <= int(world.rules.b("dot2_khi_con_toi_da", 2.0)) or wave_steps >= World.steps(world.rules.b("dot2_sau_giay", 10.0)):
				_spawn_next_wave(world)
		elif world.alive_enemy_count(true) == 0:
			_on_cleared(world)
		return false
	if card_delay_steps > 0:
		card_delay_steps -= 1
		if card_delay_steps == 0:
			card_delay_steps = -1
			world.offer_cards()
		return false
	if world.grid.door_open and not world.is_awaiting():
		var c := Grid.cell_of(world.player.pos)
		if world.grid.door_cells.has(c):
			return true
	return false


func _on_cleared(world: World) -> void:
	cleared = true
	world.clear_enemy_bullets()
	world.telegraphs.clear()
	world.grid.door_open = true
	world.push_event(Events.ROOM_CLEARED, {"room": world.state.room_index})
	world.push_event(Events.DOOR_OPENED, {"cells": world.grid.door_cells.duplicate()})
	if world.skill_effects != null and world.skill_effects.has_method("on_room_clear"):
		world.skill_effects.call("on_room_clear", world)
	card_delay_steps = maxi(1, World.steps(world.rules.b("the_sau_khi_sach", 1.0)))


func hash_parts() -> Array:
	return [room_type, map_id, waves_total, wave_index, wave_steps, cleared, card_delay_steps, card_taken]
