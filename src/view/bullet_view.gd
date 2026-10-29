class_name BulletView
extends Node2D
## Vẽ đạn bằng MultiMeshInstance2D (docs/07 §8, 06 §0.3 "đạn vẫn MultiMesh, chỉ đổi texture"): một MultiMesh cho mỗi (loại, cỡ) đạn
## địch, một cho mỗi hướng của lao (đạn ta) và của lao Sắt Nung (`SkillEffects.F_SAT_NUNG`). Mỗi khung đọc thẳng mảng của BulletManager
## (`pos, vel, radius, kind, flags, count`) — không Node mỗi viên, không gọi hàm làm đổi trạng thái mô phỏng.
## Tờ HD ×4 (khung_hinh.json, luồng D): quad = ô vừa khít `khung_theo_hang[hàng] × ti_le` px logic (đĩa 3 vòng: vành mực + quầng
## điệp + lõi; ô 56 px texture, đĩa r 4 → 48 px → 12 px logic). Khung nhấp (2 cột) đổi bằng cách thay texture của cả MultiMesh theo `fps_goi_y` — mọi viên nhấp cùng nhịp.
## **Đuôi mờ theo hướng bay** của đạn địch (HUONG §6.1): một MultiMesh đuôi cho mỗi loại, quad xoay theo vận tốc, vẽ DƯỚI đĩa; texture
## đuôi sinh lúc chạy từ đúng màu lõi của tờ đạn (màu đạn dành riêng — chỉ nằm trên đạn).

const ENEMY_SHEETS: PackedStringArray = ["dan/dan_dich_a.png", "dan/dan_dich_b.png"]
const PLAYER_SHEET := "dan/lao.png"
const HOT_SHEET := "dan/lao_sat_nung.png"
const F_SAT_NUNG := 1 << 6              # SkillEffects.F_SAT_NUNG (luồng C, cờ đạn ta bit 6)
const AXE_SHEET := "dan/riu.png"
const PEARL_SHEET := "dan/long_chau.png"  # Long Châu (đạn TA có F_HOMING, 02 §6): ngọc nước, khung xoáy theo thời gian (như rìu)
const F_AXE := 16                       # BulletManager.F_AXE: viên là Rìu Xéo → tờ xoay dan/riu.png (khung theo thời gian, không theo hướng)
const TAIL_LEN := 15.0                  # px logic sau tâm đạn (phần trong đĩa bị đĩa che; lộ ra ~8 px)
## Hệ số vẽ đĩa đạn địch so với tờ (`ti_le_hien` trong khung_hinh.json). Tờ D sửa lượt 2 đã vẽ đĩa đúng cỡ mockup (bán kính ngoài 4r + 6 px
## texture: vành mực 3 px + quầng 3,5 px ngoài hitbox) nên = 1 — vẽ 1 : 1. Trước đây F nhân ×1,4 cho tờ cũ vẽ đúng đường kính hitbox.
var enemy_vis_scale: float = 1.0
const TAIL_MIN_SPEED := 20.0            # đạn gần đứng yên (đạn treo) thì không đuôi
## **Lửa cáo** (đạn lái `BulletManager.F_HOMING` của Cáo Ba Đuôi / Hồ Tinh, chơi thử 29/10 B lỗi 1: "nhỏ, vàng cam như rìu / lao của
## người chơi, giết tôi 3/3 lần"): vẫn là đĩa đạn địch lõi hồng #FF3C8E (màu lõi dành riêng, 06 §2) nhưng to một hàng cỡ (10 px thay 8 —
## hitbox lõi không đổi), có **vầng lửa cáo** (LUA_CAO #D8642E viền mực, 3 lưỡi lửa kéo về sau theo hướng bay, nhấp 2 khung) ở DƯỚI đĩa,
## và đuôi dài ×`FOX_TAIL_K`. Vàng nghệ vẫn chỉ của vũ khí người chơi. Vầng sinh lúc chạy (`fox_corona_image`), không cần tờ mới.
const F_HOMING := 4                     # BulletManager.F_HOMING
const FOX_FIRE := Color("#D8642E")      # LUA_CAO (kg_mau / 06 §2 bảng màu) — chỉ ở vành, không phải lõi
const FOX_RED := Color("#BE3A26")       # SON — gốc lưỡi lửa
const FOX_INK := Color("#1C1814")       # MUC
const FOX_W := 28.0                     # quad vầng (px logic): dài theo hướng bay
const FOX_H := 20.0
const FOX_BACK := 4.0                   # tâm đạn nằm trước tâm quad ngần này px (lưỡi lửa ở sau)
const FOX_TAIL_K := 1.6
const FOX_FPS := 10.0
var _fox_mmi: Array[MultiMeshInstance2D] = []       # 2 khung vầng lửa cáo

