@tool
extends EditorPlugin
## Adds the Feel Android library (built from native/) to Android exports.

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = FeelExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class FeelExport:
	extends EditorExportPlugin

	func _get_name() -> String:
		return "Feel"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["feel/bin/feel-release.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["com.google.oboe:oboe:1.11.2"])
