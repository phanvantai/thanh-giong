class_name CaoBaDuoiAI
extends CaoChungAI
## Trùm phụ chương 2 — Cáo Ba Đuôi (docs/03 §4.2, §6; dữ liệu `assets/data/trum/cao_ba_duoi.json`). *Sáng tạo của game*.
## Sơ đồ `c2_phu` (Hang Cáo Nhỏ, 4 cột đá). Thân 32 × 32 (`than`, hb 13, chạm 12 ≤ 15) + 3 đuôi × 3 đốt (chạm 0) — phần chung ở CaoChungAI.
## Một pha, chu kỳ A → B → A → C (Ác Mộng: không đổi, D gắn vào B). Nghỉ giữa đòn: giữ khoảng `giu_khoang` với người chơi.
##   A "lua_cao" — tụ lửa ở 3 đuôi `bao_truoc` (0,5 s; `enemy_action "tu_lua"`, anim windup) → 3 quả lửa từ 3 chóp đuôi, xòe `goc_xoe`
##     (40°) quanh hướng tới người chơi, 60 px/s, lái về người chơi 90°/s, sống 4 s, mỗi quả 14 (st ≤ 15: không vạch).
##   B "vo_cheo" — vạch đỏ `bao_truoc` (0,6 s) dài đúng quãng sẽ lao → lao 220 px/s tới khi thân chạm tường / cột (hết chiều phòng);
##     chạm thân lúc lao 22 (đòn đã báo). Đâm tường → **choáng** `choang` (1 s: đứng yên, anim stun, `enemy_action "choang"`) — cơ hội đánh.
##   C "phan_than" — khói `khoi` (0,4 s; `enemy_action "khoi"`) → bản thật nhảy sang một bên trục dọc giữa phòng (cách trục ≥ `cach_tam`
##     48 px, bên nào theo seed), **1 bản giả** hiện đúng chỗ đối xứng (`kind` = "cao_ba_duoi_gia", `vars.gia` = true, máu 1, không đánh, không
##     chạm, cùng hình nhưng **không có lửa ở 3 chóp đuôi** — view đọc `tail_fire` của AI trùm). Bản giả đi theo đối xứng của bản thật suốt
##     `song_gia` (6 s) rồi tan (`enemy_action "gia_tan"`). Bản giả trúng đòn: tan, nổ `so_vien_no` (4) viên lửa cáo loại B chéo
##     (45°/135°/225°/315°) `toc_no` 60 px/s, `st_no` 10 (`enemy_action "gia_no"`). Đòn C xong ngay sau khi tách (bản giả sống riêng).
##   D "vong_lua" (Ác Mộng, gắn vào B) — đúng lúc dừng lao: 8 viên tỏa tròn 90 px/s (12), khe hướng về người chơi.
## Không ra đòn khi người chơi đang là rồng / vừa đáp chưa đủ `cho_sau_rong` (1,2 s) — CaoChungAI.
## Đọc cho view / bot: `stage`, `tail_fire` (luôn true ở bản thật), `fire_points(enemy)`, `decoys` (uid bản giả), `decoy_left` (bước còn
## lại của bản giả), `fire_ids`. Sự kiện `enemy_action.action`: gam, tu_lua, vo, choang, khoi, phan_than, gia_no, gia_tan, vong_lua.

var decoy_left: int = 0           # bước còn lại của bản giả (0 = không có)
var ring_after_dash: bool = false # Ác Mộng D đang gắn vào lần vồ này


func _begin_attack(enemy: Enemy, world: World, id: String) -> void:
	stage_steps = 0
	match id:
		"A":
			stage = Stage.TU_LUA
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.5))
			enemy.anim = "windup"
			enemy.vel = Vector2.ZERO
			_face(enemy, world.player.pos)
			action(enemy, world, "tu_lua")
		"B":
			ring_after_dash = false
			_begin_dash(enemy, world, id)
		"C":
			stage = Stage.KHOI
			stage_len = maxi(1, steps_of(id, "khoi", 0.4))
			enemy.anim = "windup"
			enemy.vel = Vector2.ZERO
			action(enemy, world, "khoi")
		_:
			stage = Stage.NONE
			stage_len = 1


func _begin_attached(_enemy: Enemy, _world: World, id: String, _base: String) -> void:
	if id == "D":
		ring_after_dash = true


