class_name MetaEffects
extends RefCounted
## Mặt Trống Đồng 28 ô (docs/04 §3) áp vào lượt — hàm tĩnh thuần, đọc **cấp ô** từ hồ sơ của tiêu đề lượt (`state.profile.mat_trong
## {id: cấp}`, nằm trong bản phát lại) và **tham số** từ `assets/data/mat_trong.json` (luồng F, `mat_trong: [{id, vong, cap_toi_da, gia, tham_so}]`);
## file / khóa chưa có thì dùng số tài liệu 04 §3 (bảng `DEFAULTS`).
##
## Luật đọc `tham_so[khóa]`: **số** = cộng mỗi cấp (giá trị × cấp); **mảng** = giá trị ở cấp đó (phần tử cấp − 1; quá dài thì phần tử cuối).
## Ô chưa khắc (cấp 0) → 0 / tắt.
##
## Chỗ dùng: `World._recompute_stats` (chỉ số: công, tốc đánh, tốc chạy, giảm sát thương, chí mạng, vỏ sò, Né!, Rồng Lâu, Trảm Tinh, Long Huyết,
## Ngũ Hành, Rùa Che); `World.start` (máu tối đa, Long Khí đầu lượt, đổi thẻ miễn phí, Hành Trang); Miếu, Chợ, trùm phụ, Tinh Anh, sạch phòng,
## Long Mạch, Trống Hộ Mệnh, Bốn Phương, Thiên Cơ — xem từng hàm. Vũ khí (Lò Đúc, 04 §4) đi qua `state.weapon_level()` + `vu_khi.json`
## (`he_so_moi_cap`, `cap3`, `cap5` — SkillEffects của luồng C), không ở đây.

const DEFAULTS := {
	"mt_mau": {"mau": 10},
	"mt_cong": {"cong": 0.04},
	"mt_toc_danh": {"toc_danh": 0.04},
	"mt_toc_chay": {"toc_chay": 0.03},
	"mt_giap": {"giam": 0.03},
	"mt_hoi_phong": {"hoi": 2},
	"mt_nhat_so": {"vo_so": 0.06},
	"mt_chi_mang": {"chi_mang": 0.02},
	"mt_doi_the": {"doi_the": 1},
	"mt_khoi_dau": {"bac": ["thuong", "quy"], "so_the": [3, 3]},
	"mt_long_khi_dau": {"long_khi": [20, 40]},
	"mt_phuc_mieu": {"hoi_them": [0.1, 0.2]},
	"mt_cho_re": {"giam_gia": [0.15, 0.3]},
	"mt_sat_trum": {"st_trum": [0.08, 0.16]},
	"mt_rua_che": {"giam": [0.5, 1.0]},
	"mt_ne_sat": {"dem": [8, 10], "long_khi": [3, 4]},
	"mt_the_than": {"than": [0.04]},
	"mt_bon_the": {"so_the": [4]},
	"mt_rong_lau": {"giay": [0.5]},
	"mt_mau_lon": {"mau_pct": [0.15]},
	"mt_cong_lon": {"cong": [0.10]},
	"mt_hoi_trum_phu": {"hoi_them": [0.3]},
	"mt_tinh_anh_so": {"he_so": [2]},
	"mt_cho_them": {"gia": [120]},
	"mt_long_mach": {"mau": [0.4], "bat_tu": [1.5]},
	"mt_ngu_hanh": {"he_so": [0.25]},
	"mt_trong_ho_menh": {"so_don": [2]},
	"mt_long_huyet": {"nguong": [0.3], "cong": [0.2], "toc_chay": [0.1]},
}


## Cấp ô `id` của lượt (0 = chưa khắc). Kẹp theo `cap_toi_da` của data nếu có.
static func level(rules: RulesData, state: RunState, id: String) -> int:
	var lvl := state.drum_level(id)
	if lvl <= 0:
		return 0
	var row: Dictionary = rules.drum.get(id, {})
	if row.has("cap_toi_da"):
		lvl = mini(lvl, maxi(1, int(row["cap_toi_da"])))
	return lvl


## Giá trị tham số `key` của ô `id` ở cấp hiện tại (0 khi chưa khắc / không có khóa). Luật số / mảng ở đầu file.
static func value(rules: RulesData, state: RunState, id: String, key: String) -> float:
	var lvl := level(rules, state, id)
	if lvl <= 0:
		return 0.0
	var v: Variant = _raw(rules, id, key)
	if v is Array:
		var a: Array = v
		if a.is_empty():
			return 0.0
		var x: Variant = a[mini(lvl, a.size()) - 1]
		return float(x) if (x is float or x is int) else 0.0
	if v is float or v is int:
		return float(v) * float(lvl)
	return 0.0


