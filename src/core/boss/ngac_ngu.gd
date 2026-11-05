class_name NgacNguAI
extends ThuongLuongAI
## Trùm phụ chương 4 — Ngạc Ngư (docs/10 §4 #5; dữ liệu `assets/data/trum/ngac_ngu.json`). *Sáng tạo của game* (cá sấu bến sông).
## Khuôn chuỗi đốt của Thuồng Luồng (`extends ThuongLuongAI`): đầu (chính) + 6 đốt + đuôi bơi theo **vòng mép hồ** `duong_boi` của sơ đồ
## `c4_phu` (= bố cục + nền hồ `c1_phu`, §4 #14). Bơi vòng, nghỉ, vào vòng, gầm mở đầu, ân hạn chạm khi mảnh bật lại, đếm `calm_steps` sau
## Hóa Rồng / tuyệt chiêu: dùng nguyên của ThuongLuongAI. Lớp này chỉ thay hàng đợi đòn (`_begin_attack` / `_tick_attack`) và thêm "vọt đầu".
##
## Đòn (luật 02 §5.1 trùm phụ: st > 15 báo ≥ 0,45 s — ở đây mọi đòn > 15 báo 0,6 s như yêu cầu 1.1):
##   A "dop_bo" (Đớp bờ) — lướt theo mép (chiều bơi, `toc_luot`, tối đa `luot_toi_da` s) tới điểm vòng gần người chơi nhất → vạch đỏ
##     (`Telegraph.line`, không soft) dài `dai` (64, cắt ở tường) rộng `rong` (20) từ đầu về người chơi, `bao_truoc` 0,6 s → **đớp**: người
##     chơi trong vạch nhận `st` (26, một lần); đầu vọt ra theo vạch `lao_ra` s rồi về `lao_ve` s (đầu + thân **tắt chạm** suốt lúc vọt:
##     một đòn chỉ trúng một lần), chuỗi xếp lại dọc vòng.
##   B "quay_duoi" (Quẫy đuôi) — lướt cho **đuôi** tới chỗ mép gần người chơi (như C của Thuồng Luồng) → dải đỏ rộng `rong` (24) dài `dai`
##     (72) từ đuôi về người chơi `bao_truoc` 0,6 s → quẫy: `st` (20).
##   C "phun_nuoc" (Phun nước) — há miệng `bao_truoc` 0,45 s (14 ≤ 15: không vạch, khung windup) → quạt `so_vien` (7) viên xòe `goc` (70°)
##     từ đầu về người chơi, `toc_dan` 100 px/s, `st` 14.
##   D (Ác Mộng) — như A, đớp `lan_dop` (2) lần: lần hai ngắm lại vạch mới đủ `bao_truoc` từ chỗ đầu vừa về.
## Chu kỳ C → A → B → A (Ác Mộng C → A → B → D). Mọi báo trước hết giờ đúng bước đòn đánh xuống.
## id đòn trong `player_hit.attack` / đạn: `ten` (dop_bo, quay_duoi, phun_nuoc); chạm thân: "cham". Không RNG (hình học tất định).
## Đọc cho view: `nstage` (NStage), `lunging` (đầu đang vọt), `aim` / `apex` (hướng + gốc vạch đang báo), `hinh` (boi | ngam | dop | quay | ha).

enum NStage { NONE, LUOT, NGAM, DOP, QUAT, QUET, HA, PHUN }

# ---------------------------------------------------------------- trạng thái (băm qua _hash_extra)
var nstage: int = NStage.NONE
var bites_left: int = 0              # D: còn bao nhiêu lần đớp sau lần này
var tele_len: float = 0.0            # dài vạch / dải đang báo (px)
var tele_w: float = 0.0              # rộng vạch / dải đang báo (px)
var lunging: bool = false
var lunge_from: Vector2 = Vector2.ZERO
var lunge_to: Vector2 = Vector2.ZERO
var lunge_t: int = 0
var lunge_out: int = 1
var lunge_back: int = 1


## Tư thế cho view (khung_hinh.json › trum/ngac_ngu.png, cùng kiểu "xoay" với Thuồng Luồng).
var hinh: String:
	get:
		match nstage:
			NStage.NGAM, NStage.HA:
				return "ngam"
			NStage.DOP:
				return "dop"
			NStage.QUAT, NStage.QUET:
				return "quay"
		return "boi"


