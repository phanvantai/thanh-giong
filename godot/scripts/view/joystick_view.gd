class_name JoystickView
extends Node2D
## Cần điều khiển nổi (docs/02 §2.1, 05 §3): vòng gốc bán kính R (`draw_arc`) + núm `ui/num_can.png`, alpha 0,45, chỉ hiện khi
## đang chạm. Đọc `JoystickLogic` của nguồn đang lái: `rc.override_source.joystick` (ScriptInput — kịch bản chạm cũng thấy cần
## trên ảnh chụp) hoặc `rc.touch.joystick` (chạm thật). Tọa độ px logic màn hình (đặt trong CanvasLayer, không rung theo màn).

const ALPHA := 0.45
const KNOB := "res://assets/ui/num_can.png"

var rc: RunController
var hidden_by_setting: bool = false   # Cài đặt › Ẩn cần (05 §5)
var _knob_tex: Texture2D


func _ready() -> void:
	_knob_tex = load(KNOB) as Texture2D


func _process(_delta: float) -> void:
	queue_redraw()


func current_joystick() -> JoystickLogic:
	if rc == null:
		return null
	if rc.override_source is ScriptInput:
		return (rc.override_source as ScriptInput).joystick
	if rc.touch != null:
		return rc.touch.joystick
	return null


func _draw() -> void:
	if hidden_by_setting:
		return
	var j := current_joystick()
	if j == null or not j.is_active():
		return
	var o := j.origin.round()
	draw_circle(o, j.radius, Color(UiKit.C_DEN, ALPHA * 0.35))
	draw_arc(o, j.radius, 0.0, TAU, 40, Color(UiKit.C_TRANG_NGA, ALPHA), 1.0)
	var k := j.knob
	if k.distance_to(j.origin) > j.radius:
		k = j.origin + (k - j.origin).normalized() * j.radius
	k = k.round()
	if _knob_tex != null:
		var sz := _knob_tex.get_size()
		draw_texture(_knob_tex, (k - sz / 2.0).round(), Color(1, 1, 1, ALPHA))
	else:
		draw_circle(k, 5.0, Color(UiKit.C_TRANG_NGA, ALPHA))
