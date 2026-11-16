class_name FxView
extends Node2D
## Hiệu ứng ngắn của thế giới (docs/02 §12, 06 §0 + §6, HUONG §6.3): hoạt cảnh một lần từ tờ `fx/*.png` HD của luồng D (trúng —
## sao 4 tia nghệ lõi trắng vành mực, chí mạng 6 tia son; quái chết = mực loang; nổ sao gãy khúc + vòng tiếp tuyến; nổ NHŨ chỉ cho
## bậc Thần / Song Kỹ / Hóa Rồng; sóng nước, vệt bọt, lấp lánh nhặt sò, vòng báo quái hiện, xoáy nước), vòng in bằng code (sóng
## Hóa Rồng, sóng Trống Đồng nghệ — vành mực ngoài + nét màu, không quầng mịn) và hạt mảnh mực/son/nghệ theo `mau_hat_hex` của quái —
## có trần **300 hạt** toàn màn (06 §6, 07 §8).
## Hạt: mô phỏng phần mềm trong nút này, vẽ bằng **một** MultiMeshInstance2D (một draw call cho cả 300 hạt). Trước đây mỗi lần nổ là
## một CPUParticles2D riêng (pool 32 nút → tới 32 draw call, review M1 F mục 2). Vẫn giữ `PARTICLE_POOL` "suất nổ": mỗi lần nổ chiếm
## một suất; hết suất thì ghi đè suất sắp hết đời nhất (hạt của suất đó bị bỏ).
## Tờ HD: cỡ vẽ = `khung_px × ti_le × scale` (`ti_le` 0,25 — ghi chú luồng D mục F.1). Mọi hoạt cảnh vẽ trong MỘT `_draw()` (một
## canvas item → ít draw call); hạt là một MultiMesh con. Tọa độ px phòng.
## **Nhũ vàng ≤ 5% màn** (06 §0.2): tối đa `NHU_MAX` (2) hoạt cảnh hàng `than` của `fx/no.png` cùng lúc; vượt thì hạ xuống hàng `chay`.
## WorldView dựng hai lớp: `under` (dưới nhân vật: sóng, vệt, vòng) và `over` (trên quái: trúng, mực loang, nổ) + hạt.
## Chỉ hiển thị — không đọc/ghi mô phỏng.

const PARTICLE_CAP := 300
const PARTICLE_POOL := 32
const MAX_ANIMS := 96
const NHU_MAX := 2
const NHU_SCALE_MAX := 1.8              # trần scale của nổ nhũ: NHU_MAX × nhũ lớn nhất của một khung × scale² ≤ 5% màn (test)

## Tờ hiệu ứng: khóa ngắn → đường dẫn trong assets/ (số khung, fps, ti_le đọc từ khung_hinh.json).
const SHEETS := {
	"trung": "fx/trung.png", "chet": "fx/chet.png", "no": "fx/no.png", "song": "fx/song_nuoc.png",
	"vet": "fx/vet_nuoc.png", "nhat": "fx/nhat.png", "bao": "fx/bao_truoc.png", "xoay": "fx/xoay_nuoc.png",
	"sem": "fx/chay_sem.png", "troi": "fx/bot_troi.png", "no_vo": "fx/no_vo_dau.png",
}
## Thứ tự vẽ theo TỜ (review M1 F: Hóa Rồng 65 draw call trên Pixel 3): hoạt cảnh vẽ gom theo tờ — mọi `vet` liền nhau, rồi `song`…
## — mỗi tờ một lô thay vì đổi tờ mỗi lần xen kẽ. Trong cùng tờ giữ thứ tự thêm vào. Lớp dưới: sóng → vệt → xoáy → báo; lớp trên:
## mực loang (dưới) → trúng → nổ → lấp lánh (trên cùng). Vòng in bằng code (không texture) vẽ hết một lượt trước mọi tờ.
## `sem` (vết cháy sém vò dầu, giữ 4 s) dưới cùng; `troi` (bọt xoắn Thuồng Luồng trồi) cùng lớp sóng; `no_vo` (vò dầu nổ) sau `no` (D lượt 3).
const DRAW_ORDER: Array[String] = ["sem", "song", "troi", "vet", "xoay", "bao", "chet", "trung", "no", "no_vo", "nhat"]

