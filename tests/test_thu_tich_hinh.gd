extends RefCounted
## Mọi trang Thư Tịch có `hinh` phải trỏ tới tệp có thật (codex.gd lặng lẽ bỏ hình nếu thiếu tệp — lỗi 1.1: 5 trang quái chương 4 trỏ
## `quai/c4_<id>.png` trong khi tờ quái là `quai/<id>.png`, trang hiện không hình mà không test nào báo). Kiểm cả trang beta
## (runner ép bật mọi bản). Quy ước tests/run_tests.gd.


func test_moi_trang_co_hinh_tro_toi_tep_co_that(t: Object) -> bool:
	TinhNangBeta.ep(true)
	var thieu: Array = []
	for p: Variant in ThuTich.pages():
		var d := p as Dictionary
		var hinh := str(d.get("hinh", ""))
		if hinh == "" or hinh == "<null>":
			continue
		var file := hinh.get_slice("#", 0)
		if str(d.get("nhom", "")) == "vu_khi":
			continue   # vũ khí dùng tờ chung VK_LON khi thiếu tệp riêng (codex.gd)
		if not ResourceLoader.exists("res://assets/" + file):
			thieu.append("%s → %s" % [d.get("id", "?"), file])
	t.eq(thieu, [], "trang Thư Tịch trỏ tới hình không có")
	return true
