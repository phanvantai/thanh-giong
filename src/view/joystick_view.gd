class_name JoystickView
extends Node2D
## Cần điều khiển nổi (docs/02 §2.1, 05 §3): vòng gốc bán kính R (nét mực đứt trên lót điệp, không tô lòng) + núm giấy điệp đặc viền mực (`draw_knob`,
## GĐMT lượt 1 T5), chỉ hiện khi đang chạm. Đọc `JoystickLogic` của nguồn đang lái: `rc.override_source.joystick` (ScriptInput — kịch bản chạm cũng thấy cần
## trên ảnh chụp) hoặc `rc.touch.joystick` (chạm thật). Tọa độ px logic màn hình (đặt trong CanvasLayer, không rung theo màn).

const ALPHA := 0.45                # (cũ) núm ảnh ui/num_can.png — chỉ còn dùng làm dự phòng
const KNOB_R := 6.5                # núm giấy điệp viền mực (GĐMT lượt 1 T5: bỏ núm xám bán trong suốt)
const KNOB_INK := 1.5
const KNOB := "res://assets/ui/num_can.png"

var rc: RunController
var hidden_by_setting: bool = false   # Cài đặt › Ẩn cần (05 §5)
var _knob_tex: Texture2D


func _ready() -> void:
	_knob_tex = load(KNOB) as Texture2D


func _process(_delta: float) -> void:
	queue_redraw()


const DASHES := 20
const DASH_FILL := 0.62            # phần nét trên mỗi đoạn (còn lại là khe)


## Vòng nét đứt quanh `o`: DASHES nét mực dày 2 px (alpha 0,7) trên lót điệp 3,5 px (alpha 0,35) — tứ giác bằng draw_primitive (gom lô).
static func draw_ring_dashes(c: CanvasItem, o: Vector2, r: float) -> void:
	for pass_i in 2:
		var half := 1.75 if pass_i == 0 else 1.0
		var col := Color(UiKit.TRANG, 0.35) if pass_i == 0 else Color(UiKit.MUC, 0.85)
		var cols := PackedColorArray([col, col, col, col])
		for i in DASHES:
			var a0 := TAU * float(i) / float(DASHES)
			var a1 := a0 + TAU / float(DASHES) * DASH_FILL
			var d0 := Vector2.RIGHT.rotated(a0)
			var d1 := Vector2.RIGHT.rotated(a1)
			c.draw_primitive(PackedVector2Array([o + d0 * (r - half), o + d1 * (r - half), o + d1 * (r + half), o + d0 * (r + half)]),
				cols, PackedVector2Array())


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
	var o := j.origin
	# GĐMT lượt 1 T8: bỏ đĩa xám trong suốt (kiểu web) — vòng gốc là nét mực ĐỨT in trên lót điệp mảnh, không tô lòng.
	draw_ring_dashes(self, o, j.radius)
	var k := j.knob
	if k.distance_to(j.origin) > j.radius:
		k = j.origin + (k - j.origin).normalized() * j.radius
	draw_knob(self, k)


## Núm: đĩa giấy điệp ĐẶC (không trong suốt) + vành mực + chấm mực giữa như núm in ván — đọc được trên cát, nước chàm lẫn mực.
static func draw_knob(c: CanvasItem, k: Vector2) -> void:
	c.draw_circle(k, KNOB_R + KNOB_INK, UiKit.MUC)
	c.draw_circle(k, KNOB_R, UiKit.GIAY)
	c.draw_arc(k, KNOB_R - 2.0, PI * 0.15, PI * 0.85, 8, UiKit.GIAY_TOI, 1.0)
	c.draw_circle(k, 1.5, UiKit.MUC)
