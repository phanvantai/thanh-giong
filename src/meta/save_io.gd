class_name SaveIO
extends RefCounted
## Lưu/tải (docs/04 §8) — KHUNG TỐI THIỂU do luồng A tạo ở M0b cho "lưu đầu phòng". Chủ file: luồng F
## (thêm hồ sơ `ho_so.json`, save_version + chuyển đổi, ...). Giữ chữ ký 4 hàm `*_run` dưới (RunController gọi).
## Lớp tĩnh, không cần cây cảnh (test headless `-s` dùng được).
## Ghi an toàn: ghi `*.tmp` → đổi tên; giữ một bản `.bak`; đọc lỗi thì lấy `.bak`; bản hỏng cất sang `.hong`, không bao giờ xoay thành `.bak`.

const RUN_PATH := "user://luot_choi.txt"

## Thư mục gốc có thể đổi trong test (vd. "user://test_luu/").
static var base_dir: String = "user://"
## Nguồn của lần read_safe gần nhất: "chinh" | "bak" | "moi" | "moi_hong" (test và log đọc).
static var last_load_source: String = ""


static func run_path() -> String:
	return base_dir.path_join("luot_choi.txt")


## Ghi trạng thái lượt ở đầu phòng (World.room_snapshot) bằng var_to_str (giữ int 64 bit).
static func save_run(snapshot: Dictionary) -> bool:
	return write_text_safe(run_path(), var_to_str(snapshot), parse_run)


## Đọc trạng thái lượt; {} nếu không có hoặc hỏng cả bản chính lẫn .bak (bản hỏng được cất sang `.hong`, xem read_safe).
static func load_run() -> Dictionary:
	var v: Variant = read_safe(run_path(), parse_run)
	return v if v is Dictionary else {}


## Bộ đọc `luot_choi.txt`: Dictionary khác rỗng, không thì null (rỗng / cụt / rác).
static func parse_run(text: String) -> Variant:
	var v: Variant = str_to_var(text) if text.strip_edges() != "" else null
	return v if v is Dictionary and not (v as Dictionary).is_empty() else null


static func has_run() -> bool:
	return not load_run().is_empty()


## Xóa lượt (khi lượt kết thúc).
static func clear_run() -> void:
	for p: String in [run_path(), run_path() + ".bak", run_path() + ".tmp", run_path() + ".hong", run_path() + ".bak.hong"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## Ghi tmp → giữ bản cũ thành .bak → đổi tên tmp thành bản chính. Có `parse` (bộ đọc trả null khi hỏng) thì bản chính đang hỏng
## KHÔNG được xoay thành .bak (sẽ đè bản .bak tốt bằng rác) — nó được cất sang `.hong`, .bak giữ nguyên.
static func write_text_safe(path: String, text: String, parse: Callable = Callable()) -> bool:
	var dir := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(path):
		if parse.is_valid() and parse.call(FileAccess.get_file_as_string(path)) == null:
			_quarantine(path)
		else:
			var bak := path + ".bak"
			if FileAccess.file_exists(bak):
				DirAccess.remove_absolute(bak)
			DirAccess.rename_absolute(path, bak)
	return DirAccess.rename_absolute(tmp, path) == OK


## Đọc an toàn (04 §8 "đọc lỗi thì lấy .bak"): bản chính → .bak. `parse(text) -> Variant` trả null khi hỏng (rỗng, cụt, rác, sai kiểu).
## Bản hỏng được cất sang `<file>.hong` / `<file>.bak.hong` (giữ để xem, không xóa mù) và không còn nằm ở chỗ cũ — nên lần ghi sau
## không xoay rác thành .bak. Ghi `last_load_source`: "chinh" | "bak" | "moi" (không có file) | "moi_hong" (hỏng cả hai) và cảnh báo.
static func read_safe(path: String, parse: Callable) -> Variant:
	var hong := PackedStringArray()
	for p: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var v: Variant = parse.call(FileAccess.get_file_as_string(p))
		if v != null:
			last_load_source = "chinh" if p == path else "bak"
			if not hong.is_empty():
				push_warning("SaveIO: %s hỏng → đọc %s.bak (bản hỏng cất ở %s.hong)" % [path, path.get_file(), path.get_file()])
			return v
		hong.append(p)
		_quarantine(p)
	last_load_source = "moi_hong" if not hong.is_empty() else "moi"
	if not hong.is_empty():
		push_warning("SaveIO: %s hỏng cả bản chính lẫn .bak → bắt đầu mới (bản hỏng cất ở *.hong)" % path)
	return null


## Cất file hỏng sang `<file>.hong` (đè bản .hong cũ).
static func _quarantine(p: String) -> void:
	var q := p + ".hong"
	if FileAccess.file_exists(q):
		DirAccess.remove_absolute(q)
	DirAccess.rename_absolute(p, q)
