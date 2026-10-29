class_name MocTinhAI
extends BossBase
## Trùm chương 3 — Mộc Tinh (docs/03 §5.3, §6; dữ liệu `assets/data/trum/moc_tinh.json`). *Tương truyền* (⚠ đối chiếu 03 §1.3): cây
## cổ thụ nghìn năm thành tinh, bị tiếng chiêng trống đuổi chạy về tây nam.
## Sơ đồ `c3_tru` (Gốc Cây Quỷ): gốc ở giữa nửa trên (điểm `B`), **4 trống đồng trên giá** `T` (`grid.drum_cells`: ô chặn đi, không chặn
## đạn) thành hình vuông cạnh 144 px ở nửa dưới. Ghép mảnh (Chain.from_parts `manh`): thân 96 × 96 (chính, hb 34, chạm 12) + 2 cành tay
## × 4 đốt 16 × 16 (chạm 0; `chain.auto_follow = false`, AI xếp mỗi bước: buông hai bên thân, lắc nhẹ; đòn D vươn về phía dải quét).
## Rễ 16 × 16 lặp chỉ là hình (view), không có mảnh.
##
## **Giáp vỏ cây** (`damage_factor`): mọi mảnh nhận ×`giap.he_so` (0,5) trừ khi đang phá giáp (×`giap.pha_giap` 1,5).
## **4 trống đồng** (mọi pha; `_tick_drums` mỗi bước AI): người chơi (tâm) cách tâm ô `T` ≤ `trong.ban_kinh_danh` (18 px) — đang Hóa
## Rồng: đầu rồng (= `player.pos`) ≤ `ban_kinh_rong` (26) — và trống chưa sáng, không trong lúc nghỉ / phá giáp → **đánh trống**:
## `swing_steps` (`trong.danh` 0,15 s, view vẽ Long Quân vung dùi; không chặn đi, không hủy hồi đòn), trống sáng `trong.sang` (18 s;
## `drum_until[i]` = bước World hết sáng), `enemy_action "danh_trong"` {trong, pos, sang}. Trống đang sáng chạm lại → làm mới 18 s
## (không phát lại tiếng). **Đủ 4 trống sáng cùng lúc** → **phá giáp** `trong.pha_giap` (6 s; `break_until`), Choáng `trong.choang`
## (2 s; pha 3: `choang_pha_3` 3 s) — hủy đòn đang dở, gỡ báo trước của trùm; 4 trống tắt; `trong.nghi` (10 s, tính từ lúc phá giáp;
## `drum_cd_until`) không đánh được. `enemy_action "pha_giap"` {choang}; hết giờ `enemy_action "giap_lai"`. Lõi bỏ `ai.tick` lúc Choáng
## nhưng mọi mốc giờ trống / giáp tính theo `world.step_index` nên không lệch. Trống tắt vì hết 18 s → `enemy_action "trong_tat"` {trong}.
##
## Pha 1 (100–66%) A → B → C · pha 2 (66–33%) A → D → B2 → C → D · pha 3 (< 33%) A3 → B · Ác Mộng pha 3 A3 → B → E.
##   A "re_troi" — 3 vạch nứt `rong` 12 px cùng hướng (ngang hoặc dọc theo seed), ngang hết phòng: một vạch qua người chơi, hai vạch
##     kia cách `cach` (48 px) hai bên (sát tường thì cả hai về phía trong: +48, +96) → `bao_truoc` 0,8 s → rễ trồi: người chơi trong vạch nào nhận `st` 24 (một lần).
##   A3 (pha 3, "theo vết chân", cùng `ten` re_troi) — 3 vạch `dai` 48 px dọc hướng người chơi đi, tâm ở chỗ người chơi bây giờ và
##     `cach_chan` (0,35 s), 2 × 0,35 s trước (`foot`); người chơi đứng yên thì cả 3 cùng chỗ (hướng theo seed).
##   B "mua_la" — tán lá rung `bao_truoc` 0,6 s (`canopy_shake`, view; đòn 14 ≤ 15 — không vạch) → `so_nhanh` (2) nhánh xoắn từ tâm thân,
##     mỗi `nhip` (0,2 s) một viên mỗi nhánh, quay `quay` (60 °/s), `thoi_gian` 4 s, 80 px/s, 14. Trần đạn `dan_toi_da` 60. B2 (pha 2):
##     3 nhánh, nhịp 0,25 s.
##   C "moc_cay" — `so_con` (2) Mầm Gỗ (quái phụ `quai` = `mam_go`, không vỏ sò; chưa có trong quai.json thì không mọc) quanh gốc, cách
##     người chơi ≥ `cach_nguoi_choi`; vòng hiện 0,6 s của lõi = mầm nhú (= `bao_truoc`); tối đa `toi_da_song` (4) sống.
##   D "canh_quet" — dải đỏ (`Telegraph.band`) cao `cao` 24 px ngang nửa phòng phía người chơi (lấn qua giữa `lan_giua` 8 px), tâm ở hàng
##     người chơi, `bao_truoc` 0,7 s → cành quét: người chơi trong dải nhận `st` 28. `sweep_side` (−1 trái / 1 phải / 0 không) +
##     `sweep_y` cho view (cành vươn).
##   Pha 3 "Mộc Tinh bỏ chạy" — vào pha: nhổ gốc `nho_goc` (1,5 s; lõi bất tử chuyển pha `bat_tu_chuyen_pha` 1,5 s; `enemy_action
##     "nho_goc"`; `uprooting`) không ra đòn; rồi **đuổi người chơi** `duoi.toc` 28 px/s (trường dòng, bán kính `duoi.hb_di`; đứng không
##     đi được `duoi.ket` 0,6 s thì đi ngang `duoi.ne` 0,5 s), chạm thân `duoi.cham` 30 (≤ 40 px/s, 02 §5.1). Ô sàn tâm thân vừa rời →
##     gai `^` tạm `ve_re.song` (4 s; `root_cells` + `root_until`) — không bao giờ phủ ô trống `T`, 8 ô kề trống, ô người chơi đang đứng.
##   E "re_troi_chan" (Ác Mộng, pha 3) — vòng xanh lá `ban_kinh` 12 dưới chân người chơi `bao_truoc` 0,6 s → còn trong vòng: **Trói**
##     `troi` 0,6 s (`world.props.player_root`, không mất máu; `enemy_action "troi_chan"`).
## Không ra đòn mới khi người chơi đang là rồng / vừa đáp chưa đủ `cho_sau_rong` (1,2 s).
## Thua (máu 0): Mộc Tinh khiếp tiếng trống bỏ chạy về góc dưới trái — `enemy_action "bo_chay"` {tu, toi} (view: chạy, lá rụng theo vệt;
## 03 §1.3: bị đuổi đi, không chết); gai tạm trả về sàn.
## Đọc cho view / HUD / bot: `drum_cells`, `drum_until`, `drum_lit(i, world)`, `drums_lit_count(world)`, `drums_ready(world)`,
## `drum_cd_left(world)` (giây), `armour_broken(world)`, `break_left(world)`, `swing_steps` + `swing_drum`, `canopy_shake`, `uprooting`,
## `chasing`, `sweep_side` / `sweep_y`, `root_cells` + `root_until` (vệt rễ gai), `burst_lines` + `burst_step` (rễ vừa trồi của A, `BURST_S`), `hinh` (dung | rung_tan | quet | nho_goc | chay | choang), `bot_goal`, `forecast`.
## id đòn trong `player_hit.attack` / đạn: `ten` của đòn (re_troi, mua_la, canh_quet); chạm thân: "cham".

