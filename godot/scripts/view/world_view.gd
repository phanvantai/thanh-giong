class_name WorldView
extends Node2D
## Vẽ World của RunController (docs/07 §3.1, §8; docs/05 §1; cảm giác đánh 02 §12): phòng tile (+ sân Miếu, bàn thờ, đèn đá), cửa đồng,
## viền trang trí, bóng, người chơi (+ lao cầm tay), quái (pool 16 Sprite2D; chớp trắng `chop_trang.gdshader`, Tinh Anh
## `tinh_anh.gdshader` của luồng D), chuỗi đốt (rồng Hóa Rồng, trùm ghép mảnh — ChainView), đạn (BulletView — MultiMesh),
## báo trước (TelegraphView), vỏ sò trên sàn, dấu trạng thái quái, thanh máu nhỏ, số nổi, hiệu ứng (FxView: tia trúng, khói, nổ,
## sóng nước, vệt bọt, hạt — trần 300 hạt).
## Chỉ ĐỌC trạng thái mô phỏng + nghe `rc.events_emitted` (juice, số nổi, hiệu ứng). Không sửa World. Âm thanh: AmThanh (luồng E) tự
## nghe RunController — view không gọi âm.
##
## Tọa độ: nút này đặt ở độ lệch phòng (05 §1: giữa ngang, mép trên ở y = 40 + đệm an toàn) cộng rung màn; con vẽ theo px phòng.
## Nội suy (07 §8): vẽ ở `pos − vel · (1 − alpha) · DT` với alpha = `rc.interpolation_alpha()` (vị trí bước trước ≈ pos − vel·DT).
## Số liệu khung (hoạt cảnh, tâm, chân, luật tile, neo) đọc từ `assets/khung_hinh.json` (luồng D) — không viết cứng.
##
## Thứ tự lớp (con sau đè con trước): Border → Tiles → Door → FxUnder (sóng, vệt, vòng hiện quái) → Shadows (+ vòng Long Khí đầy)
## → Telegraphs → Pickups → PlayerBullets → Entities (y-sort: người, quái) → Chains → Overlay (dấu trạng thái, thanh máu nhỏ)
## → FxOver (tia trúng, khói, nổ, hạt) → Popups (số, "Né!") → EnemyBullets TRÊN CÙNG (02 §5.2, 06 §4 mục 5; chỉ HUD nằm trên).

const T := 16
const ROOM_W := 256
const ROOM_H := 416
const HUD_H := 40.0
const SPAWN_STEPS_FULL := 36.0            # vòng sáng 0,6 s (02 §5) — chỉ để tính độ mờ
const ENEMY_POOL := 16
const POPUP_POOL := 24
const POPUP_LIFE := 0.5                   # số nổi lên 12 px trong 0,5 s (02 §12)
const POPUP_RISE := 12.0
const POPUP_FADE_FROM := 0.75             # 25% cuối: thu nhỏ về tâm + tối nhẹ (không tối thành ô đen — báo cáo M0b lần 3)
const POPUP_MIN_TINT := 0.7
const POPUP_MIN_SCALE := 0.35
const POPUP_INK_PAD := 2.0                # px logic viền phông số tràn ngang ngoài cỡ Label (xem _ink_box)
const PLAYER_POPUP_RISE := 14.0           # đáy nhãn "Né!" = tâm hitbox − 14 − 6 px: trên đỉnh sprite (tâm − 14) và thanh máu (tâm − 17)
const FLYING_SHADOW_DROP := 4.0           # quái bay (Sứa Lửa): bóng thấp hơn chân 4 px → trông như lơ lửng (khung_hinh.json › bay)
const PHASE_FLASH_S := 0.3                # trùm chuyển pha: chớp trắng (02 §12)
const SQUASH_S := 0.08                    # quái trúng đòn: bẹp ngang rồi bật lại
const FRAMES_PATH := "res://assets/khung_hinh.json"
const KEY_PLAYER := "nhan_vat/long_quan.png"
const KEY_WEAPON := "nhan_vat/vu_khi_tay.png"
const KEY_TILES := "tiles/c1_tiles.png"   # M2+: chọn theo chương (`bang_mau` của chuong.json)
const KEY_DOOR := "tiles/cua_dong.png"
const KEY_SHADOW := "fx/bong.png"
const KEY_SHELL := "vat_pham/vo_so.png"
const KEY_LONG_KHI := "fx/long_khi.png"
const KEY_SHRINE := "vat_the/mieu.png"
const KEY_LAMP := "vat_the/den_da.png"
const FLASH_SHADER := "res://shaders/chop_trang.gdshader"
const ELITE_SHADER := "res://shaders/tinh_anh.gdshader"
## Màu dấu trạng thái (bảng chủ — không dùng màu đạn địch).
const STATUS_COLORS := {"chay": Color("#D8642E"), "doc": Color("#7FA645"), "cham": Color("#CDEFE7"), "troi": Color("#6B4A2E"),
	"choang": Color("#F0D58C")}

var rc: RunController
var frames: Dictionary = {}
var room_offset: Vector2 = Vector2(7, 40)
var safe_top: float = 0.0
var juice: Juice
var show_numbers: bool = true
var sound_enabled: bool = true            # giữ cho tương thích (âm thanh do AmThanh tự nghe RunController)

