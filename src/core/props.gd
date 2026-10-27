class_name Props
extends RefCounted
## Vật tương tác của phòng (THIET_KE_MAN §3.3–§3.4, §6; docs/06 §0.3) — trạng thái động, thuần, tất định, có trong băm.
## Lưới (`Grid`) giữ loại ô; lớp này giữ máu vò, ngòi vò dầu, nhịp triều, nhịp sò, nhịp gai với quái. Dựng lại mỗi đầu phòng
## (`RoomRunner._setup_grid` → `setup`), nên lưu đầu phòng không cần chép gì thêm. Số liệu: `assets/data/vat_the.json` (mặc định = tài liệu).
##
## - `o` **vò sành**: chặn đi + đạn; mỗi viên đạn **bất kỳ phe nào** chạm là 1 đòn (đạn xuyên cũng 1 — đạn dừng ở vò); 3 đòn thì vỡ → sàn,
##   50% rơi 1 vỏ sò, 50% +3 Long Khí (luồng RNG `combat`).
## - `x` **vò dầu rái**: như vò nhưng 2 đòn; vỡ → sàn + cháy âm ỉ 0,6 s (vòng đỏ r 28 hiện ngay — Telegraph `vong`, không soft) rồi nổ:
##   người chơi trong vòng mất 14, quái thường (không trùm) mất 60 (`source "vo_dau"`); vò dầu còn nguyên trong 28 px bắt lửa theo (cháy 0,6 s).
## - `|` **cọc đáy**: chặn đi bộ (người, quái đi bộ), không chặn đạn, quái bay qua; Cá Kiếm húc vào thì choáng như tường (AI dùng circle_blocked).
## - `n` **lưới chài**: đi được, người và quái đi bộ chậm 40%; Hóa Rồng lướt qua thì xé (→ sàn).
## - `,` **nước nông** (và `t` khi dâng): người chơi chậm 25% nhưng +20% tốc đánh; chương 1 quái biển không chậm (`nuoc_nong.quai_cham` = 0).
## - `t` **bãi triều**: chu kỳ 14 s — khô 8 s → báo trước (bọt) 1,0 s → dâng (nước nông) 5 s → rút. Lệch pha theo luồng `map` (chỉ khi
##   phòng có ô `t`; phòng luôn bắt đầu ở pha khô). Sạch phòng thì rút hẳn. Không bao giờ thành nước sâu.
## - `z` **sò tai tượng**: chặn đi + đạn; khép 5 s → hé 0,3 s → mở 2 s (lặp, chung một nhịp cho cả phòng); đạn **người chơi** trúng lúc mở
##   thì nhả ngọc +8 Long Khí, mỗi sò một lần mỗi phòng.
## - `^` gai: ngoài người chơi (World._spikes), **quái đi bộ** (không bay, không trùm) đứng trên gai cũng mất `gai.st_quai` (8) mỗi
##   `chuong.gai_chu_ky` (0,5 s) — dụ quái vào gai. Bật mặc định (`gai.bat_quai` = 1, 19/10): AI quái đi bộ đi theo `world.nav`
##   (chi phí gai 6) nên tự tránh gai; quái lao/húc (Ốc Con, Cá Kiếm) đi thẳng qua thì dính (THIET_KE_MAN §3.4). `bat_quai` = 0 để tắt.

enum Tide { DRY, WARN, WET }
enum Clam { CLOSED, AJAR, OPEN }

const TIDE_NAMES: PackedStringArray = ["kho", "bao_truoc", "dang"]
const CLAM_NAMES: PackedStringArray = ["khep", "he", "mo"]
const SRC_OIL := "vo_dau"
const SRC_SPIKE := "gai"

