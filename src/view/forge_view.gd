class_name ForgeView
extends Node2D
## Khối Sắt Nung của Ngư Tinh pha 3 (03 §3.3; lõi `src/core/boss/ngu_tinh.gd` — chỉ ĐỌC, không ghi gì vào World):
##   lò `L` (`grid.forge_cells`) nguội ở pha 1–2 (nền nướng đã có lò gạch nguội — không vẽ thêm);
##   `forge_lit` + `forge_cd[i] == 0` → lò CÓ SẮT: lửa son–nghệ liếm ra miệng lò, tia lửa nghệ bay khỏi ống khói, khối sắt nung (tờ
##     `dan/sat_nung.png` khung `mang`) nằm ở chỗ nhặt (tâm ô L) trên đĩa nghệ có vành mực + vòng nghệ nét đứt nhấp = bán kính nhặt (10 px);
##   `forge_cd[i] > 0` → lò ĐANG HỒI: miệng lò than hồng (son + chấm nghệ), không lửa, không sắt; cung nghệ mảnh quanh chỗ nhặt đầy dần
##     theo phần hồi đã qua (6 s);
##   `carry_iron` → khối sắt trên đầu Long Quân (nhấp 4 Hz). Miệng trùm há + ném được (cùng điều kiện `_can_throw` của lõi trừ bước ra
##     tay) → vạch chấm nghệ từ Long Quân tới miệng: "đòn kế là ném";
##   `iron_flying` → khung `bay` xoay theo hướng bay (vệt lửa nghệ phía sau), nội suy `iron_pos − iron_vel · lag`;
##   `iron_miss` → khung `tan` [3, 4, 5] tại chỗ tan. Trúng miệng: WorldView phát nổ + vòng + khựng (sự kiện `iron_hit`).
## Hai lớp: `tren = false` (dưới Entities: lửa lò, chỗ nhặt) và `tren = true` (trên Entities: khối đang mang / bay / tan, vạch ném).
## Không dùng hồng `#FF3C8E` / chanh `#B8FF2E` (màu dành riêng cho đạn địch, 06 §2): sắt là son + nghệ + nhũ, hình chữ nhật (đạn địch tròn).

const SHEET_IRON := "dan/sat_nung.png"
const CARRY_RISE := 34.0          # tâm khối đang mang cao hơn tâm hitbox Long Quân (px logic) — đặt trên mũ lông
const SPOT_IRON_K := 1.1          # khối nằm ở chỗ nhặt (Pixel 3 lượt 1: 0,85 nhỏ quá, lẫn vào bếp tàn)
const SPOT_RING_R := 10.0         # = sat_nung.ban_kinh_nhat (lõi đọc data; view chỉ để vẽ vòng)
## Miệng lò gạch đã nướng trong `nen_phong/c1_tru` so với tâm ô `L` (lò nằm ở hai ô tường phía ngoài, miệng quay vào trong, sát đáy);
## lò bên trái lưới: x âm. Ống khói: đỉnh ống so với tâm ô.
const MOUTH_OFF := Vector2(14.5, 16.0)
const MOUTH_HALF_W := 5.5
const MOUTH_H := 10.0
const CHIMNEY_OFF := Vector2(30.0, -34.0)
const SPARKS := 8

var tren: bool = false
var lit: bool = false
var forges: Array[Dictionary] = []        # {at, mouth, chimney, side, ready, cd_k}
var carry: bool = false
var carry_at: Vector2 = Vector2.ZERO
var aim_to: Vector2 = Vector2.INF         # miệng trùm khi ném được (INF = không vẽ vạch)
var flying: bool = false
var fly_at: Vector2 = Vector2.ZERO
var fly_dir: Vector2 = Vector2.RIGHT
var _tan: Array[Dictionary] = []          # {pos, t}
var _t: float = 0.0
var _sh: Dictionary = {}