var _tiles_tex: Texture2D
var _shadow_tex: Texture2D
var _shell_tex: Texture2D
var _lk_tex: Texture2D
var _shrine_tex: Texture2D
var _lamp_tex: Texture2D
var _tile_cols: int = 8
var _border: Node2D
var _tiles: Node2D
var _door: Sprite2D
var fx_under: FxView
var _shadows: Node2D
var _telegraph: TelegraphView
var _pickups: Node2D
var _player_bullets: Node2D
var _entities: Node2D
var _player: Sprite2D
var _weapon: Sprite2D
var _enemy_sprites: Array[Sprite2D] = []
var _chains: ChainView
var _overlay: Node2D
var fx_over: FxView
var _enemy_bullets: Node2D
var _popups: Node2D
var _bullets: BulletView
var _flash_mat: Material
var _elite_mat: ShaderMaterial
var _smoke: CPUParticles2D
var _popup_labels: Array[Label] = []
var _popup_age: PackedFloat32Array = PackedFloat32Array()
var _popup_from: PackedVector2Array = PackedVector2Array()
var _popup_size: PackedVector2Array = PackedVector2Array()    # cỡ đủ (đã nhân tỉ lệ) lúc hiện — tâm thu nhỏ
var _popup_scale: PackedFloat32Array = PackedFloat32Array()
var _popup_next: int = 0
var _player_popup: int = -1               # ô pool đang giữ nhãn "Né!"/"Độn!" trên đầu người chơi (-1: không có)
var _enemy_info: Dictionary = {}          # kind → {tex, w, h, cols, tam, anims, fps, colors, flying} hoặc {} nếu thiếu hình

var _grid_ref: Grid = null
var _water_frame: int = -1
var _spike_frame: int = -1
var _prop_frame: int = -1
var _t: float = 0.0
var _door_open_t: float = -1.0
var _player_state: int = -1
var _player_state_t: float = 0.0
var _player_hit_t: float = -10.0
var _player_base: Vector2 = Vector2.ZERO
var _drawn_enemies: Array[Enemy] = []
var _flash_until: Dictionary = {}         # uid → _t hết chớp (trùm chuyển pha)
var _squash: Dictionary = {}              # uid → _t lúc trúng đòn: sprite bẹp 0,08 s (nảy khi trúng)
var _pending: bool = false               # World chưa dựng phòng (mở lại lượt đang chờ hồi sinh) — xem room_pending()
var _lag: float = 0.0                    # phần nội suy của khung vừa vẽ (main.gd dùng cho tọa độ đạn trong ảnh chụp)
var _shrine_room: bool = false


func _ready() -> void:
	if rc == null:
		rc = get_parent() as RunController
	juice = Juice.new(rc)
	var txt := FileAccess.get_file_as_string(FRAMES_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	frames = parsed if parsed is Dictionary else {}
	_tiles_tex = _load_tex(KEY_TILES)
	_shadow_tex = _load_tex(KEY_SHADOW)
	_shell_tex = _load_tex(KEY_SHELL)
	_lk_tex = _load_tex(KEY_LONG_KHI)
	_shrine_tex = _load_tex(KEY_SHRINE)
	_lamp_tex = _load_tex(KEY_LAMP)
	_tile_cols = int((frames.get(KEY_TILES, {}) as Dictionary).get("cot", 8))
	_flash_mat = _make_flash_material()
	if ResourceLoader.exists(ELITE_SHADER):
		_elite_mat = ShaderMaterial.new()
		_elite_mat.shader = load(ELITE_SHADER) as Shader
	_build_layers()
	if rc != null:
		rc.events_emitted.connect(_on_events)


static func _load_tex(key: String) -> Texture2D:
	var p := "res://assets/" + key
	return load(p) as Texture2D if ResourceLoader.exists(p) else null


## Chớp trắng: shader của luồng D (`chop_trang.gdshader`); thiếu file thì shader tạm cùng công thức.
static func _make_flash_material() -> Material:
	var m := ShaderMaterial.new()
	if ResourceLoader.exists(FLASH_SHADER):
		m.shader = load(FLASH_SHADER) as Shader
	else:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tCOLOR = vec4(mix(c.rgb, vec3(1.0), 0.9), c.a * COLOR.a);\n}\n"
		m.shader = sh
	return m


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
	_smoke = _make_smoke()
	_tiles.add_child(_smoke)
	_door = Sprite2D.new()
	_door.name = "Door"
	_door.centered = false
	_door.texture = _load_tex(KEY_DOOR)
	_door.hframes = int((frames.get(KEY_DOOR, {}) as Dictionary).get("cot", 4))
	_door.visible = false
	add_child(_door)
	fx_under = FxView.new()
	fx_under.name = "FxUnder"
	add_child(fx_under)
	fx_under.setup(frames, false)
	_shadows = _layer("Shadows")
	_shadows.draw.connect(_draw_shadows)
	_telegraph = TelegraphView.new()
	_telegraph.name = "Telegraphs"
	add_child(_telegraph)
	_pickups = _layer("Pickups")
	_pickups.draw.connect(_draw_pickups)
	_player_bullets = _layer("PlayerBullets")
	_entities = _layer("Entities")
	_entities.y_sort_enabled = true
	var pinfo: Dictionary = frames.get(KEY_PLAYER, {})
	_player = Sprite2D.new()
	_player.name = "Player"
	_player.texture = _load_tex(KEY_PLAYER)
	_player.centered = false
	_player.hframes = int(pinfo.get("cot", 10))
	_player.vframes = int(pinfo.get("hang", 3))
	var tam: Array = pinfo.get("tam_hitbox", [12, 14])
	_player.offset = -Vector2(float(tam[0]), float(tam[1]))
	_entities.add_child(_player)
	_weapon = Sprite2D.new()
	_weapon.name = "Weapon"
	_weapon.texture = _load_tex(KEY_WEAPON)
	_weapon.centered = false
	var winfo: Dictionary = frames.get(KEY_WEAPON, {})
	_weapon.hframes = int(winfo.get("cot", 2))
	_weapon.vframes = int(winfo.get("hang", 1))
	_weapon.visible = false
	_player.add_child(_weapon)
	for i in ENEMY_POOL:
		var s := Sprite2D.new()
		s.centered = false
		s.visible = false
		_entities.add_child(s)
		_enemy_sprites.append(s)
	_chains = ChainView.new()
	_chains.name = "Chains"
	add_child(_chains)
	_chains.setup(frames, _flash_mat)
	_chains.fx_under = fx_under
	_overlay = _layer("Overlay")
	_overlay.draw.connect(_draw_overlay)
	fx_over = FxView.new()
	fx_over.name = "FxOver"
	add_child(fx_over)
	fx_over.setup(frames, true)
	_popups = _layer("Popups")
	for i in POPUP_POOL:
		var l := UiKit.number_label("")
		l.visible = false
		_popups.add_child(l)
		_popup_labels.append(l)
	_popup_age.resize(POPUP_POOL)
	_popup_age.fill(99.0)
	_popup_from.resize(POPUP_POOL)
	_popup_size.resize(POPUP_POOL)
	_popup_scale.resize(POPUP_POOL)
	_enemy_bullets = _layer("EnemyBullets")
	_bullets = BulletView.new()
	_bullets.name = "BulletView"
	add_child(_bullets)
	_bullets.setup(frames, _enemy_bullets, _player_bullets)


