extends SceneTree
## Giải texture NÉN VRAM ra PNG để kiểm màu trên đúng bản chạy trên điện thoại (07 §9.1; review chéo M2: kiem_mau chỉ quét PNG gốc,
## ETC2 của nền c1_phu kéo lõi đạn A từ ΔE00 26,6 xuống 14,8). Luồng D. Chỉ headless:
##   GODOT --headless --path . -s tools/sinh_hinh/giai_vram.gd -- ctex <thư mục ra> [res://assets/....png ...]
##       Bản ĐÃ NHẬP: đọc `.import` của từng ảnh có `compress/mode=2`, lấy tệp `.ctex` của điện thoại (`path.etc2` / `path.astc`),
##       giải (GST2 → Image.create_from_data → decompress) → <ra>/<đường dẫn tương đối assets>.png. Không đưa ảnh = mọi ảnh mode=2.
##   GODOT --headless --path . -s tools/sinh_hinh/giai_vram.gd -- thu <thư mục ra> <kieu,kieu> <ảnh PNG tuyệt đối> ...
##       Thử nén từ PNG gốc (kiểu: etc2 | astc; như trình nhập Godot: `high_quality=false` → ETC2, `true` → ASTC 4×4 trên điện thoại)
##       rồi giải → <ra>/<kieu>/<đường dẫn tương đối assets>.png. kg_import.py dùng để chọn kiểu nén cho nền phòng.
##   GODOT --headless --path . -s tools/sinh_hinh/giai_vram.gd -- astc8 <thư mục ra> <ảnh PNG tuyệt đối | @danh_sách> ...
##       (story 007 vòng 2) Nén ASTC 8×8 đúng như trình nhập `llq.astc8` (addons/llq_astc8/astc8.gd, chưa vá) → <ra>/<rel>.bin (khối thô,
##       16 byte/khối, hàng khối trái → phải, trên → dưới) + <ra>/<rel> (PNG đã giải). kgd_astc8.py dùng để tìm khối trượt và nén thử biến thể.
##   GODOT --headless --path . -s tools/sinh_hinh/giai_vram.gd -- giai_bin <rộng>x<cao> <tệp .bin> ...
##       Giải khối ASTC 8×8 thô (đã vá) → <tệp>.png cạnh tệp .bin (kgd_astc8.py kiểm lại bản cuối).
## In một dòng JSON {"tep": [...], "loi": [...]} ở cuối (dòng bắt đầu bằng `GIAI_VRAM `).

