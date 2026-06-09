@tool
extends McpTestSuite

const SETTINGS_SCENE := "res://scenes/ui/settings_panel.tscn"
const MARKET_SCENE := "res://scenes/ui/market_panel.tscn"
const TECH_SCENE := "res://scenes/ui/tech_tree_panel.tscn"
const SYSTEM_MENU_SCENE := "res://scenes/ui/system_menu_panel.tscn"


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


func test_modal_frame_supports_blur_backdrop_and_fade_helpers() -> void:
	var modal_script := FileAccess.get_file_as_string("res://scripts/ui/ui_modal_frame.gd")
	var animation_script := FileAccess.get_file_as_string("res://scripts/ui/ui_animations.gd")
	assert_true(ResourceLoader.exists("res://assets/shaders/modal_backdrop_blur.gdshader"), "模态遮罩模糊 shader 应存在")
	assert_true(modal_script.contains("_ensure_blur_backdrop"), "UIModalFrame 应配置毛玻璃遮罩")
	assert_true(modal_script.contains("_finish_close"), "UIModalFrame 关闭时应等待淡出完成")
	assert_true(animation_script.contains("fade_out"), "UIAnimations 应提供淡出动画")
	assert_true(animation_script.contains("set_ignore_time_scale(true)"), "UI 淡入淡出应在暂停时仍可播放")


func test_system_menu_panel_uses_modal_frame() -> void:
	var scene: PackedScene = load(SYSTEM_MENU_SCENE)
	var panel = scene.instantiate()
	assert_true(panel != null, "系统菜单面板应可实例化")
	assert_true(panel.get_node_or_null("Backdrop/BlurRect") != null, "系统菜单应有模糊层")
	assert_true(panel.get_node_or_null("%CloseButton") != null, "系统菜单应有关闭按钮")
	panel.queue_free()


func test_hud_mounts_secondary_modal_overlays() -> void:
	var hud_scene: PackedScene = load("res://scenes/ui/hud.tscn")
	var hud := hud_scene.instantiate()
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	for modal_name in ["MarketPanel", "TechTreePanel", "MilestonePanel"]:
		var panel := hud.get_node_or_null(modal_name)
		assert_true(panel != null, "HUD 应挂载 %s" % modal_name)
		assert_true(panel.has_method("open_modal"), "%s 应继承模态框能力" % modal_name)

	assert_true(hud_script.contains("HUD_MODAL_NAMES"), "HUD 应集中管理模态名称")
	assert_true(hud_script.contains("_get_hud_modal"), "HUD 应通过子节点打开次级模态")

	hud.free()


func test_hud_objectives_use_progress_bar_and_rows() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	assert_true(hud_script.contains("OBJECTIVE_ROW_SCENE"), "HUD 应使用目标行组件")
	assert_true(hud_script.contains("ObjectivesProgressBar"), "HUD 应绑定目标进度条")