enum Stage { NONE, VACH, RUNG, MUA, MAM, DAI, VONG }

const ROOM_LO := Vector2(16.0, 16.0)
const ROOM_HI := Vector2(240.0, 400.0)
const FLEE_TO := Vector2(24.0, 392.0)
const BURST_S := 0.6                   # giây rễ trồi còn hiện sau đòn A (chỉ hình)

# ---------------------------------------------------------------- tham số
var calm_need: int = 72
var armour_mult: float = 0.5
var broken_mult: float = 1.5
var hit_r: float = 18.0
var dragon_r: float = 26.0
var body_r: float = 34.0
var home: Vector2 = Vector2.ZERO
var drum_cells: Array[Vector2i] = []
var drum_ban: Dictionary = {}          # ô trống + 8 ô kề → true (vệt rễ không phủ)

# ---------------------------------------------------------------- trạng thái (băm)
var stage: int = Stage.NONE
var stage_steps: int = 0
var stage_len: int = 0
var intro_steps: int = 0
var calm_steps: int = 1 << 20
# trống
var drum_until: PackedInt32Array = PackedInt32Array()   # bước World hết sáng (0 = tắt)
var break_until: int = 0
var drum_cd_until: int = 0
var breaks: int = 0
var swing_steps: int = 0
var swing_drum: int = -1
var broken_flag: bool = false
# đòn
var lines: Array[Telegraph] = []       # vạch / dải / vòng chờ đánh xuống (giữ hình học sau khi World gỡ báo trước)
var canopy_shake: bool = false
var spiral_a0: float = 0.0
var spiral_shots: int = 0
var sweep_side: int = 0
var sweep_y: float = 0.0
var foot: PackedVector2Array = PackedVector2Array()
var foot_steps: int = 0
var root_left: int = 0                 # bước Trói còn lại do E (khi Props không tự đếm)
# pha 3
var uprooting: int = 0
var chasing: bool = false
var stuck_steps: int = 0
var stuck_at: Vector2 = Vector2.INF
var dodge_steps: int = 0
var dodge_dir: Vector2 = Vector2.ZERO
var pause_steps: int = 0               # pha 3: đứng lại sau khi chạm thân trúng người chơi
var last_cell: Vector2i = Vector2i(-1, -1)
var root_cells: Array[Vector2i] = []
var root_until: PackedInt32Array = PackedInt32Array()
# hình (view): rễ vừa trồi của đòn A / A3 — [điểm đầu, hướng, dài] mỗi vạch, trồi từ bước `burst_step` (View vẽ `BURST_S` giây)
var burst_lines: Array = []
var burst_step: int = -1000000


