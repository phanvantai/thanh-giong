class_name Unlocks
extends RefCounted
## Mở dần tính năng và mở chương (docs/05 §7.2, §2; docs/02 §9 bảng chế độ; docs/04 §8 "Mở app có luot_choi.txt → Làng").
## Hàm tĩnh thuần trên một Dictionary hồ sơ (Profile.data()) — test được không cần cây cảnh. Làng / Chọn chương / main.gd đọc ở đây,
## không tự tính lại luật.
##
## Ví dụ:
##   Unlocks.features(Profile.data())            # ["chon_chuong", "mat_trong", "thu_tich"] sau lượt 1
##   Unlocks.chapter_state(Profile.data(), 2)    # "khoa" (chưa thắng chương 1) | "sap_co" (đã mở nhưng chưa làm nội dung) | "mo"
##   Unlocks.boot_target(Profile.data(), SaveIO.has_run())   # "luot" (lần mở đầu tiên, 05 §7.1) | "lang"

const CHAPTERS_PATH := "res://assets/data/chuong.json"
## Số chương tối đa (bản 1.1: 4 — chương 4 "Phong Châu", docs/10 §4 #3; bản 1.2: 5 — chương 5 "Vũ Ninh", docs/11 §2 #1). Số thẻ thật
## ở Chọn chương = `chapter_count()` (tính năng beta tắt → 3). Chương chưa có hàng trong chuong.json → "sap_co".
const CHAPTER_COUNT := 5
const LO_DUC_SHELLS := 600          # 05 §7.2: "Lần đầu có thể nâng vũ khí (mở Nỏ, hoặc có ≥ 600 sò)" — giá nâng cấp 2 (04 §4)

## Tính năng của Làng theo thứ tự hiện (nhà trong cảnh trước, ô lưới dưới sau) và số lượt đã chơi cần có (05 §7.2).
const FEATURE_RUNS := {
	"chon_chuong": 0,
	"mat_trong": 1, "thu_tich": 1,
	"thu_thach": 2, "thanh_tuu": 2, "trang_phuc": 2,
	"cua_hang": 3, "ruong": 3,
}
## Nhà trong cảnh Làng (ui/man/lang_nha.png) — còn lại là ô lưới dưới (ui/man/lang_o.png).
const HOUSES: PackedStringArray = ["chon_chuong", "mat_trong", "lo_duc", "thu_tich"]
const GRID: PackedStringArray = ["thanh_tuu", "trang_phuc", "thu_thach", "ruong", "cua_hang"]
## Vũ khí theo thứ tự hàng chọn (02 §6, 05 §4.3).
const WEAPONS: PackedStringArray = ["lao_dong", "no_dong", "riu_xeo", "long_chau"]

static var _built_cache: Array = []


## Tính năng đang hiện ở Làng (05 §7.2; ô chưa mở không hiện — 05 §4.2). Thứ tự: HOUSES rồi GRID.
static func features(profile: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for id in HOUSES + GRID:
		if is_feature_open(profile, id):
			out.append(id)
	return out


static func is_feature_open(profile: Dictionary, id: String) -> bool:
	if id == "lo_duc":
		return forge_open(profile)
	return int(profile.get("so_luot", 0)) >= int(FEATURE_RUNS.get(id, 999))


## Lò Đúc (05 §7.2): đã mở vũ khí thứ hai, đã nâng cấp vũ khí nào đó, có vũ khí đủ điều kiện mở (Nỏ: thắng chương 1 — LoDuc), hoặc
## đang có ≥ 600 vỏ sò.
static func forge_open(profile: Dictionary) -> bool:
	var vk: Dictionary = profile.get("vu_khi", {})
	if vk.size() > 1:
		return true
	for id: String in vk:
		if int(vk[id]) > 1:
			return true
	for id in WEAPONS:
		if LoDuc.state(profile, id) == LoDuc.CAN_UNLOCK:
			return true
	return int(profile.get("vo_so", 0)) >= LO_DUC_SHELLS


## Chương đã có nội dung chơi được (`assets/data/chuong.json` › chuong[].id). Chương mang khóa "beta" chỉ có khi tính năng beta bật
## (TinhNangBeta, docs/10 §11) — tắt thì như 1.0: [1, 2, 3].
static func built_chapters() -> Array:
	if _built_cache.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHAPTERS_PATH)) if FileAccess.file_exists(CHAPTERS_PATH) else null
		if parsed is Dictionary:
			for c: Variant in (parsed as Dictionary).get("chuong", []):
				if c is Dictionary and TinhNangBeta.cho_phep(c):
					_built_cache.append(int((c as Dictionary).get("id", 0)))
		if _built_cache.is_empty():
			_built_cache.append(1)
	return _built_cache


static func clear_cache() -> void:
	_built_cache.clear()


