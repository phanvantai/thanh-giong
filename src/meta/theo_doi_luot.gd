class_name TheoDoiLuot
extends RefCounted
## Theo dõi một lượt cho phần hồ sơ sau lượt (story 007): đọc sự kiện lõi (docs/07 §3.1, src/core/events.gd) — không đổi gì trong World.
## RunOverlay tạo một bản mỗi lượt, `feed(events)` mỗi lần RunController phát, hết lượt gọi `tong_ket(state, result)` rồi
## KetThucLuot.apply. Bot / test dùng cùng lớp (thuần, không cần cây cảnh).
##
## Ghi nhận: quái hạ (trừ quái phụ), Hóa Rồng, "Né!" (NEAR_MISS), trùm gặp (BOSS_APPEARED) / hạ (BOSS_DEFEATED), Sắt nung trúng
## (`enemy_action sat_trung`), phá giáp Mộc Tinh (`enemy_action pha_giap`), Hồ Tinh pha 3 không trúng đòn, hành của kỹ năng đã lấy, Song Kỹ,
## kỹ năng Kim, hồi sinh, Thần khí chọn ở Miếu, chuỗi phòng chiến đấu sạch không mất máu (cộng dồn qua lượt: `khong_xuoc_dau` = số ở hồ sơ
## lúc bắt đầu). Bản 1.1: Áo Lông Tiên (DRAGON_STARTED `kieu` "tien") đếm riêng `ao_long_tien`, không vào `hoa_rong` (tt13 "Hóa Rồng");
## Hình Rồng (Events.HINH_RONG_TAKEN, chum mực của Giao Long) đếm `hinh_rong` (tt28). Bản 1.2 (docs/11 §2 #9, #14): nhổ Tre Ngà ở bụi tre
## của Yêu Khói Binh (sự kiện "tre_nga_taken" = Events.TRE_NGA_TAKEN của Agent A) đếm `tre_nga` (tt31).

const COMBAT_ROOMS: PackedStringArray = ["chien_dau", "tinh_anh"]
## Tên sự kiện nhổ Tre Ngà — PHẢI bằng Events.TRE_NGA_TAKEN (Agent A thêm ở src/core/events.gd; test_mo_khoa_c5 kiểm khi đã có). Viết
## chuỗi ở đây để đếm tt31 chạy được cả khi Events chưa có hằng này.
const TRE_NGA_TAKEN := "tre_nga_taken"

var rules: RulesData
var khong_xuoc_dau: int = 0

var quai_ha: int = 0
var hoa_rong: int = 0
var ao_long_tien: int = 0
var hinh_rong: int = 0
var tre_nga: int = 0
var ne: int = 0
var sat_trung: int = 0
var pha_giap: int = 0
var hanh: Dictionary = {}               # hành → true
var song_ky: bool = false
var lay_kim: bool = false
var hoi_sinh: int = 0
var than_khi_mieu: int = 0
var trum_gap: PackedStringArray = PackedStringArray()
var trum_ha: Array = []                 # [{kind, sub_boss}]
var _ho_tinh_pha3: bool = false
var _ho_tinh_trung_pha3: bool = false
var _ho_tinh_sach: bool = false
var _phong_chien: bool = false
var _phong_trung: bool = false
var _chuoi: int = 0
var _chuoi_max: int = 0


func _init(p_rules: RulesData = null, streak_start: int = 0) -> void:
	rules = p_rules if p_rules != null else RulesData.get_default()
	khong_xuoc_dau = maxi(0, streak_start)
	_chuoi = khong_xuoc_dau
	_chuoi_max = _chuoi


func feed(events: Array) -> void:
	for e: Variant in events:
		if e is Dictionary:
			_one(e as Dictionary)