func _setup_boss(enemy: Enemy, world: World) -> void:
	calm_need = World.steps(float(params.get("cho_sau_rong", 1.2)))
	var gp: Dictionary = params.get("giap", {}) if params.get("giap") is Dictionary else {}
	armour_mult = float(gp.get("he_so", 0.5))
	broken_mult = float(gp.get("pha_giap", 1.5))
	var tr := _tr()
	hit_r = float(tr.get("ban_kinh_danh", 18.0))
	dragon_r = float(tr.get("ban_kinh_rong", 26.0))
	enemy.chain = Chain.from_parts(params.get("manh", []), enemy.pos, Vector2.DOWN, Spawner.boss_damage_scale(world))
	enemy.chain.auto_follow = false
	body_r = enemy.chain.radius[enemy.chain.main_index]
	enemy.radius = float(params.get("hb_di", 22.0))
	home = enemy.pos
	drum_cells = world.grid.drum_cells.duplicate()
	drum_until = PackedInt32Array()
	drum_until.resize(drum_cells.size())
	drum_ban = {}
	for c in drum_cells:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				drum_ban[c + Vector2i(dx, dy)] = true
	enemy.facing = Vector2.DOWN
	var intro: Dictionary = params.get("mo_dau", {}) if params.get("mo_dau") is Dictionary else {}
	intro_steps = -1 if float(intro.get("gam", 0.0)) > 0.0 else 0
	calm_steps = 0 if world.player.state == Player.State.DRAGON else 1 << 20
	_layout_arms(enemy)


func _tr() -> Dictionary:
	return params.get("trong", {}) if params.get("trong") is Dictionary else {}


func _du() -> Dictionary:
	return params.get("duoi", {}) if params.get("duoi") is Dictionary else {}


func tick(enemy: Enemy, world: World) -> void:
	if world.player.state == Player.State.DRAGON:
		calm_steps = 0
	elif calm_steps < (1 << 20):
		calm_steps += 1
	_tick_root(world)
	_sample_foot(world)
	if uprooting > 0:
		uprooting -= 1
		if uprooting == 0:
			chasing = true
			_set_contact(enemy, float(_du().get("cham", 30.0)) * Spawner.boss_damage_scale(world))
			action(enemy, world, "chay")
	super.tick(enemy, world)
	if chasing and enemy.alive and not enemy.is_stunned():
		_chase(enemy, world)
	_tick_trail(enemy, world)
	_tick_drums(enemy, world)
	_layout_arms(enemy)


func _ready_for_next(_enemy: Enemy, world: World) -> bool:
	return intro_steps == 0 and uprooting == 0 and world.player.state != Player.State.DRAGON and calm_steps > calm_need


func _tick_rest(enemy: Enemy, world: World) -> void:
	if not chasing:
		enemy.vel = Vector2.ZERO
	if intro_steps != 0:
		if intro_steps < 0:
			intro_steps = maxi(1, World.steps(float((params["mo_dau"] as Dictionary).get("gam", 1.0))))
			action(enemy, world, "gam")
			world.push_event(Events.BOSS_ROAR, {"uid": enemy.uid, "kind": enemy.kind})
		intro_steps -= 1
		enemy.anim = "attack" if intro_steps > World.steps(0.4) else "idle"
		return
	if not chasing:
		enemy.anim = "idle"


func _name(id: String) -> String:
	return str(don(id).get("ten", id))


## Tư thế cho view (khung_hinh.json › trum/moc_tinh.png `tu_the`, luồng D).
var hinh: String:
	get:
		if uprooting > 0:
			return "nho_goc"
		match stage:
			Stage.RUNG, Stage.MUA:
				return "rung_tan"
			Stage.DAI:
				return "quet"
		return "chay" if chasing else "dung"