## Giá trị chuỗi (vd. `mt_khoi_dau.bac`) ở cấp hiện tại; "" khi chưa khắc.
static func text(rules: RulesData, state: RunState, id: String, key: String) -> String:
	var lvl := level(rules, state, id)
	if lvl <= 0:
		return ""
	var v: Variant = _raw(rules, id, key)
	if v is Array:
		var a: Array = v
		return "" if a.is_empty() else str(a[mini(lvl, a.size()) - 1])
	return str(v) if v != null else ""


static func _raw(rules: RulesData, id: String, key: String) -> Variant:
	var row: Dictionary = rules.drum.get(id, {})
	var tp: Variant = row.get("tham_so", null)
	if tp is Dictionary and (tp as Dictionary).has(key):
		return (tp as Dictionary)[key]
	return (DEFAULTS.get(id, {}) as Dictionary).get(key, null)


# =====================================================================================================
# Chỉ số (World._recompute_stats gọi TRƯỚC SkillEffects.modify_stats — kỹ năng nhân tiếp trên kết quả)
# =====================================================================================================

static func modify_stats(w: World, s: Dictionary) -> void:
	var r := w.rules
	var st := w.state
	s["atk_pct"] = float(s["atk_pct"]) + value(r, st, "mt_cong", "cong") + value(r, st, "mt_cong_lon", "cong")
	s["attack_speed"] = float(s["attack_speed"]) * (1.0 + value(r, st, "mt_toc_danh", "toc_danh"))
	s["move_speed"] = float(s["move_speed"]) * (1.0 + value(r, st, "mt_toc_chay", "toc_chay"))
	s["reduce_pct"] = float(s["reduce_pct"]) + value(r, st, "mt_giap", "giam")
	s["shell_pct"] = float(s["shell_pct"]) + value(r, st, "mt_nhat_so", "vo_so")
	s["crit_chance"] = float(s["crit_chance"]) + value(r, st, "mt_chi_mang", "chi_mang")
	if level(r, st, "mt_ne_sat") > 0:
		s["near_pad"] = maxf(float(s["near_pad"]), value(r, st, "mt_ne_sat", "dem"))
		s["lk_per_near"] = maxf(float(s["lk_per_near"]), value(r, st, "mt_ne_sat", "long_khi"))
	s["dragon_steps"] = int(s["dragon_steps"]) + World.steps(value(r, st, "mt_rong_lau", "giay"))
	s["boss_dmg_pct"] = float(s.get("boss_dmg_pct", 0.0)) + value(r, st, "mt_sat_trum", "st_trum")
	s["twin_mult"] = float(s.get("twin_mult", 1.0)) + value(r, st, "mt_ngu_hanh", "he_so")
	s["first_hit_reduce"] = clampf(value(r, st, "mt_rua_che", "giam"), 0.0, 1.0)
	if level(r, st, "mt_long_huyet") > 0:
		s["low_hp_ratio"] = value(r, st, "mt_long_huyet", "nguong")
		s["low_hp_atk_pct"] = value(r, st, "mt_long_huyet", "cong")
		s["low_hp_move_pct"] = value(r, st, "mt_long_huyet", "toc_chay")


# =====================================================================================================
# Đầu lượt
# =====================================================================================================

## Máu tối đa đầu lượt: gốc + Thân Rồng (+10/cấp), rồi × (1 + Núi Thân 15%).
static func start_hp_max(rules: RulesData, state: RunState, base: int) -> int:
	var hp := float(base) + value(rules, state, "mt_mau", "mau")
	hp *= 1.0 + value(rules, state, "mt_mau_lon", "mau_pct")
	return maxi(1, roundi(hp))


## Long Khí đầu lượt (Rồng Thức +20 / +40).
static func start_long_khi(rules: RulesData, state: RunState) -> float:
	return value(rules, state, "mt_long_khi_dau", "long_khi")


## Lượt đổi thẻ miễn phí thêm (Gieo Quẻ +1 mỗi cấp).
static func extra_free_rerolls(rules: RulesData, state: RunState) -> int:
	return roundi(value(rules, state, "mt_doi_the", "doi_the"))


## Hành Trang (`mt_khoi_dau`): bậc thẻ đầu lượt ("thuong" cấp 1, "quy" cấp 2); "" = không có.
static func start_bonus_tier(rules: RulesData, state: RunState) -> String:
	return text(rules, state, "mt_khoi_dau", "bac")


