class_name BulletView
extends Node2D
## Vẽ đạn bằng MultiMeshInstance2D (docs/07 §8): một MultiMesh cho mỗi (loại, cỡ) đạn địch và một cho mỗi hướng của lao
## (đạn ta). Mỗi khung đọc thẳng mảng của BulletManager (`pos, vel, radius, kind, count`) — không Node mỗi viên, không gọi hàm
## làm đổi trạng thái mô phỏng. Số liệu tờ hình lấy từ `assets/khung_hinh.json` (luồng D).
## Khung nhấp (2 cột) đổi bằng cách thay texture của cả MultiMesh theo `fps_goi_y` — mọi viên nhấp cùng nhịp.

const ENEMY_SHEETS: PackedStringArray = ["dan/dan_dich_a.png", "dan/dan_dich_b.png"]
const PLAYER_SHEET := "dan/lao.png"

var enemy_layer: Node2D            # đạn địch: vẽ trên cùng (đọc được, 06 §2)
var player_layer: Node2D           # đạn ta: dưới quái/người
var _enemy_mmi: Array[MultiMeshInstance2D] = []     # chỉ số = loại × số_cỡ + hàng cỡ
var _enemy_frames: Array = []                       # [loại × số_cỡ + hàng][cột] → Texture2D
var _enemy_sizes: PackedFloat32Array = PackedFloat32Array([6.0, 8.0, 10.0])
var _enemy_fps: float = 6.0
var _player_mmi: Array[MultiMeshInstance2D] = []    # 16 hướng
var _player_dirs: int = 16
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
	for sheet: String in ENEMY_SHEETS:
		var info: Dictionary = frames.get(sheet, {})
		var fw: int = int((info.get("khung", [10, 10]) as Array)[0])
		var fh: int = int((info.get("khung", [10, 10]) as Array)[1])
		var cols: int = int(info.get("cot", 2))
		var img := _load_image("res://assets/" + sheet)
		for row in _enemy_sizes.size():
			var texs: Array[Texture2D] = []
			for col in cols:
				texs.append(_cut(img, Rect2i(col * fw, row * fh, fw, fh)))
			_enemy_frames.append(texs)
			_enemy_mmi.append(_make_mmi(texs[0], fw, fh, World.ENEMY_BULLET_CAP, enemy_layer))
	var lao: Dictionary = frames.get(PLAYER_SHEET, {})
	var lw: int = int((lao.get("khung", [12, 12]) as Array)[0])
	var lh: int = int((lao.get("khung", [12, 12]) as Array)[1])
	_player_dirs = int(lao.get("so_huong", 16))
	var limg := _load_image("res://assets/" + PLAYER_SHEET)
	for d in _player_dirs:
		_player_mmi.append(_make_mmi(_cut(limg, Rect2i(d * lw, 0, lw, lh)), lw, lh, World.PLAYER_BULLET_CAP, player_layer))


static func _load_image(path: String) -> Image:
	var tex := load(path) as Texture2D
	if tex == null:
		push_warning("BulletView: thiếu %s" % path)
		var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		im.fill(Color.MAGENTA)
		return im
	return tex.get_image()


static func _cut(img: Image, r: Rect2i) -> Texture2D:
	var sub := img.get_region(r)
	return ImageTexture.create_from_image(sub)


static func _quad(w: float, h: float) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-w / 2, -h / 2), Vector2(w / 2, -h / 2), Vector2(w / 2, h / 2), Vector2(-w / 2, h / 2)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


func _make_mmi(tex: Texture2D, w: int, h: int, cap: int, parent: Node2D) -> MultiMeshInstance2D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.mesh = _quad(w, h)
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
	# Đạn địch
	var counts := PackedInt32Array()
	counts.resize(_enemy_mmi.size())
	var bm := world.enemy_bullets
	var rows := _enemy_sizes.size()
	for i in bm.count:
		var k := clampi(bm.kind[i], 0, ENEMY_SHEETS.size() - 1)
		var b := k * rows + _size_row(bm.radius[i])
		var p := (bm.pos[i] - bm.vel[i] * lag).round()
		_enemy_mmi[b].multimesh.set_instance_transform_2d(counts[b], Transform2D(0.0, p))
		counts[b] += 1
	for b in _enemy_mmi.size():
		_enemy_mmi[b].multimesh.visible_instance_count = counts[b]
	# Đạn ta (lao 16 hướng: khung i = i × 22,5°, 0 sang phải, theo chiều kim đồng hồ màn hình)
	var pc := PackedInt32Array()
	pc.resize(_player_mmi.size())
	var pb := world.player_bullets
	var step_angle := TAU / float(_player_dirs)
	for i in pb.count:
		var v := pb.vel[i]
		var d := posmod(roundi(atan2(v.y, v.x) / step_angle), _player_dirs)
		var p := (pb.pos[i] - v * lag).round()
		_player_mmi[d].multimesh.set_instance_transform_2d(pc[d], Transform2D(0.0, p))
		pc[d] += 1
	for d in _player_mmi.size():
		_player_mmi[d].multimesh.visible_instance_count = pc[d]


## Số MultiMesh đang có viên (kiểm draw call).
func active_batches() -> int:
	var n := 0
	for m in _enemy_mmi:
		n += 1 if m.multimesh.visible_instance_count > 0 else 0
	for m in _player_mmi:
		n += 1 if m.multimesh.visible_instance_count > 0 else 0
	return n