# ---------------------------------------------------------------- giáp + trống

func armour_broken(world: World) -> bool:
	return world.step_index < break_until


func break_left(world: World) -> float:
	return maxf(0.0, float(break_until - world.step_index) * World.DT)


func drum_lit(i: int, world: World) -> bool:
	return i >= 0 and i < drum_until.size() and drum_until[i] > world.step_index


func drums_lit_count(world: World) -> int:
	var n := 0
	for i in drum_until.size():
		if drum_lit(i, world):
			n += 1
	return n


## Đánh trống được chưa (không trong lúc nghỉ 10 s sau phá giáp, không đang phá giáp).
func drums_ready(world: World) -> bool:
	return world.step_index >= drum_cd_until and not armour_broken(world)


func drum_cd_left(world: World) -> float:
	return maxf(0.0, float(drum_cd_until - world.step_index) * World.DT)


## Tâm ô trống i (px logic).
func drum_pos(i: int) -> Vector2:
	return Grid.cell_center(drum_cells[i])


func damage_factor(_enemy: Enemy, world: World, _hit_pos: Vector2) -> float:
	return broken_mult if armour_broken(world) else armour_mult


func _tick_drums(enemy: Enemy, world: World) -> void:
	if swing_steps > 0:
		swing_steps -= 1
	if broken_flag and not armour_broken(world):
		broken_flag = false
		action(enemy, world, "giap_lai")
	for i in drum_until.size():
		if drum_until[i] != 0 and drum_until[i] <= world.step_index:
			drum_until[i] = 0
			world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "trong_tat", "trong": i})
	if drum_cells.is_empty() or not enemy.alive or not drums_ready(world):
		return
	var p := world.player
	if p.state == Player.State.DEAD:
		return
	var r := dragon_r if p.state == Player.State.DRAGON else hit_r
	var tr := _tr()
	for i in drum_cells.size():
		var at := drum_pos(i)
		if p.pos.distance_squared_to(at) > r * r:
			continue
		var fresh := not drum_lit(i, world)
		drum_until[i] = world.step_index + World.steps(float(tr.get("sang", 18.0)))
		if fresh:
			swing_steps = maxi(1, World.steps(float(tr.get("danh", 0.15))))
			swing_drum = i
			world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "danh_trong", "trong": i, "pos": at,
				"sang": drums_lit_count(world)})
	if drums_lit_count(world) >= drum_cells.size():
		_break_armour(enemy, world)


func _break_armour(enemy: Enemy, world: World) -> void:
	var tr := _tr()
	for i in drum_until.size():
		drum_until[i] = 0
	break_until = world.step_index + World.steps(float(tr.get("pha_giap", 6.0)))
	drum_cd_until = world.step_index + World.steps(float(tr.get("nghi", 10.0)))
	breaks += 1
	broken_flag = true
	var stun := float(tr.get("choang_pha_3", 3.0)) if enemy.phase >= 3 else float(tr.get("choang", 2.0))
	if current != "":
		_abort_attack(enemy, world, current)
		current = ""
		attack_steps = 0
	rest_steps = rest_between
	_drop_telegraphs(enemy, world)
	_release_root(world)
	Status.apply_stun(world, enemy, stun, true)
	enemy.vel = Vector2.ZERO
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "pha_giap", "choang": stun, "lan": breaks})


func _drop_telegraphs(enemy: Enemy, world: World) -> void:
	var keep: Array[Telegraph] = []
	for t in world.telegraphs:
		if t.owner_uid != enemy.uid:
			keep.append(t)
	world.telegraphs = keep
	lines = []


# ---------------------------------------------------------------- đòn

func _begin_attack(enemy: Enemy, world: World, id: String) -> void:
	stage_steps = 0
	lines = []
	match id:
		"A":
			_begin_lines(enemy, world, id)
		"A3":
			_begin_foot_lines(enemy, world, id)
		"B", "B2":
			stage = Stage.RUNG
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
			canopy_shake = true
			spiral_shots = 0
			var to := world.player.pos - enemy.pos
			spiral_a0 = to.angle() if to.length_squared() > 0.0001 else PI * 0.5
			enemy.anim = "windup"
			action(enemy, world, "rung_tan")
		"C":
			stage = Stage.MAM
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
			enemy.anim = "windup"
			_sprout(enemy, world, id)
		"D":
			_begin_sweep(enemy, world, id)
		"E":
			stage = Stage.VONG
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
			var tel := Telegraph.ring(world.player.pos, num(id, "ban_kinh", 12.0), tele_seconds(stage_len), enemy.uid, 0.0)
			world.add_telegraph(tel)
			lines = [tel]
			action(enemy, world, "re_troi_chan")
		_:
			stage = Stage.NONE
			stage_len = 1


