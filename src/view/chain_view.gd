class_name ChainView
extends Node2D
## Vẽ chuỗi đốt (docs/07 §8, 02 §3, 03 §3.2): thân rồng Hóa Rồng (`player.dragon_chain`) và trùm ghép mảnh (`enemy.chain`).
## Mỗi mảnh dùng tờ 16 hướng xoay sẵn HD của luồng D (`nhan_vat/rong_nuoc.png`, `trum/<kind>.png`, ti_le 0,25): cột = hướng từ mảnh
## tới mảnh phía trước (đầu: hướng bơi) — KHÔNG xoay sprite. Vẽ đuôi → đốt → đầu (mảnh trước đè mảnh sau: đốt rồng là ống hở, thứ tự
## sai sẽ lộ đầu ống). Rồng: tên mảnh theo `meta.chuoi` (`dau` → `dau_ngam`/`dau_gam`, `than`, `than_sau`, `duoi`; chuỗi dài hơn thì lặp
## `than_sau`). Mảnh tắt (`enabled = 0`, lặn) không vẽ; trùm lặn hết thì vẽ bóng `fx/bong_lan.png` (đầu chĩa phải → xoay theo hướng đuổi).
## Vệt bọt `fx/vet_nuoc.png` thả ở đuôi mỗi 0,05 s khi chuỗi đang bơi; sóng loang khi lặn/trồi.
## Rồng: vòng chấm chàm-điệp đúng vùng chạm (bán kính 14, 02 §3) — in bằng chấm, không quầng mờ (06 §0.1).
## Chớp trắng khi trúng: mảnh của chuỗi đang chớp vẽ trên lớp con có `chop_trang.gdshader` ("in bản trắng").
## Thiếu hình: vẽ vòng tròn theo `chain.radius` (không bao giờ vô hình).

const DIRS := 16
const TRAIL_EVERY := 0.05
## Vệt phụ gần đầu rồng (ngoài đặc tả "sau đuôi mỗi ~0,05 s"): thưa hơn để bớt hoạt cảnh lúc Hóa Rồng (review M1 F, cảnh nặng nhất).
const TRAIL_HEAD_EVERY := 0.1
const ROAR_TIME := 0.3                 # dau_gam 0,3 s đầu Hóa Rồng và lúc sóng kết thúc
const DRAGON_SHEET := "nhan_vat/rong_nuoc.png"
## 1.2 Thánh Gióng (docs/11 §2 #3): tuyệt chiêu Ngựa Sắt = Hóa Rồng ở lõi; view vẽ ngựa sắt (khung `phi<i>`, đầu sang phải — sang trái lật
## ngang, nghiêng ≤ HORSE_TILT theo hướng dọc) tại đầu chuỗi, lửa phun (`lua<j>`) ở `mieng`, vệt lửa (`vet_lua<j>`) thả ở đuôi chuỗi.
const HORSE_SHEET := "nhan_vat/ngua_sat.png"
const HORSE_TILT := 0.31               # rad (≈ 18°)
const HORSE_FPS := 12.0
const FIRE_TRAIL_EVERY := 0.06
const FIRE_TRAIL_LIFE := 0.5
const SHADOW_SHEET := "fx/bong_lan.png"

var fx_under: FxView                   # vệt nước, sóng loang (WorldView gán)
var dragon_roar_left: float = 0.0      # WorldView đặt 0,3 s ở dragon_started / dragon_wave
## false: không vẽ bóng lặn ở lớp này (WorldView vẽ mảng mực + vây ở lớp Shadows, DƯỚI người chơi — bóng đuổi tới đúng chân Long Quân,
## vẽ trên thì che mất nhân vật; vòng đỏ trồi lên do lớp báo trước trên cùng lo).
var draw_dive_shadow: bool = true

var _sheets: Dictionary = {}           # đường dẫn → {tex, manh, k, chuoi} hoặc {}
var _normal: Node2D
## Lửa cáo sau lưng bản thật Hồ Tinh lúc hóa người: lớp riêng KHÔNG nhuộm Ác Mộng (AcMong.BO_QUA "Chains/LuaThat") — dấu đọc được duy nhất
## phân biệt bản thật (03 §4.3; 07 §9.5 "≥ 2 pixel màu lửa cáo ở 50%, cả Thường và Ác Mộng" — ảnh Pixel 3 28/10: nhuộm đêm kéo lửa về
## nâu xám, 0 px). Vẽ trước lớp Normal nên vẫn nằm sau thân.
var _fire: Node2D
var _world: World                      # thế giới của khung đang gom (trùm chương 3 hỏi AI theo world: giáp, trống)
var _flash: Node2D
var _items: Array[Dictionary] = []     # [{tex, src, center, size, rot, flash} | {circle} | {halo}] khung đang vẽ
var _trail_t: Dictionary = {}          # uid (0 = rồng) → giây tới lần thả vệt kế
var _last_tail: Dictionary = {}        # uid → Vector2
var _was_hidden: Dictionary = {}       # uid → bool (lặn) — sóng loang khi đổi
var _shadow_tex: Texture2D
var _shadow_fps: float = 4.0
var _shadow_size: Vector2 = Vector2(160, 72)
var _shadow_k: float = 0.25
var _t: float = 0.0
var _frames: Dictionary = {}
## Trùm gục (GĐMT / nc lượt 3: "trùm biến mất trong 0,6 s"): khung cuối của từng đốt thành mảnh vỡ văng ra (SHATTER_FLY_S), rồi chìm
## xuống hồ — thu nhỏ, sẫm về mực, mờ dần tới SHATTER_S; mỗi đốt chìm để lại một vòng sóng. Thuần hiển thị.
const SHATTER_FLY_S := 0.35
const SHATTER_S := 1.3
var _last_boss: Dictionary = {}        # uid → Array[Dictionary] mảnh trùm của khung gần nhất (còn sống)
var _wreck: Array[Dictionary] = []     # {it, vel, spin, t, sunk}
## Chấm của vòng chạm rồng: một texture nhỏ (vành điệp + lõi chàm) vẽ bằng draw_texture_rect — cả vòng gom MỘT lô. Trước đây mỗi chấm là
## 2 × draw_circle (mỗi cái một polygon = một draw call): 4 đốt × 14 chấm × 2 ≈ 112 draw call — đúng số 139–160 lúc Hóa Rồng đo trên
## Pixel 3 (bao-cao/2026-10-19-pixel3-lan0.md §4).
const HALO_DOTS := 14
const HALO_DOT_R := 1.3                # px logic (vành điệp); lõi chàm 0,8
var _dot_tex: Texture2D               # (không dùng static var: giữ tài nguyên tới lúc thoát → "resources still in use")
var _dragon_node: Node2D
## Material trang phục cho thân rồng của người chơi (WorldView.costume_material chuyển xuống); null = màu gốc.
var costume_material: Material:
	set(m):
		costume_material = m
		if _dragon_node != null:
			_dragon_node.material = m


func setup(frames: Dictionary, flash_mat: Material) -> void:
	_frames = frames
	_fire = Node2D.new()
	_fire.name = "LuaThat"
	_fire.draw.connect(_draw_fire)
	add_child(_fire)
	_normal = Node2D.new()
	_normal.name = "Normal"
	_normal.draw.connect(_draw_items.bind(false))
	add_child(_normal)
	# Story 007 (trang phục, 04 §6): thân rồng của người chơi vẽ ở nút riêng để gắn `costume_material` (đổi bảng màu) mà không tô màu trùm.
	# Không trang phục: material = null → vẽ y như trước (cùng thứ tự: rồng vẫn sau mọi mảnh trùm thường, dưới lớp chớp).
	_dragon_node = Node2D.new()
	_dragon_node.name = "Rong"
	_dragon_node.draw.connect(_draw_items.bind(false, true))
	add_child(_dragon_node)
	_flash = Node2D.new()
	_flash.name = "Flash"
	_flash.material = flash_mat
	_flash.draw.connect(_draw_items.bind(true))
	add_child(_flash)
	if ResourceLoader.exists("res://assets/" + SHADOW_SHEET):
		_shadow_tex = load("res://assets/" + SHADOW_SHEET) as Texture2D
		var sm: Dictionary = frames.get(SHADOW_SHEET, {})
		_shadow_fps = float(sm.get("fps_goi_y", 4))
		_shadow_size = Vector2(UiKit.khung_px(sm, Vector2i(160, 72)))
		_shadow_k = UiKit.ti_le(sm) if sm.has("ti_le") else 0.25


