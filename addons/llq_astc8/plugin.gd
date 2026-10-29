@tool
extends EditorPlugin
## Đăng ký trình nhập `llq.astc8` (importer.gd). Chỉ chạy trong editor / `--headless --import` / `--export-*`; game không cần (tệp .ctex
## nhập ra là CompressedTexture2D thường).

var _importer: EditorImportPlugin


func _enter_tree() -> void:
	_importer = preload("res://addons/llq_astc8/importer.gd").new()
	add_import_plugin(_importer)


func _exit_tree() -> void:
	remove_import_plugin(_importer)
	_importer = null
