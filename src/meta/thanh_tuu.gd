class_name ThanhTuu
extends RefCounted
## 28 thành tựu (25 của docs/04 §5.2 + tt26–tt28 chương 4 của bản 1.1, docs/10; 05 §4.11; dữ liệu `assets/data/thanh_tuu.json`, chữ ở localization/chuoi.csv `thanh_tuu.<id>.*`). Story 007.
## Hàm tĩnh thuần trên Dictionary hồ sơ (Profile.data()). Hồ sơ `thanh_tuu` = {id: {"xong": bool, "nhan": bool}} (04 §8); `nhan` = đã bấm
## "Nhận" lấy ngọc (05 §4.11: "nút Nhận khi xong"). Hai đường xong:
## - Theo hồ sơ (`sync`): hướng dẫn xong, thắng chương / Ác Mộng, đếm cộng dồn `dem.*`, Mặt Trống, vũ khí, Thư Tịch. Làng / màn Thành tựu /
##   kết thúc lượt gọi.
## - Trong một lượt (`record_run`): bản tổng kết TheoDoiLuot.tong_ket() — Sắt nung, Hồ Tinh pha 3 sạch, phá giáp Mộc Tinh, Song Kỹ, 5 hành,
##   100 "Né!", Một lao, Không cần phúc. Luyện trùm không gọi (02 §9: không tính thành tựu).
##
## Ví dụ:
##   ThanhTuu.sync(Profile.data())              # ["tt01"] — vừa xong
##   ThanhTuu.claim(Profile.data(), "tt01")     # 10 (ngọc cộng vào hồ sơ)
##   ThanhTuu.summary(Profile.data())           # "xong:1/28,nhan:1"

const PATH := "res://assets/data/thanh_tuu.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_data = parsed if parsed is Dictionary else {"nhom": [], "thanh_tuu": []}
	return _data


static func clear_cache() -> void:
	_data = {}


## Thành tựu đang có. Mục mang khóa "beta" (tt26–tt28, bản 1.1) chỉ có khi tính năng beta bật (TinhNangBeta) — tắt thì 25 như 1.0.
static func defs() -> Array:
	return TinhNangBeta.loc(data().get("thanh_tuu", []))


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for a: Variant in defs():
		out.append(str((a as Dictionary).get("id", "")))
	return out


static func def(id: String) -> Dictionary:
	for a: Variant in defs():
		if str((a as Dictionary).get("id", "")) == id:
			return a
	return {}


static func gems(id: String) -> int:
	return int(def(id).get("ngoc", 0))


static func group(id: String) -> String:
	return str(def(id).get("nhom", ""))


static func title(id: String) -> String:
	return UiKit.tr_or("thanh_tuu.%s.ten" % id, id)


static func desc(id: String) -> String:
	return UiKit.tr_or("thanh_tuu.%s.mo_ta" % id, "")


static func flavour(id: String) -> String:
	return UiKit.tr_or("thanh_tuu.%s.loi" % id, "")


static func _store(profile: Dictionary) -> Dictionary:
	if not (profile.get("thanh_tuu") is Dictionary):
		profile["thanh_tuu"] = {}
	return profile["thanh_tuu"]


static func is_done(profile: Dictionary, id: String) -> bool:
	var e: Variant = (profile.get("thanh_tuu", {}) as Dictionary).get(id)
	return e is Dictionary and bool((e as Dictionary).get("xong", false))


static func is_claimed(profile: Dictionary, id: String) -> bool:
	var e: Variant = (profile.get("thanh_tuu", {}) as Dictionary).get(id)
	return e is Dictionary and bool((e as Dictionary).get("nhan", false))


## Đánh dấu xong (chưa nhận). Trả true nếu mới xong.
static func complete(profile: Dictionary, id: String) -> bool:
	if def(id).is_empty() or is_done(profile, id):
		return false
	_store(profile)[id] = {"xong": true, "nhan": false}
	return true


## Bấm "Nhận": cộng ngọc vào hồ sơ, trả số ngọc (0 nếu chưa xong / đã nhận). Không ghi đĩa — người gọi `Profile.save()`.
static func claim(profile: Dictionary, id: String) -> int:
	if not is_done(profile, id) or is_claimed(profile, id):
		return 0
	_store(profile)[id] = {"xong": true, "nhan": true}
	var n := gems(id)
	profile["ngoc_trai"] = int(profile.get("ngoc_trai", 0)) + n
	return n


## Số thành tựu xong mà chưa nhận (chấm đỏ ô Thành tựu ở Làng).
static func claimable_count(profile: Dictionary) -> int:
	var n := 0
	for id in ids():
		if is_done(profile, id) and not is_claimed(profile, id):
			n += 1
	return n