func _tick_attack(enemy: Enemy, world: World, id: String, _step: int) -> bool:
	stage_steps += 1
	match stage:
		Stage.VACH, Stage.DAI:
			if stage_steps >= stage_len:
				enemy.anim = "attack"
				action(enemy, world, "re_troi" if stage == Stage.VACH else "canh_quet")
				if stage == Stage.VACH:
					burst_lines = []
					for t in lines:
						burst_lines.append([t.pos, t.dir, t.length])
					burst_step = world.step_index
				var hb := float(world.player.stats.get("hb_bullet", 4.0))
				for t in lines:
					if t.contains(world.player.pos, hb):
						world.damage_player(dmg(world, id), _name(id), world.player.pos, enemy.uid, _name(id))
						break
				lines = []
				sweep_side = 0
				return true
			return false
		Stage.RUNG:
			if stage_steps >= stage_len:
				stage = Stage.MUA
				stage_steps = 0
				stage_len = maxi(1, steps_of(id, "thoi_gian", 4.0))
				canopy_shake = false
				enemy.anim = "attack"
				action(enemy, world, "mua_la")
				_spiral_shot(enemy, world, id)
			return false
		Stage.MUA:
			var gap := maxi(1, steps_of(id, "nhip", 0.2))
			if stage_steps % gap == 0 and stage_steps < stage_len:
				_spiral_shot(enemy, world, id)
			return stage_steps >= stage_len
		Stage.MAM:
			return stage_steps >= stage_len
		Stage.VONG:
			if stage_steps >= stage_len:
				var hb := float(world.player.stats.get("hb_bullet", 4.0))
				if not lines.is_empty() and lines[0].contains(world.player.pos, hb) and world.player.is_vulnerable():
					_root_player(world, World.steps(num(id, "troi", 0.6)))
					world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "troi_chan", "pos": world.player.pos})
				lines = []
				return true
			return false
	return true


## A: 3 vạch ngang hoặc dọc hết phòng, vạch giữa qua người chơi.
func _begin_lines(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.VACH
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.8))
	enemy.anim = "windup"
	var horiz := world.rng.ai.randi() % 2 == 0
	var p := world.player.pos
	var n := maxi(1, int(num(id, "so_vach", 3.0)))
	var gap := num(id, "cach", 48.0)
	var w := num(id, "rong", 12.0)
	# Vạch giữa qua người chơi, rồi ±cach, ±2·cach… — vạch nào ra ngoài phòng thì lấy vạch kế (sát tường vẫn đủ 3 vạch).
	var offs: Array[float] = []
	var k := 0
	while offs.size() < n and k < 2 * n + 2:
		var off := float((k + 1) / 2) * gap * (1.0 if k % 2 == 0 else -1.0)
		k += 1
		var c := (p.y if horiz else p.x) + off
		var lo := ROOM_LO.y if horiz else ROOM_LO.x
		var hi := ROOM_HI.y if horiz else ROOM_HI.x
		if c >= lo and c <= hi:
			offs.append(off)
	offs.sort()
	for off in offs:
		var tel: Telegraph
		if horiz:
			tel = Telegraph.line(Vector2(ROOM_LO.x, p.y + off), Vector2.RIGHT, ROOM_HI.x - ROOM_LO.x, w, tele_seconds(stage_len), enemy.uid,
				dmg(world, id))
		else:
			tel = Telegraph.line(Vector2(p.x + off, ROOM_LO.y), Vector2.DOWN, ROOM_HI.y - ROOM_LO.y, w, tele_seconds(stage_len), enemy.uid,
				dmg(world, id))
		world.add_telegraph(tel)
		lines.append(tel)
	action(enemy, world, "nut_dat")


## A3 (pha 3): 3 vạch ngắn dọc hướng đi, tâm ở vết chân.
func _begin_foot_lines(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.VACH
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.8))
	enemy.anim = "windup"
	var pts := PackedVector2Array([world.player.pos])
	for i in range(foot.size() - 1, -1, -1):
		if pts.size() >= int(num(id, "so_vach", 3.0)):
			break
		pts.append(foot[i])
	while pts.size() < int(num(id, "so_vach", 3.0)):
		pts.append(pts[pts.size() - 1])
	var fallback := Vector2.RIGHT if world.rng.ai.randi() % 2 == 0 else Vector2.DOWN
	var l := num(id, "dai", 48.0)
	var w := num(id, "rong", 12.0)
	for i in pts.size():
		var dv := fallback
		if i + 1 < pts.size() and pts[i].distance_to(pts[i + 1]) > 2.0:
			dv = (pts[i] - pts[i + 1]).normalized()
		elif i > 0 and pts[i - 1].distance_to(pts[i]) > 2.0:
			dv = (pts[i - 1] - pts[i]).normalized()
		var tel := Telegraph.line(pts[i] - dv * l * 0.5, dv, l, w, tele_seconds(stage_len), enemy.uid, dmg(world, id))
		world.add_telegraph(tel)
		lines.append(tel)
	action(enemy, world, "nut_dat")