var hp: PackedByteArray = PackedByteArray()        # máu còn lại của vò / vò dầu theo ô (0 = không phải vò còn nguyên)
var fuse: PackedInt32Array = PackedInt32Array()    # vò dầu đã vỡ: số bước tới lúc nổ (0 = không cháy)
var fuse_tele: PackedInt32Array = PackedInt32Array()  # uid Telegraph vòng đỏ của ngòi
var fuse_order: Array[Vector2i] = []               # ô đang cháy theo thứ tự châm (nổ theo thứ tự này)
var clam_used: PackedByteArray = PackedByteArray() # 1 = sò đã nhả ngọc
var clam_count: int = 0
var clam_t: int = 0                                # bước trong chu kỳ sò
var clam_state: int = Clam.CLOSED
var tide_count: int = 0
var tide_on: bool = false                          # còn chạy nhịp triều
var tide_t: int = 0                                # bước trong chu kỳ triều
var tide_state: int = Tide.DRY
var enemy_spike: Dictionary = {}                   # uid quái → số bước tới nhịp gai kế (0 = tới hạn); rời gai thì xóa
var slow_terrain: bool = false                     # lưới có ô làm chậm (`n` `,` `t`) — không thì bỏ qua địa hình (dẫn xuất từ lưới)
var _spike_grid_id: int = 0                        # đệm "lưới có gai không" (dẫn xuất, không vào băm)
var _spike_any: bool = false
var fuse_lit: PackedInt32Array = PackedInt32Array()  # `world.step_index` lúc châm (dẫn xuất trong bước: chỉ dùng để không trừ ngòi ở chính bước châm)

# Số liệu (đọc một lần lúc setup; không vào băm — hàm của dữ liệu).
var crate_hp: int = 3
var oil_hp: int = 2
var oil_fuse_steps: int = 36
var oil_radius: float = 28.0
var oil_spread: float = 28.0
var oil_dmg_player: float = 14.0
var oil_dmg_enemy: float = 60.0
var crate_shell_chance: float = 0.5
var crate_shells: int = 1
var crate_long_khi: float = 3.0
var net_slow: float = 0.4
var shallow_player_slow: float = 0.25
var shallow_attack_bonus: float = 0.2
var shallow_enemy_slow: float = 0.0
var tide_cycle: int = 840
var tide_dry: int = 480
var tide_warn: int = 60
var clam_closed: int = 300
var clam_ajar: int = 18
var clam_open: int = 120
var clam_long_khi: float = 8.0
var spike_enemy_dmg: float = 8.0
var spike_enemy_on: bool = true                    # `gai.bat_quai` — gai có làm quái đi bộ mất máu không (xem đầu file)
var spike_period: int = 30


func _init() -> void:
	var n := Grid.W * Grid.H
	hp.resize(n)
	fuse.resize(n)
	fuse_tele.resize(n)
	fuse_lit.resize(n)
	clam_used.resize(n)


## Dựng trạng thái cho lưới vừa nạp (RoomRunner gọi sau `Grid.from_rows`). `room_row` = hàng sơ đồ (tùy chọn khóa `trieu` ghi đè nhịp).
func setup(world: World, room_row: Dictionary) -> void:
	var r := world.rules
	crate_hp = maxi(1, int(r.prop("vo/mau", 3.0)))
	oil_hp = maxi(1, int(r.prop("vo_dau/mau", 2.0)))
	oil_fuse_steps = maxi(1, World.steps(r.prop("vo_dau/chay_giay", 0.6)))
	oil_radius = r.prop("vo_dau/ban_kinh", 28.0)
	oil_spread = r.prop("vo_dau/lan_ban_kinh", 28.0)
	oil_dmg_player = r.prop("vo_dau/st_nguoi_choi", 14.0)
	oil_dmg_enemy = r.prop("vo_dau/st_quai", 60.0)
	crate_shell_chance = r.prop("vo/ti_le_vo_so", 0.5)
	crate_shells = int(r.prop("vo/vo_so", 1.0))
	crate_long_khi = r.prop("vo/long_khi", 3.0)
	net_slow = r.prop("luoi/cham", 0.4)
	shallow_player_slow = r.prop("nuoc_nong/nguoi_choi_cham", 0.25)
	shallow_attack_bonus = r.prop("nuoc_nong/toc_danh", 0.2)
	shallow_enemy_slow = r.prop("nuoc_nong/quai_cham", 0.0)
	var tide_cfg: Dictionary = room_row.get("trieu", {}) if room_row.get("trieu") is Dictionary else {}
	var cyc := RulesData.num(tide_cfg, "chu_ky", r.prop("trieu/chu_ky", 14.0))
	var dry := RulesData.num(tide_cfg, "kho", r.prop("trieu/kho", 8.0))
	var warn := RulesData.num(tide_cfg, "bao_truoc", r.prop("trieu/bao_truoc", 1.0))
	tide_cycle = maxi(3, World.steps(cyc))
	tide_dry = clampi(World.steps(dry), 1, tide_cycle - 2)
	tide_warn = clampi(World.steps(warn), 1, tide_cycle - tide_dry - 1)
	clam_closed = maxi(1, World.steps(r.prop("so_tai_tuong/khep", 5.0)))
	clam_ajar = maxi(1, World.steps(r.prop("so_tai_tuong/he", 0.3)))
	clam_open = maxi(1, World.steps(r.prop("so_tai_tuong/mo", 2.0)))
	clam_long_khi = r.prop("so_tai_tuong/long_khi", 8.0)
	spike_enemy_dmg = r.prop("gai/st_quai", 8.0)
	spike_enemy_on = r.prop("gai/bat_quai", 1.0) > 0.5
	spike_period = maxi(1, World.steps(float(r.chapter(world.state.chapter).get("gai_chu_ky", 0.5))))
	var g := world.grid
	clam_count = 0
	for c in g.prop_cells:
		var i := c.y * Grid.W + c.x
		match g.tile(c):
			Grid.CRATE:
				hp[i] = crate_hp
			Grid.OIL_JAR:
				hp[i] = oil_hp
			Grid.CLAM:
				clam_count += 1
	slow_terrain = g.cells.has(Grid.NET) or g.cells.has(Grid.SHALLOW) or g.cells.has(Grid.TIDE)
	tide_count = g.tide_cells.size()
	tide_on = tide_count > 0
	tide_state = Tide.DRY
	tide_t = 0
	g.tide_wet = false
	if tide_on:
		# Lệch pha theo luồng map (THIET_KE_MAN §3.4), luôn bắt đầu trong pha khô.
		tide_t = world.rng.map.randi_range(0, tide_dry - 1)
	clam_t = 0
	clam_state = Clam.CLOSED


