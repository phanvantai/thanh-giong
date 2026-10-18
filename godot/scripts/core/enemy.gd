class_name Enemy
extends RefCounted
## Quái (lớp nền dữ liệu, docs/07 §8). Chỉ số lấy từ hàng `data/quai.json` đã nhân theo phòng, độ khó, Tinh Anh
## (Spawner tính, xem `Spawner.make_enemy`). Hành vi nằm ở danh sách `ai` (EnemyAI, file trong scripts/core/ai/ — luồng B).

var uid: int = 0
var kind: String = ""
var row: Dictionary = {}           # hàng quai.json gốc (chỉ đọc)
var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO    # vận tốc bước trước (view nội suy, bot dự đoán)
var facing: Vector2 = Vector2.DOWN
var radius: float = 6.0            # HB
var hp: float = 1.0
var hp_max: float = 1.0
var contact_damage: float = 0.0    # đã nhân phòng × độ khó × Tinh Anh
var bullet_damage: float = 0.0     # như trên
var speed: float = 0.0             # px/s (đã nhân Tinh Anh)
var flying: bool = false
var elite: bool = false
var minion: bool = false           # quái phụ / do trùm gọi: không Tinh Anh, không rơi vỏ sò
var boss: bool = false
var alive: bool = true
var spawn_steps: int = 0           # số bước vòng sáng còn lại (0,6 s): không gây/nhận sát thương, không bị chọn
var contact_enabled: bool = true   # AI tắt khi cần (vd. chỉ gây chạm trong đòn húc đã báo)
var anim: String = "idle"          # gợi ý cho view: idle / walk / windup / attack / stun
var vars: Dictionary = {}          # chỗ để AI giữ trạng thái nếu muốn — chỉ giá trị thuần (số, chuỗi, Vector2, mảng, từ điển), có trong băm
var ai: Array[EnemyAI] = []
var hit_flash_steps: int = 0       # chớp trắng sau khi trúng (view)


func is_active() -> bool:
	return alive and spawn_steps <= 0


## Được tự ngắm chọn không (02 §2.2).
func is_targetable() -> bool:
	return is_active()


## Điểm ngắm (trùm ghép mảnh ghi đè ở M1).
func aim_point() -> Vector2:
	return pos


## Di chuyển có va tường (bay: chỉ tường `#` chặn).
func move(world: World, motion: Vector2) -> void:
	var old := pos
	pos = world.grid.move_circle(pos, motion, radius, flying)
	vel = (pos - old) / World.DT
	if motion.length_squared() > 0.0:
		facing = motion.normalized()


## Đi về phía điểm với tốc px/s (một bước).
func move_toward_point(world: World, target: Vector2, px_per_s: float) -> void:
	var d := target - pos
	var stepd := px_per_s * World.DT
	if d.length() <= stepd:
		move(world, d)
	else:
		move(world, d.normalized() * stepd)


## Mọi trường ảnh hưởng luật (trừ `hit_flash_steps` — chỉ cho view). `vars` qua World.canonical (thứ tự khóa không đổi băm).
func hash_parts() -> Array:
	return [uid, kind, pos, vel, facing, radius, hp, hp_max, contact_damage, bullet_damage, speed, flying, elite, minion,
		boss, alive, spawn_steps, contact_enabled, anim, World.canonical(vars)]