var _sheets: Dictionary = {}          # khóa → {tex, w, h, cols, fps, anims, k}
var _anims: Array[Dictionary] = []    # {key, frames: Array, fps, pos, t, rot, scale, alpha, loop, nhu}
var _rings: Array[Dictionary] = []    # {pos, r0, r1, t, total, col, width, rings, ink}
var _particle_life: PackedFloat32Array = PackedFloat32Array()   # giây còn sống của từng suất nổ (0 = rảnh)
var _particle_n: PackedInt32Array = PackedInt32Array()          # số hạt của lần nổ đang sống ở từng suất
## Hạt đang sống (mảng song song, xóa bằng đổi chỗ với hạt cuối).
var _p_pos := PackedVector2Array()
var _p_vel := PackedVector2Array()
var _p_age := PackedFloat32Array()
var _p_life := PackedFloat32Array()
var _p_damp := PackedFloat32Array()
var _p_size := PackedFloat32Array()
var _p_rot := PackedFloat32Array()
var _p_c0 := PackedColorArray()
var _p_c1 := PackedColorArray()
var _p_slot := PackedInt32Array()
var _hat: MultiMeshInstance2D
var _rng := RandomNumberGenerator.new()          # RNG riêng của view (không chạm RNG mô phỏng)
var _particle_next: int = 0
var _with_particles: bool = false


## `particles` = lớp này có giữ pool hạt không (chỉ lớp trên).
func setup(frames: Dictionary, particles: bool) -> void:
	for k: String in SHEETS:
		var path: String = SHEETS[k]
		if not ResourceLoader.exists("res://assets/" + path):
			continue
		var meta: Dictionary = frames.get(path, {})
		var kh := UiKit.khung_px(meta)
		var fps: Variant = meta.get("fps_goi_y", 12)
		_sheets[k] = {"tex": load("res://assets/" + path), "w": kh.x, "h": kh.y, "cols": int(meta.get("cot", 1)),
			"fps": float(fps) if (fps is float or fps is int) else 12.0, "anims": meta.get("hoat_canh", {}),
			"k": UiKit.ti_le(meta)}
	_with_particles = particles
	if particles:
		_particle_life.resize(PARTICLE_POOL)
		_particle_life.fill(0.0)
		_particle_n.resize(PARTICLE_POOL)
		_particle_n.fill(0)
		_rng.seed = 20261018
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_2D
		mm.use_colors = true
		mm.mesh = BulletView._quad(1.0, 1.0)
		mm.instance_count = PARTICLE_CAP
		mm.visible_instance_count = 0
		_hat = MultiMeshInstance2D.new()
		_hat.name = "Hat"
		_hat.multimesh = mm
		add_child(_hat)


func has_sheet(key: String) -> bool:
	return _sheets.has(key)


## Cỡ một khung của tờ `key` ở scale 1 (px logic) — Vector2.ZERO nếu thiếu.
func sheet_size(key: String) -> Vector2:
	if not _sheets.has(key):
		return Vector2.ZERO
	var sh: Dictionary = _sheets[key]
	return Vector2(float(sh["w"]), float(sh["h"])) * float(sh["k"])


## Số hoạt cảnh nhũ (hàng `than`) đang chạy.
func nhu_count() -> int:
	var n := 0
	for a in _anims:
		if bool(a.get("nhu", false)):
			n += 1
	return n


## Phát hoạt cảnh `key` (tên khóa SHEETS) tại `at`. `anim` = tên trong `hoat_canh` (mặc định "chay" hoặc mọi khung).
## `loop_s` > 0: lặp tới hết giây đó (vòng báo quái hiện). Trả false nếu thiếu hình. `anim == "than"` (nhũ) chỉ khi còn suất NHU_MAX.
func play(key: String, at: Vector2, anim: String = "", rot: float = 0.0, scale_k: float = 1.0, alpha: float = 1.0, loop_s: float = 0.0) -> bool:
	if not _sheets.has(key):
		return false
	var sh: Dictionary = _sheets[key]
	var anims: Dictionary = sh["anims"]
	var an := anim
	var sk := scale_k
	if an == "than" and nhu_count() >= NHU_MAX:
		an = "chay"
	if an == "than":
		sk = minf(sk, NHU_SCALE_MAX)
	var fr: Array = []
	if an != "" and anims.has(an):
		fr = anims[an]
	elif anims.has("chay"):
		fr = anims["chay"]
	else:
		for i in int(sh["cols"]):
			fr.append(i)
	if _anims.size() >= MAX_ANIMS:
		_anims.pop_front()
	_anims.append({"key": key, "frames": fr, "fps": float(sh["fps"]), "pos": at, "t": 0.0, "rot": rot, "scale": sk,
		"alpha": alpha, "loop": loop_s, "nhu": an == "than"})
	queue_redraw()
	return true


## Vòng in bằng code (06 §3.9: sóng nước Hóa Rồng, sóng Trống Đồng...): bán kính r0 → r1 trong `seconds`, `rings` vòng đồng tâm.
## `ink` = vành mực ngoài nét màu (luật in: nét màu luôn có bản mực đỡ, không quầng mờ).
func ring(at: Vector2, r0: float, r1: float, seconds: float, col: Color, width: float = 2.0, rings: int = 1, ink: bool = true) -> void:
	_rings.append({"pos": at, "r0": r0, "r1": r1, "t": 0.0, "total": maxf(0.01, seconds), "col": col, "width": width,
		"rings": rings, "ink": ink})
	queue_redraw()


