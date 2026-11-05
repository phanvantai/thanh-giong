class_name SkillEffects
extends RefCounted
## Hiệu ứng kỹ năng, Song Kỹ, Thần khí và đặc tính vũ khí (luồng C; docs/02 §6, §7.2, §7.4, §7.5, §11). World tự nạp file này
## (`World.SKILL_EFFECTS_PATH`) và gọi các móc (docs/API.md §1). Thuần: không Node, không RNG riêng — ngẫu nhiên duy nhất (Thủy Độn,
## Rễ Trói) rút trên `w.rng.combat`.
## Số liệu đọc từ `assets/data/ky_nang.json › tham_so` (mảng = giá trị theo số chồng, phần tử i cho lần chồng i + 1), `assets/data/song_ky.json › tham_so`,
## `assets/data/than_khi.json › tham_so`, `assets/data/vu_khi.json › cap3 / cap5`. Kỹ năng thiếu khóa thì dùng số tài liệu; **Thần khí có `tham_so` rỗng
## thì không làm gì** (relics.gd: "chưa có hiệu ứng thì chỉ hiện tên" — test lõi của luồng A dùng Thần khí giả `tham_so {}`).
##
## M2 (docs/08 §1): đủ 30 kỹ năng + 5 Song Kỹ + 5 Thần khí + Lao Đồng / Nỏ Đồng đủ cấp. **Mặt Trống** là của luồng A (`MetaEffects`,
## áp vào `stats` TRƯỚC `modify_stats` ở đây); file này chỉ đọc `stats.twin_mult` (Ngũ Hành Tương Sinh ×1,25 cho Song Kỹ) và dùng
## `MetaEffects.start_hp_max` cho "máu gốc + Mặt Trống" của Máu Cây.
##
## Trạng thái riêng (hẹn giờ, hộ vệ, khiên, vùng, loạt Liên Xạ chờ) **chỉ sống trong một phòng**: đặt lại ở `on_room_start` (bản lưu đầu
## phòng không cần chứa nó — Khiên Đất đầy lại mỗi phòng); có trong `hash_parts`. Đòn chính đếm bằng `player.shots_fired`.
##
## Cờ đạn ta riêng của luồng C (bit trong `BulletManager.flags`, không trùng F_NEAR/F_NEAR_DONE/F_HOMING/F_BOUNCE của lõi):
##   F_XUYEN_GIAP — tia của người có Xuyên Giáp (AI khiên Yêu Binh đọc `flags` trong `blocks_bullet`; vỏ Cua Đá: `world.skills.has("kim_xuyen_giap")`)
##   F_SAT_NUNG   — tia sắt nung (kỹ năng Sắt Nung, mỗi đòn chính thứ 4) — KHÁC "Khối Sắt Nung" ném từ lò rèn của Ngư Tinh (luồng B)
##   F_LIEN_XA    — tia của loạt Liên Xạ (chỉ để phân biệt khi gỡ lỗi / view)
##   F_MANH       — mảnh đồng của Giáp Đồng Đông Sơn: không gây trạng thái "trúng gây ..." (không phải đòn vũ khí, 02 §11)
##
## Cho view (luồng F): `visuals(w) -> Array[Dictionary]` — hộ vệ, khiên và vùng đang có: {id, pos, ...} (xem hàm).

const F_XUYEN_GIAP := 1 << 5
const F_SAT_NUNG := 1 << 6
const F_LIEN_XA := 1 << 7
const F_MANH := 1 << 8

const SRC_BULLET := "dan"

# --- Trạng thái trong phòng (đặt lại ở on_room_start) ---
var _t: int = 0                        # số bước kể từ đầu phòng (pha quỹ đạo hộ vệ, hẹn giờ)
var _lien_xa: Array = []               # loạt chờ bắn: [{at: bước, shots: Array[Dictionary]}]
var _snake_cd: Dictionary = {}         # "<rắn>:<uid>" → bước được chạm lại (Rắn Nước, mỗi quái 1 lần / 0,4 s mỗi rắn)
var _birds: Array = []                 # Chim Lạc Lửa: [{pos, mode (0 bay quanh / 1 lao / 2 về), target, cd, t}]
var _vortices: Array = []              # Nước Xoáy: [{pos, left, tick}]
var _drum_cd: int = -1                 # Trống Đồng: số bước tới sóng kế (-1 = chưa có)
var _blasts: Array = []                # vùng nổ vừa xảy ra (chỉ cho view, không vào băm): [{id, pos, radius, left}]
var _shield_ready: bool = false        # Khiên Đất đang có
var _shield_cd: int = 0                # Khiên Đất: số bước tới lúc hồi
var _rung_cd: int = 0                  # Rung Đất: nội nghỉ còn lại (bước)
var _lava: Array = []                  # Dung Nham: [{pos, left, tick}]
var _lava_cd: int = 0                  # Dung Nham: số bước tới vũng kế
var _rain_cd: int = 0                  # Mưa Bạc: số bước tới loạt kế
var _gong_cd: int = 0                  # Chiêng Đồng: số bước tới tiếng chiêng kế
var _mangrove_cd: Dictionary = {}      # Rừng Ngập Mặn: uid → bước được Trói lại
var _sap_healed: int = 0               # Hút Nhựa: máu đã hồi trong phòng (trần 15%)
var _shard_next: int = 0               # Giáp Đồng: bước sớm nhất được tỏa mảnh lần kế
var _rains: Array = []                 # mũi Mưa Bạc vừa rơi (chỉ cho view, không vào băm): [{pos, left}]


# =====================================================================================================
# Tham số
# =====================================================================================================

static func params(w: World, id: String) -> Dictionary:
	var row: Dictionary = w.rules.skills.get(id, w.rules.twins.get(id, {}))
	var tp: Variant = row.get("tham_so", {})
	return tp if tp is Dictionary else {}


## Giá trị tham số theo số chồng `n` (≥ 1): mảng → phần tử n − 1 (kẹp cuối), số → chính nó.
static func pv(tp: Dictionary, key: String, n: int, default_value: Variant) -> float:
	var v: Variant = tp.get(key, default_value)
	if v is Array:
		var a: Array = v
		if a.is_empty():
			return float(default_value) if not (default_value is Array) else 0.0
		return float(a[clampi(n - 1, 0, a.size() - 1)])
	return float(v)


static func _n(w: World, id: String) -> int:
	return w.skills.count(id)


static func _relic_params(w: World, id: String) -> Dictionary:
	return Relics.params(w.rules, id) if w.has_relic(id) else {}


## Hệ số Song Kỹ: Mặt Trống Ngũ Hành Tương Sinh ×1,25 — sát thương, phần trăm hiệu ứng, thời gian hiệu lực (02 §11). `stats.twin_mult`
## do MetaEffects (luồng A) đặt; `s` = bảng chỉ số đang dựng (trong modify_stats), rỗng = `player.stats`.
static func twin_mult(w: World, s: Dictionary = {}) -> float:
	var src: Dictionary = s if not s.is_empty() else (w.player.stats if w.player != null else {})
	return maxf(0.0, float(src.get("twin_mult", 1.0)))


