class_name SkillEffects
extends RefCounted
## Hiệu ứng kỹ năng, Thần khí và đặc tính vũ khí (luồng C; docs/02 §6, §7.2, §7.5, §11). World tự nạp file này (`World.SKILL_EFFECTS_PATH`)
## và gọi các móc (godot/API.md §1). Thuần: không Node, không RNG riêng — ngẫu nhiên duy nhất là Thủy Độn, rút trên `w.rng.combat`.
## Số liệu đọc từ `data/ky_nang.json › tham_so` (mảng = giá trị theo số chồng, phần tử i cho lần chồng i + 1), `data/than_khi.json › tham_so`,
## `data/vu_khi.json › cap3 / cap5`. Kỹ năng thiếu khóa thì dùng số tài liệu; **Thần khí có `tham_so` rỗng thì không làm gì** (relics.gd:
## "chưa có hiệu ứng thì chỉ hiện tên" — test lõi của luồng A dùng Thần khí giả `tham_so {}`).
##
## M1 (docs/08 §1): 15 kỹ năng Kim/Thủy/Hỏa + 5 trung tính + 2 Thần khí (`tk_trong_dong`, `tk_vay_rong`) + Lao Đồng đủ cấp.
## Mộc/Thổ, Song Kỹ, 3 Thần khí còn lại là M2 (trong data: `trong_so = 0` → không ra thẻ).
##
## Trạng thái riêng (hẹn giờ, hộ vệ, loạt Liên Xạ chờ, xoáy nước) **chỉ sống trong một phòng**: đặt lại ở `on_room_start` (bản lưu đầu phòng
## không cần chứa nó); có trong `hash_parts`. Kỹ năng theo đòn chính đếm bằng `player.shots_fired` (có trong bản lưu).
##
## Cờ đạn ta riêng của luồng C (bit trong `BulletManager.flags`, không trùng F_NEAR/F_NEAR_DONE/F_HOMING/F_BOUNCE của lõi):
##   F_XUYEN_GIAP — tia của người có Xuyên Giáp (AI khiên Yêu Binh đọc `flags` trong `blocks_bullet`; vỏ Cua Đá: `world.skills.has("kim_xuyen_giap")`)
##   F_SAT_NUNG   — tia sắt nung (Sắt Nung, mỗi đòn chính thứ 4; trùm Ngư Tinh M2 đọc cờ này để tính "ném trúng sắt nung")
##   F_LIEN_XA    — tia của loạt Liên Xạ (chỉ để phân biệt khi gỡ lỗi / view)
##
## Cho view (luồng F): `visuals(w) -> Array[Dictionary]` — hộ vệ và vùng đang có: {id, pos, ...} (xem hàm).

const F_XUYEN_GIAP := 1 << 5
const F_SAT_NUNG := 1 << 6
const F_LIEN_XA := 1 << 7

const SRC_BULLET := "dan"

# --- Trạng thái trong phòng (đặt lại ở on_room_start) ---
var _t: int = 0                        # số bước kể từ đầu phòng (pha quỹ đạo hộ vệ, hẹn giờ)
var _lien_xa: Array = []               # loạt chờ bắn: [{at: bước, shots: Array[Dictionary]}]
var _snake_cd: Dictionary = {}         # "<rắn>:<uid>" → bước được chạm lại (Rắn Nước, mỗi quái 1 lần / 0,4 s mỗi rắn)
var _birds: Array = []                 # Chim Lạc Lửa: [{pos, mode (0 bay quanh / 1 lao / 2 về), target, cd, t}]
var _vortices: Array = []              # Nước Xoáy: [{pos, left, tick}]
var _drum_cd: int = -1                 # Trống Đồng: số bước tới sóng kế (-1 = chưa có)
var _blasts: Array = []                # vùng nổ vừa xảy ra (chỉ cho view, không vào băm): [{id, pos, radius, left}]


# =====================================================================================================
# Tham số
# =====================================================================================================

static func params(w: World, id: String) -> Dictionary:
	var row: Dictionary = w.rules.skills.get(id, {})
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


# =====================================================================================================
# Chỉ số (gọi lại sau mỗi lần lấy kỹ năng / nhận Thần khí / đầu lượt / tải lại)
# =====================================================================================================

