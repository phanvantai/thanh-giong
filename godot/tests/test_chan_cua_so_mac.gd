extends RefCounted
## Luật chủ dự án 19/10: game không được mở cửa sổ trên Mac (main.gd::cam_cua_so_mac). Headless và điện thoại vẫn chạy.


func test_chan_cua_so_mac(t: Object) -> bool:
	var main: GDScript = load("res://scripts/main.gd") as GDScript
	t.check(main.call("cam_cua_so_mac", "macOS", "macOS", ""), "Mac có cửa sổ → chặn")
	t.check(main.call("cam_cua_so_mac", "macOS", "macOS", "0"), "biến khác 1 → vẫn chặn")
	t.check(not main.call("cam_cua_so_mac", "macOS", "headless", ""), "Mac --headless → chạy")
	t.check(not main.call("cam_cua_so_mac", "Android", "android", ""), "Pixel 3 → chạy")
	t.check(not main.call("cam_cua_so_mac", "iOS", "iOS", ""), "iOS → chạy")
	t.check(not main.call("cam_cua_so_mac", "macOS", "macOS", "1"), "chủ dự án đặt LLQ_CHO_CUA_SO_MAC=1 → chạy")
	# Lần chạy test này là headless → không bị chặn (run_tests, phat_lai, kịch bản headless vẫn dùng main.tscn được).
	t.check(not main.call("cam_cua_so_mac", OS.get_name(), DisplayServer.get_name(), ""), "lần chạy hiện tại (headless) không bị chặn")
	return true
