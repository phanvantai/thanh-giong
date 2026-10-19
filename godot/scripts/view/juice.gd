class_name Juice
extends RefCounted
## Cảm giác đánh (docs/02 §12): rung màn theo MỨC, khựng hình, chậm thời gian, rung máy, các lớp phủ màn (viền đỏ khi trúng, tối màn
## khi Hóa Rồng, đỏ viền cận chết, chớp trắng khi trùm chết).
## Thuần hiển thị: khựng/chậm chỉ là RunController gọi ít `step()` (docs/07 §3.1) — mô phỏng không biết.
## WorldView gọi `react(e)` cho mỗi sự kiện, `update(delta)` mỗi khung rồi cộng `offset` vào vị trí lớp thế giới; HUD đọc các
## trường `*_left` / `near_death_k` để vẽ lớp phủ màn.
##
## Mức rung (px, giây) — một chỗ duy nhất để chỉnh (02 §12):
##   NHE   1 px 0,08 s  — chí mạng
##   VUA   2 px 0,15 s  — hạ Tinh Anh / trùm phụ trúng đòn lớn, sóng Hóa Rồng nhỏ
##   MANH  3 px 0,20 s  — người chơi trúng đòn, sóng cuối Hóa Rồng
##   TRUM  4 px 0,25–0,30 s — trùm chuyển pha, trùm chết
## Rung mới chỉ thay rung cũ khi mạnh hơn phần còn lại (không cộng dồn thành rung loạn).

enum Level { NHE, VUA, MANH, TRUM }
const LEVELS := {
	Level.NHE: [1.0, 0.08],
	Level.VUA: [2.0, 0.15],
	Level.MANH: [3.0, 0.20],
	Level.TRUM: [4.0, 0.30],
}
const HITSTOP_CRIT := 0.04
const HITSTOP_KILL := 0.06
const NEAR_DEATH_RATIO := 0.25        # máu ≤ 25%: đỏ viền + tim đập (âm thanh do AmThanh)

var rc: RunController
var shake_scale: float = 1.0          # Cài đặt › Rung màn (0 / 0,5 / 1)
var vibrate_enabled: bool = true      # Cài đặt › Rung máy
var offset: Vector2 = Vector2.ZERO
var red_edge_left: float = 0.0        # giây còn lại của viền đỏ mép màn khi trúng đòn (HUD vẽ)
var red_edge_total: float = 0.2
var dark_left: float = 0.0            # tối màn 30% khi bắt đầu Hóa Rồng (0,1 s)
var dark_total: float = 0.1
var white_left: float = 0.0           # chớp trắng màn khi trùm chết
var white_total: float = 0.25
var near_death_k: float = 0.0         # 0..1: độ đỏ viền cận chết (HUD vẽ, nhấp theo nhịp tim)
var last_level: int = -1              # mức rung gần nhất (test)

var _shake_amp: float = 0.0
var _shake_left: float = 0.0
var _shake_total: float = 0.0
var _rng := RandomNumberGenerator.new()   # chỉ cho hiển thị (không phải RNG mô phỏng)


func _init(p_rc: RunController = null) -> void:
	rc = p_rc
	_rng.seed = 12345


func shake(amplitude_px: float, seconds: float) -> void:
	var a := amplitude_px * shake_scale
	if a <= 0.0:
		return
	if a >= _shake_amp * (_shake_left / maxf(_shake_total, 0.001)):
		_shake_amp = a
		_shake_left = seconds
		_shake_total = seconds


func shake_level(level: int, seconds: float = -1.0) -> void:
	var spec: Array = LEVELS[level]
	last_level = level
	shake(float(spec[0]), float(spec[1]) if seconds < 0.0 else seconds)


func vibrate(ms: int) -> void:
	if vibrate_enabled and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _hitstop(s: float) -> void:
	if rc != null:
		rc.hitstop(s)


func react(e: Dictionary) -> void:
	match str(e.get("type", "")):
		Events.ENEMY_HIT:
			if bool(e.get("crit", false)):
				_hitstop(HITSTOP_CRIT)
				shake_level(Level.NHE)
		Events.ENEMY_KILLED:
			_hitstop(HITSTOP_KILL)
			if bool(e.get("sub_boss", false)):
				shake_level(Level.VUA)
			elif bool(e.get("elite", false)):
				shake_level(Level.VUA)
		Events.BOSS_DEFEATED:
			# 02 §12 "Trùm chết": chậm thời gian 0,25× trong 1,2 s, rung 4 px, rung máy 40 ms (40 hạt: WorldView).
			if rc != null:
				rc.slow_motion(0.25, 1.2)
			shake_level(Level.TRUM, 0.4)
			white_left = white_total
			vibrate(40)
		Events.PLAYER_HIT:
			shake_level(Level.MANH)
			red_edge_left = red_edge_total
			vibrate(15)
		Events.PHASE_CHANGED:
			shake_level(Level.TRUM, 0.25)
		Events.DRAGON_STARTED:
			dark_left = dark_total
			shake_level(Level.VUA, 0.12)
			vibrate(30)
		Events.DRAGON_WAVE:
			shake_level(Level.MANH)
			vibrate(20)
		Events.BOSS_APPEARED:
			shake_level(Level.VUA, 0.3)


## Mỗi khung. `hp_ratio` = máu / máu tối đa người chơi (âm = không vẽ cận chết, vd. đã chết hoặc đang Hóa Rồng).
func update(delta: float, hp_ratio: float = 1.0) -> void:
	red_edge_left = maxf(0.0, red_edge_left - delta)
	dark_left = maxf(0.0, dark_left - delta)
	white_left = maxf(0.0, white_left - delta)
	var target := 0.0
	if hp_ratio >= 0.0 and hp_ratio <= NEAR_DEATH_RATIO:
		target = 1.0 - 0.5 * (hp_ratio / NEAR_DEATH_RATIO)   # 25% → 0,5; gần 0 → 1
	near_death_k = move_toward(near_death_k, target, delta * 3.0)
	if _shake_left > 0.0:
		_shake_left = maxf(0.0, _shake_left - delta)
		var k := _shake_left / maxf(_shake_total, 0.001)
		var a := _shake_amp * k
		offset = Vector2(_rng.randf_range(-a, a), _rng.randf_range(-a, a)).round()
		if _shake_left <= 0.0:
			_shake_amp = 0.0
			offset = Vector2.ZERO
	else:
		offset = Vector2.ZERO
