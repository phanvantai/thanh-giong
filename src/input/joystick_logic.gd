class_name JoystickLogic
extends RefCounted
## Cần điều khiển nổi + nhận diện chạm đúp, thuần và test được (docs/02 §2.1, §2.3; docs/07 §7).
## Nhận sự kiện chạm thô (down/move/up, vị trí px logic, thời điểm = số bước mô phỏng) → vector di chuyển + cờ chạm đúp.
## TouchInput (chạm thật) và ScriptInput (kịch bản chạm) đẩy vào CÙNG lớp này.
##
## Luật chạm đúp:
##   1. Mỗi cú gõ: giữ ≤ go_giu_toi_da (150 ms) và xê dịch ≤ go_xe_dich_toi_da (6 px) so với chỗ đặt ngón.
##   2. Cú thứ hai chạm xuống trong dup_cach_toi_da (250 ms) sau khi cú thứ nhất nhấc lên, cách chỗ cú thứ nhất ≤ 24 px.
##   3. Từ lúc cú thứ nhất nhấc tới lúc cú thứ hai nhấc, cần không lần nào ra khỏi vùng chết (tức cú thứ hai không tạo di chuyển).
## Cờ chạm đúp bật ở lúc cú thứ hai nhấc lên; World tự bỏ qua nếu Long Khí chưa đầy.

const STEPS_PER_SECOND: float = 60.0

# Thông số (assets/data/nguoi_choi.json › can_dieu_khien)
var radius: float = 28.0
var dead_zone: float = 3.0
var full_speed_at: float = 0.6
var tap_max_hold: float = 0.15
var tap_max_move: float = 6.0
var double_max_gap: float = 0.25
var double_max_dist: float = 24.0

# Ngón điều khiển hiện tại
var active_id: int = -1
var origin: Vector2 = Vector2.ZERO   # gốc cần (trượt theo ngón khi kéo quá R)
var knob: Vector2 = Vector2.ZERO     # vị trí ngón
var _down_step: int = 0
var _down_pos: Vector2 = Vector2.ZERO
var _max_disp: float = 0.0

# Theo dõi chạm đúp
var _has_first_tap: bool = false
var _first_tap_up_step: int = 0
var _first_tap_pos: Vector2 = Vector2.ZERO
var _moved_since_tap: bool = false
var _double_tap: bool = false

var double_tap_count: int = 0        # số lần nhận chạm đúp (kiểm thử)


func _init(cfg: Dictionary = {}) -> void:
	configure(cfg)


func configure(cfg: Dictionary) -> void:
	radius = float(cfg.get("ban_kinh", radius))
	dead_zone = float(cfg.get("vung_chet", dead_zone))
	full_speed_at = float(cfg.get("toc_toi_da_o", full_speed_at))
	tap_max_hold = float(cfg.get("go_giu_toi_da", tap_max_hold))
	tap_max_move = float(cfg.get("go_xe_dich_toi_da", tap_max_move))
	double_max_gap = float(cfg.get("dup_cach_toi_da", double_max_gap))
	double_max_dist = float(cfg.get("dup_khoang_cach_toi_da", double_max_dist))


## Bán kính chỉnh trong Cài đặt (24–40).
func set_radius(r: float) -> void:
	radius = r


func is_active() -> bool:
	return active_id >= 0


func touch_down(id: int, p: Vector2, step: int) -> void:
	if active_id >= 0:
		return  # chỉ ngón đầu tiên điều khiển
	active_id = id
	origin = p
	knob = p
	_down_step = step
	_down_pos = p
	_max_disp = 0.0


func touch_move(id: int, p: Vector2, _step: int) -> void:
	if id != active_id:
		return
	knob = p
	_max_disp = maxf(_max_disp, p.distance_to(_down_pos))
	var d := knob - origin
	var dl := d.length()
	if dl > radius:
		origin = knob - d / dl * radius
		dl = radius
	if dl > dead_zone:
		_moved_since_tap = true


func touch_up(id: int, p: Vector2, step: int) -> void:
	if id != active_id:
		return
	touch_move(id, p, step)
	active_id = -1
	var hold := float(step - _down_step) / STEPS_PER_SECOND
	var is_tap := hold <= tap_max_hold + 0.0001 and _max_disp <= tap_max_move
	if not is_tap:
		_has_first_tap = false
		return
	if _has_first_tap:
		var gap := float(_down_step - _first_tap_up_step) / STEPS_PER_SECOND
		if gap <= double_max_gap + 0.0001 and _down_pos.distance_to(_first_tap_pos) <= double_max_dist and not _moved_since_tap:
			_double_tap = true
			double_tap_count += 1
			_has_first_tap = false
			return
	# Cú này thành cú thứ nhất của một chạm đúp mới.
	_has_first_tap = true
	_first_tap_up_step = step
	_first_tap_pos = _down_pos
	_moved_since_tap = false


## Hủy ngón đang giữ (mất focus, mở tạm dừng).
func cancel() -> void:
	active_id = -1
	_has_first_tap = false


## Vector di chuyển: hệ_số = clamp((d − vùng_chết) / (0,6R − vùng_chết), 0, 1) theo hướng gốc → núm.
func move_vector() -> Vector2:
	if active_id < 0:
		return Vector2.ZERO
	var d := knob - origin
	var dl := d.length()
	if dl <= dead_zone:
		return Vector2.ZERO
	var denom := maxf(0.001, full_speed_at * radius - dead_zone)
	var k := clampf((dl - dead_zone) / denom, 0.0, 1.0)
	return d / dl * k


## Lấy và xóa cờ chạm đúp.
func consume_double_tap() -> bool:
	var v := _double_tap
	_double_tap = false
	return v


## InputFrame của bước này (lấy luôn cờ chạm đúp).
func make_frame() -> InputFrame:
	return InputFrame.new(move_vector(), consume_double_tap())
