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
const FEATHER_SHEET := "dan/long_vu.png"  # 1.1 Lông Vũ / Áo Lông Tiên của Âu Cơ (BulletManager.F_LONG_VU): 16 hướng như lao
const F_LONG_VU := 1 << 13              # BulletManager.F_LONG_VU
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
## Story 007 vòng 2 (draw call ≤ 60, 07 §10): mỗi nhóm đạn là MỘT MultiMesh trên một ATLAS dựng lúc chạy (mỗi khung giữ đúng ảnh cũ, có
## đệm mép chống loang mipmap) + chỉ số khung theo INSTANCE_CUSTOM (shader `ATLAS_SHADER` tra ô UV). Trước: 16 MultiMesh theo hướng cho
## lao, 16 cho lao Sắt Nung, 8 khung rìu, 4 khung ngọc, 6 đĩa địch (loại × cỡ), 2 đuôi, 2 vầng lửa cáo — mỗi cái có viên là một draw call
## (soak 29/10: phòng trùm có build nhiều đạn ta 100–270 draw call). Nay tối đa 4: đuôi địch, vầng lửa cáo, đĩa địch, đạn ta.
var _tail_mm: MultiMeshInstance2D           # đuôi mọi loại đạn địch (khung = loại)
var _fox_mm: MultiMeshInstance2D            # vầng lửa cáo (khung = nhịp 0/1)
var _disc_mm: MultiMeshInstance2D           # đĩa đạn địch (khung = (loại × số_cỡ + hàng) × số_cột + cột nhấp)
var _player_mm: MultiMeshInstance2D         # mọi đạn ta: lao 16 hướng, lao Sắt Nung 16 hướng, rìu 8 khung, ngọc 4 khung
var _disc_cols: PackedInt32Array = PackedInt32Array()   # số cột nhấp của từng (loại × số_cỡ + hàng)
var _disc_base: PackedInt32Array = PackedInt32Array()   # chỉ số khung đầu của từng (loại × số_cỡ + hàng)
var _disc_size: PackedVector2Array = PackedVector2Array()  # cỡ quad (px logic) của từng (loại × số_cỡ + hàng)
var _enemy_sizes: PackedFloat32Array = PackedFloat32Array([6.0, 8.0, 10.0])
var _enemy_fps: float = 6.0
var _player_dirs: int = 16
var _lao_base: int = 0                      # khung đầu trong atlas đạn ta: lao, Sắt Nung, rìu, ngọc (−1 = không có tờ)
var _hot_base: int = 0
var _axe_base: int = -1
var _axe_n: int = 0
var _pearl_base: int = -1
var _feather_base: int = -1                 # khung đầu của lông (16 hướng), −1 = không có tờ (vẽ bằng lao)
var _feather_size: Vector2 = Vector2(12, 12)
var _pearl_n: int = 0
var _lao_size: Vector2 = Vector2(12, 12)    # cỡ quad px logic
var _hot_size: Vector2 = Vector2(12, 12)
var _axe_size: Vector2 = Vector2(28, 28)
var _pearl_size: Vector2 = Vector2(18, 18)
var _axe_fps: float = 16.0
var _pearl_fps: float = 12.0
var _t: float = 0.0
var _batches: int = 0

const ATLAS_PAD := 4                        # px đệm quanh mỗi khung (chép mép = như kẹp mép của texture riêng; mip 0–2 không loang)
const ATLAS_MAX := 64                       # số khung tối đa một atlas (mảng uniform của shader)
const ATLAS_SHADER_CODE := """shader_type canvas_item;
// BulletView (story 007 vòng 2): ô UV của khung INSTANCE_CUSTOM.x trong atlas — xy = góc, zw = cỡ (UV 0..1).
uniform vec4 o_khung[64];
void vertex() {
	vec4 r = o_khung[clamp(int(INSTANCE_CUSTOM.x + 0.5), 0, 63)];
	UV = r.xy + UV * r.zw;
}
"""
static var _atlas_shader: Shader


