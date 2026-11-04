extends SceneTree
## Kiểm dữ liệu trước khi build (docs/07 §9.1, 03 §1.2, 01 §1, 08 §4; story 006 AC8). Chạy ở gốc repo:
##
##   GODOT --headless --path . -s res://tools/kiem_du_lieu.gd -- --release      # bước build release: còn chua_doi_chieu là LỖI
##   GODOT --headless --path . -s res://tools/kiem_du_lieu.gd                   # bản dev: chua_doi_chieu chỉ CẢNH BÁO
##   ... -- --release --mo-ta-store=res://production/release/mo-ta-store.md --du-lieu=res://assets/data --chuoi=res://localization/chuoi.csv
##
## Kiểm:
##   1. Nhãn nguồn (03 §1.2): mọi trường `nhan` (chuỗi) trong các tệp dữ liệu mang nhãn — truyen.json, thu_tich.json (bắt buộc) và mọi
##      tệp .json khác dưới thư mục dữ liệu có ít nhất một `nhan` là nhãn nguồn (chuong.json dùng `nhan` cho hệ số / màu → không tính).
##      Nhãn phải thuộc tuong_truyen | khao_co | sang_tao | chua_doi_chieu; `--release`: còn `chua_doi_chieu` → LỖI từng mục.
##      Lời kết `ket` (gốc truyen.json) và trang mở đầu (`nhan` null) được duyệt như mọi mục.
##   2. Chuỗi cấm (01 §1, 08 §4: tên game khác, "South China Sea"; 1.1 docs/10 §4 #12: 山蠻, "man di", "mọi rợ", "người man" — ba cụm
##      tiếng Việt so theo ranh giới chữ, `CAM_TU`), không phân biệt hoa thường: localization/chuoi.csv (mọi cột), mô tả
##      store, và chữ trong các tệp dữ liệu mang nhãn (bỏ khóa ghi chú "_...").
## Thiếu đầu vào (tệp bắt buộc, chuoi.csv, mô tả store) → KHÔNG ĐÁNH GIÁ cho phần đó — không bao giờ in ĐẠT cho phần chưa chạy được.
## Mô tả store: `--mo-ta-store=<tệp>`; không có cờ thì tìm lần lượt MO_TA_STORE_MAC_DINH.
## Mã thoát: 0 mọi phần ĐẠT · 1 có LỖI · 2 có KHÔNG ĐÁNH GIÁ mà không LỖI. Tự kiểm: tests/test_kiem_du_lieu.gd (mẫu tests/kiem_du_lieu/).

const LABELS: PackedStringArray = ["tuong_truyen", "khao_co", "sang_tao", "chua_doi_chieu"]
const DRAFT := "chua_doi_chieu"
const CAM: PackedStringArray = ["South China Sea", "Archero", "山蠻", "man di", "mọi rợ", "người man"]
## Từ cấm so theo RANH GIỚI CHỮ (1.1, docs/10 §4 #12): khớp khi ký tự liền trước / liền sau không phải chữ cái — "người man" không bắt nhầm
## "người mang", "man di" không bắt "man dì"… nhưng vẫn bắt "người man," / "Man di". "man", "mọi" đứng một mình KHÔNG cấm ("mọi nơi", "man" tiếng
## Anh). Mục khác của CAM vẫn so chuỗi con như cũ.
const CAM_TU: PackedStringArray = ["man di", "mọi rợ", "người man"]
const DU_LIEU := "res://assets/data"
const BAT_BUOC: PackedStringArray = ["truyen.json", "thu_tich.json"]
const CHUOI := "res://localization/chuoi.csv"
const MO_TA_STORE_MAC_DINH: PackedStringArray = ["res://production/release/mo-ta-store.md", "res://docs/store/mo-ta-store.md"]

const MA_DAT := 0
const MA_LOI := 1
const MA_KHONG_DANH_GIA := 2


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var cfg := {"release": args.has("release")}
	if args.has("du-lieu"):
		cfg["du_lieu"] = str(args["du-lieu"])
	if args.has("chuoi"):
		cfg["chuoi"] = str(args["chuoi"])
	if args.has("mo-ta-store"):
		cfg["mo_ta_store"] = PackedStringArray([str(args["mo-ta-store"])])
	var r := kiem(cfg)
	for l: String in r["dong"]:
		print(l)
	quit(int(r["ma"]))