# =====================================================================================================
# Đạn trúng vật
# =====================================================================================================

## Một viên đạn (phe `side`: "player" | "enemy") vừa bị chặn ở ô `c` (World gọi khi `grid.is_prop(c)`).
func on_bullet(world: World, c: Vector2i, side: String) -> void:
	var g := world.grid
	var t := g.tile(c)
	var i := c.y * Grid.W + c.x
	match t:
		Grid.CRATE, Grid.OIL_JAR:
			if hp[i] <= 0:
				return
			hp[i] -= 1
			world.push_event(Events.PROP_HIT, {"cell": c, "kind": Grid.TILE_NAMES[t], "hp": int(hp[i]), "side": side})
			if hp[i] == 0:
				_break(world, c)
		Grid.CLAM:
			if side == "player" and clam_state == Clam.OPEN and clam_used[i] == 0:
				clam_used[i] = 1
				world.player.add_long_khi(world, clam_long_khi)
				world.push_event(Events.CLAM_PEARL, {"cell": c, "pos": Grid.cell_center(c), "amount": clam_long_khi})


## Vò / vò dầu vỡ: thành sàn; vò rơi vỏ sò hoặc Long Khí, vò dầu bắt đầu cháy.
func _break(world: World, c: Vector2i) -> void:
	var g := world.grid
	var t := g.tile(c)
	var i := c.y * Grid.W + c.x
	hp[i] = 0
	g.set_tile(c, Grid.FLOOR)
	var at := Grid.cell_center(c)
	if t == Grid.CRATE:
		if world.rng.combat.randf() < crate_shell_chance:
			world.push_event(Events.PROP_BROKEN, {"cell": c, "kind": "vo", "pos": at, "drop": Pickups.VO_SO, "amount": crate_shells})
			world.drop_shells(at, crate_shells)
		else:
			world.push_event(Events.PROP_BROKEN, {"cell": c, "kind": "vo", "pos": at, "drop": "long_khi", "amount": crate_long_khi})
			world.player.add_long_khi(world, crate_long_khi)
	elif t == Grid.OIL_JAR:
		world.push_event(Events.PROP_BROKEN, {"cell": c, "kind": "vo_dau", "pos": at, "drop": "", "amount": 0})
		_ignite(world, c)


func _ignite(world: World, c: Vector2i) -> void:
	var i := c.y * Grid.W + c.x
	if fuse[i] > 0:
		return
	# Ngòi đúng `oil_fuse_steps` bước từ bước châm tới bước nổ (= vòng đỏ 0,6 s), dù châm ở đâu: đạn châm trước `props.tick` trong cùng bước,
	# lan châm trong `_tick_fuses` — `_tick_fuses` không trừ ngòi ở chính bước châm.
	fuse[i] = oil_fuse_steps
	fuse_lit[i] = world.step_index
	var at := Grid.cell_center(c)
	var tg := world.add_telegraph(Telegraph.ring(at, oil_radius, float(oil_fuse_steps) * World.DT, 0, oil_dmg_player))
	fuse_tele[i] = tg.uid
	fuse_order.append(c)
	world.push_event(Events.PROP_IGNITED, {"cell": c, "pos": at, "seconds": float(oil_fuse_steps) * World.DT, "radius": oil_radius})


