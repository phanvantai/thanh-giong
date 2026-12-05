class_name RunState
extends RefCounted
## Trạng thái bền của một lượt (docs/04 §8 `luot_choi.txt`): mọi thứ cần để dựng lại **đầu phòng** tất định.
## Phần tạm thời trong phòng (vị trí, quái, đạn) không nằm ở đây.
## `to_dict()` dùng khóa tiếng Việt không dấu (dữ liệu lưu); lưu bằng var_to_str (giữ int 64 bit cho seed, trạng thái RNG).

## 1 = M0b. 2 = M1 (Hóa Rồng đầy đủ, vỏ sò rơi/nhặt, Miếu, trùm phụ, rút thẻ theo bậc, đẩy lùi khi trúng đạn, trạng thái).
## 3 = M1 + vật tương tác. 4 = M2 (chương 20 phòng: Chợ, phòng 19, trùm chương; Mặt Trống 28 ô + Lò Đúc vào chỉ số đầu lượt; Hành Trang;
## Long Mạch; chỗ đáp Hóa Rồng an toàn mọi phòng + 0,5 s bất tử sau đáp; phòng 0 hướng dẫn; sắt nung; lọc `cap`/`khuon` khi rút sơ đồ).
const RULES_VERSION: int = 4

## Nhân vật (1.1, docs/10 §4 #2): suy từ chương — `nguoi_choi.json › nhan_vat.theo_chuong` (chương 4 = Âu Cơ), không có màn chọn, không
## tăng `save_version`. Tiêu đề / bản lưu chỉ ghi khóa `nhan_vat` khi KHÔNG phải Long Quân → băm mọi lượt Long Quân như bản 1.0.
const LAC_LONG_QUAN := "lac_long_quan"
const AU_CO := "au_co"
## 1.2 (docs/11 §2 #2–#4): Thánh Gióng — vỏ mới, lõi rồng (tuyệt chiêu Ngựa Sắt = Hóa Rồng), chương 5.
const THANH_GIONG := "thanh_giong"
const NHAN_VAT_HOP_LE: PackedStringArray = [AU_CO, THANH_GIONG]

# --- Tiêu đề lượt (bất biến trong lượt; nằm trong bản phát lại) ---
var rules_version: int = RULES_VERSION
var seed_value: int = 0
var chapter: int = 5
var difficulty: String = "thuong"      # thuong | ac_mong
var challenge: Variant = null          # null hoặc "YYYYMMDD" (thử thách ngày, M4)
var rule_settings: Dictionary = {"hoa_rong_tu_dong": false, "luot_dau_tien": false}
var profile: Dictionary = {"mat_trong": {}, "vu_khi": {"lao_dong": 1}, "ky_nang_mo": []}
var weapon_id: String = "lao_dong"
var debug: Dictionary = {}             # {"bat_tu": bool} — chỉ kiểm thử (--bat-tu); có trong tiêu đề vì đổi luật
var nhan_vat: String = LAC_LONG_QUAN   # "lac_long_quan" | "au_co" (1.1) | "thanh_giong" (1.2) — tiêu đề có khóa thì theo khóa, không thì suy từ chương