func _sheet(path: String) -> Dictionary:
	if _sheets.has(path):
		return _sheets[path]
	var out := {}
	if ResourceLoader.exists("res://assets/" + path):
		var meta: Dictionary = _frames.get(path, {})
		out = {"tex": load("res://assets/" + path), "manh": meta.get("manh", {}), "k": UiKit.ti_le(meta),
			"chuoi": meta.get("chuoi", ["dau", "than", "than_sau", "duoi"]), "xoay": str(meta.get("kieu", "")) == "xoay", "meta": meta}
	_sheets[path] = out
	return out


## Cột 16 hướng của vector (dx, dy) — 0 sang phải, tăng theo chiều kim đồng hồ màn hình (khung_hinh.json).
static func dir_column(v: Vector2) -> int:
	if v.length_squared() < 0.0001:
		return 0
	return posmod(roundi(atan2(v.y, v.x) / (TAU / DIRS)), DIRS)


## Tên mảnh rồng cho đốt i của chuỗi n đốt (`meta.chuoi`: dau, than, than_sau, duoi; chuỗi dài hơn lặp `than_sau`).
static func dragon_piece(chuoi: Array, i: int, n: int, roaring: bool) -> String:
	if i == 0:
		return "dau_gam" if roaring else "dau_ngam"
	if i == n - 1:
		return "duoi"
	if chuoi.size() >= 3 and i < chuoi.size() - 1:
		var nm := str(chuoi[i])
		if nm != "dau" and nm != "duoi":
			return nm
	return "than_sau" if i > 1 else "than"


## Giao Long (1.1, GiaoLongAI `surfaced`): lặn = chìm dưới nước — nhuộm chàm + mờ 0,55 (mọi mảnh nhận ×0,5); nổi (Hình Rồng) = màu in đủ.
## AI khác / null → trắng (không đổi). Ví dụ: `ChainView.dive_mod(ai)` → Color(0.62, 0.74, 0.82, 0.55) khi `ai.surfaced` = false.
const DIVE_MOD := Color(0.62, 0.74, 0.82, 0.55)


static func dive_mod(ai: Object) -> Color:
	if ai == null or ai.get("surfaced") == null:
		return Color.WHITE
	return Color.WHITE if bool(ai.get("surfaced")) else DIVE_MOD


## Cập nhật mỗi khung: gom mảnh cần vẽ của rồng + mọi trùm có chuỗi.
func update_chains(w: World, lag: float, delta: float, flash_uids: Dictionary) -> void:
	_t += delta
	_world = w
	dragon_roar_left = maxf(0.0, dragon_roar_left - delta)
	_items.clear()
	for e in w.enemies:
		if e.alive and e.chain != null and e.chain.size() > 0:
			var from := _items.size()
			_add_boss(e, lag, delta, bool(flash_uids.get(e.uid, false)))
			var dm := dive_mod(boss_ai_with(e, "hinh_rong_until"))
			if dm != Color.WHITE:
				for j in range(from, _items.size()):
					_items[j]["mod"] = (_items[j].get("mod", Color.WHITE) as Color) * dm
			var mine: Array[Dictionary] = []
			for j in range(from, _items.size()):
				if _items[j].has("boss"):
					mine.append(_items[j])
			_last_boss[e.uid] = mine
	_update_wreck(delta)
	var p := w.player
	_age_fire_trail(delta)
	if p.state == Player.State.DRAGON and p.dragon_chain != null and p.dragon_chain.size() > 0 and p.is_thanh_giong() \
			and not _sheet(HORSE_SHEET).is_empty():
		_add_horse(p, lag, delta)   # 1.2: ngựa sắt (không áp trang phục Long Quân — lớp Normal)
	elif p.state == Player.State.DRAGON and p.dragon_chain != null and p.dragon_chain.size() > 0:
		var from_d := _items.size()
		_add_dragon(p, lag, delta)
		for j in range(from_d, _items.size()):
			if not _items[j].has("halo"):   # vòng chấm vùng chạm giữ màu chàm (đọc luật), chỉ thân rồng đổi màu trang phục
				_items[j]["rong"] = true
	elif _dr_on:
		_dr_on = false
		_dr_path.clear()
	# Perf: không có mảnh nào (không trùm chuỗi / rồng / mảnh vỡ — phần lớn các phòng) thì bốn lớp không vẽ lại; khung trước còn mảnh thì
	# vẽ lại một lần để xoá.
	var has := not _items.is_empty()
	if has or _drew_any:
		_normal.queue_redraw()
		_dragon_node.queue_redraw()
		_fire.queue_redraw()
		_flash.queue_redraw()
	_drew_any = has


var _drew_any: bool = true


var _fire_trail: Array[Dictionary] = []   # vệt lửa ngựa sắt: {pos, t, j}
var _fire_trail_left: float = 0.0


func _age_fire_trail(delta: float) -> void:
	for f in _fire_trail:
		f["t"] = float(f["t"]) + delta
	while not _fire_trail.is_empty() and float(_fire_trail[0]["t"]) >= FIRE_TRAIL_LIFE:
		_fire_trail.pop_front()


## Số vệt lửa đang cháy (test).
func fire_trail_count() -> int:
	return _fire_trail.size()


## Góc nghiêng + lật của ngựa sắt theo hướng `d`: [lật trái (bool), góc rad]. Ví dụ: `horse_pose(Vector2.LEFT)` → [true, 0.0].
static func horse_pose(d: Vector2) -> Array:
	if d.length_squared() < 0.0001:
		d = Vector2.RIGHT
	var left := d.x < -0.05
	var tilt := clampf(atan2(d.y, absf(d.x)), -HORSE_TILT, HORSE_TILT)
	return [left, -tilt if left else tilt]


func _add_horse(p: Player, lag: float, delta: float) -> void:
	var ch := p.dragon_chain
	var sh := _sheet(HORSE_SHEET)
	var meta: Dictionary = sh.get("meta", {})
	var manh: Dictionary = sh.get("manh", {})
	var shift := -p.vel * lag
	var n := ch.size()
	var head := ch.pos[0] + shift
	# vệt lửa ở đuôi chuỗi (dưới ngựa)
	_fire_trail_left -= delta
	if _fire_trail_left <= 0.0:
		_fire_trail_left = FIRE_TRAIL_EVERY
		_fire_trail.append({"pos": ch.pos[n - 1] + shift, "t": 0.0, "j": _fire_trail.size() % 2})
	for f in _fire_trail:
		var m: Dictionary = manh.get("vet_lua%d" % int(f["j"]), {})
		if m.is_empty():
			continue
		var a := 1.0 - float(f["t"]) / FIRE_TRAIL_LIFE
		var kk := float(sh.get("k", 0.25)) * (0.6 + 0.5 * a)
		_add_rot_piece(sh, m, f["pos"], Vector2.RIGHT, kk, false)
		_items[_items.size() - 1]["mod"] = Color(1, 1, 1, clampf(a * 1.4, 0.0, 1.0))
	# vùng chạm (như rồng): vòng chấm quanh đầu + đốt
	for i in range(n - 1, -1, -1):
		var hr := float(p.stats.get("dragon_radius", 14.0)) * (1.0 if i == 0 else 0.8)
		_items.append({"halo": true, "center": ch.pos[i] + shift, "r": hr, "flash": false, "spin": _t * (1.6 if i % 2 == 0 else -1.6)})
	var d := p.vel if p.vel.length_squared() > 1.0 else p.facing
	var pose := horse_pose(d)
	var left: bool = pose[0]
	var rot: float = pose[1]
	var k := float(sh.get("k", 0.25))
	var body: Dictionary = manh.get("phi%d" % (int(_t * HORSE_FPS) % maxi(1, int(meta.get("so_phi", 4)))), {})
	if body.is_empty():
		_items.append({"circle": true, "center": head, "r": 14.0, "col": UiKit.MUC, "flash": false})
		return
	var sz := Vector2(float((body["khung"] as Array)[0]), float((body["khung"] as Array)[1]))
	var tam := _vec2(body.get("tam", [sz.x / 2.0, sz.y / 2.0]))
	_items.append({"tex": sh["tex"], "src": Rect2(float(body.get("x", 0)), float(body.get("y", 0)), sz.x, sz.y), "center": head,
		"size": sz, "k": -k if left else k, "ky": k, "off": tam, "rot": rot, "flash": false})
	# lửa phun phía trước miệng (nhịp 10 fps)
	var lm: Dictionary = manh.get("lua%d" % (int(_t * 10.0) % 2), {})
	if not lm.is_empty():
		var mouth := (_vec2(meta.get("mieng", [0, 0])) - _vec2(meta.get("tam", [0, 0]))) * k
		if left:
			mouth.x = -mouth.x
		var at := head + mouth.rotated(rot)
		var lsz := Vector2(float((lm["khung"] as Array)[0]), float((lm["khung"] as Array)[1]))
		_items.append({"tex": sh["tex"], "src": Rect2(float(lm.get("x", 0)), float(lm.get("y", 0)), lsz.x, lsz.y), "center": at,
			"size": lsz, "k": -k if left else k, "ky": k, "off": _vec2(lm.get("tam", [0, lsz.y / 2.0])), "rot": rot, "flash": false})


