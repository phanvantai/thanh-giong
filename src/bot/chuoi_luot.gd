class_name ChuoiLuot
extends RefCounted
## Mô phỏng chuỗi lượt (docs/07 §9.3, 04 §9; story 006 AC5) — phần luật thuần trên Dictionary hồ sơ, test được không cần chạy lượt
## (tests/test_chuoi_luot.gd). `tools/mo_phong.gd --chuoi-luot=N` gọi các hàm này giữa các lượt bot:
##   1. `pick_mode(ho_so)` chọn chương / độ khó như người chơi: chương Thường cao nhất đã mở mà chưa thắng; thắng đủ 3 chương Thường thì
##      Ác Mộng thấp nhất chưa thắng; xong cả 3 Ác Mộng thì Ác Mộng chương 3 (đánh tiếp kiếm vỏ sò).
##   2. `apply_run(ho_so, r, ads)` cộng vỏ sò mang về (`r.vo_so_cuoi` — đúng như màn Kết quả: chỉ vỏ sò nhặt trong lượt), "+50% vỏ sò"
##      (04 §2.1 `thuong_them`, `RunOverlay.bonus_shells`) khi `ads` = "moi_luot", ghi thắng chương (mở chương sau / Nỏ, Rìu, Long Châu
##      ở Lò Đúc), trùm hạ lần đầu → mở kỹ năng có `mo_khoa` = id trùm (ky_nang.json).
##   3. `spend(ho_so, policy)` — "tham_lam": lặp mua thứ RẺ NHẤT đang mua được (hòa giá: ô Mặt Trống vòng thấp trước, rồi theo thứ tự
##      mat_trong.json; rồi vũ khí theo Unlocks.WEAPONS, vũ khí đang dùng trước) tới khi hết tiền; "khong": không tiêu.
##   4. `milestones(ho_so)` → mốc 04 §9 vừa đạt (id trong MOC).
## Ví dụ:
##   var p := ChuoiLuot.new_profile()
##   var m := ChuoiLuot.pick_mode(p)            # {"chuong": 1, "do_kho": "thuong"}
##   ChuoiLuot.apply_run(p, {"vo_so_cuoi": 230, "ket_qua": "thua", "trum": [], "chuong": 1, "do_kho": "thuong"}, "khong")
##   ChuoiLuot.spend(p, "tham_lam")             # ["mt_mau"] (150 sò)

## Mốc 04 §9 theo thứ tự: id → [giờ thấp, giờ cao, vỏ sò đã tiêu ước].
const MOC := {
	"thang_c1": [0.5, 1.0, 1000],
	"thang_c2": [2.5, 4.0, 7000],
	"thang_c3": [6.0, 8.0, 16000],
	"ac_mong_3": [18.0, 24.0, 70000],
	"day_du": [25.0, 30.0, 99200],
}
const MOC_IDS: PackedStringArray = ["thang_c1", "thang_c2", "thang_c3", "ac_mong_3", "day_du"]


## Hồ sơ trống như lần đầu mở game (Profile.defaults) + bộ đếm của chuỗi (`da_tieu` = tổng vỏ sò đã tiêu).
static func new_profile() -> Dictionary:
	var p := Profile.defaults()
	p["da_tieu"] = 0
	return p


static func _won(p: Dictionary, key: String, n: int) -> bool:
	for v: Variant in p.get(key, []):
		if int(v) == n:
			return true
	return false


static func pick_mode(p: Dictionary) -> Dictionary:
	for n in range(1, Unlocks.CHAPTER_COUNT + 1):
		if not _won(p, "chuong_thang", n):
			return {"chuong": n, "do_kho": "thuong"}
	for n in range(1, Unlocks.CHAPTER_COUNT + 1):
		if not _won(p, "ac_mong_thang", n):
			return {"chuong": n, "do_kho": "ac_mong"}
	return {"chuong": Unlocks.CHAPTER_COUNT, "do_kho": "ac_mong"}


## Phần hồ sơ vào tiêu đề lượt (như Profile.run_profile).
static func run_profile(p: Dictionary) -> Dictionary:
	return {"mat_trong": (p["mat_trong"] as Dictionary).duplicate(true), "vu_khi": (p["vu_khi"] as Dictionary).duplicate(true),
		"ky_nang_mo": (p["ky_nang_mo"] as Array).duplicate(true)}


