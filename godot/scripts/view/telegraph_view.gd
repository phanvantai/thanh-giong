class_name TelegraphView
extends Node2D
## Vẽ báo trước đòn từ `world.telegraphs` (docs/07 §8: một Node, `draw_*`; docs/06 §6: đỏ son alpha 35% → 60% nhấp, viền 1 px).
## Mỗi hình gồm: nền alpha 35% (vùng sẽ trúng), phần "đầy dần" theo `progress()` ghép lên thành ~60%, nhấp nhanh dần khi
## sắp ra đòn, và viền 1 px quanh cả vùng. Vạch mềm (`soft`, vd. Tôm Binh ngắm) giữ màu riêng (trắng ngà) và nhạt hơn.
## Tọa độ là px phòng (nút cha WorldView đã cộng độ lệch phòng).
## M1: thời điểm "chốt" (đổi màu 0,1 s trước khi ra đòn), quạt/dải theo đòn trùm.

const COLOR_HARD := Color("#B23A2A")     # đỏ son
const COLOR_SOFT := Color("#F7F3EA")     # vạch ngắm mềm: trắng ngà mờ
## Alpha [cứng, mềm]: nền; tổng khi phần đầy ghép lên nền; viền.
const ALPHA_BG: Array[float] = [0.35, 0.18]
const ALPHA_FULL: Array[float] = [0.60, 0.32]
const ALPHA_EDGE: Array[float] = [0.85, 0.45]
const PULSE_HZ: Array[float] = [3.0, 8.0]   # nhịp nhấp lúc mới hiện → lúc sắp ra đòn
const PULSE_DEPTH := 0.35                   # nhấp làm phần đầy nhạt đi tối đa 35%

var world: World
var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Alpha của lớp "đầy" vẽ đè lên nền để tổng đạt `full` (bg + a·(1 − bg) = full), nhân nhịp nhấp (0..1).
static func fill_alpha(bg: float, full: float, pulse_k: float) -> float:
	return clampf((full - bg) / maxf(0.001, 1.0 - bg), 0.0, 1.0) * (1.0 - PULSE_DEPTH * pulse_k)


## Nhịp nhấp 0..1 theo thời gian, nhanh dần theo tiến độ k.
func pulse(k: float) -> float:
	var hz := lerpf(PULSE_HZ[0], PULSE_HZ[1], clampf(k, 0.0, 1.0))
	return 0.5 + 0.5 * sin(_t * TAU * hz)


func _draw() -> void:
	if world == null:
		return
	for t in world.telegraphs:
		var si := 1 if t.soft else 0
		var base := COLOR_SOFT if t.soft else COLOR_HARD
		var k := t.progress()
		var a_bg: float = ALPHA_BG[si]
		var a_fill := fill_alpha(a_bg, ALPHA_FULL[si], pulse(k))
		var edge := Color(base, ALPHA_EDGE[si])
		match t.kind:
			Telegraph.RING:
				draw_circle(t.pos, t.radius, Color(base, a_bg))
				draw_circle(t.pos, maxf(1.0, t.radius * k), Color(base, a_fill))
				draw_arc(t.pos, t.radius, 0.0, TAU, 32, edge, 1.0)
			Telegraph.LINE:
				var wd := maxf(1.0, t.width)
				_draw_band(t.pos + t.dir * t.length * 0.5, t.dir, t.length, wd, Color(base, a_bg), edge)
				_draw_band(t.pos + t.dir * t.length * k * 0.5, t.dir, t.length * k, wd, Color(base, a_fill))
			Telegraph.BAND:
				_draw_band(t.pos, t.dir, t.length, t.width, Color(base, a_bg), edge)
				_draw_band(t.pos, t.dir, t.length, t.width * k, Color(base, a_fill))
			Telegraph.FAN:
				_draw_fan(t.pos, t.dir, t.angle, t.length, Color(base, a_bg), edge)
				_draw_fan(t.pos, t.dir, t.angle, t.length * k, Color(base, a_fill))


## Hình chữ nhật tâm `c`, trục dài theo `dir`; `edge.a > 0` thì vẽ viền 1 px.
func _draw_band(c: Vector2, dir: Vector2, length: float, width: float, col: Color, edge: Color = Color(0, 0, 0, 0)) -> void:
	if length <= 0.0 or width <= 0.0:
		return
	var pts := band_points(c, dir, length, width)
	draw_colored_polygon(pts, col)
	if edge.a > 0.0:
		_outline(pts, edge)


static func band_points(c: Vector2, dir: Vector2, length: float, width: float) -> PackedVector2Array:
	var d := dir.normalized() if dir != Vector2.ZERO else Vector2.UP
	var n := Vector2(-d.y, d.x)
	var hl := d * length * 0.5
	var hw := n * width * 0.5
	return PackedVector2Array([c - hl - hw, c + hl - hw, c + hl + hw, c - hl + hw])


func _draw_fan(p: Vector2, dir: Vector2, half_angle: float, length: float, col: Color, edge: Color = Color(0, 0, 0, 0)) -> void:
	if length <= 0.0:
		return
	var pts := PackedVector2Array([p])
	var a0 := dir.angle() - half_angle
	var n := 12
	for i in n + 1:
		pts.append(p + Vector2.RIGHT.rotated(a0 + 2.0 * half_angle * float(i) / n) * length)
	draw_colored_polygon(pts, col)
	if edge.a > 0.0:
		_outline(pts, edge)


## Viền 1 px khép kín.
func _outline(pts: PackedVector2Array, col: Color) -> void:
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, col, 1.0)
