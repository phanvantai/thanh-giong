class_name BulletManager
extends RefCounted
## Đạn dạng mảng cấu trúc rời (docs/07 §8): không Node, không Area2D. Đạn sống nằm liền ở [0, count);
## xóa bằng cách đổi chỗ với viên cuối (thứ tự vẫn tất định). Lớp view (luồng F) đọc `pos`, `kind`, `radius`, `count`
## để cập nhật MultiMesh mỗi khung — không gọi hàm nào làm đổi trạng thái.
## World làm va chạm (cần người chơi/quái); lớp này chỉ giữ dữ liệu, di chuyển và tường.

## Cờ (bit) trong `flags`.
const F_NEAR := 1        # đạn địch đang trong vùng "Né!" quanh người chơi
const F_NEAR_DONE := 2   # đã tính "Né!" (hoặc đã trúng) — không tính lại
const F_HOMING := 4      # đạn lái (Long Châu, lửa cáo) — M2+ (chưa lái trong lõi)
const F_BOUNCE := 8      # đạn ta nảy tường (`bounces` > 0) — World bật khi spawn có bounces
## Rìu Xéo (02 §6, §14; World `_steer_axes` / `_collide_player_bullets`): bit 4 = viên là rìu (bay ra rồi về tay, xuyên mọi quái, mỗi quái
## tối đa 1 lần mỗi lượt đi / về — `hit_lists` xóa lúc quay đầu), bit 10 = đang bay về, bit 11 = đang nảy sang quái khác (cấp 5; uid đích ở
## `owner`), bit 12 = đã nảy (một lần mỗi viên). Chỉ viên của vũ khí Rìu mang các bit này.
const F_AXE := 16
const F_AXE_BACK := 1 << 10
const F_AXE_HOP := 1 << 11
const F_AXE_HOPPED := 1 << 12
## Lông Vũ / Áo Lông Tiên (1.1 Âu Cơ, LongKhi.fire_feathers / steer_feathers): lông tự tìm mục tiêu (`owner` = uid đích), `damage` = hệ số
## × ATK (World._collide_player_bullets gọi `damage_enemy_other`, không nhân W, không chí mạng). Chỉ lượt Âu Cơ có viên mang bit này.
const F_LONG_VU := 1 << 13
## Bit 4 dùng cho Rìu (trên); **bit 5–8 dành cho luồng C** (SkillEffects: F_XUYEN_GIAP = 1 << 5, F_SAT_NUNG = 1 << 6, F_LIEN_XA = 1 << 7) —
## đọc lại ở `Damage.Hit.flags` (World chép cờ viên đạn vào đòn).

var capacity: int = 0
var count: int = 0
var next_id: int = 1

var pos: PackedVector2Array = PackedVector2Array()
var vel: PackedVector2Array = PackedVector2Array()
var radius: PackedFloat32Array = PackedFloat32Array()
## Hệ số / sát thương dùng float64 (M1): float32 làm 13 × 0,5 thành 6,4999… → làm tròn sai (02 §11 "làm tròn").
var damage: PackedFloat64Array = PackedFloat64Array()  # đạn địch: sát thương trước giảm; đạn ta: hệ số W×K
var age: PackedFloat32Array = PackedFloat32Array()
var flags: PackedInt32Array = PackedInt32Array()
var kind: PackedInt32Array = PackedInt32Array()        # loại hình/màu cho view (đạn địch 0 = loại A hồng, 1 = loại B xanh chanh)
var pierce: PackedInt32Array = PackedInt32Array()      # số lần xuyên còn lại
var ids: PackedInt32Array = PackedInt32Array()         # id viên (duy nhất trong phòng)
var hit_lists: Array[PackedInt32Array] = []            # tập `da_trung` (uid thực thể đã trúng; trùm ghép mảnh = một uid)
var owner: PackedInt32Array = PackedInt32Array()       # đạn địch: uid quái bắn (0 = không rõ) — "Bị hạ bởi" (05 §4.8)
var tag: PackedInt32Array = PackedInt32Array()         # đạn địch: chỉ số id đòn trong World.attack_ids (0 = không ghi)
var bounces: PackedInt32Array = PackedInt32Array()     # đạn ta: số lần nảy tường còn lại (Nảy Tường)
var bounce_k: PackedFloat64Array = PackedFloat64Array()   # hệ số sát thương mỗi lần nảy (×0,9)
var pierce_k: PackedFloat64Array = PackedFloat64Array()   # hệ số sát thương mỗi lần xuyên (Xuyên Giáp ×0,7; mặc định 1)
var pierce_min: PackedFloat64Array = PackedFloat64Array() # sàn hệ số so với lúc bắn (Xuyên Giáp 0,4)
var base_damage: PackedFloat64Array = PackedFloat64Array()  # `damage` lúc bắn (để tính sàn)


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
	owner.resize(cap)
	tag.resize(cap)
	bounces.resize(cap)
	bounce_k.resize(cap)
	pierce_k.resize(cap)
	pierce_min.resize(cap)
	base_damage.resize(cap)
	hit_lists.resize(cap)
	for i in cap:
		hit_lists[i] = PackedInt32Array()


## Thêm một viên. Trả chỉ số ô, hoặc -1 nếu đã đầy (đạn mới bị bỏ).
func spawn(p: Vector2, v: Vector2, r: float, dmg: float, kind_id: int = 0, pierce_count: int = 0, flag_bits: int = 0,
		owner_uid: int = 0, tag_id: int = 0) -> int:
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
	owner[i] = owner_uid
	tag[i] = tag_id
	bounces[i] = 0
	bounce_k[i] = 1.0
	pierce_k[i] = 1.0
	pierce_min[i] = 0.0
	base_damage[i] = dmg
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
		owner[i] = owner[last]
		tag[i] = tag[last]
		bounces[i] = bounces[last]
		bounce_k[i] = bounce_k[last]
		pierce_k[i] = pierce_k[last]
		pierce_min[i] = pierce_min[last]
		base_damage[i] = base_damage[last]
		hit_lists[i] = hit_lists[last]
	hit_lists[last] = PackedInt32Array()
	count = last


func clear() -> void:
	for i in count:
		hit_lists[i] = PackedInt32Array()
	count = 0


## Di chuyển mọi viên một bước (đạn thẳng; nảy tường do World xử lý lúc va tường; đạn lái M2+).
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
		hit_lists.slice(0, count), owner.slice(0, count), tag.slice(0, count), bounces.slice(0, count), bounce_k.slice(0, count),
		pierce_k.slice(0, count), pierce_min.slice(0, count), base_damage.slice(0, count)]
