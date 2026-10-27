class_name Showcase
extends Node
## Cảnh trưng bày cho luồng F tự xem cảm giác đánh / giao diện khi nội dung của luồng khác chưa đủ (docs/07 §9.5: chạy có cửa sổ,
## chụp/quay khung hình). Chỉ là cảnh kiểm thử — sửa World NGOÀI `step()` như PerfProbe (không ghi bản phát lại, không lưu).
##
##   tools/pixel3.sh chay --canh=<tên> [--anh=x.png --cho=3] (Pixel 3; trên Mac chỉ --headless)
##
## Tên cảnh:
##   tinh_anh   — 6 quái Tinh Anh mọi loại có hình + trạng thái Cháy/Độc/Chậm/Trói/Choáng, người chơi đứng bắn
##   rong       — Long Khí đầy, Hóa Rồng sau 0,5 s giữa bầy quái (thân rồng 16 hướng, vệt nước, sóng cuối)
##   trum       — trùm ghép mảnh giả (kind `thuong_luong`, 9 mảnh) bơi vòng hồ: thanh máu trùm, chớp, lặn/trồi, chuyển pha giả
##   vo_so      — 14 đống vỏ sò quanh người, sạch phòng sau 1 s (bay về, lấp lánh, HUD nảy số)
##   can_chet   — máu còn 18%: đỏ viền cận chết, thanh máu nhấp
##   the        — màn chọn thẻ có thẻ Thần (Song Kỹ) + "→ Song Kỹ" (kỹ năng Kim + Thủy sẵn)
##   mieu       — bảng Miếu 2 thẻ (Hồi máu / Thần khí)
##   tam_dung   — bảng Tạm dừng có kỹ năng + Thần khí
##   ket_qua    — Kết quả thua có "Bị hạ bởi" + mẹo
##   bao_truoc  — đủ 4 kiểu báo trước gạch son (vòng, làn húc có mũi V, dải, quạt) + vạch ngắm mềm, lặp lại liên tục; quái Tinh Anh làm
##                chủ đòn (dấu triện "!"); vò dầu đang cháy nếu phòng có `x`

var rc: RunController
var scene_name: String = ""
var overlay: RunOverlay
var hud: Hud
var _t: float = 0.0
var _boss: Enemy
var _phase_done: bool = false
var _step_cfg: Dictionary = {}


## Người lái của cảnh: đứng yên (tự đánh), hoặc chạy theo vòng; `ult_at` = bước bấm Hóa Rồng.
class SceneInput:
	extends InputSource
	var ult_at: int = -1
	var circle: bool = false

	func next_frame(world: World) -> InputFrame:
		var s := world.step_index
		var mv := Vector2.ZERO
		if circle and s % 120 < 50:
			mv = Vector2.RIGHT.rotated(float(s) * 0.03)
		return InputFrame.new(mv, s == ult_at)


## Tiêu đề lượt cho cảnh (gọi trước rc.start_new): bất tử, kỹ năng/Thần khí sẵn.
static func header_debug(name: String) -> Dictionary:
	match name:
		"rong":
			return {"bat_tu": true, "long_khi": 100}
		"the":
			return {"bat_tu": true, "ky_nang": "kim_da_tia,thuy_song_cham"}
		"tam_dung":
			return {"bat_tu": true, "ky_nang": "kim_da_tia,kim_da_tia,thuy_song_cham,hoa_lua_thieu,tr_toc_danh,kim_xuyen_giap",
				"than_khi": "tk_trong_dong"}
		"ket_qua", "can_chet":
			return {}
		"bao_truoc":
			return {"bat_tu": true, "phong_dau": 3}
	return {"bat_tu": true}


