class_name TelegraphView
extends Node2D
## Vẽ báo trước đòn từ `world.telegraphs` (docs/07 §8: một Node, `draw_*`; docs/06 §6: đỏ son alpha 35% → 60% nhấp, viền 1 px).
## Mỗi hình gồm: nền alpha 35% (vùng sẽ trúng), phần "đầy dần" theo `progress()` ghép lên thành ~60%, nhấp nhanh dần khi
## sắp ra đòn, và viền 1 px quanh cả vùng. Vạch mềm (`soft`, vd. Tôm Binh ngắm) giữ màu riêng (trắng ngà) và nhạt hơn.
## Tọa độ là px phòng (nút cha WorldView đã cộng độ lệch phòng).
## M1 (đọc rõ hơn, 02 §5): 0,1 s cuối là lúc "chốt" — phần đầy lên 75%, viền sáng trắng ngà, báo đòn sắp ra; vạch cứng có mũi
## tên ở đầu (`fx/bao_truoc.png` › `mui_huc`, xoay theo hướng); quái/trùm sắp ra đòn > 15 sát thương (hoặc trùm) có dấu "!"
## (`cham_than`) nhấp trên đầu. Quạt/dải theo đòn trùm.

const COLOR_HARD := Color("#B23A2A")     # đỏ son
const COLOR_SOFT := Color("#F7F3EA")     # vạch ngắm mềm: trắng ngà mờ
## Alpha [cứng, mềm]: nền; tổng khi phần đầy ghép lên nền; viền.
const ALPHA_BG: Array[float] = [0.35, 0.18]
const ALPHA_FULL: Array[float] = [0.60, 0.32]
const ALPHA_EDGE: Array[float] = [0.85, 0.45]
const PULSE_HZ: Array[float] = [3.0, 8.0]   # nhịp nhấp lúc mới hiện → lúc sắp ra đòn
const PULSE_DEPTH := 0.35                   # nhấp làm phần đầy nhạt đi tối đa 35%
const LOCK_TIME := 0.1                      # giây cuối: "chốt"
const ALPHA_LOCK := 0.75
const COLOR_LOCK := Color("#F7F3EA")        # viền lúc chốt: trắng ngà
const WARN_DAMAGE := 15.0                   # đòn > 15 sát thương: dấu "!" trên đầu chủ đòn (02 §5.1)
const FX_SHEET := "res://assets/fx/bao_truoc.png"

var world: World
var _t: float = 0.0
var _fx_tex: Texture2D
var _fx_fps: float = 8.0
var _fx_anims: Dictionary = {"cham_than": [0, 1], "mui_huc": [2, 3], "vong_hien": [4, 5]}


func _ready() -> void:
	if ResourceLoader.exists(FX_SHEET):
		_fx_tex = load(FX_SHEET) as Texture2D
	var meta: Dictionary = UiKit.frames().get("fx/bao_truoc.png", {})
	_fx_fps = float(meta.get("fps_goi_y", 8))
	_fx_anims = meta.get("hoat_canh", _fx_anims)


## Đang ở pha "chốt" (0,1 s cuối) của báo trước `t`.
static func is_locking(t: Telegraph) -> bool:
	return not t.soft and t.time_left <= LOCK_TIME


func _fx_src(anim: String) -> Rect2:
	var fr: Array = _fx_anims.get(anim, [0])
	var c := int(fr[int(_t * _fx_fps) % fr.size()])
	return Rect2(c * 16, 0, 16, 16)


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
		if is_locking(t):
			a_fill = fill_alpha(a_bg, ALPHA_LOCK, 0.0)
			edge = Color(COLOR_LOCK, 0.95)
		match t.kind:
			Telegraph.RING:
				draw_circle(t.pos, t.radius, Color(base, a_bg))
				draw_circle(t.pos, maxf(1.0, t.radius * k), Color(base, a_fill))
				draw_arc(t.pos, t.radius, 0.0, TAU, 32, edge, 1.0)
			Telegraph.LINE:
				if t.soft:
					_draw_soft_line(t, k)
					continue
				var wd := maxf(1.0, t.width)
				_draw_band(t.pos + t.dir * t.length * 0.5, t.dir, t.length, wd, Color(base, a_bg), edge)
				_draw_band(t.pos + t.dir * t.length * k * 0.5, t.dir, t.length * k, wd, Color(base, a_fill))
				if not t.soft and _fx_tex != null:
					# Mũi tên đầu vạch (húc): vẽ chĩa phải, xoay theo hướng.
					var tip := t.pos + t.dir.normalized() * t.length
					draw_set_transform(tip.round(), t.dir.angle())
					draw_texture_rect_region(_fx_tex, Rect2(-8, -8, 16, 16), _fx_src("mui_huc"))
					draw_set_transform(Vector2.ZERO)
			Telegraph.BAND:
				_draw_band(t.pos, t.dir, t.length, t.width, Color(base, a_bg), edge)
				_draw_band(t.pos, t.dir, t.length, t.width * k, Color(base, a_fill))
			Telegraph.FAN:
				_draw_fan(t.pos, t.dir, t.angle, t.length, Color(base, a_bg), edge)
				_draw_fan(t.pos, t.dir, t.angle, t.length * k, Color(base, a_fill))
		_draw_warn(t)


## Vạch ngắm mềm (Tôm Binh, 03 §2.1 "vạch mờ hướng bắn"): nét đứt 1 px, đậm dần theo tiến độ — nhiều quái cùng ngắm không thành
## một rừng dải trắng che đạn (vạch cứng của đòn > 15 vẫn là dải đỏ đầy).
func _draw_soft_line(t: Telegraph, k: float) -> void:
	var d := t.dir.normalized() if t.dir != Vector2.ZERO else Vector2.UP
	var a := lerpf(0.22, 0.5, k)
	var col := Color(COLOR_SOFT, a)
	var x := 0.0
	while x < t.length:
		var x1 := minf(t.length, x + 4.0)
		var fade := 1.0 - 0.6 * (x / maxf(1.0, t.length))
		draw_line((t.pos + d * x).round(), (t.pos + d * x1).round(), Color(col, a * fade), 1.0)
		x += 7.0


## Dấu "!" nhấp trên đầu chủ đòn khi đòn cứng > 15 sát thương hoặc chủ là trùm.
func _draw_warn(t: Telegraph) -> void:
	if t.soft or _fx_tex == null or t.owner_uid == 0:
		return
	var e := world.find_enemy(t.owner_uid)
	if e == null or not e.alive:
		return
	if t.damage <= WARN_DAMAGE and not e.boss:
		return
	var head := e.aim_point() - Vector2(0, e.radius + 12.0)
	draw_texture_rect_region(_fx_tex, Rect2((head - Vector2(8, 8)).round(), Vector2(16, 16)), _fx_src("cham_than"))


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