var enemy_layer: Node2D            # đạn địch: vẽ trên cùng (đọc được, 06 §2)
var player_layer: Node2D           # đạn ta: dưới quái/người
var _enemy_mmi: Array[MultiMeshInstance2D] = []     # chỉ số = loại × số_cỡ + hàng cỡ
var _enemy_frames: Array = []                       # [loại × số_cỡ + hàng][cột] → Texture2D
var _tail_mmi: Array[MultiMeshInstance2D] = []      # đuôi theo loại
var _enemy_sizes: PackedFloat32Array = PackedFloat32Array([6.0, 8.0, 10.0])
var _enemy_fps: float = 6.0
var _player_mmi: Array[MultiMeshInstance2D] = []    # 16 hướng lao thường
var _hot_mmi: Array[MultiMeshInstance2D] = []       # 16 hướng lao Sắt Nung
var _player_dirs: int = 16
var _axe_mmi: Array[MultiMeshInstance2D] = []       # 8 khung xoay Rìu Xéo (rỗng nếu thiếu tờ → rìu vẽ bằng lao như cũ)
var _axe_fps: float = 16.0
var _pearl_mmi: Array[MultiMeshInstance2D] = []     # 4 khung xoáy ngọc Long Châu (rỗng nếu thiếu tờ → vẽ bằng lao như cũ)
var _pearl_fps: float = 12.0
var _t: float = 0.0
var _col: int = -1