const GOC := "res://assets/"


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		printerr("giai_vram: thiếu tham số (ctex|thu) <thư mục ra> ...")
		quit(2)
		return
	var ra: String = a[1]
	var tep: Array = []
	var loi: Array = []
	if a[0] == "ctex":
		var ds: PackedStringArray = a.slice(2) if a.size() > 2 else _anh_nen_vram(GOC)
		for res: String in ds:
			var kq: Variant = giai_ctex(res)
			if kq is Image:
				var rel := res.trim_prefix(GOC)
				var p := ra.path_join(rel)
				DirAccess.make_dir_recursive_absolute(p.get_base_dir())
				(kq as Image).save_png(p)
				tep.append(rel)
			else:
				loi.append("%s: %s" % [res, str(kq)])
	elif a[0] == "thu" and a.size() > 3:
		var kieu := {"etc2": Image.COMPRESS_ETC2, "astc": Image.COMPRESS_ASTC, "astc8": Image.COMPRESS_ASTC}
		var goc_tuyet_doi := ProjectSettings.globalize_path(GOC)
		var ds: PackedStringArray = []
		for x: String in a.slice(3):
			if x.begins_with("@"):   # @tệp: danh sách ảnh, mỗi dòng một đường dẫn
				for dong: String in FileAccess.get_file_as_string(x.substr(1)).split("\n", false):
					ds.append(dong.strip_edges())
			else:
				ds.append(ProjectSettings.globalize_path(x) if x.begins_with("res://") else x)
		for duong: String in ds:
			var img := Image.load_from_file(duong)
			if img == null or img.is_empty():
				loi.append("%s: không đọc được" % duong)
				continue
			var co_alpha := img.detect_alpha() != Image.ALPHA_NONE
			img.convert(Image.FORMAT_RGBA8 if co_alpha else Image.FORMAT_RGB8)
			if co_alpha:
				img.fix_alpha_edges()   # như trình nhập (process/fix_alpha_border=true): đổi RGB điểm trong suốt cạnh mép → khối nén khác
			var rel := duong.trim_prefix(goc_tuyet_doi) if duong.begins_with(goc_tuyet_doi) else duong.get_file()
			for k: String in a[2].split(","):
				if not kieu.has(k):
					loi.append("kiểu lạ %s" % k)
					continue
				var b := img.duplicate() as Image
				var e := b.compress(kieu[k], Image.COMPRESS_SOURCE_SRGB, Image.ASTC_FORMAT_8x8 if k == "astc8" else Image.ASTC_FORMAT_4x4)
				if e != OK or b.decompress() != OK:
					loi.append("%s %s: nén/giải lỗi %d" % [rel, k, e])
					continue
				var p := ra.path_join(k).path_join(rel)
				DirAccess.make_dir_recursive_absolute(p.get_base_dir())
				b.save_png(p)
				tep.append("%s/%s" % [k, rel])
	elif a[0] == "astc8" and a.size() > 2:
		var astc8: Script = load("res://addons/llq_astc8/astc8.gd")
		var goc_tuyet_doi := ProjectSettings.globalize_path(GOC)
		for duong: String in _ds_anh(a.slice(2)):
			var img := Image.load_from_file(duong)
			if img == null or img.is_empty():
				loi.append("%s: không đọc được" % duong)
				continue
			var nen: Image = astc8.call("nen", img)
			if nen == null:
				loi.append("%s: nén ASTC 8×8 lỗi" % duong)
				continue
			var rel := duong.trim_prefix(goc_tuyet_doi) if duong.begins_with(goc_tuyet_doi) else duong.get_file()
			var p := ra.path_join(rel)
			DirAccess.make_dir_recursive_absolute(p.get_base_dir())
			var f := FileAccess.open(p + ".bin", FileAccess.WRITE)
			f.store_buffer(nen.get_data())
			f.close()
			var g := nen.duplicate() as Image
			g.decompress()
			g.convert(Image.FORMAT_RGBA8)
			g.save_png(p)
			tep.append(rel)
	elif a[0] == "giai_bin" and a.size() > 2:
		var wh := a[1].split("x")
		for duong: String in a.slice(2):
			var data := FileAccess.get_file_as_bytes(duong)
			var img := Image.create_from_data(int(wh[0]), int(wh[1]), false, Image.FORMAT_ASTC_8x8, data)
			if img == null or img.is_empty() or img.decompress() != OK:
				loi.append("%s: giải lỗi" % duong)
				continue
			img.convert(Image.FORMAT_RGBA8)
			img.save_png(duong.get_basename() + ".png")
			tep.append(duong)
	else:
		printerr("giai_vram: chế độ lạ " + a[0])
		quit(2)
		return
	print("GIAI_VRAM " + JSON.stringify({"tep": tep, "loi": loi}))
	quit(0 if loi.is_empty() else 1)


## Danh sách ảnh: đường dẫn tuyệt đối, res://, hoặc @tệp (mỗi dòng một đường dẫn).
static func _ds_anh(args: PackedStringArray) -> PackedStringArray:
	var ds: PackedStringArray = []
	for x: String in args:
		if x.begins_with("@"):
			for dong: String in FileAccess.get_file_as_string(x.substr(1)).split("\n", false):
				ds.append(dong.strip_edges())
		else:
			ds.append(ProjectSettings.globalize_path(x) if x.begins_with("res://") else x)
	return ds


