extends RefCounted
## Test cờ thử trên điện thoại (src/co_thu.gd, bao-cao/choi-thu/PIXEL3.md): tách file cờ, không đọc file trên máy tính.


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
	var args: Dictionary = (load("res://src/main.gd") as GDScript).call("parse_args", PackedStringArray(["--seed=1", "--seed=2", "--bat-tu"]))
	t.eq(str(args.get("seed", "")), "2", "cờ sau thắng")
	t.check(args.has("bat-tu"), "cờ không giá trị")
	return true


## Lỗi 29/10 (ket_thuc.txt "Mộc Tinh kẹt pha 1"): bộ cờ chép từ docs/TESTING.md có `--ky-nang=<như trum_moc_tinh>` (chỗ giữ chỗ, không phải
## id) → World._apply_debug_start lặng lẽ bỏ id lạ, lượt vào phòng 20 tay trắng, sát thương lên trùm ≈ 1/6 (3,5 thay 22 máu/s) mà
## không dòng nào báo. main.gd::bad_debug_ids phải báo từng id lạ của `--ky-nang` / `--than-khi` (main.gd in LỖI, mã thoát 1).
func test_co_ky_nang_id_la_bi_bao(t: Object) -> bool:
	var main: GDScript = load("res://src/main.gd") as GDScript
	var rules := RulesData.get_default()
	# Arrange: đúng chuỗi zsh/bash tách ra từ ô cờ của TESTING.md (khoảng trắng trong `<như trum_moc_tinh>`).
	var args: Dictionary = main.call("parse_args", PackedStringArray(["--seed=5", "--ky-nang=<như", "trum_moc_tinh>",
		"--ho-so=res://tests/ho_so/chuong_3.json"]))
	# Act
	var bad: PackedStringArray = main.call("bad_debug_ids", args, rules)
	# Assert
	t.eq(Array(bad), ["--ky-nang: <như"], "id kỹ năng lạ bị báo")
	var ok_args := {"ky-nang": "tr_toc_danh,tr_toc_danh,tr_toc_danh,tr_chi_mang,tr_chi_mang,tr_chi_mang,tr_tram_yeu,kim_da_tia," +
		"kim_da_tia,kim_xuyen_giap,kim_lien_xa,hoa_lua_thieu"}
	t.eq((main.call("bad_debug_ids", ok_args, rules) as PackedStringArray).size(), 0, "bộ kỹ năng của trum_moc_tinh.txt hợp lệ")
	var twin: String = str(rules.twins.keys()[0]) if not rules.twins.is_empty() else "tr_toc_danh"
	t.eq((main.call("bad_debug_ids", {"ky-nang": twin}, rules) as PackedStringArray).size(), 0, "id Song Kỹ hợp lệ")
	var relic: String = str(rules.relics.keys()[0])
	t.eq(Array(main.call("bad_debug_ids", {"than-khi": relic + ",khong_co_than_khi"}, rules)), ["--than-khi: khong_co_than_khi"],
		"Thần khí lạ bị báo, Thần khí thật không")
	t.eq((main.call("bad_debug_ids", {"seed": "5"}, rules) as PackedStringArray).size(), 0, "không cờ → không lỗi")
	return true
