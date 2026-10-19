class_name ChainView
extends Node2D
## Vẽ chuỗi đốt (docs/07 §8, 02 §3, 03 §3.2): thân rồng Hóa Rồng (`player.dragon_chain`) và trùm ghép mảnh (`enemy.chain`).
## Mỗi mảnh dùng tờ 16 hướng xoay sẵn của luồng D (`nhan_vat/rong_nuoc.png`, `trum/<kind>.png`): cột = hướng từ mảnh tới mảnh phía
## trước (đầu: hướng bơi) — KHÔNG xoay sprite. Vẽ đuôi → đốt → đầu. Mảnh tắt (`enabled = 0`, lặn) không vẽ; trùm lặn hết thì vẽ
## bóng đen `fx/bong_lan.png` ở `enemy.pos`. Vệt bọt `fx/vet_nuoc.png` thả ở đuôi mỗi 0,05 s khi chuỗi đang bơi; sóng loang khi lặn/trồi.
## Chớp trắng khi trúng: mảnh của chuỗi đang chớp vẽ trên lớp con có `chop_trang.gdshader`.
## Thiếu hình: vẽ vòng tròn theo `chain.radius` (không bao giờ vô hình).

const DIRS := 16
const TRAIL_EVERY := 0.05
const ROAR_TIME := 0.3                 # dau_gam 0,3 s đầu Hóa Rồng và lúc sóng kết thúc
const DRAGON_SHEET := "nhan_vat/rong_nuoc.png"

var fx_under: FxView                   # vệt nước, sóng loang (WorldView gán)
var dragon_roar_left: float = 0.0      # WorldView đặt 0,3 s ở dragon_started / dragon_wave

var _sheets: Dictionary = {}           # đường dẫn → {tex, manh} hoặc {}
var _normal: Node2D
var _flash: Node2D
var _items: Array[Dictionary] = []     # [{tex, src, dest, flash, circle?, col?}] khung đang vẽ
var _trail_t: Dictionary = {}          # uid (0 = rồng) → giây tới lần thả vệt kế
var _last_tail: Dictionary = {}        # uid → Vector2
var _was_hidden: Dictionary = {}       # uid → bool (lặn) — sóng loang khi đổi
var _shadow_tex: Texture2D
var _shadow_fps: float = 4.0
var _t: float = 0.0
var _frames: Dictionary = {}


func setup(frames: Dictionary, flash_mat: Material) -> void:
	_frames = frames
	_normal = Node2D.new()
	_normal.name = "Normal"
	_normal.draw.connect(_draw_items.bind(false))
	add_child(_normal)
	_flash = Node2D.new()
	_flash.name = "Flash"
	_flash.material = flash_mat
	_flash.draw.connect(_draw_items.bind(true))
	add_child(_flash)
	if ResourceLoader.exists("res://assets/fx/bong_lan.png"):
		_shadow_tex = load("res://assets/fx/bong_lan.png") as Texture2D
		_shadow_fps = float((frames.get("fx/bong_lan.png", {}) as Dictionary).get("fps_goi_y", 4))


func _sheet(path: String) -> Dictionary:
	if _sheets.has(path):
		return _sheets[path]
	var out := {}
	if ResourceLoader.exists("res://assets/" + path):
		var meta: Dictionary = _frames.get(path, {})
		out = {"tex": load("res://assets/" + path), "manh": meta.get("manh", {})}
	_sheets[path] = out
	return out


## Cột 16 hướng của vector (dx, dy) — 0 sang phải, tăng theo chiều kim đồng hồ màn hình (khung_hinh.json).
static func dir_column(v: Vector2) -> int:
	if v.length_squared() < 0.0001:
		return 0
	return posmod(roundi(atan2(v.y, v.x) / (TAU / DIRS)), DIRS)


## Cập nhật mỗi khung: gom mảnh cần vẽ của rồng + mọi trùm có chuỗi.
func update_chains(w: World, lag: float, delta: float, flash_uids: Dictionary) -> void:
	_t += delta
	dragon_roar_left = maxf(0.0, dragon_roar_left - delta)
	_items.clear()
	for e in w.enemies:
		if e.alive and e.chain != null and e.chain.size() > 0:
			_add_boss(e, lag, delta, bool(flash_uids.get(e.uid, false)))
	var p := w.player
	if p.state == Player.State.DRAGON and p.dragon_chain != null and p.dragon_chain.size() > 0:
		_add_dragon(p, lag, delta)
	_normal.queue_redraw()
	_flash.queue_redraw()


func _add_dragon(p: Player, lag: float, delta: float) -> void:
	var ch := p.dragon_chain
	var sh := _sheet(DRAGON_SHEET)
	var shift := -p.vel * lag
	var n := ch.size()
	# Quầng nước quanh thân = đúng vùng chạm (bán kính 14, 02 §3): rồng 16 px đọc to hơn, và thấy được quái nào sắp trúng.
	var wob := 0.5 + 0.5 * sin(_t * 14.0)
	for i in range(n - 1, -1, -1):
		var hr := float(p.stats.get("dragon_radius", 14.0)) * (1.0 if i == 0 else 0.8)
		_items.push_front({"halo": true, "center": (ch.pos[i] + shift).round(), "r": hr + wob, "flash": false})
	for i in range(n - 1, -1, -1):
		var at := (ch.pos[i] + shift).round()
		var d := _part_dir(ch, i, p.vel if p.vel.length_squared() > 1.0 else p.facing)
		var piece := "than"
		if i == 0:
			piece = "dau_gam" if dragon_roar_left > 0.0 else "dau_ngam"
		elif i == n - 1:
			piece = "duoi"
		_add_piece(sh, piece, at, d, false, ch.radius[i], UiKit.C_BOT)
	_trail(0, (ch.pos[n - 1] + shift), delta)
	_trail(-1, (ch.pos[mini(1, n - 1)] + shift), delta)


