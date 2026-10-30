class_name CoThu
extends RefCounted
## Cờ thử trên điện thoại (bao-cao/choi-thu/PIXEL3.md, docs/BUILD.md §6.1). Android không có dòng lệnh → bản DEBUG trên điện thoại
## đọc thêm cờ từ `user://co_thu.txt` (tools/pixel3.sh `chay` ghi file qua `adb shell run-as`). Bản release bỏ qua file.
## Trên máy tính (kể cả `GODOT --path .`) file KHÔNG được đọc — tránh một file sót lại làm lệch lần chạy trên Mac.
## Định dạng file: mỗi dòng một hoặc nhiều cờ cách bằng khoảng trắng (đường dẫn không chứa dấu cách); dòng bắt đầu bằng `#` bỏ qua.
## Cờ trong file nối SAU cờ dòng lệnh (main.gd::parse_args: cờ sau thắng).
## Cờ riêng của phần này: `--log-hieu-nang[=giây]` gắn PerfLog (in FPS / thời gian khung / số đạn, quái mỗi chu kỳ; xem perf_log.gd).
## Gọi một chỗ duy nhất: main.gd `args = parse_args(CoThu.gop(OS.get_cmdline_user_args()))`.

const FILE := "user://co_thu.txt"
## Bản ĐO HIỆU NĂNG release (story 007): preset xuất "Android HieuNang" (export_presets.cfg) = template release + thẻ tính năng riêng
## `hieu_nang`. Bản release không `run-as` được → cờ đọc từ thư mục ngoài riêng của app (adb ghi được, app đọc không cần quyền).
## Bản THỬ kiếm tiền thật 1.0.1 (preset "Android KiemTienThu": Gradle release + AdMob/Play Billing, mã thử của Google, KHÔNG NỘP STORE) có
## thẻ `thu_kiem_tien` → đọc cùng file đó (thêm cờ gỡ lỗi UMP `--ump-eea --ump-thiet-bi=<mã>`, KiemTien.co_thu_ump).
## Preset phát hành "Android Release" / "iOS" KHÔNG có thẻ nào trong hai thẻ này → bản phát hành không bao giờ đọc file cờ (không mở đường gian lận --bat-tu).
const FILE_HIEU_NANG := "/sdcard/Android/data/studio.boolery.laclongquan/files/co_thu.txt"


## Cờ dòng lệnh + cờ từ file (chỉ bản debug trên điện thoại, hoặc bản đo hiệu năng release có thẻ `hieu_nang`). Có `--log-hieu-nang` thì gắn PerfLog vào gốc cây (hoãn một khung).
static func gop(raw: PackedStringArray) -> PackedStringArray:
	var out := raw.duplicate()
	if OS.has_feature("mobile") and (OS.is_debug_build() or OS.has_feature("hieu_nang") or OS.has_feature("thu_kiem_tien")):
		var extra := doc(FILE if OS.is_debug_build() else FILE_HIEU_NANG)   # bản thử release (hieu_nang / thu_kiem_tien): thư mục ngoài
		if not extra.is_empty():
			print("CoThu: thêm cờ từ %s: %s" % [FILE if OS.is_debug_build() else FILE_HIEU_NANG, " ".join(extra)])
			out.append_array(extra)
	for a in out:
		if a == "--log-hieu-nang" or a.begins_with("--log-hieu-nang="):
			_gan_perf_log(a)
			break
	return out


## Đọc cờ trong file (không có file → rỗng). Tách theo dòng rồi theo khoảng trắng; bỏ dòng trống và dòng `#`.
static func doc(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not FileAccess.file_exists(path):
		return out
	return tach(FileAccess.get_file_as_string(path))


static func tach(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line in text.split("\n"):
		var l := line.strip_edges()
		if l == "" or l.begins_with("#"):
			continue
		for part in l.split(" ", false):
			var p := part.strip_edges()
			if p != "":
				out.append(p)
	return out


static func _gan_perf_log(flag: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	# Nạp khi cần (không ghi tên lớp PerfLog): PerfLog tham chiếu RunController / World / WorldView — ghi tên lớp ở đây là main.gd (gọi
	# CoThu.gop lúc khởi động) biên dịch cả phần lượt trước khi Làng hiện (07 §10 khởi động ≤ 3 s, story 007 vòng 2).
	var log_node: Node = (load("res://src/view/perf_log.gd") as GDScript).new()
	var i := flag.find("=")
	if i >= 0:
		log_node.set("interval", maxf(0.25, float(flag.substr(i + 1))))
	tree.root.add_child.call_deferred(log_node)
