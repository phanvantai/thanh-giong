class_name TranhTruyen
extends RefCounted
## Tranh truyện — luật lúc hiện + ghi `tranh_da_xem` (docs/03 §1.3, 05 §2, §4.13, §7.1; dữ liệu `assets/data/truyen.json`, luồng R viết
## lời). Hàm tĩnh thuần trên Dictionary hồ sơ (Profile.data()) — test được không cần cây cảnh. main.gd hỏi `chain(...)` ở ba chỗ của
## luồng người chơi rồi đưa danh sách id cho StoryViewer (src/ui/story_viewer.gd):
##   - mở app lần đầu, trước phòng 0 (`khoi_dong`: t1, 05 §7.1 bước 1);
##   - Chọn chương › VÀO lần đầu vào chương n (`truoc_chuong_<n>`: t3, t5, t9 → t10, t13 → t14);
##   - Kết quả › Về Làng sau lần thắng chương n ở Thường (`thang_chuong_<n>`: t2, t4, t6, t11, t15) — nối tiếp các tranh `sau_<tranh trước>`
##     (t6 → t7 → t8, t11 → t12, t15 → t16) và thẻ lời kết của thời điểm đó (ENDINGS: `ket` sau chương 3 — gặp Âu Cơ, AC2 story 006;
##     `ket_2` sau chương 4 — bản 1.1, docs/10 §4 #10; `ket_3` sau chương 5 — bản 1.2, docs/11 §2 #12).
## Mỗi tranh chỉ hiện lần đầu (đã có trong `tranh_da_xem` thì bỏ); xem lại trong Thư Tịch (03 §1.3). Xem xong / Bỏ qua → `mark_seen`
## ghi id vào `tranh_da_xem` (mở trang Thư Tịch `mo_trang` + trang có luật `xem_tranh`, 04 §5.1).
##
## Lời kết: khóa `ket` (và `ket_2` bản 1.1, `ket_3` bản 1.2) ở gốc truyen.json ({id, ten {vi,en}, loi {vi,en}, nhan, ...} như một tranh, `hinh` có thể null) — luồng R thêm.
## Chưa có khóa thì lời kết vẫn hiện (tiêu đề + lời cảm ơn + ghi công từ chuoi.csv, không lời truyện).
##
## Ví dụ:
##   TranhTruyen.chain(Profile.data(), "khoi_dong")        # ["t1_len_bo"] lần mở đầu tiên; [] khi đã xem
##   TranhTruyen.chain(Profile.data(), "thang_chuong_3")   # ["t6_chieng_trong", "t7_day_dan", "t8_au_co", "ket"]
##   TranhTruyen.chain(Profile.data(), "thang_chuong_4")   # ["t11_ben_yen", "t12_xam_minh", "ket_2"]
##   TranhTruyen.chain(Profile.data(), "thang_chuong_5")   # ["t15_thien_tuong", "t16_nui_soc", "ket_3"]
##   TranhTruyen.mark_seen(Profile.data(), "t1_len_bo")    # true (mới ghi) — người gọi Profile.save()

const PATH := "res://assets/data/truyen.json"
const ENDING_ID := "ket"
## Chương có lời kết `ket` của bản 1.0 (giữ nguyên ở 1.1 — docs/10 §4 #10).
const LAST_CHAPTER := 3
## Thời điểm → thẻ lời kết nối vào cuối chuỗi (khóa ở gốc truyen.json, chỉ hiện lần đầu như tranh). Thứ tự = thứ tự chương (hàng
## "Tranh truyện" ở Thư Tịch). Thẻ kết mang khóa "beta" chỉ nối vào chuỗi khi bản đó bật (`ending_enabled`).
const ENDINGS := {"thang_chuong_3": "ket", "thang_chuong_4": "ket_2", "thang_chuong_5": "ket_3"}
const LABELS: PackedStringArray = ["tuong_truyen", "khao_co", "sang_tao", "chua_doi_chieu"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_data = parsed if parsed is Dictionary else {"tranh": []}
	return _data


## Thay dữ liệu (test); {} = nạp lại từ PATH.
static func use_data(d: Dictionary) -> void:
	_data = d.duplicate(true)


static func clear_cache() -> void:
	_data = {}


## Các tranh theo `thu_tu`.
static func pictures() -> Array:
	var out: Array = []
	for p: Variant in data().get("tranh", []):
		if p is Dictionary and TinhNangBeta.cho_phep(p):   # t9–t12 (bản 1.1) chỉ khi tính năng beta bật
			out.append(p)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("thu_tu", 0)) < int(b.get("thu_tu", 0)))
	return out


## Lời kết `id` ("ket" | "ket_2" | "ket_3"): khóa cùng tên ở gốc; không có thì một mục `tranh[]` có id / luc_hien đó; không có nữa thì {} (main
## vẫn hiện lời kết rỗng).
static func ending(id: String = ENDING_ID) -> Dictionary:
	var k: Variant = data().get(id)
	if k is Dictionary:
		var d := (k as Dictionary).duplicate(true)
		d["id"] = id
		return d
	for p: Dictionary in pictures():
		if str(p.get("id", "")) == id or str(p.get("luc_hien", "")) == id:
			var d2 := p.duplicate(true)
			d2["id"] = id
			return d2
	return {}