## Nổ `n` hạt màu `cols` tại `at` (trần PARTICLE_CAP hạt đang sống trên màn — vượt thì bớt số hạt). Chọn nút đã hết đời trước;
## pool đầy thì ghi đè nút sắp hết đời nhất (số hạt của nút đó trừ khỏi đếm). Trả số hạt đã nổ.
func burst(at: Vector2, cols: Array, n: int, speed: float = 1.0, life: float = 0.45) -> int:
	if not _with_particles:
		return 0
	var idx := -1
	for j in PARTICLE_POOL:
		var c := (_particle_next + j) % PARTICLE_POOL
		if _particle_life[c] <= 0.0:
			idx = c
			break
	if idx < 0:
		idx = 0
		for j in PARTICLE_POOL:
			if _particle_life[j] < _particle_life[idx]:
				idx = j
		_particle_life[idx] = 0.0
		_particle_n[idx] = 0
	_drop_slot(idx)   # hạt sót của lần nổ cũ ở suất này (sai số làm tròn đời) không bị tính sang lần mới
	var k := mini(n, PARTICLE_CAP - alive_particles())
	if k <= 0:
		return 0
	_particle_next = (idx + 1) % PARTICLE_POOL
	var c0: Color = cols[0] if cols.size() > 0 else UiKit.MUC
	var c1: Color = cols[1] if cols.size() > 1 else c0
	# Nổ một lần (như CPUParticles2D cũ: explosiveness 1, spread 180): mọi hướng, 25–70 px/s × speed, cản 80–120 px/s²,
	# mảnh 1–2,2 px xoay 0–90°.
	for _i in k:
		_p_pos.append(at)
		_p_vel.append(Vector2.RIGHT.rotated(_rng.randf() * TAU) * _rng.randf_range(25.0, 70.0) * speed)
		_p_age.append(0.0)
		_p_life.append(life)
		_p_damp.append(_rng.randf_range(80.0, 120.0))
		_p_size.append(_rng.randf_range(1.0, 2.2))
		_p_rot.append(deg_to_rad(_rng.randf_range(0.0, 90.0)))
		_p_c0.append(c0)
		_p_c1.append(c1)
		_p_slot.append(idx)
	_particle_life[idx] = life
	_particle_n[idx] = k
	return k


## Bỏ mọi hạt của suất `slot` (suất bị ghi đè).
func _drop_slot(slot: int) -> void:
	var i := 0
	while i < _p_pos.size():
		if _p_slot[i] == slot:
			_kill_particle(i)
		else:
			i += 1


## Xóa hạt i bằng đổi chỗ với hạt cuối.
func _kill_particle(i: int) -> void:
	var last := _p_pos.size() - 1
	if i != last:
		_p_pos[i] = _p_pos[last]
		_p_vel[i] = _p_vel[last]
		_p_age[i] = _p_age[last]
		_p_life[i] = _p_life[last]
		_p_damp[i] = _p_damp[last]
		_p_size[i] = _p_size[last]
		_p_rot[i] = _p_rot[last]
		_p_c0[i] = _p_c0[last]
		_p_c1[i] = _p_c1[last]
		_p_slot[i] = _p_slot[last]
	_p_pos.resize(last)
	_p_vel.resize(last)
	_p_age.resize(last)
	_p_life.resize(last)
	_p_damp.resize(last)
	_p_size.resize(last)
	_p_rot.resize(last)
	_p_c0.resize(last)
	_p_c1.resize(last)
	_p_slot.resize(last)


## Màu hạt theo tuổi k ∈ [0, 1]: hai màu in rời (không pha mịn) — nửa đầu đời màu 1, nửa sau màu 2, mờ dần ở 15% cuối.
static func particle_color(c0: Color, c1: Color, k: float) -> Color:
	if k < 0.5:
		return c0
	if k < 0.85:
		return c1
	return Color(c1, c1.a * clampf((1.0 - k) / 0.15, 0.0, 1.0))


