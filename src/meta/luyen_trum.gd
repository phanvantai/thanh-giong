class_name LuyenTrum
extends RefCounted
## Luyện trùm (docs/02 §9, 04 §5.1, 05 §2, §4.11; story 007): từ trang trùm / trùm phụ của Thư Tịch đã GẶP ít nhất một lần (hồ sơ
## `trum_da_gap`, bù bằng `trum_da_ha`) → vào thẳng phòng trùm với build ngẫu nhiên theo seed: số kỹ năng như khi tới phòng đó (8 trùm phụ,
## 16 trùm) rút theo `trong_so_bot` (BotBrain.auto_picks — cùng bộ chọn của bot, tất định theo seed), máu đầy, Long Khí 50, Mặt Trống và vũ
## khí đang có. **Không** thưởng, không thành tựu, không "lần đầu hạ trùm", không mở kỹ năng, không tính lượt (RunOverlay / KetThucLuot đọc
## `cai_dat_luat.luyen_trum`); không bảng Hồi sinh? (RunOverlay tự trả "Thôi" — lõi chỉ bỏ bảng cho thử thách ngày). Thắng / thua → Thư Tịch.
## Không đụng lõi: phòng / kỹ năng / Long Khí đi qua `go_loi` của tiêu đề (cùng đường cờ 07 §9.5 — nằm trong bản phát lại); trùm phụ hết
## lượt ngay khi hạ (`cai_dat_luat.het_sau` = phòng trùm phụ).
##
## Ví dụ:
##   LuyenTrum.available(Profile.data())                         # ["thuong_luong", "ngu_tinh"]
##   LuyenTrum.make_header(Profile.run_profile(), "ngu_tinh", 7, "lao_dong")

const LONG_KHI := 50.0
const SKILLS_SUB := 8
const SKILLS_BOSS := 16


## [{kind, chuong, sub_boss, phong}] mọi trùm phụ / trùm theo chương (assets/data/chuong.json).
static func bosses(rules: RulesData = null) -> Array:
	var rd := rules if rules != null else RulesData.get_default()
	var out: Array = []
	for n: Variant in Unlocks.built_chapters():
		var ch: Dictionary = rd.chapter(int(n))
		for pair: Array in [["trum_phu", true, "phu"], ["trum", false, "trum"]]:
			var k := str(ch.get(str(pair[0]), ""))
			if k == "":
				continue
			out.append({"kind": k, "chuong": int(n), "sub_boss": bool(pair[1]), "phong": room_of(ch, str(pair[2]), rd)})
	return out


static func room_of(ch: Dictionary, room_type: String, rd: RulesData) -> int:
	var order: Array = ch.get("thu_tu_phong", [])
	var i := order.find(room_type)
	if i >= 0:
		return i + 1
	return 10 if room_type == "phu" else int(rd.b("so_phong", 20.0))


static func boss(kind: String, rules: RulesData = null) -> Dictionary:
	for b: Variant in bosses(rules):
		if str((b as Dictionary)["kind"]) == kind:
			return b
	return {}


static func met(profile: Dictionary, kind: String) -> bool:
	return (profile.get("trum_da_gap", []) as Array).has(kind) or (profile.get("trum_da_ha", []) as Array).has(kind)


static func available(profile: Dictionary, rules: RulesData = null) -> PackedStringArray:
	var out := PackedStringArray()
	for b: Variant in bosses(rules):
		if met(profile, str((b as Dictionary)["kind"])):
			out.append(str((b as Dictionary)["kind"]))
	return out


## Trùm của một trang Thư Tịch (`trum_phu_<id>`, `trum_<id>`); "" nếu không phải trang trùm.
static func kind_of_page(page_id: String) -> String:
	var p := ThuTich.page(page_id)
	var mk: Dictionary = p.get("mo_khi", {})
	if str(mk.get("loai", "")) in ["ha_trum_phu", "ha_trum"]:
		return str(mk.get("id", ""))
	return ""


static func is_practice(header_or_rules: Dictionary) -> bool:
	var rs: Variant = header_or_rules.get("cai_dat_luat", header_or_rules)
	return rs is Dictionary and str((rs as Dictionary).get("luyen_trum", "")) != ""


## Tiêu đề lượt Luyện trùm. `run_profile` = Profile.run_profile(); `weapon` đã mở (người gọi kiểm). Kỹ năng rút bằng World nháp của chính
## tiêu đề (không go_loi) — đổi seed là đổi build.
static func make_header(run_profile: Dictionary, kind: String, seed_value: int, weapon: String, auto_dragon: bool = false,
		rules: RulesData = null) -> Dictionary:
	var b := boss(kind, rules)
	var st := RunState.new()
	st.seed_value = seed_value
	st.chapter = int(b.get("chuong", 1))
	st.difficulty = "thuong"
	st.weapon_id = weapon
	st.profile = run_profile.duplicate(true)
	st.rule_settings = {"hoa_rong_tu_dong": auto_dragon, "luot_dau_tien": false, "luyen_trum": kind}
	if bool(b.get("sub_boss", false)):
		st.rule_settings["het_sau"] = int(b.get("phong", 10))
	var n := SKILLS_SUB if bool(b.get("sub_boss", false)) else SKILLS_BOSS
	var picks := BotBrain.auto_picks(st.to_header(), n)
	st.debug = {"phong_dau": int(b.get("phong", 10)), "ky_nang": ",".join(picks), "long_khi": LONG_KHI}
	return st.to_header()
