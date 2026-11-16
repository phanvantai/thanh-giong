class_name GuardView
extends Node2D
## Hộ vệ và vùng của kỹ năng M1 (review F M1 mục 1; giao-viec C → F.1): mỗi khung đọc `rc.world.skill_effects.visuals(w)`
## (`SkillEffects` của luồng C — chỉ đọc) và vẽ bằng tờ HD của luồng D:
##   `thuy_ran_nuoc` {pos}            → `ho_ve/ran_nuoc.png` (2 khung bơi, vẽ nhìn PHẢI, xoay theo hướng bơi quanh người)
##   `hoa_chim_lac` {pos, lao}         → `ho_ve/chim_lac.png` (`bay` / `lao`; lật theo hướng bay, lúc lao xoay theo hướng lao)
##   `thuy_nuoc_xoay` {pos, radius, left} → `fx/xoay_nuoc.png` (R 18 logic ở ti_le, nhân theo radius/18, mờ dần theo `left`)
##   `tk_trong_dong` / `hoa_lua_lan` {pos, radius, left} → vòng nổ: Trống Đồng = vòng nghệ có vành mực theo `radius` (vẽ code, 06 §3.9);
##     Lửa Lan: không vẽ ở đây (WorldView phát `fx/no.png` một lần ở `skill_proc`).
## Không ghi gì vào World; thiếu `skill_effects` / thiếu hình thì bỏ qua. Tọa độ px phòng (đã nội suy theo người chơi khi hộ vệ bám người).

const SNAKE := "ho_ve/ran_nuoc.png"
const BIRD := "ho_ve/chim_lac.png"
const VORTEX := "fx/xoay_nuoc.png"
const VORTEX_R := 18.0

var _t: float = 0.0
var _sheets: Dictionary = {}           # key → {tex, w, h, cols, fps, anims, k}
var _prev: Dictionary = {}             # "id#i" → vị trí khung trước (tính hướng)
var _dir: Dictionary = {}              # "id#i" → hướng giữ lại khi đứng yên
var _items: Array[Dictionary] = []
var _shift: Vector2 = Vector2.ZERO


func setup(frames: Dictionary) -> void:
	for key: String in [SNAKE, BIRD, VORTEX]:
		if not ResourceLoader.exists("res://assets/" + key):
			continue
		var meta: Dictionary = frames.get(key, {})
		var kp := UiKit.khung_px(meta)
		_sheets[key] = {"tex": load("res://assets/" + key), "w": float(kp.x), "h": float(kp.y), "cols": int(meta.get("cot", 1)),
			"fps": float(meta.get("fps_goi_y", 8)), "anims": meta.get("hoat_canh", {}), "k": UiKit.ti_le(meta)}


## Số mảnh đã gom ở khung vừa rồi (test).
func drawn_count() -> int:
	return _items.size()


func drawn_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for it in _items:
		out.append(str(it["id"]))
	return out


## `shift` = độ dời nội suy của người chơi (−vel·lag) — hộ vệ bám người dời theo để khỏi giật so với Long Quân.
func update_guards(w: World, delta: float, shift: Vector2 = Vector2.ZERO) -> void:
	_t += delta
	_shift = shift
	_items.clear()
	var se: Variant = w.get("skill_effects") if w != null else null
	if se == null or not (se as Object).has_method("visuals"):
		_redraw_gated()
		return
	var vis: Array = se.call("visuals", w)
	var counters := {}
	for v: Dictionary in vis:
		var id := str(v.get("id", ""))
		var n := int(counters.get(id, 0))
		counters[id] = n + 1
		var key := "%s#%d" % [id, n]
		var pos: Vector2 = v.get("pos", Vector2.ZERO)
		var prev: Vector2 = _prev.get(key, pos)
		var mv := pos - prev
		if mv.length_squared() > 0.01:
			_dir[key] = mv.normalized()
		_prev[key] = pos
		var d: Vector2 = _dir.get(key, Vector2.RIGHT)
		_items.append({"id": id, "pos": pos, "dir": d, "v": v})
	_redraw_gated()


var _drew: bool = true


## Perf: _draw chỉ vẽ `_items` — rỗng cả khung trước thì không vẽ lại (không có hộ vệ / vùng kỹ năng: phần lớn thời gian).
func _redraw_gated() -> void:
	var has := not _items.is_empty()
	if has or _drew:
		queue_redraw()
	_drew = has


func _frame_of(sh: Dictionary, anim: String) -> int:
	var anims: Dictionary = sh["anims"]
	var fr: Array = anims.get(anim, [0])
	return int(fr[int(_t * float(sh["fps"])) % fr.size()])


func _blit(sh: Dictionary, frame: int, at: Vector2, rot: float, flip: bool, scale_k: float, alpha: float, flip_v: bool = false) -> void:
	var w := float(sh["w"])
	var h := float(sh["h"])
	var cols := int(sh["cols"])
	var src := Rect2((frame % cols) * w, (frame / cols) * h, w, h)
	var s := float(sh["k"]) * scale_k
	draw_set_transform(at, rot, Vector2(-s if flip else s, -s if flip_v else s))
	draw_texture_rect_region(sh["tex"], Rect2(-w / 2.0, -h / 2.0, w, h), src, Color(1, 1, 1, alpha))


func _draw() -> void:
	for it in _items:
		var id := str(it["id"])
		var v: Dictionary = it["v"]
		var at: Vector2 = it["pos"]
		var d: Vector2 = it["dir"]
		match id:
			"thuy_ran_nuoc":
				if _sheets.has(SNAKE):
					_blit(_sheets[SNAKE], _frame_of(_sheets[SNAKE], "boi"), at + _shift, d.angle(), false, 1.0, 1.0)
			"hoa_chim_lac":
				if _sheets.has(BIRD):
					var lao := bool(v.get("lao", false))
					var sh: Dictionary = _sheets[BIRD]
					var f := _frame_of(sh, "lao" if lao else "bay")
					if lao:
						# lao: xoay theo hướng lao (hình nhìn phải); lao sang trái thì lật dọc để lưng chim luôn ở trên
						_blit(sh, f, at, d.angle(), false, 1.0, 1.0, d.x < 0.0)
					else:
						_blit(sh, f, at + _shift, 0.0, d.x < -0.05, 1.0, 1.0)
			"thuy_nuoc_xoay":
				if _sheets.has(VORTEX):
					var r := float(v.get("radius", VORTEX_R))
					var left := float(v.get("left", 1.0))
					var a := clampf(left / 0.4, 0.0, 1.0)
					_blit(_sheets[VORTEX], _frame_of(_sheets[VORTEX], "chay"), at, 0.0, false, r / VORTEX_R, 0.85 * a)
			"tk_trong_dong":
				var rr := float(v.get("radius", 64.0))
				var lf := float(v.get("left", 0.25))
				var k := 1.0 - clampf(lf / 0.3, 0.0, 1.0)
				var rad := lerpf(rr * 0.35, rr, 1.0 - pow(1.0 - k, 2.0))
				draw_set_transform(Vector2.ZERO)
				FxView.draw_ring(self, at, rad, 3.5, Color(UiKit.MUC, 0.8 * (1.0 - k)), 48)
				FxView.draw_ring(self, at, rad, 2.0, Color(UiKit.NGHE, 0.95 * (1.0 - k)), 48)
				# vòng chấm Đông Sơn trong
				for j in 16:
					var q := at + Vector2.RIGHT.rotated(TAU * j / 16.0) * rad * 0.82
					FxView.draw_dot(self, q, 1.5, Color(UiKit.NGHE, 0.8 * (1.0 - k)))
	draw_set_transform(Vector2.ZERO)
