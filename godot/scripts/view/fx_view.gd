class_name FxView
extends Node2D
## Hiệu ứng ngắn của thế giới (docs/02 §12, 06 §6): hoạt cảnh một lần từ tờ `fx/*.png` của luồng D (tia trúng, khói chết, nổ,
## sóng nước, vệt bọt, lấp lánh nhặt sò, vòng báo quái hiện), vòng vẽ bằng code (sóng Hóa Rồng, chặn đòn) và hạt `CPUParticles2D`
## dùng chung có trần **300 hạt** toàn màn (06 §6, 07 §8).
## Mọi hoạt cảnh vẽ trong MỘT `_draw()` (một canvas item → ít draw call); hạt là pool nút con. Tọa độ px phòng.
## WorldView dựng hai lớp: `under` (dưới nhân vật: sóng, vệt, vòng) và `over` (trên quái: trúng, khói, nổ, lấp lánh) + hạt.
## Chỉ hiển thị — không đọc/ghi mô phỏng.

const PARTICLE_CAP := 300
const PARTICLE_POOL := 24
const MAX_ANIMS := 96

## Tờ hiệu ứng: khóa ngắn → đường dẫn trong assets/ (số khung, fps đọc từ khung_hinh.json).
const SHEETS := {
	"trung": "fx/trung.png", "chet": "fx/chet.png", "no": "fx/no.png", "song": "fx/song_nuoc.png",
	"vet": "fx/vet_nuoc.png", "nhat": "fx/nhat.png", "bao": "fx/bao_truoc.png",
}

var _sheets: Dictionary = {}          # khóa → {tex, w, h, cols, fps, anims}
var _anims: Array[Dictionary] = []    # {key, frames: Array, fps, pos, t, rot, scale, alpha, loop_until}
var _rings: Array[Dictionary] = []    # {pos, r0, r1, t, total, col, width, rings}
var _stars: Array[Dictionary] = []    # {pos, r, t, total, col, rot} — chớp sao 4 tia tại điểm trúng (rõ trên nền cát)
var _particles: Array[CPUParticles2D] = []
var _particle_life: PackedFloat32Array = PackedFloat32Array()   # giây còn sống của từng nút hạt
var _particle_next: int = 0
var _with_particles: bool = false


## `particles` = lớp này có giữ pool hạt không (chỉ lớp trên).
func setup(frames: Dictionary, particles: bool) -> void:
	for k: String in SHEETS:
		var path: String = SHEETS[k]
		if not ResourceLoader.exists("res://assets/" + path):
			continue
		var meta: Dictionary = frames.get(path, {})
		var kh: Array = meta.get("khung", [16, 16])
		var fps: Variant = meta.get("fps_goi_y", 12)
		_sheets[k] = {"tex": load("res://assets/" + path), "w": int(kh[0]), "h": int(kh[1]), "cols": int(meta.get("cot", 1)),
			"fps": float(fps) if (fps is float or fps is int) else 12.0, "anims": meta.get("hoat_canh", {})}
	_with_particles = particles
	if particles:
		_particle_life.resize(PARTICLE_POOL)
		_particle_life.fill(0.0)
		for i in PARTICLE_POOL:
			var p := CPUParticles2D.new()
			p.emitting = false
			p.one_shot = true
			p.amount = 8
			p.lifetime = 0.45
			p.explosiveness = 1.0
			p.spread = 180.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 25.0
			p.initial_velocity_max = 60.0
			p.damping_min = 80.0
			p.damping_max = 120.0
			p.scale_amount_min = 1.0
			p.scale_amount_max = 2.0
			add_child(p)
			_particles.append(p)


func has_sheet(key: String) -> bool:
	return _sheets.has(key)


## Phát hoạt cảnh `key` (tên khóa SHEETS) tại `at`. `anim` = tên trong `hoat_canh` (mặc định "chay" hoặc mọi khung).
## `loop_s` > 0: lặp tới hết giây đó (vòng báo quái hiện). Trả false nếu thiếu hình.
func play(key: String, at: Vector2, anim: String = "", rot: float = 0.0, scale_k: float = 1.0, alpha: float = 1.0, loop_s: float = 0.0) -> bool:
	if not _sheets.has(key):
		return false
	var sh: Dictionary = _sheets[key]
	var anims: Dictionary = sh["anims"]
	var fr: Array = []
	if anim != "" and anims.has(anim):
		fr = anims[anim]
	elif anims.has("chay"):
		fr = anims["chay"]
	else:
		for i in int(sh["cols"]):
			fr.append(i)
	if _anims.size() >= MAX_ANIMS:
		_anims.pop_front()
	_anims.append({"key": key, "frames": fr, "fps": float(sh["fps"]), "pos": at, "t": 0.0, "rot": rot, "scale": scale_k,
		"alpha": alpha, "loop": loop_s})
	return true


## Vòng loang vẽ bằng code (06 §3.9: sóng nước Hóa Rồng, sóng Trống Đồng...): bán kính r0 → r1 trong `seconds`, `rings` vòng đồng tâm.
func ring(at: Vector2, r0: float, r1: float, seconds: float, col: Color, width: float = 2.0, rings: int = 1) -> void:
	_rings.append({"pos": at, "r0": r0, "r1": r1, "t": 0.0, "total": maxf(0.01, seconds), "col": col, "width": width, "rings": rings})


## Chớp sao 4 tia bán kính `r` (tia trúng đòn — tờ `fx/trung.png` nhỏ và màu đồng, lẫn với cát; sao trắng ngà viền tối đọc rõ).
func star(at: Vector2, r: float, seconds: float, col: Color, rot: float = 0.0) -> void:
	if _stars.size() >= MAX_ANIMS:
		_stars.pop_front()
	_stars.append({"pos": at, "r": r, "t": 0.0, "total": maxf(0.01, seconds), "col": col, "rot": rot})