static func _vec2(a: Variant) -> Vector2:
	if a is Array and (a as Array).size() >= 2:
		return Vector2(float(a[0]), float(a[1]))
	return Vector2.ZERO


func _add_dragon(p: Player, lag: float, delta: float) -> void:
	var ch := p.dragon_chain
	var sh := _sheet(DRAGON_SHEET)
	var shift := -p.vel * lag
	var n := ch.size()
	# Vùng chạm (bán kính 14, 02 §3): vòng chấm in quanh đầu + đốt — thấy được quái nào sắp trúng.
	for i in range(n - 1, -1, -1):
		var hr := float(p.stats.get("dragon_radius", 14.0)) * (1.0 if i == 0 else 0.8)
		_items.append({"halo": true, "center": ch.pos[i] + shift, "r": hr, "flash": false, "spin": _t * (1.6 if i % 2 == 0 else -1.6)})
	if bool(sh.get("xoay", false)):
		_add_dragon_path(p, ch.pos[0] + shift, sh, delta)
		return
	var chuoi: Array = sh.get("chuoi", [])
	for i in range(n - 1, -1, -1):
		var at := ch.pos[i] + shift
		var d := _part_dir(ch, i, p.vel if p.vel.length_squared() > 1.0 else p.facing)
		_add_piece(sh, dragon_piece(chuoi, i, n, dragon_roar_left > 0.0), at, d, false, ch.radius[i], UiKit.CHAM_SANG)
	_trail(0, (ch.pos[n - 1] + shift), delta)
	_trail(-1, (ch.pos[mini(1, n - 1)] + shift), delta, TRAIL_HEAD_EVERY)


# -----------------------------------------------------------------------------------------------------------------------------
# Rồng bản 3 (D, chơi thử lượt 2: "rồng 3–4 ô, mảnh, thua mockup_trum"): tờ MỘT hướng (`kieu` = "xoay"), rồng ≈ 9 ô. CHỈ LÀ HÌNH — lõi
# vẫn 4 đốt khoảng 10 + bán kính chạm 14 (vòng chấm ở trên vẽ đúng vùng chạm). Thân = dải liền `than_dai` UỐN theo VẾT LƯỚT của đầu
# (đầu = đốt lõi 0) bằng lưới tam giác, cộng sóng chữ S chạy dọc thân (`song`); đầu là mảnh xoay theo hướng vết, vẽ trên thân. Lúc hóa
# rồng: thân duỗi thẳng sau đầu theo hướng bơi rồi uốn theo vết; phóng 0,65 → 1,16 → 1 trong 0,32 s (bật ra). Mây Đông Sơn (`may`) bám
# đầu và vây đuôi.

## Vết lướt của đầu rồng (px logic, mới nhất trước) + quãng tích luỹ — mỗi khung dựng lại `_dr_len`.
var _dr_path: PackedVector2Array = PackedVector2Array()
var _dr_len: PackedFloat32Array = PackedFloat32Array()
var _dr_on: bool = false
var _dr_t: float = 0.0                 # giây từ lúc hóa rồng (phóng bật ra)
const DRAGON_POP_TIME := 0.32


## Hệ số phóng lúc kích hoạt: 0,65 → ~1,16 (0,14 s) → 1 (0,32 s).
static func dragon_pop(t: float) -> float:
	return lerpf(0.65, 1.0, smoothstep(0.0, 0.14, t)) + 0.16 * sin(clampf(t / DRAGON_POP_TIME, 0.0, 1.0) * PI)


func _dragon_track(head: Vector2, fwd: Vector2, need: float, delta: float) -> void:
	if not _dr_on or _dr_path.is_empty():
		_dr_on = true
		_dr_t = 0.0
		_dr_path = PackedVector2Array([head, head - fwd * need])
	else:
		_dr_t += delta
		if _dr_path[0].distance_to(head) >= 1.0:
			_dr_path.insert(0, head)
		else:
			_dr_path[0] = head
	# quãng tích luỹ; cắt phần thừa sau `need`, thiếu thì nối dài đoạn cuối
	_dr_len.resize(_dr_path.size())
	_dr_len[0] = 0.0
	var keep := _dr_path.size()
	for i in range(1, _dr_path.size()):
		_dr_len[i] = _dr_len[i - 1] + _dr_path[i].distance_to(_dr_path[i - 1])
		if _dr_len[i - 1] >= need:
			keep = i
			break
	if keep < _dr_path.size():
		_dr_path.resize(keep)
		_dr_len.resize(keep)
	var last := _dr_path.size() - 1
	if _dr_len[last] < need:
		var dir := (_dr_path[last] - _dr_path[last - 1]).normalized() if last > 0 else -fwd
		if dir == Vector2.ZERO:
			dir = -fwd
		_dr_path.append(_dr_path[last] + dir * (need - _dr_len[last] + 1.0))
		_dr_len.append(need + 1.0)


## Điểm trên vết ở quãng s (0 = đầu).
func _dr_at(s: float) -> Vector2:
	var n := _dr_path.size()
	if n == 1 or s <= 0.0:
		return _dr_path[0]
	var i := clampi(_dr_len.bsearch(s), 1, n - 1)
	var l0 := _dr_len[i - 1]
	var seg := maxf(0.0001, _dr_len[i] - l0)
	return _dr_path[i - 1].lerp(_dr_path[i], clampf((s - l0) / seg, 0.0, 1.0))


## Điểm trên thân (vết + sóng chữ S lệch ngang). song = [biên độ, bước sóng, tần số, từ s, đủ s].
func _dr_body(s: float, song: PackedFloat32Array) -> Vector2:
	var a := _dr_at(s - 2.0)
	var b := _dr_at(s + 2.0)
	var tg := (a - b).normalized()
	var off := song[0] * smoothstep(song[3], song[4], s) * sin(TAU * (s / maxf(1.0, song[1]) - song[2] * _t))
	return _dr_at(s) + tg.orthogonal() * off