static func _fighting(w: World) -> bool:
	return w.has_live_enemies() and not w.room.cleared


# =====================================================================================================
# Chỉ số (gọi lại sau mỗi lần lấy kỹ năng / nhận Thần khí / đầu lượt / tải lại)
# =====================================================================================================

func modify_stats(w: World, s: Dictionary) -> void:
	# Vũ khí: đặc tính cấp 3 / cấp 5 (02 §6). Lao Đồng: cấp 3 xuyên 2; cấp 5 đòn chí mạng +50%. Nỏ Đồng: cấp 3 +5% chí mạng
	# (cấp 5 "mỗi đòn thứ 3 hai tên" ở on_fire).
	var wrow: Dictionary = w.rules.weapons.get(w.state.weapon_id, {})
	var lvl := int(s.get("weapon_level", 1))
	if lvl >= 3:
		_weapon_trait(s, wrow.get("cap3", {}))
	if lvl >= 5:
		_weapon_trait(s, wrow.get("cap5", {}))
	# Σ%công (02 §11): Hỏa Khí (Mặt Trống Mũi Đồng / Lưỡi Rìu / Long Huyết: MetaEffects, cộng sẵn vào atk_pct).
	var n := _n(w, "hoa_hoa_khi")
	if n > 0:
		s["atk_pct"] = float(s["atk_pct"]) + float(n) * pv(params(w, "hoa_hoa_khi"), "cong", n, 0.12)
	# Tốc Đánh: +15% mỗi lần (tốc_đánh = 1,2 × W_tốc × (1 + Σ%)).
	n = _n(w, "tr_toc_danh")
	if n > 0:
		s["attack_speed"] = float(s["attack_speed"]) * (1.0 + float(n) * pv(params(w, "tr_toc_danh"), "toc_danh", n, 0.15))
	# Σ%tốc_chạy của luồng C: Bước Nhanh +15% mỗi lần + Lông Chim Lạc 15% (cộng chung, 02 §11).
	n = _n(w, "tr_buoc_nhanh")
	var mv_pct := 0.0
	if n > 0:
		mv_pct += float(n) * pv(params(w, "tr_buoc_nhanh"), "toc_chay", n, 0.15)
	var lc := _relic_params(w, "tk_long_chim_lac")
	if not lc.is_empty():
		mv_pct += float(lc.get("toc_chay", 0.0))
	if mv_pct != 0.0:
		s["move_speed"] = float(s["move_speed"]) * (1.0 + mv_pct)
	# Chí Mạng: +10% tỉ lệ, +25% sát thương chí mạng mỗi lần.
	n = _n(w, "tr_chi_mang")
	if n > 0:
		var tp := params(w, "tr_chi_mang")
		s["crit_chance"] = float(s["crit_chance"]) + float(n) * pv(tp, "ti_le", n, 0.1)
		s["crit_bonus"] = float(s["crit_bonus"]) + float(n) * pv(tp, "st", n, 0.25)
	# Σ%nhanh Long Khí: Hơi Rồng 40%/lần, Lông Chim Lạc 50%. Hóa Rồng +0,5 s mỗi Hơi Rồng (lõi không tự cộng — API.md §1).
	# 1.1: `dragon_steps` / `lk_mult` là khóa CHUNG của tuyệt chiêu — Âu Cơ (LongKhi.apply_tien_stats) đệm thời gian Áo Lông Tiên và Tiên Khí
	# vào cùng khóa, nên Hơi Rồng / Lông Chim Lạc / Vảy Rồng Mẹ áp nguyên cho Áo Lông Tiên. Trạng thái đọc qua cờ chung `player.is_ultimate()`.
	n = _n(w, "tr_hoi_rong")
	if n > 0:
		var tp := params(w, "tr_hoi_rong")
		s["lk_mult"] = float(s["lk_mult"]) + float(n) * pv(tp, "nhanh", n, 0.4)
		s["dragon_steps"] = int(s["dragon_steps"]) + n * World.steps(pv(tp, "them_giay", n, 0.5))
	if not lc.is_empty():
		s["lk_mult"] = float(s["lk_mult"]) + float(lc.get("nhanh", 0.0))
	# Σ%giảm (trần 60% ở lõi): Da Đồng 8%/lần, Vảy Rồng Mẹ 20%, Giáp Đồng Đông Sơn 10% (Vảy Cứng: MetaEffects).
	var red := 0.0
	n = _n(w, "tho_da_dong")
	if n > 0:
		red += float(n) * pv(params(w, "tho_da_dong"), "giam", n, 0.08)
	var vr := _relic_params(w, "tk_vay_rong")
	if not vr.is_empty():
		red += float(vr.get("giam", 0.0))
	if _n(w, "sk_tho_kim") > 0:
		red += float(params(w, "sk_tho_kim").get("giam", 0.1)) * twin_mult(w, s)
	s["reduce_pct"] = float(s["reduce_pct"]) + red
	# Vỏ sò: Ngọc Biển Đông +20% (Lưới Chài: MetaEffects).
	var nb := _relic_params(w, "tk_ngoc_bien")
	if not nb.is_empty():
		s["shell_pct"] = float(s.get("shell_pct", 0.0)) + float(nb.get("vo_so", 0.0))


## Đặc tính cấp của vũ khí: `xuyen` (đặt số xuyên), `chi_mang` (+tỉ lệ), `chi_mang_them_st` (+sát thương chí mạng của đòn vũ khí —
## `stats.crit_bonus_weapon`), `tam_them` (M3).
static func _weapon_trait(s: Dictionary, tr: Variant) -> void:
	if not (tr is Dictionary):
		return
	var d: Dictionary = tr
	if d.has("xuyen"):
		s["bullet_pierce"] = maxi(int(s["bullet_pierce"]), int(d["xuyen"]))
	if d.has("chi_mang"):
		s["crit_chance"] = float(s["crit_chance"]) + float(d["chi_mang"])
	if d.has("chi_mang_them_st"):
		# Chỉ đòn vũ khí (02 §6 "đòn chí mạng +50%"): khóa riêng của lõi, không áp hộ vệ / Mưa Bạc / mảnh đồng.
		s["crit_bonus_weapon"] = float(s.get("crit_bonus_weapon", 0.0)) + float(d["chi_mang_them_st"])


# =====================================================================================================
# Nhận kỹ năng / Thần khí
# =====================================================================================================

## Kỹ năng có hiệu ứng tức thời: Máu Cây (+20% của máu gốc + Mặt Trống Thân Rồng / Núi Thân, hồi đúng lượng đó), Núi Vững (+40 máu tối đa, hồi 40).
func on_pick(w: World, id: String) -> void:
	match id:
		"moc_mau_cay":
			var base := float(MetaEffects.start_hp_max(w.rules, w.state, int(w.char_p("mau_toi_da", 100.0))))   # 1.1: máu gốc của nhân vật
			var add := roundi(base * pv(params(w, id), "mau_toi_da", _n(w, id), 0.2))
			_raise_hp(w, add)
		"tho_nui_vung":
			_raise_hp(w, int(pv(params(w, id), "mau", _n(w, id), 40)))
		"tho_khien_dat":
			if not _shield_ready and _shield_cd <= 0:
				_shield_ready = true