## Nổ `n` hạt màu `cols` tại `at` (trần PARTICLE_CAP hạt đang sống trên màn — vượt thì bớt số hạt).
func burst(at: Vector2, cols: Array, n: int, speed: float = 1.0, life: float = 0.45) -> int:
	if not _with_particles:
		return 0
	var alive := alive_particles()
	var k := mini(n, PARTICLE_CAP - alive)
	if k <= 0:
		return 0
	var p := _particles[_particle_next]
	var idx := _particle_next
	_particle_next = (_particle_next + 1) % PARTICLE_POOL
	var g := Gradient.new()
	var c0: Color = cols[0] if cols.size() > 0 else UiKit.C_SAN_HO
	var c1: Color = cols[1] if cols.size() > 1 else c0.darkened(0.3)
	g.set_color(0, c0)
	g.set_color(1, Color(c1, 0.0))
	p.color_ramp = g
	p.amount = k
	p.lifetime = life
	p.initial_velocity_min = 25.0 * speed
	p.initial_velocity_max = 70.0 * speed
	p.position = at
	p.restart()
	_particle_life[idx] = life
	return k


## Số hạt đang sống (ước lượng theo các lần nổ chưa hết đời).
func alive_particles() -> int:
	var n := 0
	for i in _particles.size():
		if _particle_life[i] > 0.0:
			n += _particles[i].amount
	return n


func active_count() -> int:
	return _anims.size() + _rings.size() + _stars.size()


func clear() -> void:
	_anims.clear()
	_rings.clear()
	_stars.clear()


func _process(delta: float) -> void:
	var i := 0
	while i < _anims.size():
		var a := _anims[i]
		a["t"] = float(a["t"]) + delta
		var n := (a["frames"] as Array).size()
		var done := float(a["t"]) * float(a["fps"]) >= float(n)
		if float(a["loop"]) > 0.0:
			done = float(a["t"]) >= float(a["loop"])
		if done:
			_anims.remove_at(i)
		else:
			i += 1
	i = 0
	while i < _rings.size():
		var r := _rings[i]
		r["t"] = float(r["t"]) + delta
		if float(r["t"]) >= float(r["total"]):
			_rings.remove_at(i)
		else:
			i += 1
	i = 0
	while i < _stars.size():
		var st := _stars[i]
		st["t"] = float(st["t"]) + delta
		if float(st["t"]) >= float(st["total"]):
			_stars.remove_at(i)
		else:
			i += 1
	for j in _particle_life.size():
		_particle_life[j] = maxf(0.0, _particle_life[j] - delta)
	queue_redraw()


func _draw() -> void:
	for r in _rings:
		var k := float(r["t"]) / float(r["total"])
		var e := 1.0 - pow(1.0 - k, 2.0)   # chậm dần
		var col: Color = r["col"]
		for j in int(r["rings"]):
			var lag := float(j) * 0.18
			var kk := clampf((e - lag) / maxf(0.01, 1.0 - lag), 0.0, 1.0)
			if kk <= 0.0:
				continue
			var rad := lerpf(float(r["r0"]), float(r["r1"]), kk)
			var a := col.a * (1.0 - k) * (1.0 - 0.3 * j)
			draw_arc(r["pos"], rad, 0.0, TAU, 40, Color(col, a), float(r["width"]))
	for st in _stars:
		var k := float(st["t"]) / float(st["total"])
		var r := float(st["r"]) * (0.6 + 0.4 * (1.0 - k)) if k > 0.5 else float(st["r"]) * (0.7 + 0.6 * k)
		var c: Color = st["col"]
		var p: Vector2 = (st["pos"] as Vector2).round()
		var dirs := [Vector2.RIGHT, Vector2.DOWN]
		for d: Vector2 in dirs:
			var v := d.rotated(float(st["rot"])) * r
			draw_line(p - v, p + v, Color(UiKit.C_DEN, 0.55 * (1.0 - k)), 3.0)
		for d: Vector2 in dirs:
			var v := d.rotated(float(st["rot"])) * r
			draw_line(p - v, p + v, Color(c, 1.0 - k * k), 1.0)
		draw_circle(p, maxf(1.0, 2.0 * (1.0 - k)), Color(c, 1.0 - k))
	for a in _anims:
		var sh: Dictionary = _sheets[a["key"]]
		var fr: Array = a["frames"]
		var fi := int(float(a["t"]) * float(a["fps"]))
		fi = fi % fr.size() if float(a["loop"]) > 0.0 else mini(fi, fr.size() - 1)
		var c := int(fr[fi])
		var w := float(sh["w"])
		var h := float(sh["h"])
		var cols := int(sh["cols"])
		var src := Rect2((c % cols) * w, (c / cols) * h, w, h)
		var s := float(a["scale"])
		var rot := float(a["rot"])
		var at: Vector2 = a["pos"]
		if rot != 0.0:
			draw_set_transform(at.round(), rot, Vector2(s, s))
			draw_texture_rect_region(sh["tex"], Rect2(-w / 2.0, -h / 2.0, w, h), src, Color(1, 1, 1, float(a["alpha"])))
			draw_set_transform(Vector2.ZERO)
		else:
			var dest := Rect2((at - Vector2(w, h) * s / 2.0).round(), Vector2(w, h) * s)
			draw_texture_rect_region(sh["tex"], dest, src, Color(1, 1, 1, float(a["alpha"])))
