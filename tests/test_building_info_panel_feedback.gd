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


func test_building_info_panel_requires_demolish_confirmation() -> void:
	var panel_script_text := FileAccess.get_file_as_string(PANEL_SCRIPT_PATH)

	assert_true(
		panel_script_text.contains("demolish_confirm_dialog"),
		"建筑信息面板需要持有拆除确认弹窗"
	)
	assert_true(
		panel_script_text.contains("_show_demolish_confirmation"),
		"点击拆除按钮应先打开确认弹窗"
	)
	assert_true(
		panel_script_text.contains("demolish_confirm_dialog.confirmed.connect(_confirm_demolish)"),
		"确认弹窗确认后才应执行拆除"
	)
	assert_false(
		panel_script_text.contains("func _on_demolish() -> void:\n\tif current_instance:\n\t\tBuildingManager.demolish_building"),
		"拆除按钮不应直接删除建筑"
	)


func test_building_info_panel_formats_management_summary() -> void:
	var panel_script: Script = ResourceLoader.load(
		PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var panel = panel_script.new()
	var instance: BuildingInstance = BuildingInstanceScript.create("woodcutter", Vector2i.ZERO)
	instance.current_workers = 2
	instance.efficiency = 1.25
	instance.is_under_construction = false

	assert_true(panel.has_method("_format_management_summary"), "建筑信息面板需要集中格式化管理摘要")
	if not panel.has_method("_format_management_summary"):
		panel.free()
		return

	var summary: String = panel.call("_format_management_summary", instance)
	assert_eq(
		summary,
		"工人: 2/4 | 效率: 125%",
		"管理摘要应显示工人与效率，当前为：%s" % summary
	)

	panel.free()