## Khói hương bàn thờ Miếu (khung_hinh.json › vat_the/mieu.png: alpha 0,4 → 0, lên 24 px, lắc ±3 px). Chỉ bật ở phòng Miếu.
func _make_smoke() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "KhoiHuong"
	p.emitting = false
	p.amount = 10
	p.lifetime = 2.4
	p.direction = Vector2.UP
	p.spread = 8.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 11.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(3, 0.5)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var g := Gradient.new()
	g.set_color(0, Color(UiKit.C_GIAY, 0.4))
	g.set_color(1, Color(UiKit.C_XAM_SANG, 0.0))
	p.color_ramp = g
	return p


# =====================================================================================================
# Mỗi khung
# =====================================================================================================

func _process(delta: float) -> void:
	if rc == null or rc.world == null:
		return
	_t += delta
	_layout()
	var w := rc.world
	var pl := w.player
	var ratio := -1.0
	if pl.state != Player.State.DEAD and pl.hp_max > 0 and not w.is_over():
		ratio = float(pl.hp) / float(pl.hp_max)
	juice.update(delta, ratio)
	position = room_offset + juice.offset
	_telegraph.world = w
	var pending := room_pending(w)
	if w.grid != _grid_ref or pending != _pending:
		_grid_ref = w.grid
		_pending = pending
		_shrine_room = w.room != null and w.room.room_type == "mieu" and not pending
		_place_smoke(w)
		_tiles.queue_redraw()
		_border.queue_redraw()
	var tinfo: Dictionary = frames.get(KEY_TILES, {})
	var wf := int(_t * float(tinfo.get("fps_nuoc", 6))) % 4
	var sf := int(_t * float(tinfo.get("fps_gai", 2))) % 2
	var pf := int(_t * 4.0) % 4 if _shrine_room else 0
	if wf != _water_frame or sf != _spike_frame or pf != _prop_frame:
		_water_frame = wf
		_spike_frame = sf
		_prop_frame = pf
		_tiles.queue_redraw()
	var lag := 0.0
	if w.phase == World.Phase.PLAYING and not rc.paused:
		lag = (1.0 - rc.interpolation_alpha()) * World.DT
	_lag = lag
	_update_player(w, lag)
	_update_enemies(w, lag)
	var flashing := {}
	for e in w.enemies:
		if e.alive and (e.hit_flash_steps > 0 or float(_flash_until.get(e.uid, -1.0)) > _t):
			flashing[e.uid] = true
	_chains.update_chains(w, lag, delta, flashing)
	_bullets.update_bullets(w, lag, delta)
	_telegraph.visible = not _pending
	_update_door(w)
	_update_popups(delta)
	_shadows.queue_redraw()
	_pickups.queue_redraw()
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
static func room_pending(w: World) -> bool:
	return w != null and w.is_room_pending()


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
	var weapon_col := 0                  # 0 cầm, 1 ném (gồng), -1 ẩn (lao đã bay)
	match p.state:
		Player.State.DEAD:
			var l: Array = anims.get("chet", [20])
			frame = int(l[mini(int(el * float(fps.get("chet", 6))), l.size() - 1)])
			weapon_col = -1
		Player.State.WINDUP:
			var l: Array = anims.get("nem" + sfx, [6])
			frame = int(l[0])
			weapon_col = 1
		Player.State.ATTACKING:
			var l: Array = anims.get("nem" + sfx, [6, 7, 8])
			var i := mini(1 + int(el * float(fps.get("nem", 16))), l.size() - 1)
			frame = int(l[i])
			weapon_col = 1 if i == 0 else -1
		Player.State.MOVING:
			var l: Array = anims.get("chay" + sfx, [2, 3, 4, 5])
			var i := int(el * float(fps.get("chay", 10))) % l.size()
			frame = int(l[i])
			bob = -1 if i % 2 == 1 else 0     # nhún 1 px bằng code (khung chạy không vẽ sẵn, 06 §1)
		Player.State.DRAGON:
			weapon_col = -1
		_:
			var l: Array = anims.get("dung" + sfx, [0, 1])
			frame = int(l[int(_t * float(fps.get("dung", 2))) % l.size()])
	if p.state != Player.State.DEAD and _t - _player_hit_t < 0.15:
		var l: Array = anims.get("trung" + sfx, [9])
		frame = int(l[0])
		weapon_col = 0
	_player.frame = clampi(frame, 0, _player.hframes * _player.vframes - 1)
	if absf(p.facing.x) > 0.05:
		_player.flip_h = p.facing.x < 0.0
	_player_base = (p.pos - p.vel * lag).round()
	if _pending:
		# Chưa có phòng (lượt mở lại khi đang chờ hồi sinh): Long Quân quỳ ở ô xuất phát giữa nước dâng, không ở (0, 0).
		_player_base = (Vector2(w.grid.player_start) * T + Vector2(T / 2.0, T / 2.0)).round()
	_player.position = _player_base + Vector2(0, bob)
	# Nhấp nháy suốt thời gian bất tử (02 §12). Hóa Rồng: Long Quân thành rồng (ChainView vẽ), ẩn sprite người.
	var blink := p.invuln_steps > 0 and p.state != Player.State.DEAD and p.state != Player.State.DRAGON
	_player.visible = p.state != Player.State.DRAGON and not (blink and int(_t * 15.0) % 2 == 1)
	_player.modulate = Color.WHITE
	# Trúng đòn: chớp trắng 2 khung (60 ms) trước khi nhấp nháy bất tử — đòn trúng "đập" vào mắt người chơi (02 §12).
	_player.material = _flash_mat if p.state != Player.State.DEAD and _t - _player_hit_t < 0.06 else null
	_update_weapon(pinfo, weapon_col)