func modify_stats(w: World, s: Dictionary) -> void:
	# Vũ khí: đặc tính cấp 3 / cấp 5 (02 §6). Lao Đồng: cấp 3 xuyên 2; cấp 5 đòn chí mạng +50% sát thương.
	var wrow: Dictionary = w.rules.weapons.get(w.state.weapon_id, {})
	var lvl := int(s.get("weapon_level", 1))
	if lvl >= 3:
		_weapon_trait(s, wrow.get("cap3", {}))
	if lvl >= 5:
		_weapon_trait(s, wrow.get("cap5", {}))
	# Hỏa Khí: Σ%công +12% mỗi lần.
	var n := _n(w, "hoa_hoa_khi")
	if n > 0:
		s["atk_pct"] = float(s["atk_pct"]) + float(n) * pv(params(w, "hoa_hoa_khi"), "cong", n, 0.12)
	# Tốc Đánh: Σ%tốc_đánh +15% mỗi lần (tốc_đánh = 1,2 × W_tốc × (1 + Σ%)).
	n = _n(w, "tr_toc_danh")
	if n > 0:
		s["attack_speed"] = float(s["attack_speed"]) * (1.0 + float(n) * pv(params(w, "tr_toc_danh"), "toc_danh", n, 0.15))
	# Bước Nhanh: Σ%tốc_chạy +12% mỗi lần.
	n = _n(w, "tr_buoc_nhanh")
	if n > 0:
		s["move_speed"] = float(s["move_speed"]) * (1.0 + float(n) * pv(params(w, "tr_buoc_nhanh"), "toc_chay", n, 0.12))
	# Chí Mạng: +8% tỉ lệ, +20% sát thương chí mạng mỗi lần.
	n = _n(w, "tr_chi_mang")
	if n > 0:
		var tp := params(w, "tr_chi_mang")
		s["crit_chance"] = float(s["crit_chance"]) + float(n) * pv(tp, "ti_le", n, 0.08)
		s["crit_bonus"] = float(s["crit_bonus"]) + float(n) * pv(tp, "st", n, 0.2)
	# Hơi Rồng: Long Khí +30% nhanh, Hóa Rồng +0,5 s mỗi lần (lõi không tự cộng — API.md §1).
	n = _n(w, "tr_hoi_rong")
	if n > 0:
		var tp := params(w, "tr_hoi_rong")
		s["lk_mult"] = float(s["lk_mult"]) + float(n) * pv(tp, "nhanh", n, 0.3)
		s["dragon_steps"] = int(s["dragon_steps"]) + n * World.steps(pv(tp, "them_giay", n, 0.5))
	# Vảy Rồng Mẹ: giảm 20% sát thương nhận (Σ%giảm, trần 60% ở lõi). +20 máu tối đa ở on_relic.
	var vr := _relic_params(w, "tk_vay_rong")
	if not vr.is_empty():
		s["reduce_pct"] = float(s["reduce_pct"]) + float(vr.get("giam", 0.0))


## Đặc tính cấp của vũ khí: `xuyen` (đặt số xuyên), `chi_mang` (+tỉ lệ), `chi_mang_them_st` (+sát thương chí mạng), `tam_them` (M3).
static func _weapon_trait(s: Dictionary, tr: Variant) -> void:
	if not (tr is Dictionary):
		return
	var d: Dictionary = tr
	if d.has("xuyen"):
		s["bullet_pierce"] = maxi(int(s["bullet_pierce"]), int(d["xuyen"]))
	if d.has("chi_mang"):
		s["crit_chance"] = float(s["crit_chance"]) + float(d["chi_mang"])
	if d.has("chi_mang_them_st"):
		s["crit_bonus"] = float(s["crit_bonus"]) + float(d["chi_mang_them_st"])


# =====================================================================================================
# Nhận kỹ năng / Thần khí
# =====================================================================================================

func on_pick(_w: World, _id: String) -> void:
	pass   # M1: mọi kỹ năng Kim/Thủy/Hỏa/trung tính là chỉ số hoặc theo móc — không có hiệu ứng tức thời (Máu Cây, Núi Vững: M2)


