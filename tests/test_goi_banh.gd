extends RefCounted
## Test smoke prototype gói bánh (Lang Liêu chương 6, concept v0.2 §5.2; tiêu chí pass/fail R&D 03/12, chốt kickoff 05/12).
## Scene độc lập ngoài World: chạy headless không lỗi, luật 3 bước chơi được bằng cách gọi trực tiếp (không cần input thật),
## log JSON ghi đủ số đo P3 (thời gian + lỗi từng bước, lực buộc, điểm Tay nghề). Playtest người thật (≥ 5 người) do R&D tổ chức sau.

const LOG := "user://test_goi_banh/log.jsonl"


func _add(t: Object, n: Control) -> void:
	(t as SceneTree).root.add_child(n)
	if not n.is_node_ready():
		n.call("_ready")


func _free(t: Object, n: Node) -> void:
	(t as SceneTree).root.remove_child(n)
	n.free()


func _clean() -> void:
	var dir := "user://test_goi_banh"
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(f))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))


func _new(t: Object) -> GoiBanh:
	_clean()
	var g := GoiBanh.new()
	g.log_path = LOG
	_add(t, g)
	return g


func _good_leaf(g: GoiBanh) -> Dictionary:
	for l: Dictionary in g.leaves:
		if not bool(l["khuyet"]) and not bool(l["dat"]) and str(l["len"]) == str(g.target_seq[g.placed]):
			return l
	return {}


func _wrong_leaf(g: GoiBanh) -> Dictionary:
	for l: Dictionary in g.leaves:
		if not bool(l["dat"]) and (bool(l["khuyet"]) or str(l["len"]) != str(g.target_seq[g.placed])):
			return l
	return {}


func _play_dat_la(t: Object, g: GoiBanh) -> bool:
	while g.phase == "dat_la":
		var l := _good_leaf(g)
		if l.is_empty():
			return false
		t.check(g.tap_leaf(int(l["id"])) == "dung", "đặt lá đúng thứ tự mẫu")
	return true


func _play_gap_nep(t: Object, g: GoiBanh) -> bool:
	while g.phase == "gap_nep":
		var c: String = g.fold_seq[g.fold_idx]
		t.check(g.tap_corner(c) == "dung", "gấp đúng góc mẫu")
	return true


## Khởi động + chọn mức: đủ lá, đúng số khuyết, mẫu xếp dài trước ngắn sau, chưa có lỗi.
func test_khoi_dong_va_chon_muc(t: Object) -> bool:
	var g := _new(t)
	g.start_level(1)
	t.eq(g.phase, "dat_la", "mức 1 vào thẳng bước đặt lá")
	t.eq(g.leaves.size(), 3, "mức 1: 3 lá")
	t.eq(g.target_seq, ["dai", "vua", "ngan"], "mẫu mức 1: dài → vừa → ngắn")
	t.eq(g.errors, {"dat_la": 0, "gap_nep": 0, "buoc_lat": 0}, "chưa có lỗi")
	_free(t, g)
	var g2 := _new(t)
	g2.start_level(3)
	t.eq(g2.leaves.size(), 7, "mức 3: 5 lá + 2 khuyết")
	var khuyet := 0
	for l: Dictionary in g2.leaves:
		if bool(l["khuyet"]):
			khuyet += 1
	t.eq(khuyet, 2, "mức 3: đúng 2 lá khuyết")
	t.eq(g2.fold_seq.size(), 4, "mức 3: 4 nếp gấp")
	_free(t, g2)
	return true


## Đặt lá: sai thứ tự / lá khuyết đều tính lỗi; đủ 3 lá đúng thì sang gấp nếp.
func test_dat_la_dung_thu_tu_va_loi(t: Object) -> bool:
	var g := _new(t)
	g.start_level(2)
	var w := _wrong_leaf(g)
	t.check(not w.is_empty(), "mức 2 có lá để chạm sai (khuyết hoặc sai thứ tự)")
	t.check(g.tap_leaf(int(w["id"])) != "dung", "chạm sai tính lỗi")
	t.eq(int(g.errors["dat_la"]), 1, "1 lỗi đặt lá")
	t.eq(g.score, 92, "1 lỗi trừ 8 điểm Tay nghề")
	t.check(_play_dat_la(t, g), "đặt đủ lá đúng thứ tự")
	t.eq(g.phase, "gap_nep", "xong đặt lá → sang gấp nếp")
	_free(t, g)
	return true