func _add_dragon_path(p: Player, head: Vector2, sh: Dictionary, delta: float) -> void:
	var meta: Dictionary = sh.get("meta", {})
	var manh: Dictionary = sh.get("manh", {})
	var fwd := p.vel if p.vel.length_squared() > 1.0 else p.facing
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector2.UP
	var mui := float(meta.get("mui_duoi_s", 118.0))
	var td: Dictionary = meta.get("than_dai", {})
	var s_cuoi := float(td.get("s_cuoi", mui + 3.0))
	_dragon_track(head, fwd, s_cuoi * 1.25 + 24.0, delta)
	var e := dragon_pop(_dr_t)
	var sg: Dictionary = meta.get("song", {})
	var song := PackedFloat32Array([float(sg.get("bien_do", 18.0)) * e, float(sg.get("buoc_song", 120.0)) * e, float(sg.get("tan_so", 1.1)),
		float(sg.get("tu_s", 12.0)) * e, float(sg.get("du_s", 46.0)) * e])
	var k := float(sh.get("k", 0.25)) * e
	var clouds: Array = meta.get("may", [])
	# thân liền (dưới cùng) → mây đuôi → mây đầu → đầu (trên cùng)
	var strip := _dragon_strip(sh, manh.get(str(td.get("manh", "than_dai")), {}) as Dictionary, td, song, e)
	if not strip.is_empty():
		_items.append(strip)
	for m: Variant in clouds:
		if float((m as Dictionary).get("s", 0.0)) >= mui * 0.5:
			_add_cloud(sh, m as Dictionary, song, e)
	for m: Variant in clouds:
		if float((m as Dictionary).get("s", 0.0)) < mui * 0.5:
			_add_cloud(sh, m as Dictionary, song, e)
	var at := _dr_body(0.0, song)
	var d := at - _dr_body(6.0 * e, song)
	_add_rot_piece(sh, manh.get("dau_gam" if dragon_roar_left > 0.0 else "dau_ngam", {}) as Dictionary, at, d if d.length_squared() > 0.0001 else fwd,
		k, false)
	_trail(0, _dr_body(mui * e, song), delta)
	_trail(-1, _dr_body(18.0 * e, song), delta, TRAIL_HEAD_EVERY)


## Lưới tam giác của dải thân liền (`than_dai`): so_doan đoạn từ s_dau tới s_cuoi, mỗi mặt cắt = điểm thân ± pháp tuyến × nửa bề dày
## dải (theo `tam`), UV = cột px của dải tại quãng s (x = tam.x − s × px_logic). Một lệnh vẽ (một draw call).
func _dragon_strip(sh: Dictionary, m: Dictionary, td: Dictionary, song: PackedFloat32Array, e: float) -> Dictionary:
	var tex := sh.get("tex") as Texture2D
	if m.is_empty() or tex == null:
		return {}
	var kh: Array = m.get("khung", [16, 16])
	var tam: Array = m.get("tam", [0, 0])
	var px := 1.0 / maxf(0.0001, float(sh.get("k", 0.25)))
	var ts := tex.get_size()
	var mx := float(m.get("x", 0))
	var my := float(m.get("y", 0))
	var top := -float(tam[1]) / px * e
	var bot := (float(kh[1]) - float(tam[1])) / px * e
	var n := maxi(2, int(td.get("so_doan", 30)))
	var s_a := float(td.get("s_dau", 0.0))
	var s_b := float(td.get("s_cuoi", 120.0))
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	pts.resize(2 * (n + 1))
	uvs.resize(2 * (n + 1))
	for j in n + 1:
		var s := lerpf(s_a, s_b, float(j) / float(n))
		var se := s * e
		var c := _dr_body(se, song)
		var tg := (_dr_body(se - 1.5, song) - _dr_body(se + 1.5, song)).normalized()
		if tg == Vector2.ZERO:
			tg = Vector2.RIGHT
		var ny := Vector2(-tg.y, tg.x)     # +y cục bộ của dải (+x = về đầu) — khớp draw_set_transform của đầu
		pts[2 * j] = c + ny * top
		pts[2 * j + 1] = c + ny * bot
		var u := (mx + float(tam[0]) - s * px) / ts.x
		uvs[2 * j] = Vector2(u, my / ts.y)
		uvs[2 * j + 1] = Vector2(u, (my + float(kh[1])) / ts.y)
	var idx := PackedInt32Array()
	idx.resize(6 * n)
	for j in n:
		var a := 2 * j
		idx[6 * j] = a
		idx[6 * j + 1] = a + 1
		idx[6 * j + 2] = a + 2
		idx[6 * j + 3] = a + 1
		idx[6 * j + 4] = a + 3
		idx[6 * j + 5] = a + 2
	return {"strip": true, "tex": tex, "pts": pts, "uvs": uvs, "idx": idx, "flash": false}


## Mây Đông Sơn: bám thân ở quãng s, lệch ngang o (logic), nhấp nhô chậm theo pháp tuyến.
func _add_cloud(sh: Dictionary, m: Dictionary, song: PackedFloat32Array, e: float) -> void:
	var s := float(m.get("s", 0.0)) * e
	var a := _dr_body(s - 3.0, song)
	var b := _dr_body(s + 3.0, song)
	var tg := (a - b).normalized()
	if tg == Vector2.ZERO:
		tg = Vector2.RIGHT
	var o := float(m.get("o", 0.0)) * e + sin(_t * 3.1 + s * 0.13) * 1.6
	var at := _dr_body(s, song) + tg.orthogonal() * o - tg * (1.0 + sin(_t * 2.3 + s) * 1.2)
	var manh: Dictionary = sh.get("manh", {})
	_add_rot_piece(sh, manh.get(str(m.get("manh", "")), {}) as Dictionary, at, tg, float(sh.get("k", 0.25)) * e, false)


## Mảnh tờ một hướng: xoay theo d, gốc = `tam` (px trong ô); `lat` + hướng sang trái → lật dọc (vây lưng / mắt ở trên).
func _add_rot_piece(sh: Dictionary, m: Dictionary, at: Vector2, d: Vector2, k: float, flashing: bool) -> void:
	if m.is_empty():
		return
	var kk: Array = m.get("khung", [16, 16])
	var sz := Vector2(float(kk[0]), float(kk[1]))
	var tam: Array = m.get("tam", [sz.x / 2.0, sz.y / 2.0])
	var rot := d.angle()
	var ky := -k if bool(m.get("lat", false)) and cos(rot) < 0.0 else k
	_items.append({"tex": sh["tex"], "src": Rect2(float(m.get("x", 0)), float(m.get("y", 0)), sz.x, sz.y), "center": at, "size": sz,
		"k": k, "ky": ky, "off": Vector2(float(tam[0]), float(tam[1])), "rot": rot, "flash": flashing})


func _add_boss(e: Enemy, lag: float, delta: float, flashing: bool) -> void:
	var ch := e.chain
	var sh := _sheet("trum/%s.png" % e.kind.trim_suffix("_gia"))
	var shift := -e.vel * lag
	var kieu_than := str((sh.get("meta", {}) as Dictionary).get("kieu_than", ""))
	if kieu_than == "cao":
		_add_fox(e, sh, shift, flashing)
		return
	if kieu_than == "ret":
		_add_centipede(e, sh, shift, delta, flashing)
		return
	if kieu_than == "cay":
		_add_tree(e, sh, shift, flashing)
		return
	var hidden := not ch.any_enabled()
	if bool(_was_hidden.get(e.uid, false)) != hidden:
		_was_hidden[e.uid] = hidden
		if fx_under != null:
			fx_under.play("song", e.pos, "", 0.0, 1.25, 0.9)
			if not hidden:   # trồi: vòng bọt sóng xoắn Đông Sơn quanh đầu (D lượt 3: "chưa có bọt sóng khi trồi")
				fx_under.play("troi", ch.pos[ch.main_index] if ch.size() > 0 else e.pos, "", 0.0, 1.0)
	if hidden:
		if _shadow_tex != null and draw_dive_shadow:
			var fi := int(_t * _shadow_fps) % 2
			_items.append({"tex": _shadow_tex, "src": Rect2(fi * _shadow_size.x, 0, _shadow_size.x, _shadow_size.y),
				"center": e.pos + shift, "size": _shadow_size, "k": _shadow_k,
				"rot": e.facing.angle() if e.facing != Vector2.ZERO else 0.0, "flash": false})
		return
	var n := ch.size()
	var head_dir := e.facing if e.vel.length_squared() < 1.0 else e.vel
	var meta: Dictionary = sh.get("meta", {})
	var sfx := str((meta.get("hau_to_pha", {}) as Dictionary).get(str(e.phase), "")) if meta.get("hau_to_pha") is Dictionary else ""
	var head_mouth := _mouth_piece(e, meta)
	for i in range(n - 1, -1, -1):
		if ch.enabled[i] == 0:
			continue
		var at := ch.pos[i] + shift
		var d := _part_dir(ch, i, head_dir)
		var role := ch.role[i]
		var piece := "dot"
		if i == ch.main_index or role == "chinh":
			if head_mouth != "":
				piece = head_mouth
			else:
				piece = "dau_ha" if e.anim == "windup" or e.anim == "attack" else "dau_ngam"
		elif role == "duoi":
			piece = "duoi"
		piece = _phase_piece(sh, piece, sfx)
		_add_piece(sh, piece, at, d, flashing, ch.radius[i], UiKit.SON if i == ch.main_index else UiKit.MUC)
		_items[_items.size() - 1]["boss"] = true
	if n > 1:
		_trail(e.uid, ch.pos[n - 1] + shift, delta)