func on_relic(w: World, id: String) -> void:
	if id == "tk_vay_rong":
		var tp := _relic_params(w, id)
		var add := int(tp.get("mau_toi_da", 0))
		if add > 0:
			w.player.hp_max += add
			w.heal_player(add)   # "+20 máu tối đa" — phần máu mới đầy luôn (như Núi Vững "và hồi 40")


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
	var nb := mini(_n(w, "hoa_chim_lac"), 2)
	if nb > 0:
		var nhip := World.steps(pv(params(w, "hoa_chim_lac"), "nhip", nb, 1.4))
		for i in nb:
			# Chim thứ hai lệch nửa nhịp để hai cú lao không trùng nhau.
			_birds.append({"pos": w.player.pos, "mode": 0, "target": 0, "cd": nhip / 2 + i * (nhip / 2), "t": 0})
	var td := _relic_params(w, "tk_trong_dong")
	_drum_cd = World.steps(float(td.get("nhip", 6.0))) if not td.is_empty() else -1


func on_room_clear(_w: World) -> void:
	_lien_xa.clear()
	_vortices.clear()


# =====================================================================================================
# Đòn chính
# =====================================================================================================

## Dựng lại loạt đạn của một đòn chính (02 §7.2 Kim, §11 K): Đa Tia (song song, ×0,85^n mọi tia), Bắn Chéo (±30°/±60°, ×0,7),
## Bắn Ngược (sau lưng), Xuyên Giáp, Nảy Tường, Sắt Nung (đòn thứ 4: ×2,5 + Cháy); Liên Xạ xếp loạt thêm (×0,75) sau 0,12 s mỗi lần chồng.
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
	var k_all := k0 * pow(pv(tp_da, "he_so_st", n_da, 0.85), n_da) if n_da > 0 else k0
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
	# Bắn Ngược: +1 tia sau lưng, 100%.
	if _n(w, "kim_ban_nguoc") > 0:
		out.append({"dir": -dir, "k": k_all * float(params(w, "kim_ban_nguoc").get("he_so_st", 1.0)), "offset": Vector2.ZERO})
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
		extra["bounce_k"] = pv(tp, "he_so_moi_lan", n_nt, 0.9)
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
	# Liên Xạ: mỗi lần chồng một loạt y hệt (bỏ sắt nung — sắt nung là một cú ném), 75% sát thương, cách nhau 0,12 s.
	var n_lx := _n(w, "kim_lien_xa")
	if n_lx > 0:
		var tp := params(w, "kim_lien_xa")
		var delay := pv(tp, "tre", n_lx, 0.12)
		var klx := pv(tp, "he_so_st", n_lx, 0.75)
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

## Cờ của viên đạn ta vừa trúng ở `at` (World gọi on_hit khi viên còn trong mảng, `hit.pos` = vị trí viên). -1 nếu không thấy.
static func bullet_flags_at(w: World, at: Vector2) -> int:
	var pb := w.player_bullets
	for i in pb.count:
		if pb.pos[i] == at:
			return pb.flags[i]
	return -1


func on_hit(w: World, hit: Damage.Hit, e: Enemy) -> void:
	if hit == null or e == null:
		return
	var src := hit.source
	# Trảm Yêu: quái thường còn dưới 15% máu sau đòn trúng thì chết ngay (không tính Cháy/Độc — "đòn trúng").
	if _n(w, "tr_tram_yeu") > 0 and not Status.is_dot(src) and not e.boss and e.alive and e.hp > 0.0:
		if e.hp < e.hp_max * float(params(w, "tr_tram_yeu").get("nguong", 0.15)):
			w.kill_enemy(e)
			return
	if src != SRC_BULLET or not e.alive or e.hp <= 0.0:
		return   # trạng thái "trúng gây ..." chỉ theo tia vũ khí; đòn kết liễu không gây (Lửa Lan chỉ nổ quái đã Cháy từ trước)
	var n := _n(w, "thuy_song_cham")
	if n > 0:
		var tp := params(w, "thuy_song_cham")
		Status.apply_slow(w, e, pv(tp, "cham", n, 0.2 if n == 1 else 0.35), pv(tp, "giay", n, 1.5))
	n = _n(w, "hoa_lua_thieu")
	if n > 0:
		var tp := params(w, "hoa_lua_thieu")
		Status.apply_burn(w, e, pv(tp, "he_so", n, 0.18 if n == 1 else 0.26), pv(tp, "giay", n, 2.0))
	if _n(w, "hoa_sat_nung") > 0:
		var fl := bullet_flags_at(w, hit.pos)
		if fl >= 0 and (fl & F_SAT_NUNG) != 0:
			var tp := params(w, "hoa_sat_nung")
			Status.apply_burn(w, e, float(tp.get("chay_he_so", 0.18)), float(tp.get("chay_giay", 2.0)))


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


