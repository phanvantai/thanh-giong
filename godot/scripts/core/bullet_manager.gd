class_name BulletManager
extends RefCounted
## Đạn dạng mảng cấu trúc rời (docs/07 §8): không Node, không Area2D. Đạn sống nằm liền ở [0, count);
## xóa bằng cách đổi chỗ với viên cuối (thứ tự vẫn tất định). Lớp view (luồng F) đọc `pos`, `kind`, `radius`, `count`
## để cập nhật MultiMesh mỗi khung — không gọi hàm nào làm đổi trạng thái.
## World làm va chạm (cần người chơi/quái); lớp này chỉ giữ dữ liệu, di chuyển và tường.

## Cờ (bit) trong `flags`.
const F_NEAR := 1        # đạn địch đang trong vùng "Né!" quanh người chơi
const F_NEAR_DONE := 2   # đã tính "Né!" (hoặc đã trúng) — không tính lại
const F_HOMING := 4      # đạn lái (Long Châu, lửa cáo) — M1
const F_BOUNCE := 8      # còn lượt nảy tường — M1

var capacity: int = 0
var count: int = 0
var next_id: int = 1

var pos: PackedVector2Array = PackedVector2Array()
var vel: PackedVector2Array = PackedVector2Array()
var radius: PackedFloat32Array = PackedFloat32Array()
var damage: PackedFloat32Array = PackedFloat32Array()  # đạn địch: sát thương trước giảm; đạn ta: hệ số W×K
var age: PackedFloat32Array = PackedFloat32Array()
var flags: PackedInt32Array = PackedInt32Array()
var kind: PackedInt32Array = PackedInt32Array()        # loại hình/màu cho view (đạn địch 0 = loại A hồng, 1 = loại B xanh chanh)
var pierce: PackedInt32Array = PackedInt32Array()      # số lần xuyên còn lại
var ids: PackedInt32Array = PackedInt32Array()         # id viên (duy nhất trong phòng)
var hit_lists: Array[PackedInt32Array] = []            # tập `da_trung` (uid thực thể đã trúng)


func _init(cap: int = 256) -> void:
	capacity = cap
	pos.resize(cap)
	vel.resize(cap)
	radius.resize(cap)
	damage.resize(cap)
	age.resize(cap)
	flags.resize(cap)
	kind.resize(cap)
	pierce.resize(cap)
	ids.resize(cap)
	hit_lists.resize(cap)
	for i in cap:
		hit_lists[i] = PackedInt32Array()


## Thêm một viên. Trả chỉ số ô, hoặc -1 nếu đã đầy (đạn mới bị bỏ).
func spawn(p: Vector2, v: Vector2, r: float, dmg: float, kind_id: int = 0, pierce_count: int = 0, flag_bits: int = 0) -> int:
	if count >= capacity:
		return -1
	var i := count
	pos[i] = p
	vel[i] = v
	radius[i] = r
	damage[i] = dmg
	age[i] = 0.0
	flags[i] = flag_bits
	kind[i] = kind_id
	pierce[i] = pierce_count
	ids[i] = next_id
	next_id += 1
	hit_lists[i] = PackedInt32Array()
	count += 1
	return i


## Xóa viên i (đổi chỗ với viên cuối).
func remove_at(i: int) -> void:
	var last := count - 1
	if i != last:
		pos[i] = pos[last]
		vel[i] = vel[last]
		radius[i] = radius[last]
		damage[i] = damage[last]
		age[i] = age[last]
		flags[i] = flags[last]
		kind[i] = kind[last]
		pierce[i] = pierce[last]
		ids[i] = ids[last]
		hit_lists[i] = hit_lists[last]
	hit_lists[last] = PackedInt32Array()
	count = last


func clear() -> void:
	for i in count:
		hit_lists[i] = PackedInt32Array()
	count = 0


## Di chuyển mọi viên một bước (đạn thẳng; đạn lái/nảy thêm ở M1).
func advance(dt: float) -> void:
	for i in count:
		pos[i] += vel[i] * dt
		age[i] += dt


func has_hit(i: int, uid: int) -> bool:
	return hit_lists[i].has(uid)


func add_hit(i: int, uid: int) -> void:
	var l := hit_lists[i]
	l.append(uid)
	hit_lists[i] = l


## Dữ liệu cho băm trạng thái (mọi mảng ảnh hưởng luật, kể cả tập `da_trung` quyết định xuyên/trúng lại).
func hash_parts() -> Array:
	return [count, next_id, pos.slice(0, count), vel.slice(0, count), radius.slice(0, count), damage.slice(0, count),
		age.slice(0, count), flags.slice(0, count), kind.slice(0, count), pierce.slice(0, count), ids.slice(0, count),
		hit_lists.slice(0, count)]
