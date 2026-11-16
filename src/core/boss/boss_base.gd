class_name BossBase
extends EnemyAI
## Nền AI trùm / trùm phụ (docs/07 §8 "BossBase"): hàng đợi đòn theo `chu_ky_pha`, nghỉ giữa các đòn, Ác Mộng (`ac_mong_them`),
## hàm tiện cho đòn (báo trước, sát thương vùng, đạn có chủ). Mỗi trùm `src/core/boss/<id>.gd` `extends BossBase` và ghi đè
## `_begin_attack / _tick_attack / _tick_rest` (+ tùy chọn `_begin_attached`, `_tick_passive`, `_abort_attack`).
##
## Dữ liệu (`params` = cả hàng `assets/data/trum/<id>.json`, 07 §5):
##   don {id: {bao_truoc, st, ...}} · chu_ky_pha [[id, ...] mỗi pha] · nghi_giua_don s (mặc định 1,0) · ac_mong_them (null | {chu_ky_pha,
##   don, gan_vao {id: {don_goc, pha [..]}}, bi_dong {id: {pha [..]}}}).
## Ác Mộng (`world.state.difficulty == "ac_mong"`): `ac_mong_them.don` ghép vào `don`; `ac_mong_them.chu_ky_pha[i]` (khác null) thay chu kỳ
## pha i+1; `gan_vao` = đòn chạy kèm khi đòn gốc bắt đầu (không chiếm chỗ trong chu kỳ); `bi_dong` = hiệu ứng bị động theo pha.
## (Máu ×1,6 và sát thương ×1,25 của Ác Mộng do lõi nhân — Spawner.make_boss / boss_damage_scale; tốc đạn qua enemy_bullet_speed.)
##
## Pha: **lõi** đổi pha theo `nguong_pha` (máu dừng ở ngưỡng, bất tử, xóa đạn + báo trước của trùm) rồi gọi `on_phase_changed` →
## BossBase hủy đòn đang dở (`_abort_attack`), chuyển sang chu kỳ pha mới từ đầu, nghỉ `nghi_giua_don`. BossBase **không** tự đếm ngưỡng.
##
## Luật đọc được 3 mức (02 §5.1, test `test_trum.gd` kiểm cả dữ liệu lẫn lúc chạy): đòn `st` > 15 báo ≥ 0,6 s (trùm chương) /
## ≥ 0,45 s (trùm phụ); đòn có báo trước thì ≥ 0,45 s; đòn ≤ 15 được không báo. Báo trước của trùm **không** soft.
## Chu kỳ mở đầu (`mo_dau.chu_ky` + `mo_dau.giay`, tùy chọn): `giay` giây đầu trận (bước thật từ bước AI đầu tiên, kể cả gầm mở đầu) chỉ
## ra đòn trong `mo_dau.chu_ky` (vd. Thuồng Luồng 20 s đầu chỉ đòn A — chơi thử M1 lượt 2: người mới học nhịp trước khi gặp đòn trồi).
## Hết giờ thì vào `chu_ky_pha`; nếu đòn đầu chu kỳ trùng đòn mở đầu cuối cùng thì bỏ qua nó (không lặp thêm một lượt A). Ác Mộng:
## `ac_mong_them.mo_dau` (dict) đè từng khóa (Thuồng Luồng: `chu_ky` rỗng = tắt). Lõi đổi pha không đặt lại đồng hồ mở đầu.
## Thời gian: đòn đang chạy đếm theo **bước thật** (`attack_steps`) để khớp Telegraph; nghỉ giữa đòn đếm theo `tempo_mult()` (Chậm ≤ 25%).
## Trạng thái riêng của trùm con đặt trong biến thành viên và trả thêm qua `_hash_extra()`.

var nightmare: bool = false
var attacks: Dictionary = {}          # id → dòng `don` (đã ghép Ác Mộng)
var cycles: Array = []                # chu kỳ từng pha (mảng id)
var attached: Dictionary = {}         # id đòn gốc → [id đòn gắn kèm] (pha lọc lúc chạy)
var passives: Dictionary = {}         # id bị động → [pha]
var rest_between: int = 60
var opening: Array = []               # chu kỳ mở đầu (mảng id; rỗng = không có)
var opening_steps: int = 0            # số bước đầu trận chỉ dùng `opening`

# Trạng thái (băm)
var cycle_phase: int = 1
var cycle_index: int = 0
var current: String = ""              # đòn đang chạy ("" = nghỉ)
var attack_steps: int = 0             # bước thật từ lúc bắt đầu đòn
var rest_steps: int = 0
var tempo_acc: float = 0.0
var attacks_done: int = 0
var fight_steps: int = 0              # bước thật từ bước AI đầu tiên (đồng hồ chu kỳ mở đầu)
var opening_index: int = 0
var opening_last: String = ""         # đòn mở đầu vừa ra gần nhất ("" = chưa ra / đã sang chu kỳ chính)