# --- Tiến trình trong lượt ---
var room_index: int = 1
var skills: Dictionary = {}            # id → số chồng
var relics: Array = []                 # id Thần khí (không chồng)
var hp: int = 0                        # 0 = chưa đặt (lấy máu tối đa)
var hp_max: int = 0
var long_khi: float = 0.0
var shells: int = 0                    # vỏ sò nhặt trong lượt (HUD) = floor(shells_milli / 1000)
var shells_milli: int = 0              # vỏ sò × 1000 (giữ phần lẻ của hệ số chương 1,4 / 1,8, Ác Mộng 1,25 — số nguyên để lưu chính xác)
var rerolls_free: int = 1             # lượt đổi miễn phí còn (1 gốc + Gieo Quẻ + mua ở Chợ)
var rerolls_reserve: int = 0          # lượt dự trữ từ rương thứ Năm (`ho_so.doi_the_du_tru`) — dùng sau lượt miễn phí, chỉ trừ khi thật dùng
var rerolls_reserve_used: int = 0     # số lượt dự trữ đã dùng trong lượt (hồ sơ trừ đi khi hết lượt, 04 §7.1)
var reroll_paid_used: bool = false
var rerolls_used: int = 0
var revive_paid_used: bool = false
var revive_free_used: bool = false     # Long Mạch Hộ Mệnh (M2)
var market_bought: Array = []         # id món đã mua ở Chợ (mỗi món tối đa 1 lần, 02 §1.3)
var shells_spent: int = 0             # vỏ sò đã tiêu ở Chợ trong lượt (Kết quả: "bị trừ trước khi tính thưởng", 04 §2.1)
var start_bonus_done: bool = false    # đã chọn Hành Trang (Mặt Trống `mt_khoi_dau`) đầu lượt
var tutorial_done: bool = false       # đã qua phòng 0 (lượt có `cai_dat_luat.huong_dan`)
var recent_maps: Array = []            # sơ đồ chiến đấu gần đây (không trùng 5 cái gần nhất)
var rng_state: Dictionary = {}         # trạng thái RngStreams ở đầu phòng
var awaiting_revive: bool = false      # `cho_hoi_sinh` (04 §8)
var step_index: int = 0                # bước mô phỏng ở đầu phòng
var shots_fired: int = 0
var lon_bong: int = 0                  # 1.2 Thánh Gióng: máu tối đa đã thêm nhờ Lớn Bổng (trần `nhan_vat.thanh_giong.lon_bong.tran`); chỉ vào to_dict khi Gióng


func weapon_level() -> int:
	var vk: Dictionary = profile.get("vu_khi", {})
	return int(vk.get(weapon_id, 1))


func unlocked_skills() -> Array:
	return profile.get("ky_nang_mo", [])


## Cấp ô Mặt Trống `id` trong hồ sơ của lượt (`ho_so.mat_trong`, 04 §3); 0 = chưa khắc.
func drum_level(id: String) -> int:
	var mt: Variant = profile.get("mat_trong", {})
	return int((mt as Dictionary).get(id, 0)) if mt is Dictionary else 0


## Hệ số luật thử thách ngày (02 §9, `assets/data/thu_thach.json`): `cai_dat_luat.thu_thach.he_so[key]` do ThuThach.header_patch ghi
## vào tiêu đề (lõi đọc từ tiêu đề nên bản phát lại cũ không lệch khi data đổi). Không phải thử thách / không có khóa → `default`.
## Ví dụ: `state.challenge_mod("tinh_anh", 1.0)` → 2.0 ở ngày có luật "Đêm yêu".
func challenge_mod(key: String, default: Variant) -> Variant:
	var tt: Variant = rule_settings.get("thu_thach")
	if not (tt is Dictionary):
		return default
	var hs: Variant = (tt as Dictionary).get("he_so")
	return (hs as Dictionary).get(key, default) if hs is Dictionary else default


## Hành của luật "Nhất hành" (`cai_dat_luat.thu_thach.hanh`, chỉ khi luật `mot_hanh` có trong ngày); "" = không lọc.
func challenge_element() -> String:
	var tt: Variant = rule_settings.get("thu_thach")
	if not (tt is Dictionary) or not ((tt as Dictionary).get("luat", []) as Array).has("mot_hanh"):
		return ""
	return str((tt as Dictionary).get("hanh", ""))


## Lượt có phòng 0 hướng dẫn (`cai_dat_luat.huong_dan`, 05 §7.1 — lần mở đầu tiên).
func has_tutorial() -> bool:
	return bool(rule_settings.get("huong_dan", false))


## Phòng cuối của lát cắt (`cai_dat_luat.het_sau`, main.gd `--het-sau=N`; M1 = 10 — docs/08 §1). 0 = chơi tới `so_phong`.
## Khóa chỉ có khi main.gd đặt: bản phát lại / bản lưu cũ không có khóa → luật như cũ (băm không đổi).
func slice_end_room() -> int:
	return maxi(0, int(rule_settings.get("het_sau", 0)))


## Lượt này chơi Âu Cơ (1.1).
func is_au_co() -> bool:
	return nhan_vat == AU_CO


## Lượt này chơi Thánh Gióng (1.2).
func is_thanh_giong() -> bool:
	return nhan_vat == THANH_GIONG