## Dựng MultiMesh. `frames` = khung_hinh.json, `enemy_parent` / `player_parent` = lớp vẽ (thứ tự vẽ do WorldView xếp).
func setup(frames: Dictionary, enemy_parent: Node2D, player_parent: Node2D) -> void:
	enemy_layer = enemy_parent
	player_layer = player_parent
	var first: Dictionary = frames.get(ENEMY_SHEETS[0], {})
	if first.has("co_theo_hang"):
		_enemy_sizes = PackedFloat32Array(first["co_theo_hang"])
	_enemy_fps = float(first.get("fps_goi_y", 6.0))
	enemy_vis_scale = float(first.get("ti_le_hien", 1.0))
	var tails: Array[Image] = []
	var discs: Array[Image] = []
	for sheet: String in ENEMY_SHEETS:
		var info: Dictionary = frames.get(sheet, {})
		var kp := UiKit.khung_px(info, Vector2i(10, 10))
		var k := UiKit.ti_le(info)
		var cols: int = int(info.get("cot", 2))
		var img := _load_image("res://assets/" + sheet)
		tails.append(_tail_image(img, kp))
		for row in _enemy_sizes.size():
			var cs := _tight_side(info.get("khung_theo_hang", []), row, kp)
			_disc_base.append(discs.size())
			_disc_cols.append(cols)
			_disc_size.append(Vector2(cs) * k * enemy_vis_scale)
			for col in cols:
				discs.append(img.get_region(Rect2i(col * kp.x + (kp.x - cs.x) / 2, row * kp.y + (kp.y - cs.y) / 2, cs.x, cs.y)))
	# Đuôi trước (vẽ dưới), rồi vầng lửa cáo, rồi đĩa.
	_tail_mm = _make_atlas_mmi(tails, _quad(TAIL_LEN, 4.0, -TAIL_LEN / 2.0), World.ENEMY_BULLET_CAP, enemy_layer)
	_fox_mm = _make_atlas_mmi([fox_corona_image(0), fox_corona_image(1)], _quad(FOX_W, FOX_H, -FOX_BACK), World.ENEMY_BULLET_CAP, enemy_layer)
	_disc_mm = _make_atlas_mmi(discs, _quad(1.0, 1.0), World.ENEMY_BULLET_CAP, enemy_layer)
	# Đạn ta: một atlas cho mọi loại (thứ tự khung: lao, Sắt Nung, rìu, ngọc).
	var pf: Array[Image] = []
	_lao_base = pf.size()
	_lao_size = _add_dir_frames(pf, frames, PLAYER_SHEET)
	_hot_base = _lao_base
	_hot_size = _lao_size
	if ResourceLoader.exists("res://assets/" + HOT_SHEET):
		_hot_base = pf.size()
		_hot_size = _add_dir_frames(pf, frames, HOT_SHEET)
	if ResourceLoader.exists("res://assets/" + AXE_SHEET):
		var ax: Dictionary = frames.get(AXE_SHEET, {})
		var akp := UiKit.khung_px(ax, Vector2i(112, 112))
		var acot := maxi(1, int(ax.get("cot", 8)))
		_axe_fps = float(ax.get("fps_goi_y", 16))
		_axe_size = Vector2(akp) * UiKit.ti_le(ax)
		var aimg := _load_image("res://assets/" + AXE_SHEET)
		_axe_base = pf.size()
		_axe_n = int(ax.get("so_khung", acot))
		for f in _axe_n:
			pf.append(aimg.get_region(Rect2i((f % acot) * akp.x, (f / acot) * akp.y, akp.x, akp.y)))
	if ResourceLoader.exists("res://assets/" + PEARL_SHEET):
		var pm: Dictionary = frames.get(PEARL_SHEET, {})
		var pkp := UiKit.khung_px(pm, Vector2i(72, 72))
		var pcot := maxi(1, int(pm.get("cot", 4)))
		_pearl_fps = float(pm.get("fps_goi_y", 12))
		_pearl_size = Vector2(pkp) * UiKit.ti_le(pm)
		var pimg := _load_image("res://assets/" + PEARL_SHEET)
		_pearl_base = pf.size()
		_pearl_n = int(pm.get("so_khung", pcot))
		for f in _pearl_n:
			pf.append(pimg.get_region(Rect2i((f % pcot) * pkp.x, (f / pcot) * pkp.y, pkp.x, pkp.y)))
	if ResourceLoader.exists("res://assets/" + FEATHER_SHEET):
		var dirs := _player_dirs
		_feather_base = pf.size()
		_feather_size = _add_dir_frames(pf, frames, FEATHER_SHEET)
		_player_dirs = dirs
	_player_mm = _make_atlas_mmi(pf, _quad(1.0, 1.0), World.PLAYER_BULLET_CAP, player_layer)


## Khung 16 hướng của tờ `sheet` thêm vào `out` (khung d ở ô ((d % cot) × w, (d / cot) × h) — D xếp 16 × 1 hay 8 × 2 đều đọc đúng); trả cỡ
## quad px logic.
func _add_dir_frames(out: Array[Image], frames: Dictionary, sheet: String) -> Vector2:
	var lao: Dictionary = frames.get(sheet, {})
	var kp := UiKit.khung_px(lao, Vector2i(12, 12))
	_player_dirs = int(lao.get("so_huong", 16))
	var cot := maxi(1, int(lao.get("cot", _player_dirs)))
	var limg := _load_image("res://assets/" + sheet)
	for d in _player_dirs:
		out.append(limg.get_region(Rect2i((d % cot) * kp.x, (d / cot) * kp.y, kp.x, kp.y)))
	return Vector2(kp) * UiKit.ti_le(lao)


