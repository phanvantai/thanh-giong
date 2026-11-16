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
## Ghi nền (perf/giat-khung): ghi hồ sơ / lượt giữa trận trên luồng chính tốn 5–25 ms trên Pixel 3 (ghi .tmp, đọc + phân tích bản cũ, đổi
## tên). `write_async` đưa phần đĩa sang WorkerThreadPool; chuỗi đã dựng sẵn trên luồng chính. `_io` giữ thứ tự: mọi lần ghi / đọc đồng bộ
## cùng đường dẫn chờ lần ghi nền đang chạy và bỏ bản chờ cũ hơn → bản trên đĩa luôn là bản mới nhất.
static var _io: Mutex = Mutex.new()
static var _q: Mutex = Mutex.new()
static var _pending: Dictionary = {}       # path → [text, parse]
static var _task: int = -1


static func run_path() -> String:
	return base_dir.path_join("luot_choi.txt")


## Ghi trạng thái lượt ở đầu phòng (World.room_snapshot) bằng var_to_str (giữ int 64 bit).
static func save_run(snapshot: Dictionary) -> bool:
	return write_text_safe(run_path(), var_to_str(snapshot), parse_run)


## Như `save_run` nhưng ghi đĩa ở luồng nền (đầu phòng — khung ngay sau khung dựng phòng).
static func save_run_async(snapshot: Dictionary) -> void:
	write_async(run_path(), var_to_str(snapshot), parse_run)


## Xếp lần ghi `text` vào `path` cho luồng nền (bản chờ cũ hơn của cùng path bị thay). Không có luồng (web) thì ghi ngay.
static func write_async(path: String, text: String, parse: Callable = Callable()) -> void:
	if not OS.has_feature("threads"):
		write_text_safe(path, text, parse)
		return
	_q.lock()
	_pending[path] = [text, parse]
	var start := _task < 0 or WorkerThreadPool.is_task_completed(_task)
	_q.unlock()
	if start:
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
		_task = WorkerThreadPool.add_task(_drain, false, "SaveIO")


## Chờ mọi lần ghi nền xong (thoát app, xuống nền).
static func flush() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_q.lock()
	var left := _pending.duplicate()
	_pending.clear()
	_q.unlock()
	for path: String in left:
		_io.lock()
		_write_now(path, str(left[path][0]), left[path][1])
		_io.unlock()


static func _drain() -> void:
	while true:
		_io.lock()
		_q.lock()
		if _pending.is_empty():
			_q.unlock()
			_io.unlock()
			return
		var path: String = _pending.keys()[0]
		var item: Array = _pending[path]
		_pending.erase(path)
		_q.unlock()
		_write_now(path, str(item[0]), item[1])
		_io.unlock()


## Bản ghi nền đang chờ của `path` (chưa xuống đĩa) → ghi ngay, để lần đọc / ghi đồng bộ thấy đúng thứ tự.
static func _settle(path: String) -> void:
	_q.lock()
	var item: Variant = _pending.get(path, null)
	_pending.erase(path)
	_q.unlock()
	if item != null:
		_write_now(path, str(item[0]), item[1])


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
	_io.lock()
	_q.lock()
	_pending.erase(run_path())
	_q.unlock()
	_io.unlock()
	for p: String in [run_path(), run_path() + ".bak", run_path() + ".tmp", run_path() + ".hong", run_path() + ".bak.hong"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## Ghi tmp → giữ bản cũ thành .bak → đổi tên tmp thành bản chính. Có `parse` (bộ đọc trả null khi hỏng) thì bản chính đang hỏng
## KHÔNG được xoay thành .bak (sẽ đè bản .bak tốt bằng rác) — nó được cất sang `.hong`, .bak giữ nguyên.
static func write_text_safe(path: String, text: String, parse: Callable = Callable()) -> bool:
	_io.lock()
	_q.lock()
	_pending.erase(path)   # bản này mới hơn bản đang chờ
	_q.unlock()
	var ok := _write_now(path, text, parse)
	_io.unlock()
	return ok


static func _write_now(path: String, text: String, parse: Callable) -> bool:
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
	_io.lock()
	_settle(path)
	_io.unlock()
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
