class_name Profile
extends RefCounted
## Hồ sơ người chơi `user://ho_so.json` (docs/04 §8) — KHUNG M0b của luồng F: đủ khóa `save_version = 1`, đọc/ghi an toàn
## (qua SaveIO.write_text_safe / read_safe: .tmp → đổi tên, giữ .bak; đọc lỗi thì lấy .bak, bản hỏng cất .hong), chuyển đổi save_version (migrate), cài đặt, phần hồ sơ đưa vào tiêu đề lượt.
## M2 thêm: hàm chuyển đổi save_version, kinh tế, mở khóa. Story 007 (v2): thành tựu (ThanhTuu), trang phục (TrangPhuc), thử thách ngày
## (ThuThach), rương ngày (RuongNgay), phần hồ sơ sau lượt (KetThucLuot), cài đặt Giảm chuyển động.
## Lớp tĩnh nạp lười (test headless dùng được).

const SAVE_VERSION := 2   # 2 = story 007: thu_tich_moc, cai_dat.giam_chuyen_dong, id trang phục 04 §6 (tp_*), trum_da_gap bù từ trum_da_ha
const FILE_NAME := "ho_so.json"

static var _data: Dictionary = {}
static var _loaded: bool = false
## Nguồn của lần nạp gần nhất (SaveIO.read_safe): "chinh" | "bak" | "moi" | "moi_hong".
static var last_load_source: String = ""
## Các bước chuyển đổi đã chạy ở lần nạp gần nhất, vd. [0] = 0 → 1 (test 07 §9.6 đọc).
static var last_migration: Array = []


## Hồ sơ trống (mẫu chuẩn sẽ là tests/ho_so/trong.json — luồng C/F).
static func defaults() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"vo_so": 0,
		"ngoc_trai": 0,
		"mat_trong": {},
		"vu_khi": {"lao_dong": 1},
		"chuong_thang": [],
		"ac_mong_thang": [],
		"ky_luc_phong": {"1": 0, "2": 0, "3": 0},
		"trum_da_ha": [],
		"trum_da_gap": [],
		"ky_nang_mo": [],
		"thu_tich": [],
		"thu_tich_moi": [],
		"thu_tich_moc": 0,
		"thanh_tuu": {},
		"dem": {"quai_ha": 0, "hoa_rong": 0, "thu_thach_thang": 0, "khong_xuoc_lien": 0},
		"trang_phuc_co": [],
		"trang_phuc_dung": "",
		"so_luot": 0,
		"huong_dan_xong": false,
		"tranh_da_xem": [],
		"goi_y_da_hien": [],
		"doi_the_du_tru": 0,
		"thu_thach": {"ngay_thuong": "", "ngay_phong10": ""},
		"ruong_ngay": "",
		"quang_cao_hom_nay": {"ngay": "", "so": 0},
		"quyen_mua": [],
		"cai_dat": {"nhac": 0.7, "hieu_ung": 0.9, "rung": true, "ban_kinh_can": 28, "an_can": false,
			"hoa_rong_tu_dong": false, "hien_so": true, "rung_man": 1.0, "ngon_ngu": default_language(),
			"giam_chuyen_dong": false},
	}


## Ngôn ngữ mặc định "Theo máy" (05 §5): máy tiếng Việt → "vi", còn lại → "en". Ghi vào hồ sơ lúc tạo (04 §8: "vi" | "en"),
## từ đó là lựa chọn của người chơi (màn Cài đặt M2 đổi được).
static func default_language() -> String:
	return language_for_locale(OS.get_locale_language())


static func language_for_locale(lang: String) -> String:
	return "vi" if lang.to_lower().begins_with("vi") else "en"


static func path() -> String:
	return SaveIO.base_dir.path_join(FILE_NAME)


static func data() -> Dictionary:
	if not _loaded:
		load_profile()
	return _data


## Đọc hồ sơ (bản chính, rồi .bak; bản hỏng cất sang .hong — SaveIO.read_safe); chuyển đổi save_version cũ; thiếu khóa thì bù mặc định.
## Hỏng cả hai → hồ sơ trống (không ghi gì cho tới lần save() sau).
static func load_profile() -> Dictionary:
	_loaded = true
	_data = defaults()
	last_migration = []
	var v: Variant = SaveIO.read_safe(path(), parse_profile)
	last_load_source = SaveIO.last_load_source
	if v is Dictionary:
		_merge_defaults(migrate(v as Dictionary))
	return _data