func setup(enemy: Enemy, world: World) -> void:
	nightmare = world.state.difficulty == "ac_mong"
	attacks = (params.get("don", {}) as Dictionary).duplicate(true) if params.get("don") is Dictionary else {}
	cycles = (params.get("chu_ky_pha", []) as Array).duplicate(true) if params.get("chu_ky_pha") is Array else []
	attached = {}
	passives = {}
	var extra: Variant = params.get("ac_mong_them")
	if nightmare and extra is Dictionary:
		var ex: Dictionary = extra
		if ex.get("don") is Dictionary:
			attacks.merge((ex["don"] as Dictionary).duplicate(true), true)
		if ex.get("chu_ky_pha") is Array:
			var over: Array = ex["chu_ky_pha"]
			for i in over.size():
				if over[i] is Array:
					while cycles.size() <= i:
						cycles.append([])
					cycles[i] = (over[i] as Array).duplicate()
		if ex.get("gan_vao") is Dictionary:
			for id: String in ex["gan_vao"]:
				var g: Dictionary = ex["gan_vao"][id]
				var base := str(g.get("don_goc", ""))
				if not attached.has(base):
					attached[base] = []
				(attached[base] as Array).append(id)
		if ex.get("bi_dong") is Dictionary:
			for id: String in ex["bi_dong"]:
				passives[id] = _int_list((ex["bi_dong"][id] as Dictionary).get("pha", []))
	rest_between = World.steps(float(params.get("nghi_giua_don", 1.0)))
	var md: Dictionary = (params.get("mo_dau") as Dictionary).duplicate() if params.get("mo_dau") is Dictionary else {}
	if nightmare and extra is Dictionary and (extra as Dictionary).get("mo_dau") is Dictionary:
		md.merge((extra as Dictionary)["mo_dau"], true)
	opening = (md.get("chu_ky", []) as Array).duplicate() if md.get("chu_ky") is Array else []
	opening_steps = World.steps(float(md.get("giay", 0.0))) if not opening.is_empty() else 0
	fight_steps = 0
	opening_index = 0
	opening_last = ""
	cycle_phase = enemy.phase
	cycle_index = 0
	current = ""
	attack_steps = 0
	rest_steps = 0
	_setup_boss(enemy, world)


func tick(enemy: Enemy, world: World) -> void:
	fight_steps += 1
	for id: String in passives:
		if (passives[id] as PackedInt32Array).has(enemy.phase):
			_tick_passive(enemy, world, id)
	if current == "":
		var tk0 := AIKit.tempo_n(enemy, tempo_acc)
		tempo_acc = AIKit.tempo_frac(enemy, tempo_acc)
		if rest_steps > 0:
			rest_steps -= tk0
		if rest_steps > 0 or not _ready_for_next(enemy, world):
			_tick_rest(enemy, world)
			return
		_start_next(enemy, world)
		return  # đòn bắt đầu ở bước này, đếm từ bước sau (báo trước tạo lúc bắt đầu sống đúng số bước của nó)
	attack_steps += 1
	if _tick_attack(enemy, world, current, attack_steps):
		_end_current(enemy, world)


func on_phase_changed(enemy: Enemy, world: World, phase: int) -> void:
	if current != "":
		_abort_attack(enemy, world, current)
	current = ""
	attack_steps = 0
	cycle_phase = phase
	cycle_index = 0
	rest_steps = rest_between
	_on_phase(enemy, world, phase)


## Chu kỳ đòn của pha hiện tại (pha vượt quá số chu kỳ → chu kỳ cuối).
func cycle_for(phase: int) -> Array:
	if cycles.is_empty():
		return []
	return cycles[clampi(phase - 1, 0, cycles.size() - 1)]


func _start_next(enemy: Enemy, world: World) -> void:
	if fight_steps <= opening_steps and not opening.is_empty():
		current = str(opening[opening_index % opening.size()])
		opening_index = (opening_index + 1) % opening.size()
		opening_last = current
	else:
		var cyc := cycle_for(cycle_phase)
		if cyc.is_empty():
			rest_steps = rest_between
			return
		if opening_last != "" and cyc.size() > 1 and str(cyc[cycle_index % cyc.size()]) == opening_last:
			cycle_index = (cycle_index + 1) % cyc.size()   # vừa hết chu kỳ mở đầu bằng đúng đòn này → sang đòn kế (vd. A → B)
		opening_last = ""
		current = str(cyc[cycle_index % cyc.size()])
		cycle_index = (cycle_index + 1) % cyc.size()
	attack_steps = 0
	_begin_attack(enemy, world, current)
	for g: String in attached.get(current, []):
		if _attached_active(g, enemy.phase):
			_begin_attached(enemy, world, g, current)


func _end_current(enemy: Enemy, world: World) -> void:
	_finish_attack(enemy, world, current)
	current = ""
	attack_steps = 0
	rest_steps = rest_between
	attacks_done += 1


func _attached_active(id: String, phase: int) -> bool:
	var extra: Variant = params.get("ac_mong_them")
	if not (extra is Dictionary) or not ((extra as Dictionary).get("gan_vao") is Dictionary):
		return false
	var g: Dictionary = (extra as Dictionary)["gan_vao"].get(id, {})
	var ph := _int_list(g.get("pha", []))
	return ph.is_empty() or ph.has(phase)


