class_name Chain
extends RefCounted
## Chuỗi đốt (docs/07 §8): N đốt bám theo đầu với khoảng cách cố định **theo vết đường đi** của đầu.
## Dùng cho rồng Hóa Rồng (02 §3) và trùm ghép mảnh (Thuồng Luồng, Ngư Tinh, Rết Tinh, đuôi Cáo/Hồ Tinh, cành Mộc Tinh — luồng B).
## Mỗi đốt có hitbox (`radius`), hệ số nhận sát thương V (`factor`, mảnh chính 1, đốt/đuôi 0,5), sát thương chạm (`contact`, đã nhân độ khó)
## và cờ `enabled` (0 = tạm không có hitbox: đang lặn, chưa trồi...). Đốt 0 là đầu; `main_index` là **mảnh chính** (điểm ngắm 02 §2.2).
##
## Dùng (luồng B, trong `setup` của AI trùm):
##   enemy.chain = Chain.from_parts(row["manh"], enemy.pos, Vector2.DOWN, Spawner.boss_damage_scale(world))
## World tự kéo đầu chuỗi theo `enemy.pos` sau mỗi lần AI chạy (`auto_follow = true`); muốn tự xếp từng đốt (cành Mộc Tinh) thì đặt
## `auto_follow = false` rồi ghi thẳng `pos[i]`. Mọi trường là giá trị thuần → có trong băm trạng thái (`hash_parts`).

const TRAIL_MIN_STEP: float = 0.5   # đầu cách điểm vết đã chốt ít hơn thế thì sửa điểm cuối (điểm "sống") thay vì thêm điểm

var pos: PackedVector2Array = PackedVector2Array()
var radius: PackedFloat32Array = PackedFloat32Array()
var factor: PackedFloat32Array = PackedFloat32Array()     # V của mảnh (02 §11)
var contact: PackedFloat32Array = PackedFloat32Array()    # sát thương chạm thân của mảnh (0 = không gây chạm)
var gap: PackedFloat32Array = PackedFloat32Array()        # gap[i] = khoảng cách đốt i-1 → i theo vết (gap[0] = 0)
var role: PackedStringArray = PackedStringArray()         # "chinh" | "dot" | "duoi" | "canh" | "rong" ...
var part_id: PackedStringArray = PackedStringArray()      # id mảnh trong assets/data/trum/<id>.json (`manh[].id`)
var enabled: PackedByteArray = PackedByteArray()
var main_index: int = 0
var auto_follow: bool = true
## Vết đầu: điểm cũ trước, `trail[size-1]` = vị trí đầu hiện tại (điểm "sống"), `trail[size-2]` = điểm đã chốt gần nhất.
var trail: PackedVector2Array = PackedVector2Array()


func size() -> int:
	return pos.size()


## Thêm một đốt vào cuối chuỗi.
func add_part(id: String, p_role: String, r: float, f: float, c: float, g: float) -> void:
	part_id.append(id)
	role.append(p_role)
	radius.append(r)
	factor.append(f)
	contact.append(c)
	gap.append(0.0 if pos.is_empty() else g)
	enabled.append(1)
	pos.append(pos[pos.size() - 1] if not pos.is_empty() else Vector2.ZERO)


## Chuỗi đều: `n` đốt cùng bán kính, cách nhau `p_gap`, đốt 0 là mảnh chính. Xếp thẳng từ `head` theo `back_dir`.
static func make(n: int, head: Vector2, back_dir: Vector2, p_gap: float, p_radius: float, p_factor: float = 1.0, p_contact: float = 0.0) -> Chain:
	var c := new()
	for i in n:
		c.add_part("dot_%d" % i, "chinh" if i == 0 else "dot", p_radius, p_factor, p_contact, p_gap)
	c.lay_straight(head, back_dir)
	return c


## Chuỗi từ danh sách mảnh của trùm (`manh[]`, docs/07 §5): `{id, loai, hb, he_so_nhan, cham, khoang?}`.
## `khoang` (tùy chọn) = khoảng cách tới mảnh trước; không có thì = hb mảnh trước + hb mảnh này (hai vòng vừa chạm).
## `cham` nhân `dmg_scale` (độ khó, lượt đầu — `Spawner.boss_damage_scale`). Mảnh chính = mảnh `loai = "chinh"` đầu tiên (mặc định 0).
static func from_parts(parts: Array, head: Vector2, back_dir: Vector2, dmg_scale: float = 1.0) -> Chain:
	var c := new()
	var prev_r := 0.0
	var main := -1
	for i in parts.size():
		var m: Dictionary = parts[i] if parts[i] is Dictionary else {}
		var r := float(m.get("hb", 8))
		var g := float(m.get("khoang", prev_r + r))
		var loai := str(m.get("loai", "dot"))
		c.add_part(str(m.get("id", "manh_%d" % i)), loai, r, float(m.get("he_so_nhan", 1.0 if loai == "chinh" else 0.5)),
			float(m.get("cham", 0)) * dmg_scale, g)
		if loai == "chinh" and main < 0:
			main = i
		prev_r = r
	c.main_index = maxi(0, main)
	c.lay_straight(head, back_dir)
	return c