## Lao cầm tay (khung_hinh.json › vu_khi_tay): `neo_cam[cột]` trùng `neo_tay[khung]` của Long Quân, lật cùng nhân vật.
func _update_weapon(pinfo: Dictionary, col: int) -> void:
	if _weapon.texture == null or col < 0:
		_weapon.visible = false
		return
	var winfo: Dictionary = frames.get(KEY_WEAPON, {})
	var hands: Array = pinfo.get("neo_tay", [])
	var grips: Array = winfo.get("neo_cam", [[7, 9], [5, 8]])
	if _player.frame >= hands.size() or col >= grips.size():
		_weapon.visible = false
		return
	var hand: Array = hands[_player.frame]
	var grip: Array = grips[col]
	var pk: Array = pinfo.get("khung", [24, 24])
	var wk: Array = winfo.get("khung", [16, 16])
	var hx := float(hand[0])
	var gx := float(grip[0])
	if _player.flip_h:
		hx = float(pk[0]) - 1.0 - hx
		gx = float(wk[0]) - 1.0 - gx
	_weapon.flip_h = _player.flip_h
	_weapon.frame = col
	# Tọa độ con của _player (gốc = tâm hitbox; khung bắt đầu ở _player.offset).
	_weapon.position = _player.offset + Vector2(hx - gx, float(hand[1]) - float(grip[1]))
	_weapon.visible = true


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
			for hex: String in meta.get("mau_hat_hex", []):
				colors.append(Color(hex))
			if colors.is_empty():
				colors = [UiKit.C_SAN_HO, UiKit.C_DO_SON]
			info = {"tex": load("res://assets/" + key), "w": int(k[0]), "h": int(k[1]), "cols": int(meta.get("cot", 1)),
				"tam": Vector2(float(tam[0]), float(tam[1])), "anims": meta.get("hoat_canh", {}), "fps": meta.get("fps_goi_y", {}),
				"colors": colors, "flip_right": str(meta.get("huong_ve", "phai")) == "phai", "flying": bool(meta.get("bay", false))}
			break
	if info.is_empty():
		var tkey := "trum/%s.png" % kind
		var tmeta: Dictionary = frames.get(tkey, {})
		var cols: Array = []
		for cname: String in tmeta.get("mau_hat_hex", []):
			cols.append(Color(cname))
		if not cols.is_empty():
			info = {"colors": cols, "tex": null}
	_enemy_info[kind] = info
	return info