func _add_boss(e: Enemy, lag: float, delta: float, flashing: bool) -> void:
	var ch := e.chain
	var sh := _sheet("trum/%s.png" % e.kind)
	var shift := -e.vel * lag
	var hidden := not ch.any_enabled()
	if bool(_was_hidden.get(e.uid, false)) != hidden:
		_was_hidden[e.uid] = hidden
		if fx_under != null:
			fx_under.play("song", e.pos, "", 0.0, 1.25, 0.9)
	if hidden:
		if _shadow_tex != null:
			var fw := float(_shadow_tex.get_width()) / 2.0
			var fh := float(_shadow_tex.get_height())
			var fi := int(_t * _shadow_fps) % 2
			_items.append({"tex": _shadow_tex, "src": Rect2(fi * fw, 0, fw, fh), "center": (e.pos + shift).round(),
				"size": Vector2(fw, fh), "rot": e.facing.angle() if e.facing != Vector2.ZERO else 0.0, "flash": false})
		return
	var n := ch.size()
	var head_dir := e.facing if e.vel.length_squared() < 1.0 else e.vel
	for i in range(n - 1, -1, -1):
		if ch.enabled[i] == 0:
			continue
		var at := (ch.pos[i] + shift).round()
		var d := _part_dir(ch, i, head_dir)
		var role := ch.role[i]
		var piece := "dot"
		if i == ch.main_index or role == "chinh":
			piece = "dau_ha" if e.anim == "windup" or e.anim == "attack" else "dau_ngam"
		elif role == "duoi":
			piece = "duoi"
		_add_piece(sh, piece, at, d, flashing, ch.radius[i], UiKit.C_DO_SON if i == ch.main_index else UiKit.C_DONG_TOI)
	if n > 1:
		_trail(e.uid, ch.pos[n - 1] + shift, delta)


## Hướng của mảnh i: tới mảnh phía trước (i − 1); đầu: hướng bơi (vector `head_dir`), không có thì theo đốt sau.
static func _part_dir(ch: Chain, i: int, head_dir: Vector2) -> Vector2:
	if i > 0:
		return ch.pos[i - 1] - ch.pos[i]
	if head_dir.length_squared() > 0.0001:
		return head_dir
	return ch.pos[0] - ch.pos[1] if ch.size() > 1 else Vector2.RIGHT


func _add_piece(sh: Dictionary, piece: String, at: Vector2, d: Vector2, flashing: bool, r: float, fallback: Color) -> void:
	var manh: Dictionary = sh.get("manh", {})
	if sh.is_empty() or not manh.has(piece):
		_items.append({"circle": true, "center": at, "r": r, "col": fallback, "flash": flashing})
		return
	var m: Dictionary = manh[piece]
	var k: Array = m.get("khung", [16, 16])
	var w := float(k[0])
	var h := float(k[1])
	var col := dir_column(d) % maxi(1, int(m.get("so_khung", DIRS)))
	var src := Rect2(float(m.get("x", 0)) + col * w, float(m.get("y", 0)), w, h)
	_items.append({"tex": sh["tex"], "src": src, "center": at, "size": Vector2(w, h), "rot": 0.0, "flash": flashing})


func _trail(uid: int, tail: Vector2, delta: float) -> void:
	if fx_under == null:
		return
	var left := float(_trail_t.get(uid, 0.0)) - delta
	var last: Vector2 = _last_tail.get(uid, tail)
	if left <= 0.0:
		left = TRAIL_EVERY
		if last.distance_to(tail) > 0.3:
			fx_under.play("vet", tail.round(), "", 0.0, 1.0, 0.85)
		_last_tail[uid] = tail
	_trail_t[uid] = left


## Số mảnh khung vừa gom (test).
func drawn_count() -> int:
	return _items.size()


func _draw_items(flash_layer: bool) -> void:
	var layer := _flash if flash_layer else _normal
	for it in _items:
		if bool(it["flash"]) != flash_layer:
			continue
		if it.has("halo"):
			layer.draw_circle(it["center"], float(it["r"]), Color(UiKit.C_NGOC, 0.16))
			layer.draw_arc(it["center"], float(it["r"]), 0.0, TAU, 24, Color(UiKit.C_BOT, 0.35), 1.0)
			continue
		if it.has("circle"):
			layer.draw_circle(it["center"], float(it["r"]), it["col"])
			layer.draw_arc(it["center"], float(it["r"]), 0.0, TAU, 20, UiKit.C_DEN, 1.0)
			continue
		var sz: Vector2 = it["size"]
		var c: Vector2 = it["center"]
		var rot := float(it["rot"])
		if rot != 0.0:
			layer.draw_set_transform(c, rot)
			layer.draw_texture_rect_region(it["tex"], Rect2(-sz / 2.0, sz), it["src"])
			layer.draw_set_transform(Vector2.ZERO)
		else:
			layer.draw_texture_rect_region(it["tex"], Rect2((c - sz / 2.0).round(), sz), it["src"])