func setup(frames: Dictionary, on_top: bool) -> void:
	tren = on_top
	if ResourceLoader.exists("res://assets/" + SHEET_IRON):
		var meta: Dictionary = frames.get(SHEET_IRON, {})
		var kp := UiKit.khung_px(meta, Vector2i(128, 128))
		_sh = {"tex": load("res://assets/" + SHEET_IRON), "w": float(kp.x), "h": float(kp.y), "cols": int(meta.get("cot", 6)),
			"k": UiKit.ti_le(meta) if meta.has("ti_le") else 0.25, "anims": meta.get("hoat_canh", {}),
			"tam": _v(meta.get("tam_px", [kp.x / 2.0, kp.y / 2.0])), "tam_bay": _v(meta.get("tam_bay_px", [kp.x / 2.0, kp.y / 2.0]))}


static func _v(a: Variant) -> Vector2:
	return Vector2(float(a[0]), float(a[1])) if a is Array and (a as Array).size() >= 2 else Vector2.ZERO


## AI trùm giữ cơ chế sắt nung (có thuộc tính `carry_iron`) của trùm còn sống trong phòng; null nếu không có.
static func iron_ai(w: World) -> Object:
	if w == null:
		return null
	for e in w.enemies:
		if not e.alive:
			continue
		for a in e.ai:
			if a != null and a.get("carry_iron") != null:
				return a
	return null


static func _boss_of(w: World, a: Object) -> Enemy:
	for e in w.enemies:
		if e.alive and e.ai.has(a):
			return e
	return null


## Mỗi khung (WorldView): đọc trạng thái lõi. `player_at` = tâm hitbox Long Quân đã nội suy; `lag` = giây nội suy (vẽ `pos − vel·lag`).
func update_forges(w: World, lag: float, delta: float, player_at: Vector2) -> void:
	_t += delta
	var i := 0
	while i < _tan.size():
		_tan[i]["t"] = float(_tan[i]["t"]) + delta
		if float(_tan[i]["t"]) > 0.5:
			_tan.remove_at(i)
		else:
			i += 1
	forges.clear()
	lit = false
	carry = false
	flying = false
	aim_to = Vector2.INF
	var a := iron_ai(w)
	if a != null and w.grid != null and a.get("forge_lit") == true:
		lit = true
		var cds: PackedInt32Array = PackedInt32Array(a.get("forge_cd"))
		var full := maxf(1.0, float(a.get("iron_cd_steps")))
		var cells: Array[Vector2i] = w.grid.forge_cells
		for j in cells.size():
			var c := Grid.cell_center(cells[j])
			var side := -1.0 if cells[j].x < Grid.W / 2 else 1.0
			var cd := cds[j] if j < cds.size() else 0
			forges.append({"at": c, "mouth": c + Vector2(MOUTH_OFF.x * side, MOUTH_OFF.y), "side": side,
				"chimney": c + Vector2(CHIMNEY_OFF.x * side, CHIMNEY_OFF.y), "ready": cd == 0, "cd_k": 1.0 - float(cd) / full})
		var p := w.player
		if a.get("carry_iron") == true and p.state != Player.State.DRAGON and p.state != Player.State.DEAD:
			carry = true
			carry_at = player_at + Vector2(0.0, -CARRY_RISE + sin(_t * TAU * 2.0) * 0.8)
			var b := _boss_of(w, a)
			if b != null and b.weak_open and b.is_targetable() and not b.is_stunned() and a.get("submerged") != true \
					and a.has_method("head_pos"):
				var head: Vector2 = a.call("head_pos", b)
				var rng := float(a.get("iron_range")) if a.get("iron_range") != null else 360.0
				if p.pos.distance_to(head) <= rng and w.grid.line_of_sight(p.pos, head):
					aim_to = head - b.vel * lag
		if a.get("iron_flying") == true:
			flying = true
			var vel: Vector2 = a.get("iron_vel")
			fly_at = Vector2(a.get("iron_pos")) - vel * lag
			if vel.length_squared() > 0.01:
				fly_dir = vel.normalized()
	queue_redraw()


## Khối vừa tan (sự kiện `iron_miss`): khung `tan` tại chỗ.
func miss_at(at: Vector2) -> void:
	_tan.append({"pos": at, "t": 0.0})


func clear() -> void:
	_tan.clear()


## Đếm cho test: lò có sắt / lò đang hồi đang được vẽ.
func ready_count() -> int:
	var n := 0
	for f in forges:
		if bool(f["ready"]):
			n += 1
	return n