## Dựng MultiMesh. `frames` = khung_hinh.json, `enemy_parent` / `player_parent` = lớp vẽ (thứ tự vẽ do WorldView xếp).
func setup(frames: Dictionary, enemy_parent: Node2D, player_parent: Node2D) -> void:
	enemy_layer = enemy_parent
	player_layer = player_parent
	var first: Dictionary = frames.get(ENEMY_SHEETS[0], {})
	if first.has("co_theo_hang"):
		_enemy_sizes = PackedFloat32Array(first["co_theo_hang"])
	_enemy_fps = float(first.get("fps_goi_y", 6.0))
	enemy_vis_scale = float(first.get("ti_le_hien", 1.0))
	var tight: Array = first.get("khung_theo_hang", [])
	var tails: Array[Texture2D] = []
	for sheet: String in ENEMY_SHEETS:
		var info: Dictionary = frames.get(sheet, {})
		var kp := UiKit.khung_px(info, Vector2i(10, 10))
		var cols: int = int(info.get("cot", 2))
		var img := _load_image("res://assets/" + sheet)
		tails.append(_tail_texture(img, kp))
		for row in _enemy_sizes.size():
			var texs: Array[Texture2D] = []
			var cs := _tight_side(tight, row, kp)
			for col in cols:
				texs.append(_cut(img, Rect2i(col * kp.x + (kp.x - cs.x) / 2, row * kp.y + (kp.y - cs.y) / 2, cs.x, cs.y)))
			_enemy_frames.append(texs)
	# Đuôi trước (vẽ dưới), rồi vầng lửa cáo, rồi đĩa.
	for i in ENEMY_SHEETS.size():
		var tmm := _make_mmi(tails[i], TAIL_LEN, 4.0, World.ENEMY_BULLET_CAP, enemy_layer, -TAIL_LEN / 2.0)
		_tail_mmi.append(tmm)
	for f in 2:
		var ftex := ImageTexture.create_from_image(fox_corona_image(f))
		_fox_mmi.append(_make_mmi(ftex, FOX_W, FOX_H, World.ENEMY_BULLET_CAP, enemy_layer, -FOX_BACK))
	for i in _enemy_frames.size():
		var sheet := ENEMY_SHEETS[i / _enemy_sizes.size()]
		var info: Dictionary = frames.get(sheet, {})
		var kp := UiKit.khung_px(info, Vector2i(10, 10))
		var k := UiKit.ti_le(info)
		var cs := _tight_side(info.get("khung_theo_hang", []), i % _enemy_sizes.size(), kp)
		var texs: Array = _enemy_frames[i]
		_enemy_mmi.append(_make_mmi(texs[0], cs.x * k * enemy_vis_scale, cs.y * k * enemy_vis_scale, World.ENEMY_BULLET_CAP, enemy_layer))
	_player_mmi = _make_dir_set(frames, PLAYER_SHEET)
	_hot_mmi = _make_dir_set(frames, HOT_SHEET) if ResourceLoader.exists("res://assets/" + HOT_SHEET) else _player_mmi
	if ResourceLoader.exists("res://assets/" + AXE_SHEET):
		var ax: Dictionary = frames.get(AXE_SHEET, {})
		var akp := UiKit.khung_px(ax, Vector2i(112, 112))
		var ak := UiKit.ti_le(ax)
		var acot := maxi(1, int(ax.get("cot", 8)))
		_axe_fps = float(ax.get("fps_goi_y", 16))
		var aimg := _load_image("res://assets/" + AXE_SHEET)
		for f in int(ax.get("so_khung", acot)):
			var src := Rect2i((f % acot) * akp.x, (f / acot) * akp.y, akp.x, akp.y)
			_axe_mmi.append(_make_mmi(_cut(aimg, src), akp.x * ak, akp.y * ak, World.PLAYER_BULLET_CAP, player_layer))
	if ResourceLoader.exists("res://assets/" + PEARL_SHEET):
		var pm: Dictionary = frames.get(PEARL_SHEET, {})
		var pkp := UiKit.khung_px(pm, Vector2i(72, 72))
		var pk := UiKit.ti_le(pm)
		var pcot := maxi(1, int(pm.get("cot", 4)))
		_pearl_fps = float(pm.get("fps_goi_y", 12))
		var pimg := _load_image("res://assets/" + PEARL_SHEET)
		for f in int(pm.get("so_khung", pcot)):
			var src := Rect2i((f % pcot) * pkp.x, (f / pcot) * pkp.y, pkp.x, pkp.y)
			_pearl_mmi.append(_make_mmi(_cut(pimg, src), pkp.x * pk, pkp.y * pk, World.PLAYER_BULLET_CAP, player_layer))


## Ô vừa khít của hàng cỡ `row` (`khung_theo_hang`, px texture, cắt giữa ô) — quad nhỏ hơn cho đạn nhỏ, đỡ tô thừa. Thiếu thì cả ô.
static func _tight_side(tight: Array, row: int, kp: Vector2i) -> Vector2i:
	if row < tight.size():
		var s := clampi(int(tight[row]), 1, mini(kp.x, kp.y))
		return Vector2i(s, s)
	return kp