## Mảng số pha từ JSON (số đọc thành float) → PackedInt32Array.
static func _int_list(v: Variant) -> PackedInt32Array:
	var out := PackedInt32Array()
	if v is Array:
		for x: Variant in v:
			out.append(int(x))
	return out


# ---------------------------------------------------------------- móc cho trùm con

func _setup_boss(_enemy: Enemy, _world: World) -> void:
	pass


## Đã sẵn sàng ra đòn kế (sau khi hết nghỉ)? Trùm con trả false khi còn đang về vị trí.
func _ready_for_next(_enemy: Enemy, _world: World) -> bool:
	return true


func _begin_attack(_enemy: Enemy, _world: World, _id: String) -> void:
	pass


## Mỗi bước của đòn `id` (step = 1, 2, ...). Trả true khi đòn xong.
func _tick_attack(_enemy: Enemy, _world: World, _id: String, _step: int) -> bool:
	return true


func _finish_attack(_enemy: Enemy, _world: World, _id: String) -> void:
	pass


func _abort_attack(_enemy: Enemy, _world: World, _id: String) -> void:
	pass


func _tick_rest(_enemy: Enemy, _world: World) -> void:
	pass


func _begin_attached(_enemy: Enemy, _world: World, _id: String, _base: String) -> void:
	pass


func _tick_passive(_enemy: Enemy, _world: World, _id: String) -> void:
	pass


func _on_phase(_enemy: Enemy, _world: World, _phase: int) -> void:
	pass


func _hash_extra() -> Array:
	return []


# ---------------------------------------------------------------- tiện ích đòn

## Dòng dữ liệu của đòn (đã ghép Ác Mộng).
func don(id: String) -> Dictionary:
	var d: Variant = attacks.get(id)
	return d if d is Dictionary else {}


func num(id: String, key: String, fallback: float) -> float:
	var d := don(id)
	return float(d[key]) if d.has(key) and d[key] != null else fallback


## Số bước của khóa thời gian (giây) trong đòn.
func steps_of(id: String, key: String, fallback_s: float) -> int:
	return World.steps(num(id, key, fallback_s))


## Sát thương đòn đã nhân độ khó / lượt đầu (không nhân phòng — 03 §6).
func dmg(world: World, id: String, key: String = "st") -> float:
	return num(id, key, 0.0) * Spawner.boss_damage_scale(world)


## Đạn của trùm (tốc qua độ khó + trần trùm 140/160), có chủ + id đòn cho "Bị hạ bởi". Trần đạn: lõi cắt theo `chuong.tran_dan`
## (02 §5.4: 30 / 45 / 60); trùm có `dan_toi_da` (03 §6) thì cũng không bắn thêm khi đạn địch trên màn đã chạm số đó (viên bị bỏ → -1).
func shoot(enemy: Enemy, world: World, at: Vector2, dir: Vector2, base_speed: float, radius: float, damage: float, kind_id: int,
		attack_id: String) -> int:
	var cap := int(params.get("dan_toi_da", 0))
	if cap > 0 and world.enemy_bullets.count >= cap:
		return -1
	var spd := world.enemy_bullet_speed(base_speed, true)
	return world.spawn_enemy_bullet(at, dir.normalized() * spd, radius, damage, kind_id, 0, enemy.uid, attack_id)


## Báo trước sống đúng `steps` bước (thêm ½ bước như ShooterAI: World trừ DT ngay bước tạo, nên báo trước còn tới hết bước ngay
## trước đòn và mất đúng ở bước đòn đánh xuống).
static func tele_seconds(steps: int) -> float:
	return (float(steps) + 0.5) * World.DT


## Người chơi trong vòng (center, r) → nhận `damage` (id đòn = `attack_id`). Trả true nếu trúng.
func strike_ring(enemy: Enemy, world: World, center: Vector2, r: float, damage: float, attack_id: String) -> bool:
	var hb := float(world.player.stats.get("hb_bullet", 4.0))
	if AIKit.in_ring(world.player.pos, hb, center, r):
		return world.damage_player(damage, attack_id, center, enemy.uid, attack_id)
	return false


## Người chơi trong quạt → nhận `damage`.
func strike_fan(enemy: Enemy, world: World, apex: Vector2, dir: Vector2, half_angle: float, length: float, damage: float,
		attack_id: String) -> bool:
	var hb := float(world.player.stats.get("hb_bullet", 4.0))
	if AIKit.in_fan(world.player.pos, hb, apex, dir, half_angle, length):
		return world.damage_player(damage, attack_id, apex, enemy.uid, attack_id)
	return false


func action(enemy: Enemy, world: World, name: String) -> void:
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": name})


func hash_parts() -> Array:
	return [cycle_phase, cycle_index, current, attack_steps, rest_steps, tempo_acc, attacks_done, nightmare, fight_steps, opening_index,
		opening_last] + _hash_extra()
