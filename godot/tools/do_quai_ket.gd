extends SceneTree
## Đo % quái kẹt theo sơ đồ (THIET_KE_MAN §7.2–§7.3, docs/06 §0.3). Chạy trong games/lac-long-quan/godot/:
##
##   GODOT --headless --path . -s res://tools/do_quai_ket.gd                 # mọi sơ đồ chiến đấu + 8 mẫu, cách 3 ô
##   GODOT --headless --path . -s res://tools/do_quai_ket.gd -- --cach=2 --hb=6,8
##
## Mỗi cặp (điểm `s`, chỗ người chơi đứng cách `--cach` ô, tới được bằng BFS): một quái đi bộ hb r đi tối đa 2.400 px, bước 2 px, va tường
## bằng `Grid.move_circle`, hướng chính theo từng cách lái, kẹt thì thử lệch ±45°/±90° (như AIKit.walk). Cột:
##   nav   — NavField (trường dòng có trọng số của lõi, `world.nav`; mọi AI quái của luồng B đi qua đây) — mục tiêu 0%
##   thang — lái thẳng cũ (hướng tới người chơi), mốc so sánh
## (Cột `aikit` — BFS riêng cũ của B — đã gỡ 19/10: AIKit nay dùng chung NavField nên cột đó trùng cột nav.)
## Mã thoát 1 nếu cột nav có cặp kẹt.

const T := preload("res://tests/test_core_nav.gd")
const MODES: PackedStringArray = ["nav", "thang"]


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var stride := maxi(1, int(str(args.get("cach", "3"))))
	var radii: Array[float] = []
	for x in str(args.get("hb", "6,8")).split(",", false):
		radii.append(float(x))
	var rooms: Dictionary = T.combat_rooms(RulesData.get_default())
	var ids: Array = rooms.keys()
	ids.sort()
	var bad := 0
	var t0 := Time.get_ticks_msec()
	print("Sơ đồ          hb   cặp   nav kẹt   thẳng kẹt")
	var sums := {"nav": [0, 0], "thang": [0, 0]}
	for id: String in ids:
		var rows: Array = (rooms[id] as Dictionary).get("luoi", [])
		for r in radii:
			var line := "%-14s %3d" % [id, int(r)]
			var pairs := 0
			for mode: String in MODES:
				var m: Array = T.measure(rows, r, mode, stride)
				pairs = int(m[0])
				var s: Array = sums[mode]
				s[0] = int(s[0]) + int(m[0])
				s[1] = int(s[1]) + int(m[1])
				if mode == "nav":
					line += " %5d" % pairs
					bad += int(m[1])
				line += "   %5.1f%%" % (100.0 * float(m[1]) / maxf(1.0, float(m[0])))
			print(line)
	for mode: String in MODES:
		var s: Array = sums[mode]
		print("Tổng %-6s: %d/%d cặp kẹt (%.2f%%)" % [mode, int(s[1]), int(s[0]), 100.0 * float(s[1]) / maxf(1.0, float(s[0]))])
	print("(%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	RulesData.reset_default()
	EnemyAI.clear_cache()
	quit(0 if bad == 0 else 1)