## Tờ 16 hướng: khung d ở ô ((d % cot) × w, (d / cot) × h) — D xếp 16 × 1 hay 8 × 2 đều đọc đúng (`cot` thiếu = `so_huong`).
func _make_dir_set(frames: Dictionary, sheet: String) -> Array[MultiMeshInstance2D]:
	var out: Array[MultiMeshInstance2D] = []
	var lao: Dictionary = frames.get(sheet, {})
	var kp := UiKit.khung_px(lao, Vector2i(12, 12))
	var k := UiKit.ti_le(lao)
	_player_dirs = int(lao.get("so_huong", 16))
	var cot := maxi(1, int(lao.get("cot", _player_dirs)))
	var limg := _load_image("res://assets/" + sheet)
	for d in _player_dirs:
		var src := Rect2i((d % cot) * kp.x, (d / cot) * kp.y, kp.x, kp.y)
		out.append(_make_mmi(_cut(limg, src), kp.x * k, kp.y * k, World.PLAYER_BULLET_CAP, player_layer))
	return out


static func _load_image(path: String) -> Image:
	var tex := load(path) as Texture2D if ResourceLoader.exists(path) else null
	if tex == null:
		push_warning("BulletView: thiếu %s" % path)
		var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		im.fill(Color.MAGENTA)
		return im
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	if img.has_mipmaps():
		img.clear_mipmaps()
	return img


static func _cut(img: Image, r: Rect2i) -> Texture2D:
	var sub := img.get_region(r)
	sub.generate_mipmaps()
	return ImageTexture.create_from_image(sub)


## Vầng lửa cáo khung `frame` (0/1), ảnh ×4 (112 × 80 px = FOX_W × FOX_H logic), đạn bay sang phải (+x), tâm đạn ở (FOX_W/2 + FOX_BACK) px
## logic từ mép trái: vòng lửa quanh đĩa (lộ ra ngoài đĩa 6,5 → 8,4 logic) + 3 lưỡi lửa kéo về sau (trái) gợn theo khung, viền mực 1 px logic.
## Màu: LUA_CAO (vành), SON (gốc lưỡi, sát đĩa) — không có màu lõi đạn (lõi là đĩa hồng vẽ đè lên).
static func fox_corona_image(frame: int) -> Image:
	var k := 4.0
	var w := int(FOX_W * k)
	var h := int(FOX_H * k)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := (FOX_W * 0.5 + FOX_BACK) * k
	var cy := float(h) * 0.5
	var ph := 0.6 if frame == 1 else 0.0
	for y in h:
		for x in w:
			var dx := (float(x) + 0.5 - cx) / k
			var dy := (float(y) + 0.5 - cy) / k
			var r := sqrt(dx * dx + dy * dy)
			# trường "trong lửa": vòng quanh đĩa ∪ 3 lưỡi phía sau (dx < 0)
			var inside := 8.4 - r                                 # vành lửa lộ ra ngoài đĩa (đĩa 10 px: bán kính ngoài 6,5)
			if dx < 0.0:
				var back := -dx                                  # 0 → ~15 px logic
				for j in 3:
					var lane := (float(j) - 1.0) * 3.6 + sin(back * 0.5 + ph * TAU + float(j) * 1.7) * 1.2
					var half := 3.0 * maxf(0.0, 1.0 - back / (15.0 - float(j % 2) * 2.5 + ph * 1.5))
					if half > 0.0:
						inside = maxf(inside, half - absf(dy - lane * minf(1.0, back / 5.0)))
			if inside <= -1.0:
				continue
			var col: Color
			if inside < 0.0:
				col = Color(FOX_INK, 1.0 + inside)               # viền mực 1 px logic, mờ ra ngoài
			elif r < 8.0 and inside > 1.6:
				col = FOX_RED if dx < -1.0 else FOX_FIRE
			else:
				col = FOX_FIRE
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return img


