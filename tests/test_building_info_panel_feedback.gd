@tool
extends McpTestSuite

const PANEL_SCRIPT_PATH := "res://scripts/ui/building_info_panel.gd"
const BuildingInstanceScript = preload("res://scripts/building/building_instance.gd")
const ProductionChainScript = preload("res://scripts/production/production_chain.gd")
const ProductionChainInstanceScript = preload("res://scripts/production/production_chain_instance.gd")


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
	panel.set("construction_remaining_label", Label.new())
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


func test_refresh_shows_construction_remaining_time() -> void:
	var panel_script: Script = ResourceLoader.load(
		PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var panel = panel_script.new()
	panel.name_label = Label.new()
	panel.level_label = Label.new()
	panel.status_label = Label.new()
	panel.set("construction_remaining_label", Label.new())
	panel.production_label = Label.new()
	panel.upgrade_button = Button.new()
	panel.demolish_button = Button.new()
	panel.close_button = Button.new()
	panel.progress_bar = ProgressBar.new()

	var instance: BuildingInstance = BuildingInstanceScript.create("house", Vector2i.ZERO)
	instance.is_under_construction = true
	instance.construction_progress = 0.25
	panel.current_instance = instance

	assert_true(panel.has_method("_format_construction_remaining_time"), "建筑信息面板需要格式化剩余建造时间")
	if not panel.has_method("_format_construction_remaining_time"):
		panel.free()
		return

	assert_true(panel.has_method("_get_configured_build_time"), "建筑信息面板需要能从配置读取建造时间")
	if not panel.has_method("_get_configured_build_time"):
		panel.free()
		return
	assert_true(float(panel.call("_get_configured_build_time", "house")) > 0.0, "住宅配置应能读到建造时间")

	var remaining_text: String = panel.call("_format_construction_remaining_time", instance)
	assert_true(remaining_text.begins_with("剩余: "), "剩余时间格式化应有清楚标签")
	assert_true(remaining_text.ends_with("秒"), "剩余时间格式化应以秒为单位")

	panel.refresh_selected_building()

	var remaining_label := panel.get("construction_remaining_label") as Label
	assert_true(remaining_label != null, "建筑信息面板需要持有剩余时间标签")
	if remaining_label == null:
		panel.free()
		return

	assert_eq(remaining_label.text, remaining_text, "刷新后标签应显示格式化后的剩余时间")
	assert_true(remaining_label.visible, "施工中应显示剩余时间")

	instance.construction_progress = 1.0
	instance.is_under_construction = false
	panel.refresh_selected_building()
	assert_false(remaining_label.visible, "建造完成后应隐藏剩余时间")

	panel.free()


func test_completion_event_refreshes_selected_building_panel() -> void:
	var panel_script: Script = ResourceLoader.load(
		PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var panel = panel_script.new()
	panel.name_label = Label.new()
	panel.level_label = Label.new()
	panel.status_label = Label.new()
	panel.set("construction_remaining_label", Label.new())
	panel.production_label = Label.new()
	panel.upgrade_button = Button.new()
	panel.demolish_button = Button.new()
	panel.close_button = Button.new()
	panel.progress_bar = ProgressBar.new()

	var instance: BuildingInstance = BuildingInstanceScript.create("house", Vector2i.ZERO)
	instance.is_under_construction = true
	instance.construction_progress = 0.6
	panel.current_instance = instance
	panel.visible = true
	panel.refresh_selected_building()

	assert_true(panel.has_method("_on_building_completed"), "建筑信息面板需要响应建造完成事件")
	if not panel.has_method("_on_building_completed"):
		panel.free()
		return

	instance.is_under_construction = false
	instance.construction_progress = 1.0
	panel.call("_on_building_completed", instance)

	var remaining_label := panel.get("construction_remaining_label") as Label
	assert_eq(panel.status_label.text, "运行中", "当前建筑完成后面板应立即切换到运行状态")
	assert_true(remaining_label != null and remaining_label.visible == false, "当前建筑完成后应隐藏剩余时间")
	assert_false(panel.progress_bar.visible, "当前建筑完成后施工进度条应隐藏")

	var unrelated := BuildingInstanceScript.create("house", Vector2i.ONE)
	panel.status_label.text = "保持当前"
	panel.call("_on_building_completed", unrelated)
	assert_eq(panel.status_label.text, "保持当前", "其他建筑完成不应刷新当前面板")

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


func test_paused_production_label_shows_missing_input_details() -> void:
	var panel_script: Script = ResourceLoader.load(
		PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var panel = panel_script.new()
	var chain_config: ProductionChain = ProductionChainScript.new()
	chain_config.chain_name = "灌溉生产"
	chain_config.steps = [{
		"input": [{"resource_id": "water", "amount_per_cycle": 4}],
		"output": [{"resource_id": "food", "amount_per_cycle": 15}],
		"production_time": 8.0
	}]
	var chain: ProductionChainInstance = ProductionChainInstanceScript.create("irrigation_chain", "building_1")
	chain.is_paused = true

	assert_true(panel.has_method("_format_paused_production_label"), "暂停生产时面板需要格式化具体资源缺口")
	if not panel.has_method("_format_paused_production_label"):
		panel.free()
		return

	var text: String = panel.call("_format_paused_production_label", "农场", chain_config, chain)
	assert_true(text.contains("暂停"), "暂停生产文案应保留暂停状态")
	assert_true(text.contains("缺少：水资源还差 4"), "暂停生产文案应显示具体输入资源缺口，当前为：%s" % text)
	assert_true(text.contains("+15 食物/8秒"), "暂停生产文案仍应显示恢复后产出，当前为：%s" % text)

	panel.free()
