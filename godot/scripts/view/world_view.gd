class_name WorldView
extends Node2D
## Vẽ World của RunController (docs/07 §3.1, §8; docs/05 §1): phòng tile, cửa đồng, viền trang trí, bóng, người chơi, quái
## (pool 16 Sprite2D), đạn (BulletView — MultiMesh), báo trước (TelegraphView), vòng sáng hiện quái, thanh máu nhỏ, số nổi, hạt.
## Chỉ ĐỌC trạng thái mô phỏng + nghe `rc.events_emitted` (âm thanh, juice, số nổi). Không sửa World.
##
## Tọa độ: nút này đặt ở độ lệch phòng (05 §1: giữa ngang, mép trên ở y = 40 + đệm an toàn) cộng rung màn; con vẽ theo px phòng.
## Nội suy (07 §8): vẽ ở `pos − vel · (1 − alpha) · DT` với alpha = `rc.interpolation_alpha()` (vị trí bước trước ≈ pos − vel·DT).
## Số liệu khung (hoạt cảnh, tâm, chân, luật tile) đọc từ `assets/khung_hinh.json` (luồng D) — không viết cứng.

const T := 16
const ROOM_W := 256
const ROOM_H := 416
const HUD_H := 40.0
const SPAWN_STEPS_FULL := 36.0            # vòng sáng 0,6 s (02 §5) — chỉ để tính độ mờ
const ENEMY_POOL := 16
const POPUP_POOL := 24
const POPUP_INK_PAD := 2.0                # px logic viền phông số tràn ngang ngoài cỡ Label (xem _ink_box)
const PARTICLE_POOL := 8
const PLAYER_POPUP_RISE := 14.0           # đáy nhãn "Né!" = tâm hitbox − 14 − 6 px: trên đỉnh sprite (tâm − 14) và thanh máu (tâm − 17)
const FRAMES_PATH := "res://assets/khung_hinh.json"
const KEY_PLAYER := "nhan_vat/long_quan.png"
const KEY_TILES := "tiles/c1_tiles.png"   # M1+: chọn theo chương (`bang_mau` của chuong.json)
const KEY_DOOR := "tiles/cua_dong.png"
const KEY_SHADOW := "fx/bong.png"
const FLASH_SHADER := "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tCOLOR = vec4(mix(c.rgb, vec3(1.0), 0.9), c.a * COLOR.a);\n}\n"
## Màu hạt theo tên màu bảng chủ (khung_hinh.json › mau_hat).
const PALETTE := {"san_ho": "#D97A63", "do_son": "#B23A2A", "tom_sang": "#EBA488", "bot": "#CDEFE7", "ngoc": "#3FB5A8",
	"giay_diep": "#EFE6CF", "vang_hoa_hoe": "#E0A93A"}

var rc: RunController
var frames: Dictionary = {}
var room_offset: Vector2 = Vector2(7, 40)
var safe_top: float = 0.0
var juice: Juice
var show_numbers: bool = true
var sound_enabled: bool = true

var _tiles_tex: Texture2D
var _shadow_tex: Texture2D
var _tile_cols: int = 8
var _border: Node2D
var _tiles: Node2D
var _door: Sprite2D
var _shadows: Node2D
var _telegraph: TelegraphView
var _player_bullets: Node2D
var _entities: Node2D
var _player: Sprite2D
var _enemy_sprites: Array[Sprite2D] = []
var _enemy_bullets: Node2D
var _overlay: Node2D
var _popups: Node2D
var _bullets: BulletView
var _flash_mat: ShaderMaterial
var _popup_labels: Array[Label] = []
var _popup_age: PackedFloat32Array = PackedFloat32Array()
var _popup_from: PackedVector2Array = PackedVector2Array()
var _popup_next: int = 0
var _player_popup: int = -1               # ô pool đang giữ nhãn "Né!" trên đầu người chơi (-1: không có)
var _particles: Array[CPUParticles2D] = []
var _particle_next: int = 0
var _enemy_info: Dictionary = {}          # kind → {tex, w, h, cols, tam, anims, fps, colors} hoặc {} nếu thiếu hình