## Id là một thẻ lời kết (StoryViewer dựng thẻ kết: cảm ơn + ghi công + nút cuối).
static func is_ending(id: String) -> bool:
	return id != "" and ENDINGS.values().has(id)


static func has_ending_entry() -> bool:
	return not ending().is_empty()


## Một mục theo id (tranh hoặc "ket"); {} nếu không có.
static func entry(id: String) -> Dictionary:
	if is_ending(id):
		var e := ending(id)
		return e if not e.is_empty() else {"id": id}
	for p: Dictionary in pictures():
		if str(p.get("id", "")) == id:
			return p
	return {}


## "t6_chieng_trong" → "t6" (luc_hien `sau_t6`).
static func short_id(id: String) -> String:
	return id.get_slice("_", 0)


static func is_seen(profile: Dictionary, id: String) -> bool:
	var arr: Variant = profile.get("tranh_da_xem", [])
	return arr is Array and (arr as Array).has(id)


## Id các tranh có `luc_hien` == `moment` (theo thứ tự kể), kể cả đã xem.
static func at_moment(moment: String) -> PackedStringArray:
	var out := PackedStringArray()
	for p: Dictionary in pictures():
		if str(p.get("luc_hien", "")) == moment:
			out.append(str(p.get("id", "")))
	return out


## Chuỗi hiện ở thời điểm `moment` (chưa xem): các tranh của `moment`, mỗi tranh kéo theo các tranh `sau_<nó>`; thời điểm có trong
## ENDINGS thêm thẻ lời kết của nó (chưa xem: "ket" sau chương 3, "ket_2" sau chương 4, "ket_3" sau chương 5; thẻ của bản beta đang tắt
## thì không). [] nếu không có gì mới.
static func chain(profile: Dictionary, moment: String) -> PackedStringArray:
	var all := PackedStringArray()
	var queue := at_moment(moment)
	while not queue.is_empty():
		var id := queue[0]
		queue.remove_at(0)
		if all.has(id):
			continue
		all.append(id)
		var after := at_moment("sau_" + short_id(id))
		after.append_array(queue)
		queue = after
	if ENDINGS.has(moment) and ending_enabled(str(ENDINGS[moment])):
		all.append(str(ENDINGS[moment]))
	var out := PackedStringArray()
	for id in all:
		if not is_seen(profile, id):
			out.append(id)
	return out


## Ghi đã xem `id` (tranh hoặc "ket") + mở trang Thư Tịch liên quan. true nếu có đổi. Không ghi đĩa — người gọi `Profile.save()`.
static func mark_seen(profile: Dictionary, id: String) -> bool:
	if id == "" or is_seen(profile, id):
		return false
	if not (profile.get("tranh_da_xem") is Array):
		profile["tranh_da_xem"] = []
	(profile["tranh_da_xem"] as Array).append(id)
	var page := str(entry(id).get("mo_trang", ""))
	if page != "" and page != "<null>":
		ThuTich.unlock(profile, page)
	ThuTich.sync(profile)
	return true


## Đã xem, theo thứ tự kể (+ các thẻ lời kết đã xem, "ket", "ket_2", "ket_3") — hàng "Tranh truyện" ở Thư Tịch.
static func seen_ids(profile: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for p: Dictionary in pictures():
		var id := str(p.get("id", ""))
		if is_seen(profile, id):
			out.append(id)
	for k: String in ending_ids():
		if is_seen(profile, k):
			out.append(k)
	return out


## Các thẻ lời kết theo thứ tự chương ("ket", "ket_2", "ket_3"), bỏ thẻ của bản beta đang tắt.
static func ending_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for m: String in ENDINGS:
		if ending_enabled(str(ENDINGS[m])):
			out.append(str(ENDINGS[m]))
	return out


## Thẻ lời kết `id` dùng được theo công tắc beta (khóa "beta" ở mục gốc truyen.json, vd. `ket_3` mang "1.2"); thẻ không có mục → true.
static func ending_enabled(id: String) -> bool:
	return TinhNangBeta.cho_phep(data().get(id))


## Lời kết (lần đầu) — dùng nhạc kết thay nhạc Làng: các mục `sau_*` (t7, t8, t10, t12, t14, t16) và thẻ lời kết.
static func is_ending_part(id: String) -> bool:
	if is_ending(id):
		return true
	return str(entry(id).get("luc_hien", "")).begins_with("sau_")


## Đường dẫn hình `res://assets/<hinh>`; "" nếu không có trường hoặc tệp chưa có (họa sĩ vẽ sau → thẻ chỉ có chữ).
static func image_path(e: Dictionary) -> String:
	var h: Variant = e.get("hinh")
	if h == null or str(h) == "":
		return ""
	var p := "res://assets/" + str(h)
	return p if ResourceLoader.exists(p) else ""


## `kiem tranh_da_xem`: "t1_len_bo,t2_ba_khuc" | "-".
static func summary(profile: Dictionary) -> String:
	var arr: Variant = profile.get("tranh_da_xem", [])
	if not (arr is Array) or (arr as Array).is_empty():
		return "-"
	var s := PackedStringArray()
	for v: Variant in arr:
		s.append(str(v))
	return ",".join(s)