func _colors_for(kind: String) -> Array:
	var info := _info_for(kind)
	var c: Array = info.get("colors", [])
	return c if not c.is_empty() else [UiKit.C_SAN_HO, UiKit.C_DO_SON]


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
		if info.is_empty() or info.get("tex") == null or e.chain != null:
			s.visible = false   # thiếu hình: Overlay vẽ vòng tròn thay; trùm ghép mảnh: ChainView vẽ
			s.position = (e.pos - e.vel * lag).round()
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
			if e.is_stunned() or e.is_rooted():
				f = 0.0
			frame = int(l[int((_t + float(e.uid) * 0.37) * f) % l.size()])
		s.frame = clampi(frame, 0, s.hframes - 1)
		if absf(e.facing.x) > 0.05:
			s.flip_h = (e.facing.x < 0.0) == bool(info["flip_right"])
		s.position = (e.pos - e.vel * lag).round()
		var sq := _t - float(_squash.get(e.uid, -10.0))
		if sq < SQUASH_S:
			var k := 1.0 - sq / SQUASH_S
			s.scale = Vector2(1.0 + 0.18 * k, 1.0 - 0.14 * k)
		else:
			s.scale = Vector2.ONE
		var a := 1.0
		if e.spawn_steps > 0:
			a = 0.25 + 0.75 * (1.0 - clampf(float(e.spawn_steps) / SPAWN_STEPS_FULL, 0.0, 1.0))
		s.modulate = Color(_status_tint(e), a)
		var flash := e.hit_flash_steps > 0 or float(_flash_until.get(e.uid, -1.0)) > _t
		if e.elite and _elite_mat != null:
			# Tinh Anh (06 §2): material dùng chung, chớp bằng instance uniform `chop` (đổi material sẽ mất viền vàng).
			s.material = _elite_mat
			s.set_instance_shader_parameter("khung_px", Vector2(float(info["w"]), float(info["h"])))
			s.set_instance_shader_parameter("chop", 1.0 if flash else 0.0)
			s.set_instance_shader_parameter("pha", float(e.uid % 7) * 0.13)
		else:
			s.material = _flash_mat if flash else null
		s.visible = true
	for i in range(idx, _enemy_sprites.size()):
		_enemy_sprites[i].visible = false


## Màu nhân nhẹ theo trạng thái (02 §4.4): Chậm ngả bọt nước, Cháy nhấp đỏ cam, Độc ngả lá, Choáng sáng nhấp. Không dùng màu đạn.
func _status_tint(e: Enemy) -> Color:
	var c := Color.WHITE
	if e.slow_steps > 0:
		c = c * Color(0.82, 0.95, 1.0)
	if e.poison_steps > 0:
		c = c * Color(0.85, 1.0, 0.8)
	if e.burn_steps > 0:
		var k := 0.5 + 0.5 * sin(_t * 18.0)
		c = c * Color(1.0, 0.86 + 0.08 * k, 0.78 + 0.08 * k)
	return c


func _update_door(w: World) -> void:
	var g := w.grid
	if g == null or g.door_cells.is_empty() or _pending or _door.texture == null:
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


func _place_smoke(w: World) -> void:
	_smoke.emitting = false
	if not _shrine_room or w.grid == null or w.grid.shrine_cells.is_empty():
		return
	var minc := w.grid.shrine_cells[0]
	for c in w.grid.shrine_cells:
		minc = Vector2i(mini(minc.x, c.x), mini(minc.y, c.y))
	var meta: Dictionary = frames.get(KEY_SHRINE, {})
	var neo: Array = meta.get("neo_khoi", [[16, 2]])
	var mid := Vector2.ZERO
	for n: Array in neo:
		mid += Vector2(float(n[0]), float(n[1]))
	mid /= maxf(1.0, float(neo.size()))
	_smoke.position = Vector2(minc) * T + mid
	_smoke.emitting = true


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
	var floor_tiles: Array = info.get("san", [0, 1, 2, 3])
	if _shrine_room:
		# Sân Miếu (khung_hinh.json › san_mieu_luat): mọi ô sàn vẽ gạch thẻ lát so le.
		floor_tab = info.get("chon_san_mieu_bang", floor_tab)
		floor_tiles = info.get("san_mieu", [38, 39, 40, 41])
	var water: Array = info.get("nuoc", [4, 5, 6, 7])
	var spikes: Array = info.get("gai", [28, 29])
	var wall0 := int(info.get("tuong_goc", 8))
	var corners: Dictionary = info.get("goc_trong", {"DB": 24, "DN": 25, "TN": 26, "TB": 27})
	var edges: Dictionary = info.get("bo_nuoc", {"B": 34, "D": 35, "N": 36, "T": 37})
	var lamps: Array[Vector2i] = []
	for y in Grid.H:
		for x in Grid.W:
			var t := g.tile(Vector2i(x, y))
			var px := float(x * T)
			var py := float(y * T)
			var fl := int(floor_tiles[int(floor_tab[floor_hash(x, y) % floor_tab.size()]) % floor_tiles.size()])
			match t:
				Grid.WALL, Grid.DOOR:
					var m := (1 if _is_wall(g, x, y - 1) else 0) | (2 if _is_wall(g, x + 1, y) else 0) \
						| (4 if _is_wall(g, x, y + 1) else 0) | (8 if _is_wall(g, x - 1, y) else 0)
					if _shrine_room and m == 0 and t == Grid.WALL and _lamp_tex != null:
						# Ô '#' đứng riêng trong Miếu → cột đèn đá (vẽ sau cùng, nhô 8 px lên ô trên).
						_tile(_tiles, fl, px, py)
						lamps.append(Vector2i(x, y))
						continue
					_tile(_tiles, wall0 + m, px, py)
					for spec: Array in [["DB", 1, -1], ["DN", 1, 1], ["TN", -1, 1], ["TB", -1, -1]]:
						var dx: int = spec[1]
						var dy: int = spec[2]
						if _is_wall(g, x + dx, y) and _is_wall(g, x, y + dy) and not _is_wall(g, x + dx, y + dy):
							_tile(_tiles, int(corners[spec[0]]), px, py)
				Grid.DEEP, Grid.SHALLOW:
					if t == Grid.SHALLOW:
						_tile(_tiles, fl, px, py)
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
					_tile(_tiles, fl, px, py)
	if _shrine_room:
		_draw_shrine_props(g, lamps)


