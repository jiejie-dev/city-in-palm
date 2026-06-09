@tool
extends McpTestSuite

const CONFIRM_MODAL_SCENE := "res://resources/ui/components/ui_confirm_modal.tscn"


func suite_name() -> String:
	return "ui_confirm_dialog"


func test_confirm_modal_scene_exists() -> void:
	assert_true(ResourceLoader.exists(CONFIRM_MODAL_SCENE), "需要 UIConfirmModal 预制体")
	var modal_script := FileAccess.get_file_as_string("res://scripts/ui/ui_confirm_modal.gd")
	assert_true(modal_script.contains("extends UIModalFrame"), "确认模态应继承 UIModalFrame")
	assert_true(modal_script.contains("func open_confirm"), "确认模态应提供 open_confirm 入口")
	assert_true(modal_script.contains("_ensure_fullscreen_overlay_host"), "确认模态应挂载到全屏 HUD 层")
	assert_true(modal_script.contains("_apply_fullscreen_layout"), "确认模态应使用全屏遮罩与居中面板布局")


func test_confirm_modal_uses_glass_panel_like_system_menu() -> void:
	var scene: PackedScene = load(CONFIRM_MODAL_SCENE)
	var modal := scene.instantiate()
	assert_true(modal.get_node_or_null("Backdrop/BlurRect") != null, "确认模态应有毛玻璃背景")
	assert_true(modal.get_node_or_null("ModalPanel") != null, "确认模态应有玻璃面板")
	assert_true(modal.get_node_or_null("%ConfirmMessage") != null, "确认模态应有正文标签")
	assert_true(modal.get_node_or_null("%ConfirmOkButton") != null, "确认模态应有确认按钮")
	assert_true(modal.get_node_or_null("%ConfirmCancelButton") != null, "确认模态应有取消按钮")
	modal.free()


func test_confirm_dialog_factory_creates_modal() -> void:
	var helper_script := FileAccess.get_file_as_string("res://scripts/ui/ui_confirm_dialog.gd")
	assert_true(helper_script.contains("UIConfirmModal"), "工厂应创建 UIConfirmModal 实例")