# =====================================================================================================
# Người chơi nhận đòn
# =====================================================================================================

## Thứ tự 02 §11: khiên (Khiên Đất — M2) → né (Thủy Độn) → Rùa Che (M2) → công thức.
func on_damaged(w: World, hit: Damage.Hit) -> void:
	var n := _n(w, "thuy_ne_don")
	if n > 0 and not hit.blocked:
		var chance := pv(params(w, "thuy_ne_don"), "ti_le", n, 0.08 if n == 1 else 0.15)
		if w.rng.combat.randf() < chance:
			hit.dodged = true


## Σ% của M (02 §11): Trảm Yêu +12% lên trùm/trùm phụ dưới 30% máu.
func target_bonus(w: World, e: Enemy, _source: String) -> float:
	var m := 0.0
	if e.boss and _n(w, "tr_tram_yeu") > 0:
		var tp := params(w, "tr_tram_yeu")
		if e.hp < e.hp_max * float(tp.get("nguong_trum", 0.3)):
			m += float(tp.get("them_trum", 0.12))
	return m


func dot_mult(_w: World, _e: Enemy, _source: String) -> float:
	return 1.0   # Đuốc Rừng (Song Kỹ Mộc–Hỏa) — M2


# =====================================================================================================
# Mỗi bước
# =====================================================================================================

func tick(w: World) -> void:
	_t += 1
	for i in range(_blasts.size() - 1, -1, -1):
		_blasts[i]["left"] = int(_blasts[i]["left"]) - 1
		if int(_blasts[i]["left"]) <= 0:
			_blasts.remove_at(i)
	var p := w.player
	if p.state == Player.State.DEAD:
		return
	var fighting := w.has_live_enemies() and not w.room.cleared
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


func _tick_lien_xa(w: World, fighting: bool) -> void:
	if _lien_xa.is_empty():
		return
	if not fighting or w.player.state == Player.State.DRAGON:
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
	var coef := float(tp.get("he_so", 0.45))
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


## Chim Lạc Lửa: bay quanh (bán kính 14 px), mỗi 1,4 s lao vào quái gần nhất trong 120 px: 120% ATK + Cháy.
func _tick_birds(w: World, fighting: bool) -> void:
	var tp := params(w, "hoa_chim_lac")
	var nb := _birds.size()
	var nhip := World.steps(pv(tp, "nhip", nb, 1.4))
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
						var h := w.damage_enemy_other(tgt, float(tp.get("he_so", 1.2)), true, "hoa_chim_lac", bp, part)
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
	return [_t, lx, _snake_cd, birds, vs, _drum_cd]


## Hộ vệ / vùng đang có để view vẽ: {id: "thuy_ran_nuoc", pos} × số rắn; {id: "hoa_chim_lac", pos, lao: bool}; {id: "thuy_nuoc_xoay",
## pos, radius, left (giây)}; {id: "tk_trong_dong" | "hoa_lua_lan", pos, radius, left} (vòng nổ vừa xảy ra, ~0,2–0,3 s).
func visuals(w: World) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if w.player == null:
		return out
	for i in mini(_n(w, "thuy_ran_nuoc"), 2):
		out.append({"id": "thuy_ran_nuoc", "pos": snake_pos(w, i)})
	for b: Dictionary in _birds:
		out.append({"id": "hoa_chim_lac", "pos": b["pos"], "lao": int(b["mode"]) == 1})
	var r := float(params(w, "thuy_nuoc_xoay").get("ban_kinh", 18.0))
	for v: Dictionary in _vortices:
		out.append({"id": "thuy_nuoc_xoay", "pos": v["pos"], "radius": r, "left": float(v["left"]) * World.DT})
	for bl: Dictionary in _blasts:
		out.append({"id": bl["id"], "pos": bl["pos"], "radius": bl["radius"], "left": float(bl["left"]) * World.DT})
	return out
