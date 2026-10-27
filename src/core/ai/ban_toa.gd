class_name BurstAI
extends EnemyAI
## Kiểu AI `ban_toa` (docs/03 §2, 07 §8): định kỳ sáng lên rồi nổ một vòng đạn tỏa tròn.
## M1: Sứa Lửa (đi kèm `bay`) — mỗi `chu_ky` (3,5 s, tính cả lúc sáng) sáng lên `bao_truoc` (0,6 s): `anim = "windup"`, đặt
## `enemy.vars["dung"] = true` (kiểu `bay` đứng yên), vòng mờ (Telegraph `vong`, soft) quanh thân; rồi nổ `so_vien` (8) viên đều quanh
## vòng tròn từ `neo_ban` (giữa chuông), `toc_dan` 70 px/s, sát thương `dan` của hàng (8). Góc đầu xoay nửa khe sau mỗi lần nổ (khe an
## toàn đổi chỗ). Tinh Anh: +`tinh_anh/them_vien_toa` (4) viên (02 §8). Đạn ≤ 15: báo trước không bắt buộc, có sáng 0,6 s ≥ 0,45 s.
## Hồi lần đầu `hoi_dau` sau khi hiện (nhiều sứa không nổ cùng nhịp). Chậm: hồi theo tempo_mult(); lúc sáng theo bước thật.
## Khung cho M4 (Nấm Độc mây độc, Mộc Nhân dậm đất `vong_dam`/`st_vong`): chưa làm.
##
## Sau khi nổ giữ `anim = "attack"` `ra_don` giây (0,2 s, chỉ cho view): BurstAI chạy **sau** `bay` trong mảng `ai` nên ghi đè "walk" của
## kiểu bay → khung nổ đọc được, không chỉ 1 bước.
##
## tham_so_ai: chu_ky s · bao_truoc s · so_vien · toc_dan px/s · ban_kinh_dan px · loai_dan · hoi_dau [min, max] s · ra_don s ·
## neo_ban, tam, khung.

enum Mode { CHO, SANG }

const DEFAULTS := {
	"chu_ky": 3.5,
	"bao_truoc": 0.6,
	"so_vien": 8,
	"toc_dan": 70.0,
	"ban_kinh_dan": 3.0,
	"loai_dan": 1,
	"hoi_dau": [1.0, 2.5],
	"ra_don": 0.2,
}

var mode: int = Mode.CHO
var timer: int = 0
var tempo_acc: float = 0.0
var angle0: float = 0.0          # góc viên đầu (rad), xoay nửa khe mỗi lần nổ
var muzzle: Vector2 = Vector2.ZERO
var attack_anim_steps: int = 0   # còn giữ khung nổ (view)

var charge_steps: int = 36
var wait_steps: int = 174
var count: int = 8
var bullet_speed: float = 70.0
var bullet_radius: float = 3.0
var bullet_kind: int = 1
var attack_anim_len: int = 12


func p(key: String) -> Variant:
	return AIKit.param(params, key, DEFAULTS.get(key))


func setup(enemy: Enemy, world: World) -> void:
	charge_steps = maxi(1, World.steps(float(p("bao_truoc"))))
	wait_steps = maxi(1, World.steps(float(p("chu_ky"))) - charge_steps)
	count = maxi(1, int(p("so_vien")))
	bullet_speed = float(p("toc_dan"))
	bullet_radius = float(p("ban_kinh_dan"))
	bullet_kind = int(p("loai_dan"))
	attack_anim_len = World.steps(float(p("ra_don")))
	attack_anim_steps = 0
	mode = Mode.CHO
	timer = AIKit.random_steps(world.rng.ai, p("hoi_dau"), 1.5)
	angle0 = 0.0
	enemy.vars["dung"] = false


func tick(enemy: Enemy, world: World) -> void:
	match mode:
		Mode.CHO:
			if attack_anim_steps > 0:
				attack_anim_steps -= 1
				enemy.anim = "attack"
			var tk := AIKit.tempo_ticks(enemy, tempo_acc)
			tempo_acc = tk[1]
			timer -= int(tk[0])
			if timer <= 0:
				_begin_charge(enemy, world)
		Mode.SANG:
			enemy.vel = Vector2.ZERO
			enemy.anim = "windup"
			timer -= 1
			if timer <= 0:
				_burst(enemy, world)


func _begin_charge(enemy: Enemy, world: World) -> void:
	mode = Mode.SANG
	timer = charge_steps
	enemy.vars["dung"] = true
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	muzzle = AIKit.muzzle_point(enemy, world, params, enemy.facing.x < 0.0)
	var t := Telegraph.ring(enemy.pos, enemy.radius + 6.0, (float(timer) + 0.5) * World.DT, enemy.uid, enemy.bullet_damage)
	t.soft = true
	world.add_telegraph(t)


func _burst(enemy: Enemy, world: World) -> void:
	# Sứa đứng yên suốt lúc sáng → neo đã chốt ở đầu lúc sáng vẫn đúng (đẩy lùi khi trúng đạn có thể dời thân vài px: lấy lại).
	muzzle = AIKit.muzzle_point(enemy, world, params, enemy.facing.x < 0.0)
	var n := count + AIKit.elite_extra_ring(enemy, world)
	var spd := world.enemy_bullet_speed(bullet_speed, enemy.boss)
	for i in n:
		var dv := Vector2.RIGHT.rotated(angle0 + TAU * float(i) / float(n))
		world.spawn_enemy_bullet(muzzle, dv * spd, bullet_radius, enemy.bullet_damage, bullet_kind, 0, enemy.uid, "no_toa")
	angle0 = fposmod(angle0 + PI / float(n), TAU)
	enemy.anim = "attack"
	attack_anim_steps = attack_anim_len
	enemy.vars["dung"] = false
	mode = Mode.CHO
	timer = wait_steps


func hash_parts() -> Array:
	return [mode, timer, tempo_acc, angle0, muzzle, attack_anim_steps]