## Uid các vòng đỏ của vò dầu đang cháy (RoomRunner giữ lại khi sạch phòng xóa báo trước).
func telegraph_uids() -> PackedInt32Array:
	var out := PackedInt32Array()
	for c in fuse_order:
		out.append(fuse_tele[c.y * Grid.W + c.x])
	return out


# =====================================================================================================
# Mỗi bước
# =====================================================================================================

## World.step gọi sau gai người chơi, trước khi gỡ quái chết.
func tick(world: World) -> void:
	if not fuse_order.is_empty():
		_tick_fuses(world)
	if tide_on:
		_tick_tide(world)
	if clam_count > 0:
		_tick_clams(world)
	if spike_enemy_on:
		_tick_enemy_spikes(world)


func _tick_fuses(world: World) -> void:
	var due: Array[Vector2i] = []
	for c in fuse_order:
		var i := c.y * Grid.W + c.x
		if fuse_lit[i] == world.step_index:
			continue
		fuse[i] -= 1
		if fuse[i] <= 0:
			due.append(c)
	for c in due:
		_explode(world, c)


func _explode(world: World, c: Vector2i) -> void:
	var i := c.y * Grid.W + c.x
	fuse[i] = 0
	fuse_order.erase(c)
	var tuid := fuse_tele[i]
	fuse_tele[i] = 0
	var keep: Array[Telegraph] = []
	for t in world.telegraphs:
		if t.uid != tuid:
			keep.append(t)
	world.telegraphs = keep
	var at := Grid.cell_center(c)
	var p := world.player
	var hb := float(p.stats.get("hb_bullet", 4.0))
	var hit_player := false
	if p.state != Player.State.DEAD and at.distance_to(p.pos) <= oil_radius + hb:
		hit_player = world.damage_player(oil_dmg_player, SRC_OIL, at, 0, SRC_OIL)
	var hits := 0
	for e in world.enemies:
		if not e.is_targetable() or e.boss:
			continue
		var part := e.overlap(at, oil_radius)
		if part < 0:
			continue
		if world.damage_enemy(e, oil_dmg_enemy, false, SRC_OIL, e.part_pos(part), part) != null:
			hits += 1
	world.push_event(Events.PROP_EXPLODED, {"cell": c, "pos": at, "radius": oil_radius, "hit_player": hit_player, "hits": hits})
	# Lan: vò dầu còn nguyên trong bán kính lan bắt lửa (thứ tự đọc lưới → tất định).
	var g := world.grid
	for o in g.prop_cells:
		if g.tile(o) != Grid.OIL_JAR:
			continue
		if Grid.cell_center(o).distance_to(at) <= oil_spread:
			_break(world, o)


func _tick_tide(world: World) -> void:
	tide_t = (tide_t + 1) % tide_cycle
	var s := Tide.DRY
	if tide_t >= tide_dry + tide_warn:
		s = Tide.WET
	elif tide_t >= tide_dry:
		s = Tide.WARN
	if s == tide_state:
		return
	tide_state = s
	world.grid.tide_wet = s == Tide.WET
	var left := 0
	match s:
		Tide.DRY:
			left = tide_dry
		Tide.WARN:
			left = tide_warn
		Tide.WET:
			left = tide_cycle - tide_dry - tide_warn
	world.push_event(Events.TIDE_CHANGED, {"state": TIDE_NAMES[s], "seconds": float(left) * World.DT})


func _tick_clams(world: World) -> void:
	clam_t = (clam_t + 1) % (clam_closed + clam_ajar + clam_open)
	var s := Clam.CLOSED
	if clam_t >= clam_closed + clam_ajar:
		s = Clam.OPEN
	elif clam_t >= clam_closed:
		s = Clam.AJAR
	if s != clam_state:
		clam_state = s
		world.push_event(Events.CLAM_CHANGED, {"state": CLAM_NAMES[s]})