## Chạy mọi phần kiểm. `cfg`: release (bool), du_lieu (thư mục), bat_buoc (tên tệp phải có trong du_lieu), chuoi (tệp csv),
## mo_ta_store (PackedStringArray — tệp đầu tiên tồn tại được dùng), cam (chuỗi cấm). Trả {ma, dong, loi, khong_danh_gia, canh_bao,
## nhan_dem}: ma 0/1/2 như mã thoát; dong = các dòng in.
static func kiem(cfg: Dictionary) -> Dictionary:
	var release := bool(cfg.get("release", false))
	var r := {"ma": MA_DAT, "dong": [], "loi": 0, "khong_danh_gia": 0, "canh_bao": 0, "nhan_dem": 0}
	var cam: PackedStringArray = cfg.get("cam", CAM)
	(r["dong"] as Array).append("kiem_du_lieu%s — nhãn nguồn + chuỗi cấm (07 §9.1)" % (" --release" if release else " (bản dev)"))
	_check_data(r, str(cfg.get("du_lieu", DU_LIEU)), cfg.get("bat_buoc", BAT_BUOC), release, cam)
	_check_text_file(r, "chuoi.csv", PackedStringArray([str(cfg.get("chuoi", CHUOI))]), cam, "tệp dịch")
	_check_text_file(r, "mô tả store", cfg.get("mo_ta_store", MO_TA_STORE_MAC_DINH), cam,
		"luồng R chưa viết? đặt ở %s hoặc truyền --mo-ta-store=<tệp>" % _short(MO_TA_STORE_MAC_DINH[0]))
	if int(r["loi"]) > 0:
		r["ma"] = MA_LOI
	elif int(r["khong_danh_gia"]) > 0:
		r["ma"] = MA_KHONG_DANH_GIA
	var verdict: String = {MA_DAT: "ĐẠT", MA_LOI: "TRƯỢT", MA_KHONG_DANH_GIA: "KHÔNG ĐÁNH GIÁ"}[int(r["ma"])]
	(r["dong"] as Array).append("KẾT QUẢ: %s — %d lỗi, %d không đánh giá, %d cảnh báo (mã thoát %d)" % [verdict, int(r["loi"]),
		int(r["khong_danh_gia"]), int(r["canh_bao"]), int(r["ma"])])
	return r


static func _line(r: Dictionary, tag: String, msg: String) -> void:
	(r["dong"] as Array).append("  %-15s %s" % [tag, msg])
	match tag:
		"LỖI":
			r["loi"] = int(r["loi"]) + 1
		"KHÔNG ĐÁNH GIÁ":
			r["khong_danh_gia"] = int(r["khong_danh_gia"]) + 1
		"CẢNH BÁO":
			r["canh_bao"] = int(r["canh_bao"]) + 1


static func _short(path: String) -> String:
	return path.trim_prefix("res://")


# --- 1. Tệp dữ liệu: nhãn nguồn + chuỗi cấm trong chữ ------------------------------------------------------------

static func _check_data(r: Dictionary, dir: String, required: PackedStringArray, release: bool, cam: PackedStringArray) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		_line(r, "KHÔNG ĐÁNH GIÁ", "nhãn nguồn: không có thư mục dữ liệu %s" % _short(dir))
		return
	var files := _json_files(dir)
	for req in required:
		if not files.has(dir.path_join(req)):
			_line(r, "KHÔNG ĐÁNH GIÁ", "nhãn nguồn: thiếu %s" % _short(dir.path_join(req)))
	for f in files:
		var is_required := required.has(f.get_file()) and f.get_base_dir() == dir
		var js := JSON.new()
		if js.parse(FileAccess.get_file_as_string(f)) != OK:
			if is_required or FileAccess.get_file_as_string(f).find("\"nhan\"") >= 0:
				_line(r, "LỖI", "%s: JSON hỏng (dòng %d: %s) — không đọc được nhãn" % [_short(f), js.get_error_line(), js.get_error_message()])
			continue
		var found: Array = []      # [[đường dẫn, giá trị nhan]]
		var texts: Array = []      # [[đường dẫn, chuỗi]]
		_walk(js.data, "", found, texts)
		var label_file := is_required
		for fv: Array in found:
			if fv[1] is String and LABELS.has(str(fv[1])):
				label_file = true
		if not label_file:
			continue
		var n := 0
		var drafts := 0
		for fv: Array in found:
			var v: Variant = fv[1]
			if v == null:
				continue
			n += 1
			if not (v is String) or not LABELS.has(str(v)):
				_line(r, "LỖI", "%s › %s = %s — nhãn không hợp lệ (%s)" % [_short(f), fv[0], str(v), " | ".join(LABELS)])
			elif str(v) == DRAFT:
				drafts += 1
				if release:
					_line(r, "LỖI", "%s › %s = chua_doi_chieu — luồng R chưa ký (03 §1.2)" % [_short(f), fv[0]])
				else:
					_line(r, "CẢNH BÁO", "%s › %s = chua_doi_chieu (bản dev cho phép; --release sẽ lỗi)" % [_short(f), fv[0]])
		r["nhan_dem"] = int(r["nhan_dem"]) + n
		if drafts == 0:
			_line(r, "ĐẠT", "nhãn nguồn %s: %d mục, 0 chua_doi_chieu" % [_short(f), n])
		for tv: Array in texts:
			var hit := _banned_in(str(tv[1]), cam)
			if hit != "":
				_line(r, "LỖI", "%s › %s chứa chuỗi cấm \"%s\"" % [_short(f), tv[0], hit])


