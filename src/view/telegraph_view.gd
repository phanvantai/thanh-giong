class_name TelegraphView
extends Node2D
## Vẽ báo trước đòn từ `world.telegraphs` (docs/07 §8: một Node, `draw_*`) theo luật Khắc gỗ & Mực (HUONG §6.2, 06 §0):
## **gạch son 45° + viền son nét đứt + mũi tên chữ V** (làn húc) hoặc vòng nét đứt (vòng đánh). Gạch tô bằng `fx/gach_son.png`
## (lát lặp, `texture_repeat`), UV xoay theo trục làn nên sọc luôn xiên 45° so với làn ("xiên ngược theo hướng làn" — không lẫn
## gạch mực "/" của cảnh), sọc CHẠY dọc làn và nhanh dần khi sắp ra đòn. Không tô đỏ phẳng, không phát sáng.
## Mỗi hình: nền gạch alpha 35% (vùng sẽ trúng) + phần "đầy dần" theo `progress()` ghép lên thành ~60%, nhấp nhanh dần; 0,1 s cuối là
## lúc "chốt": phần đầy 75%, viền son liền 1,5 px (không còn nét đứt) — báo đòn sắp ra. Vạch mềm (`soft`, Tôm Binh ngắm): nét đứt son
## mảnh, đậm dần. Quái / trùm sắp ra đòn > 15 sát thương (hoặc trùm) có dấu triện son "!" (`fx/bao_truoc.png › cham_than`) nhấp trên đầu.
## Vòng đỏ vò dầu (`owner_uid = 0`) vẽ như vòng đánh, không có "!". Tọa độ là px phòng (nút cha WorldView đã cộng độ lệch phòng).

const COLOR_HARD := Color("#BE3A26")     # đỏ son (HUONG §4: son = nguy hiểm)
const COLOR_SOFT := Color("#BE3A26")     # vạch ngắm mềm: son nét đứt mảnh
## Alpha [cứng, mềm]: nền; tổng khi phần đầy ghép lên nền; viền.
const ALPHA_BG: Array[float] = [0.35, 0.18]
const ALPHA_FULL: Array[float] = [0.60, 0.32]
const ALPHA_EDGE: Array[float] = [0.9, 0.5]
const PULSE_HZ: Array[float] = [3.0, 8.0]   # nhịp nhấp lúc mới hiện → lúc sắp ra đòn
const PULSE_DEPTH := 0.35                   # nhấp làm phần đầy nhạt đi tối đa 35%
const LOCK_TIME := 0.1                      # giây cuối: "chốt"
const ALPHA_LOCK := 0.75
const COLOR_LOCK := Color("#BE3A26")        # viền lúc chốt: son liền, đậm
const WARN_DAMAGE := 15.0                   # đòn > 15 sát thương: dấu "!" trên đầu chủ đòn (02 §5.1)
const FX_SHEET := "res://assets/fx/bao_truoc.png"
const HATCH_SHEET := "res://assets/fx/gach_son.png"
const DASH := 4.0                           # nét đứt: 4 px vẽ, 3 px hở (px logic)
const GAP := 3.0
const MARCH_PX_S: Array[float] = [10.0, 34.0]   # sọc chạy dọc làn (px logic/giây) lúc mới hiện → sắp ra đòn
## Làn húc / vồ của quái (LINE cứng có chủ) hiện tối thiểu ngần này px (chơi thử 29/10 B lỗi 5: Cáo Ba Đuôi vồ khi đứng sát người chơi —
## làn chỉ dài tới tường, nằm lọt dưới thân cáo). Chỉ là hình: dài thêm tới chỗ đạn bị chặn (tường / cột), lõi + bot giữ đúng độ dài thật.
const MIN_LINE_PX := 96.0
## Alpha gạch tô thêm ở lớp trên (`top_fill`): đủ thấy làn đè lên nhân vật, vẫn thấy dáng nhân vật dưới.
const ALPHA_TOP_FILL := 0.22

