@tool
extends McpTestSuite

const SETTINGS_SCENE := "res://scenes/ui/settings_panel.tscn"
const MARKET_SCENE := "res://scenes/ui/market_panel.tscn"
const TECH_SCENE := "res://scenes/ui/tech_tree_panel.tscn"


func suite_name() -> String:
	return "ui_modal_frame"


func test_settings_panel_uses_modal_frame() -> void:
	var scene: PackedScene = load(SETTINGS_SCENE)
	var panel = scene.instantiate()
	assert_true(panel != null, "设置面板应可实例化")
	assert_true(panel.has_method("open_modal"), "设置面板应继承模态框能力")
	assert_true(panel.get_node_or_null("Backdrop") != null, "设置面板应有遮罩层")
	assert_true(panel.get_node_or_null("ModalPanel") != null, "设置面板应有居中面板")
	panel.queue_free()


func test_market_and_tech_panels_use_modal_frame() -> void:
	for scene_path in [MARKET_SCENE, TECH_SCENE]:
		var scene: PackedScene = load(scene_path)
		var panel = scene.instantiate()
		assert_true(panel != null, "%s 应可实例化" % scene_path)
		assert_true(panel.get_node_or_null("Backdrop") != null, "%s 应有遮罩层" % scene_path)
		assert_true(panel.get_node_or_null("%CloseButton") != null, "%s 应有关闭按钮" % scene_path)
		panel.queue_free()


func test_hud_objectives_use_progress_bar_and_rows() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	assert_true(hud_script.contains("OBJECTIVE_ROW_SCENE"), "HUD 应使用目标行组件")
	assert_true(hud_script.contains("ObjectivesProgressBar"), "HUD 应绑定目标进度条")