# -----------------------------------------------------------------------------------------------------------------------------
# Trùm cáo chương 2 (Cáo Ba Đuôi, Hồ Tinh — tờ `kieu_than` "cao" của D, khung_hinh.json): THÂN là thú bốn chân nhìn nghiêng — không xoay
# theo hướng chạy, chỉ lật ngang theo hướng nhìn; ĐUÔI là các chuỗi 3 đốt bám mông, mỗi đốt xoay theo vector tới đốt cha (đốt 1 → thân).
# Tư thế thân: thuộc tính AI `hinh` (hoặc `Enemy.vars.hinh`) → `tu_the` của tờ; không có thì theo `anim`. Bản giả (`vars.gia` hoặc kind
# `<id>_gia`): chóp đuôi không lửa, hóa người không có đuôi lửa sau lưng (03 §4.2 C, §4.3 D). Chỉ là hình — hitbox/AI của luồng B.

var _fox_left: Dictionary = {}         # uid → bool (giữ hướng nhìn khi đứng thẳng đứng)


static func is_decoy(e: Enemy) -> bool:
	return bool(e.vars.get("gia", false)) or e.kind.ends_with("_gia")


## Tư thế thân cáo: AI `hinh` → vars.hinh → theo anim (windup/attack → vo, choáng → choang, còn lại di).
static func fox_pose(e: Enemy) -> String:
	for a in e.ai:
		if a != null and a.get("hinh") != null and str(a.get("hinh")) != "":
			return str(a.get("hinh"))
	if e.vars.get("hinh") is String and str(e.vars["hinh"]) != "":
		return str(e.vars["hinh"])
	if e.is_stunned() or e.anim == "stun":
		return "choang"
	if e.anim == "windup" or e.anim == "attack":
		return "vo"
	return "di"


## Đốt thứ mấy trong đuôi (1 = sát thân) và chỉ số đốt cha: theo id `duoi_<k>_<j>` nếu có, không thì theo thứ tự [thân, đuôi1 1..n, ...].
static func fox_tail_link(ch: Chain, i: int, seg_n: int) -> Vector2i:
	var main := ch.main_index
	var id := ch.part_id[i] if i < ch.part_id.size() else ""
	var parts := id.split("_")
	if parts.size() >= 3 and parts[0] == "duoi" and parts[parts.size() - 1].is_valid_int():
		var j := int(parts[parts.size() - 1])
		if j <= 1:
			return Vector2i(1, main)
		var want := "_".join(parts.slice(0, parts.size() - 1)) + "_%d" % (j - 1)
		var at := ch.part_id.find(want)
		return Vector2i(j, at if at >= 0 else i - 1)
	var r := i if i < main else i - 1
	var j2 := r % maxi(1, seg_n) + 1
	return Vector2i(j2, main if j2 == 1 else i - 1)


func _add_fox(e: Enemy, sh: Dictionary, shift: Vector2, flashing: bool) -> void:
	var ch := e.chain
	var meta: Dictionary = sh.get("meta", {})
	var manh: Dictionary = sh.get("manh", {})
	var k := float(sh.get("k", 0.25))
	var gia := is_decoy(e)
	var pose := fox_pose(e)
	var tt: Dictionary = meta.get("tu_the", {}) if meta.get("tu_the") is Dictionary else {}
	if absf(e.facing.x) > 0.05:
		_fox_left[e.uid] = e.facing.x < 0.0
	var left := bool(_fox_left.get(e.uid, false))
	var main := ch.main_index
	var body_at := ch.pos[main] + shift
	var human := pose == "nguoi" and tt.has("nguoi")
	if not human:
		var seg_n := int(meta.get("so_dot_duoi", 3))
		var dm: Dictionary = meta.get("duoi_manh", {}) if meta.get("duoi_manh") is Dictionary else {}
		var lua_fps := float(meta.get("fps_lua", 6))
		for i in range(ch.size() - 1, -1, -1):
			if i == main or ch.enabled[i] == 0:
				continue
			var link := fox_tail_link(ch, i, seg_n)
			var at := ch.pos[i] + shift
			var par := clampi(link.y, 0, ch.size() - 1)
			var d := ch.pos[par] - ch.pos[i]
			var piece := str(dm.get(str(link.x), "duoi_giua"))
			if link.x >= seg_n:
				if pose == "tu_lua" and dm.has("3_tu"):
					piece = str(dm["3_tu"])
				elif not gia and dm.get("3_that") is Array and not (dm["3_that"] as Array).is_empty():
					var arr: Array = dm["3_that"]
					piece = str(arr[(int(_t * lua_fps) + i) % arr.size()])
				else:
					piece = str(dm.get("3", piece))
			_add_piece(sh, piece, at, d, flashing, ch.radius[i], UiKit.SON)
			_items[_items.size() - 1]["boss"] = true
	if human and not gia and meta.get("nguoi") is Dictionary:
		var ng: Dictionary = meta["nguoi"]
		var fl: Array = ng.get("lua_lung", [])
		if not fl.is_empty():
			var fi := int(_t * float(ng.get("lua_hz", 3)) * float(fl.size())) % fl.size()
			var neo: Array = ng.get("neo_lua_lung", [0, 0])
			var off := Vector2(float(neo[0]) * (-1.0 if left else 1.0), float(neo[1]))
			_add_flat(sh, manh.get(str(fl[fi]), {}), body_at + off, left, k, flashing)
			if not flashing:
				_items[_items.size() - 1]["lua_that"] = true
	var bp := _fox_body_piece(tt, pose, e)
	if not manh.has(bp):
		_items.append({"circle": true, "center": body_at, "r": ch.radius[main], "col": UiKit.SON, "flash": flashing, "boss": true})
		return
	_add_flat(sh, manh[bp], body_at, left, k, flashing)


## Mảnh thân theo tư thế: `tu_the[pose]` là chuỗi (một khung) hoặc mảng (chạy theo `fps_than`, nhóm `nguoi` theo `nguoi.fps`; đứng yên thì khung 0).
func _fox_body_piece(tt: Dictionary, pose: String, e: Enemy) -> String:
	var v: Variant = tt.get(pose, tt.get("di", ""))
	if v is Array and not (v as Array).is_empty():
		var arr: Array = v
		var fps := 6.0
		var meta_fps: Variant = (_sheets.get("trum/%s.png" % e.kind.trim_suffix("_gia"), {}) as Dictionary).get("meta", {})
		if meta_fps is Dictionary:
			fps = float((meta_fps as Dictionary).get("fps_than", 6))
			if pose == "nguoi" and (meta_fps as Dictionary).get("nguoi") is Dictionary:
				fps = float(((meta_fps as Dictionary)["nguoi"] as Dictionary).get("fps", 2))
		if pose != "nguoi" and e.vel.length_squared() < 1.0:
			return str(arr[0])
		return str(arr[int(_t * fps + float(e.uid) * 0.37) % arr.size()])
	return str(v)