func _sample_foot(world: World) -> void:
	foot_steps += 1
	if foot_steps >= maxi(1, steps_of("A3", "cach_chan", 0.35)):
		foot_steps = 0
		foot.append(world.player.pos)
		if foot.size() > 3:
			foot.remove_at(0)


func _spiral_shot(enemy: Enemy, world: World, id: String) -> void:
	var arms := maxi(1, int(num(id, "so_nhanh", 2.0)))
	var t := float(spiral_shots) * float(maxi(1, steps_of(id, "nhip", 0.2))) * World.DT
	var a := spiral_a0 + deg_to_rad(num(id, "quay", 60.0)) * t
	for k in arms:
		shoot(enemy, world, enemy.pos, Vector2.RIGHT.rotated(a + TAU * float(k) / float(arms)), num(id, "toc_dan", 80.0),
			num(id, "ban_kinh_dan", 4.0), dmg(world, id), int(num(id, "loai_dan", 1.0)), _name(id))
	spiral_shots += 1


func _sprout(enemy: Enemy, world: World, id: String) -> void:
	var kind := str(don(id).get("quai", "mam_go"))
	action(enemy, world, "moc_cay")
	if kind == "" or not world.rules.enemies.has(kind):
		return
	var alive := 0
	for e in world.enemies:
		if e.alive and e.minion and e.kind == kind:
			alive += 1
	var n := mini(int(num(id, "so_con", 2.0)), int(num(id, "toi_da_song", 4.0)) - alive)
	var away := num(id, "cach_nguoi_choi", 48.0)
	var spots: Array[Vector2] = [Vector2(-44, 40), Vector2(44, 40), Vector2(-60, 0), Vector2(60, 0), Vector2(0, 56)]
	var made := 0
	for off in spots:
		if made >= n:
			break
		var q := CaoChungAI.free_spot(world.grid, (enemy.pos + off).clamp(ROOM_LO + Vector2(8, 8), ROOM_HI - Vector2(8, 8)), 6.0)
		if q.distance_to(world.player.pos) < away or world.grid.circle_blocked(q, 6.0, false):
			continue
		world.add_enemy(Spawner.make_enemy(world, kind, q, false, true))
		made += 1


func _begin_sweep(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.DAI
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.7))
	enemy.anim = "windup"
	var p := world.player.pos
	var mid := (ROOM_LO.x + ROOM_HI.x) * 0.5
	sweep_side = -1 if p.x < mid else 1
	sweep_y = clampf(p.y, ROOM_LO.y + 12.0, ROOM_HI.y - 12.0)
	var lan := num(id, "lan_giua", 8.0)
	var x0 := ROOM_LO.x if sweep_side < 0 else mid - lan
	var x1 := mid + lan if sweep_side < 0 else ROOM_HI.x
	var tel := Telegraph.band(Vector2((x0 + x1) * 0.5, sweep_y), Vector2.RIGHT, x1 - x0, num(id, "cao", 24.0), tele_seconds(stage_len),
		enemy.uid, dmg(world, id))
	world.add_telegraph(tel)
	lines = [tel]
	action(enemy, world, "vuon_canh")


# ---------------------------------------------------------------- Trói (E)

func _root_player(world: World, n: int) -> void:
	world.props.player_root = maxi(world.props.player_root, n)
	root_left = maxi(root_left, n)


## Props chỉ tự đếm `player_root` khi `ext_on` (lớp vỏ chương 2); không thì AI đếm phần Trói của mình.
func _tick_root(world: World) -> void:
	if root_left <= 0:
		return
	root_left -= 1
	if not world.props.ext_on:
		world.props.player_root = maxi(0, world.props.player_root - 1)


func _release_root(world: World) -> void:
	if root_left > 0:
		world.props.player_root = 0
		root_left = 0


# ---------------------------------------------------------------- pha 3: nhổ gốc, đuổi, vệt rễ

func _on_phase(enemy: Enemy, world: World, phase: int) -> void:
	if phase >= 3 and not chasing and uprooting == 0:
		uprooting = maxi(1, World.steps(float(params.get("nho_goc", 1.5))))
		enemy.vel = Vector2.ZERO
		action(enemy, world, "nho_goc")