var _grid_ref: Grid = null
var _water_frame: int = -1
var _spike_frame: int = -1
var _t: float = 0.0
var _door_open_t: float = -1.0
var _player_state: int = -1
var _player_state_t: float = 0.0
var _player_hit_t: float = -10.0
var _player_base: Vector2 = Vector2.ZERO
var _boss_layer: bool = false
var _drawn_enemies: Array[Enemy] = []
var _pending: bool = false               # World chưa dựng phòng (mở lại lượt đang chờ hồi sinh) — xem room_pending()
var _lag: float = 0.0                    # phần nội suy của khung vừa vẽ (main.gd dùng cho tọa độ đạn trong ảnh chụp)


func _ready() -> void:
	if rc == null:
		rc = get_parent() as RunController
	juice = Juice.new(rc)
	var txt := FileAccess.get_file_as_string(FRAMES_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	frames = parsed if parsed is Dictionary else {}
	_tiles_tex = load("res://assets/" + KEY_TILES) as Texture2D
	_shadow_tex = load("res://assets/" + KEY_SHADOW) as Texture2D
	_tile_cols = int((frames.get(KEY_TILES, {}) as Dictionary).get("cot", 8))
	var shader := Shader.new()
	shader.code = FLASH_SHADER
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = shader
	_build_layers()
	if rc != null:
		rc.events_emitted.connect(_on_events)


func _layer(n: String) -> Node2D:
	var l := Node2D.new()
	l.name = n
	add_child(l)
	return l


func _build_layers() -> void:
	_border = _layer("Border")
	_border.draw.connect(_draw_border)
	_tiles = _layer("Tiles")
	_tiles.draw.connect(_draw_tiles)
	_door = Sprite2D.new()
	_door.name = "Door"
	_door.centered = false
	_door.texture = load("res://assets/" + KEY_DOOR) as Texture2D
	_door.hframes = int((frames.get(KEY_DOOR, {}) as Dictionary).get("cot", 4))
	_door.visible = false
	add_child(_door)
	_shadows = _layer("Shadows")
	_shadows.draw.connect(_draw_shadows)
	_telegraph = TelegraphView.new()
	_telegraph.name = "Telegraphs"
	add_child(_telegraph)
	_player_bullets = _layer("PlayerBullets")
	_entities = _layer("Entities")
	_entities.y_sort_enabled = true
	var pinfo: Dictionary = frames.get(KEY_PLAYER, {})
	_player = Sprite2D.new()
	_player.name = "Player"
	_player.texture = load("res://assets/" + KEY_PLAYER) as Texture2D
	_player.centered = false
	_player.hframes = int(pinfo.get("cot", 10))
	_player.vframes = int(pinfo.get("hang", 3))
	var tam: Array = pinfo.get("tam_hitbox", [12, 14])
	_player.offset = -Vector2(float(tam[0]), float(tam[1]))
	_entities.add_child(_player)
	for i in ENEMY_POOL:
		var s := Sprite2D.new()
		s.centered = false
		s.visible = false
		_entities.add_child(s)
		_enemy_sprites.append(s)
	# Thứ tự vẽ (con sau đè con trước): … Entities → Overlay (vòng hiện quái, thanh máu) → Popups (số nổi, "Né!", hạt)
	# → EnemyBullets TRÊN CÙNG của thế giới (02 §5.2, 06 §4 mục 5: đạn địch không bao giờ bị che; chỉ HUD nằm trên).
	_overlay = _layer("Overlay")
	_overlay.draw.connect(_draw_overlay)
	_popups = _layer("Popups")
	for i in POPUP_POOL:
		var l := UiKit.number_label("")
		l.visible = false
		_popups.add_child(l)
		_popup_labels.append(l)
	_popup_age.resize(POPUP_POOL)
	_popup_age.fill(99.0)
	_popup_from.resize(POPUP_POOL)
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
		_popups.add_child(p)
		_particles.append(p)
	_enemy_bullets = _layer("EnemyBullets")
	_bullets = BulletView.new()
	_bullets.name = "BulletView"
	add_child(_bullets)
	_bullets.setup(frames, _enemy_bullets, _player_bullets)


# =====================================================================================================
# Mỗi khung
# =====================================================================================================

func _process(delta: float) -> void:
	if rc == null or rc.world == null:
		return
	_t += delta
	_layout()
	juice.update(delta)
	position = room_offset + juice.offset
	var w := rc.world
	_telegraph.world = w
	var pending := room_pending(w)
	if w.grid != _grid_ref or pending != _pending:
		_grid_ref = w.grid
		_pending = pending
		_tiles.queue_redraw()
		_border.queue_redraw()
	var wf := int(_t * float((frames.get(KEY_TILES, {}) as Dictionary).get("fps_nuoc", 6))) % 4
	var sf := int(_t * float((frames.get(KEY_TILES, {}) as Dictionary).get("fps_gai", 2))) % 2
	if wf != _water_frame or sf != _spike_frame:
		_water_frame = wf
		_spike_frame = sf
		_tiles.queue_redraw()
	var lag := 0.0
	if w.phase == World.Phase.PLAYING and not rc.paused:
		lag = (1.0 - rc.interpolation_alpha()) * World.DT
	_lag = lag
	_update_player(w, lag)
	_update_enemies(w, lag)
	_bullets.update_bullets(w, lag, delta)
	_telegraph.visible = not _pending
	_update_door(w)
	_update_popups(delta)
	_update_boss_music(w)
	_shadows.queue_redraw()
	_overlay.queue_redraw()


## Đặt phòng giữa ngang, mép trên dưới dải HUD (05 §1). Viewport có thể rộng/cao hơn 270 × 480 (aspect expand).
func _layout() -> void:
	var vp := UiKit.view_size(self)
	var nx := floorf((vp.x - ROOM_W) / 2.0)
	var ny := HUD_H + safe_top
	if nx != room_offset.x or ny != room_offset.y:
		room_offset = Vector2(nx, ny)
		_border.queue_redraw()


## Px phòng → px logic màn hình (không tính rung).
func room_to_screen(p: Vector2) -> Vector2:
	return p + room_offset


## Phần nội suy (giây) WorldView dùng ở khung vừa vẽ: vật thể vẽ ở `(pos − vel · lag).round()`.
func draw_lag() -> float:
	return _lag


## Vị trí vẽ (px phòng, đã làm tròn như BulletView) của viên đạn địch thứ i — ảnh chụp ghi đúng chỗ người thấy (07 §9.5).
func enemy_bullet_draw_pos(i: int) -> Vector2:
	var bm := rc.world.enemy_bullets
	return (bm.pos[i] - bm.vel[i] * _lag).round()


## World chưa dựng phòng: mở lại lượt lưu lúc đang chờ hồi sinh (World.restore để lưới trống, người chơi DEAD ở (0, 0),
## phòng chỉ dựng sau khi hồi sinh). Khi đó view không vẽ phòng giả mà vẽ "nước dâng quanh" (05 §4.8).
## TẠM: đọc cờ nội bộ `_pending_room_build` — đã đề nghị luồng A công khai `is_room_pending()` (giao-viec.md).
static func room_pending(w: World) -> bool:
	if w == null:
		return false
	if w.has_method("is_room_pending"):
		return bool(w.call("is_room_pending"))
	return bool(w.get("_pending_room_build"))


## Đang vẽ cảnh "chưa có phòng" (test + main.gd).
func is_showing_pending_room() -> bool:
	return _pending


## Cửa đồng đang hiện: {tex, src, dest} (dest = px logic màn hình, gồm rung) — HUD vẽ lại phần cửa nhô lên dải HUD.
func door_draw_info() -> Dictionary:
	if _door == null or not _door.visible or _door.texture == null:
		return {}
	var fw := float(_door.texture.get_width()) / float(maxi(1, _door.hframes))
	var fh := float(_door.texture.get_height()) / float(maxi(1, _door.vframes))
	var src := Rect2(float(_door.frame % _door.hframes) * fw, float(_door.frame / _door.hframes) * fh, fw, fh)
	return {"tex": _door.texture, "src": src, "dest": Rect2(position + _door.position, Vector2(fw, fh))}


func _update_player(w: World, lag: float) -> void:
	var p := w.player
	var pinfo: Dictionary = frames.get(KEY_PLAYER, {})
	var anims: Dictionary = pinfo.get("hoat_canh", {})
	var fps: Dictionary = pinfo.get("fps_goi_y", {})
	if p.state != _player_state:
		_player_state = p.state
		_player_state_t = _t
	var el := _t - _player_state_t
	var up := p.facing.y < -0.2
	var sfx := "_len" if up else "_xuong"
	var frame := 0
	var bob := 0
	match p.state:
		Player.State.DEAD:
			var l: Array = anims.get("chet", [20])
			frame = int(l[mini(int(el * float(fps.get("chet", 6))), l.size() - 1)])
		Player.State.WINDUP:
			var l: Array = anims.get("nem" + sfx, [6])
			frame = int(l[0])
		Player.State.ATTACKING:
			var l: Array = anims.get("nem" + sfx, [6, 7, 8])
			frame = int(l[mini(1 + int(el * float(fps.get("nem", 16))), l.size() - 1)])
		Player.State.MOVING:
			var l: Array = anims.get("chay" + sfx, [2, 3, 4, 5])
			var i := int(el * float(fps.get("chay", 10))) % l.size()
			frame = int(l[i])
			bob = -1 if i % 2 == 1 else 0     # nhún 1 px bằng code (khung chạy không vẽ sẵn, 06 §1)
		_:
			var l: Array = anims.get("dung" + sfx, [0, 1])
			frame = int(l[int(_t * float(fps.get("dung", 2))) % l.size()])
	if p.state != Player.State.DEAD and _t - _player_hit_t < 0.15:
		var l: Array = anims.get("trung" + sfx, [9])
		frame = int(l[0])
	_player.frame = clampi(frame, 0, _player.hframes * _player.vframes - 1)
	if absf(p.facing.x) > 0.05:
		_player.flip_h = p.facing.x < 0.0
	_player_base = (p.pos - p.vel * lag).round()
	if _pending:
		# Chưa có phòng (lượt mở lại khi đang chờ hồi sinh): Long Quân quỳ ở ô xuất phát giữa nước dâng, không ở (0, 0).
		_player_base = (Vector2(w.grid.player_start) * T + Vector2(T / 2.0, T / 2.0)).round()
	_player.position = _player_base + Vector2(0, bob)
	# Nhấp nháy suốt thời gian bất tử (02 §12)
	var blink := p.invuln_steps > 0 and p.state != Player.State.DEAD and p.state != Player.State.DRAGON
	_player.visible = not (blink and int(_t * 15.0) % 2 == 1)
	_player.modulate = Color("#7CF2C8") if p.state == Player.State.DRAGON else Color.WHITE


func _info_for(kind: String) -> Dictionary:
	if _enemy_info.has(kind):
		return _enemy_info[kind]
	var info := {}
	for ch: String in ["c1_", "c2_", "c3_", ""]:
		var key := "quai/%s%s.png" % [ch, kind]
		if ResourceLoader.exists("res://assets/" + key):
			var meta: Dictionary = frames.get(key, {})
			var k: Array = meta.get("khung", [16, 16])
			var tam: Array = meta.get("tam", [int(k[0]) / 2, int(k[1]) / 2])
			var colors: Array = []
			for cname: String in meta.get("mau_hat", []):
				colors.append(Color(str(PALETTE.get(cname, "#EFE6CF"))))
			info = {"tex": load("res://assets/" + key), "w": int(k[0]), "h": int(k[1]), "cols": int(meta.get("cot", 1)),
				"tam": Vector2(float(tam[0]), float(tam[1])), "anims": meta.get("hoat_canh", {}), "fps": meta.get("fps_goi_y", {}),
				"colors": colors, "flip_right": str(meta.get("huong_ve", "phai")) == "phai"}
			break
	_enemy_info[kind] = info
	return info


func _update_enemies(w: World, lag: float) -> void:
	_drawn_enemies.clear()
	var idx := 0
	for e in w.enemies:
		if not e.alive:
			continue
		if idx >= _enemy_sprites.size():
			break
		_drawn_enemies.append(e)
		var s := _enemy_sprites[idx]
		idx += 1
		var info := _info_for(e.kind)
		if info.is_empty():
			s.visible = false   # thiếu hình: Overlay vẽ vòng tròn thay
			continue
		s.texture = info["tex"]
		s.hframes = int(info["cols"])
		s.offset = -(info["tam"] as Vector2)
		var anims: Dictionary = info["anims"]
		var frame := 0
		if (e.anim == "windup" or e.anim == "attack") and anims.has("ra_don"):
			frame = int((anims["ra_don"] as Array)[0])
		elif anims.has("di"):
			var l: Array = anims["di"]
			var f := float((info["fps"] as Dictionary).get("di", 4))
			frame = int(l[int((_t + float(e.uid) * 0.37) * f) % l.size()])
		s.frame = clampi(frame, 0, s.hframes - 1)
		if absf(e.facing.x) > 0.05:
			s.flip_h = (e.facing.x < 0.0) == bool(info["flip_right"])
		s.position = (e.pos - e.vel * lag).round()
		var a := 1.0
		if e.spawn_steps > 0:
			a = 0.25 + 0.75 * (1.0 - clampf(float(e.spawn_steps) / SPAWN_STEPS_FULL, 0.0, 1.0))
		s.modulate = Color(1, 1, 1, a)
		s.material = _flash_mat if e.hit_flash_steps > 0 else null
		s.visible = true
	for i in range(idx, _enemy_sprites.size()):
		_enemy_sprites[i].visible = false


func _update_door(w: World) -> void:
	var g := w.grid
	if g == null or g.door_cells.is_empty() or _pending:
		_door.visible = false
		return
	var minx := g.door_cells[0].x
	var row := g.door_cells[0].y
	for c in g.door_cells:
		minx = mini(minx, c.x)
	var dinfo: Dictionary = frames.get(KEY_DOOR, {})
	var k: Array = dinfo.get("khung", [48, 24])
	_door.visible = true
	_door.position = Vector2(minx * T, (row + 1) * T - int(k[1]))
	var last := _door.hframes - 1
	if not g.door_open:
		_door.frame = 0
	elif _door_open_t < 0.0:
		_door.frame = last
	else:
		_door.frame = mini(last, int((_t - _door_open_t) * float(dinfo.get("fps_goi_y", 10))))


func _update_boss_music(w: World) -> void:
	var on := false
	for e in w.enemies:
		if e.alive and e.boss and e.hp_max > 0.0 and e.hp / e.hp_max < 0.3:
			on = true
	if on != _boss_layer:
		_boss_layer = on
		var a := _audio()
		if a != null:
			a.call("set_boss_layer", on)


# =====================================================================================================
# Vẽ lớp (draw callbacks)
# =====================================================================================================

func _src(i: int) -> Rect2:
	return Rect2((i % _tile_cols) * T, (i / _tile_cols) * T, T, T)


func _tile(layer: CanvasItem, i: int, x: float, y: float, mod: Color = Color.WHITE) -> void:
	layer.draw_texture_rect_region(_tiles_tex, Rect2(x, y, T, T), _src(i), mod)


func _is_wall(g: Grid, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= Grid.W or y >= Grid.H:
		return true
	var t := g.tile(Vector2i(x, y))
	return t == Grid.WALL or t == Grid.DOOR


## Băm chọn sàn — đúng chuỗi `chon_san` của khung_hinh.json (seed 0).
static func floor_hash(x: int, y: int) -> int:
	return ((x * 73856093) ^ (y * 19349663)) & 0x7FFFFFFF


func _draw_tiles() -> void:
	var g := _grid_ref
	if g == null or _tiles_tex == null:
		return
	var info: Dictionary = frames.get(KEY_TILES, {})
	if _pending:
		_draw_flood(info)
		return
	var floor_tab: Array = info.get("chon_san_bang", [0, 0, 0, 1, 1, 0, 2, 3])
	var water: Array = info.get("nuoc", [4, 5, 6, 7])
	var spikes: Array = info.get("gai", [28, 29])
	var wall0 := int(info.get("tuong_goc", 8))
	var corners: Dictionary = info.get("goc_trong", {"DB": 24, "DN": 25, "TN": 26, "TB": 27})
	var edges: Dictionary = info.get("bo_nuoc", {"B": 34, "D": 35, "N": 36, "T": 37})
	for y in Grid.H:
		for x in Grid.W:
			var t := g.tile(Vector2i(x, y))
			var px := float(x * T)
			var py := float(y * T)
			match t:
				Grid.WALL, Grid.DOOR:
					var m := (1 if _is_wall(g, x, y - 1) else 0) | (2 if _is_wall(g, x + 1, y) else 0) \
						| (4 if _is_wall(g, x, y + 1) else 0) | (8 if _is_wall(g, x - 1, y) else 0)
					_tile(_tiles, wall0 + m, px, py)
					for spec: Array in [["DB", 1, -1], ["DN", 1, 1], ["TN", -1, 1], ["TB", -1, -1]]:
						var dx: int = spec[1]
						var dy: int = spec[2]
						if _is_wall(g, x + dx, y) and _is_wall(g, x, y + dy) and not _is_wall(g, x + dx, y + dy):
							_tile(_tiles, int(corners[spec[0]]), px, py)
				Grid.DEEP, Grid.SHALLOW:
					if t == Grid.SHALLOW:
						_tile(_tiles, int(floor_tab[floor_hash(x, y) % floor_tab.size()]), px, py)
					_tile(_tiles, int(water[_water_frame % water.size()]), px, py, Color(1, 1, 1, 0.55 if t == Grid.SHALLOW else 1.0))
					for spec: Array in [["B", 0, -1], ["D", 1, 0], ["N", 0, 1], ["T", -1, 0]]:
						var xx: int = x + int(spec[1])
						var yy: int = y + int(spec[2])
						if xx >= 0 and yy >= 0 and xx < Grid.W and yy < Grid.H:
							var nt := g.tile(Vector2i(xx, yy))
							if nt != Grid.DEEP and nt != Grid.SHALLOW:
								_tile(_tiles, int(edges[spec[0]]), px, py)
				Grid.SPIKE:
					_tile(_tiles, int(spikes[_spike_frame % spikes.size()]), px, py)
				_:
					_tile(_tiles, int(floor_tab[floor_hash(x, y) % floor_tab.size()]), px, py)


## Chưa có phòng: cả phòng là nước sâu (nhấp theo khung nước), tối dần về mép — "nước dâng quanh" (05 §4.8).
func _draw_flood(info: Dictionary) -> void:
	var water: Array = info.get("nuoc", [4, 5, 6, 7])
	var c := Vector2(ROOM_W, ROOM_H) / 2.0
	for y in Grid.H:
		for x in Grid.W:
			var d := (Vector2(x * T + T / 2.0, y * T + T / 2.0) - c).length() / c.length()
			var k := clampf(1.0 - 0.55 * d, 0.35, 1.0)
			_tile(_tiles, int(water[(_water_frame + x + y) % water.size()]), x * T, y * T, Color(k, k, k, 1.0))


## Viền trang trí ngoài phòng (05 §1; chương 1 = sóng nước): nền lấp + dải dọc hai bên + dải ngang dưới + góc.
func _draw_border() -> void:
	if _tiles_tex == null:
		return
	var info: Dictionary = frames.get(KEY_TILES, {})
	var v: Dictionary = info.get("vien_ngoai", {"ngang": 30, "doc": 31, "goc": 32, "nen": 33})
	var vp := UiKit.view_size(self)
	var x0 := floori(-room_offset.x / T) - 1
	var x1 := ceili((vp.x - room_offset.x) / T) + 1
	var y0 := floori(-room_offset.y / T) - 1
	var y1 := ceili((vp.y - room_offset.y) / T) + 1
	for y in range(y0, y1):
		for x in range(x0, x1):
			if x >= 0 and x < Grid.W and y >= 0 and y < Grid.H:
				continue
			var idx := int(v["nen"])
			if y == Grid.H and (x == -1 or x == Grid.W):
				idx = int(v["goc"])
			elif y == Grid.H and x >= 0 and x < Grid.W:
				idx = int(v["ngang"])
			elif (x == -1 or x == Grid.W) and y >= 0 and y < Grid.H:
				idx = int(v["doc"])
			_tile(_border, idx, x * T, y * T)


func _shadow(region_idx: int, feet: Vector2) -> void:
	if _shadow_tex == null:
		return
	var regions: Array = (frames.get(KEY_SHADOW, {}) as Dictionary).get("vung", [[0, 0, 10, 4], [10, 0, 16, 6]])
	var r: Array = regions[clampi(region_idx, 0, regions.size() - 1)]
	var size := Vector2(float(r[2]), float(r[3]))
	_shadows.draw_texture_rect_region(_shadow_tex, Rect2((feet - size / 2.0).round(), size), Rect2(float(r[0]), float(r[1]), size.x, size.y))


func _draw_shadows() -> void:
	if rc == null or rc.world == null:
		return
	var pinfo: Dictionary = frames.get(KEY_PLAYER, {})
	var tam: Array = pinfo.get("tam_hitbox", [12, 14])
	var chan: Array = pinfo.get("chan", [12, 22])
	if _pending:
		return
	if rc.world.player.state != Player.State.DEAD:
		_shadow(1, _player_base + Vector2(float(chan[0]) - float(tam[0]), float(chan[1]) - float(tam[1])))
	for i in _drawn_enemies.size():
		var s := _enemy_sprites[i]
		if not s.visible:
			continue
		var info := _info_for(_drawn_enemies[i].kind)
		var feet_y := float(info["h"]) - (info["tam"] as Vector2).y - 1.0
		_shadow(0 if int(info["w"]) <= 16 else 1, s.position + Vector2(0, feet_y))


func _draw_overlay() -> void:
	if rc == null or rc.world == null:
		return
	var w := rc.world
	for i in _drawn_enemies.size():
		var e := _drawn_enemies[i]
		var p := _enemy_sprites[i].position if _enemy_sprites[i].visible else e.pos.round()
		if e.spawn_steps > 0:
			var k := clampf(float(e.spawn_steps) / SPAWN_STEPS_FULL, 0.0, 1.0)
			_overlay.draw_circle(p, e.radius + 2.0 + 10.0 * k, Color(UiKit.C_TRANG_NGA, 0.18 * (1.0 - k) + 0.08))
			_overlay.draw_arc(p, e.radius + 2.0 + 10.0 * k, 0.0, TAU, 24, Color("#CDEFE7", 0.9), 1.0)
		if not _enemy_sprites[i].visible:
			_overlay.draw_circle(p, e.radius, UiKit.C_DO_SON)
	# Thanh máu nhỏ trên đầu Long Quân 16 × 2 khi máu < 100% (05 §3)
	var pl := w.player
	if pl.state != Player.State.DEAD and pl.hp < pl.hp_max and pl.hp_max > 0:
		var top := (_player.position + Vector2(-8, -16)).round()
		_overlay.draw_rect(Rect2(top - Vector2(1, 1), Vector2(18, 4)), UiKit.C_DEN)
		_overlay.draw_rect(Rect2(top, Vector2(16.0 * float(pl.hp) / float(pl.hp_max), 2)), UiKit.C_DO_SON)


# =====================================================================================================
# Sự kiện → âm thanh, juice, số nổi, hạt
# =====================================================================================================

func _audio() -> Node:
	return UiKit.audio(self)


func _on_events(events: Array[Dictionary]) -> void:
	var a := _audio() if sound_enabled else null
	for e in events:
		if a != null:
			a.call("play_sim_event", e)
		juice.react(e)
		match str(e["type"]):
			Events.ENEMY_HIT:
				if show_numbers:
					var crit := bool(e.get("crit", false))
					_popup(str(int(e.get("amount", 0))), e.get("pos", Vector2.ZERO), UiKit.C_VANG if crit else UiKit.C_TRANG_NGA, 1.5 if crit else 1.0)
			Events.NEAR_MISS:
				_popup_over_player("Né!", UiKit.C_NGOC)
			Events.ENEMY_KILLED:
				_burst(e.get("pos", Vector2.ZERO), str(e.get("kind", "")), bool(e.get("boss", false)))
			Events.PLAYER_HIT:
				_player_hit_t = _t
			Events.DOOR_OPENED:
				_door_open_t = _t
			Events.ROOM_STARTED:
				_door_open_t = -1.0
				_grid_ref = null
				_on_room_music(str(e.get("room_type", "")))


func _on_room_music(room_type: String) -> void:
	var a := _audio()
	if a == null or rc == null or rc.world == null:
		return
	var id := str(rc.world.rules.chapter(rc.world.state.chapter).get("nhac", "nh_c1"))
	if room_type == "phu" or room_type == "trum":
		id = "nh_trum"
	if str(a.call("current_music")) != id:
		a.call("play_music", id)


## Nhãn trạng thái của người chơi ("Né!"; M1: "Độn!"): đặt TRÊN ĐẦU (trên thanh máu nhỏ), không ở tâm, để không che
## sprite; chỉ một nhãn mỗi lúc — nhãn cũ còn sống thì dùng lại ô đó (né dày không chồng 2–4 nhãn).
func _popup_over_player(text: String, col: Color) -> void:
	var at := _player_base + Vector2(0, -PLAYER_POPUP_RISE)
	if _player_popup >= 0 and _popup_age[_player_popup] < 0.5:
		_popup(text, at, col, 1.0, _player_popup)
	else:
		_player_popup = _popup(text, at, col, 1.0)


## Hiện số nổi có đáy cách `at` 6 px; trả về ô pool đã dùng. `slot` ≥ 0: ghi đè ô đó thay vì lấy ô kế tiếp.
func _popup(text: String, at: Vector2, col: Color, scale_k: float, slot: int = -1) -> int:
	var i := slot
	if i < 0:
		i = _popup_next
		_popup_next = (_popup_next + 1) % POPUP_POOL
		if i == _player_popup:
			_player_popup = -1
	var l := _popup_labels[i]
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.scale = Vector2(scale_k, scale_k)
	var sz := l.get_minimum_size() * scale_k
	_popup_from[i] = _stack_above_alive(i, (at - Vector2(sz.x / 2.0, sz.y + 6.0)).round(), sz, scale_k)
	_popup_age[i] = 0.0
	l.position = _popup_from[i]
	l.modulate = Color.WHITE
	l.visible = true
	return i


## Hai số trúng cùng quái trong 0,5 s không được đè nhau: ô mới chạm nhãn còn sống thì đẩy lên ngay trên nhãn đó,
## lặp tới khi trống. Mọi nhãn cùng nổi 24 px/s nên khoảng cách giữ nguyên tới khi nhãn cũ tắt.
func _stack_above_alive(slot: int, from: Vector2, sz: Vector2, scale_k: float) -> Vector2:
	var pos := from
	for _pass in POPUP_POOL:
		var moved := false
		var r := _ink_box(pos, sz, scale_k)
		for j in POPUP_POOL:
			if j == slot or _popup_age[j] >= 0.5:
				continue
			var o := popup_rect(j)
			if r.intersects(o):
				pos.y = o.position.y - sz.y - 1.0   # 1 px dư: hai nhãn lệch pha làm tròn độ nổi ±1 px
				r = _ink_box(pos, sz, scale_k)
				moved = true
		if not moved:
			break
	return pos


## Ô (px logic) đang chiếm của nhãn số nổi ở ô pool `i` — dùng để xếp chồng và cho test.
func popup_rect(i: int) -> Rect2:
	var l := _popup_labels[i]
	return _ink_box(l.position, l.get_minimum_size() * l.scale, l.scale.x)


## Viền đen nướng sẵn trong phông số tràn ra ngoài cỡ tối thiểu của Label ~1,5 px mỗi bên ("13": cỡ 19 px, mực
## 22 px) — nới ngang POPUP_INK_PAD px (nhân tỉ lệ) để hai số cạnh nhau không chạm viền. Chiều dọc cỡ Label (23 px)
## đã có đệm quanh mực (~18 px) nên giữ nguyên.
static func _ink_box(pos: Vector2, sz: Vector2, scale_k: float) -> Rect2:
	var pad := POPUP_INK_PAD * scale_k
	return Rect2(pos - Vector2(pad, 0.0), sz + Vector2(2.0 * pad, 0.0))


## Ô pool đang sống (tuổi < 0,5 s).
func popup_alive(i: int) -> bool:
	return i >= 0 and i < POPUP_POOL and _popup_age[i] < 0.5


## Số nổi lên 12 px trong 0,5 s (02 §12).
func _update_popups(delta: float) -> void:
	for i in POPUP_POOL:
		if _popup_age[i] >= 0.5:
			if _popup_labels[i].visible:
				_popup_labels[i].visible = false
			continue
		_popup_age[i] += delta
		var k := clampf(_popup_age[i] / 0.5, 0.0, 1.0)
		_popup_labels[i].position = _popup_from[i] - Vector2(0, roundf(12.0 * k))
		_popup_labels[i].modulate = popup_tint(k)


## Màu nhân cho số nổi theo tiến độ k ∈ [0, 1]: 70% đầu giữ nguyên, sau đó TỐI dần về 25% — alpha luôn 1, vì dưới
## alpha 1 cột viền chung giữa hai chữ số bị vẽ hai lần thành vạch tối ("13", "×2").
static func popup_tint(k: float) -> Color:
	var v := 1.0 if k < 0.7 else lerpf(1.0, 0.25, clampf((k - 0.7) / 0.3, 0.0, 1.0))
	return Color(v, v, v, 1.0)


func _burst(at: Vector2, kind: String, big: bool) -> void:
	var p := _particles[_particle_next]
	_particle_next = (_particle_next + 1) % PARTICLE_POOL
	var info := _info_for(kind)
	var cols: Array = info.get("colors", []) if not info.is_empty() else []
	var g := Gradient.new()
	if cols.size() >= 2:
		g.set_color(0, cols[0])
		g.set_color(1, cols[1])
	else:
		g.set_color(0, Color("#D97A63"))
		g.set_color(1, Color("#B23A2A"))
	p.color_initial_ramp = g
	p.amount = 40 if big else 8
	p.position = at
	p.restart()