## Nhân vật của chương (`nguoi_choi.json › nhan_vat.theo_chuong`, khóa là số chương dạng chuỗi). Không có dòng = Long Quân.
## `rules` null = bản dữ liệu dùng chung. Ví dụ: `RunState.nhan_vat_cho_chuong(4)` → "au_co"; `(5)` → "thanh_giong"; `(1)` → "lac_long_quan".
static func nhan_vat_cho_chuong(p_chapter: int, rules: RulesData = null) -> String:
	var r := rules if rules != null else RulesData.get_default()
	var nv: Variant = r.player.get("nhan_vat", {})
	if not (nv is Dictionary):
		return LAC_LONG_QUAN
	var tc: Variant = (nv as Dictionary).get("theo_chuong", {})
	if not (tc is Dictionary):
		return LAC_LONG_QUAN
	var id := str((tc as Dictionary).get(str(p_chapter), LAC_LONG_QUAN))
	return _valid_nhan_vat(id)


static func _valid_nhan_vat(v: Variant) -> String:
	var id := str(v)
	return id if NHAN_VAT_HOP_LE.has(id) else LAC_LONG_QUAN


## Tiêu đề lượt cho bản phát lại (docs/07 §7). Seed dạng chuỗi.
func to_header() -> Dictionary:
	var h := _header_core()
	if nhan_vat != LAC_LONG_QUAN:
		h["nhan_vat"] = nhan_vat   # chỉ khi khác Long Quân — tiêu đề lượt 1.0 không đổi
	return h


func _header_core() -> Dictionary:
	return {
		"phien_ban_luat": rules_version,
		"seed": str(seed_value),
		"chuong": chapter,
		"do_kho": difficulty,
		"thu_thach": challenge,
		"cai_dat_luat": rule_settings.duplicate(true),
		"ho_so": profile.duplicate(true),
		"vu_khi_chon": weapon_id,
		"go_loi": debug.duplicate(true),
	}


## Tạo trạng thái đầu lượt từ tiêu đề (bản phát lại hoặc màn chọn chương).
static func from_header(h: Dictionary) -> RunState:
	var s := new()
	s.rules_version = int(h.get("phien_ban_luat", RULES_VERSION))
	var sd: Variant = h.get("seed", "0")
	s.seed_value = str(sd).to_int() if sd is String else int(sd)
	s.chapter = int(h.get("chuong", 5))
	s.difficulty = str(h.get("do_kho", "thuong"))
	s.challenge = h.get("thu_thach", null)
	var rs: Variant = h.get("cai_dat_luat", {})
	if rs is Dictionary:
		s.rule_settings.merge(rs as Dictionary, true)
	var pf: Variant = h.get("ho_so", {})
	if pf is Dictionary:
		s.profile.merge((pf as Dictionary).duplicate(true), true)
	s.weapon_id = str(h.get("vu_khi_chon", "lao_dong"))
	var dbg: Variant = h.get("go_loi", {})
	if dbg is Dictionary:
		s.debug = (dbg as Dictionary).duplicate(true)
	s.nhan_vat = _valid_nhan_vat(h["nhan_vat"]) if h.has("nhan_vat") else nhan_vat_cho_chuong(s.chapter)
	return s


func to_dict() -> Dictionary:
	var d := _dict_core()
	if nhan_vat != LAC_LONG_QUAN:
		d["nhan_vat"] = nhan_vat   # chỉ khi khác Long Quân: băm (`state_hash` gồm to_dict) + bản lưu Long Quân như 1.0
	if nhan_vat == THANH_GIONG:
		d["lon_bong"] = lon_bong   # chỉ khi Gióng: băm Long Quân / Âu Cơ không đổi
	return d