## Bước hạt (trọng lực 40 px/s², cản tuyến tính) rồi đổ vào MultiMesh — một draw call.
func _step_particles(delta: float) -> void:
	var i := 0
	while i < _p_pos.size():
		var age := _p_age[i] + delta
		if age >= _p_life[i]:
			_kill_particle(i)
			continue
		_p_age[i] = age
		var v := _p_vel[i] + Vector2(0, 40) * delta
		var sp := v.length()
		if sp > 0.0001:
			v = v / sp * maxf(0.0, sp - _p_damp[i] * delta)
		_p_vel[i] = v
		_p_pos[i] += v * delta
		i += 1
	if _hat == null:
		return
	var mm := _hat.multimesh
	var n := mini(_p_pos.size(), PARTICLE_CAP)
	for j in n:
		var sz := _p_size[j]
		mm.set_instance_transform_2d(j, Transform2D(_p_rot[j], Vector2(sz, sz), 0.0, _p_pos[j]))
		mm.set_instance_color(j, particle_color(_p_c0[j], _p_c1[j], _p_age[j] / maxf(0.001, _p_life[j])))
	mm.visible_instance_count = n


## Số hạt đang vẽ trong MultiMesh (test).
func drawn_particles() -> int:
	return _p_pos.size()


## Số hạt đang sống (tổng số hạt của các lần nổ chưa hết đời).
func alive_particles() -> int:
	var n := 0
	for i in _particle_life.size():
		if _particle_life[i] > 0.0:
			n += _particle_n[i]
	return n


func active_count() -> int:
	return _anims.size() + _rings.size()


func clear() -> void:
	_anims.clear()
	_rings.clear()
	queue_redraw()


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
	for j in _particle_life.size():
		_particle_life[j] = maxf(0.0, _particle_life[j] - delta)
		if _particle_life[j] <= 0.0:
			_particle_n[j] = 0
	if _with_particles:
		_step_particles(delta)
	# Perf: _draw chỉ vẽ `_rings` + `_anims` (hạt là MultiMesh con) — rỗng cả khung trước thì không vẽ lại. play / ring / clear tự xin vẽ.
	var has := not _anims.is_empty() or not _rings.is_empty()
	if has or _drew:
		queue_redraw()
	_drew = has


var _drew: bool = true


## Vòng tròn nét dày `width` bằng `segments` tứ giác draw_primitive — gom lô được (draw_arc dày là một polyline = một draw call riêng;
## sóng kết thúc Hóa Rồng 3 vòng × 2 nét = 6 draw call). Các tứ giác chung cạnh, không chồng → alpha đều.
static func draw_ring(c: CanvasItem, center: Vector2, r: float, width: float, col: Color, segments: int = 40) -> void:
	if r <= 0.0 or width <= 0.0 or col.a <= 0.0:
		return
	var cols := PackedColorArray([col, col, col, col])
	var r0 := maxf(0.0, r - width / 2.0)
	var r1 := r + width / 2.0
	var prev := Vector2.RIGHT
	for i in segments:
		var d := Vector2.RIGHT.rotated(TAU * float(i + 1) / float(segments))
		c.draw_primitive(PackedVector2Array([center + prev * r0, center + d * r0, center + d * r1, center + prev * r1]), cols,
			PackedVector2Array())
		prev = d


## Chấm in nhỏ (thoi 4 đỉnh, draw_primitive — gom lô) thay draw_circle (mỗi cái một draw call).
static func draw_dot(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	c.draw_primitive(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]),
		PackedColorArray([col, col, col, col]), PackedVector2Array())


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
			var a := col.a * (1.0 - k * k) * (1.0 - 0.3 * j)
			var w := float(r["width"]) * (1.0 - 0.3 * kk)
			if bool(r["ink"]):
				draw_ring(self, r["pos"], rad, w + 1.5, Color(UiKit.MUC, a * 0.85))
			draw_ring(self, r["pos"], rad, w, Color(col, a))
	for key in DRAW_ORDER:
		for a in _anims:
			if a["key"] == key:
				_draw_anim(a)
	draw_set_transform(Vector2.ZERO)


## Thứ tự tờ của các hoạt cảnh như `_draw` sẽ vẽ (test: mỗi tờ một khối liền).
func draw_sequence() -> Array[String]:
	var out: Array[String] = []
	for key in DRAW_ORDER:
		for a in _anims:
			if a["key"] == key:
				out.append(key)
	return out


func _draw_anim(a: Dictionary) -> void:
	var sh: Dictionary = _sheets[a["key"]]
	var fr: Array = a["frames"]
	var fi := int(float(a["t"]) * float(a["fps"]))
	fi = fi % fr.size() if float(a["loop"]) > 0.0 else mini(fi, fr.size() - 1)
	var c := int(fr[fi])
	var w := float(sh["w"])
	var h := float(sh["h"])
	var cols := int(sh["cols"])
	var src := Rect2((c % cols) * w, (c / cols) * h, w, h)
	var s := float(a["scale"]) * float(sh["k"])
	var rot := float(a["rot"])
	var at: Vector2 = a["pos"]
	draw_set_transform(at, rot, Vector2(s, s))
	draw_texture_rect_region(sh["tex"], Rect2(-w / 2.0, -h / 2.0, w, h), src, Color(1, 1, 1, float(a["alpha"])))