var world: World
## Lớp TRÊN (WorldView: sau người chơi, quái, lớp trước và nổ nhũ): chỉ nét viền mực + son của báo trước cứng và dấu "!" — không tô
## (chơi thử lượt 1: vòng đỏ đòn B Thuồng Luồng vẽ dưới Long Quân bị nhân vật che; nổ nhũ lúc rồng hết che vạch). Lớp dưới (mặc
## định) tô gạch son như cũ.
var edges_only: bool = false
var _t: float = 0.0
var _fx_tex: Texture2D
var _hatch: Texture2D
var _hatch_tile: float = 32.0               # cỡ một ô gạch (px logic) = khung_px × ti_le
var _fx_fps: float = 8.0
var _fx_size: Vector2 = Vector2(80, 80)     # khung bao_truoc (px texture)
var _fx_k: float = 0.25
var _fx_anims: Dictionary = {"cham_than": [0, 1], "mui_huc": [2, 3], "vong_hien": [4, 5]}


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if ResourceLoader.exists(FX_SHEET):
		_fx_tex = load(FX_SHEET) as Texture2D
	if ResourceLoader.exists(HATCH_SHEET):
		_hatch = load(HATCH_SHEET) as Texture2D
	var meta: Dictionary = UiKit.frames().get("fx/bao_truoc.png", {})
	_fx_fps = float(meta.get("fps_goi_y", 8))
	_fx_anims = meta.get("hoat_canh", _fx_anims)
	_fx_size = Vector2(UiKit.khung_px(meta, Vector2i(80, 80)))
	_fx_k = UiKit.ti_le(meta) if meta.has("ti_le") else 0.25
	var hm: Dictionary = UiKit.frames().get("fx/gach_son.png", {})
	_hatch_tile = float(UiKit.khung_px(hm, Vector2i(128, 128)).x) * (UiKit.ti_le(hm) if hm.has("ti_le") else 0.25)


## Đang ở pha "chốt" (0,1 s cuối) của báo trước `t`.
static func is_locking(t: Telegraph) -> bool:
	return not t.soft and t.time_left <= LOCK_TIME


func _fx_src(anim: String) -> Rect2:
	var fr: Array = _fx_anims.get(anim, [0])
	var c := int(fr[int(_t * _fx_fps) % fr.size()])
	return Rect2(c * _fx_size.x, 0, _fx_size.x, _fx_size.y)


func _process(delta: float) -> void:
	_t += delta
	# Perf: không báo trước nào (và khung trước cũng không) thì không vẽ lại — _draw chỉ vẽ từ `world.telegraphs`.
	var has := world != null and not world.telegraphs.is_empty()
	if has or _drew:
		queue_redraw()
	_drew = has


var _drew: bool = true


## Alpha của lớp "đầy" vẽ đè lên nền để tổng đạt `full` (bg + a·(1 − bg) = full), nhân nhịp nhấp (0..1).
static func fill_alpha(bg: float, full: float, pulse_k: float) -> float:
	return clampf((full - bg) / maxf(0.001, 1.0 - bg), 0.0, 1.0) * (1.0 - PULSE_DEPTH * pulse_k)


## Thời gian đã trôi của riêng báo trước `t` (không dùng tuổi `_t` của view: `_t · tốc độ đổi dần` làm pha nhảy ngày càng xa
## theo thời gian chơi — review M1 F mục 1).
static func elapsed(t: Telegraph) -> float:
	return maxf(0.0, t.time_total - t.time_left)


## Tích phân của tốc độ tăng tuyến tính từ `v0` (lúc hiện) tới `v1` (lúc ra đòn) trong `total` giây, sau `el` giây:
## v0·el + (v1 − v0)·el² / (2·total). Đạo hàm theo el đúng bằng tốc độ tức thời, nên pha luôn liền và nhanh dần.
static func ramp_integral(v0: float, v1: float, el: float, total: float) -> float:
	if total <= 0.0:
		return v1 * el
	var e := clampf(el, 0.0, total)
	return v0 * e + (v1 - v0) * e * e / (2.0 * total) + v1 * maxf(0.0, el - total)


## Độ dời sọc gạch dọc làn (px logic) của báo trước `t`.
static func march_offset(t: Telegraph) -> float:
	return ramp_integral(MARCH_PX_S[0], MARCH_PX_S[1], elapsed(t), t.time_total)


## Nhịp nhấp 0..1 của báo trước `t`: tần số tăng 3 → 8 Hz theo tiến độ, pha là tích phân tần số theo thời gian riêng của nó.
static func pulse(t: Telegraph) -> float:
	var phase := TAU * ramp_integral(PULSE_HZ[0], PULSE_HZ[1], elapsed(t), t.time_total)
	return 0.5 + 0.5 * sin(phase)


