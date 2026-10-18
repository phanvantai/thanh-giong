class_name Events
extends RefCounted
## Hợp đồng sự kiện mô phỏng (docs/07 §3.1) — luồng A giữ. Mỗi sự kiện là một Dictionary có khóa "type" (một hằng dưới)
## cộng các trường liệt kê ở chú thích. `World.step()` trả mảng sự kiện của bước đó (cộng sự kiện sinh bởi
## `World.apply_decision()` kể từ bước trước). View/UI/âm thanh chỉ đọc sự kiện + trạng thái, không sửa World.
## Thêm loại sự kiện: thêm hằng ở đây + dòng trong godot/API.md.

# --- Phòng, lượt ---
const ROOM_STARTED := "room_started"          # room: int, map_id: String, room_type: String
const WAVE_SPAWNED := "wave_spawned"          # wave: int (1/2), count: int
const ROOM_CLEARED := "room_cleared"          # room: int
const DOOR_OPENED := "door_opened"            # cells: Array[Vector2i]
const ROOM_EXITED := "room_exited"            # room: int
const RUN_ENDED := "run_ended"                # result: "thang" | "thua" | "bo", room: int
const DECISION_NEEDED := "decision_needed"    # kind: String, options: Variant (vd. card → PackedStringArray id thẻ)
const DECISION_APPLIED := "decision_applied"  # kind: String, value: Variant
const SKILL_TAKEN := "skill_taken"            # id: String, stacks: int

# --- Người chơi ---
const ATTACK_WINDUP := "attack_windup"        # target: int (uid quái), dir: Vector2
const ATTACK_CANCELLED := "attack_cancelled"  # reason: "move" (di chuyển trong lúc ra tay) | "no_target" (mục tiêu chết, không còn quái để chọn)
const ATTACK_FIRED := "attack_fired"          # count: int (số tia), dir: Vector2
const PLAYER_HIT := "player_hit"              # amount: int, source: String ("dan" | "cham" | "gai" | id đòn), pos: Vector2, hp: int
const PLAYER_HEALED := "player_healed"        # amount: int, hp: int
const PLAYER_DIED := "player_died"            # source: String
const PLAYER_REVIVED := "player_revived"      # how: "ad" | "gem" | "long_mach" (RunController ghi lại bản lưu đầu phòng)
const NEAR_MISS := "near_miss"                # pos: Vector2 (vị trí viên đạn)
const LONG_KHI_FULL := "long_khi_full"
const ULTIMATE_DENIED := "ultimate_denied"    # (chạm đúp khi Long Khí chưa đầy → UI rung thanh 0,15 s)
const DRAGON_STARTED := "dragon_started"
const DRAGON_ENDED := "dragon_ended"

# --- Quái ---
const ENEMY_SPAWN_STARTED := "enemy_spawn_started"  # uid: int, kind: String, pos: Vector2, elite: bool (vòng sáng 0,6 s)
const ENEMY_SPAWNED := "enemy_spawned"              # uid: int (hết vòng sáng, bắt đầu đánh/nhận đòn)
const ENEMY_HIT := "enemy_hit"                      # uid: int, amount: int, crit: bool, pos: Vector2, source: String
const ENEMY_KILLED := "enemy_killed"                # uid: int, kind: String, pos: Vector2, elite: bool, boss: bool
const ENEMY_DASH := "enemy_dash"                    # uid: int, kind: String (bắt đầu húc — Cá Kiếm; AI phát, M1)
const BOSS_ROAR := "boss_roar"                      # uid: int (đòn có tiếng gầm; AI trùm phát, M1)
const TELEGRAPH_STARTED := "telegraph_started"      # uid: int (telegraph), kind: String, owner: int
const PHASE_CHANGED := "phase_changed"              # uid: int, phase: int (trùm, M1+)

# --- Đạn, vật phẩm ---
const BULLET_SPAWNED := "bullet_spawned"      # side: "enemy" | "player", count: int (gộp theo loạt)
const BULLET_BLOCKED := "bullet_blocked"      # side: String, pos: Vector2 (đạn chạm tường — hướng dẫn "đứng sau đá")
const BULLETS_CLEARED := "bullets_cleared"    # side: String, count: int
const PICKUP_COLLECTED := "pickup_collected"  # kind: String, amount: int (M1+)


static func make(type: String, fields: Dictionary = {}) -> Dictionary:
	var e := {"type": type}
	e.merge(fields)
	return e
