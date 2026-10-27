class_name TouchInput
extends InputSource
## Chạm thật (và chuột giả chạm trên Mac, `emulate_touch_from_mouse`). RunController chuyển InputEvent từ `_input`
## vào `handle_event()`. Vị trí sự kiện trong viewport đã là px logic (stretch canvas_items).
## Vùng nhận chạm: toàn màn trừ dải HUD trên (40 px + đệm vùng an toàn, 05 §3) và các ô loại trừ (nút ≡).

var joystick: JoystickLogic
var hud_top: float = 40.0
var _hud_base: float = 40.0
var excluded_rects: Array[Rect2] = []
var current_step: int = 0              # RunController cập nhật trước khi chuyển sự kiện
var _ignored: Dictionary = {}          # id ngón đặt xuống trong vùng loại trừ


func _init(cfg: Dictionary = {}) -> void:
	joystick = JoystickLogic.new(cfg)
	_hud_base = float(cfg.get("hud_tren", _hud_base))
	hud_top = _hud_base


## Đặt đệm vùng an toàn trên (px logic) — dải HUD = hud_tren + đệm.
func set_safe_top(px: float) -> void:
	hud_top = _hud_base + px


## Chép bộ lọc vùng nhận chạm (dải HUD + đệm an toàn, ô loại trừ — dùng chung mảng) từ một TouchInput khác.
## RunController gọi mỗi bước cho ScriptInput để kịch bản chạm bị lọc y như chạm thật.
func copy_filter_from(other: TouchInput) -> void:
	if other == null or other == self:
		return
	_hud_base = other._hud_base
	hud_top = other.hud_top
	excluded_rects = other.excluded_rects


## Điểm (px logic) có nằm ngoài vùng nhận chạm không (02 §2.1, 05 §3).
func is_excluded(p: Vector2) -> bool:
	return _excluded(p)


func _excluded(p: Vector2) -> bool:
	if p.y < hud_top:
		return true
	for r in excluded_rects:
		if r.has_point(p):
			return true
	return false


## Trả true nếu sự kiện được dùng cho cần điều khiển.
func handle_event(ev: InputEvent) -> bool:
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		if t.pressed:
			if _excluded(t.position):
				_ignored[t.index] = true
				return false
			joystick.touch_down(t.index, t.position, current_step)
			return true
		if _ignored.has(t.index):
			_ignored.erase(t.index)
			return false
		joystick.touch_up(t.index, t.position, current_step)
		return true
	if ev is InputEventScreenDrag:
		var dr := ev as InputEventScreenDrag
		if _ignored.has(dr.index):
			return false
		joystick.touch_move(dr.index, dr.position, current_step)
		return true
	return false


func next_frame(_world: World) -> InputFrame:
	return joystick.make_frame()


## Cho view vẽ cần: gốc, núm, đang chạm.
func is_touching() -> bool:
	return joystick.is_active()