## Bộ đọc ho_so.json: Dictionary khác rỗng, không thì null (rỗng / cụt / rác / không phải object).
static func parse_profile(text: String) -> Variant:
	var js := JSON.new()
	if text.strip_edges() == "" or js.parse(text) != OK:
		return null
	return js.data if js.data is Dictionary and not (js.data as Dictionary).is_empty() else null


## Chuyển đổi save_version (04 §8 "Thêm trường thì tăng save_version và viết hàm chuyển đổi"). Chạy lần lượt từng bước v → v+1 tới
## SAVE_VERSION; ghi các bước đã chạy vào last_migration. Bản mới hơn game (hạ cấp app) để nguyên. Thêm phiên bản 2: tăng SAVE_VERSION,
## thêm nhánh `1:` gọi `_chuyen_1_len_2`, cập nhật tests/ho_so/*.json, thêm ca vào tests/test_luu.gd.
static func migrate(src: Dictionary) -> Dictionary:
	var d := src.duplicate(true)
	var v := int(d.get("save_version", 0))
	while v < SAVE_VERSION:
		match v:
			0:
				d = _chuyen_0_len_1(d)
			1:
				d = _chuyen_1_len_2(d)
		last_migration.append(v)
		v += 1
		d["save_version"] = v
	return d


## 0 → 1: hồ sơ khung trước M0b (chưa có khóa save_version). Vũ khí khởi đầu Lao Đồng luôn có (04 §4) — `vu_khi` rỗng/thiếu thì bù;
## các khóa còn thiếu do _merge_defaults bù.
static func _chuyen_0_len_1(d: Dictionary) -> Dictionary:
	if not (d.get("vu_khi") is Dictionary):
		d["vu_khi"] = {}
	if not (d["vu_khi"] as Dictionary).has("lao_dong"):
		d["vu_khi"]["lao_dong"] = 1
	return d


## 1 → 2 (story 007): id trang phục theo 04 §6 — "long_vuong_giap" (Cửa hàng story 004) → "tp_long_vuong" ở `trang_phuc_co` / `trang_phuc_dung`;
## `trum_da_gap` (mở Luyện trùm, trước story 007 chưa ghi) bù bằng `trum_da_ha` (đã hạ thì đã gặp). Khóa mới (`thu_tich_moc`,
## `cai_dat.giam_chuyen_dong`) do _merge_defaults bù.
static func _chuyen_1_len_2(d: Dictionary) -> Dictionary:
	var ren := {"long_vuong_giap": "tp_long_vuong"}
	if d.get("trang_phuc_co") is Array:
		var co: Array = []
		for v: Variant in d["trang_phuc_co"]:
			var id := str(ren.get(str(v), str(v)))
			if not co.has(id):
				co.append(id)
		d["trang_phuc_co"] = co
	if d.has("trang_phuc_dung"):
		d["trang_phuc_dung"] = str(ren.get(str(d["trang_phuc_dung"]), str(d["trang_phuc_dung"])))
	var gap: Array = d.get("trum_da_gap", []) if d.get("trum_da_gap") is Array else []
	for k: Variant in (d.get("trum_da_ha", []) if d.get("trum_da_ha") is Array else []):
		if not gap.has(k):
			gap.append(k)
	d["trum_da_gap"] = gap
	return d


static func _merge_defaults(src: Dictionary) -> void:
	for k: String in src:
		var dv: Variant = _data.get(k)
		if dv is Dictionary and src[k] is Dictionary:
			var merged: Dictionary = (dv as Dictionary).duplicate(true)
			merged.merge(src[k] as Dictionary, true)
			_data[k] = merged
		else:
			_data[k] = src[k]


static func save() -> bool:
	return SaveIO.write_text_safe(path(), JSON.stringify(data(), "\t"), parse_profile)


## Ghi hồ sơ ở luồng nền (giữa trận: mở trang Thư Tịch, gợi ý lần đầu) — khỏi khựng khung (perf/giat-khung).
static func save_async() -> void:
	SaveIO.write_async(path(), JSON.stringify(data(), "\t"), parse_profile)


