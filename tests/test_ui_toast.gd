@tool
extends McpTestSuite

const TOAST_SCENE := "res://resources/ui/components/ui_toast.tscn"


func suite_name() -> String:
	return "ui_toast"


func test_toast_scene_exposes_show_message() -> void:
	var scene: PackedScene = load(TOAST_SCENE)
	assert_true(scene != null, "Toast 场景应存在")
	var toast = scene.instantiate()
	assert_true(toast != null, "Toast 应可实例化")
	assert_true(toast.has_method("show_message"), "Toast 应提供 show_message")
	toast.free()


func test_hud_uses_toast_for_notifications() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	assert_true(hud_script.contains("TOAST_SCENE"), "HUD 应使用 Toast 场景")
	assert_true(hud_script.contains("MAX_TOASTS"), "HUD 应限制 Toast 数量")