## Cộng kết quả một lượt vào hồ sơ. `r` = kết quả BotSim.run (dùng `vo_so_cuoi`, `ket_qua`, `trum[].kind/thang`, `chuong`, `do_kho`).
## Trả số vỏ sò cộng vào (đã gồm phần quảng cáo).
static func apply_run(p: Dictionary, r: Dictionary, ads: String, rules: RulesData = null) -> int:
	var shells := maxi(0, int(r.get("vo_so_cuoi", 0)))
	var gain := shells
	if ads == "moi_luot":
		gain += floori(float(shells) * 0.5)
	p["vo_so"] = int(p.get("vo_so", 0)) + gain
	p["so_luot"] = int(p.get("so_luot", 0)) + 1
	var ch := int(r.get("chuong", 1))
	if str(r.get("ket_qua", "")) == "thang":
		var key := "ac_mong_thang" if str(r.get("do_kho", "thuong")) == "ac_mong" else "chuong_thang"
		if not _won(p, key, ch):
			(p[key] as Array).append(ch)
	var rd := rules if rules != null else RulesData.get_default()
	for b: Variant in r.get("trum", []):
		if not (b is Dictionary) or not bool((b as Dictionary).get("thang", false)):
			continue
		var bid := str((b as Dictionary).get("kind", ""))
		if not (p["trum_da_ha"] as Array).has(bid):
			(p["trum_da_ha"] as Array).append(bid)
		for sid: String in rd.skills:
			if str((rd.skills[sid] as Dictionary).get("mo_khoa", "")) == bid and not (p["ky_nang_mo"] as Array).has(sid):
				(p["ky_nang_mo"] as Array).append(sid)
	for wid in Unlocks.WEAPONS:
		LoDuc.unlock(p, wid, rd)
	return gain


## Tiêu vỏ sò theo `policy`. Trả danh sách đã mua theo thứ tự ("mt_mau", "vk:lao_dong", …).
static func spend(p: Dictionary, policy: String, weapon: String = "lao_dong", rules: RulesData = null) -> PackedStringArray:
	var out := PackedStringArray()
	if policy != "tham_lam":
		return out
	var rd := rules if rules != null else RulesData.get_default()
	var weapons: Array = [weapon]
	for wid in Unlocks.WEAPONS:
		if wid != weapon:
			weapons.append(wid)
	for _guard in 200:
		var best := ""
		var best_cost := 1 << 30
		var have := int(p.get("vo_so", 0))
		for id in MatTrong.ids(rd):
			if MatTrong.state(p, id, rd) != MatTrong.OK:
				continue
			var c := MatTrong.next_cost(p, id, rd)
			if c >= 0 and c <= have and c < best_cost:
				best_cost = c
				best = id
		for wid: String in weapons:
			var c := LoDuc.next_cost(p, wid, rd)
			if c >= 0 and c <= have and c < best_cost:
				best_cost = c
				best = "vk:" + wid
		if best == "":
			break
		var ok := LoDuc.upgrade(p, best.substr(3), rd) if best.begins_with("vk:") else MatTrong.carve(p, best, rd)
		if not ok:
			break
		p["da_tieu"] = int(p.get("da_tieu", 0)) + best_cost
		out.append(best)
	return out


## Mặt Trống đủ mọi ô và 4 vũ khí cấp tối đa.
static func complete(p: Dictionary, rules: RulesData = null) -> bool:
	var rd := rules if rules != null else RulesData.get_default()
	if not MatTrong.complete(p, rd):
		return false
	for wid in Unlocks.WEAPONS:
		if rd.weapons.has(wid) and LoDuc.level(p, wid) < LoDuc.max_level(wid, rd):
			return false
	return true


## Mốc đã đạt theo hồ sơ hiện tại (không kể đã ghi trước đó).
static func milestones(p: Dictionary, rules: RulesData = null) -> PackedStringArray:
	var out := PackedStringArray()
	if _won(p, "chuong_thang", 1):
		out.append("thang_c1")
	if _won(p, "chuong_thang", 2):
		out.append("thang_c2")
	if _won(p, "chuong_thang", 3):
		out.append("thang_c3")
	if _won(p, "ac_mong_thang", 1) and _won(p, "ac_mong_thang", 2) and _won(p, "ac_mong_thang", 3):
		out.append("ac_mong_3")
	if complete(p, rules):
		out.append("day_du")
	return out
