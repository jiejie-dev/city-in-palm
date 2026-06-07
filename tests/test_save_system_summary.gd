@tool
extends McpTestSuite

const SAVE_SYSTEM_PATH := "res://scripts/core/save_system.gd"


func suite_name() -> String:
	return "save_system_summary"


func test_formats_game_duration_for_player_visible_save_info() -> void:
	var save_system: Node = _create_save_system()

	assert_true(save_system.has_method("format_game_duration"), "SaveSystem 需要提供游戏时长格式化")
	if not save_system.has_method("format_game_duration"):
		save_system.free()
		return

	assert_eq(save_system.call("format_game_duration", 0.0), "第 1 天 00:00")
	assert_eq(save_system.call("format_game_duration", 1500.0), "第 2 天 01:00")

	save_system.free()


func test_formats_save_summary_with_city_population_and_buildings() -> void:
	var save_system: Node = _create_save_system()
	var save_info := {
		"city_name": "松风城",
		"city_level": 2,
		"population": 12,
		"max_population": 30,
		"building_count": 4,
		"game_time": 1500.0,
	}

	assert_true(save_system.has_method("format_save_summary"), "SaveSystem 需要提供主菜单存档摘要文本")
	if not save_system.has_method("format_save_summary"):
		save_system.free()
		return

	assert_eq(
		save_system.call("format_save_summary", save_info),
		"松风城 Lv.2 | 人口 12/30 | 建筑 4 | 第 2 天 01:00"
	)

	save_system.free()


func _create_save_system() -> Node:
	var save_system_script: Script = ResourceLoader.load(
		SAVE_SYSTEM_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	return save_system_script.new()