## Mảnh không xoay (thân cáo, bóng người, đuôi lửa): lật ngang khi nhìn trái (scale x âm), gốc = `tam` của mảnh.
func _add_flat(sh: Dictionary, m: Dictionary, at: Vector2, left: bool, k: float, flashing: bool) -> void:
	if m.is_empty():
		return
	var kk: Array = m.get("khung", [16, 16])
	var sz := Vector2(float(kk[0]), float(kk[1]))
	var tam: Array = m.get("tam", [sz.x / 2.0, sz.y / 2.0])
	_items.append({"tex": sh["tex"], "src": Rect2(float(m.get("x", 0)), float(m.get("y", 0)), sz.x, sz.y), "center": at, "size": sz,
		"k": -k if left else k, "ky": k, "off": Vector2(float(tam[0]), float(tam[1])), "rot": 0.0, "flash": flashing, "boss": true})


## Mảnh đầu theo miệng của AI trùm (tờ có `mieng_khung` — Ngư Tinh, 03 §3.3): choáng (sắt nung) → `choang`; há (`mouth` 2) → `ha`
## (điểm yếu mở) hoặc `bao_c` (há gầm mở đầu, điểm yếu đóng); hé (`mouth` 1) → `bao_c` lúc báo trước C (stage GAM) / `he` (báo trước A);
## khép → `khep`. Tờ / AI không có thông tin miệng → "" (giữ luật cũ theo `anim`).
static func _mouth_piece(e: Enemy, meta: Dictionary) -> String:
	if not (meta.get("mieng_khung") is Dictionary):
		return ""
	var mk: Dictionary = meta["mieng_khung"]
	for a in e.ai:
		if a == null or a.get("mouth") == null:
			continue
		var m := int(a.get("mouth"))
		var key := "khep"
		if e.is_stunned() or a.get("iron_stunned") == true:
			key = "choang"
		elif m >= 2:
			key = "ha" if e.weak_open else "bao_c"
		elif m == 1:
			key = "bao_c" if a.get("stage") == CaoChungAI.Stage.VACH else "he"
		return str(mk.get(key, ""))
	return ""


## Tên mảnh theo pha (`hau_to_pha`: pha 2 `_p2`, pha 3 `_p3`); tờ thiếu bản pha thì về bản pha 1.
static func _phase_piece(sh: Dictionary, piece: String, sfx: String) -> String:
	if sfx == "":
		return piece
	var manh: Dictionary = sh.get("manh", {})
	return piece + sfx if manh.has(piece + sfx) else piece


## Trùm `uid` vừa gục: chép các mảnh khung cuối thành mảnh vỡ (văng ra khỏi tâm thân rồi chìm). Không có khung nào (đang lặn) → bỏ.
func shatter(uid: int) -> int:
	var parts: Array = _last_boss.get(uid, [])
	_last_boss.erase(uid)
	var dat := bool(_land_boss.get(uid, false))   # trùm cạn (Rết Tinh, Mộc Tinh): mảnh vỡ rơi xuống đất, không vòng sóng nước
	if parts.is_empty():
		return 0
	var mid := Vector2.ZERO
	for it: Dictionary in parts:
		mid += it["center"] as Vector2
	mid /= float(parts.size())
	var n := 0
	for it: Dictionary in parts:
		var c: Vector2 = it["center"]
		var away := c - mid
		if away.length_squared() < 1.0:
			away = Vector2.RIGHT.rotated(float(n) * 2.4)
		var sp := 40.0 + 30.0 * absf(sin(float(n) * 1.9))
		var piece := it.duplicate()
		piece["flash"] = false
		piece.erase("boss")
		_wreck.append({"it": piece, "vel": away.normalized() * sp + Vector2(0, -24.0), "spin": 3.0 * sin(float(n) * 2.7), "t": 0.0,
			"sunk": false, "dat": dat, "k0": float(piece.get("k", 1.0)), "ky0": float(piece.get("ky", piece.get("k", 1.0))),
			"r0": float(piece.get("r", 0.0))})
		n += 1
	return n


## Số mảnh vỡ trùm còn đang văng / chìm (test).
func wreck_count() -> int:
	return _wreck.size()


func _update_wreck(delta: float) -> void:
	var i := 0
	while i < _wreck.size():
		var wr: Dictionary = _wreck[i]
		var t := float(wr["t"]) + delta
		wr["t"] = t
		if t >= SHATTER_S:
			_wreck.remove_at(i)
			continue
		var it: Dictionary = wr["it"]
		var v: Vector2 = wr["vel"]
		if t < SHATTER_FLY_S:
			it["center"] = (it["center"] as Vector2) + v * delta
			wr["vel"] = v * pow(0.04, delta) + Vector2(0, 90.0 * delta)
			it["rot"] = float(it.get("rot", 0.0)) + float(wr["spin"]) * delta
		elif not bool(wr["sunk"]):
			wr["sunk"] = true
			if fx_under != null and not bool(wr.get("dat", false)):
				fx_under.play("song", it["center"], "", 0.0, 0.7, 0.85)
		# chìm: thu về 55%, sẫm về mực, mờ hết ở SHATTER_S
		var sink := clampf((t - SHATTER_FLY_S) / (SHATTER_S - SHATTER_FLY_S), 0.0, 1.0)
		var sc := lerpf(1.0, 0.55, sink)
		if it.has("k"):
			it["k"] = float(wr["k0"]) * sc
			it["ky"] = float(wr["ky0"]) * sc
		if it.has("r"):
			it["r"] = float(wr["r0"]) * sc
		var ink := lerpf(1.0, 0.25, sink)
		it["mod"] = Color(ink, ink, ink, 1.0 - sink * sink)
		_items.append(it)
		i += 1


## Hướng của mảnh i: tới mảnh phía trước (i − 1); đầu: hướng bơi (vector `head_dir`), không có thì theo đốt sau.
static func _part_dir(ch: Chain, i: int, head_dir: Vector2) -> Vector2:
	if i > 0:
		return ch.pos[i - 1] - ch.pos[i]
	if head_dir.length_squared() > 0.0001:
		return head_dir
	return ch.pos[0] - ch.pos[1] if ch.size() > 1 else Vector2.RIGHT


func _add_piece(sh: Dictionary, piece: String, at: Vector2, d: Vector2, flashing: bool, r: float, fallback: Color) -> void:
	var manh: Dictionary = sh.get("manh", {})
	var nm := piece
	if not manh.has(nm) and nm == "than_sau":
		nm = "than"
	if sh.is_empty() or not manh.has(nm):
		_items.append({"circle": true, "center": at, "r": r, "col": fallback, "flash": flashing})
		return
	var m: Dictionary = manh[nm]
	if bool(sh.get("xoay", false)):
		# tờ một hướng (D lượt 2): xoay theo hướng mảnh, lật dọc khi sang trái
		_add_rot_piece(sh, m, at, d if d.length_squared() > 0.0001 else Vector2.RIGHT, float(sh.get("k", 0.25)), flashing)
		return
	var k: Array = m.get("khung", [16, 16])
	var w := float(k[0])
	var h := float(k[1])
	var col := dir_column(d) % maxi(1, int(m.get("so_khung", DIRS)))
	# Ô (x + (i % cot) × w, y + (i / cot) × h): D xếp 16 × 1 hay 8 × 2 (tờ ≤ 2048) đều đúng; thiếu `cot` = 16 × 1.
	var cot := maxi(1, int(m.get("cot", m.get("so_khung", DIRS))))
	var src := Rect2(float(m.get("x", 0)) + (col % cot) * w, float(m.get("y", 0)) + (col / cot) * h, w, h)
	_items.append({"tex": sh["tex"], "src": src, "center": at, "size": Vector2(w, h), "k": float(sh.get("k", 1.0)), "rot": 0.0,
		"flash": flashing})


func _trail(uid: int, tail: Vector2, delta: float, every: float = TRAIL_EVERY) -> void:
	if fx_under == null:
		return
	var left := float(_trail_t.get(uid, 0.0)) - delta
	var last: Vector2 = _last_tail.get(uid, tail)
	if left <= 0.0:
		left = every
		if last.distance_to(tail) > 0.3:
			fx_under.play("vet", tail, "", 0.0, 1.0, 0.85)
		_last_tail[uid] = tail
	_trail_t[uid] = left


