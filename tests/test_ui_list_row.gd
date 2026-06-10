@tool
extends McpTestSuite

const ACTION_LIST_ROW_SCENE := "res://resources/ui/components/ui_action_list_row.tscn"
const INFO_LIST_ROW_SCENE := "res://resources/ui/components/ui_info_list_row.tscn"


func suite_name() -> String:
	return "ui_list_row"


func test_action_list_row_scene_exposes_api() -> void:
	var scene: PackedScene = load(ACTION_LIST_ROW_SCENE)
	var row = scene.instantiate()
	assert_true(row != null, "操作列表行应可实例化")
	assert_true(row.has_method("setup_content"), "操作列表行应提供 setup_content")
	assert_true(row.has_method("add_action"), "操作列表行应提供 add_action")
	assert_true(row.has_signal("action_pressed"), "操作列表行应发射 action_pressed")
	row.free()


func test_info_list_row_scene_exposes_setup() -> void:
	var scene: PackedScene = load(INFO_LIST_ROW_SCENE)
	var row = scene.instantiate()
	assert_true(row != null, "信息列表行应可实例化")
	assert_true(row.has_method("setup"), "信息列表行应提供 setup")
	row.free()


func test_market_panel_uses_action_list_row() -> void:
	var script_text := FileAccess.get_file_as_string("res://scripts/ui/market_panel.gd")
	assert_true(script_text.contains("ACTION_LIST_ROW_SCENE"), "市场面板应使用操作列表行组件")
	assert_false(script_text.contains("HBoxContainer.new()"), "市场面板不应再内联 HBox 行")


func test_tech_tree_panel_uses_action_list_row() -> void:
	var script_text := FileAccess.get_file_as_string("res://scripts/ui/tech_tree_panel.gd")
	assert_true(script_text.contains("ACTION_LIST_ROW_SCENE"), "科技树面板应使用操作列表行组件")
	assert_true(script_text.contains("apply_tab_container_style"), "科技树 Tab 应换肤")


func test_milestone_panel_uses_info_list_row() -> void:
	var script_text := FileAccess.get_file_as_string("res://scripts/ui/milestone_panel.gd")
	assert_true(script_text.contains("INFO_LIST_ROW_SCENE"), "里程碑面板应使用信息列表行组件")
	assert_false(script_text.contains("VBoxContainer.new()"), "里程碑面板不应再内联 VBox 行")