## Chạm thân trúng người chơi ở pha 3 → đứng lại `duoi.dung_sau_cham` (1 s) rồi mới đuổi tiếp (không dồn chạm liên tiếp khi người chơi
## vừa trúng còn kẹt trong tầm thân).
func on_contact_hit(enemy: Enemy, world: World) -> void:
	if chasing:
		pause_steps = World.steps(float(_du().get("dung_sau_cham", 1.0)))
		enemy.vel = Vector2.ZERO
		action(enemy, world, "khung_lai")


func _chase(enemy: Enemy, world: World) -> void:
	var du := _du()
	var spd := float(du.get("toc", 28.0)) * enemy.speed_mult()
	var moved := Vector2.ZERO
	if pause_steps > 0:
		pause_steps -= 1
		enemy.vel = Vector2.ZERO
		enemy.anim = "idle"
		return
	if dodge_steps > 0:
		dodge_steps -= 1
		moved = AIKit.move_first_free(enemy, world, [dodge_dir, -dodge_dir], spd)
	else:
		moved = AIKit.chase_step(enemy, world, world.player.pos, spd)
	if stuck_at == Vector2.INF or enemy.pos.distance_to(stuck_at) > 4.0:
		stuck_at = enemy.pos
		stuck_steps = 0
	else:
		stuck_steps += 1
	if stuck_steps >= World.steps(float(du.get("ket", 0.6))):
		var to := world.player.pos - enemy.pos
		dodge_dir = (to.orthogonal() if to.length_squared() > 0.01 else Vector2.RIGHT).normalized()
		if world.rng.ai.randi() % 2 == 0:
			dodge_dir = -dodge_dir
		dodge_steps = World.steps(float(du.get("ne", 0.5)))
		stuck_steps = 0
		stuck_at = enemy.pos
	var d := world.player.pos - enemy.pos
	if d.length_squared() > 0.01:
		enemy.facing = d.normalized()
	enemy.anim = "walk" if moved != Vector2.ZERO else "idle"


func _tick_trail(enemy: Enemy, world: World) -> void:
	var i := root_cells.size() - 1
	while i >= 0:
		if root_until[i] <= world.step_index:
			if world.grid.tile(root_cells[i]) == Grid.SPIKE:
				world.grid.set_tile(root_cells[i], Grid.FLOOR)
			root_cells.remove_at(i)
			root_until.remove_at(i)
		i -= 1
	if not chasing or not enemy.alive:
		return
	var c := Grid.cell_of(enemy.pos)
	if c == last_cell:
		return
	var prev := last_cell
	last_cell = c
	if prev.x < 0 or drum_ban.has(prev) or prev == Grid.cell_of(world.player.pos):
		return
	if world.grid.tile(prev) != Grid.FLOOR:
		return
	world.grid.set_tile(prev, Grid.SPIKE)
	root_cells.append(prev)
	var ve: Dictionary = params.get("ve_re", {}) if params.get("ve_re") is Dictionary else {}
	root_until.append(world.step_index + World.steps(float(ve.get("song", 4.0))))


func _clear_trail(world: World) -> void:
	for c in root_cells:
		if world.grid.tile(c) == Grid.SPIKE:
			world.grid.set_tile(c, Grid.FLOOR)
	root_cells = []
	root_until = PackedInt32Array()


# ---------------------------------------------------------------- cành tay

func _set_contact(enemy: Enemy, c: float) -> void:
	if enemy.chain != null:
		enemy.chain.contact[enemy.chain.main_index] = c


## Hai cành buông hai bên thân (đốt cách 14 px), lắc nhẹ theo bước (tất định); đòn D cành phía dải quét vươn ngang về dải.
func _layout_arms(enemy: Enemy) -> void:
	var ch := enemy.chain
	if ch == null:
		return
	ch.pos[ch.main_index] = enemy.pos
	var t := float(fight_steps) * World.DT
	var per := (ch.size() - 1) / 2
	for side in 2:
		var sx := -1.0 if side == 0 else 1.0
		var shoulder := enemy.pos + Vector2(30.0 * sx, -6.0)
		var dirv := Vector2(0.7 * sx, 0.7).normalized().rotated(sin(t * 1.6 + float(side)) * 0.12 * sx)
		if sweep_side != 0 and int(sx) == sweep_side and stage == Stage.DAI:
			dirv = (Vector2(enemy.pos.x + 80.0 * sx, sweep_y) - shoulder).normalized()
		for j in per:
			var k := 1 + side * per + j
			if k < ch.size():
				ch.pos[k] = shoulder + dirv * 14.0 * float(j + 1)


