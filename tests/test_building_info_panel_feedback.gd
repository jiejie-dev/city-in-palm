@tool
extends McpTestSuite

const PANEL_SCRIPT_PATH := "res://scripts/ui/building_info_panel.gd"
const BuildingInstanceScript = preload("res://scripts/building/building_instance.gd")


func suite_name() -> String:
	return "building_info_panel_feedback"


func test_refresh_updates_selected_building_construction_status() -> void:
	var panel_script: Script = ResourceLoader.load(
		PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var panel = panel_script.new()
	panel.name_label = Label.new()
	panel.level_label = Label.new()
	panel.status_label = Label.new()
	panel.production_label = Label.new()
	panel.upgrade_button = Button.new()
	panel.demolish_button = Button.new()
	panel.close_button = Button.new()
	var progress_bar := ProgressBar.new()
	panel.set("progress_bar", progress_bar)

	var instance: BuildingInstance = BuildingInstanceScript.create("house", Vector2i.ZERO)
	instance.is_under_construction = true
	instance.construction_progress = 0.25
	panel.current_instance = instance

	assert_true(panel.has_method("refresh_selected_building"), "建筑信息面板需要可测试的刷新入口")
	if not panel.has_method("refresh_selected_building"):
		panel.free()
		return

	panel.refresh_selected_building()
	assert_eq(panel.status_label.text, "建造中: 25%", "首次刷新应显示当前建造进度")
	assert_eq(progress_bar.value, 25.0, "首次刷新应同步建造进度条")

	instance.construction_progress = 0.75
	panel.refresh_selected_building()

	assert_eq(panel.status_label.text, "建造中: 75%", "再次刷新应反映最新建造进度")
	assert_eq(progress_bar.value, 75.0, "再次刷新应同步建造进度条")
	panel.free()
