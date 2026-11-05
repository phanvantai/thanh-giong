class_name ThuTich
extends RefCounted
## Thư Tịch — luật mở trang (docs/04 §5.1, 05 §4.11, 03 §1.2; dữ liệu `assets/data/thu_tich.json`, luồng R viết chữ). Story 004.
## Hàm tĩnh thuần trên Dictionary hồ sơ (Profile.data()): hồ sơ giữ `thu_tich` (trang đã mở) và `thu_tich_moi` (đã mở, chưa xem — chấm đỏ
## ở Làng, ô `o_moi`). Hai đường mở trang:
## - Theo sự kiện lõi trong lượt (`record_events`, RunOverlay gọi khi lượt có lưu): `gap_quai` ← ENEMY_SPAWN_STARTED.kind;
##   `ha_trum_phu` / `ha_trum` ← BOSS_DEFEATED.kind (04 §5.1: trùm mở khi HẠ lần đầu); `nhat_vo_so` ← PICKUP_COLLECTED vo_so;
##   `chim_lac.ky_nang` ← SKILL_TAKEN.id.
## - Theo trạng thái hồ sơ (`sync`, Làng / Thư Tịch gọi khi mở màn): `mo_vu_khi` ← `vu_khi` có khóa (Lao Đồng có sẵn → mở từ đầu);
##   `xem_tranh` ← `tranh_da_xem`; `khac_mat_trong` ← có ô Mặt Trống cấp ≥ 1; `chim_lac.vong_mat_trong` ← vòng đó đã mở (MatTrong.ring_open).
## Trang mở đầu `mo_dau` luôn mở, không tính vào số trang (`total()`), không vào hồ sơ.
## Chữ trang đọc theo ngôn ngữ từ chính dữ liệu ({vi, en}; en null → vi). Nhãn nguồn đọc theo từng trang (03 §1.2).
##
## Ví dụ:
##   ThuTich.sync(Profile.data())                       # ["vu_khi_lao_dong"] lần đầu — trang mới mở
##   ThuTich.record_events(Profile.data(), events)      # ["quai_tom_binh"] khi Tôm Binh hiện lần đầu
##   ThuTich.summary(Profile.data())                    # "2/41,moi:2"

