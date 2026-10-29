@tool
extends EditorImportPlugin
## Trình nhập `llq.astc8` (story 007 vòng 2; docs/07 §10 app ≤ 150 MB): PNG → CompressedTexture2D (.ctex GST2, dữ liệu ảnh thô) định dạng
## ASTC 8×8 — 2 bit/px, ¼ cỡ ASTC 4×4 / ½ ETC2 trong APK VÀ trong bộ nhớ GPU. Trình nhập texture của Godot chỉ có ASTC 4×4.
## Tham số (.import › [params], do tools/sinh_hinh/kgd_astc8.py ghi):
##   va  = base64 các khối VÁ: mỗi mục 4 byte chỉ số khối (u32 LE) + 16 byte khối ASTC thay thế — khối nén làm lệch màu về gần lõi đạn
##         (luật kiem_mau trên bản ĐÃ GIẢI) được thay bằng khối nén của một biến thể an toàn (kgd_astc8.py chọn).
##   md5 = md5 của PNG lúc tính vá. PNG đổi mà chưa tính lại → vá bị BỎ (in cảnh báo), test_nen_phong_vram_giai sẽ trượt → chạy lại
##         python3 tools/sinh_hinh/kgd_astc8.py.
## Không có mipmap (nền phòng vẽ 1 : 1 trên máy 1080p).

const Astc8 := preload("res://addons/llq_astc8/astc8.gd")


func _get_importer_name() -> String:
	return "llq.astc8"


func _get_visible_name() -> String:
	return "Texture ASTC 8×8 (LLQ)"


func _get_recognized_extensions() -> PackedStringArray:
	return PackedStringArray(["png"])


func _get_save_extension() -> String:
	return "ctex"


func _get_resource_type() -> String:
	return "CompressedTexture2D"


func _get_priority() -> float:
	return 0.1   # thấp hơn trình nhập texture của Godot: PNG mới vẫn nhập như texture thường; chỉ .import ghi importer="llq.astc8" dùng


func _get_import_order() -> int:
	return 0


func _get_preset_count() -> int:
	return 1


func _get_preset_name(_i: int) -> String:
	return "Mặc định"


func _get_import_options(_path: String, _preset: int) -> Array[Dictionary]:
	return [{"name": "va", "default_value": ""}, {"name": "md5", "default_value": ""}]


func _get_option_visibility(_path: String, _option: StringName, _options: Dictionary) -> bool:
	return true


func _import(source_file: String, save_path: String, options: Dictionary, _platform_variants: Array[String],
		_gen_files: Array[String]) -> Error:
	var img := Image.new()   # đọc thẳng byte PNG (Image.load_from_file trong trình nhập in cảnh báo "will not work on export")
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(source_file)) != OK or img.is_empty():
		return ERR_FILE_CORRUPT
	var va := str(options.get("va", ""))
	var md5 := str(options.get("md5", ""))
	if va != "" and md5 != FileAccess.get_md5(source_file):
		push_warning("llq.astc8: %s đổi sau lần tính vá (md5) — BỎ vá; chạy python3 tools/sinh_hinh/kgd_astc8.py" % source_file)
		va = ""
	var nen := Astc8.nen(img, Marshalls.base64_to_raw(va) if va != "" else PackedByteArray())
	if nen == null:
		return ERR_CANT_CREATE
	return Astc8.ghi_ctex(nen, "%s.%s" % [save_path, _get_save_extension()])
