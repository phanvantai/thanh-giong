class_name SaveIO
extends RefCounted
## Lưu/tải (docs/04 §8) — KHUNG TỐI THIỂU do luồng A tạo ở M0b cho "lưu đầu phòng". Chủ file: luồng F
## (thêm hồ sơ `ho_so.json`, save_version + chuyển đổi, ...). Giữ chữ ký 4 hàm `*_run` dưới (RunController gọi).
## Lớp tĩnh, không cần cây cảnh (test headless `-s` dùng được).
## Ghi an toàn: ghi `*.tmp` → đổi tên; giữ một bản `.bak`; đọc lỗi thì lấy `.bak`.

const RUN_PATH := "user://luot_choi.txt"

## Thư mục gốc có thể đổi trong test (vd. "user://test_luu/").
static var base_dir: String = "user://"


static func run_path() -> String:
	return base_dir.path_join("luot_choi.txt")


## Ghi trạng thái lượt ở đầu phòng (World.room_snapshot) bằng var_to_str (giữ int 64 bit).
static func save_run(snapshot: Dictionary) -> bool:
	return write_text_safe(run_path(), var_to_str(snapshot))


## Đọc trạng thái lượt; {} nếu không có hoặc hỏng cả bản chính lẫn .bak.
static func load_run() -> Dictionary:
	for p: String in [run_path(), run_path() + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var v: Variant = str_to_var(FileAccess.get_file_as_string(p))
		if v is Dictionary and not (v as Dictionary).is_empty():
			return v
	return {}


static func has_run() -> bool:
	return not load_run().is_empty()


## Xóa lượt (khi lượt kết thúc).
static func clear_run() -> void:
	for p: String in [run_path(), run_path() + ".bak", run_path() + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## Ghi tmp → giữ bản cũ thành .bak → đổi tên tmp thành bản chính.
static func write_text_safe(path: String, text: String) -> bool:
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
		var bak := path + ".bak"
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		DirAccess.rename_absolute(path, bak)
	return DirAccess.rename_absolute(tmp, path) == OK