# ---------------------------------------------------------------- hủy / xong / chết

func _abort_attack(enemy: Enemy, world: World, _id: String) -> void:
	_drop_telegraphs(enemy, world)
	canopy_shake = false
	sweep_side = 0
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"


func _finish_attack(enemy: Enemy, _world: World, _id: String) -> void:
	canopy_shake = false
	sweep_side = 0
	lines = []
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"


func on_death(enemy: Enemy, world: World) -> void:
	_clear_trail(world)
	_release_root(world)
	for i in drum_until.size():
		drum_until[i] = 0
	chasing = false
	_set_contact(enemy, 0.0)
	world.push_event(Events.ENEMY_ACTION, {"uid": enemy.uid, "kind": enemy.kind, "action": "bo_chay", "tu": enemy.pos, "toi": FLEE_TO})


# ---------------------------------------------------------------- bot (07 §9.3)

## Còn giáp + trống đánh được → chỗ đứng đánh trống chưa sáng gần người chơi nhất (cạnh ô `T` phía người chơi, ô đi được). Đang nghỉ
## (sau phá giáp, hết giờ phá giáp rồi) mà thời gian nghỉ còn lại ≤ thời gian đi tới chỗ đó (+ 0,5 s) → đi trước tới đó (tới nơi vừa lúc
## đánh được). Đang phá giáp / không có trống → INF (đứng đánh như thường). Pha 3: bỏ chỗ mà đường thẳng tới đó đi sát thân đang đuổi.
func bot_goal(enemy: Enemy, world: World) -> Vector2:
	if drum_cells.is_empty() or not enemy.alive or armour_broken(world):
		return Vector2.INF
	var p := world.player.pos
	var best := Vector2.INF
	var best_d := INF
	var clear_r := body_r + float(world.player.stats.get("hb_bullet", 4.0)) + 10.0
	var ready := drums_ready(world)
	for i in drum_cells.size():
		if ready and drum_lit(i, world) and drum_until[i] - world.step_index > World.steps(6.0):
			continue
		var c := drum_cells[i]
		for dv: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			if world.grid.blocks_walk(c + dv):
				continue
			var spot := drum_pos(i) + Vector2(dv) * 14.0
			if chasing and RetTinhAI._seg_dist(enemy.pos, p, spot) < clear_r:
				continue
			var d := spot.distance_to(p)
			if d < best_d:
				best_d = d
				best = spot
	if not ready and best.is_finite():
		var walk_s := best_d / maxf(1.0, float(world.player.stats.get("move_speed", 72.0)))
		if drum_cd_left(world) > walk_s + 0.5:
			return Vector2.INF
		if best_d <= 4.0:
			return Vector2.INF   # đã đứng chờ ở chỗ: đánh tiếp (vào tầm đánh lúc hết nghỉ là trống sáng)
	return best


## Đạn sẽ sinh trong `horizon` giây: các viên mưa lá kế tiếp (B/B2).
func forecast(enemy: Enemy, world: World, horizon: float) -> Array:
	var out: Array = []
	var id := current
	if id != "B" and id != "B2":
		return out
	var gap := maxi(1, steps_of(id, "nhip", 0.2))
	var spd := world.enemy_bullet_speed(num(id, "toc_dan", 80.0), true)
	var arms := maxi(1, int(num(id, "so_nhanh", 2.0)))
	var total := maxi(1, steps_of(id, "thoi_gian", 4.0))
	var shot := spiral_shots
	var t := float(stage_len - stage_steps) * World.DT if stage == Stage.RUNG else float(gap - stage_steps % gap) * World.DT
	while t <= horizon and shot * gap < total:
		var a := spiral_a0 + deg_to_rad(num(id, "quay", 60.0)) * float(shot * gap) * World.DT
		for k in arms:
			out.append({"pos": enemy.pos, "vel": Vector2.RIGHT.rotated(a + TAU * float(k) / float(arms)) * spd,
				"radius": num(id, "ban_kinh_dan", 4.0), "t": maxf(0.0, t)})
		shot += 1
		t += float(gap) * World.DT
	return out


func _hash_extra() -> Array:
	var lh: Array = []
	for t in lines:
		lh.append(t.hash_parts())
	return [stage, stage_steps, stage_len, intro_steps, calm_steps, drum_until, break_until, drum_cd_until, breaks, swing_steps, swing_drum,
		broken_flag, lh, canopy_shake, spiral_a0, spiral_shots, sweep_side, sweep_y, foot, foot_steps, root_left, uprooting, chasing,
		stuck_steps, stuck_at, dodge_steps, dodge_dir, pause_steps, last_cell, root_cells, root_until, home, burst_lines, burst_step]
