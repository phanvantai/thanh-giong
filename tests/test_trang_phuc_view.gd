extends RefCounted
## Móc hình của trang phục và Giảm chuyển động trong trận (story 007; docs/04 §6, 05 §4.11): WorldView.costume_material gắn lên Long Quân,
## bản in lại "tren" và thân rồng (ChainView nút "Rong"), không tô màu vòng chấm vùng chạm; null = như cũ. Juice không rung màn / chớp trắng
## khi bật giảm chuyển động. Chạy headless trong run_tests.gd (dựng run.tscn, gọi _ready / _process bằng tay như test_giao_dien_m1).

const DT := 1.0 / 60.0


func _make_run(t: Object) -> RunController:
	var tree := t as SceneTree
	var ps := load("res://scenes/run.tscn") as PackedScene
	if tree == null or ps == null:
		return null
	var rc := ps.instantiate() as RunController
	rc.save_enabled = false
	rc.record_to_disk = false
	tree.root.add_child(rc)
	if not rc.is_node_ready():
		for n: Node in [rc.get_node("WorldView"), rc.get_node("HUD"), rc.get_node("Overlay"), rc]:
			n.call("_ready")
	return rc


func _free_run(t: Object, rc: RunController) -> void:
	if rc == null:
		return
	(t as SceneTree).root.remove_child(rc)
	rc.free()
	UiKit.clear_cache()


func _header(seed_value: int, dbg: Dictionary) -> Dictionary:
	var st := RunState.new()
	st.seed_value = seed_value
	st.debug = dbg
	return st.to_header()


func _frame(rc: RunController) -> void:
	rc.advance(DT)
	(rc.get_node("WorldView") as WorldView)._process(DT)


func test_trang_phuc_gan_len_long_quan_va_than_rong_khong_to_vong_cham(t: Object) -> bool:
	# Arrange
	var rc := _make_run(t)
	t.check(rc != null, "dựng được run.tscn")
	if rc == null:
		return true
	rc.start_new(_header(5, {"bat_tu": true, "long_khi": 100}))
	var wv := rc.get_node("WorldView") as WorldView
	var mat := TrangPhuc.material("tp_dong_son")
	t.check(mat != null, "TrangPhuc.material(tp_dong_son) có material")
	for i in 30:
		_frame(rc)
	t.check(wv.costume_material == null and wv.find_child("Player", true, false).get("material") == null,
		"mặc định: Long Quân không material (vẽ như cũ)")
	# Act
	wv.costume_material = mat
	for i in 5:
		_frame(rc)
	var p := rc.world.player
	p.long_khi = float(p.stats.get("lk_max", 100.0))
	LongKhi.start_dragon(rc.world, p)
	for i in 20:
		_frame(rc)
	# Assert
	var rong := wv.find_child("Rong", true, false) as CanvasItem
	t.check(rong != null, "ChainView có nút Rong cho thân rồng")
	if rong != null:
		t.check(rong.material == mat, "thân rồng gắn material trang phục")
	var normal := wv.find_child("Chains", true, false).find_child("Normal", true, false) as CanvasItem
	t.check(normal != null and normal.material == null, "lớp trùm thường + vòng chấm vùng chạm không đổi màu")
	wv.costume_material = null
	t.check(rong == null or rong.material == null, "bỏ trang phục: thân rồng về màu gốc")
	_free_run(t, rc)
	return true


func test_giam_chuyen_dong_khong_rung_khong_chop_trang(t: Object) -> bool:
	# Arrange
	var j := Juice.new()
	j.reduced_motion = true
	# Act
	j.shake(6.0, 0.3)
	j.react({"type": Events.BOSS_DEFEATED, "sub_boss": false})
	j.update(DT)
	# Assert
	t.eq(j.offset, Vector2.ZERO, "giảm chuyển động: không rung màn")
	t.eq(j.white_left, 0.0, "giảm chuyển động: không chớp trắng khi hạ trùm")
	var k := Juice.new()
	k.reduced_motion = false
	k.shake(6.0, 0.3)
	k.update(DT)
	t.check(k.offset != Vector2.ZERO, "mặc định vẫn rung màn")
	return true
