@tool
extends McpTestSuite

const FORMATTER_PATH := "res://scripts/ui/player_feedback_formatter.gd"


func suite_name() -> String:
	return "player_feedback_formatters"


func _create_formatter():
	return ResourceLoader.load(
		FORMATTER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	).new()


func test_formats_missing_build_cost_summary() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = _create_formatter()
	var build_cost: Array[Dictionary] = [
		{"resource_id": "wood", "amount": 20},
		{"resource_id": "stone", "amount": 10}
	]
	var current_amounts := {"wood": 5, "stone": 7}
	var resource_names := {"wood": "木材", "stone": "石材"}

	assert_eq(
		formatter.format_missing_cost(build_cost, current_amounts, resource_names),
		"资源不足：木材还差 15，石材还差 3",
		"应该汇总所有不足的建造资源"
	)


func test_formats_build_cost_line_with_display_name() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = _create_formatter()
	var resource_names := {"wood": "木材"}

	assert_true(formatter.has_method("format_build_cost_line"), "需要统一格式化建造成本行")
	if not formatter.has_method("format_build_cost_line"):
		return

	assert_eq(
		formatter.format_build_cost_line("wood", 20, 100, resource_names),
		"  木材: 20 (拥有: 100)",
		"建造成本行应该显示资源中文名"
	)


func test_formats_active_production_summary() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = _create_formatter()
	var step := {
		"output": [{"resource_id": "wood", "amount_per_cycle": 10}],
		"production_time": 5.0
	}
	var resource_names := {"wood": "木材"}

	assert_eq(
		formatter.format_production_line("伐木场", "伐木生产", 0.42, false, step, 1.0, resource_names),
		"伐木场：伐木生产 42% | +10 木材/5秒",
		"应该显示建筑、生产链、进度和每周期产出"
	)


func test_formats_paused_production_summary() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = _create_formatter()
	var step := {
		"output": [{"resource_id": "food", "amount_per_cycle": 15}],
		"production_time": 8.0
	}
	var resource_names := {"food": "粮食"}

	assert_eq(
		formatter.format_production_line("农场", "粮食生产", 0.25, true, step, 1.0, resource_names),
		"农场：粮食生产 暂停 - 资源不足 | +15 粮食/8秒",
		"暂停生产时应该直接说明资源不足"
	)


func test_formats_missing_production_inputs() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = _create_formatter()
	assert_true(formatter.has_method("format_missing_production_inputs"), "需要能汇总生产链输入资源缺口")
	if not formatter.has_method("format_missing_production_inputs"):
		return

	var step := {
		"input": [
			{"resource_id": "water", "amount_per_cycle": 4},
			{"resource_id": "wood", "amount_per_cycle": 3}
		]
	}
	var current_amounts := {"water": 1, "wood": 3}
	var resource_names := {"water": "水", "wood": "木材"}

	assert_eq(
		formatter.format_missing_production_inputs(step, current_amounts, resource_names),
		"缺少：水还差 3",
		"生产暂停时应该告诉玩家具体缺哪种输入资源"
	)


func test_formats_production_pause_reason_for_empty_input_chain() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = _create_formatter()
	assert_true(formatter.has_method("format_production_pause_reason"), "需要汇总生产暂停原因")
	if not formatter.has_method("format_production_pause_reason"):
		return

	var status_report := {
		"blocked_reasons": ["夜间缺少电力照明"],
		"missing_inputs": {},
		"utility_status": {
			"has_road": true,
			"has_power": false,
			"has_water": false,
			"blocked_reasons": ["道路网络未连接发电设施"],
		},
	}

	assert_eq(
		formatter.format_production_pause_reason(status_report),
		"缺少市政服务：夜间缺少电力照明",
		"无输入资源时也应显示具体市政阻塞原因"
	)


func test_formats_production_status_notification() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = _create_formatter()
	assert_true(formatter.has_method("format_production_status_notification"), "需要格式化生产暂停/恢复通知")
	if not formatter.has_method("format_production_status_notification"):
		return

	assert_eq(
		formatter.format_production_status_notification("农场", "paused", "缺少：水资源还差 4"),
		"农场 生产暂停：缺少：水资源还差 4",
		"暂停通知应告诉玩家具体原因"
	)
	assert_eq(
		formatter.format_production_status_notification("农场", "active", ""),
		"农场 生产已恢复",
		"恢复通知应短而明确"
	)


func test_formats_utility_blocked_reasons() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = _create_formatter()
	assert_true(formatter.has_method("format_production_blocked_reasons"), "需要格式化市政服务阻塞原因")
	if not formatter.has_method("format_production_blocked_reasons"):
		return

	assert_eq(
		formatter.format_production_blocked_reasons([
			"道路网络未连接发电设施",
			"道路网络未连接污水处理设施",
		]),
		"缺少市政服务：道路网络未连接发电设施，道路网络未连接污水处理设施",
		"市政阻塞原因应直接说明缺少哪类服务"
	)


func test_formats_building_completed_notification() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = _create_formatter()
	assert_eq(formatter.format_building_completed("简易住宅"), "简易住宅 建造完成")


func test_formats_building_started_notification_with_estimated_time() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = _create_formatter()

	assert_true(formatter.has_method("format_building_started"), "需要统一格式化建造开始通知")
	if not formatter.has_method("format_building_started"):
		return

	assert_eq(
		formatter.format_building_started("简易住宅", 5.0),
		"已开始建造：简易住宅\n预计 5秒完成",
		"建造开始通知应告诉玩家预计完成时间"
	)