static func _raise_hp(w: World, add: int) -> void:
	if add <= 0:
		return
	w.player.hp_max += add
	w.heal_from_skill(add)


func on_relic(w: World, id: String) -> void:
	if id == "tk_vay_rong":
		var tp := _relic_params(w, id)
		_raise_hp(w, int(tp.get("mau_toi_da", 0)))   # "+20 máu tối đa" — phần máu mới đầy luôn (như Núi Vững "và hồi 40")


# =====================================================================================================
# Phòng
# =====================================================================================================

func on_room_start(w: World) -> void:
	_t = 0
	_lien_xa.clear()
	_snake_cd.clear()
	_vortices.clear()
	_blasts.clear()
	_birds.clear()
	_lava.clear()
	_rains.clear()
	_mangrove_cd.clear()
	_sap_healed = 0
	_shard_next = 0
	_rung_cd = 0
	var nb := mini(_n(w, "hoa_chim_lac"), 2)
	if nb > 0:
		var nhip := World.steps(pv(params(w, "hoa_chim_lac"), "nhip", nb, 1.6))
		for i in nb:
			# Chim thứ hai lệch nửa nhịp để hai cú lao không trùng nhau.
			_birds.append({"pos": w.player.pos, "mode": 0, "target": 0, "cd": nhip / 2 + i * (nhip / 2), "t": 0})
	var td := _relic_params(w, "tk_trong_dong")
	_drum_cd = World.steps(float(td.get("nhip", 6.0))) if not td.is_empty() else -1
	_shield_ready = _n(w, "tho_khien_dat") > 0
	_shield_cd = 0
	_lava_cd = World.steps(float(params(w, "sk_hoa_tho").get("nhip", 5.0)))
	_rain_cd = World.steps(float(params(w, "sk_kim_thuy").get("nhip", 4.0)))
	var cd := _relic_params(w, "tk_chieng_dong")
	_gong_cd = World.steps(float(cd.get("nhip", 10.0))) if not cd.is_empty() else 0
	if not cd.is_empty():
		_gong_room_start(w, cd)


## Chiêng Đồng vào phòng: mọi quái (đợt 1) Choáng 1,5 s; trùm: Chậm 25% 1,5 s.
func _gong_room_start(w: World, cd: Dictionary) -> void:
	var any := false
	for e in w.enemies:
		if not e.alive:
			continue
		any = true
		if e.boss:
			Status.apply_slow(w, e, float(cd.get("trum_cham", 0.25)), float(cd.get("trum_cham_giay", 1.5)))
		else:
			Status.apply_stun(w, e, float(cd.get("choang_vao_phong", 1.5)))
	if any:
		w.push_event(Events.SKILL_PROC, {"id": "tk_chieng_dong", "pos": w.player.pos})


func on_room_clear(w: World) -> void:
	_lien_xa.clear()
	_vortices.clear()
	_lava.clear()
	var hp_max := float(w.player.hp_max)
	var heal := 0
	var n := _n(w, "moc_hoi_xuan")
	if n > 0:
		heal += roundi(hp_max * float(n) * pv(params(w, "moc_hoi_xuan"), "hoi", n, 0.06))
	if w.room.room_type in ["chien_dau", "tinh_anh"]:
		var nb := _relic_params(w, "tk_ngoc_bien")
		if not nb.is_empty():
			heal += roundi(hp_max * float(nb.get("hoi", 0.08)))
	if heal > 0 and w.player.state != Player.State.DEAD:
		w.heal_from_skill(heal)


# =====================================================================================================
# Đòn chính
# =====================================================================================================

## Dựng lại loạt đạn của một đòn chính (02 §7.2 Kim, §11 K): Đa Tia (song song, ×0,65^n mọi tia), Bắn Chéo (±30°/±60°, ×0,7),
## Bắn Ngược (sau lưng, ×1,2), Xuyên Giáp, Nảy Tường, Sắt Nung (đòn thứ 4: ×2,5 + Cháy), Nỏ Đồng cấp 5 (đòn thứ 3: mỗi tia 2 tên song song);
## Liên Xạ xếp loạt thêm (×0,25) sau 0,12 s mỗi lần chồng.
func on_fire(w: World, volley: Array[Dictionary]) -> void:
	if volley.is_empty():
		return
	var base: Dictionary = volley[0]
	var dir: Vector2 = base.get("dir", w.player.facing)
	var k0: float = float(base.get("k", 1.0))
	var out: Array[Dictionary] = []
	# Đa Tia
	var n_da := _n(w, "kim_da_tia")
	var tp_da := params(w, "kim_da_tia")
	var k_all := k0 * pow(pv(tp_da, "he_so_st", n_da, 0.65), n_da) if n_da > 0 else k0
	var rays := 1 + n_da * int(pv(tp_da, "them_tia", n_da, 1))
	var gap := pv(tp_da, "khoang_cach", n_da, 6.0)
	var perp := dir.orthogonal()
	for i in rays:
		var off := perp * ((float(i) - float(rays - 1) * 0.5) * gap)
		out.append({"dir": dir, "k": k_all, "offset": off})
	# Bắn Chéo: lần 1 ±30°, lần 2 thêm ±60°; tia chéo 70%.
	var n_ch := _n(w, "kim_ban_cheo")
	if n_ch > 0:
		var tp := params(w, "kim_ban_cheo")
		var angles: Array = tp.get("goc", [30, 60])
		var kc := k_all * float(tp.get("he_so_st", 0.7))
		for j in mini(n_ch, angles.size()):
			var a := deg_to_rad(float(angles[j]))
			out.append({"dir": dir.rotated(a), "k": kc, "offset": Vector2.ZERO})
			out.append({"dir": dir.rotated(-a), "k": kc, "offset": Vector2.ZERO})
	# Bắn Ngược: +1 tia sau lưng, 120%.
	if _n(w, "kim_ban_nguoc") > 0:
		out.append({"dir": -dir, "k": k_all * float(params(w, "kim_ban_nguoc").get("he_so_st", 1.2)), "offset": Vector2.ZERO})
	# Nỏ Đồng cấp 5 (02 §6): mỗi đòn chính thứ `moi` — mỗi tia thành `tia_song_song` tên song song.
	var wrow: Dictionary = w.rules.weapons.get(w.state.weapon_id, {})
	var c5: Variant = wrow.get("cap5", {})
	if c5 is Dictionary and (c5 as Dictionary).has("moi") and int(w.player.stats.get("weapon_level", 1)) >= 5:
		var every5 := maxi(1, int((c5 as Dictionary)["moi"]))
		if (w.player.shots_fired + 1) % every5 == 0:
			var copies := maxi(1, int((c5 as Dictionary).get("tia_song_song", 2)))
			var sp := float((c5 as Dictionary).get("khoang_cach", 5.0))
			var doubled: Array[Dictionary] = []
			for shot in out:
				var sd: Vector2 = shot["dir"]
				var side := sd.orthogonal()
				for c in copies:
					var cs: Dictionary = shot.duplicate()
					cs["offset"] = (shot["offset"] as Vector2) + side * ((float(c) - float(copies - 1) * 0.5) * sp)
					doubled.append(cs)
			out = doubled
	# Thuộc tính chung của mọi tia.
	var extra := {}
	var flags := int(base.get("flags", 0))
	if _n(w, "kim_xuyen_giap") > 0:
		var tp := params(w, "kim_xuyen_giap")
		extra["pierce"] = int(tp.get("xuyen", 99))
		extra["pierce_k"] = float(tp.get("he_so_moi_lan", 0.7))
		extra["pierce_min"] = float(tp.get("toi_thieu", 0.4))
		flags |= F_XUYEN_GIAP
	var n_nt := _n(w, "thuy_nay_tuong")
	if n_nt > 0:
		var tp := params(w, "thuy_nay_tuong")
		extra["bounce"] = int(pv(tp, "so_lan", n_nt, 2 if n_nt == 1 else 3))
		extra["bounce_k"] = pv(tp, "he_so_moi_lan", n_nt, 1.0)
	var hot := false
	if _n(w, "hoa_sat_nung") > 0:
		var every := maxi(1, int(params(w, "hoa_sat_nung").get("moi", 4)))
		hot = (w.player.shots_fired + 1) % every == 0   # shots_fired tăng sau khi đòn này bắn xong
	var hot_k := float(params(w, "hoa_sat_nung").get("he_so_st", 2.5)) if hot else 1.0
	for shot in out:
		shot.merge(extra, true)
		shot["k"] = float(shot["k"]) * hot_k
		shot["flags"] = flags | (F_SAT_NUNG if hot else 0)
	if hot:
		w.push_event(Events.SKILL_PROC, {"id": "hoa_sat_nung", "pos": w.player.pos})
	volley.clear()
	volley.append_array(out)
	# Liên Xạ: mỗi lần chồng một loạt y hệt (bỏ sắt nung — sắt nung là một cú ném), 25% sát thương, cách nhau 0,12 s.
	var n_lx := _n(w, "kim_lien_xa")
	if n_lx > 0:
		var tp := params(w, "kim_lien_xa")
		var delay := pv(tp, "tre", n_lx, 0.12)
		var klx := pv(tp, "he_so_st", n_lx, 0.25)
		for j in n_lx:
			var shots: Array[Dictionary] = []
			for shot in out:
				var c: Dictionary = shot.duplicate()
				c["k"] = float(c["k"]) / hot_k * klx
				c["flags"] = (int(c["flags"]) & ~F_SAT_NUNG) | F_LIEN_XA
				shots.append(c)
			_lien_xa.append({"at": _t + maxi(1, World.steps(delay * float(j + 1))), "shots": shots})


