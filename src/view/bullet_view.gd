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
const F_AXE := 16                       # BulletManager.F_AXE: viên là Rìu Xéo → tờ xoay dan/riu.png (khung theo thời gian, không theo hướng)
const TAIL_LEN := 15.0                  # px logic sau tâm đạn (phần trong đĩa bị đĩa che; lộ ra ~8 px)
## Hệ số vẽ đĩa đạn địch so với tờ (`ti_le_hien` trong khung_hinh.json). Tờ D sửa lượt 2 đã vẽ đĩa đúng cỡ mockup (bán kính ngoài 4r + 6 px
## texture: vành mực 3 px + quầng 3,5 px ngoài hitbox) nên = 1 — vẽ 1 : 1. Trước đây F nhân ×1,4 cho tờ cũ vẽ đúng đường kính hitbox.
var enemy_vis_scale: float = 1.0
const TAIL_MIN_SPEED := 20.0            # đạn gần đứng yên (đạn treo) thì không đuôi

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
	# Đuôi trước (vẽ dưới), rồi đĩa.
	for i in ENEMY_SHEETS.size():
		var tmm := _make_mmi(tails[i], TAIL_LEN, 4.0, World.ENEMY_BULLET_CAP, enemy_layer, -TAIL_LEN / 2.0)
		_tail_mmi.append(tmm)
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
	for i in bm.count:
		var k := clampi(bm.kind[i], 0, ENEMY_SHEETS.size() - 1)
		var b := k * rows + _size_row(bm.radius[i])
		var v := bm.vel[i]
		var p := bm.pos[i] - v * lag
		_enemy_mmi[b].multimesh.set_instance_transform_2d(counts[b], Transform2D(0.0, p))
		counts[b] += 1
		var sp := v.length()
		if sp > TAIL_MIN_SPEED:
			var s := clampf(bm.radius[i] / 4.0, 0.75, 1.3) * enemy_vis_scale
			_tail_mmi[k].multimesh.set_instance_transform_2d(tcounts[k], Transform2D(v.angle(), Vector2(s, s), 0.0, p))
			tcounts[k] += 1
	for b in _enemy_mmi.size():
		_enemy_mmi[b].multimesh.visible_instance_count = counts[b]
	for k in _tail_mmi.size():
		_tail_mmi[k].multimesh.visible_instance_count = tcounts[k]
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
	for i in pb.count:
		var v := pb.vel[i]
		var d := posmod(roundi(atan2(v.y, v.x) / step_angle), _player_dirs)
		var p := pb.pos[i] - v * lag
		if not _axe_mmi.is_empty() and (pb.flags[i] & F_AXE) != 0:
			var f := (int(_t * _axe_fps) + i) % _axe_mmi.size()
			_axe_mmi[f].multimesh.set_instance_transform_2d(ac[f], Transform2D(0.0, p))
			ac[f] += 1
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


## Số MultiMesh đang có viên (kiểm draw call).
func active_batches() -> int:
	var n := 0
	for m in _enemy_mmi:
		n += 1 if m.multimesh.visible_instance_count > 0 else 0
	for m in _tail_mmi:
		n += 1 if m.multimesh.visible_instance_count > 0 else 0
	for m in _player_mmi:
		n += 1 if m.multimesh.visible_instance_count > 0 else 0
	if _hot_mmi != _player_mmi:
		for m in _hot_mmi:
			n += 1 if m.multimesh.visible_instance_count > 0 else 0
	for m in _axe_mmi:
		n += 1 if m.multimesh.visible_instance_count > 0 else 0
	return n