## Xếp `imgs` (RGBA8) thành một atlas có đệm `ATLAS_PAD` (chép mép) → [ImageTexture có mipmap, PackedVector4Array ô UV]. Mỗi ô bắt đầu ở bội
## của 4 px. Ảnh trong ô giữ nguyên từng pixel (so với texture riêng của từng khung trước đây).
static func build_atlas(imgs: Array[Image]) -> Array:
	var cells: Array[Vector2i] = []
	var w := 0
	for im in imgs:
		var c := Vector2i(im.get_width() + 2 * ATLAS_PAD, im.get_height() + 2 * ATLAS_PAD)
		c = Vector2i(ceili(c.x / 4.0) * 4, ceili(c.y / 4.0) * 4)
		cells.append(c)
		w = maxi(w, c.x)
	# xếp kệ theo thứ tự; thử các bề rộng (bội của ô rộng nhất) và chọn diện tích atlas nhỏ nhất
	var best_w := w
	var best_area := -1
	for k in range(1, cells.size() + 1):
		var tw := w * k
		var x := 0
		var hh := 0
		var rh := 0
		for c in cells:
			if x + c.x > tw:
				x = 0
				hh += rh
				rh = 0
			x += c.x
			rh = maxi(rh, c.y)
		var area := tw * (hh + rh)
		if best_area < 0 or area < best_area:
			best_area = area
			best_w = tw
	var aw := best_w
	var pos: Array[Vector2i] = []
	var x := 0
	var y := 0
	var row_h := 0
	for c in cells:
		if x + c.x > aw:
			x = 0
			y += row_h
			row_h = 0
		pos.append(Vector2i(x, y))
		x += c.x
		row_h = maxi(row_h, c.y)
	var ah := y + row_h
	var atlas := Image.create(aw, maxi(8, ah), false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0, 0, 0, 0))
	var rects := PackedVector4Array()
	for i in imgs.size():
		var im := imgs[i]
		if im.get_format() != Image.FORMAT_RGBA8:
			im = im.duplicate() as Image
			im.convert(Image.FORMAT_RGBA8)
		var o := pos[i] + Vector2i(ATLAS_PAD, ATLAS_PAD)
		var iw := im.get_width()
		var ih := im.get_height()
		# đệm: chép mép (giống kẹp mép khi lấy mẫu một texture riêng)
		for py in range(-ATLAS_PAD, ih + ATLAS_PAD):
			var sy := clampi(py, 0, ih - 1)
			for px in range(-ATLAS_PAD, iw + ATLAS_PAD):
				if px >= 0 and px < iw and py >= 0 and py < ih:
					continue
				atlas.set_pixel(o.x + px, o.y + py, im.get_pixel(clampi(px, 0, iw - 1), sy))
		atlas.blit_rect(im, Rect2i(0, 0, iw, ih), o)
		rects.append(Vector4(float(o.x) / aw, float(o.y) / atlas.get_height(), float(iw) / aw, float(ih) / atlas.get_height()))
	atlas.generate_mipmaps()
	return [ImageTexture.create_from_image(atlas), rects]


static func atlas_shader() -> Shader:
	if _atlas_shader == null:
		_atlas_shader = Shader.new()
		_atlas_shader.code = ATLAS_SHADER_CODE
	return _atlas_shader


## MultiMesh một atlas: quad `mesh`, `cap` viên, khung theo INSTANCE_CUSTOM.x.
func _make_atlas_mmi(imgs: Array[Image], mesh: Mesh, cap: int, parent: Node2D) -> MultiMeshInstance2D:
	if imgs.size() > ATLAS_MAX:
		push_error("BulletView: atlas quá %d khung" % ATLAS_MAX)
		imgs = imgs.slice(0, ATLAS_MAX)
	var at: Array = build_atlas(imgs)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance2D.new()
	mmi.multimesh = mm
	mmi.texture = at[0]
	var mat := ShaderMaterial.new()
	mat.shader = atlas_shader()
	var r := PackedVector4Array(at[1])
	r.resize(ATLAS_MAX)
	mat.set_shader_parameter("o_khung", r)
	mmi.material = mat
	parent.add_child(mmi)
	return mmi


## Ô vừa khít của hàng cỡ `row` (`khung_theo_hang`, px texture, cắt giữa ô) — quad nhỏ hơn cho đạn nhỏ, đỡ tô thừa. Thiếu thì cả ô.
static func _tight_side(tight: Array, row: int, kp: Vector2i) -> Vector2i:
	if row < tight.size():
		var s := clampi(int(tight[row]), 1, mini(kp.x, kp.y))
		return Vector2i(s, s)
	return kp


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
	return img