## Gấp nếp: gấp sai góc tính lỗi; gấp đủ nếp đúng thì sang buộc lạt.
func test_gap_nep_dung_goc(t: Object) -> bool:
	var g := _new(t)
	g.start_level(1)
	t.check(_play_dat_la(t, g), "qua bước đặt lá")
	var target: String = g.fold_seq[g.fold_idx]
	var wrong := "tren_trai"
	if wrong == target:
		wrong = "duoi_phai"
	t.eq(g.tap_corner(wrong), "sai_goc", "gấp sai góc tính lỗi")
	t.eq(int(g.errors["gap_nep"]), 1, "1 lỗi gấp nếp")
	t.check(_play_gap_nep(t, g), "gấp đủ nếp đúng góc")
	t.eq(g.phase, "buoc_lat", "xong gấp nếp → sang buộc lạt")
	_free(t, g)
	return true


## Buộc lạt: trong vùng xanh = tốt, dưới vùng = bung (quá lỏng), trên vùng = nứt (quá chặt); 2 lạt xong thì kết thúc + ghi log.
func test_buoc_lat_vung_xanh_va_ngoai_vung(t: Object) -> bool:
	var g := _new(t)
	g.start_level(1)
	t.check(_play_dat_la(t, g), "qua bước đặt lá")
	t.check(_play_gap_nep(t, g), "qua bước gấp nếp")
	t.eq(g.phase, "buoc_lat", "đang ở bước buộc lạt")
	g.tie_set_force(70.0)
	t.eq(g.tie_release(), "vua", "lực 70 trong vùng mức 1 [55, 85]: tốt")
	t.eq(g.ties_done, 1, "buộc xong lạt 1/2")
	g.tie_set_force(20.0)
	t.eq(g.tie_release(), "long", "lực 20 dưới vùng: quá lỏng, bánh bung")
	t.eq(g.phase, "xong", "buộc đủ 2 lạt → xong")
	t.check(g.score < 100 and g.score > 0, "điểm Tay nghề bị trừ vì 1 lạt lỏng (còn %d)" % g.score)
	var f := FileAccess.open(LOG, FileAccess.READ)
	t.check(f != null, "có file log playtest")
	var lines := []
	if f != null:
		while not f.eof_reached():
			var line := f.get_line().strip_edges()
			if line != "":
				lines.append(line)
		f.close()
	t.eq(lines.size(), 1, "1 dòng log cho 1 bánh xong")
	var entry: Dictionary = JSON.parse_string(lines[0]) if not lines.is_empty() else {}
	t.eq(int(entry.get("muc", 0)), 1, "log ghi đúng mức")
	t.eq(str(entry.get("ket_qua", "")), "xong", "log ghi kết quả xong")
	t.check((entry.get("luc_buoc", []) as Array) == [70.0, 20.0], "log ghi đủ 2 lực buộc")
	t.check((entry.get("loi", {}) as Dictionary).has("dat_la"), "log ghi lỗi từng bước")
	_free(t, g)
	_clean()
	return true


## 3 lỗi trong một bước → bánh hỏng, gói lại từ đầu (lần thử +1), không kẹt.
func test_banh_hong_khi_3_loi(t: Object) -> bool:
	var g := _new(t)
	g.start_level(1)
	for i: int in 3:
		var w := _wrong_leaf(g)
		if w.is_empty():
			break
		g.tap_leaf(int(w["id"]))
	t.eq(g.attempts, 2, "3 lỗi đặt lá → bánh hỏng, sang lần thử 2")
	t.eq(g.phase, "dat_la", "gói lại từ đầu ở bước đặt lá")
	t.eq(int(g.errors["dat_la"]), 0, "lỗi reset cho lần thử mới")
	t.check(g.score < 100, "điểm đã trừ vì lỗi (còn %d)" % g.score)
	_free(t, g)
	_clean()
	return true


## Tiêu đề không tràn mép viewport (hồi quy lỗi phát hiện 07/12 khi Producer quay clip:
## PRESET_CENTER_TOP + position.x = 10 đẩy nhãn 250 px tới 145–395 px, tràn mép phải viewport 270 px).
func test_tieu_de_khong_tran_viewport(t: Object) -> bool:
	var g := _new(t)
	var vw := float(ProjectSettings.get_setting("display/window/size/viewport_width"))
	var title: Label = g._title
	# PRESET_CENTER_TOP: anchor x = 0.5 → mép trái = vw/2 + position.x.
	var left := vw / 2.0 + title.position.x
	var right := left + title.size.x
	t.check(left >= 0.0, "tiêu đề không tràn mép trái (mép trái %.1f)" % left)
	t.check(right <= vw, "tiêu đề không tràn mép phải (mép phải %.1f / viewport %.1f)" % [right, vw])
	t.eq(left, 10.0, "tiêu đề căn giữa với lề 10 px như các nhãn khác")
	_free(t, g)
	return true
