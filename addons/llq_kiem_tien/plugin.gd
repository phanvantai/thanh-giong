@tool
extends EditorPlugin
## Đăng ký export plugin `export_plugin.gd` (Android, 1.0.1 kiếm tiền thật). Chỉ chạy trong editor / `--headless --export-*`; game không cần.

var _exp: EditorExportPlugin


func _enter_tree() -> void:
	_exp = preload("res://addons/llq_kiem_tien/export_plugin.gd").new()
	add_export_plugin(_exp)


func _exit_tree() -> void:
	remove_export_plugin(_exp)
	_exp = null