func _frame(anim: String, fps: float, fallback: int) -> int:
	var anims: Dictionary = _sh.get("anims", {})
	var fr: Array = anims.get(anim, [fallback])
	return int(fr[int(_t * fps) % fr.size()])


func _blit(frame: int, at: Vector2, rot: float, scale_k: float, pivot: Vector2, flip_v: bool = false, alpha: float = 1.0) -> void:
	if _sh.is_empty():
		return
	var w := float(_sh["w"])
	var h := float(_sh["h"])
	var cols := int(_sh["cols"])
	var s := float(_sh["k"]) * scale_k
	draw_set_transform(at, rot, Vector2(s, -s if flip_v else s))
	draw_texture_rect_region(_sh["tex"], Rect2(-pivot, Vector2(w, h)), Rect2((frame % cols) * w, (frame / cols) * h, w, h),
		Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if tren:
		_draw_top()
	elif lit:
		for f in forges:
			_draw_forge(f)


# ---------------------------------------------------------------- lớp dưới: lò + chỗ nhặt

func _draw_forge(f: Dictionary) -> void:
	var m: Vector2 = f["mouth"]
	var at: Vector2 = f["at"]
	var ready := bool(f["ready"])
	# Miệng lò: lòng son (cả lúc hồi — than hồng), vành mực
	var arch := _arch(m, MOUTH_HALF_W, MOUTH_H)
	draw_colored_polygon(arch, UiKit.SON)
	draw_polyline(arch + PackedVector2Array([arch[0]]), UiKit.MUC, 1.0)
	if ready:
		# lửa liếm ra khỏi miệng (2 lớp: nghệ, lõi trắng điệp), cao nhấp 6 Hz
		var fl := 0.5 + 0.5 * sin(_t * TAU * 3.0)
		var fl2 := 0.5 + 0.5 * sin(_t * TAU * 4.3 + 1.0)
		_flame(m + Vector2(0, -0.5), 5.5, 16.0 + 4.0 * fl, fl2, UiKit.SON, true)
		_flame(m + Vector2(0, -0.5), 4.2, 11.0 + 3.0 * fl2, fl, UiKit.NGHE, false)
		_flame(m + Vector2(0, -0.5), 2.2, 5.5 + 2.0 * fl, fl2, UiKit.TRANG, false)
		# tia lửa khỏi ống khói (thoi nghệ vành mực, bay lên rồi tắt)
		var ch: Vector2 = f["chimney"]
		for k in SPARKS:
			var ph := fmod(_t * 0.9 + float(k) / float(SPARKS), 1.0)
			var x := ch.x + sin(float(k) * 2.3 + _t * 1.7) * 4.0 + (float(k % 3) - 1.0) * 2.0
			var y := ch.y - ph * 22.0
			var s := 1.6 * (1.0 - ph * 0.6)
			_spark(Vector2(x, y), s, 1.0 - ph * ph)
		_draw_spot(at)
	else:
		for d: Vector2 in [Vector2(-2.5, -1.5), Vector2(0.5, -3.0), Vector2(2.6, -1.0), Vector2(-0.8, -5.0)]:
			FxView.draw_dot(self, m + d, 1.2, UiKit.NGHE)
		# cung hồi lò quanh chỗ nhặt
		var k := clampf(float(f["cd_k"]), 0.0, 1.0)
		if k > 0.0:
			draw_arc(at, SPOT_RING_R, -PI / 2.0, -PI / 2.0 + TAU * k, 32, Color(UiKit.MUC, 0.55), 3.0)
			draw_arc(at, SPOT_RING_R, -PI / 2.0, -PI / 2.0 + TAU * k, 32, Color(UiKit.NGHE, 0.9), 1.5)


## Chỗ nhặt: đĩa nghệ nhạt vành mực dưới chân, vòng nghệ nét đứt nhấp (= bán kính nhặt) + khối sắt nằm, nảy nhẹ.
func _draw_spot(at: Vector2) -> void:
	var pulse := 0.5 + 0.5 * sin(_t * TAU * 1.5)
	_ellipse(at + Vector2(0, 3), 11.0, 5.0, Color(UiKit.MUC, 0.35))
	_ellipse(at + Vector2(0, 2), 8.0, 3.4, Color(UiKit.NGHE_NHAT, 0.85))
	var r := SPOT_RING_R + 2.0 + 2.0 * pulse
	_dashed_ring(at, r, 3.4, Color(UiKit.MUC, 0.85), 10, 0.62)
	_dashed_ring(at, r, 2.0, UiKit.NGHE, 10, 0.62)
	if not _sh.is_empty():
		var bob := -2.0 - 1.5 * absf(sin(_t * TAU * 1.0))
		_blit(_frame("mang", 4.0, 0), at + Vector2(0, bob), 0.0, SPOT_IRON_K, _sh["tam"])


# ---------------------------------------------------------------- lớp trên: khối mang / bay / tan

func _draw_top() -> void:
	if carry:
		if aim_to != Vector2.INF:
			_dotted(carry_at, aim_to, Color(UiKit.MUC, 0.7), 2.6)
			_dotted(carry_at, aim_to, UiKit.NGHE, 1.4)
		var big := 1.15 if aim_to != Vector2.INF else 1.0
		_blit(_frame("mang", 4.0, 0), carry_at, 0.0, big, _sh.get("tam", Vector2.ZERO))
	if flying:
		var rot := fly_dir.angle()
		_blit(_frame("bay", 1.0, 2), fly_at, rot, 1.15, _sh.get("tam_bay", Vector2.ZERO), fly_dir.x < 0.0)
	for tn in _tan:
		var t := float(tn["t"])
		var anims: Dictionary = _sh.get("anims", {})
		var fr: Array = anims.get("tan", [3, 4, 5])
		_blit(int(fr[mini(int(t * 8.0), fr.size() - 1)]), tn["pos"], 0.0, 1.0, _sh.get("tam", Vector2.ZERO), false,
			clampf((0.5 - t) / 0.15, 0.0, 1.0))


# ---------------------------------------------------------------- hình vẽ code

static func _arch(m: Vector2, hw: float, h: float) -> PackedVector2Array:
	var out := PackedVector2Array([m + Vector2(-hw, 0)])
	for i in 9:
		var a := PI + PI * float(i) / 8.0
		out.append(m + Vector2(cos(a) * hw, -h + hw + sin(a) * hw))
	out.append(m + Vector2(hw, 0))
	return out


func _flame(base: Vector2, hw: float, h: float, sway: float, col: Color, ink: bool) -> void:
	var tip := base + Vector2((sway - 0.5) * hw * 0.8, -h)
	var pts := PackedVector2Array([base + Vector2(-hw, 0), base + Vector2(-hw * 0.9, -h * 0.35), base + Vector2(-hw * 0.35, -h * 0.55),
		tip, base + Vector2(hw * 0.4, -h * 0.6), base + Vector2(hw * 0.95, -h * 0.3), base + Vector2(hw, 0)])
	draw_colored_polygon(pts, col)
	if ink:
		draw_polyline(pts, UiKit.MUC, 1.0)


func _spark(at: Vector2, s: float, a: float) -> void:
	var pts := PackedVector2Array([at + Vector2(0, -s * 2.0), at + Vector2(s * 0.7, 0), at + Vector2(0, s * 2.0), at + Vector2(-s * 0.7, 0)])
	var ink := PackedVector2Array([at + Vector2(0, -s * 2.0 - 0.8), at + Vector2(s * 0.7 + 0.8, 0), at + Vector2(0, s * 2.0 + 0.8),
		at + Vector2(-s * 0.7 - 0.8, 0)])
	draw_colored_polygon(ink, Color(UiKit.MUC, 0.9 * a))
	draw_colored_polygon(pts, Color(UiKit.NGHE, a))


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _dashed_ring(c: Vector2, r: float, width: float, col: Color, dashes: int, fill: float) -> void:
	var rot := _t * 0.8
	for i in dashes:
		var a0 := rot + TAU * float(i) / float(dashes)
		draw_arc(c, r, a0, a0 + TAU / float(dashes) * fill, 4, col, width)


func _dotted(from: Vector2, to: Vector2, col: Color, size: float) -> void:
	var d := to - from
	var n := int(d.length() / 7.0)
	if n <= 0:
		return
	var ph := fmod(_t * 3.0, 1.0)
	for i in n:
		var k := (float(i) + ph) / float(n)
		FxView.draw_dot(self, from + d * k, size * 0.5 + 0.5, col)