## Đuôi: tam giác thuôn, màu lõi của tờ đạn (pixel có độ bão hoà cao nhất ở khung 0), alpha giảm dần về cuối (chỉ đạn — 06 §2).
static func _tail_texture(img: Image, kp: Vector2i) -> Texture2D:
	var core := Color(1, 0.24, 0.56)
	var best := -1.0
	for y in kp.y:
		for x in kp.x:
			var c := img.get_pixel(x, y)
			if c.a > 0.9 and c.s * c.v > best:
				best = c.s * c.v
				core = c
	var w := 36
	var h := 20
	var t := Image.create(w, h, false, Image.FORMAT_RGBA8)
	t.fill(Color(0, 0, 0, 0))
	for x in w:
		var u := float(x) / float(w - 1)          # 0 = đuôi xa, 1 = sát đạn
		var half := 0.5 * float(h) * (0.15 + 0.85 * u)
		for y in h:
			var dy := absf(float(y) + 0.5 - float(h) / 2.0)
			if dy <= half:
				var edge := clampf(half - dy, 0.0, 1.0)
				t.set_pixel(x, y, Color(core, 0.75 * u * edge))
	t.generate_mipmaps()
	return ImageTexture.create_from_image(t)


static func _quad(w: float, h: float, ox: float = 0.0) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(ox - w / 2, -h / 2), Vector2(ox + w / 2, -h / 2), Vector2(ox + w / 2, h / 2), Vector2(ox - w / 2, h / 2)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## `ox` = dời quad theo trục x (đuôi: quad nằm hẳn sau tâm, x ∈ [−w, 0], để xoay quanh tâm đạn).
func _make_mmi(tex: Texture2D, w: float, h: float, cap: int, parent: Node2D, ox: float = 0.0) -> MultiMeshInstance2D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.mesh = _quad(w, h, ox)
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance2D.new()
	mmi.multimesh = mm
	mmi.texture = tex
	parent.add_child(mmi)
	return mmi


## Hàng cỡ gần nhất với đường kính 2r.
func _size_row(r: float) -> int:
	var best := 0
	var best_d := INF
	for i in _enemy_sizes.size():
		var d := absf(_enemy_sizes[i] - 2.0 * r)
		if d < best_d:
			best_d = d
			best = i
	return best