# =====================================================================================================
# Trúng / hạ quái
# =====================================================================================================

func on_hit(w: World, hit: Damage.Hit, e: Enemy) -> void:
	if hit == null or e == null:
		return
	var src := hit.source
	# Trảm Yêu: quái thường còn dưới 15% máu sau đòn trúng thì chết ngay (không tính Cháy/Độc — "đòn trúng").
	if _n(w, "tr_tram_yeu") > 0 and not Status.is_dot(src) and not e.boss and e.alive and e.hp > 0.0:
		if e.hp < e.hp_max * float(params(w, "tr_tram_yeu").get("nguong", 0.15)):
			w.kill_enemy(e)
			return
	if not e.alive or e.hp <= 0.0:
		return
	# Rừng Ngập Mặn (Thủy sinh Mộc): quái ĐANG Chậm (trước đòn này) mà trúng đòn (không tính Cháy/Độc/vùng của chính nó) → Trói 0,5 s,
	# mỗi quái nội nghỉ 2,5 s (riêng, không dùng nội nghỉ 3 s của Rễ Trói); trùm ≤ 0,3 s.
	if _n(w, "sk_thuy_moc") > 0 and not Status.is_dot(src) and e.slow_steps > 0:
		_mangrove_root(w, e)
	if src != SRC_BULLET or (hit.flags & F_MANH) != 0:
		return   # trạng thái "trúng gây ..." chỉ theo tia vũ khí; đòn kết liễu không gây (Lửa Lan chỉ nổ quái đã Cháy từ trước)
	var n := _n(w, "thuy_song_cham")
	if n > 0:
		var tp := params(w, "thuy_song_cham")
		Status.apply_slow(w, e, pv(tp, "cham", n, 0.2 if n == 1 else 0.35), pv(tp, "giay", n, 1.5))
	n = _n(w, "hoa_lua_thieu")
	if n > 0:
		var tp := params(w, "hoa_lua_thieu")
		Status.apply_burn(w, e, pv(tp, "he_so", n, 0.24 if n == 1 else 0.34), pv(tp, "giay", n, 2.0))
	n = _n(w, "moc_gai_doc")
	if n > 0:
		var tp := params(w, "moc_gai_doc")
		Status.apply_poison(w, e, pv(tp, "he_so", n, 0.2 if n == 1 else 0.3), pv(tp, "giay", n, 3.0))
	if _n(w, "sk_moc_hoa") > 0:
		var tp := params(w, "sk_moc_hoa")
		var m := twin_mult(w)
		Status.apply_burn(w, e, float(tp.get("chay_he_so", 0.1)) * m, float(tp.get("chay_giay", 2.0)) * m)
		Status.apply_poison(w, e, float(tp.get("doc_he_so", 0.1)) * m, float(tp.get("doc_giay", 3.0)) * m)
	if _n(w, "moc_re_troi") > 0 and e.alive:
		var tp := params(w, "moc_re_troi")
		if w.rng.combat.randf() < float(tp.get("ti_le", 0.1)):
			Status.apply_root(w, e, float(tp.get("giay_trum", 0.3)) if e.boss else float(tp.get("giay", 1.0)))
	if _n(w, "hoa_sat_nung") > 0:
		# Cờ viên từ lõi (`Damage.Hit.flags`: World.damage_enemy luôn đặt cho đạn ta). Không quét lại mảng đạn theo vị trí.
		if (hit.flags & F_SAT_NUNG) != 0:
			var tp := params(w, "hoa_sat_nung")
			Status.apply_burn(w, e, float(tp.get("chay_he_so", 0.18)), float(tp.get("chay_giay", 2.0)))


func _mangrove_root(w: World, e: Enemy) -> void:
	if int(_mangrove_cd.get(e.uid, -1)) > _t:
		return
	var tp := params(w, "sk_thuy_moc")
	var m := twin_mult(w)
	var secs := float(tp.get("troi_giay", 0.5)) * m
	if e.boss:
		secs = minf(secs, w.rules.b("trang_thai/troi_trum_toi_da", 0.3))
	e.root_steps = maxi(e.root_steps, World.steps(secs))
	_mangrove_cd[e.uid] = _t + World.steps(float(tp.get("noi_nghi", 2.5)))
	w.push_event(Events.STATUS_APPLIED, {"uid": e.uid, "status": Status.ROOT, "seconds": secs})


