class_name Telegraph
extends RefCounted
## Báo trước đòn (docs/07 §8): dữ liệu mô phỏng — bot đọc được, view vẽ. World đếm lùi và xóa khi hết giờ
## hoặc khi chủ (quái) chết. Kiểu: vòng / vạch / quạt / dải.

const RING := "vong"   # tâm pos, bán kính radius
const LINE := "vach"   # từ pos theo dir dài length, rộng width
const FAN := "quat"    # từ pos theo dir, nửa góc angle (rad), dài length
const BAND := "dai"    # dải chữ nhật: pos là tâm, dir là trục dài, length × width

var uid: int = 0
var kind: String = RING
var pos: Vector2 = Vector2.ZERO
var dir: Vector2 = Vector2.UP
var radius: float = 0.0
var length: float = 0.0
var width: float = 0.0
var angle: float = 0.0
var time_total: float = 0.0
var time_left: float = 0.0
var owner_uid: int = 0
var damage: float = 0.0        # sát thương dự kiến (bot, kiểm luật đọc được 02 §5)
var soft: bool = false         # vạch mờ (vd. Tôm Binh ngắm) — chỉ để vẽ nhạt hơn


static func ring(p_pos: Vector2, p_radius: float, seconds: float, owner: int, dmg: float = 0.0) -> Telegraph:
	var t := new()
	t.kind = RING
	t.pos = p_pos
	t.radius = p_radius
	t.time_total = seconds
	t.time_left = seconds
	t.owner_uid = owner
	t.damage = dmg
	return t


static func line(p_pos: Vector2, p_dir: Vector2, p_length: float, p_width: float, seconds: float, owner: int, dmg: float = 0.0) -> Telegraph:
	var t := new()
	t.kind = LINE
	t.pos = p_pos
	t.dir = p_dir.normalized()
	t.length = p_length
	t.width = p_width
	t.time_total = seconds
	t.time_left = seconds
	t.owner_uid = owner
	t.damage = dmg
	return t


## Quạt: đỉnh `p_pos`, hướng `p_dir`, **nửa góc** `half_angle` (rad), bán kính `p_length` (`radius` = `length`; quạt đòn của quái/trùm dùng hàm này).
static func fan(p_pos: Vector2, p_dir: Vector2, half_angle: float, p_length: float, seconds: float, owner: int, dmg: float = 0.0) -> Telegraph:
	var t := new()
	t.kind = FAN
	t.pos = p_pos
	t.dir = p_dir.normalized() if p_dir.length_squared() > 0.0001 else Vector2.DOWN
	t.angle = half_angle
	t.length = p_length
	t.radius = p_length
	t.time_total = seconds
	t.time_left = seconds
	t.owner_uid = owner
	t.damage = dmg
	return t


## Dải chữ nhật: tâm `p_pos`, trục dài theo `p_dir`, dài `p_length` × rộng `p_width`.
static func band(p_pos: Vector2, p_dir: Vector2, p_length: float, p_width: float, seconds: float, owner: int, dmg: float = 0.0) -> Telegraph:
	var t := new()
	t.kind = BAND
	t.pos = p_pos
	t.dir = p_dir.normalized() if p_dir.length_squared() > 0.0001 else Vector2.RIGHT
	t.length = p_length
	t.width = p_width
	t.time_total = seconds
	t.time_left = seconds
	t.owner_uid = owner
	t.damage = dmg
	return t


## Tỉ lệ đã trôi 0..1 (view dùng cho độ đậm).
func progress() -> float:
	if time_total <= 0.0:
		return 1.0
	return clampf(1.0 - time_left / time_total, 0.0, 1.0)


## Điểm `p` có nằm trong vùng báo trước (nới thêm `margin` px — vd. hitbox người chơi) không. Dùng cho chỗ đáp sau Hóa Rồng (LongKhi),
## bot / kiểm thử. Vòng: khoảng cách tới tâm; vạch: hình chữ nhật từ `pos` theo `dir` dài `length` rộng `width`; quạt: trong bán kính và
## trong nửa góc (nới theo `margin`); dải: chữ nhật tâm `pos`.
func contains(p: Vector2, margin: float = 0.0) -> bool:
	match kind:
		RING:
			return p.distance_squared_to(pos) <= (radius + margin) * (radius + margin)
		LINE:
			var d := p - pos
			var along := d.dot(dir)
			var side := absf(d.dot(dir.orthogonal()))
			return along >= -margin and along <= length + margin and side <= width * 0.5 + margin
		FAN:
			var d := p - pos
			var dist := d.length()
			var reach := maxf(radius, length)
			if dist > reach + margin:
				return false
			if dist <= margin:
				return true
			var ang := absf(dir.angle_to(d))
			return ang <= angle + asin(clampf(margin / dist, 0.0, 1.0))
		BAND:
			var d := p - pos
			return absf(d.dot(dir)) <= length * 0.5 + margin and absf(d.dot(dir.orthogonal())) <= width * 0.5 + margin
	return false


func hash_parts() -> Array:
	return [uid, kind, pos, dir, radius, length, width, angle, time_left, owner_uid]