func _draw() -> void:
	if world == null:
		return
	if edges_only:
		_draw_edges_on_top()
		return
	for t in world.telegraphs:
		if t.soft:
			if t.kind == Telegraph.LINE:
				_draw_soft_line(t, t.progress())
			continue
		var k := t.progress()
		var a_bg: float = ALPHA_BG[0]
		var a_fill := fill_alpha(a_bg, ALPHA_FULL[0], pulse(t))
		var edge := Color(COLOR_HARD, ALPHA_EDGE[0])
		var locking := is_locking(t)
		if locking:
			a_fill = fill_alpha(a_bg, ALPHA_LOCK, 0.0)
		var march := march_offset(t)
		match t.kind:
			Telegraph.RING:
				var full := circle_points(t.pos, t.radius)
				_hatch_poly(full, t.pos, Vector2.RIGHT, march, a_bg)
				_hatch_poly(circle_points(t.pos, maxf(1.0, t.radius * k)), t.pos, Vector2.RIGHT, march, a_fill)
				_edge_loop(full, edge, locking)
			Telegraph.LINE:
				var d := t.dir.normalized() if t.dir != Vector2.ZERO else Vector2.UP
				var wd := maxf(1.0, t.width)
				var ll := line_length(t)
				var pts := band_points(t.pos + d * ll * 0.5, d, ll, wd)
				_hatch_poly(pts, t.pos, d, march, a_bg)
				_hatch_poly(band_points(t.pos + d * ll * k * 0.5, d, ll * k, wd), t.pos, d, march, a_fill)
				_edge_loop(pts, edge, locking)
				if _fx_tex != null:
					# Mũi chữ V ở đầu làn (vẽ chĩa phải, xoay theo hướng).
					var tip := t.pos + d * ll
					var sz := _fx_size * _fx_k
					draw_set_transform(tip, d.angle())
					draw_texture_rect_region(_fx_tex, Rect2(-sz / 2.0, sz), _fx_src("mui_huc"))
					draw_set_transform(Vector2.ZERO)
			Telegraph.BAND:
				var d2 := t.dir.normalized() if t.dir != Vector2.ZERO else Vector2.UP
				var pts := band_points(t.pos, d2, t.length, t.width)
				_hatch_poly(pts, t.pos, d2, march, a_bg)
				_hatch_poly(band_points(t.pos, d2, t.length, t.width * k), t.pos, d2, march, a_fill)
				_edge_loop(pts, edge, locking)
			Telegraph.FAN:
				var pts := fan_points(t.pos, t.dir, t.angle, t.length)
				var d3 := t.dir.normalized() if t.dir != Vector2.ZERO else Vector2.UP
				_hatch_poly(pts, t.pos, d3, march, a_bg)
				_hatch_poly(fan_points(t.pos, t.dir, t.angle, t.length * k), t.pos, d3, march, a_fill)
				_edge_loop(pts, edge, locking)


## Lớp trên: viền mỗi báo trước cứng in hai lượt — lót mực 2,5 px (đọc được trên áo chàm / thân quái / nổ nhũ) rồi son nét đứt 1,5 px
## (chốt: son liền 2 px). Dấu "!" của chủ đòn cũng ở đây (không bị quái đứng trước che).
func _draw_edges_on_top() -> void:
	for t in world.telegraphs:
		if t.soft:
			continue
		var pts := outline_points(t)
		if t.kind == Telegraph.LINE:
			var dl := t.dir.normalized() if t.dir != Vector2.ZERO else Vector2.UP
			var ll := line_length(t)
			pts = band_points(t.pos + dl * ll * 0.5, dl, ll, maxf(1.0, t.width))
			if _fx_tex != null and t.owner_uid != 0:
				# Mũi chữ V cả ở lớp trên (không bị thân trùm / quái che khi đứng sát).
				var sz := _fx_size * _fx_k
				draw_set_transform(t.pos + dl * ll, dl.angle())
				draw_texture_rect_region(_fx_tex, Rect2(-sz / 2.0, sz), _fx_src("mui_huc"))
				draw_set_transform(Vector2.ZERO)
		if pts.size() >= 3 and top_fill(t, world):
			var ax := t.dir.normalized() if t.kind == Telegraph.LINE and t.dir != Vector2.ZERO else Vector2.RIGHT
			_hatch_poly(pts, t.pos, ax, march_offset(t), ALPHA_TOP_FILL)
		if pts.size() >= 2:
			var locking := is_locking(t)
			var loop := pts.duplicate()
			loop.append(pts[0])
			draw_polyline(loop, Color(UiKit.MUC, 0.55), 2.5)
			if locking:
				draw_polyline(loop, Color(COLOR_LOCK, 1.0), 2.0)
			else:
				var carry := 0.0
				for i in pts.size():
					carry = _dashed(pts[i], pts[(i + 1) % pts.size()], Color(COLOR_HARD, 0.95), 1.5, carry)
		_draw_warn(t)


