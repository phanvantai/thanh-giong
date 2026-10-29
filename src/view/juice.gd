class_name Juice
extends RefCounted
## Cảm giác đánh (docs/02 §12): rung màn theo MỨC, khựng hình, chậm thời gian, rung máy, các lớp phủ màn (viền đỏ khi trúng, tối màn
## khi Hóa Rồng, đỏ viền cận chết, chớp trắng khi trùm chết).
## Thuần hiển thị: khựng/chậm chỉ là RunController gọi ít `step()` (docs/07 §3.1) — mô phỏng không biết.
## WorldView gọi `react(e)` cho mỗi sự kiện, `update(delta)` mỗi khung rồi cộng `offset` vào vị trí lớp thế giới; HUD đọc các
## trường `*_left` / `near_death_k` để vẽ lớp phủ màn.
##
## Mức rung (px, giây) — một chỗ duy nhất để chỉnh (02 §12):
##   NHE   1 px 0,08 s  — (dự phòng; 02 §12 không cho chí mạng rung — chí mạng chỉ khựng 40 ms)
##   VUA   2 px 0,15 s  — hạ Tinh Anh, hạ trùm phụ (02 §12 "Hạ quái"), bắt đầu Hóa Rồng, vò dầu nổ (giao-viec A → F.4)
##   MANH  3 px 0,20 s  — người chơi trúng đòn
##   TRUM  4 px 0,25–0,30 s — trùm chuyển pha, trùm (chính) chết
## Rung mới chỉ thay rung cũ khi mạnh hơn phần còn lại (không cộng dồn thành rung loạn).
## Rung máy chỉ ở 3 mức của 02 §12 / API §3: trúng đòn 15 ms, Hóa Rồng 30 ms (bắt đầu + "Cú Đáp Rồng"), trùm chết 40 ms.
## "Cú Đáp Rồng" (sóng cuối Hóa Rồng nổ ở chỗ đáp — đề xuất lượt 3 story 001, T1): khựng 80 ms (tính vào trần khựng 100 ms/s của
## RunController), rung màn 4 px 0,2 s, rung máy 30 ms như lúc bắt đầu Hóa Rồng; vòng nước 0,25 s do WorldView vẽ.
## Trùm phụ (Thuồng Luồng, `sub_boss`) chết = dòng "Hạ quái" của 02 §12 (khựng 60 ms + rung 2 px 0,15 s) — KHÔNG chậm thời gian /
## chớp trắng / rung máy (chỉ trùm chính); phần "to" của trùm phụ là hình (mực loang lớn, 2 nổ, 40 mảnh — WorldView).

enum Level { NHE, VUA, MANH, TRUM }
const LEVELS := {
	Level.NHE: [1.0, 0.08],
	Level.VUA: [2.0, 0.15],
	Level.MANH: [3.0, 0.20],
	Level.TRUM: [4.0, 0.30],
}
const HITSTOP_CRIT := 0.04
const HITSTOP_KILL := 0.06
const HITSTOP_DRAGON_LAND := 0.08    # "Cú Đáp Rồng"; cũng dùng cho khối sắt nung trúng miệng Ngư Tinh (`iron_hit`)
const DRAGON_LAND_SHAKE := 4.0
const DRAGON_LAND_SHAKE_S := 0.2
const DRAGON_LAND_VIBRATE_MS := 30
const DRAGON_SLOW_SCALE := 0.25      # kích hoạt Hóa Rồng: chậm khung 0,15 s (GĐMT lượt 1 C2) — thuần hiển thị như khựng hình
const DRAGON_SLOW_S := 0.15
## Nhịp cao trào Hóa Rồng (02 §12; nc2 / GĐMT lượt 2 "không có nhịp cao trào"): màn tối mực 30% GIỮ 0,1 s (cùng lúc chậm khung 0,15 s)
## rồi nhạt trong 0,1 s → RỒI mới rung nhẹ 2 px (VUA) — tối trước, rung sau; băng chữ "HÓA RỒNG" đứng 1 s (≥ 0,8–1 s).
const DRAGON_BAND_S := 1.0            # băng chữ khắc "HÓA RỒNG" ở đáy màn (HUD vẽ, đọc dragon_band_left)
const DRAGON_DARK := 0.3
const DRAGON_DARK_HOLD := 0.1
const DRAGON_DARK_FADE := 0.1
const DRAGON_SHAKE_DELAY := 0.1
const NEAR_DEATH_RATIO := 0.25
## Rồng chạm trùm (02 §12, nc lượt 3: "không rung"): rung nhẹ 1,5 px 0,1 s, tối đa một lần mỗi DRAGON_HIT_GAP giây.
const DRAGON_HIT_SHAKE := 1.5
const DRAGON_HIT_GAP := 0.25
## Trùm phụ gục (GĐMT + nc lượt 3: "không khựng khung, không cao trào"): khựng ~0,2 s (chậm ×0,05 — ngân sách khựng 100 ms/s của
## RunController không đủ 0,2 s) + chớp trắng; phần còn lại (đốt vỡ chìm, mực loang, triện TRỪ YÊU) do WorldView / ChainView vẽ.
const SUB_BOSS_FREEZE_S := 0.2
const SUB_BOSS_FREEZE_SCALE := 0.05        # máu ≤ 25%: đỏ viền + tim đập (âm thanh do AmThanh)

