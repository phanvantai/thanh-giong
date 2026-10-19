extends RefCounted
## Test cờ thử trên điện thoại (scripts/co_thu.gd, bao-cao/choi-thu/PIXEL3.md): tách file cờ, không đọc file trên máy tính.


func test_tach_dong_va_khoang_trang(t: Object) -> bool:
	var got := CoThu.tach("# chú thích\n--tu-dong=trung_binh\n\n  --seed=5   --bat-tu  \r\n--kich-ban=user://kich_ban/a.txt\n")
	t.eq(Array(got), ["--tu-dong=trung_binh", "--seed=5", "--bat-tu", "--kich-ban=user://kich_ban/a.txt"], "tách cờ theo dòng + khoảng trắng")
	t.eq(CoThu.tach("").size(), 0, "file rỗng → không cờ")
	return true


func test_khong_file_va_may_tinh(t: Object) -> bool:
	t.eq(CoThu.doc("user://khong_co_file_nay_%d.txt" % Time.get_ticks_usec()).size(), 0, "không có file → rỗng")
	# Trên máy tính (không có feature "mobile") gop() giữ nguyên cờ dòng lệnh, không đọc user://co_thu.txt.
	var raw := PackedStringArray(["--seed=3"])
	if not OS.has_feature("mobile"):
		t.eq(Array(CoThu.gop(raw)), ["--seed=3"], "máy tính: gop giữ nguyên cờ")
	# main.gd::parse_args: cờ nối sau (từ file) thắng cờ trước.
	var args: Dictionary = (load("res://scripts/main.gd") as GDScript).call("parse_args", PackedStringArray(["--seed=1", "--seed=2", "--bat-tu"]))
	t.eq(str(args.get("seed", "")), "2", "cờ sau thắng")
	t.check(args.has("bat-tu"), "cờ không giá trị")
	return true