func _tick_enemy_spikes(world: World) -> void:
	if enemy_spike.is_empty() and not _any_spike(world.grid):
		return
	for e in world.enemies:
		if not e.is_active() or e.flying or e.boss or e.chain != null:
			continue
		if world.grid.tile(Grid.cell_of(e.pos)) != Grid.SPIKE:
			enemy_spike.erase(e.uid)
			continue
		var left := int(enemy_spike.get(e.uid, 0))
		if left > 0:
			left -= 1
		if left <= 0:
			left = spike_period
			world.damage_enemy(e, spike_enemy_dmg, false, SRC_SPIKE, e.pos, 0)
		enemy_spike[e.uid] = left
	# Bỏ mục của quái đã chết (giữ băm gọn, tất định).
	for uid: Variant in enemy_spike.keys():
		if world.find_enemy(int(uid)) == null:
			enemy_spike.erase(uid)


func _any_spike(g: Grid) -> bool:
	var gid := g.get_instance_id()
	if gid != _spike_grid_id:
		_spike_grid_id = gid
		_spike_any = g.cells.has(Grid.SPIKE)
	return _spike_any


## Sạch phòng / hạ trùm: triều rút hẳn (02 §1.2 "khoảnh khắc thở" nhìn thấy được). Vò dầu đang cháy vẫn nổ.
func on_room_cleared(world: World) -> void:
	if tide_on:
		tide_on = false
		if tide_state != Tide.DRY:
			tide_state = Tide.DRY
			world.grid.tide_wet = false
			world.push_event(Events.TIDE_CHANGED, {"state": TIDE_NAMES[Tide.DRY], "seconds": -1.0})


## Hóa Rồng: đầu và mọi đốt rồng xé lưới ở ô mình đang ở (LongKhi.tick_dragon gọi).
func on_dragon(world: World, chain: Chain) -> void:
	if chain == null:
		return
	var g := world.grid
	for j in chain.size():
		var c := Grid.cell_of(chain.pos[j])
		if g.tile(c) == Grid.NET:
			g.set_tile(c, Grid.FLOOR)
			world.push_event(Events.PROP_BROKEN, {"cell": c, "kind": "luoi", "pos": Grid.cell_center(c), "drop": "", "amount": 0})


# =====================================================================================================
# Địa hình (tốc chạy, tốc đánh) và tự ngắm
# =====================================================================================================

## Hệ số tốc chạy của người chơi ở `p`: lưới ×(1 − 0,4), nước nông / triều dâng ×(1 − 0,25).
func player_speed_mult(g: Grid, p: Vector2) -> float:
	var c := Grid.cell_of(p)
	if g.tile(c) == Grid.NET:
		return 1.0 - net_slow
	if g.is_shallow(c):
		return 1.0 - shallow_player_slow
	return 1.0


## Hệ số tốc đánh của người chơi ở `p`: nước nông / triều dâng ×(1 + 0,2) (luật nước nông của Hồ Tinh pha 3).
func attack_speed_mult(g: Grid, p: Vector2) -> float:
	return 1.0 + shallow_attack_bonus if g.is_shallow(Grid.cell_of(p)) else 1.0


## Hệ số tốc chạy theo địa hình cho quái (World đặt `enemy.terrain_mult` mỗi bước): bay / trùm / chuỗi = 1; lưới ×0,6;
## nước nông ×(1 − `nuoc_nong.quai_cham`) (chương 1 = 0: quái biển không chậm).
func enemy_speed_mult(g: Grid, e: Enemy) -> float:
	if not slow_terrain or e.flying or e.boss or e.chain != null:
		return 1.0
	var c := Grid.cell_of(e.pos)
	if g.tile(c) == Grid.NET:
		return 1.0 - net_slow
	if g.is_shallow(c):
		return 1.0 - shallow_enemy_slow
	return 1.0


## Vật bắn được để tự ngắm (THIET_KE_MAN §3.4): vò, vò dầu còn nguyên, sò đang mở chưa nhả ngọc.
func is_aim_target(g: Grid, c: Vector2i) -> bool:
	match g.tile(c):
		Grid.CRATE, Grid.OIL_JAR:
			return hp[c.y * Grid.W + c.x] > 0
		Grid.CLAM:
			return clam_state == Clam.OPEN and clam_used[c.y * Grid.W + c.x] == 0
	return false


## Hàm vào băm trạng thái (07 §9.2).
func hash_parts() -> Array:
	return [hp, fuse, fuse_tele, fuse_order, clam_used, clam_t, clam_state, tide_on, tide_t, tide_state, World.canonical(enemy_spike)]