static func start_bonus_cards(rules: RulesData, state: RunState) -> int:
	return maxi(1, roundi(value(rules, state, "mt_khoi_dau", "so_the"))) if level(rules, state, "mt_khoi_dau") > 0 else 0


# =====================================================================================================
# Trong lượt
# =====================================================================================================

## Tỉ lệ hồi ở Miếu: gốc (0,4) + Hương Khói (+10% / +20%).
static func shrine_heal_pct(rules: RulesData, state: RunState, base: float) -> float:
	return base + value(rules, state, "mt_phuc_mieu", "hoi_them")


## Giảm giá Chợ (Bạn Chài 15% / 30%).
static func market_discount(rules: RulesData, state: RunState) -> float:
	return clampf(value(rules, state, "mt_cho_re", "giam_gia"), 0.0, 0.9)


## Chợ Lớn: giá gốc món Thần khí (0 = không có món thứ 4).
static func market_relic_price(rules: RulesData, state: RunState) -> float:
	return value(rules, state, "mt_cho_them", "gia")


## Tỉ lệ hồi khi hạ trùm phụ: gốc (0,2) + Nghỉ Chân (+30%).
static func sub_boss_heal_pct(rules: RulesData, state: RunState, base: float) -> float:
	return base + value(rules, state, "mt_hoi_trum_phu", "hoi_them")


## Hệ số vỏ sò của Tinh Anh (Săn Yêu ×2; không khắc = 1).
static func elite_shell_mult(rules: RulesData, state: RunState) -> float:
	var m := value(rules, state, "mt_tinh_anh_so", "he_so")
	return m if m > 0.0 else 1.0


## Máu hồi khi sạch phòng chiến đấu (Hơi Biển +2 / cấp).
static func room_clear_heal(rules: RulesData, state: RunState) -> int:
	return roundi(value(rules, state, "mt_hoi_phong", "hoi"))


## Số thẻ sau trùm phụ (Bốn Phương: 4; không khắc: `base`).
static func sub_boss_card_count(rules: RulesData, state: RunState, base: int) -> int:
	var n := roundi(value(rules, state, "mt_bon_the", "so_the"))
	return maxi(base, n)


## Thiên Cơ: tỉ lệ thẻ Thần cộng thêm (lấy từ Thường, Skills.tier_rates).
static func than_bonus(rules: RulesData, state: RunState) -> float:
	return value(rules, state, "mt_the_than", "than")


## Long Mạch Hộ Mệnh: {mau, bat_tu} nếu có ô, {} nếu không (02 §10.1).
static func long_mach(rules: RulesData, state: RunState) -> Dictionary:
	if level(rules, state, "mt_long_mach") <= 0:
		return {}
	return {"mau": value(rules, state, "mt_long_mach", "mau"), "bat_tu": value(rules, state, "mt_long_mach", "bat_tu")}


## Trống Hộ Mệnh: số đòn khiên chặn khi vào phòng trùm phụ / trùm (0 = không có).
static func boss_shield_hits(rules: RulesData, state: RunState) -> int:
	return roundi(value(rules, state, "mt_trong_ho_menh", "so_don"))


# =====================================================================================================
# Mở dần tính năng ở Làng (05 §7.2) — hàm thuần của hồ sơ, cho giao diện (luồng F) và test dùng chung
# =====================================================================================================

## {tên: bool} theo `so_luot`, vũ khí, chương đã thắng: `mat_trong`, `thu_tich` (sau lượt 1); `thu_thach`, `thanh_tuu`, `trang_phuc` (lượt 2);
## `cua_hang`, `ruong_ngay` (lượt 3); `lo_duc` (đã mở vũ khí thứ hai, hoặc có ≥ `gia_nang_dau` vỏ sò — 600); `ac_mong` {chương: bool}.
static func features_open(profile: Dictionary, first_upgrade_price: int = 600) -> Dictionary:
	var runs := int(profile.get("so_luot", 0))
	var weapons: Dictionary = profile.get("vu_khi", {}) if profile.get("vu_khi") is Dictionary else {}
	var won: Array = profile.get("chuong_thang", []) if profile.get("chuong_thang") is Array else []
	var nm := {}
	for c: Variant in won:
		nm[int(c)] = true
	return {
		"mat_trong": runs >= 1,
		"thu_tich": runs >= 1,
		"thu_thach": runs >= 2,
		"thanh_tuu": runs >= 2,
		"trang_phuc": runs >= 2,
		"cua_hang": runs >= 3,
		"ruong_ngay": runs >= 3,
		"lo_duc": weapons.size() >= 2 or int(profile.get("vo_so", 0)) >= first_upgrade_price,
		"ac_mong": nm,
	}