func setup_scene() -> void:
	var w := rc.world
	rc.save_enabled = false
	rc.record_to_disk = false
	var src := SceneInput.new()
	rc.override_source = src
	w.take_events()
	match scene_name:
		"tinh_anh":
			_clear_room(w)
			var kinds := _kinds_with_art(w)
			var statuses := ["chay", "doc", "cham", "troi", "choang", ""]
			for i in 6:
				var kind: String = kinds[i % kinds.size()]
				var e := Spawner.make_enemy(w, kind, Vector2(48 + (i % 3) * 80, 120 + int(i / 3.0) * 70), true)
				e.spawn_steps = 0
				e.hp = 1.0e6
				e.hp_max = 1.0e6
				w.add_enemy(e)
				match statuses[i]:
					"chay":
						Status.apply_burn(w, e, 0.0, 60.0)
					"doc":
						Status.apply_poison(w, e, 0.0, 60.0)
					"cham":
						Status.apply_slow(w, e, 0.3, 60.0)
					"troi":
						e.root_steps = 3600
					"choang":
						e.stun_steps = 3600
			w.player.pos = Vector2(128, 330)
		"rong":
			_clear_room(w)
			for i in 8:
				var e := Spawner.make_enemy(w, "tom_binh", Vector2(60 + (i % 4) * 46, 110 + int(i / 4.0) * 50), false)
				e.spawn_steps = 0
				w.add_enemy(e)
			src.ult_at = w.step_index + 30
		"trum":
			_clear_room(w)
			_boss = _fake_boss(w)
		"bao_truoc":
			_clear_room(w)
			_boss = Spawner.make_enemy(w, "ca_kiem", Vector2(200, 120), true)
			_boss.spawn_steps = 0
			_boss.hp = 1.0e6
			_boss.hp_max = 1.0e6
			w.add_enemy(_boss)
			_telegraph_cycle(w)
			for y in Grid.H:
				for x in Grid.W:
					if w.grid.tile(Vector2i(x, y)) == Grid.OIL_JAR:
						w.props.on_bullet(w, Vector2i(x, y), "player")
						w.props.on_bullet(w, Vector2i(x, y), "player")
		"vo_so":
			for i in 14:
				w.drop_shells(w.player.pos + Vector2.RIGHT.rotated(TAU * i / 14.0) * (40.0 + 6.0 * (i % 3)), 1 + i % 3)
			src.circle = true
		"can_chet":
			w.player.hp = roundi(w.player.hp_max * 0.18)
			src.circle = true
		"tam_dung":
			if overlay != null:
				overlay.open_pause.call_deferred()
		"ket_qua":
			w.player.hp = 1
			src.circle = false
		"mieu":
			w.begin_shrine()
			rc.decision_requested.emit(RunDecision.SHRINE, w.awaiting_options)
		"the":
			w.room.cleared = true
			w.offer_cards("")
			rc.decision_requested.emit(RunDecision.CARD, w.awaiting_options)
	w.take_events()


func _clear_room(w: World) -> void:
	for e in w.enemies:
		e.alive = false
	w.enemies.clear()
	w.enemy_bullets.count = 0
	w.room.cleared = true
	w.room.card_delay_steps = -1


func _kinds_with_art(w: World) -> Array:
	var out: Array = []
	for k: String in w.rules.enemies:
		if ResourceLoader.exists("res://assets/quai/c1_%s.png" % k):
			out.append(k)
	if out.is_empty():
		out.append("tom_binh")
	return out


## Trùm giả ghép 9 mảnh (đầu + 7 đốt + đuôi) — chỉ để xem ChainView + thanh máu trùm khi chưa có assets/data/trum/thuong_luong.json.
func _fake_boss(w: World) -> Enemy:
	var e := Enemy.new()
	e.uid = w.alloc_uid()
	e.kind = "thuong_luong"
	e.boss = true
	e.sub_boss = true
	e.hp_max = 1200.0
	e.hp = 1200.0
	e.radius = 9.0
	e.pos = Vector2(128, 200)
	e.phase_thresholds = PackedFloat32Array([0.5])
	var ch := Chain.new()
	ch.add_part("dau", "chinh", 9.0, 1.0, 12.0, 0.0)
	for i in 7:
		ch.add_part("dot", "dot", 6.0, 0.5, 8.0, 12.0 if i == 0 else 9.0)
	ch.add_part("duoi", "duoi", 5.0, 0.5, 8.0, 9.0)
	ch.lay_straight(e.pos, Vector2.LEFT)
	e.chain = ch
	w.enemies.append(e)
	w.boss_uid = e.uid
	w.push_event(Events.BOSS_APPEARED, {"uid": e.uid, "kind": e.kind, "sub_boss": true, "hp_max": e.hp_max, "thresholds": e.phase_thresholds})
	rc.events_emitted.emit(w.take_events())
	return e