func _begin_attack(enemy: Enemy, world: World, id: String) -> void:
	stage = Stage.NONE
	stage_steps = 0
	shots = 0
	lunging = false
	match id:
		"A", "D":
			bites_left = maxi(1, int(num(id, "lan_dop", 1.0))) - 1
			nstage = NStage.LUOT
			stage_len = maxi(1, steps_of(id, "luot_toi_da", 1.2))
			target_s = _ring_nearest(world.player.pos)
			enemy.anim = "walk"
		"B":
			nstage = NStage.LUOT
			stage_len = maxi(1, steps_of(id, "luot_toi_da", 1.2))
			target_s = fposmod(_ring_nearest(world.player.pos) + chain_len, perim)
			enemy.anim = "walk"
		"C":
			nstage = NStage.HA
			stage_len = maxi(1, steps_of(id, "bao_truoc", 0.45))
			var d := world.player.pos - enemy.pos
			aim = d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
			enemy.vel = Vector2.ZERO
			enemy.anim = "windup"
			action(enemy, world, "ha_mieng")
		_:
			nstage = NStage.NONE
			stage_len = 1


func _tick_attack(enemy: Enemy, world: World, id: String, _step: int) -> bool:
	stage_steps += 1
	match nstage:
		NStage.LUOT:
			var remain := fposmod(target_s - s, perim)
			if remain <= 0.001 or stage_steps > stage_len:
				if id == "B":
					_begin_tail_band(enemy, world, id)
				else:
					_begin_bite(enemy, world, id)
			else:
				_swim(enemy, minf(remain, num(id, "toc_luot", 170.0) * enemy.speed_mult() * World.DT))
			return false
		NStage.NGAM:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				action(enemy, world, "dop")
				_strike_line(enemy, world, id)
				enemy.anim = "attack"
				nstage = NStage.DOP
				stage_steps = 0
				_begin_lunge(enemy, apex + aim * tele_len * 0.8, steps_of(id, "lao_ra", 0.12), steps_of(id, "lao_ve", 0.3))
			return false
		NStage.DOP:
			if _tick_lunge(enemy, world):
				if bites_left > 0:
					bites_left -= 1
					_begin_bite(enemy, world, id)
					return false
				return true
			return false
		NStage.QUAT:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				action(enemy, world, "quay_duoi")
				_strike_line(enemy, world, id)
				enemy.anim = "attack"
				nstage = NStage.QUET
				stage_steps = 0
				stage_len = 12
			return false
		NStage.QUET:
			return stage_steps >= stage_len
		NStage.HA:
			enemy.vel = Vector2.ZERO
			if stage_steps >= stage_len:
				action(enemy, world, "phun")
				_fire_fan(enemy, world, id)
				enemy.anim = "attack"
				nstage = NStage.PHUN
				stage_steps = 0
				stage_len = 12
			return false
		NStage.PHUN:
			return stage_steps >= stage_len
	return true


## Vạch đớp từ đầu về người chơi (dài `dai`, cắt ở ô chặn đạn), không soft, sống đúng `bao_truoc`.
func _begin_bite(enemy: Enemy, world: World, id: String) -> void:
	nstage = NStage.NGAM
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
	apex = enemy.pos
	var d := world.player.pos - apex
	aim = d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
	tele_w = num(id, "rong", 20.0)
	tele_len = maxf(8.0, AIKit.ray_length(world.grid, apex, aim, num(id, "dai", 64.0)))
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	enemy.facing = aim
	world.add_telegraph(Telegraph.line(apex, aim, tele_len, tele_w, tele_seconds(stage_len), enemy.uid, dmg(world, id)))
	action(enemy, world, "ngam_dop")


## Dải quẫy đuôi: từ đuôi về người chơi, rộng `rong` (24), dài `dai` (72).
func _begin_tail_band(enemy: Enemy, world: World, id: String) -> void:
	nstage = NStage.QUAT
	stage_steps = 0
	stage_len = maxi(1, steps_of(id, "bao_truoc", 0.6))
	apex = _tail_pos(enemy)
	var d := world.player.pos - apex
	aim = d.normalized() if d.length_squared() > 0.0001 else Vector2.DOWN
	tele_w = num(id, "rong", 24.0)
	tele_len = maxf(8.0, AIKit.ray_length(world.grid, apex, aim, num(id, "dai", 72.0)))
	enemy.vel = Vector2.ZERO
	enemy.anim = "windup"
	world.add_telegraph(Telegraph.line(apex, aim, tele_len, tele_w, tele_seconds(stage_len), enemy.uid, dmg(world, id)))