func _dict_core() -> Dictionary:
	return {
		"phien_ban_luat": rules_version,
		"seed": seed_value,
		"chuong": chapter,
		"do_kho": difficulty,
		"thu_thach": challenge,
		"cai_dat_luat": rule_settings.duplicate(true),
		"ho_so": profile.duplicate(true),
		"vu_khi_chon": weapon_id,
		"go_loi": debug.duplicate(true),
		"phong": room_index,
		"ky_nang": skills.duplicate(),
		"than_khi": relics.duplicate(),
		"mau": hp,
		"mau_toi_da": hp_max,
		"long_khi": long_khi,
		"long_khi_bit": float_bits(long_khi),  # bản chính xác: var_to_str làm lệch float 1 ulp → lệch băm khi tải lại
		"vo_so": shells,
		"vo_so_phan_nghin": shells_milli,
		"doi_the_mien_phi": rerolls_free,
		"doi_the_du_tru": rerolls_reserve,
		"doi_the_du_tru_da_dung": rerolls_reserve_used,
		"doi_the_tra_phi_da_dung": reroll_paid_used,
		"doi_the_da_dung": rerolls_used,
		"hoi_sinh_tra_phi_da_dung": revive_paid_used,
		"hoi_sinh_long_mach_da_dung": revive_free_used,
		"cho_da_mua": market_bought.duplicate(),
		"vo_so_da_tieu": shells_spent,
		"hanh_trang_xong": start_bonus_done,
		"huong_dan_xong": tutorial_done,
		"so_do_gan_day": recent_maps.duplicate(),
		"rng": rng_state.duplicate(),
		"cho_hoi_sinh": awaiting_revive,
		"buoc": step_index,
		"so_don": shots_fired,
	}


## Bit IEEE-754 của float (int64) — lưu float qua `var_to_str` không mất bit nào (Godot 4.7.2 in float lệch ~1 ulp với ~10% giá trị).
static func float_bits(x: float) -> int:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_double(0, x)
	return b.decode_s64(0)


static func bits_float(bits: int) -> float:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_s64(0, bits)
	return b.decode_double(0)


static func from_dict(d: Dictionary) -> RunState:
	var s := new()
	s.rules_version = int(d.get("phien_ban_luat", RULES_VERSION))
	s.seed_value = int(d.get("seed", 0))
	s.chapter = int(d.get("chuong", 5))
	s.difficulty = str(d.get("do_kho", "thuong"))
	s.challenge = d.get("thu_thach", null)
	s.rule_settings = (d.get("cai_dat_luat", {}) as Dictionary).duplicate(true)
	s.profile = (d.get("ho_so", {}) as Dictionary).duplicate(true)
	s.weapon_id = str(d.get("vu_khi_chon", "lao_dong"))
	s.debug = (d.get("go_loi", {}) as Dictionary).duplicate(true)
	s.room_index = int(d.get("phong", 1))
	s.skills = (d.get("ky_nang", {}) as Dictionary).duplicate()
	s.relics = (d.get("than_khi", []) as Array).duplicate()
	s.hp = int(d.get("mau", 0))
	s.hp_max = int(d.get("mau_toi_da", 0))
	s.long_khi = bits_float(int(d["long_khi_bit"])) if d.has("long_khi_bit") else float(d.get("long_khi", 0.0))
	s.shells = int(d.get("vo_so", 0))
	s.shells_milli = int(d.get("vo_so_phan_nghin", s.shells * 1000))
	s.rerolls_free = int(d.get("doi_the_mien_phi", 1))
	s.rerolls_reserve = int(d.get("doi_the_du_tru", 0))
	s.rerolls_reserve_used = int(d.get("doi_the_du_tru_da_dung", 0))
	s.reroll_paid_used = bool(d.get("doi_the_tra_phi_da_dung", false))
	s.rerolls_used = int(d.get("doi_the_da_dung", 0))
	s.revive_paid_used = bool(d.get("hoi_sinh_tra_phi_da_dung", false))
	s.revive_free_used = bool(d.get("hoi_sinh_long_mach_da_dung", false))
	s.market_bought = (d.get("cho_da_mua", []) as Array).duplicate()
	s.shells_spent = int(d.get("vo_so_da_tieu", 0))
	s.start_bonus_done = bool(d.get("hanh_trang_xong", true))   # bản lưu cũ (không khóa) = đã qua đầu lượt
	s.tutorial_done = bool(d.get("huong_dan_xong", true))
	s.recent_maps = (d.get("so_do_gan_day", []) as Array).duplicate()
	s.rng_state = (d.get("rng", {}) as Dictionary).duplicate()
	s.awaiting_revive = bool(d.get("cho_hoi_sinh", false))
	s.step_index = int(d.get("buoc", 0))
	s.shots_fired = int(d.get("so_don", 0))
	s.nhan_vat = _valid_nhan_vat(d.get("nhan_vat", LAC_LONG_QUAN))   # bản lưu 1.0 (thiếu khóa) = Long Quân
	s.lon_bong = maxi(0, int(d.get("lon_bong", 0))) if s.nhan_vat == THANH_GIONG else 0
	return s