## Bàn thờ đá phủ đúng khối 2 × 2 ô `M` (nhang nhấp 2 fps) + cột đèn đá (lửa 4 fps) — khung_hinh.json › vat_the/*.
func _draw_shrine_props(g: Grid, lamps: Array[Vector2i]) -> void:
	if _shrine_tex != null and not g.shrine_cells.is_empty():
		var minc := g.shrine_cells[0]
		for c in g.shrine_cells:
			minc = Vector2i(mini(minc.x, c.x), mini(minc.y, c.y))
		var fi := int(_t * 2.0) % 2
		_tiles.draw_texture_rect_region(_shrine_tex, Rect2(Vector2(minc) * T, Vector2(32, 32)), Rect2(fi * 32, 0, 32, 32))
	if _lamp_tex != null:
		var fl := int(_t * 4.0) % 2
		for c in lamps:
			_tiles.draw_texture_rect_region(_lamp_tex, Rect2(c.x * T, (c.y + 1) * T - 24, 16, 24), Rect2(fl * 16, 0, 16, 24))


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
	if rc == null or rc.world == null or _pending:
		return
	var w := rc.world
	var pinfo: Dictionary = frames.get(KEY_PLAYER, {})
	var tam: Array = pinfo.get("tam_hitbox", [12, 14])
	var chan: Array = pinfo.get("chan", [12, 22])
	var p := w.player
	if p.state != Player.State.DEAD and p.state != Player.State.DRAGON:
		_shadow(1, _player_base + Vector2(float(chan[0]) - float(tam[0]), float(chan[1]) - float(tam[1])))
	# Long Khí đầy: vòng nước xoáy quanh tâm hitbox (gợi ý chạm đúp, khung_hinh.json › fx/long_khi.png, alpha 0,7).
	if _lk_tex != null and p.state != Player.State.DEAD and p.state != Player.State.DRAGON and LongKhi.is_full(p):
		var fi := int(_t * 8.0) % 4
		_shadows.draw_texture_rect_region(_lk_tex, Rect2(_player_base - Vector2(16, 16), Vector2(32, 32)), Rect2(fi * 32, 0, 32, 32),
			Color(1, 1, 1, 0.7))
	for i in _drawn_enemies.size():
		var s := _enemy_sprites[i]
		if not s.visible:
			continue
		var info := _info_for(_drawn_enemies[i].kind)
		var feet_y := float(info["h"]) - (info["tam"] as Vector2).y - 1.0
		if bool(info.get("flying", false)):
			feet_y += FLYING_SHADOW_DROP
		_shadow(0 if int(info["w"]) <= 16 else 1, s.position + Vector2(0, feet_y))


## Vỏ sò trên sàn / đang bay về (API.md §11): `vat_pham/vo_so.png` 2 khung lấp lánh, lệch nhịp theo id.
func _draw_pickups() -> void:
	if rc == null or rc.world == null or _shell_tex == null or _pending:
		return
	var pk := rc.world.pickups
	if pk == null:
		return
	for i in pk.count:
		var fi := int(_t * 3.0 + float(pk.ids[i]) * 0.41) % 2
		var at := pk.pos[i].round()
		var lift := Vector2(0, -3) if pk.flying(i) else Vector2.ZERO
		_pickups.draw_texture_rect_region(_shell_tex, Rect2(at - Vector2(4, 4) + lift, Vector2(8, 8)), Rect2(fi * 8, 0, 8, 8))


func _draw_overlay() -> void:
	if rc == null or rc.world == null:
		return
	var w := rc.world
	for i in _drawn_enemies.size():
		var e := _drawn_enemies[i]
		var s := _enemy_sprites[i]
		var p := s.position
		if e.spawn_steps > 0:
			var k := clampf(float(e.spawn_steps) / SPAWN_STEPS_FULL, 0.0, 1.0)
			_overlay.draw_circle(p, e.radius + 2.0 + 10.0 * k, Color(UiKit.C_TRANG_NGA, 0.18 * (1.0 - k) + 0.08))
			_overlay.draw_arc(p, e.radius + 2.0 + 10.0 * k, 0.0, TAU, 24, Color(UiKit.C_BOT, 0.9), 1.0)
		if not s.visible and e.chain == null:
			_overlay.draw_circle(p, e.radius, UiKit.C_DO_SON)
			_overlay.draw_arc(p, e.radius, 0.0, TAU, 16, UiKit.C_DEN, 1.0)
		_draw_status_marks(e, p)
	# Thanh máu nhỏ trên đầu Long Quân 16 × 2 khi máu < 100% (05 §3)
	var pl := w.player
	if pl.state != Player.State.DEAD and pl.state != Player.State.DRAGON and pl.hp < pl.hp_max and pl.hp_max > 0:
		var top := (_player_base + Vector2(-8, -17)).round()
		_overlay.draw_rect(Rect2(top - Vector2(1, 1), Vector2(18, 4)), UiKit.C_DEN)
		var k := float(pl.hp) / float(pl.hp_max)
		var col := UiKit.C_DO_SON
		if k <= Juice.NEAR_DEATH_RATIO and int(_t * 6.0) % 2 == 0:
			col = UiKit.C_SAN_HO
		_overlay.draw_rect(Rect2(top, Vector2(roundf(16.0 * k), 2)), col)


