class_name Pickups
extends RefCounted
## Vật phẩm trên sàn (docs/02 §1.2, docs/04 §2.1) — M1 chỉ có vỏ sò (`kind = "vo_so"`). Mảng rời như BulletManager, không Node.
## Rơi ra khi hạ quái / sạch phòng / hạ trùm (World tính số gốc), nằm trên sàn; người chơi đi qua (bán kính nhặt) là nhặt.
## Sạch phòng: mọi vật phẩm **bay về người chơi** theo đường cong trong 0,6 s (`attract_all`), tới nơi là nhặt.
## Số gốc nhân hệ số chương × độ khó × (1 + stats.shell_pct) **lúc nhặt** (04 §2.1) — World làm ở `_tick_pickups`.
## View (luồng F) đọc `count`, `pos[i]`, `kind[i]`, `flying(i)`, `amount[i]` để vẽ.

const VO_SO := "vo_so"

var count: int = 0
var next_id: int = 1
var ids: PackedInt32Array = PackedInt32Array()
var kind: PackedStringArray = PackedStringArray()
var pos: PackedVector2Array = PackedVector2Array()
var start: PackedVector2Array = PackedVector2Array()    # chỗ bắt đầu bay
var amount: PackedInt32Array = PackedInt32Array()       # số gốc (trước hệ số)
var fly: PackedInt32Array = PackedInt32Array()          # -1 = nằm trên sàn; ≥ 0 = số bước đã bay
var fly_total: int = 36                                 # 0,6 s


## Thêm một vật phẩm. Trả id.
func spawn(p_kind: String, p: Vector2, p_amount: int) -> int:
	var id := next_id
	next_id += 1
	ids.append(id)
	kind.append(p_kind)
	pos.append(p)
	start.append(p)
	amount.append(p_amount)
	fly.append(-1)
	count += 1
	return id


func flying(i: int) -> bool:
	return fly[i] >= 0


## Mọi vật phẩm trên sàn bắt đầu bay về người chơi (sạch phòng). Trả số vật phẩm bắt đầu bay.
func attract_all(steps_total: int) -> int:
	fly_total = maxi(1, steps_total)
	var n := 0
	for i in count:
		if fly[i] < 0:
			fly[i] = 0
			start[i] = pos[i]
			n += 1
	return n


## Một bước: vật phẩm đang bay tiến theo đường cong bậc hai tới `target`; trả danh sách chỉ số tới nơi / được nhặt
## (người chơi trong `pick_radius`). World gỡ bằng `remove_at` (từ chỉ số lớn xuống).
func tick(target: Vector2, pick_radius: float) -> PackedInt32Array:
	var done := PackedInt32Array()
	var r2 := pick_radius * pick_radius
	for i in count:
		if fly[i] >= 0:
			fly[i] += 1
			var k := clampf(float(fly[i]) / float(fly_total), 0.0, 1.0)
			var a := start[i]
			var d := target - a
			var side := 1.0 if (ids[i] & 1) == 1 else -1.0
			var ctrl := a + d * 0.5 + Vector2(-d.y, d.x) * 0.25 * side
			pos[i] = a.lerp(ctrl, k).lerp(ctrl.lerp(target, k), k)
			if fly[i] >= fly_total:
				done.append(i)
		elif pos[i].distance_squared_to(target) <= r2:
			done.append(i)
	return done


func remove_at(i: int) -> void:
	ids.remove_at(i)
	kind.remove_at(i)
	pos.remove_at(i)
	start.remove_at(i)
	amount.remove_at(i)
	fly.remove_at(i)
	count -= 1


func clear() -> void:
	ids.clear()
	kind.clear()
	pos.clear()
	start.clear()
	amount.clear()
	fly.clear()
	count = 0


func hash_parts() -> Array:
	return [count, next_id, ids, kind, pos, start, amount, fly, fly_total]