## Báo trước cứng nào được tô thêm một lớp gạch nhạt (ALPHA_TOP_FILL) ở lớp TRÊN — story 007 (chơi thử chương 2 lượt 2 B lỗi 3 / A):
## làn có chủ (vạch giáo Yêu Binh, vồ / lao / húc) — đâm khi cách ~40 px nên nửa làn nằm dưới thân Long Quân; và vòng có chủ đặt ở
## THÂN chủ đòn (tâm cách chủ ≤ bán kính thân + 4 px: vòng gồng bão lửa F của Hồ Tinh) — thân trùm che phần tô ở lớp dưới.
## Ví dụ: `TelegraphView.top_fill(Telegraph.line(p, d, 40, 8, 0.5, uid, 12), world)` → true.
static func top_fill(t: Telegraph, w: World) -> bool:
	if t.soft or t.owner_uid == 0:
		return false
	if t.kind == Telegraph.LINE:
		return true
	if t.kind == Telegraph.RING and w != null:
		var e := w.find_enemy(t.owner_uid)
		return e != null and e.alive and t.pos.distance_to(e.pos) <= e.radius + 4.0
	return false


## Độ dài làn VẼ của LINE `t`: làn có chủ (quái / trùm vồ, húc) ngắn hơn `MIN_LINE_PX` thì kéo tới `MIN_LINE_PX`, nhưng không quá chỗ
## đạn bị chặn (tường, cột — `AIKit.ray_length`) để làn không xuyên vách. Không phải LINE / không chủ / không có lưới: đúng `t.length`.
func line_length(t: Telegraph) -> float:
	if t.kind != Telegraph.LINE or t.soft or t.owner_uid == 0 or t.length >= MIN_LINE_PX or world == null or world.grid == null:
		return t.length
	var d := t.dir.normalized() if t.dir != Vector2.ZERO else Vector2.UP
	return maxf(t.length, AIKit.ray_length(world.grid, t.pos, d, MIN_LINE_PX))


## Đường viền đủ (không theo tiến độ) của báo trước cứng `t`.
static func outline_points(t: Telegraph) -> PackedVector2Array:
	match t.kind:
		Telegraph.RING:
			return circle_points(t.pos, t.radius)
		Telegraph.LINE:
			var d := t.dir.normalized() if t.dir != Vector2.ZERO else Vector2.UP
			return band_points(t.pos + d * t.length * 0.5, d, t.length, maxf(1.0, t.width))
		Telegraph.BAND:
			return band_points(t.pos, t.dir, t.length, t.width)
		Telegraph.FAN:
			return fan_points(t.pos, t.dir, t.angle, t.length)
	return PackedVector2Array()


## Tô đa giác bằng gạch son lát lặp: UV = tọa độ trong hệ trục làn (`axis`) ÷ cỡ ô gạch, dời `march` px dọc trục (sọc chạy).
## Không có tờ gạch (thiếu asset) thì tô son phẳng cùng alpha.
func _hatch_poly(pts: PackedVector2Array, origin: Vector2, axis: Vector2, march: float, alpha: float) -> void:
	if pts.size() < 3 or alpha <= 0.0:
		return
	if _hatch == null:
		draw_colored_polygon(pts, Color(COLOR_HARD, alpha))
		return
	var uvs := PackedVector2Array()
	uvs.resize(pts.size())
	var a := axis.normalized()
	var n := Vector2(-a.y, a.x)
	for i in pts.size():
		var v := pts[i] - origin
		uvs[i] = Vector2(v.dot(a) - march, v.dot(n)) / _hatch_tile
	# Gạch son in hai lượt: nền giấy mỏng (giữ sọc đọc được trên nước chàm / vách mực) rồi bản son.
	var cp := Color(UiKit.TRANG, alpha * 0.18)
	var ch := Color(1, 1, 1, clampf(alpha * 1.55, 0.0, 1.0))
	if pts.size() == 4:
		# Làn / dải (tứ giác): draw_primitive gom lô được, draw_colored_polygon thì mỗi hình một draw call (07 §10).
		draw_primitive(pts, PackedColorArray([cp, cp, cp, cp]), PackedVector2Array())
		draw_primitive(pts, PackedColorArray([ch, ch, ch, ch]), uvs, _hatch)
		return
	draw_colored_polygon(pts, cp)
	draw_colored_polygon(pts, ch, uvs, _hatch)