var rc: RunController
var shake_scale: float = 1.0          # Cài đặt › Rung màn (0 / 0,5 / 1)
## Cài đặt › Giảm chuyển động (Profile.reduced_motion, story 007): không rung màn, không chớp trắng toàn màn khi hạ trùm. Khựng / chậm thời
## gian, viền đỏ trúng đòn, màn tối Hóa Rồng giữ (không phải chuyển động; viền đỏ là phản hồi trúng đòn).
var reduced_motion: bool = false
var vibrate_enabled: bool = true      # Cài đặt › Rung máy
var offset: Vector2 = Vector2.ZERO
var red_edge_left: float = 0.0        # giây còn lại của viền đỏ mép màn khi trúng đòn (HUD vẽ)
var red_edge_total: float = 0.2
var dark_left: float = 0.0            # tối màn 30% khi bắt đầu Hóa Rồng (giữ 0,1 s + nhạt 0,1 s)
var dark_total: float = DRAGON_DARK_HOLD + DRAGON_DARK_FADE
var dragon_shake_in: float = -1.0     # giây tới cú rung nhẹ sau màn tối (< 0: không chờ)
var dragon_band_left: float = 0.0     # giây còn lại của băng "HÓA RỒNG" + triện son "TRỪ YÊU" (HUD vẽ)
var white_left: float = 0.0           # chớp trắng màn khi trùm chết
var white_total: float = 0.25
var near_death_k: float = 0.0         # 0..1: độ đỏ viền cận chết (HUD vẽ, nhấp theo nhịp tim)
var last_level: int = -1              # mức rung gần nhất (test)
var dragon_hit_cd: float = 0.0        # giây tới lần rung "rồng chạm trùm" kế

var _shake_amp: float = 0.0
var _shake_left: float = 0.0
var _shake_total: float = 0.0
var _rng := RandomNumberGenerator.new()   # chỉ cho hiển thị (không phải RNG mô phỏng)


func _init(p_rc: RunController = null) -> void:
	rc = p_rc
	_rng.seed = 12345
	reduced_motion = Profile.reduced_motion()