## Cập nhật mỗi khung. `lag` = phần bước còn thiếu (1 − alpha nội suy) × DT: vẽ ở pos − vel·lag.
func update_bullets(world: World, lag: float, delta: float) -> void:
	_t += delta
	var col := int(_t * _enemy_fps) % 2
	if col != _col:
		_col = col
		for i in _enemy_mmi.size():
			var texs: Array = _enemy_frames[i]
			_enemy_mmi[i].texture = texs[mini(col, texs.size() - 1)]
	# Đạn địch + đuôi
	var counts := PackedInt32Array()
	counts.resize(_enemy_mmi.size())
	var tcounts := PackedInt32Array()
	tcounts.resize(_tail_mmi.size())
	var bm := world.enemy_bullets
	var rows := _enemy_sizes.size()
	var fc := 0
	var ff := int(_t * FOX_FPS) % 2
	for i in bm.count:
		var k := clampi(bm.kind[i], 0, ENEMY_SHEETS.size() - 1)
		var fox := (bm.flags[i] & F_HOMING) != 0
		var row := _size_row(bm.radius[i])
		if fox:
			row = mini(rows - 1, row + 1)
		var b := k * rows + row
		var v := bm.vel[i]
		var p := bm.pos[i] - v * lag
		_enemy_mmi[b].multimesh.set_instance_transform_2d(counts[b], Transform2D(0.0, p))
		counts[b] += 1
		var sp := v.length()
		if fox and not _fox_mmi.is_empty():
			var ang := v.angle() if sp > 0.01 else -PI * 0.5
			_fox_mmi[ff].multimesh.set_instance_transform_2d(fc, Transform2D(ang, p))
			fc += 1
		if sp > TAIL_MIN_SPEED:
			var s := clampf(bm.radius[i] / 4.0, 0.75, 1.3) * enemy_vis_scale
			var sl := s * (FOX_TAIL_K if fox else 1.0)
			_tail_mmi[k].multimesh.set_instance_transform_2d(tcounts[k], Transform2D(v.angle(), Vector2(sl, s), 0.0, p))
			tcounts[k] += 1
	for b in _enemy_mmi.size():
		_enemy_mmi[b].multimesh.visible_instance_count = counts[b]
	for k in _tail_mmi.size():
		_tail_mmi[k].multimesh.visible_instance_count = tcounts[k]
	for f in _fox_mmi.size():
		_fox_mmi[f].multimesh.visible_instance_count = fc if f == ff else 0
	# Đạn ta (lao 16 hướng: khung i = i × 22,5°, 0 sang phải, theo chiều kim đồng hồ màn hình)
	var pc := PackedInt32Array()
	pc.resize(_player_mmi.size())
	var hc := PackedInt32Array()
	hc.resize(_hot_mmi.size())
	var pb := world.player_bullets
	var step_angle := TAU / float(_player_dirs)
	var split := _hot_mmi != _player_mmi
	var ac := PackedInt32Array()
	ac.resize(_axe_mmi.size())
	var qc := PackedInt32Array()
	qc.resize(_pearl_mmi.size())
	for i in pb.count:
		var v := pb.vel[i]
		var d := posmod(roundi(atan2(v.y, v.x) / step_angle), _player_dirs)
		var p := pb.pos[i] - v * lag
		if not _axe_mmi.is_empty() and (pb.flags[i] & F_AXE) != 0:
			var f := (int(_t * _axe_fps) + i) % _axe_mmi.size()
			_axe_mmi[f].multimesh.set_instance_transform_2d(ac[f], Transform2D(0.0, p))
			ac[f] += 1
		elif not _pearl_mmi.is_empty() and (pb.flags[i] & F_HOMING) != 0:
			var q := (int(_t * _pearl_fps) + i) % _pearl_mmi.size()
			_pearl_mmi[q].multimesh.set_instance_transform_2d(qc[q], Transform2D(0.0, p))
			qc[q] += 1
		elif split and (pb.flags[i] & F_SAT_NUNG) != 0:
			_hot_mmi[d].multimesh.set_instance_transform_2d(hc[d], Transform2D(0.0, p))
			hc[d] += 1
		else:
			_player_mmi[d].multimesh.set_instance_transform_2d(pc[d], Transform2D(0.0, p))
			pc[d] += 1
	for d in _player_mmi.size():
		_player_mmi[d].multimesh.visible_instance_count = pc[d]
	if split:
		for d in _hot_mmi.size():
			_hot_mmi[d].multimesh.visible_instance_count = hc[d]
	for f in _axe_mmi.size():
		_axe_mmi[f].multimesh.visible_instance_count = ac[f]
	for f in _pearl_mmi.size():
		_pearl_mmi[f].multimesh.visible_instance_count = qc[f]


## Số viên lửa cáo đang vẽ vầng (test).
func fox_count() -> int:
	var n := 0
	for m in _fox_mmi:
		n += m.multimesh.visible_instance_count
	return n


## Số MultiMesh đang có viên (kiểm draw call).
func active_batches() -> int:
	var n := 0
	for m in _enemy_mmi:
		n += 1 if m.multimesh.visible_instance_count > 0 else 0
	for m in _tail_mmi:
		n += 1 if m.multimesh.visible_instance_count > 0 else 0
	for m in _fox_mmi:
		n += 1 if m.multimesh.visible_instance_count > 0 else 0
	for m in _player_mmi:
		n += 1 if m.multimesh.visible_instance_count > 0 else 0
	if _hot_mmi != _player_mmi:
		for m in _hot_mmi:
			n += 1 if m.multimesh.visible_instance_count > 0 else 0
	for m in _axe_mmi:
		n += 1 if m.multimesh.visible_instance_count > 0 else 0
	for m in _pearl_mmi:
		n += 1 if m.multimesh.visible_instance_count > 0 else 0
	return n