static func done_count(profile: Dictionary) -> int:
	var n := 0
	for id in ids():
		if is_done(profile, id):
			n += 1
	return n


## Tiến độ [hiện có, cần] để vẽ thanh (05 §4.11). Thành tựu một lần (trong lượt / cờ): [0 hoặc 1, 1]. Đã xong → [cần, cần].
static func progress(profile: Dictionary, id: String) -> Array:
	var c: Dictionary = def(id).get("dieu_kien", {})
	var need := maxi(1, int(c.get("can", 1)))
	var cur := 0
	match str(c.get("loai", "")):
		"dem":
			cur = int((profile.get("dem", {}) as Dictionary).get(str(c.get("dem", "")), 0))
		"thu_tich":
			cur = ThuTich.count(profile)
		"so_vu_khi":
			cur = (profile.get("vu_khi", {}) as Dictionary).size()
		"vu_khi_cap":
			for v: Variant in (profile.get("vu_khi", {}) as Dictionary).values():
				cur = maxi(cur, int(v))
		"mat_trong_vong":
			var ring := MatTrong.ring_ids(int(c.get("vong", 1)))
			need = maxi(1, ring.size())
			for mid in ring:
				if MatTrong.level(profile, mid) >= MatTrong.max_level(mid):
					cur += 1
		"mat_trong_du":
			var all := MatTrong.ids()
			need = maxi(1, all.size())
			for mid in all:
				if MatTrong.level(profile, mid) >= MatTrong.max_level(mid):
					cur += 1
		"trong_luot":
			if c.has("dem"):
				need = maxi(1, int(c.get("can", 1)))
				cur = 0   # chỉ trong một lượt — không cộng dồn
	if is_done(profile, id):
		cur = need
	return [mini(cur, need), need]


## Điều kiện theo hồ sơ đã đạt chưa (thành tựu `trong_luot` luôn false ở đây).
static func met_by_profile(profile: Dictionary, id: String) -> bool:
	var c: Dictionary = def(id).get("dieu_kien", {})
	match str(c.get("loai", "")):
		"huong_dan_xong":
			return bool(profile.get("huong_dan_xong", false))
		"thang_chuong":
			return Unlocks.chapter_won(profile, int(c.get("chuong", 0)))
		"thang_ac_mong":
			return Unlocks.nightmare_won(profile, int(c.get("chuong", 0)))
		"trong_luot":
			return false
	var p := progress(profile, id)
	return int(p[0]) >= int(p[1])


## Xong mọi thành tựu đạt theo hồ sơ; trả id vừa xong (Làng / màn Thành tựu / kết thúc lượt gọi).
static func sync(profile: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for id in ids():
		if not is_done(profile, id) and met_by_profile(profile, id) and complete(profile, id):
			out.append(id)
	return out


## Thành tựu trong một lượt từ bản tổng kết TheoDoiLuot (`{"dem": {...}, "co": {...}}`); trả id vừa xong.
static func record_run(profile: Dictionary, tong_ket: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var dem: Dictionary = tong_ket.get("dem", {})
	var co: Dictionary = tong_ket.get("co", {})
	for id in ids():
		if is_done(profile, id):
			continue
		var c: Dictionary = def(id).get("dieu_kien", {})
		var loai := str(c.get("loai", ""))
		if loai == "dem" and dem.has(str(c.get("dem", "")) + "_max"):
			# Chuỗi có thể đứt trước khi hết lượt (Không xước: 10 phòng sạch liền): đỉnh trong lượt cũng tính.
			if int(dem[str(c["dem"]) + "_max"]) >= int(c.get("can", 1)) and complete(profile, id):
				out.append(id)
			continue
		if loai != "trong_luot":
			continue
		var ok := false
		if c.has("dem"):
			ok = int(dem.get(str(c["dem"]), 0)) >= int(c.get("can", 1))
		elif c.has("co"):
			ok = bool(co.get(str(c["co"]), false))
		if ok and complete(profile, id):
			out.append(id)
	return out


## `kiem thanh_tuu`: "xong:<n>/<số thành tựu>,nhan:<n>" (+ ",cho:<id…>" thành tựu xong chưa nhận).
static func summary(profile: Dictionary) -> String:
	var claimed := 0
	var waiting := PackedStringArray()
	for id in ids():
		if is_claimed(profile, id):
			claimed += 1
		elif is_done(profile, id):
			waiting.append(id)
	var s := "xong:%d/%d,nhan:%d" % [done_count(profile), ids().size(), claimed]
	if not waiting.is_empty():
		s += ",cho:" + "+".join(waiting)
	return s
