class_name InputFrame
extends RefCounted
## Điều khiển trong trận của một bước mô phỏng (docs/07 §7): `move` (độ dài 0–1) + `ultimate` (chạm đúp / Space).
## `move` được lượng tử hóa về bội của 1/256 ngay khi tạo → ghi phát lại bằng số nguyên, phát lại bit-đúng.

const QUANT: int = 256

var move: Vector2 = Vector2.ZERO
var ultimate: bool = false


func _init(m: Vector2 = Vector2.ZERO, ult: bool = false) -> void:
	var v := m
	if v.length_squared() > 1.0:
		v = v.normalized()
	move = Vector2(roundi(v.x * QUANT), roundi(v.y * QUANT)) / float(QUANT)
	ultimate = ult


static func from_ints(mx: int, my: int, ult: bool) -> InputFrame:
	var f := new()
	f.move = Vector2(mx, my) / float(QUANT)
	f.ultimate = ult
	return f


## [mx, my, ult] số nguyên — dạng ghi trong bản phát lại.
func to_ints() -> Array:
	return [roundi(move.x * QUANT), roundi(move.y * QUANT), 1 if ultimate else 0]


func is_idle() -> bool:
	return move == Vector2.ZERO and not ultimate