func _tick_attack(enemy: Enemy, world: World, id: String, _step: int) -> bool:
	stage_steps += 1
	match stage:
		Stage.TU_LUA:
			enemy.vel = Vector2.ZERO
			_face(enemy, world.player.pos)
			if stage_steps >= stage_len:
				enemy.anim = "attack"
				_launch_fires(enemy, world, id)
				return true
			return false
		Stage.VACH, Stage.LAO:
			if _tick_dash(enemy, world, id):
				if ring_after_dash:
					ring_after_dash = false
					action(enemy, world, "vong_lua")
					_ring(enemy, world, enemy.pos, int(num("D", "so_vien", 8.0)), num("D", "toc_dan", 90.0), num("D", "ban_kinh_dan", 4.0),
						dmg(world, "D"), int(num("D", "loai_dan", 0.0)), _name("D"))
				if dash_blocked or dash_left <= 0.01:
					stage = Stage.CHOANG
					stage_steps = 0
					stage_len = maxi(1, steps_of(id, "choang", 1.0))
					enemy.anim = "stun"
					action(enemy, world, "choang")
					return false
				return true
			return false
		Stage.CHOANG:
			enemy.vel = Vector2.ZERO
			enemy.anim = "stun"
			return stage_steps >= stage_len
		Stage.KHOI:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				_split(enemy, world, id)
				return true
			return false
	return true


## Tách: bản thật sang một bên trục dọc giữa phòng, bản giả ở chỗ đối xứng.
func _split(enemy: Enemy, world: World, id: String) -> void:
	_clear_decoys(world)
	var cx := float(Grid.W * Grid.TILE) * 0.5
	var dx := maxf(absf(enemy.pos.x - cx), num(id, "cach_tam", 48.0))
	var side := 1.0 if (world.rng.ai.randi() & 1) == 0 else -1.0
	var real := free_spot(world.grid, Vector2(cx + side * dx, enemy.pos.y), enemy.radius)
	enemy.pos = real
	_face(enemy, world.player.pos)
	var fake_at := free_spot(world.grid, _mirror(real), enemy.radius)
	var d := _spawn_decoy(enemy, world, fake_at, enemy.kind + "_gia", enemy.radius, true)
	d.facing = Vector2(-enemy.facing.x, enemy.facing.y)
	decoy_left = maxi(1, steps_of(id, "song_gia", 6.0))
	enemy.anim = "attack"
	action(enemy, world, "phan_than")


func _mirror(p: Vector2) -> Vector2:
	return Vector2(float(Grid.W * Grid.TILE) - p.x, p.y)


func tick(enemy: Enemy, world: World) -> void:
	super.tick(enemy, world)
	if decoy_left > 0:
		decoy_left -= 1
		var live := _live_decoys(world)
		if decoy_left == 0 or live.is_empty():
			if not live.is_empty():
				action(enemy, world, "gia_tan")
			_clear_decoys(world)
			decoy_left = 0
		else:
			for d in live:
				var m := _mirror(enemy.pos)
				if not world.grid.circle_blocked(m, d.radius, false):
					d.vel = (m - d.pos) / World.DT
					d.pos = m
				else:
					d.vel = Vector2.ZERO
				d.facing = Vector2(-enemy.facing.x, enemy.facing.y)
				d.anim = enemy.anim
				_layout_decoy(d)


func _on_decoy_killed(enemy: Enemy, world: World, decoy: Enemy) -> void:
	action(enemy, world, "gia_no")
	var n := maxi(1, int(num("C", "so_vien_no", 4.0)))
	for i in n:
		var dv := Vector2.RIGHT.rotated(PI * 0.25 + TAU * float(i) / float(n))
		shoot(enemy, world, decoy.pos, dv, num("C", "toc_no", 60.0), num("C", "ban_kinh_dan", 4.0), dmg(world, "C", "st_no"),
			int(num("C", "loai_dan", 1.0)), _name("C"))


func _abort_attack(enemy: Enemy, _world: World, _id: String) -> void:
	_set_contact(enemy, contact_base, "cham")
	ring_after_dash = false
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"
	enemy.vel = Vector2.ZERO


func _finish_attack(enemy: Enemy, _world: World, _id: String) -> void:
	_set_contact(enemy, contact_base, "cham")
	stage = Stage.NONE
	stage_steps = 0
	enemy.anim = "idle"


## Đạn sẽ sinh trong `horizon` giây (07 §9.3 `foresee`): 3 quả lửa cuối lúc tụ lửa (thẳng, chưa lái), vòng D lúc dừng lao.
func forecast(enemy: Enemy, world: World, horizon: float) -> Array:
	var out: Array = []
	if current == "A" and stage == Stage.TU_LUA:
		var t := float(stage_len - stage_steps) * World.DT
		if t <= horizon:
			var tips := fire_points(enemy)
			var n := maxi(1, int(num("A", "so_vien", 3.0)))
			var to := world.player.pos - enemy.pos
			var base := to.normalized() if to.length_squared() > 0.0001 else Vector2.DOWN
			var dirs := AIKit.fan_dirs(base, n, num("A", "goc_xoe", 40.0) / float(maxi(1, n - 1)))
			var spd := world.enemy_bullet_speed(num("A", "toc_dan", 60.0), true)
			for i in n:
				var at: Vector2 = tips[i % tips.size()] if not tips.is_empty() else enemy.pos
				out.append({"pos": at, "vel": dirs[i] * spd, "radius": num("A", "ban_kinh_dan", 4.0), "t": t})
	return out


func _hash_extra() -> Array:
	return _hash_base() + [decoy_left, ring_after_dash]