## Đuôi: tam giác thuôn, màu lõi của tờ đạn (pixel có độ bão hoà cao nhất ở khung 0), alpha giảm dần về cuối (chỉ đạn — 06 §2).
static func _tail_image(img: Image, kp: Vector2i) -> Image:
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
	return t


static func _quad(w: float, h: float, ox: float = 0.0) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(ox - w / 2, -h / 2), Vector2(ox + w / 2, -h / 2), Vector2(ox + w / 2, h / 2), Vector2(ox - w / 2, h / 2)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Nhóm đĩa (loại × số_cỡ + hàng cỡ) của một viên địch bán kính `r`, loại `kind` (đã kẹp); lửa cáo (`fox`) to hơn một hàng.
func disc_group(r: float, kind: int, fox: bool) -> int:
	var row := _size_row(r)
	if fox:
		row = mini(_enemy_sizes.size() - 1, row + 1)
	return kind * _enemy_sizes.size() + row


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
	# Đạn địch + đuôi + vầng lửa cáo
	var bm := world.enemy_bullets
	var dmm := _disc_mm.multimesh
	var tmm := _tail_mm.multimesh
	var fmm := _fox_mm.multimesh
	var dc := 0
	var tc := 0
	var fc := 0
	var ff := float(int(_t * FOX_FPS) % 2)
	for i in bm.count:
		var k := clampi(bm.kind[i], 0, ENEMY_SHEETS.size() - 1)
		var fox := (bm.flags[i] & F_HOMING) != 0
		var b := disc_group(bm.radius[i], k, fox)
		var v := bm.vel[i]
		var p := bm.pos[i] - v * lag
		dmm.set_instance_transform_2d(dc, Transform2D(0.0, _disc_size[b], 0.0, p))
		dmm.set_instance_custom_data(dc, Color(_disc_base[b] + mini(col, _disc_cols[b] - 1), 0, 0, 0))
		dc += 1
		var sp := v.length()
		if fox:
			var ang := v.angle() if sp > 0.01 else -PI * 0.5
			fmm.set_instance_transform_2d(fc, Transform2D(ang, p))
			fmm.set_instance_custom_data(fc, Color(ff, 0, 0, 0))
			fc += 1
		if sp > TAIL_MIN_SPEED:
			var s := clampf(bm.radius[i] / 4.0, 0.75, 1.3) * enemy_vis_scale
			var sl := s * (FOX_TAIL_K if fox else 1.0)
			tmm.set_instance_transform_2d(tc, Transform2D(v.angle(), Vector2(sl, s), 0.0, p))
			tmm.set_instance_custom_data(tc, Color(k, 0, 0, 0))
			tc += 1
	dmm.visible_instance_count = dc
	tmm.visible_instance_count = tc
	fmm.visible_instance_count = fc
	# Đạn ta (lao 16 hướng: khung i = i × 22,5°, 0 sang phải, theo chiều kim đồng hồ màn hình)
	var pb := world.player_bullets
	var pmm := _player_mm.multimesh
	var step_angle := TAU / float(_player_dirs)
	var n := 0
	for i in pb.count:
		var v := pb.vel[i]
		var p := pb.pos[i] - v * lag
		var f := 0
		var sz := _lao_size
		var fl := pb.flags[i]
		if _axe_base >= 0 and (fl & F_AXE) != 0:
			f = _axe_base + (int(_t * _axe_fps) + i) % _axe_n
			sz = _axe_size
		elif _feather_base >= 0 and (fl & F_LONG_VU) != 0:
			f = _feather_base + posmod(roundi(atan2(v.y, v.x) / step_angle), _player_dirs)
			sz = _feather_size
		elif _pearl_base >= 0 and (fl & F_HOMING) != 0:
			f = _pearl_base + (int(_t * _pearl_fps) + i) % _pearl_n
			sz = _pearl_size
		else:
			var d := posmod(roundi(atan2(v.y, v.x) / step_angle), _player_dirs)
			if (fl & F_SAT_NUNG) != 0:
				f = _hot_base + d
				sz = _hot_size
			else:
				f = _lao_base + d
		pmm.set_instance_transform_2d(n, Transform2D(0.0, sz, 0.0, p))
		pmm.set_instance_custom_data(n, Color(f, 0, 0, 0))
		n += 1
	pmm.visible_instance_count = n
	_batches = (1 if dc > 0 else 0) + (1 if tc > 0 else 0) + (1 if fc > 0 else 0) + (1 if n > 0 else 0)


## Số viên lửa cáo đang vẽ vầng (test).
func fox_count() -> int:
	return _fox_mm.multimesh.visible_instance_count if _fox_mm != null else 0


## Số MultiMesh đang có viên (kiểm draw call) — mỗi nhóm một atlas: tối đa 4.
func active_batches() -> int:
	return _batches