## Tổng chiều dài từ đầu tới đốt cuối.
func total_length() -> float:
	var s := 0.0
	for g in gap:
		s += g
	return s


## Xếp thẳng: đầu ở `head`, các đốt lùi theo `back_dir`. Đặt lại vết.
func lay_straight(head: Vector2, back_dir: Vector2) -> void:
	var d := back_dir.normalized() if back_dir.length_squared() > 0.0001 else Vector2.DOWN
	trail = PackedVector2Array([head + d * (total_length() + 1.0), head])
	_relayout()


## Đầu đi tới `p` (một bước): ghi vết rồi xếp lại các đốt theo vết.
## Điểm sống `trail[size-1]` đã cách điểm **đã chốt** `trail[size-2]` ≥ TRAIL_MIN_STEP thì chốt nó lại và thêm `p`; chưa đủ thì chỉ
## dời điểm sống tới `p`. (Không so `p` với điểm cuối: điểm cuối bị ghi đè mỗi bước nên đầu đi chậm < 0,5 px/bước — Chậm, rồng hãm
## tới đích, trùm trườn/nhích — sẽ không bao giờ thêm điểm và các đốt cắt chéo góc.) Điểm vết cách nhau 0,5 … 0,5 + bước một.
func move_head(p: Vector2) -> void:
	var n := trail.size()
	if n >= 2 and trail[n - 2].distance_to(trail[n - 1]) < TRAIL_MIN_STEP:
		trail[n - 1] = p
	else:
		trail.append(p)
	_relayout()


## Xếp đốt theo vết (đi lùi từ đầu, mỗi đốt cách đốt trước `gap[i]` theo chiều dài vết) rồi cắt phần vết thừa.
func _relayout() -> void:
	var n := pos.size()
	if n == 0 or trail.is_empty():
		return
	var last := trail.size() - 1
	pos[0] = trail[last]
	var seg := last              # đoạn đang xét: trail[seg] → trail[seg - 1]
	var walked := 0.0            # chiều dài vết đã đi tới trail[seg]
	var need := 0.0
	var used_to := last
	for i in range(1, n):
		need += gap[i]
		var placed := false
		while seg > 0:
			var a := trail[seg]
			var b := trail[seg - 1]
			var l := a.distance_to(b)
			if walked + l >= need:
				var k := (need - walked) / l if l > 0.0 else 0.0
				pos[i] = a.lerp(b, k)
				placed = true
				used_to = seg - 1
				break
			walked += l
			seg -= 1
		if not placed:
			# Vết ngắn hơn chuỗi: các đốt còn lại nối dài theo hướng đoạn cuối của vết.
			var tail := trail[0]
			var dirv := Vector2.DOWN
			if trail.size() >= 2 and trail[0].distance_squared_to(trail[1]) > 0.0001:
				dirv = (trail[0] - trail[1]).normalized()
			pos[i] = tail + dirv * (need - walked)
			used_to = 0
	# Giữ đúng một điểm vết sau đốt cuối.
	if used_to > 0:
		trail = trail.slice(used_to)


## Đốt đang bật hitbox chạm vòng tròn (p, r) — gần p nhất; -1 nếu không đốt nào chạm.
func overlap(p: Vector2, r: float) -> int:
	var best := -1
	var best_d := INF
	for i in pos.size():
		if enabled[i] == 0:
			continue
		var rr := r + radius[i]
		var d2 := p.distance_squared_to(pos[i])
		if d2 <= rr * rr and d2 < best_d:
			best_d = d2
			best = i
	return best


## Đốt (đang bật) gần p nhất; -1 nếu chuỗi tắt hết.
func nearest(p: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in pos.size():
		if enabled[i] == 0:
			continue
		var d2 := p.distance_squared_to(pos[i])
		if d2 < best_d:
			best_d = d2
			best = i
	return best


func any_enabled() -> bool:
	for v in enabled:
		if v != 0:
			return true
	return false


func set_all_enabled(on: bool) -> void:
	for i in enabled.size():
		enabled[i] = 1 if on else 0


func hash_parts() -> Array:
	return [pos, radius, factor, contact, gap, role, part_id, enabled, main_index, auto_follow, trail]
