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

	assert_true(
		ResourceLoader.exists("res://scripts/ui/building_status_tooltip_text.gd"),
		"剩余建造时间应通过 BuildingStatusTooltipText 格式化"
	)

	assert_true(panel.has_method("_get_configured_build_time"), "建筑信息面板需要能从配置读取建造时间")
	if not panel.has_method("_get_configured_build_time"):
		panel.free()
		return
	assert_true(float(panel.call("_get_configured_build_time", "house")) > 0.0, "住宅配置应能读到建造时间")

	var config = panel.call("_get_building_config", "house")
	var remaining_text: String = BuildingStatusTooltipText.format_construction_remaining_time(instance, config)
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


func test_building_info_panel_uses_visible_live_production_progress() -> void:
	var building_info_scene: PackedScene = load("res://scenes/ui/building_info_panel.tscn")
	var panel := building_info_scene.instantiate()
	var progress_bar := panel.get_node_or_null("%ProgressBar") as ProgressBar
	var progress_percent_label := panel.get_node_or_null("%ProgressPercentLabel") as Label
	var panel_script: Script = ResourceLoader.load(
		PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var script_instance = panel_script.new()

	assert_true(progress_bar != null, "建筑详情面板需要生产/建造进度条")
	if progress_bar:
		assert_false(progress_bar.show_percentage, "进度条不应使用内置百分比文本，避免 0%/100% 撑宽导致闪烁")
		assert_true(progress_bar.custom_minimum_size.y >= 14.0, "生产进度条需要足够厚度，便于观察变化")
	assert_true(progress_percent_label != null, "建筑详情面板需要固定宽度的进度百分比标签")
	if progress_percent_label:
		assert_true(progress_percent_label.custom_minimum_size.x >= 52.0, "百分比标签宽度应固定，避免 0% 到 100% 时面板宽度变化")
	assert_true(panel_script.get_source_code().contains("_update_progress_percent_label"), "脚本应集中更新固定宽度百分比标签")
	assert_true(float(script_instance.get("refresh_interval")) <= 0.1, "选中建筑的生产进度刷新间隔应足够短")

	panel.free()
	script_instance.free()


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

	assert_true(
		ResourceLoader.exists("res://scripts/ui/building_status_tooltip_text.gd"),
		"暂停生产文案应集中在 BuildingStatusTooltipText"
	)

	var text: String = BuildingStatusTooltipText.format_paused_production_label(
		"农场",
		chain_config,
		chain
	)
	assert_true(text.contains("暂停"), "暂停生产文案应保留暂停状态")
	assert_true(text.contains("缺少：水资源还差 4"), "暂停生产文案应显示具体输入资源缺口，当前为：%s" % text)
	assert_true(text.contains("+15 粮食/8秒"), "暂停生产文案仍应显示恢复后产出，当前为：%s" % text)

	panel.free()


func test_paused_coal_mine_label_shows_service_reason_not_generic_shortage() -> void:
	var chain_config: ProductionChain = ProductionChainScript.new()
	chain_config.chain_name = "煤矿采集"
	chain_config.steps = [{
		"input": [],
		"output": [{"resource_id": "coal", "amount_per_cycle": 8}],
		"production_time": 10.0
	}]
	var chain: ProductionChainInstance = ProductionChainInstanceScript.create("coal_mine_chain", "building_coal")
	chain.is_paused = true
	var status_report := {
		"blocked_reasons": ["夜间缺少电力照明"],
		"missing_inputs": {},
		"utility_status": {
			"has_road": true,
			"has_power": false,
			"has_water": false,
			"blocked_reasons": ["道路网络未连接发电设施", "道路网络未连接水利设施"],
		},
	}

	var text: String = BuildingStatusTooltipText.format_paused_production_label(
		"煤矿场",
		chain_config,
		chain,
		status_report
	)
	assert_true(
		text.contains("缺少市政服务：夜间缺少电力照明"),
		"无输入资源的采集建筑应显示具体市政阻塞原因，当前为：%s" % text
	)
	assert_false(text.contains("资源不足"), "无输入缺口时不应显示笼统的资源不足，当前为：%s" % text)


func test_paused_production_label_prefers_status_report_blocked_reasons() -> void:
	var panel_script: Script = ResourceLoader.load(
		PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var panel = panel_script.new()
	var chain_config: ProductionChain = ProductionChainScript.new()
	chain_config.chain_name = "木材加工"
	chain_config.steps = [{
		"input": [{"resource_id": "wood", "amount_per_cycle": 10}],
		"output": [{"resource_id": "lumber", "amount_per_cycle": 6}],
		"production_time": 6.0
	}]
	var chain: ProductionChainInstance = ProductionChainInstanceScript.create("lumber_mill_chain", "building_1")
	chain.is_paused = true
	var status_report := {
		"blocked_reasons": ["道路网络未连接发电设施", "道路网络未连接水利设施"],
	}

	var text: String = BuildingStatusTooltipText.format_paused_production_label(
		"木材加工厂",
		chain_config,
		chain,
		status_report
	)
	assert_true(text.contains("缺少市政服务：道路网络未连接发电设施，道路网络未连接水利设施"), "右侧建筑详情应显示生产暂停的具体市政/环境原因，当前为：%s" % text)
	assert_false(text.contains("缺少：木材"), "已有阻塞原因时不应优先显示原料缺口")
	assert_true(text.contains("+6 木材加工品/6秒"), "暂停原因旁仍应显示恢复后的产出数据，当前为：%s" % text)

	panel.free()


func test_building_info_panel_uses_production_status_report_for_selected_building() -> void:
	var panel_script_text := FileAccess.get_file_as_string(PANEL_SCRIPT_PATH)

	assert_true(panel_script_text.contains("BuildingStatusTooltipText.format_production_summary"), "右侧建筑详情应复用建筑状态文本格式化器")
