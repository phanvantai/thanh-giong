class_name Enemy
extends RefCounted
## Quái (lớp nền dữ liệu, docs/07 §8). Chỉ số lấy từ hàng `assets/data/quai.json` (hoặc `assets/data/trum/<id>.json` với trùm) đã nhân theo phòng,
## độ khó, Tinh Anh (Spawner tính, xem `Spawner.make_enemy` / `make_boss`). Hành vi nằm ở danh sách `ai` (EnemyAI — luồng B).
## Trùm ghép mảnh: `chain` (Chain) — va chạm đạn/chạm thân/Hóa Rồng dùng các đốt thay cho (pos, radius); **một trùm = một mục tiêu**.

var uid: int = 0
var kind: String = ""
var row: Dictionary = {}           # hàng quai.json / trum/<id>.json gốc (chỉ đọc)
var pos: Vector2 = Vector2.ZERO    # trùm ghép mảnh: vị trí đầu chuỗi (World kéo chain theo pos nếu chain.auto_follow)
var vel: Vector2 = Vector2.ZERO    # vận tốc bước trước (view nội suy, bot dự đoán)
var facing: Vector2 = Vector2.DOWN
var radius: float = 6.0            # HB
var hp: float = 1.0
var hp_max: float = 1.0
var contact_damage: float = 0.0    # đã nhân phòng × độ khó × Tinh Anh
var bullet_damage: float = 0.0     # như trên
var speed: float = 0.0             # px/s (đã nhân Tinh Anh)
var flying: bool = false
var elite: bool = false            # Tinh Anh (02 §8): máu ×2,5, sát thương ×1,3, tốc ×1,1 (đã nhân), +viên đạn (AI đọc), +5 vỏ sò, +4 Long Khí
var minion: bool = false           # quái phụ / do trùm gọi: không Tinh Anh, không rơi vỏ sò; trùm chết thì tan
var boss: bool = false             # trùm phụ **và** trùm chương
var sub_boss: bool = false         # chỉ trùm phụ (phòng 10)
var alive: bool = true
var spawn_steps: int = 0           # số bước vòng sáng còn lại (0,6 s): không gây/nhận sát thương, không bị chọn
## Trễ đòn đầu (ngan_sach `hien_quai/tre_don_dau`, phòng 1..`tre_don_dau_den_phong`; Spawner.make_enemy đặt): số bước còn lại sau vòng
## sáng mà quái chưa được ra đòn — `tempo_mult()` = 0 nên mọi hồi đếm bằng AIKit.tempo_ticks đứng yên (không ngắm, không bắn, không
## báo trước); vẫn đi, chạm thân vẫn đau. World đếm lùi theo bước thật sau AI.
var first_attack_steps: int = 0
var contact_enabled: bool = true   # AI tắt khi cần (vd. chỉ gây chạm trong đòn húc đã báo)
var contact_attack: String = "cham"  # id đòn của chạm thân cho "Bị hạ bởi" (05 §4.8): AI đổi khi đang húc ("huc"), trả "cham" khi xong
var terrain_mult: float = 1.0      # hệ số tốc chạy theo ô đang đứng (lưới chậm 40%...) — World đặt mỗi bước trước AI (Props.enemy_speed_mult)
var targetable: bool = true        # AI tắt khi quái/trùm tạm biến mất (lặn, chui đất, bóng giả đang tan): không bị chọn, đạn đi xuyên
var anim: String = "idle"          # gợi ý cho view: idle / walk / windup / attack / stun
var vars: Dictionary = {}          # chỗ để AI giữ trạng thái nếu muốn — chỉ giá trị thuần (số, chuỗi, Vector2, mảng, từ điển), có trong băm
var ai: Array[EnemyAI] = []
var hit_flash_steps: int = 0       # chớp trắng sau khi trúng (view)
var group: int = 0                 # bầy (uid con đầu bầy; 0 = đơn lẻ): rơi vỏ sò một lần ở con cuối (02 §8)

# --- Trùm ---
var phase: int = 1                                         # pha hiện tại (1..); World đổi khi máu qua ngưỡng
var phase_thresholds: PackedFloat32Array = PackedFloat32Array()  # `nguong_pha` (tỉ lệ máu, giảm dần, vd. [0.66, 0.33])
var invuln_steps: int = 0          # không nhận sát thương (bất tử chuyển pha 1,5 s; AI tự đặt khi cần)
var chain: Chain = null            # trùm ghép mảnh (null = một thân tròn)
var last_hit_part: int = -1        # mảnh vừa trúng (AI đọc trong damage_factor/on_damaged); -1 = thân / không rõ
## Điểm yếu (02 §2.2: "điểm yếu đang mở luôn được ưu tiên nếu có đường bắn" — lõi Mộc Tinh khi phá giáp M4; miệng Ngư Tinh nằm ở mảnh chính
## nên không cần) — AI trùm (luồng B) đặt, tùy chọn. `weak_open` = đang mở: tự ngắm ưu tiên mảnh `weak_part` (chỉ số trong `chain`) khi có đường bắn.
var weak_open: bool = false
var weak_part: int = -1
## Máu không xuống dưới số này (0 = không kẹp) — phòng 0 hướng dẫn giữ Cá Kiếm sống tới khi người chơi né được một cú húc (05 §7.1 bước 3b).
var hp_floor: float = 0.0