## Dấu trạng thái trên đầu quái (02 §4.4; hình riêng `fx/dau_trang_thai.png` là M2 — tạm vẽ bằng code, màu bảng chủ):
## Cháy = giọt lửa nhấp, Độc = 2 chấm lá, Chậm = vòng bọt dưới chân, Trói = 2 vạch gỗ chéo ở chân, Choáng = 3 chấm vàng xoay.
func _draw_status_marks(e: Enemy, p: Vector2) -> void:
	var head := p - Vector2(0, e.radius + 6.0)
	var x := -float(_status_count(e) - 1) * 3.0
	if e.burn_steps > 0:
		var fl := 1.0 if int(_t * 10.0) % 2 == 0 else 0.0
		_overlay.draw_rect(Rect2((head + Vector2(x - 1, -1 - fl)).round(), Vector2(3, 3 + fl)), STATUS_COLORS["chay"])
		x += 6.0
	if e.poison_steps > 0:
		_overlay.draw_rect(Rect2((head + Vector2(x - 2, 0)).round(), Vector2(2, 2)), STATUS_COLORS["doc"])
		_overlay.draw_rect(Rect2((head + Vector2(x + 1, -2)).round(), Vector2(2, 2)), STATUS_COLORS["doc"])
		x += 6.0
	if e.slow_steps > 0:
		_overlay.draw_arc(p + Vector2(0, e.radius * 0.6), e.radius + 1.0, 0.0, TAU, 16, Color(STATUS_COLORS["cham"], 0.7), 1.0)
	if e.root_steps > 0:
		var f := (p + Vector2(0, e.radius - 1.0)).round()
		for sx: float in [-1.0, 1.0]:
			var a0 := f + Vector2(5.0 * sx, -4.0)
			var a1 := f + Vector2(1.0 * sx, 2.0)
			_overlay.draw_line(a0, a1, UiKit.C_DEN, 3.0)
			_overlay.draw_line(a0, a1, STATUS_COLORS["troi"].lightened(0.25), 1.0)
	if e.stun_steps > 0:
		for j in 3:
			var a := _t * 6.0 + TAU * float(j) / 3.0
			var c := (head + Vector2(cos(a) * 7.0, sin(a) * 2.5)).round()
			_overlay.draw_rect(Rect2(c - Vector2(2, 1), Vector2(5, 3)), UiKit.C_DEN)
			_overlay.draw_rect(Rect2(c - Vector2(1, 2), Vector2(3, 5)), UiKit.C_DEN)
			_overlay.draw_rect(Rect2(c - Vector2(1, 0), Vector2(3, 1)), STATUS_COLORS["choang"])
			_overlay.draw_rect(Rect2(c - Vector2(0, 1), Vector2(1, 3)), STATUS_COLORS["choang"])


static func _status_count(e: Enemy) -> int:
	return (1 if e.burn_steps > 0 else 0) + (1 if e.poison_steps > 0 else 0)


# =====================================================================================================
# Sự kiện → juice, số nổi, hiệu ứng
# =====================================================================================================

func _on_events(events: Array[Dictionary]) -> void:
	for e in events:
		juice.react(e)
		var at: Vector2 = e.get("pos", Vector2.ZERO)
		match str(e["type"]):
			Events.ENEMY_HIT:
				var src := str(e.get("source", ""))
				var crit := bool(e.get("crit", false))
				if show_numbers:
					var col := UiKit.C_VANG if crit else UiKit.C_TRANG_NGA
					if src == "chay":
						col = UiKit.C_LUA
					elif src == "doc":
						col = UiKit.C_LA
					_popup(str(int(e.get("amount", 0))), at, col, 1.5 if crit else 1.0)
				if src != "chay" and src != "doc":
					fx_over.play("trung", at, "", float(randi() % 4) * PI / 2.0, 1.5 if crit else 1.2)
					fx_over.star(at, 6.0 if crit else 4.0, 0.1 if crit else 0.07, UiKit.C_VANG if crit else UiKit.C_TRANG_NGA,
						PI / 4.0 if randi() % 2 == 0 else 0.0)
					_squash[int(e.get("uid", 0))] = _t
			Events.NEAR_MISS:
				_popup_over_player("Né!", UiKit.C_NGOC)
			Events.PLAYER_DODGED:
				if str(e.get("how", "")) == "dodge":
					_popup_over_player("Độn!", UiKit.C_NGOC)
				else:
					fx_over.ring(_player_base, 6.0, 14.0, 0.25, UiKit.C_DONG_BONG, 2.0)
			Events.ENEMY_KILLED:
				_on_kill(e, at)
			Events.ENEMY_VANISHED:
				fx_over.play("chet", at, "", 0.0, 0.8, 0.6)
			Events.ENEMY_SPAWN_STARTED:
				fx_under.play("bao", at, "vong_hien", 0.0, 1.0, 0.9, SPAWN_STEPS_FULL / 60.0)
			Events.PLAYER_HIT:
				_player_hit_t = _t
			Events.DRAGON_STARTED:
				fx_under.play("song", at, "", 0.0, 1.5, 0.9)
				_chains.dragon_roar_left = ChainView.ROAR_TIME
			Events.DRAGON_WAVE:
				var r := float(e.get("radius", 40.0))
				fx_under.ring(at, 6.0, r, 0.4, Color(UiKit.C_BOT, 0.95), 2.0, 3)
				fx_under.play("song", at, "", 0.0, r / 16.0, 0.9)
				fx_over.burst(at, [UiKit.C_BOT, UiKit.C_NGOC], 24, 1.8, 0.5)
				_chains.dragon_roar_left = ChainView.ROAR_TIME
			Events.DRAGON_ENDED:
				if not bool(e.get("wave", true)):
					fx_under.play("song", at)
			Events.PICKUP_COLLECTED:
				fx_over.play("nhat", at)
			Events.PHASE_CHANGED:
				_flash_until[int(e.get("uid", 0))] = _t + PHASE_FLASH_S
				var b := rc.world.find_enemy(int(e.get("uid", 0))) if rc != null and rc.world != null else null
				if b != null:
					fx_under.ring(b.pos, 8.0, 56.0, 0.5, Color(UiKit.C_TRANG_NGA, 0.9), 2.0, 2)
			Events.SKILL_PROC:
				# Sóng Trống Đồng / tiếng Chiêng Đồng (06 §3.9: vẽ bằng code, nhiều vòng, alpha giảm dần).
				fx_under.ring(at, 8.0, 64.0, 0.45, Color(UiKit.C_DONG_BONG, 0.9), 2.0, 3)
			Events.DOOR_OPENED:
				_door_open_t = _t
			Events.ROOM_STARTED:
				_door_open_t = -1.0
				_grid_ref = null
				fx_under.clear()
				fx_over.clear()
				_flash_until.clear()
				_squash.clear()