func on_kill(w: World, e: Enemy) -> void:
	if _n(w, "thuy_nuoc_xoay") > 0:
		var tp := params(w, "thuy_nuoc_xoay")
		_vortices.append({"pos": e.pos, "left": World.steps(float(tp.get("giay", 1.5))), "tick": World.steps(float(tp.get("nhip", 0.5)))})
		w.push_event(Events.SKILL_PROC, {"id": "thuy_nuoc_xoay", "pos": e.pos})
	if _n(w, "hoa_lua_lan") > 0 and e.burn_steps > 0:
		var tp := params(w, "hoa_lua_lan")
		var r := float(tp.get("ban_kinh", 24.0))
		var coef := e.burn_coef
		w.push_event(Events.SKILL_PROC, {"id": "hoa_lua_lan", "pos": e.pos, "radius": r})
		_blasts.append({"id": "hoa_lua_lan", "pos": e.pos, "radius": r, "left": 12})
		for o in w.enemies:
			if o == e or not o.is_targetable():
				continue
			var part := o.overlap(e.pos, r)
			if part < 0:
				continue
			var h := w.damage_enemy_other(o, float(tp.get("he_so", 0.8)), true, "hoa_lua_lan", o.part_pos(part), part)
			if h != null and o.alive:
				Status.apply_burn(w, o, coef, float(tp.get("chay_giay", 2.0)))
	# Đuốc Rừng: quái đang Cháy/Độc chết thì lây cả hai sang quái trong 32 px.
	if _n(w, "sk_moc_hoa") > 0 and (e.burn_steps > 0 or e.poison_steps > 0):
		var tp := params(w, "sk_moc_hoa")
		var m := twin_mult(w)
		var r := float(tp.get("lay_ban_kinh", 32.0))
		var bc := maxf(e.burn_coef, float(tp.get("chay_he_so", 0.1)) * m)
		var pc := maxf(e.poison_coef, float(tp.get("doc_he_so", 0.1)) * m)
		var spread := false
		for o in w.enemies:
			if o == e or not o.is_targetable() or o.overlap(e.pos, r) < 0:
				continue
			Status.apply_burn(w, o, bc, float(tp.get("chay_giay", 2.0)) * m)
			Status.apply_poison(w, o, pc, float(tp.get("doc_giay", 3.0)) * m)
			spread = true
		if spread:
			w.push_event(Events.SKILL_PROC, {"id": "sk_moc_hoa", "pos": e.pos, "radius": r})
	# Hút Nhựa: hạ quái (không tính trùm) hồi 1,5% (2,5%) máu tối đa; mỗi phòng tối đa 15%.
	var n := _n(w, "moc_hut_nhua")
	if n > 0 and not e.boss and w.player.state != Player.State.DEAD:
		var tp := params(w, "moc_hut_nhua")
		var cap := roundi(float(w.player.hp_max) * float(tp.get("tran_phong", 0.15))) - _sap_healed
		var amt := mini(cap, roundi(float(w.player.hp_max) * pv(tp, "hoi", n, 0.015)))
		if amt > 0:
			_sap_healed += amt
			w.heal_from_skill(amt)


# =====================================================================================================
# Người chơi nhận đòn
# =====================================================================================================

## Thứ tự 02 §11: khiên (Khiên Đất; Trống Hộ Mệnh của Mặt Trống ở lõi) chặn trọn đòn → né (Thủy Độn) → Rùa Che (lõi) → công thức.
## Giáp Đồng Đông Sơn tỏa mảnh khi trúng đòn hoặc Khiên Đất chặn (Thủy Độn né thì không).
func on_damaged(w: World, hit: Damage.Hit) -> void:
	if not hit.blocked and _shield_ready and _n(w, "tho_khien_dat") > 0:
		var n := _n(w, "tho_khien_dat")
		_shield_ready = false
		_shield_cd = World.steps(pv(params(w, "tho_khien_dat"), "hoi", n, 12.0 if n == 1 else 8.0))
		hit.blocked = true
		w.push_event(Events.SKILL_PROC, {"id": "tho_khien_dat", "pos": w.player.pos, "state": "vo"})
	var n_ne := _n(w, "thuy_ne_don")
	if n_ne > 0 and not hit.blocked:
		var chance := pv(params(w, "thuy_ne_don"), "ti_le", n_ne, 0.22 if n_ne == 1 else 0.35)
		if w.rng.combat.randf() < chance:
			hit.dodged = true
	if _n(w, "sk_tho_kim") > 0 and (hit.blocked or not hit.dodged) and _t >= _shard_next:
		_fire_shards(w)


## Giáp Đồng Đông Sơn: 8 mảnh đồng tỏa tròn quanh người chơi, mỗi mảnh 100% ATK (không nhân hệ số vũ khí, có chí mạng — 02 §11).
func _fire_shards(w: World) -> void:
	var tp := params(w, "sk_tho_kim")
	var m := twin_mult(w)
	var cnt := maxi(1, int(tp.get("so_manh", 8)))
	var wd := maxf(0.0001, float(w.player.stats.get("w_dmg", 1.0)))
	var k := float(tp.get("he_so", 1.0)) * m / wd
	var shots: Array[Dictionary] = []
	var a0 := w.player.facing.angle()
	for i in cnt:
		shots.append({"dir": Vector2.RIGHT.rotated(a0 + TAU * float(i) / float(cnt)), "k": k, "pos": w.player.pos, "pierce": 0,
			"speed": float(tp.get("toc", 200.0)), "radius": 2.0, "flags": F_MANH})
	w.fire_extra_bullets(shots)
	_shard_next = _t + World.steps(float(tp.get("noi_nghi", 0.3)))
	w.push_event(Events.SKILL_PROC, {"id": "sk_tho_kim", "pos": w.player.pos})


## Σ% của M (02 §11): Trảm Yêu +12% lên trùm/trùm phụ dưới 30% máu; Rừng Ngập Mặn +25% lên mục tiêu đang Trói (Trảm Tinh: lõi,
## `stats.boss_dmg_pct`).
func target_bonus(w: World, e: Enemy, _source: String) -> float:
	var m := 0.0
	if e.boss:
		if _n(w, "tr_tram_yeu") > 0:
			var tp := params(w, "tr_tram_yeu")
			if e.hp < e.hp_max * float(tp.get("nguong_trum", 0.3)):
				m += float(tp.get("them_trum", 0.12))
	if _n(w, "sk_thuy_moc") > 0 and e.is_rooted():
		m += float(params(w, "sk_thuy_moc").get("them_st", 0.25)) * twin_mult(w)
	return m