func _one(e: Dictionary) -> void:
	match str(e.get("type", "")):
		Events.ENEMY_KILLED:
			if not bool(e.get("minion", false)):
				quai_ha += 1
		Events.DRAGON_STARTED:
			if str(e.get("kieu", "")) == LongKhi.KIEU_TIEN:
				ao_long_tien += 1
			else:
				hoa_rong += 1
		Events.HINH_RONG_TAKEN:
			hinh_rong += 1
		TRE_NGA_TAKEN:
			tre_nga += 1
		Events.NEAR_MISS:
			ne += 1
		Events.BOSS_APPEARED:
			var k := str(e.get("kind", ""))
			if k != "" and not trum_gap.has(k):
				trum_gap.append(k)
		Events.BOSS_DEFEATED:
			var k := str(e.get("kind", ""))
			trum_ha.append({"kind": k, "sub_boss": bool(e.get("sub_boss", false))})
			if k == "ho_tinh" and _ho_tinh_pha3 and not _ho_tinh_trung_pha3:
				_ho_tinh_sach = true
		Events.PHASE_CHANGED:
			if str(e.get("kind", "")) == "ho_tinh" and int(e.get("phase", 0)) >= 3:
				_ho_tinh_pha3 = true
				_ho_tinh_trung_pha3 = false
		Events.ENEMY_ACTION:
			match str(e.get("action", "")):
				"sat_trung":
					sat_trung += 1
				"pha_giap":
					if str(e.get("kind", "")) == "moc_tinh":
						pha_giap += 1
		Events.SKILL_TAKEN:
			_skill(str(e.get("id", "")))
		Events.PLAYER_REVIVED:
			hoi_sinh += 1
		Events.DECISION_APPLIED:
			if str(e.get("kind", "")) == RunDecision.SHRINE and str(e.get("value", "")) == "relic":
				than_khi_mieu += 1
		Events.PLAYER_HIT:
			if int(e.get("amount", 0)) > 0:
				if _ho_tinh_pha3:
					_ho_tinh_trung_pha3 = true
				if _phong_chien:
					_phong_trung = true
					_chuoi = 0
		Events.ROOM_STARTED:
			_phong_chien = COMBAT_ROOMS.has(str(e.get("room_type", "")))
			_phong_trung = false
		Events.ROOM_CLEARED:
			if _phong_chien and COMBAT_ROOMS.has(str(e.get("room_type", ""))):
				if not _phong_trung:
					_chuoi += 1
					_chuoi_max = maxi(_chuoi_max, _chuoi)
				_phong_chien = false


func _skill(id: String) -> void:
	if rules.twins.has(id):
		song_ky = true
		return
	var row: Dictionary = rules.skills.get(id, {})
	var h := str(row.get("hanh", ""))
	if h in ["kim", "thuy", "moc", "hoa", "tho"]:
		hanh[h] = true
		if h == "kim":
			lay_kim = true


## Chuỗi phòng chiến đấu sạch hiện tại (ghi vào hồ sơ `dem.khong_xuoc_lien`).
func streak() -> int:
	return _chuoi


## Bản tổng kết cho ThanhTuu.record_run / KetThucLuot.apply. `state`: RunState lúc hết lượt (chương, vũ khí); `result`: "thang" | "thua" | ….
func tong_ket(state: RunState, result: String) -> Dictionary:
	var thang := result == "thang"
	var weapon := state.weapon_id if state != null else ""
	var chapter := state.chapter if state != null else 0
	return {
		"dem": {"quai_ha": quai_ha, "hoa_rong": hoa_rong, "ao_long_tien": ao_long_tien, "hinh_rong": hinh_rong, "tre_nga": tre_nga, "ne": ne,
			"sat_trung": sat_trung, "pha_giap": pha_giap,
			"so_hanh": hanh.size(), "khong_xuoc_lien_max": _chuoi_max},
		"co": {
			"song_ky": song_ky,
			"ho_tinh_pha3_sach": _ho_tinh_sach,
			"mot_lao": thang and chapter == 5 and weapon == "lao_dong" and not lay_kim,
			"khong_can_phuc": thang and hoi_sinh == 0 and than_khi_mieu >= 2,
		},
		"trum_gap": trum_gap.duplicate(),
		"trum_ha": trum_ha.duplicate(true),
		"khong_xuoc_lien": _chuoi,
	}
