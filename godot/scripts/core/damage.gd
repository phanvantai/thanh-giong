class_name Damage
extends RefCounted
## Công thức sát thương thuần theo docs/02 §11. Không trạng thái; mọi hệ số do nơi gọi đưa vào (lấy từ data/).
## Quy ước: phần trăm cùng nhóm cộng (Σ%), khác nhóm nhân. Kết quả làm tròn, tối thiểu 1.


## Một lần gây sát thương (cho sự kiện và số nổi).
class Hit:
	extends RefCounted
	var amount: int = 0          # sát thương cuối (đã làm tròn) — số nổi trên màn
	var dealt: int = 0           # máu quái thật sự mất (sau kẹp ngưỡng pha trùm, không tính phần thừa khi chết); 0 với người chơi
	var raw: float = 0.0         # trước làm tròn
	var crit: bool = false
	var source: String = ""      # "dan", "cham:<kind>", "gai", "hoa_rong", "song_rong", "chay", "doc", id kỹ năng...
	var target_uid: int = 0      # 0 = người chơi
	var pos: Vector2 = Vector2.ZERO
	var blocked: bool = false    # khiên chặn trọn (SkillEffects.on_damaged đặt)
	var dodged: bool = false     # Thủy Độn (SkillEffects.on_damaged đặt)
	var part: int = -1           # mảnh trúng của trùm ghép mảnh (Enemy.overlap); -1 = không rõ / người chơi
	var flags: int = 0           # cờ viên đạn ta gây đòn này (BulletManager.flags; bit 5–7 của luồng C); 0 = không phải đạn

	func _to_string() -> String:
		return "Hit(%d%s, %s)" % [amount, " crit" if crit else "", source]


## Làm tròn, tối thiểu 1.
static func finalize(raw: float) -> int:
	return maxi(1, roundi(raw))


## ATK = (cong_goc + cong_phang) × (1 + Σ%công) × (1 + he_so_cap × (cấp − 1))
static func attack(base_atk: float, flat: float, pct_sum: float, weapon_level: int, per_level: float) -> float:
	return (base_atk + flat) * (1.0 + pct_sum) * (1.0 + per_level * float(weapon_level - 1))


## Hệ số chí mạng C: (st_chi_mang_goc + Σ%st_chí_mạng) nếu chí mạng, ngược lại 1.
static func crit_factor(crit: bool, base_mult: float, bonus_sum: float) -> float:
	return base_mult + bonus_sum if crit else 1.0


## Một tia đạn của người chơi: ST = ATK × W × K × C × M × V (M = 1 + Σ%theo mục tiêu).
static func weapon_hit_raw(atk: float, w: float, k: float, c: float, m_sum: float, v: float) -> float:
	return atk * w * k * c * (1.0 + m_sum) * v


## Đòn không phải vũ khí (Hóa Rồng, hộ vệ, vùng): ATK × hệ_số × C × T × M × V (C = 1 nếu không chí mạng được).
static func other_hit_raw(atk: float, coef: float, c: float, t: float, m_sum: float, v: float) -> float:
	return atk * coef * c * t * (1.0 + m_sum) * v


## Địch đánh người chơi: st × D × E × (1 − min(trần, Σ%giảm)) → làm tròn, tối thiểu 1.
## `st` là sát thương quái đã nhân theo phòng; D = độ khó; E = 1,3 nếu Tinh Anh.
static func to_player(st: float, d: float, e: float, reduce_sum: float, reduce_cap: float) -> int:
	return finalize(st * d * e * (1.0 - minf(reduce_cap, reduce_sum)))


## Máu / sát thương quái theo chỉ số phòng r (02 §8).
static func enemy_hp_at(base_hp: float, room: int, per_room: float) -> float:
	return base_hp * (1.0 + per_room * float(room - 1))


static func enemy_damage_at(base_dmg: float, room: int, per_room: float) -> float:
	return base_dmg * (1.0 + per_room * float(room - 1))


## Rút chí mạng trên luồng RNG `combat`.
static func roll_crit(rng: RandomNumberGenerator, chance: float) -> bool:
	return rng.randf() < chance