## T cho Cháy/Độc (02 §11): Đuốc Rừng ×2 (Ngũ Hành ×2,5) khi mục tiêu vừa Cháy vừa Độc.
func dot_mult(w: World, e: Enemy, _source: String) -> float:
	if _n(w, "sk_moc_hoa") > 0 and e.burn_steps > 0 and e.poison_steps > 0:
		return float(params(w, "sk_moc_hoa").get("nhan_dot", 2.0)) * twin_mult(w)
	return 1.0


# =====================================================================================================
# Mỗi bước
# =====================================================================================================

func tick(w: World) -> void:
	_t += 1
	for i in range(_blasts.size() - 1, -1, -1):
		_blasts[i]["left"] = int(_blasts[i]["left"]) - 1
		if int(_blasts[i]["left"]) <= 0:
			_blasts.remove_at(i)
	for i in range(_rains.size() - 1, -1, -1):
		_rains[i]["left"] = int(_rains[i]["left"]) - 1
		if int(_rains[i]["left"]) <= 0:
			_rains.remove_at(i)
	var p := w.player
	if p.state == Player.State.DEAD:
		return
	var fighting := _fighting(w)
	_tick_lien_xa(w, fighting)
	if not fighting:
		_vortices.clear()
	if _n(w, "thuy_ran_nuoc") > 0 and fighting:
		_tick_snakes(w)
	if not _birds.is_empty():
		_tick_birds(w, fighting)
	if not _vortices.is_empty():
		_tick_vortices(w)
	if _drum_cd >= 0:
		_tick_drum(w, fighting)
	if _n(w, "tho_khien_dat") > 0 and not _shield_ready:
		_shield_cd -= 1
		if _shield_cd <= 0:
			_shield_ready = true
			w.push_event(Events.SKILL_PROC, {"id": "tho_khien_dat", "pos": p.pos, "state": "hoi"})
	if _n(w, "tho_rua_vang") > 0:
		_tick_turtles(w)
	if _n(w, "tho_rung_dat") > 0:
		_tick_quake(w, fighting)
	if _n(w, "sk_hoa_tho") > 0:
		_tick_lava_drop(w, fighting)
	if not _lava.is_empty():
		_tick_lava(w)
	if _n(w, "sk_kim_thuy") > 0:
		_tick_rain(w, fighting)
	if _gong_cd > 0:
		_tick_gong(w, fighting)


func _tick_lien_xa(w: World, fighting: bool) -> void:
	if _lien_xa.is_empty():
		return
	if not fighting or w.player.is_ultimate():
		_lien_xa.clear()
		return
	var i := 0
	while i < _lien_xa.size():
		var item: Dictionary = _lien_xa[i]
		if int(item["at"]) <= _t:
			var shots: Array[Dictionary] = item["shots"]
			w.fire_extra_bullets(shots)
			_lien_xa.remove_at(i)
		else:
			i += 1


## Vị trí rắn nước thứ `i` (0 / 1 đối xứng) ở bước trong phòng `t`.
func snake_pos(w: World, i: int, t: int = -1) -> Vector2:
	var tp := params(w, "thuy_ran_nuoc")
	var period := maxf(1.0, float(World.steps(float(tp.get("chu_ky", 1.6)))))
	var a := TAU * float(_t if t < 0 else t) / period + PI * float(i)
	return w.player.pos + Vector2.RIGHT.rotated(a) * float(tp.get("ban_kinh", 26.0))


func _tick_snakes(w: World) -> void:
	var n := mini(_n(w, "thuy_ran_nuoc"), 2)
	var tp := params(w, "thuy_ran_nuoc")
	var r := float(tp.get("ban_kinh_cham", 6.0))
	var coef := float(tp.get("he_so", 0.7))
	var cd := World.steps(float(tp.get("noi_nghi", 0.4)))
	for i in n:
		var sp := snake_pos(w, i)
		for e in w.enemies:
			if not e.is_targetable():
				continue
			var part := e.overlap(sp, r)
			if part < 0:
				continue
			var key := "%d:%d" % [i, e.uid]
			if int(_snake_cd.get(key, -1)) > _t:
				continue
			_snake_cd[key] = _t + cd
			w.damage_enemy_other(e, coef, true, "thuy_ran_nuoc", sp, part)


## Chim Lạc Lửa: bay quanh (bán kính 14 px), mỗi 1,6 s lao vào quái gần nhất trong 120 px: 50% ATK + Cháy.
func _tick_birds(w: World, fighting: bool) -> void:
	var tp := params(w, "hoa_chim_lac")
	var nb := _birds.size()
	var nhip := World.steps(pv(tp, "nhip", nb, 1.6))
	var reach := float(tp.get("tam", 120.0))
	var orbit_r := float(tp.get("ban_kinh_bay", 14.0))
	var spd := float(tp.get("toc_lao", 260.0)) * World.DT
	var p := w.player
	for i in nb:
		var b: Dictionary = _birds[i]
		var home := p.pos + Vector2.RIGHT.rotated(TAU * float(_t) / 72.0 + PI * float(i)) * orbit_r
		if int(b["cd"]) > 0:
			b["cd"] = int(b["cd"]) - 1
		match int(b["mode"]):
			0:
				b["pos"] = home
				if fighting and int(b["cd"]) <= 0:
					var tgt := _nearest_targetable(w, p.pos, reach)
					if tgt != null:
						b["mode"] = 1
						b["target"] = tgt.uid
						b["t"] = 0
						b["cd"] = nhip
			1:
				var tgt := w.find_enemy(int(b["target"]))
				b["t"] = int(b["t"]) + 1
				if tgt == null or not tgt.is_targetable() or int(b["t"]) > World.steps(1.0):
					b["mode"] = 2
				else:
					var aim := tgt.aim_point_from(w.grid, b["pos"])
					var bp: Vector2 = b["pos"]
					bp = bp.move_toward(aim, spd)
					b["pos"] = bp
					var part := tgt.overlap(bp, 3.0)
					if part >= 0:
						var h := w.damage_enemy_other(tgt, float(tp.get("he_so", 0.5)), true, "hoa_chim_lac", bp, part)
						if h != null and tgt.alive and tgt.hp > 0.0:
							Status.apply_burn(w, tgt, float(tp.get("chay_he_so", 0.18)), float(tp.get("chay_giay", 2.0)))
						b["mode"] = 2
			2:
				var bp: Vector2 = b["pos"]
				bp = bp.move_toward(home, spd)
				b["pos"] = bp
				if bp.distance_to(home) <= spd + 0.5:
					b["mode"] = 0
		_birds[i] = b


func _nearest_targetable(w: World, from: Vector2, reach: float) -> Enemy:
	var best: Enemy = null
	var best_d := reach * reach
	for e in w.enemies:
		if not e.is_targetable():
			continue
		var d := from.distance_squared_to(e.aim_point_from(w.grid, from))
		if d <= best_d:
			best_d = d
			best = e
	return best


