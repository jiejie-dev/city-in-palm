@tool
extends McpTestSuite

const FORMATTER_PATH := "res://scripts/ui/player_feedback_formatter.gd"


func suite_name() -> String:
	return "player_feedback_formatters"


func test_formats_missing_build_cost_summary() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = ResourceLoader.load(FORMATTER_PATH).new()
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


func test_formats_active_production_summary() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = ResourceLoader.load(FORMATTER_PATH).new()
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

	var formatter = ResourceLoader.load(FORMATTER_PATH).new()
	var step := {
		"output": [{"resource_id": "food", "amount_per_cycle": 15}],
		"production_time": 8.0
	}
	var resource_names := {"food": "食物"}

	assert_eq(
		formatter.format_production_line("农场", "粮食生产", 0.25, true, step, 1.0, resource_names),
		"农场：粮食生产 暂停 - 资源不足 | +15 食物/8秒",
		"暂停生产时应该直接说明资源不足"
	)


func test_formats_building_completed_notification() -> void:
	assert_true(ResourceLoader.exists(FORMATTER_PATH), "需要玩家反馈文本格式化器")
	if not ResourceLoader.exists(FORMATTER_PATH):
		return

	var formatter = ResourceLoader.load(FORMATTER_PATH).new()
	assert_eq(formatter.format_building_completed("简易住宅"), "简易住宅 建造完成")
