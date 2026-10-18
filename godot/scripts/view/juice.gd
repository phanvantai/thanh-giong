class_name Juice
extends RefCounted
## Cảm giác đánh tối thiểu M0b (docs/02 §12): rung màn, khựng hình, chậm thời gian, rung máy, viền đỏ khi trúng đòn.
## Thuần hiển thị: khựng/chậm chỉ là RunController gọi ít `step()` (docs/07 §3.1) — mô phỏng không biết.
## WorldView gọi `react(e)` cho mỗi sự kiện, `update(delta)` mỗi khung rồi cộng `offset` vào vị trí lớp thế giới.
## M1 bổ sung: hạt theo màu quái, số nổi theo cài đặt, rung theo cài đặt `rung_man`, Hóa Rồng tối màn.

var rc: RunController
var shake_scale: float = 1.0          # Cài đặt › Rung màn (0..1)
var vibrate_enabled: bool = true      # Cài đặt › Rung máy
var offset: Vector2 = Vector2.ZERO
var red_edge_left: float = 0.0        # giây còn lại của viền đỏ mép màn (HUD vẽ)
var red_edge_total: float = 0.2

var _shake_amp: float = 0.0
var _shake_left: float = 0.0
var _shake_total: float = 0.0
var _rng := RandomNumberGenerator.new()   # chỉ cho hiển thị (không phải RNG mô phỏng)


func _init(p_rc: RunController = null) -> void:
	rc = p_rc
	_rng.seed = 12345


func shake(amplitude_px: float, seconds: float) -> void:
	if amplitude_px * shake_scale >= _shake_amp * (_shake_left / maxf(_shake_total, 0.001)):
		_shake_amp = amplitude_px * shake_scale
		_shake_left = seconds
		_shake_total = seconds


func vibrate(ms: int) -> void:
	if vibrate_enabled and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func react(e: Dictionary) -> void:
	match str(e.get("type", "")):
		Events.ENEMY_HIT:
			if bool(e.get("crit", false)) and rc != null:
				rc.hitstop(0.04)
		Events.ENEMY_KILLED:
			if rc != null:
				rc.hitstop(0.06)
			if bool(e.get("boss", false)):
				if rc != null:
					rc.slow_motion(0.25, 1.2)
				shake(4.0, 0.3)
				vibrate(40)
			elif bool(e.get("elite", false)):
				shake(2.0, 0.15)
		Events.PLAYER_HIT:
			shake(3.0, 0.2)
			red_edge_left = red_edge_total
			vibrate(15)
		Events.PHASE_CHANGED:
			shake(4.0, 0.25)


func update(delta: float) -> void:
	red_edge_left = maxf(0.0, red_edge_left - delta)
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
