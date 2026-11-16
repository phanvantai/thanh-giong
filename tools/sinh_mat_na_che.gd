extends SceneTree
## Mặt nạ che của tờ mảnh đạo cụ (perf/giat-khung, 16/11): `assets/nen_phong/<phòng>/dao_cu_che.res` — BitMap alpha > 0,5 của
## `dao_cu.png` (md5 PNG ghi trong meta "md5"). WorldView đo độ che thật (nhìn xuyên đạo cụ) bằng mặt nạ này thay vì `get_image()` tờ
## trên GPU lúc dựng phòng (đọc ngược GPU chặn luồng chính 6–16 ms trên Pixel 3). Chạy lại sau mỗi lần sinh / sửa dao_cu.png:
##   GODOT --headless --path . -s res://tools/sinh_mat_na_che.gd            # chỉ phòng có PNG mới / đổi
##   GODOT --headless --path . -s res://tools/sinh_mat_na_che.gd -- --tat-ca  # dựng lại hết
## Test `test_hinh_kg::test_mat_na_che_khop` chốt md5 khớp PNG hiện hành.

const ROOT := "res://assets/nen_phong/"


func _init() -> void:
	var all := OS.get_cmdline_user_args().has("--tat-ca")
	var made := 0
	var same := 0
	for d: String in DirAccess.get_directories_at(ROOT):
		var png := ROOT + d + "/dao_cu.png"
		if not FileAccess.file_exists(png):
			continue
		var out := ROOT + d + "/dao_cu_che.res"
		var md5 := FileAccess.get_md5(png)
		if not all and FileAccess.file_exists(out):
			var old := ResourceLoader.load(out, "BitMap", ResourceLoader.CACHE_MODE_IGNORE) as BitMap
			if old != null and str(old.get_meta("md5", "")) == md5:
				same += 1
				continue
		var bm := make_mask(png)
		if bm == null:
			push_error("không đọc được %s" % png)
			continue
		bm.set_meta("md5", md5)
		var err := ResourceSaver.save(bm, out, ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			push_error("không ghi được %s (%d)" % [out, err])
			continue
		made += 1
	print("mặt nạ che: %d mới, %d giữ nguyên" % [made, same])
	quit(0)


static func make_mask(png: String) -> BitMap:
	var img := Image.load_from_file(ProjectSettings.globalize_path(png))
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	var bm := BitMap.new()
	bm.create_from_image_alpha(img, 0.5)
	return bm