## Người chơi trong vạch / dải vừa báo → nhận `st` của đòn (một lần).
func _strike_line(enemy: Enemy, world: World, id: String) -> bool:
	var hb := float(world.player.stats.get("hb_bullet", 4.0))
	var probe := Telegraph.line(apex, aim, tele_len, tele_w, 0.0, enemy.uid, 0.0)
	if probe.contains(world.player.pos, hb):
		return world.damage_player(dmg(world, id), _name(id), apex, enemy.uid, _name(id))
	return false


func _fire_fan(enemy: Enemy, world: World, id: String) -> void:
	var n := maxi(1, int(num(id, "so_vien", 7.0)))
	var spread := num(id, "goc", 70.0)
	var dirs := AIKit.fan_dirs(aim, n, spread / float(maxi(1, n - 1)))
	for dv: Vector2 in dirs:
		shoot(enemy, world, enemy.pos, dv, num(id, "toc_dan", 100.0), num(id, "ban_kinh_dan", 4.0), dmg(world, id),
			int(num(id, "loai_dan", 0.0)), _name(id))


# ---------------------------------------------------------------- vọt đầu (dùng chung với Giao Long)

## Đầu vọt từ chỗ đang đứng (trên vòng) tới `to` trong `out_steps` bước rồi về trong `back_steps` bước. Suốt lúc vọt trùm tắt chạm thân
## (sát thương của đòn đã tính một lần ở vạch / vòng báo trước).
func _begin_lunge(enemy: Enemy, to: Vector2, out_steps: int, back_steps: int) -> void:
	lunging = true
	lunge_from = enemy.pos
	lunge_to = to
	lunge_t = 0
	lunge_out = maxi(1, out_steps)
	lunge_back = maxi(1, back_steps)
	enemy.contact_enabled = false


## Một bước vọt. Trả true khi đầu đã về chỗ cũ (chuỗi xếp lại dọc vòng, bật chạm lại có ân hạn).
func _tick_lunge(enemy: Enemy, world: World) -> bool:
	if not lunging:
		return true
	lunge_t += 1
	var old := enemy.pos
	if lunge_t <= lunge_out:
		enemy.pos = lunge_from.lerp(lunge_to, float(lunge_t) / float(lunge_out))
	else:
		enemy.pos = lunge_to.lerp(lunge_from, minf(1.0, float(lunge_t - lunge_out) / float(lunge_back)))
	enemy.vel = (enemy.pos - old) / World.DT
	var fd := lunge_to - lunge_from
	if fd.length_squared() > 0.0001:
		enemy.facing = fd.normalized()
	if lunge_t >= lunge_out + lunge_back:
		_end_lunge(enemy, world)
		return true
	return false


func _end_lunge(enemy: Enemy, world: World) -> void:
	if not lunging:
		return
	lunging = false
	enemy.pos = lunge_from
	enemy.vel = Vector2.ZERO
	s = _ring_nearest(enemy.pos)
	home = enemy.pos.distance_to(_ring_point(s)) < 0.5
	if home:
		enemy.pos = _ring_point(s)
		_lay_on_ring(enemy)
	enemy.contact_enabled = true
	_arm_contact(enemy, world)


## Gỡ mọi báo trước của trùm (hủy đòn).
func _drop_own_telegraphs(enemy: Enemy, world: World) -> void:
	var keep: Array[Telegraph] = []
	for t in world.telegraphs:
		if t.owner_uid != enemy.uid:
			keep.append(t)
	world.telegraphs = keep


func _abort_attack(enemy: Enemy, world: World, id: String) -> void:
	_drop_own_telegraphs(enemy, world)
	_end_lunge(enemy, world)
	nstage = NStage.NONE
	bites_left = 0
	super._abort_attack(enemy, world, id)


func _finish_attack(enemy: Enemy, world: World, id: String) -> void:
	_end_lunge(enemy, world)
	nstage = NStage.NONE
	bites_left = 0
	super._finish_attack(enemy, world, id)


func _hash_extra() -> Array:
	return super._hash_extra() + [nstage, bites_left, tele_len, tele_w, lunging, lunge_from, lunge_to, lunge_t, lunge_out, lunge_back]