## Basis Universal (`compress/mode=4`, UASTC — story 007: tờ có alpha + nền phòng nhỏ hơn ASTC thô ~4 lần trên đĩa, cùng ASTC 4×4 trong
## bộ nhớ điện thoại): một .ctex cho mọi máy, chuyển mã lúc nạp (điện thoại → ASTC 4×4, Mac → BC7). Giải qua chính trình nạp của Godot
## (CompressedTexture2D → get_image → decompress) → RGBA8. UASTC → BC7 / ASTC đều là bản chuyển mã gần như không mất của cùng khối UASTC.
static func _giai_basis(res: String) -> Variant:
	var tex := ResourceLoader.load(res, "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	if tex == null:
		return "không nạp được (basis)"
	var img := tex.get_image()
	if img == null or img.is_empty():
		return "get_image rỗng (basis)"
	if img.has_mipmaps():
		img.clear_mipmaps()
	if img.is_compressed() and img.decompress() != OK:
		return "decompress lỗi (basis, fmt %d)" % img.get_format()
	img.convert(Image.FORMAT_RGBA8)
	return img


## Mọi ảnh dưới `goc` có `.import` nén VRAM (compress/mode=2) hoặc Basis Universal (compress/mode=4).
static func _anh_nen_vram(goc: String) -> PackedStringArray:
	var ds: PackedStringArray = []
	for d: String in DirAccess.get_directories_at(goc):
		ds.append_array(_anh_nen_vram(goc.path_join(d)))
	for f: String in DirAccess.get_files_at(goc):
		var t := FileAccess.get_file_as_string(goc.path_join(f)) if f.ends_with(".png.import") else ""
		if t.find("compress/mode=2") >= 0 or t.find("compress/mode=4") >= 0 or t.find('importer="llq.astc8"') >= 0:
			ds.append(goc.path_join(f.trim_suffix(".import")))
	return ds


## Giải tệp .ctex của điện thoại (ETC2 hoặc ASTC) của một ảnh đã nhập → Image RGBA8 (lỗi → chuỗi). Tĩnh: tests/test_hinh_kg.gd gọi
## thẳng qua `load(<đường dẫn tệp này>).giai_ctex(res)` (không dựng SceneTree).
static func giai_ctex(res: String) -> Variant:
	var imp := FileAccess.get_file_as_string(res + ".import")
	if imp.is_empty():
		return "chưa nhập"
	if imp.find("compress/mode=4") >= 0:
		return _giai_basis(res)
	# llq.astc8 (story 007 vòng 2): một .ctex duy nhất `path=` (không bản theo nền tảng)
	var m := RegEx.create_from_string('path\\.(?:etc2|astc)="(res://[^"]+\\.ctex)"').search(imp)
	if m == null and imp.find('importer="llq.astc8"') >= 0:
		m = RegEx.create_from_string('\npath="(res://[^"]+\\.ctex)"').search(imp)
	if m == null:
		return "không có bản etc2/astc trong .import"
	var f := FileAccess.open(m.get_string(1), FileAccess.READ)
	if f == null:
		return "không mở được " + m.get_string(1)
	if f.get_buffer(4).get_string_from_ascii() != "GST2":
		return "không phải GST2"
	for i in 8:            # version, w, h, flags, mipmap limit, 3 dự trữ
		f.get_32()
	var kieu_du_lieu := f.get_32()
	if kieu_du_lieu != 0:   # 0 = ảnh thô (VRAM); 1 PNG, 2 WebP, 3 Basis — không phải bản nén VRAM khối
		return "data_format %d (không phải VRAM thô)" % kieu_du_lieu
	var w := f.get_16()
	var h := f.get_16()
	var mip := f.get_32()
	var fmt := f.get_32()
	var data := f.get_buffer(f.get_length() - f.get_position())
	var img := Image.create_from_data(w, h, mip > 0, fmt as Image.Format, data)
	if img == null or img.is_empty():
		return "create_from_data lỗi (fmt %d)" % fmt
	if mip > 0:
		# chỉ giữ mức 0 (mức gốc là mức vẽ lớn nhất; astcenc giải chuỗi mip cỡ lẻ lỗi "dst_ofs % 8")
		img = Image.create_from_data(w, h, false, fmt as Image.Format, data.slice(0, img.get_mipmap_offset(1)))
	if img.is_compressed():
		img.decompress()
	if img.is_compressed():
		return "decompress lỗi (fmt %d)" % fmt
	img.convert(Image.FORMAT_RGBA8)
	return img