## Mọi tệp .json dưới `dir` (đệ quy), sắp xếp.
static func _json_files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".json"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if not sub.begins_with("."):
			out.append_array(_json_files(dir.path_join(sub)))
	out.sort()
	return out


## Duyệt cây JSON: thu `nhan` (kèm đường dẫn dễ đọc "tranh[4] (t5_cay_quy) › nhan") và mọi chuỗi chữ; bỏ nhánh khóa "_...".
static func _walk(v: Variant, path: String, found: Array, texts: Array) -> void:
	if v is Dictionary:
		var d: Dictionary = v
		for k: Variant in d.keys():
			var key := str(k)
			if key.begins_with("_"):
				continue
			var p := key if path == "" else "%s › %s" % [path, key]
			if key == "nhan":
				found.append([p, d[k]])
			_walk(d[k], p, found, texts)
	elif v is Array:
		var a: Array = v
		for i in a.size():
			var tag := "%s[%d]" % [path, i]
			if a[i] is Dictionary and (a[i] as Dictionary).has("id"):
				tag += " (%s)" % str((a[i] as Dictionary)["id"])
			_walk(a[i], tag, found, texts)
	elif v is String:
		texts.append([path, v])


static func _banned_in(text: String, cam: PackedStringArray) -> String:
	var low := text.to_lower()
	for c in cam:
		var lc := c.to_lower()
		var at := low.find(lc)
		if at < 0:
			continue
		if not CAM_TU.has(c):
			return c
		while at >= 0:
			if not _is_letter(low, at - 1) and not _is_letter(low, at + lc.length()):
				return c
			at = low.find(lc, at + 1)
	return ""


## Ký tự thứ i của s là chữ cái có hoa / thường (Latin, có dấu); ngoài chuỗi → false.
static func _is_letter(s: String, i: int) -> bool:
	if i < 0 or i >= s.length():
		return false
	var ch := s.substr(i, 1)
	return ch.to_upper() != ch.to_lower()


# --- 2. Tệp chữ: chuoi.csv, mô tả store --------------------------------------------------------------------------

static func _check_text_file(r: Dictionary, what: String, candidates: PackedStringArray, cam: PackedStringArray, hint: String) -> void:
	var path := ""
	for c in candidates:
		if c != "" and FileAccess.file_exists(c):
			path = c
			break
	if path == "":
		var names := PackedStringArray()
		for c in candidates:
			names.append(_short(c))
		_line(r, "KHÔNG ĐÁNH GIÁ", "%s: không thấy %s (%s)" % [what, ", ".join(names), hint])
		return
	var text := FileAccess.get_file_as_string(path)
	if text.strip_edges() == "":
		_line(r, "KHÔNG ĐÁNH GIÁ", "%s: %s rỗng" % [what, _short(path)])
		return
	var hits := 0
	var lines := text.split("\n")
	for i in lines.size():
		var hit := _banned_in(lines[i], cam)
		if hit != "":
			hits += 1
			_line(r, "LỖI", "%s dòng %d chứa chuỗi cấm \"%s\": %s" % [_short(path), i + 1, hit, lines[i].strip_edges().left(80)])
	if hits == 0:
		_line(r, "ĐẠT", "%s %s: %d dòng, 0 chuỗi cấm (%s)" % [what, _short(path), lines.size(), ", ".join(cam)])