const PATH := "res://assets/data/thu_tich.json"
## Số trang 1.0 (giữ làm hằng cho mã cũ đọc); số thật = `total()` (bản 1.1: 41 — docs/10 §4 #11).
const TOTAL := 30
const LABELS: PackedStringArray = ["tuong_truyen", "khao_co", "sang_tao", "chua_doi_chieu"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_data = parsed if parsed is Dictionary else {"nhom": [], "trang": [], "mo_dau": {}}
	return _data


## 5 nhóm theo thứ tự lưới: [{id, ten {vi, en}}].
static func groups() -> Array:
	return data().get("nhom", [])


## Trang đang có. Trang mang khóa "beta" (bản 1.1) chỉ có khi tính năng beta bật (TinhNangBeta, docs/10 §11) — tắt thì 30 trang như 1.0.
static func pages() -> Array:
	return TinhNangBeta.loc(data().get("trang", []))


## Trang mở đầu "Về những truyền thuyết này".
static func intro() -> Dictionary:
	return data().get("mo_dau", {})


static func page(id: String) -> Dictionary:
	if id == str(intro().get("id", "mo_dau")):
		return intro()
	for p: Variant in pages():
		if p is Dictionary and str((p as Dictionary).get("id", "")) == id:
			return p
	return {}


static func group_pages(group_id: String) -> Array:
	var out: Array = []
	for p: Variant in pages():
		if p is Dictionary and str((p as Dictionary).get("nhom", "")) == group_id:
			out.append(p)
	return out


static func is_unlocked(profile: Dictionary, id: String) -> bool:
	if id == str(intro().get("id", "mo_dau")):
		return true
	return (profile.get("thu_tich", []) as Array).has(id)


static func is_new(profile: Dictionary, id: String) -> bool:
	return (profile.get("thu_tich_moi", []) as Array).has(id)


static func count(profile: Dictionary) -> int:
	var n := 0
	for p: Variant in pages():
		if is_unlocked(profile, str((p as Dictionary).get("id", ""))):
			n += 1
	return n


static func new_count(profile: Dictionary) -> int:
	return (profile.get("thu_tich_moi", []) as Array).size()


## Mở trang `id` (thêm vào `thu_tich` + `thu_tich_moi`). true nếu trang mới mở. Không ghi đĩa — người gọi `Profile.save()`.
static func unlock(profile: Dictionary, id: String) -> bool:
	if page(id).is_empty() or is_unlocked(profile, id):
		return false
	if not (profile.get("thu_tich") is Array):
		profile["thu_tich"] = []
	if not (profile.get("thu_tich_moi") is Array):
		profile["thu_tich_moi"] = []
	(profile["thu_tich"] as Array).append(id)
	(profile["thu_tich_moi"] as Array).append(id)
	return true


## Đã xem trang (chạm vào ô): bỏ khỏi `thu_tich_moi`. true nếu có đổi.
static func mark_seen(profile: Dictionary, id: String) -> bool:
	var moi: Variant = profile.get("thu_tich_moi", [])
	if moi is Array and (moi as Array).has(id):
		(moi as Array).erase(id)
		return true
	return false


## Trang mà trạng thái hồ sơ hiện tại đã đủ điều kiện (vũ khí, tranh, Mặt Trống).
static func profile_ids(profile: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var vk: Dictionary = profile.get("vu_khi", {}) if profile.get("vu_khi") is Dictionary else {}
	var tranh: Array = profile.get("tranh_da_xem", []) if profile.get("tranh_da_xem") is Array else []
	var mt: Dictionary = profile.get("mat_trong", {}) if profile.get("mat_trong") is Dictionary else {}
	var carved := false
	for k: String in mt:
		if int(mt[k]) > 0:
			carved = true
	for p: Variant in pages():
		var pd: Dictionary = p
		var rule: Dictionary = pd.get("mo_khi", {}) if pd.get("mo_khi") is Dictionary else {}
		var ok := false
		match str(rule.get("loai", "")):
			"mo_vu_khi":
				ok = int(vk.get(str(rule.get("id", "")), 0)) > 0
			"xem_tranh":
				ok = tranh.has(str(rule.get("id", "")))
			"khac_mat_trong":
				ok = carved
			"chim_lac":
				ok = rule.has("vong_mat_trong") and MatTrong.ring_open(profile, int(rule["vong_mat_trong"]))
		if ok:
			out.append(str(pd.get("id", "")))
	return out


## Mở mọi trang mà hồ sơ đã đủ điều kiện. Trả các trang mới mở. Không ghi đĩa.
static func sync(profile: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for id in profile_ids(profile):
		if unlock(profile, id):
			out.append(id)
	return out


## Trang mà MỘT sự kiện lõi mở (không xét hồ sơ).
static func event_ids(e: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var typ := str(e.get("type", ""))
	for p: Variant in pages():
		var pd: Dictionary = p
		var rule: Dictionary = pd.get("mo_khi", {}) if pd.get("mo_khi") is Dictionary else {}
		var loai := str(rule.get("loai", ""))
		var ok := false
		match typ:
			Events.ENEMY_SPAWN_STARTED:
				ok = loai == "gap_quai" and str(rule.get("id", "")) == str(e.get("kind", ""))
			Events.BOSS_DEFEATED:
				var want := "ha_trum_phu" if bool(e.get("sub_boss", false)) else "ha_trum"
				ok = loai == want and str(rule.get("id", "")) == str(e.get("kind", ""))
			Events.PICKUP_COLLECTED:
				ok = loai == "nhat_vo_so" and str(e.get("kind", "vo_so")) == "vo_so"
			Events.SKILL_TAKEN:
				ok = loai == "chim_lac" and str(rule.get("ky_nang", "")) == str(e.get("id", ""))
		if ok:
			out.append(str(pd.get("id", "")))
	return out


## Mở trang theo một loạt sự kiện lõi. Trả các trang mới mở (theo thứ tự). Không ghi đĩa.
static func record_events(profile: Dictionary, events: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for e: Variant in events:
		if not (e is Dictionary):
			continue
		for id in event_ids(e as Dictionary):
			if unlock(profile, id):
				out.append(id)
	return out


## Chữ theo ngôn ngữ (`{vi, en}`; en null/thiếu → vi). "" nếu null.
static func text(d: Variant, lang: String = "") -> String:
	if not (d is Dictionary):
		return ""
	var l := lang if lang != "" else TranslationServer.get_locale().substr(0, 2)
	var v: Variant = (d as Dictionary).get(l)
	if v == null or str(v) == "":
		v = (d as Dictionary).get("vi")
	return "" if v == null else str(v)


static func page_name(id: String, lang: String = "") -> String:
	return text(page(id).get("ten"), lang)


static func group_name(group_id: String, lang: String = "") -> String:
	for g: Variant in groups():
		if g is Dictionary and str((g as Dictionary).get("id", "")) == group_id:
			return text((g as Dictionary).get("ten"), lang)
	return group_id


## Nhãn nguồn hiển thị (03 §1.2): khóa dịch `ui.thu_tich.nhan.<nhan>`; `chua_doi_chieu` chỉ hiện ở bản dev (chữ đỏ "Bản nháp"),
## bản release trả "" (build release đã lỗi ở kiem_du_lieu nếu còn nhãn này). null (trang mở đầu) → "".
static func label_text(nhan: Variant, dev: bool = OS.is_debug_build()) -> String:
	if nhan == null:
		return ""
	var n := str(nhan)
	if n == "chua_doi_chieu" and not dev:
		return ""
	var fb := {"tuong_truyen": "Tương truyền", "khao_co": "Theo khảo cổ", "sang_tao": "Sáng tạo của game",
		"chua_doi_chieu": "Bản nháp"}
	return UiKit.tr_or("ui.thu_tich.nhan." + n, str(fb.get(n, n)))


## Số trang (không kể trang mở đầu) = số mục `trang[]` của dữ liệu.
static func total() -> int:
	return pages().size()


## `kiem thu_tich`: "<đã mở>/<số trang>,moi:<chưa xem>".
static func summary(profile: Dictionary) -> String:
	return "%d/%d,moi:%d" % [count(profile), total(), new_count(profile)]


static func clear_cache() -> void:
	_data = {}