## Hạ quái (02 §12): khói + 6–10 hạt màu quái; Tinh Anh nổ ×1 + 14 hạt; trùm phụ / trùm nổ ×2 + 40 hạt.
func _on_kill(e: Dictionary, at: Vector2) -> void:
	var kind := str(e.get("kind", ""))
	var cols := _colors_for(kind)
	if bool(e.get("boss", false)):
		fx_over.play("no", at + Vector2(-6, -4), "", 0.0, 1.2)
		fx_over.play("no", at + Vector2(7, 5), "", 0.0, 1.0)
		fx_over.burst(at, cols, 40, 1.6, 0.7)
		fx_under.ring(at, 8.0, 72.0, 0.6, Color(UiKit.C_TRANG_NGA, 0.9), 2.0, 3)
	elif bool(e.get("elite", false)):
		fx_over.play("no", at)
		fx_over.burst(at, cols, 14, 1.3)
	else:
		fx_over.play("chet", at)
		fx_over.burst(at, cols, 6 if bool(e.get("minion", false)) else 9)


## Nhãn trạng thái của người chơi ("Né!", "Độn!"): đặt TRÊN ĐẦU (trên thanh máu nhỏ), không ở tâm, để không che
## sprite; chỉ một nhãn mỗi lúc — nhãn cũ còn sống thì dùng lại ô đó (né dày không chồng 2–4 nhãn).
func _popup_over_player(text: String, col: Color) -> void:
	var at := _player_base + Vector2(0, -PLAYER_POPUP_RISE)
	if _player_popup >= 0 and _popup_age[_player_popup] < POPUP_LIFE:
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
	_popup_size[i] = sz
	_popup_scale[i] = scale_k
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
			if j == slot or _popup_age[j] >= POPUP_LIFE:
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
	return i >= 0 and i < POPUP_POOL and _popup_age[i] < POPUP_LIFE


## Số nổi lên 12 px trong 0,5 s (02 §12). 25% cuối thu nhỏ về tâm (không tối thành ô đen che quái).
func _update_popups(delta: float) -> void:
	for i in POPUP_POOL:
		if _popup_age[i] >= POPUP_LIFE:
			if _popup_labels[i].visible:
				_popup_labels[i].visible = false
			continue
		_popup_age[i] += delta
		var k := clampf(_popup_age[i] / POPUP_LIFE, 0.0, 1.0)
		var l := _popup_labels[i]
		var s := popup_scale(k) * _popup_scale[i]
		var full := _popup_size[i]
		var center := _popup_from[i] + full / 2.0 - Vector2(0, roundf(POPUP_RISE * k))
		l.scale = Vector2(s, s)
		l.position = (center - full * (s / maxf(0.001, _popup_scale[i])) / 2.0).round()
		l.modulate = popup_tint(k)


## Màu nhân cho số nổi theo tiến độ k ∈ [0, 1]: 75% đầu giữ nguyên, sau đó tối nhẹ về 70% — alpha luôn 1 (dưới alpha 1 cột viền
## chung giữa hai chữ số bị vẽ hai lần thành vạch tối "13", "×2"), và không tối hơn 70% (tối quá thì nhãn thành ô đen đặc che quái
## — báo cáo M0b lần 3, `z_muon_toi.png`). Pha tắt chủ yếu bằng thu nhỏ (`popup_scale`).
static func popup_tint(k: float) -> Color:
	var v := 1.0 if k < POPUP_FADE_FROM else lerpf(1.0, POPUP_MIN_TINT, clampf((k - POPUP_FADE_FROM) / (1.0 - POPUP_FADE_FROM), 0.0, 1.0))
	return Color(v, v, v, 1.0)


## Tỉ lệ nhân của số nổi theo k: giữ 1 tới 75%, rồi thu về POPUP_MIN_SCALE quanh tâm (không phóng to — số xếp chồng sát nhau 1 px).
static func popup_scale(k: float) -> float:
	if k < POPUP_FADE_FROM:
		return 1.0
	return lerpf(1.0, POPUP_MIN_SCALE, clampf((k - POPUP_FADE_FROM) / (1.0 - POPUP_FADE_FROM), 0.0, 1.0))