## Viền khép kín: son nét đứt 1 px; lúc chốt son liền 1,5 px.
func _edge_loop(pts: PackedVector2Array, col: Color, solid: bool) -> void:
	var n := pts.size()
	if n < 2:
		return
	if solid:
		var loop := pts.duplicate()
		loop.append(pts[0])
		draw_polyline(loop, Color(COLOR_LOCK, 1.0), 1.5)
		return
	var carry := 0.0
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		carry = _dashed(a, b, col, 1.0, carry)


## Nét đứt từ a tới b nối tiếp pha `carry` (độ dài đã đi trong chu kỳ vẽ + hở) — góc đa giác không bị đứt pha. Trả pha mới.
func _dashed(a: Vector2, b: Vector2, col: Color, width: float, carry: float) -> float:
	var seg := b - a
	var L := seg.length()
	if L <= 0.001:
		return carry
	var d := seg / L
	var period := DASH + GAP
	var x := 0.0
	var ph := fposmod(carry, period)
	while x < L:
		if ph < DASH:
			var run := minf(DASH - ph, L - x)
			draw_line(a + d * x, a + d * (x + run), col, width)
			x += run
			ph += run
		else:
			var gap := minf(period - ph, L - x)
			x += gap
			ph += gap
		if ph >= period:
			ph -= period
	return carry + L


## Vạch ngắm mềm (Tôm Binh, 03 §2.1 "vạch mờ hướng bắn"): nét đứt son 1 px, đậm dần theo tiến độ, nhạt về cuối — nhiều quái cùng
## ngắm không thành một rừng dải che đạn (mockup_tran: vạch đứt son từ kìm Tôm Binh).
func _draw_soft_line(t: Telegraph, k: float) -> void:
	var d := t.dir.normalized() if t.dir != Vector2.ZERO else Vector2.UP
	var a := lerpf(0.35, 0.8, k)
	var x := 0.0
	while x < t.length:
		var x1 := minf(t.length, x + DASH)
		var fade := 1.0 - 0.6 * (x / maxf(1.0, t.length))
		draw_line(t.pos + d * x, t.pos + d * x1, Color(COLOR_SOFT, a * fade), 1.0)
		x += DASH + GAP


## Dấu triện "!" nhấp trên đầu chủ đòn khi đòn cứng > 15 sát thương hoặc chủ là trùm.
func _draw_warn(t: Telegraph) -> void:
	if t.soft or _fx_tex == null or t.owner_uid == 0:
		return
	var e := world.find_enemy(t.owner_uid)
	if e == null or not e.alive:
		return
	if t.damage <= WARN_DAMAGE and not e.boss:
		return
	var sz := _fx_size * _fx_k * 0.9
	var head := e.aim_point() - Vector2(0, e.radius + 14.0)
	draw_texture_rect_region(_fx_tex, Rect2(head - sz / 2.0, sz), _fx_src("cham_than"))


static func band_points(c: Vector2, dir: Vector2, length: float, width: float) -> PackedVector2Array:
	var d := dir.normalized() if dir != Vector2.ZERO else Vector2.UP
	var n := Vector2(-d.y, d.x)
	var hl := d * length * 0.5
	var hw := n * width * 0.5
	return PackedVector2Array([c - hl - hw, c + hl - hw, c + hl + hw, c - hl + hw])


static func circle_points(c: Vector2, r: float, seg: int = 36) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in seg:
		pts.append(c + Vector2.RIGHT.rotated(TAU * float(i) / seg) * r)
	return pts


static func fan_points(p: Vector2, dir: Vector2, half_angle: float, length: float) -> PackedVector2Array:
	var pts := PackedVector2Array([p])
	if length <= 0.0:
		return pts
	var a0 := dir.angle() - half_angle
	var n := 14
	for i in n + 1:
		pts.append(p + Vector2.RIGHT.rotated(a0 + 2.0 * half_angle * float(i) / n) * length)
	return pts