func shake(amplitude_px: float, seconds: float) -> void:
	var a := 0.0 if reduced_motion else amplitude_px * shake_scale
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
			if bool(e.get("boss", false)) and str(e.get("source", "")) == "hoa_rong" and dragon_hit_cd <= 0.0:
				dragon_hit_cd = DRAGON_HIT_GAP
				shake(DRAGON_HIT_SHAKE, 0.1)
		Events.ENEMY_KILLED:
			_hitstop(HITSTOP_KILL)
			if bool(e.get("sub_boss", false)) or bool(e.get("elite", false)):
				shake_level(Level.VUA)
		Events.BOSS_DEFEATED:
			if bool(e.get("sub_boss", false)):
				# Trùm phụ: enemy_killed cùng bước đã khựng 60 ms + rung 2 px; thêm khựng 0,2 s + chớp trắng (khoảnh khắc hạ trùm).
				shake_level(Level.VUA)
				if rc != null:
					rc.slow_motion(SUB_BOSS_FREEZE_SCALE, SUB_BOSS_FREEZE_S)
				white_left = 0.0 if reduced_motion else white_total
			else:
				# 02 §12 "Trùm chết": chậm thời gian 0,25× trong 1,2 s, rung 4 px, rung máy 40 ms (40 hạt: WorldView), chớp trắng.
				if rc != null:
					rc.slow_motion(0.25, 1.2)
				shake_level(Level.TRUM, 0.4)
				white_left = 0.0 if reduced_motion else white_total
				vibrate(40)
		Events.PLAYER_HIT:
			shake_level(Level.MANH)
			red_edge_left = red_edge_total
			vibrate(15)
		Events.PHASE_CHANGED, Events.BOSS_ROAR:
			shake_level(Level.TRUM, 0.25)
		Events.DRAGON_STARTED:
			dark_left = dark_total
			dragon_band_left = DRAGON_BAND_S
			if rc != null:
				rc.slow_motion(DRAGON_SLOW_SCALE, DRAGON_SLOW_S)
			dragon_shake_in = DRAGON_SHAKE_DELAY
			vibrate(30)
		Events.DRAGON_WAVE:
			_hitstop(HITSTOP_DRAGON_LAND)
			shake(DRAGON_LAND_SHAKE, DRAGON_LAND_SHAKE_S)
			vibrate(DRAGON_LAND_VIBRATE_MS)
		Events.PROP_EXPLODED:
			_hitstop(HITSTOP_CRIT)
			shake_level(Level.VUA)
		"iron_hit":
			# Khối Sắt Nung trúng miệng Ngư Tinh (240 + Choáng 4 s): khựng như "Cú Đáp Rồng" + rung mức trùm ngắn. Không rung máy
			# (02 §12 chỉ cho 3 mức rung máy).
			_hitstop(HITSTOP_DRAGON_LAND)
			shake_level(Level.TRUM, 0.25)


## Độ đậm màn tối Hóa Rồng 0..1: 1 suốt DRAGON_DARK_HOLD đầu, rồi nhạt tuyến tính về 0 (HUD nhân DRAGON_DARK).
func dark_alpha() -> float:
	if dark_left <= 0.0:
		return 0.0
	return clampf(dark_left / DRAGON_DARK_FADE, 0.0, 1.0)


## Mỗi khung. `hp_ratio` = máu / máu tối đa người chơi (âm = không vẽ cận chết, vd. đã chết hoặc đang Hóa Rồng).
func update(delta: float, hp_ratio: float = 1.0) -> void:
	red_edge_left = maxf(0.0, red_edge_left - delta)
	dragon_hit_cd = maxf(0.0, dragon_hit_cd - delta)
	dark_left = maxf(0.0, dark_left - delta)
	if dragon_shake_in >= 0.0:
		dragon_shake_in -= delta
		if dragon_shake_in < 0.0:
			shake_level(Level.VUA, 0.15)
	dragon_band_left = maxf(0.0, dragon_band_left - delta)
	white_left = maxf(0.0, white_left - delta)
	var target := 0.0
	if hp_ratio >= 0.0 and hp_ratio <= NEAR_DEATH_RATIO:
		target = 1.0 - 0.5 * (hp_ratio / NEAR_DEATH_RATIO)   # 25% → 0,5; gần 0 → 1
	near_death_k = move_toward(near_death_k, target, delta * 3.0)
	if _shake_left > 0.0:
		_shake_left = maxf(0.0, _shake_left - delta)
		var k := _shake_left / maxf(_shake_total, 0.001)
		var a := _shake_amp * k
		offset = Vector2(_rng.randf_range(-a, a), _rng.randf_range(-a, a))
		if _shake_left <= 0.0:
			_shake_amp = 0.0
			offset = Vector2.ZERO
	else:
		offset = Vector2.ZERO
