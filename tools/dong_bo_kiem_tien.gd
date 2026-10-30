extends SceneTree
## Đồng bộ project.godot [admob] từ assets/data/kiem_tien.json (story 008, 1.0.1; docs/07 §14). Plugin AdMob iOS của Poing đọc app id và
## cờ bật từ Project Settings (`admob/general/ios/app_id`, `admob/general/ios/enabled`) — giữ MỘT nguồn là kiem_tien.json: công cụ này sửa
## đúng các dòng đó (giữ nguyên chú thích của project.godot, không dùng ProjectSettings.save()).
##   GODOT --headless --path . -s res://tools/dong_bo_kiem_tien.gd            # ghi; in "đã đổi" / "không đổi"
##   GODOT --headless --path . -s res://tools/dong_bo_kiem_tien.gd -- --kiem  # chỉ kiểm: mã thoát 1 nếu lệch (CI / build_phat_hanh.sh)
##   ... -- --nop-store=android|ios   # ghi như trên, rồi mã thoát 2 nếu `kiem_tien_that` bật mà còn MÃ THỬ của Google cho nền tảng đó
##                                    # (build_phat_hanh.sh aab / ios: không nộp store bản quảng cáo thử — không có doanh thu, sai chính sách)
## tools/build_phat_hanh.sh tự chạy trước khi build. tests/test_kiem_tien_that.gd kiểm không lệch.

const PROJECT := "res://project.godot"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var chi_kiem := args.has("--kiem")
	var nop := ""
	for a in args:
		if a.begins_with("--nop-store="):
			nop = a.get_slice("=", 1)
	var c := CauHinhKiemTien.doc()
	for l in c.loi:
		printerr("dong_bo_kiem_tien: kiem_tien.json: " + l)
	var cu := FileAccess.get_file_as_string(PROJECT)
	var moi := ap_dung(cu, c)
	if nop != "" and c.kiem_tien_that and c.dung_ma_thu(nop):
		printerr("dong_bo_kiem_tien: kiem_tien.json còn MÃ THỬ của Google cho %s (%s) — điền app id / ad unit id thật rồi build lại" %
			[nop, c.app_id(nop)])
		if moi != cu:
			_ghi(moi)
		quit(2)
		return
	if moi == cu:
		print("dong_bo_kiem_tien: project.godot khớp kiem_tien.json (không đổi)")
		quit(0)
		return
	if chi_kiem:
		printerr("dong_bo_kiem_tien: project.godot [admob] LỆCH kiem_tien.json — chạy tools/dong_bo_kiem_tien.gd")
		quit(1)
		return
	_ghi(moi)
	quit(0)


func _ghi(moi: String) -> void:
	var f := FileAccess.open(PROJECT, FileAccess.WRITE)
	f.store_string(moi)
	f.close()
	print("dong_bo_kiem_tien: đã đổi project.godot [admob] theo kiem_tien.json")


## Giá trị project.godot [admob] mà kiem_tien.json đòi (khóa trong section → chuỗi giá trị đúng cú pháp project.godot).
static func gia_tri(c: CauHinhKiemTien) -> Dictionary:
	return {
		"general/android/enabled": "false",   # Android do addons/llq_kiem_tien lo (bật / tắt theo preset)
		"general/android/app_id": '"%s"' % c.app_id("android"),
		"general/ios/enabled": "true" if c.kiem_tien_that else "false",
		"general/ios/app_id": '"%s"' % c.app_id("ios"),
	}


## Thay giá trị các khóa trong section [admob] của văn bản project.godot (giữ mọi dòng khác).
static func ap_dung(text: String, c: CauHinhKiemTien) -> String:
	var want := gia_tri(c)
	var lines := text.split("\n")
	var in_admob := false
	for i in lines.size():
		var l := lines[i]
		if l.begins_with("["):
			in_admob = l.strip_edges() == "[admob]"
			continue
		if not in_admob or l.begins_with(";"):
			continue
		var eq := l.find("=")
		if eq <= 0:
			continue
		var k := l.substr(0, eq)
		if want.has(k):
			lines[i] = "%s=%s" % [k, want[k]]
	return "\n".join(lines)