## Nước Xoáy: hút quái trong 18 px về tâm 20 px/s, 30% ATK mỗi 0,5 s (không chí mạng), 1,5 s.
func _tick_vortices(w: World) -> void:
	var tp := params(w, "thuy_nuoc_xoay")
	var r := float(tp.get("ban_kinh", 18.0))
	var pull := float(tp.get("hut", 20.0)) * World.DT
	var nhip := World.steps(float(tp.get("nhip", 0.5)))
	var i := _vortices.size() - 1
	while i >= 0:
		var v: Dictionary = _vortices[i]
		var c: Vector2 = v["pos"]
		v["tick"] = int(v["tick"]) - 1
		var dmg := int(v["tick"]) <= 0
		if dmg:
			v["tick"] = nhip
		for e in w.enemies:
			if not e.is_targetable():
				continue
			var part := e.overlap(c, r)
			if part < 0:
				continue
			if not e.boss and e.chain == null:
				var d := c - e.pos
				if d.length() > 0.5:
					e.pos = w.grid.move_circle(e.pos, d.limit_length(pull), e.radius, e.flying)
			if dmg:
				w.damage_enemy_other(e, float(tp.get("he_so", 0.3)), false, "thuy_nuoc_xoay", c, part)
		v["left"] = int(v["left"]) - 1
		if int(v["left"]) <= 0:
			_vortices.remove_at(i)
		else:
			_vortices[i] = v
		i -= 1


## Trống Đồng: mỗi 6 s sóng âm bán kính 64 px quanh người chơi: 200% ATK, đẩy lùi 16 px, xóa đạn địch trong 32 px.
func _tick_drum(w: World, fighting: bool) -> void:
	var tp := _relic_params(w, "tk_trong_dong")
	if tp.is_empty():
		_drum_cd = -1
		return
	if not fighting:
		_drum_cd = World.steps(float(tp.get("nhip", 6.0)))
		return
	_drum_cd -= 1
	if _drum_cd > 0:
		return
	_drum_cd = World.steps(float(tp.get("nhip", 6.0)))
	var p := w.player
	var r := float(tp.get("ban_kinh", 64.0))
	var knock := float(tp.get("day_lui", 16.0))
	w.push_event(Events.SKILL_PROC, {"id": "tk_trong_dong", "pos": p.pos, "radius": r})
	_blasts.append({"id": "tk_trong_dong", "pos": p.pos, "radius": r, "left": 18})
	for e in w.enemies:
		if not e.is_targetable():
			continue
		var part := e.overlap(p.pos, r)
		if part < 0:
			continue
		w.damage_enemy_other(e, float(tp.get("he_so", 2.0)), true, "tk_trong_dong", e.part_pos(part), part)
		if e.alive and not e.boss and e.chain == null and knock > 0.0:
			var d := e.pos - p.pos
			e.pos = w.grid.move_circle(e.pos, (d.normalized() if d.length() > 0.01 else Vector2.UP) * knock, e.radius, e.flying)
	var clear_r := float(tp.get("xoa_dan", 32.0))
	if clear_r > 0.0:
		var eb := w.enemy_bullets
		var removed := 0
		for i in range(eb.count - 1, -1, -1):
			if eb.pos[i].distance_squared_to(p.pos) <= clear_r * clear_r:
				eb.remove_at(i)
				removed += 1
		if removed > 0:
			w.push_event(Events.BULLETS_CLEARED, {"side": "enemy", "count": removed, "reason": "tk_trong_dong"})


## Vị trí mai rùa thứ `i` (0 / 1 đối xứng): bán kính 18 px, 1 vòng / 2 s (Rùa Vàng).
func turtle_pos(w: World, i: int) -> Vector2:
	var tp := params(w, "tho_rua_vang")
	var period := maxf(1.0, float(World.steps(float(tp.get("chu_ky", 2.0)))))
	var a := TAU * float(_t) / period + PI * float(i)
	return w.player.pos + Vector2.RIGHT.rotated(a) * float(tp.get("ban_kinh", 18.0))


## Rùa Vàng: mai chặn đạn địch chạm vào (mai 8 × 8 px ≈ tròn bán kính 6 — `ban_kinh_chan`).
func _tick_turtles(w: World) -> void:
	var tp := params(w, "tho_rua_vang")
	var r := float(tp.get("ban_kinh_chan", 6.0))
	var eb := w.enemy_bullets
	if eb.count == 0:
		return
	for k in mini(_n(w, "tho_rua_vang"), 2):
		var sp := turtle_pos(w, k)
		for i in range(eb.count - 1, -1, -1):
			var rr := r + float(eb.radius[i])
			if eb.pos[i].distance_squared_to(sp) <= rr * rr:
				var at: Vector2 = eb.pos[i]
				eb.remove_at(i)
				w.push_event(Events.BULLET_BLOCKED, {"side": "enemy", "pos": at, "by": "tho_rua_vang"})


## Rung Đất: đứng yên liên tục 1,5 s → sóng đất bán kính 40 px: 100% ATK, Choáng quái thường 0,4 s; nội nghỉ 4 s.
## Có Dung Nham (Hỏa sinh Thổ): sóng cũng để lại vũng dung nham.
func _tick_quake(w: World, fighting: bool) -> void:
	if _rung_cd > 0:
		_rung_cd -= 1
	var p := w.player
	if not fighting or p.is_ultimate() or _rung_cd > 0:
		return
	var tp := params(w, "tho_rung_dat")
	if p.stand_steps < World.steps(float(tp.get("dung_yen", 1.5))):
		return
	_rung_cd = World.steps(float(tp.get("noi_nghi", 4.0)))
	var r := float(tp.get("ban_kinh", 40.0))
	w.push_event(Events.SKILL_PROC, {"id": "tho_rung_dat", "pos": p.pos, "radius": r})
	_blasts.append({"id": "tho_rung_dat", "pos": p.pos, "radius": r, "left": 15})
	for e in w.enemies:
		if not e.is_targetable():
			continue
		var part := e.overlap(p.pos, r)
		if part < 0:
			continue
		var h := w.damage_enemy_other(e, float(tp.get("he_so", 1.0)), true, "tho_rung_dat", e.part_pos(part), part)
		if h != null and e.alive and not e.boss:
			Status.apply_stun(w, e, float(tp.get("choang", 0.4)))
	if _n(w, "sk_hoa_tho") > 0:
		_add_lava(w, p.pos)


func _tick_lava_drop(w: World, fighting: bool) -> void:
	if not fighting:
		return
	_lava_cd -= 1
	if _lava_cd > 0:
		return
	_lava_cd = World.steps(float(params(w, "sk_hoa_tho").get("nhip", 5.0)))
	_add_lava(w, w.player.pos)


func _add_lava(w: World, at: Vector2) -> void:
	var tp := params(w, "sk_hoa_tho")
	var m := twin_mult(w)
	_lava.append({"pos": at, "left": World.steps(float(tp.get("giay", 3.0)) * m), "tick": 1})
	w.push_event(Events.SKILL_PROC, {"id": "sk_hoa_tho", "pos": at, "radius": float(tp.get("ban_kinh", 24.0))})