## Báo trước mẫu (bao_truoc): vòng 28 (như vò dầu), làn húc dài, dải trùm, quạt, vạch ngắm mềm — 1,6 s, chủ = quái Tinh Anh.
func _telegraph_cycle(w: World) -> void:
	var owner := _boss.uid if _boss != null else 0
	w.add_telegraph(Telegraph.ring(Vector2(70, 160), 28.0, 1.6, owner, 20.0))
	w.add_telegraph(Telegraph.line(Vector2(200, 140), Vector2(-0.35, 1.0).normalized(), 150.0, 14.0, 1.6, owner, 20.0))
	w.add_telegraph(Telegraph.band(Vector2(128, 300), Vector2.RIGHT, 200.0, 18.0, 1.6, owner, 20.0))
	w.add_telegraph(Telegraph.fan(Vector2(70, 230), Vector2(0.3, 1.0).normalized(), 0.5, 60.0, 1.6, owner, 20.0))
	var soft := Telegraph.line(Vector2(230, 250), Vector2(-0.6, 1.0).normalized(), 120.0, 1.0, 1.6, owner, 0.0)
	soft.soft = true
	w.add_telegraph(soft)


## Phát một sự kiện giả qua RunController (mảng có kiểu như World trả).
func _emit(ev: Dictionary) -> void:
	var arr: Array[Dictionary] = [ev]
	rc.events_emitted.emit(arr)


func _process(delta: float) -> void:
	if rc == null or rc.world == null:
		return
	_t += delta
	var w := rc.world
	match scene_name:
		"trum":
			if _boss == null or not _boss.alive:
				return
			# Bơi vòng elip quanh hồ, 6 s một vòng; 2,5–3,7 s lặn (tắt mảnh); máu tụt dần, qua 50% thì "chuyển pha".
			var a := _t * TAU / 6.0
			_boss.vel = (Vector2(128 + cos(a) * 70.0, 200 + sin(a) * 110.0) - _boss.pos) / maxf(delta, 0.001)
			_boss.pos = Vector2(128 + cos(a) * 70.0, 200 + sin(a) * 110.0)
			_boss.facing = _boss.vel.normalized()
			var hidden := fmod(_t, 6.0) > 2.5 and fmod(_t, 6.0) < 3.7
			_boss.chain.set_all_enabled(not hidden)
			_boss.targetable = not hidden
			_boss.anim = "attack" if fmod(_t, 6.0) > 3.7 and fmod(_t, 6.0) < 4.3 else "walk"
			if int(_t * 4.0) % 3 == 0 and not hidden:
				_boss.hit_flash_steps = 2
				_boss.hp = maxf(1.0, _boss.hp - 140.0 * delta)
				if randf() < 0.2:
					_emit(Events.make(Events.ENEMY_HIT, {"uid": _boss.uid, "amount": randi_range(8, 14), "crit": randf() < 0.15,
						"pos": _boss.chain.pos[0], "source": "dan", "boss": true}))
			if not _phase_done and _boss.hp < _boss.hp_max * 0.5:
				_phase_done = true
				_boss.invuln_steps = 90
				_emit(Events.make(Events.PHASE_CHANGED, {"uid": _boss.uid, "kind": _boss.kind, "phase": 2, "name": "", "invuln": 1.5}))
			_boss.invuln_steps = maxi(0, _boss.invuln_steps - 1)
		"vo_so":
			if _t > 1.0 and _t - delta <= 1.0:
				w.attract_pickups()
		"bao_truoc":
			if w.telegraphs.size() < 3:
				_telegraph_cycle(w)
		"ket_qua":
			if w.is_awaiting() and w.awaiting_kind == RunDecision.REVIVE:
				rc.submit_decision(RunDecision.REVIVE, "no")