## Nạp hồ sơ mẫu (cờ --ho-so=<file>, 07 §9.5; vd. res://tests/ho_so/trong.json): thay hồ sơ trong bộ nhớ (bù khóa thiếu bằng
## mặc định, bỏ khóa chú thích "_...", chuyển đổi save_version cũ) rồi ghi vào thư mục lưu hiện tại — main.gd chỉ gọi khi đã chuyển SaveIO
## sang thư mục riêng của lần chạy có --ho-so (main.gd::save_dir_for → user://kiem_thu_ho_so/, xóa sạch đầu mỗi lần chạy), nên mẫu
## không dính sang lần chạy kiểm thử sau; ghi ra đĩa để `mo_lai` (Profile.unload → đọc lại) trong cùng lần chạy vẫn thấy mẫu.
static func load_sample(file: String) -> bool:
	var js := JSON.new()
	if not FileAccess.file_exists(file) or js.parse(FileAccess.get_file_as_string(file)) != OK or not (js.data is Dictionary):
		return false
	_data = defaults()
	_loaded = true
	var src := (js.data as Dictionary).duplicate(true)
	for k: String in src.keys():
		if k.begins_with("_"):
			src.erase(k)
	last_migration = []
	_merge_defaults(migrate(src))
	save()
	return true


## Xóa hồ sơ (cờ --moi).
static func reset() -> void:
	for p: String in [path(), path() + ".bak", path() + ".tmp", path() + ".hong", path() + ".bak.hong"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	_data = defaults()
	_loaded = true


static func setting(key: String, fallback: Variant = null) -> Variant:
	return (data()["cai_dat"] as Dictionary).get(key, fallback)


static func set_setting(key: String, value: Variant) -> void:
	(data()["cai_dat"] as Dictionary)[key] = value
	save()


## Cài đặt "Giảm chuyển động" (story 007, 05 §5): mọi hiệu ứng trang trí lặp / rung đọc ở đây — mũi tên Làng nhún, nhịp ô Mặt Trống,
## rung màn (Juice), lửa lò… Bật thì đứng yên (giữ hình, bỏ chuyển động); không đổi luật.
static func reduced_motion() -> bool:
	return bool(setting("giam_chuyen_dong", false))


## Phần hồ sơ ảnh hưởng luật, đưa vào tiêu đề lượt (RunState.profile, docs/07 §7 `ho_so`).
static func run_profile() -> Dictionary:
	var d := data()
	var out := {"mat_trong": (d["mat_trong"] as Dictionary).duplicate(true),
		"vu_khi": (d["vu_khi"] as Dictionary).duplicate(true),
		"ky_nang_mo": (d["ky_nang_mo"] as Array).duplicate(true)}
	# Lượt đổi thẻ dự trữ của rương thứ Năm (04 §7.1; World đọc `ho_so.doi_the_du_tru`) — chỉ ghi khi có, tiêu đề lượt khác không đổi.
	if int(d.get("doi_the_du_tru", 0)) > 0:
		out["doi_the_du_tru"] = int(d["doi_the_du_tru"])
	return out


## Ghi nhận một lượt kết thúc (M0b: đếm lượt, kỷ lục phòng).
static func record_run_end(chapter: int, room: int, difficulty: String) -> void:
	var d := data()
	d["so_luot"] = int(d["so_luot"]) + 1
	if difficulty == "thuong":
		var rec: Dictionary = d["ky_luc_phong"]
		rec[str(chapter)] = maxi(int(rec.get(str(chapter), 0)), room)
	save()


## Ghi nhận thắng chương (02 §9: mở chương sau; 02 §6: mở vũ khí ở Lò Đúc). Không ghi đĩa — người gọi `save()`.
static func record_chapter_win(chapter: int, difficulty: String) -> void:
	var key := "ac_mong_thang" if difficulty == "ac_mong" else "chuong_thang"
	var arr: Array = data().get(key, [])
	for v: Variant in arr:
		if int(v) == chapter:
			return
	arr.append(chapter)
	data()[key] = arr


## Thả bộ đệm tĩnh (trước khi thoát / giữa các test).
static func unload() -> void:
	_data = {}
	_loaded = false