## Thẻ ở Chọn chương = các chương có nội dung theo thứ tự (beta tắt hết → [1, 2, 3] như 1.0; chỉ bật "1.2" → [1, 2, 3, 5]).
static func card_chapters() -> Array:
	var out := built_chapters().duplicate()
	out.sort()
	return out


## Số thẻ ở Chọn chương (= card_chapters().size()).
static func chapter_count() -> int:
	return card_chapters().size()


## Chương có nội dung liền trước chương `n` (0 nếu không có). Chương mở khi thắng chương này ở Thường.
static func previous_chapter(n: int) -> int:
	var prev := 0
	for c: Variant in card_chapters():
		if int(c) < n and int(c) > prev:
			prev = int(c)
	return prev


## Luật mở chương (02 §9): chương 1 có sẵn, mỗi chương mở khi thắng ở Thường chương CÓ NỘI DUNG liền trước (beta tắt bản 1.1
## mà bật 1.2 → chương 5 mở khi thắng chương 3; docs/10 §11) (chương 4: thắng chương 3 Thường; Ác Mộng
## chương 4 mở khi thắng chương 4 — `nightmare_available`, docs/10 §4 #3). Bản 1.2 (docs/11 §2 #10): chương ĐÃ THẮNG thì luôn mở — tắt
## bản 1.1 sau khi đã thắng chương 5 qua chương 4 vẫn giữ chương 5 mở (hai bản bật / tắt độc lập).
static func chapter_unlocked(profile: Dictionary, n: int) -> bool:
	if n <= 1 or chapter_won(profile, n):
		return true
	var prev := previous_chapter(n)
	if prev == 0 or not built_chapters().has(n):
		prev = n - 1   # chương chưa có nội dung (sap_co) / không có chương trước: luật gốc
	return _has_int(profile.get("chuong_thang", []), prev)


## "mo" chơi được · "khoa" chưa thắng chương trước (thẻ tối + "Thắng chương trước để mở") · "sap_co" đã mở theo luật nhưng chưa có nội dung.
static func chapter_state(profile: Dictionary, n: int) -> String:
	if not chapter_unlocked(profile, n):
		return "khoa"
	return "mo" if built_chapters().has(n) else "sap_co"


static func chapter_won(profile: Dictionary, n: int) -> bool:
	return _has_int(profile.get("chuong_thang", []), n)


static func nightmare_won(profile: Dictionary, n: int) -> bool:
	return _has_int(profile.get("ac_mong_thang", []), n)


## Công tắc Thường / Ác Mộng chỉ hiện khi chương đã thắng ở Thường (05 §4.3, §7.2).
static func nightmare_available(profile: Dictionary, n: int) -> bool:
	return chapter_won(profile, n)


## Kỷ lục phòng xa nhất ở Thường của chương n (04 §8 `ky_luc_phong`).
static func best_room(profile: Dictionary, n: int) -> int:
	return int((profile.get("ky_luc_phong", {}) as Dictionary).get(str(n), 0))


## Cấp vũ khí (0 = chưa mở).
static func weapon_level(profile: Dictionary, id: String) -> int:
	return int((profile.get("vu_khi", {}) as Dictionary).get(id, 0))


## Màn đầu khi mở app (05 §2, §7.1): chưa từng chơi lượt nào và không có lượt dở → vào thẳng lượt (không menu); còn lại → Làng.
static func boot_target(profile: Dictionary, has_saved_run: bool) -> String:
	if int(profile.get("so_luot", 0)) == 0 and not has_saved_run:
		return "luot"
	return "lang"


## Lượt mở từ đường "lần đầu" có phòng 0 hướng dẫn không (05 §7.1): đúng lần mở đầu tiên (`boot_target` "luot") và chưa xong phòng 0
## (`huong_dan_xong`). Đã qua phòng 0 mà chưa hết lượt nào (vd. bỏ lượt dở sau phòng 1) → lượt thường, không chiếu lại phòng 0.
static func tutorial_on_boot(profile: Dictionary, has_saved_run: bool) -> bool:
	return boot_target(profile, has_saved_run) == "luot" and not bool(profile.get("huong_dan_xong", false))


## Mũi tên chỉ đường ở Làng (05 §7.1 bước 6): sau lượt đầu tiên, chưa khắc ô Mặt Trống nào → chỉ "mat_trong" (ô gợi ý `mt_mau`, giá 150);
## đã khắc ô đầu tiên → "" (không mũi tên). Village vẽ mũi tên trên nhà này, Mặt Trống nhấp sáng ô `village_pointer_cell()`.
static func village_pointer(profile: Dictionary) -> String:
	if int(profile.get("so_luot", 0)) >= 1 and MatTrong.summary(profile) == "-":
		return "mat_trong"
	return ""


static func village_pointer_cell() -> String:
	return "mt_mau"


static func _has_int(arr: Variant, n: int) -> bool:
	if not (arr is Array):
		return false
	for v: Variant in arr:
		if int(v) == n:
			return true
	return false