## Dung Nham: vũng bán kính 24 px, 40% ATK mỗi 0,5 s (vùng: không chí mạng) + Cháy.
func _tick_lava(w: World) -> void:
	var tp := params(w, "sk_hoa_tho")
	var m := twin_mult(w)
	var r := float(tp.get("ban_kinh", 24.0))
	var nhip := World.steps(float(tp.get("nhip_st", 0.5)))
	var i := _lava.size() - 1
	while i >= 0:
		var v: Dictionary = _lava[i]
		v["tick"] = int(v["tick"]) - 1
		if int(v["tick"]) <= 0:
			v["tick"] = nhip
			var c: Vector2 = v["pos"]
			for e in w.enemies:
				if not e.is_targetable():
					continue
				var part := e.overlap(c, r)
				if part < 0:
					continue
				var h := w.damage_enemy_other(e, float(tp.get("he_so", 0.4)) * m, false, "sk_hoa_tho", c, part)
				if h != null and e.alive:
					Status.apply_burn(w, e, float(tp.get("chay_he_so", 0.24)) * m, float(tp.get("chay_giay", 2.0)) * m)
		v["left"] = int(v["left"]) - 1
		if int(v["left"]) <= 0:
			_lava.remove_at(i)
		else:
			_lava[i] = v
		i -= 1


## Mưa Bạc (Kim sinh Thủy): mỗi 4 s, 6 mũi nước bạc rơi xuống 6 quái (ít quái thì lặp, gần trước), mỗi mũi 150% ATK + Chậm 30% 1 s.
func _tick_rain(w: World, fighting: bool) -> void:
	if not fighting:
		return
	_rain_cd -= 1
	if _rain_cd > 0:
		return
	var tp := params(w, "sk_kim_thuy")
	_rain_cd = World.steps(float(tp.get("nhip", 4.0)))
	var targets: Array[Enemy] = []
	for e in w.enemies:
		if e.is_targetable():
			targets.append(e)
	if targets.is_empty():
		return
	var pp := w.player.pos
	targets.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		var da := pp.distance_squared_to(a.pos)
		var db := pp.distance_squared_to(b.pos)
		return da < db or (da == db and a.uid < b.uid))
	var m := twin_mult(w)
	var cnt := maxi(1, int(tp.get("so_mui", 6)))
	w.push_event(Events.SKILL_PROC, {"id": "sk_kim_thuy", "pos": pp, "count": cnt})
	for i in cnt:
		var e: Enemy = targets[i % targets.size()]
		if not e.is_targetable():
			continue
		var at := e.aim_point_from(w.grid, pp)
		var part := e.chain.main_index if e.chain != null else -1
		var h := w.damage_enemy_other(e, float(tp.get("he_so", 1.5)) * m, true, "sk_kim_thuy", at, part)
		_rains.append({"pos": at, "left": World.steps(float(tp.get("roi_giay", 0.25)))})
		if h != null and e.alive:
			Status.apply_slow(w, e, float(tp.get("cham", 0.3)) * m, float(tp.get("cham_giay", 1.0)) * m)


## Chiêng Đồng: mỗi 10 s tiếng chiêng làm Chậm mọi quái 30% trong 2 s (trần Chậm của trùm ở Status).
func _tick_gong(w: World, fighting: bool) -> void:
	var cd := _relic_params(w, "tk_chieng_dong")
	if cd.is_empty():
		_gong_cd = 0
		return
	if not fighting:
		return
	_gong_cd -= 1
	if _gong_cd > 0:
		return
	_gong_cd = World.steps(float(cd.get("nhip", 10.0)))
	w.push_event(Events.SKILL_PROC, {"id": "tk_chieng_dong", "pos": w.player.pos})
	for e in w.enemies:
		if e.alive:
			Status.apply_slow(w, e, float(cd.get("cham", 0.3)), float(cd.get("cham_giay", 2.0)))


# =====================================================================================================
# Băm, view
# =====================================================================================================

func hash_parts(_w: World) -> Array:
	var lx: Array = []
	for item: Dictionary in _lien_xa:
		var shots: Array = []
		for s: Dictionary in item["shots"]:
			shots.append([s.get("dir"), s.get("k"), s.get("offset"), s.get("flags"), s.get("pierce", -1), s.get("bounce", 0)])
		lx.append([item["at"], shots])
	var birds: Array = []
	for b: Dictionary in _birds:
		birds.append([b["pos"], b["mode"], b["target"], b["cd"], b["t"]])
	var vs: Array = []
	for v: Dictionary in _vortices:
		vs.append([v["pos"], v["left"], v["tick"]])
	var lava: Array = []
	for v: Dictionary in _lava:
		lava.append([v["pos"], v["left"], v["tick"]])
	return [_t, lx, _snake_cd, birds, vs, _drum_cd, _shield_ready, _shield_cd, _rung_cd, lava, _lava_cd,
		_rain_cd, _gong_cd, _mangrove_cd, _sap_healed, _shard_next]


## Hộ vệ / vùng đang có để view vẽ: {id: "thuy_ran_nuoc", pos} × số rắn; {id: "hoa_chim_lac", pos, lao: bool};
## {id: "tho_rua_vang", pos} × số mai; {id: "tho_khien_dat", pos, san: bool (khiên đang có)};
## {id: "thuy_nuoc_xoay" | "sk_hoa_tho", pos, radius, left (giây)} (vùng); {id: "sk_kim_thuy", pos, left} (mũi Mưa Bạc vừa rơi);
## {id: "tk_trong_dong" | "hoa_lua_lan" | "tho_rung_dat", pos, radius, left} (vòng nổ vừa xảy ra, ~0,2–0,3 s).
func visuals(w: World) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if w.player == null:
		return out
	for i in mini(_n(w, "thuy_ran_nuoc"), 2):
		out.append({"id": "thuy_ran_nuoc", "pos": snake_pos(w, i)})
	for b: Dictionary in _birds:
		out.append({"id": "hoa_chim_lac", "pos": b["pos"], "lao": int(b["mode"]) == 1})
	for i in mini(_n(w, "tho_rua_vang"), 2):
		out.append({"id": "tho_rua_vang", "pos": turtle_pos(w, i)})
	if _n(w, "tho_khien_dat") > 0:
		out.append({"id": "tho_khien_dat", "pos": w.player.pos, "san": _shield_ready})
	var r := float(params(w, "thuy_nuoc_xoay").get("ban_kinh", 18.0))
	for v: Dictionary in _vortices:
		out.append({"id": "thuy_nuoc_xoay", "pos": v["pos"], "radius": r, "left": float(v["left"]) * World.DT})
	var rl := float(params(w, "sk_hoa_tho").get("ban_kinh", 24.0))
	for v: Dictionary in _lava:
		out.append({"id": "sk_hoa_tho", "pos": v["pos"], "radius": rl, "left": float(v["left"]) * World.DT})
	for v: Dictionary in _rains:
		out.append({"id": "sk_kim_thuy", "pos": v["pos"], "left": float(v["left"]) * World.DT})
	for bl: Dictionary in _blasts:
		out.append({"id": bl["id"], "pos": bl["pos"], "radius": bl["radius"], "left": float(bl["left"]) * World.DT})
	return out
