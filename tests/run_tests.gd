extends SceneTree
## Chạy toàn bộ test: GODOT --headless --path . -s res://tests/run_tests.gd   (chạy `--import` một lần trước nếu có asset mới)
## Mỗi file tests/test_*.gd là một RefCounted có các hàm `test_*(t: Object) -> bool`, trả true ở cuối hàm
## (để phát hiện test dừng giữa chừng vì lỗi script). `t` là đối tượng này: t.check(cond, msg), t.eq(a, b, msg), t.near(a, b, eps, msg).
## Lọc: thêm `-- --loc=<chuỗi>` để chỉ chạy file/hàm có chứa chuỗi đó.
## In "N test, M kiểm tra, K lỗi", mã thoát 0 khi K = 0.
## Có `class_name` mới (vd. NavField, Props, BossBase, FxView) mà chưa `--import` thì file dùng nó báo "Could not find base class / type" →
## chạy `GODOT --headless --path . --import` một lần rồi chạy lại.

var failures: PackedStringArray = PackedStringArray()
var checks: int = 0
var current: String = ""


func _init() -> void:
	var filter := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--loc="):
			filter = a.substr(6)
	var files: PackedStringArray = PackedStringArray()
	var dir := DirAccess.open("res://tests")
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd"):
			files.append(f)
	files.sort()
	var tests_run := 0
	var t0 := Time.get_ticks_msec()
	for f in files:
		var script: GDScript = load("res://tests/" + f) as GDScript
		if script == null or not script.can_instantiate():
			failures.append("%s: không nạp được (lỗi biên dịch)" % f)
			continue
		var obj: Object = script.new()
		for m: Dictionary in obj.get_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			current = "%s::%s" % [f, name]
			TinhNangBeta.ep(true)   # bộ test chạy với tính năng beta (bản 1.1) bật; test_tinh_nang_beta.gd kiểm cả lúc tắt (docs/10 §11)
			if filter != "" and current.find(filter) < 0:
				continue
			var ok: Variant = obj.call(name, self)
			if ok != true:
				failures.append("%s: test dừng giữa chừng (lỗi script) hoặc không trả về true" % current)
			tests_run += 1
	current = "du_lieu"
	for e in RulesData.get_default().errors:
		failures.append("Dữ liệu: " + e)
	print("")
	print("%d test, %d kiểm tra, %d lỗi (%.1f s)" % [tests_run, checks, failures.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	for fl in failures:
		print("  FAIL ", fl)
	# Thả bộ đệm tĩnh để Godot không báo rò rỉ lúc thoát.
	RulesData.reset_default()
	EnemyAI.clear_cache()
	quit(0 if failures.is_empty() else 1)


func check(cond: bool, msg: String = "") -> void:
	checks += 1
	if not cond:
		failures.append("%s: %s" % [current, msg])


func eq(a: Variant, b: Variant, msg: String = "") -> void:
	checks += 1
	var both_num := (a is int or a is float) and (b is int or b is float)
	var both_str := (a is String or a is StringName) and (b is String or b is StringName)
	if typeof(a) != typeof(b) and not both_num and not both_str:
		failures.append("%s: %s (được %s [%s], cần %s [%s])" % [current, msg, str(a), type_string(typeof(a)), str(b), type_string(typeof(b))])
	elif a != b:
		failures.append("%s: %s (được %s, cần %s)" % [current, msg, str(a), str(b)])


func near(a: float, b: float, eps: float, msg: String = "") -> void:
	checks += 1
	if absf(a - b) > eps:
		failures.append("%s: %s (được %s, cần %s ± %s)" % [current, msg, str(a), str(b), str(eps)])