## Texture chấm vòng chạm (16 × 16, sinh một lần): đĩa điệp alpha 0,75 bán kính 8 texel (= HALO_DOT_R) + lõi chàm alpha 0,9 bán kính
## 8 × 0,8 / 1,3 texel, mép khử răng cưa 1 texel — giống hệt hai draw_circle cũ, nhưng là một texture nên gom lô được.
func halo_dot_texture() -> Texture2D:
	if _dot_tex != null:
		return _dot_tex
	var n := 16
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var r_out := float(n) / 2.0
	var r_in := r_out * 0.8 / HALO_DOT_R
	var outer := Color(UiKit.TRANG, 0.75)
	var inner := Color(UiKit.CHAM, 0.9)
	for y in n:
		for x in n:
			var d := Vector2(float(x) + 0.5 - r_out, float(y) + 0.5 - r_out).length()
			var a_out := clampf(r_out - d + 0.5, 0.0, 1.0)
			var a_in := clampf(r_in - d + 0.5, 0.0, 1.0)
			# lõi chàm phủ lên vành điệp (như vẽ draw_circle điệp rồi draw_circle chàm)
			var base := Color(outer, outer.a * a_out)
			var top := Color(inner, inner.a * a_in)
			var a := top.a + base.a * (1.0 - top.a)
			var col := Color(0, 0, 0, 0)
			if a > 0.0:
				col = Color((Color(top.r, top.g, top.b) * top.a + Color(base.r, base.g, base.b) * base.a * (1.0 - top.a)) / a, a)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex


## Ô (px phòng) phần đặc của từng mảnh trùm vừa gom — WorldView đo độ che Long Quân (lớp Chains vẽ trên người chơi). Ô hình có lề
## trong suốt: lấy 70% giữa ô; mảnh dự phòng (vòng tròn) lấy ô vuông nội tiếp.
func boss_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for it in _items:
		if not bool(it.get("boss", false)):
			continue
		var c: Vector2 = it["center"]
		if it.has("circle"):
			var r := float(it["r"]) * 0.75
			out.append(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0))
			continue
		# k âm = thân cáo lật trái (dòng `"k": -k if left`): khung va chạm vẫn dương.
		var sz: Vector2 = ((it["size"] as Vector2) * float(it.get("k", 1.0)) * 0.7).abs()
		out.append(Rect2(c - sz / 2.0, sz))
	return out


## Số mảnh khung vừa gom (test).
func drawn_count() -> int:
	return _items.size()


## Lớp LuaThat: chỉ mảnh lửa cáo sau lưng bản thật (không chớp).
func _draw_fire() -> void:
	for it in _items:
		if not it.has("lua_that"):
			continue
		var sz: Vector2 = it["size"]
		var k := float(it.get("k", 1.0))
		_fire.draw_set_transform(it["center"], float(it["rot"]), Vector2(k, float(it.get("ky", k))))
		_fire.draw_texture_rect_region(it["tex"], Rect2(-(it.get("off", sz / 2.0) as Vector2), sz), it["src"], it.get("mod", Color.WHITE))
	_fire.draw_set_transform(Vector2.ZERO)


func _draw_items(flash_layer: bool, dragon_layer: bool = false) -> void:
	var layer := _dragon_node if dragon_layer else (_flash if flash_layer else _normal)
	for it in _items:
		if bool(it["flash"]) != flash_layer or it.has("lua_that") or it.has("rong") != dragon_layer:
			continue
		if it.has("halo"):
			# vòng chấm in: 14 chấm chàm có vành điệp, xoay chậm
			var c: Vector2 = it["center"]
			var r := float(it["r"])
			var dot := halo_dot_texture()
			var ds := Vector2(HALO_DOT_R, HALO_DOT_R) * 2.0
			for j in HALO_DOTS:
				var a := float(it["spin"]) + TAU * float(j) / float(HALO_DOTS)
				var q := c + Vector2.RIGHT.rotated(a) * r
				layer.draw_texture_rect(dot, Rect2(q - ds / 2.0, ds), false)
			continue
		if it.has("strip"):
			layer.draw_set_transform(Vector2.ZERO)
			RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(), it["idx"], it["pts"], PackedColorArray([it.get("mod", Color.WHITE)]),
				it["uvs"], PackedInt32Array(), PackedFloat32Array(), (it["tex"] as Texture2D).get_rid())
			continue
		if it.has("circle"):
			var cm: Color = it.get("mod", Color.WHITE)
			layer.draw_circle(it["center"], float(it["r"]), (it["col"] as Color) * cm)
			layer.draw_arc(it["center"], float(it["r"]), 0.0, TAU, 20, Color(UiKit.MUC, cm.a), 1.0)
			continue
		var sz: Vector2 = it["size"]
		var k := float(it.get("k", 1.0))
		layer.draw_set_transform(it["center"], float(it["rot"]), Vector2(k, float(it.get("ky", k))))
		layer.draw_texture_rect_region(it["tex"], Rect2(-(it.get("off", sz / 2.0) as Vector2), sz), it["src"], it.get("mod", Color.WHITE))
	layer.draw_set_transform(Vector2.ZERO)


# -----------------------------------------------------------------------------------------------------------------------------
# Trùm chương 3 (luồng D, story 006) — tờ `kieu_than` của trum/<kind>.png (khung_hinh.json):
#   "ret" Rết Tinh: chuỗi đầu + đốt như Thuồng Luồng (mảnh xoay theo vector tới mảnh trước) nhưng CHÂN BƯỚC theo quãng bò (`chan.manh`
#         đổi mỗi `chan.buoc_px`), 3 đốt cuối NHÁY (`nhay.manh` xen thường ở `nhay.hz`) khi AI có chỉ số trong `flash_parts`, đầu ngẩng
#         (`tu_the.ngang`) khi AI `head_up` / anim windup. Chui (`submerged` hoặc mọi đốt tắt): KHÔNG bóng nước / sóng (`lan` = "dat") —
#         WorldView vẽ ụ đất + vết nứt ở lớp Shadows (dưới Long Quân); trồi / chui: bụi đất.
#   "cay" Mộc Tinh: THÂN phẳng (không xoay, không lật) theo AI `hinh` → `tu_the`; Choáng → choang; `armour_broken(world)` → chồng
#         `giap_vo`, lúc vừa vỡ văng `manh_vo`; cành `canh_<bên>_<j>` xoay theo vector tới cha (j = 1 → thân).
# Chỉ là hình — hitbox / AI của luồng B (src/core/boss/ret_tinh.gd, moc_tinh.gd).

var _land_boss: Dictionary = {}        # uid → true: trùm cạn (mảnh vỡ không gợn sóng)
var _walk_px: Dictionary = {}          # uid → quãng bò tích luỹ (px logic) — nhịp chân Rết Tinh
var _was_broken: Dictionary = {}       # uid → bool (giáp Mộc Tinh vỡ ở khung trước)


## AI trùm có thuộc tính `name` (khác null) đầu tiên của e; null nếu không có.
static func boss_ai_with(e: Enemy, name: String) -> Object:
	for a in e.ai:
		if a != null and a.get(name) != null:
			return a
	return null


## Mảnh đầu Rết Tinh: ngẩng (`tu_the.ngang`) khi AI `head_up`, hình "ngang" hoặc anim windup/attack; còn lại `tu_the.bo`.
static func centipede_head(e: Enemy, tt: Dictionary) -> String:
	var up := e.anim == "windup" or e.anim == "attack"
	var a := boss_ai_with(e, "head_up")
	if a != null and bool(a.get("head_up")):
		up = true
	var h := boss_ai_with(e, "hinh")
	if h != null and str(h.get("hinh")) == "ngang":
		up = true
	return str(tt.get("ngang", "dau_ha")) if up else str(tt.get("bo", "dau_ngam"))