# --- Trạng thái (02 §4.4, Status) ---
var slow: float = 0.0
var slow_steps: int = 0
var burn_coef: float = 0.0
var burn_steps: int = 0
var burn_tick: int = 0
var poison_coef: float = 0.0
var poison_steps: int = 0
var poison_tick: int = 0
var root_steps: int = 0
var root_cd_steps: int = 0
var stun_steps: int = 0


func is_active() -> bool:
	return alive and spawn_steps <= 0


## Được tự ngắm chọn / bị đạn trúng không (02 §2.2).
func is_targetable() -> bool:
	return alive and spawn_steps <= 0 and targetable and (chain == null or chain.any_enabled())


func is_stunned() -> bool:
	return stun_steps > 0


func is_rooted() -> bool:
	return root_steps > 0


## Hệ số tốc chạy cho AI: (1 − Chậm) × địa hình (lưới, nước nông — `terrain_mult`), 0 khi Trói/Choáng (02 §4.4).
func speed_mult() -> float:
	if stun_steps > 0 or root_steps > 0:
		return 0.0
	return (1.0 - slow) * terrain_mult


## Hệ số nhịp đánh cho AI (đếm hồi/ngắm/bắn): (1 − Chậm), 0 khi Choáng hoặc còn trễ đòn đầu (`first_attack_steps`). Trói vẫn bắn.
func tempo_mult() -> float:
	if stun_steps > 0 or first_attack_steps > 0:
		return 0.0
	return 1.0 - slow


## Điểm ngắm mặc định: thân / mảnh chính.
func aim_point() -> Vector2:
	if chain != null and chain.size() > 0:
		return chain.pos[chain.main_index]
	return pos


## Điểm ngắm từ `from` (02 §2.2): trùm ghép mảnh → mảnh chính nếu có đường bắn, không thì đốt gần nhất có đường bắn,
## không nữa thì mảnh chính. Quái thường: `pos`.
func aim_point_from(grid: Grid, from: Vector2) -> Vector2:
	if chain == null or chain.size() == 0:
		return pos
	if weak_open and weak_part >= 0 and weak_part < chain.size() and chain.enabled[weak_part] != 0 \
			and grid.line_of_sight(from, chain.pos[weak_part]):
		return chain.pos[weak_part]   # điểm yếu đang mở luôn được ưu tiên khi có đường bắn (02 §2.2)
	var main := chain.main_index
	if chain.enabled[main] != 0 and grid.line_of_sight(from, chain.pos[main]):
		return chain.pos[main]
	var best := -1
	var best_d := INF
	for i in chain.size():
		if chain.enabled[i] == 0 or i == main:
			continue
		var d := from.distance_squared_to(chain.pos[i])
		if d < best_d and grid.line_of_sight(from, chain.pos[i]):
			best_d = d
			best = i
	if best >= 0:
		return chain.pos[best]
	return chain.pos[main]


## Vòng tròn (p, r) chạm quái không: -1 = không; quái thường → 0; trùm ghép mảnh → chỉ số mảnh (gần p nhất).
func overlap(p: Vector2, r: float) -> int:
	if chain != null:
		return chain.overlap(p, r)
	var rr := r + radius
	return 0 if p.distance_squared_to(pos) <= rr * rr else -1


## Vị trí mảnh `part` (quái thường: pos).
func part_pos(part: int) -> Vector2:
	if chain != null and part >= 0 and part < chain.size():
		return chain.pos[part]
	return pos


## Hệ số V theo mảnh (đốt/đuôi ×0,5 — 02 §11). Quái thường: 1.
func part_factor(part: int) -> float:
	if chain != null and part >= 0 and part < chain.size():
		return chain.factor[part]
	return 1.0


## Di chuyển có va tường (bay: chỉ tường `#` chặn). Đang Trói/Choáng thì không dời (lưới an toàn; AI vẫn nên tự dừng).
func move(world: World, motion: Vector2) -> void:
	var old := pos
	if root_steps <= 0 and stun_steps <= 0:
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
		boss, sub_boss, alive, spawn_steps, first_attack_steps, contact_enabled, targetable, anim, World.canonical(vars), group, phase, phase_thresholds,
		invuln_steps, last_hit_part, slow, slow_steps, burn_coef, burn_steps, burn_tick, poison_coef, poison_steps, poison_tick,
		root_steps, root_cd_steps, stun_steps, chain.hash_parts() if chain != null else null, weak_open, weak_part, hp_floor]