## Mảnh đốt i (không phải đầu / đuôi): nháy (`flash_parts` có i, nửa chu kỳ `hz`) → nhay.manh; còn lại chân theo quãng bò.
static func centipede_segment(meta: Dictionary, i: int, walk: float, t: float, flashing_parts: PackedInt32Array) -> String:
	var nh: Dictionary = meta.get("nhay", {}) if meta.get("nhay") is Dictionary else {}
	if flashing_parts.has(i) and not nh.is_empty() and int(t * float(nh.get("hz", 8)) * 2.0) % 2 == 0:
		return str(nh.get("manh", "dot_bao"))
	var cm: Dictionary = meta.get("chan", {}) if meta.get("chan") is Dictionary else {}
	var arr: Array = cm.get("manh", ["dot"])
	if arr.is_empty():
		return "dot"
	var buoc := maxf(0.5, float(cm.get("buoc_px", 6.0)))
	return str(arr[(int(walk / buoc) + i) % arr.size()])


func _add_centipede(e: Enemy, sh: Dictionary, shift: Vector2, delta: float, flashing: bool) -> void:
	var ch := e.chain
	var meta: Dictionary = sh.get("meta", {})
	_land_boss[e.uid] = true
	var sub := boss_ai_with(e, "submerged")
	var hidden := not ch.any_enabled() or (sub != null and bool(sub.get("submerged")))
	if bool(_was_hidden.get(e.uid, false)) != hidden:
		_was_hidden[e.uid] = hidden
		if fx_under != null:   # chui / trồi: bụi đất (gỗ + mực), không sóng nước
			fx_under.burst(e.pos, [UiKit.MUC, Color("#6B4A2E")], 12, 1.2, 0.5)
	if hidden:
		return   # ụ đất + vết nứt: WorldView._draw_burrow (lớp Shadows, dưới Long Quân)
	_walk_px[e.uid] = float(_walk_px.get(e.uid, 0.0)) + e.vel.length() * delta
	var walk := float(_walk_px[e.uid])
	var tt: Dictionary = meta.get("tu_the", {}) if meta.get("tu_the") is Dictionary else {}
	var fl := PackedInt32Array()
	var fa := boss_ai_with(e, "flash_parts")
	if fa != null and fa.get("flash_parts") is PackedInt32Array:
		fl = fa.get("flash_parts")
	var n := ch.size()
	var head_dir := e.facing if e.vel.length_squared() < 1.0 else e.vel
	for i in range(n - 1, -1, -1):
		if ch.enabled[i] == 0:
			continue
		var at := ch.pos[i] + shift
		var d := _part_dir(ch, i, head_dir)
		var piece := ""
		if i == ch.main_index:
			piece = centipede_head(e, tt)
		elif i == n - 1:
			piece = "duoi"
		else:
			piece = centipede_segment(meta, i, walk, _t, fl)
		_add_piece(sh, piece, at, d, flashing, ch.radius[i], UiKit.SON if i == ch.main_index else UiKit.MUC)
		_items[_items.size() - 1]["boss"] = true


## Tư thế thân Mộc Tinh: Choáng → choang; AI `hinh` (dung | rung_tan | quet | nho_goc | chay | choang | bo_chay); không có → dung.
static func tree_pose(e: Enemy) -> String:
	if e.is_stunned() or e.anim == "stun":
		return "choang"
	var h := boss_ai_with(e, "hinh")
	if h != null and str(h.get("hinh")) != "":
		return str(h.get("hinh"))
	return "dung"


## Mảnh thân Mộc Tinh theo tư thế: chuỗi = một khung; mảng = chạy ở `fps` kể cả khi đứng yên (mắt chớp, nhổ gốc). Thiếu tư thế → dung.
static func tree_body_piece(tt: Dictionary, pose: String, t: float, fps: float) -> String:
	var v: Variant = tt.get(pose, tt.get("dung", ""))
	if v is Array and not (v as Array).is_empty():
		var arr: Array = v
		return str(arr[int(t * fps) % arr.size()])
	return str(v)


## Đốt cành i: (j, chỉ số cha) theo id `canh_<bên>_<j>` (j = 1 → cha là thân); id lạ → (1, thân).
static func tree_branch_link(ch: Chain, i: int) -> Vector2i:
	var id := ch.part_id[i] if i < ch.part_id.size() else ""
	var parts := id.split("_")
	if parts.size() >= 3 and parts[0] == "canh" and parts[parts.size() - 1].is_valid_int():
		var j := int(parts[parts.size() - 1])
		if j <= 1:
			return Vector2i(1, ch.main_index)
		var want := "_".join(parts.slice(0, parts.size() - 1)) + "_%d" % (j - 1)
		var at := ch.part_id.find(want)
		return Vector2i(j, at if at >= 0 else ch.main_index)
	return Vector2i(1, ch.main_index)


func _add_tree(e: Enemy, sh: Dictionary, shift: Vector2, flashing: bool) -> void:
	var ch := e.chain
	var meta: Dictionary = sh.get("meta", {})
	var manh: Dictionary = sh.get("manh", {})
	var k := float(sh.get("k", 0.25))
	_land_boss[e.uid] = true
	var main := ch.main_index
	var body_at := ch.pos[main] + shift
	var cm: Dictionary = meta.get("canh_manh", {}) if meta.get("canh_manh") is Dictionary else {}
	for i in range(ch.size() - 1, -1, -1):
		if i == main or ch.enabled[i] == 0:
			continue
		var link := tree_branch_link(ch, i)
		var par := clampi(link.y, 0, ch.size() - 1)
		_add_piece(sh, str(cm.get(str(link.x), "canh_%d" % link.x)), ch.pos[i] + shift, ch.pos[par] - ch.pos[i], flashing, ch.radius[i],
			Color("#6B4A2E"))
		_items[_items.size() - 1]["boss"] = true
	var tt: Dictionary = meta.get("tu_the", {}) if meta.get("tu_the") is Dictionary else {}
	var bp := tree_body_piece(tt, tree_pose(e), _t + float(e.uid) * 0.37, float(meta.get("fps_than", 4)))
	if not manh.has(bp):
		_items.append({"circle": true, "center": body_at, "r": ch.radius[main], "col": Color("#6B4A2E"), "flash": flashing, "boss": true})
		return
	_add_flat(sh, manh[bp], body_at, false, k, flashing)
	var ga := boss_ai_with(e, "drum_until")
	var broken := ga != null and _world != null and ga.has_method("armour_broken") and bool(ga.call("armour_broken", _world))
	if broken and manh.has(str(meta.get("giap_vo", "giap_vo"))):
		_add_flat(sh, manh[str(meta.get("giap_vo", "giap_vo"))], body_at, false, k, flashing)
	if broken and not bool(_was_broken.get(e.uid, false)):
		_bark_burst(sh, meta, body_at, k)
	_was_broken[e.uid] = broken


## Giáp vừa vỡ: 6 mảnh vỏ (`manh_vo`) văng khỏi thân rồi rơi mờ (dùng chung đường mảnh vỡ của trùm gục, không gợn sóng).
func _bark_burst(sh: Dictionary, meta: Dictionary, at: Vector2, k: float) -> void:
	var names: Array = meta.get("manh_vo", [])
	var manh: Dictionary = sh.get("manh", {})
	for j in 6:
		if names.is_empty():
			return
		var m: Dictionary = manh.get(str(names[j % names.size()]), {})
		if m.is_empty():
			continue
		var kk: Array = m.get("khung", [16, 16])
		var sz := Vector2(float(kk[0]), float(kk[1]))
		var dir := Vector2.RIGHT.rotated(float(j) * TAU / 6.0 + 0.4)
		var it := {"tex": sh["tex"], "src": Rect2(float(m.get("x", 0)), float(m.get("y", 0)), sz.x, sz.y), "center": at + dir * 16.0,
			"size": sz, "k": k, "ky": k, "rot": float(j), "flash": false}
		_wreck.append({"it": it, "vel": dir * 70.0 + Vector2(0, -40.0), "spin": 4.0 * sin(float(j) * 2.1), "t": 0.0, "sunk": false,
			"dat": true, "k0": k, "ky0": k, "r0": 0.0})
