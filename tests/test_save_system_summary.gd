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


func test_exposes_standard_save_slots_for_lightweight_slot_ui() -> void:
	var save_system: Node = _create_save_system()

	assert_true(save_system.has_method("get_standard_save_slots"), "SaveSystem 需要提供标准存档槽列表")
	if not save_system.has_method("get_standard_save_slots"):
		save_system.free()
		return

	var slots: Array = save_system.call("get_standard_save_slots")

	assert_eq(slots.size(), 7, "应包含自动存档、快速存档和 5 个手动槽")
	assert_eq(slots[0].get("id", ""), "autosave")
	assert_eq(slots[0].get("label", ""), "自动存档")
	assert_eq(slots[1].get("id", ""), "quicksave")
	assert_eq(slots[1].get("label", ""), "快速存档")
	assert_eq(slots[6].get("id", ""), "slot_5")
	assert_eq(slots[6].get("label", ""), "手动槽 5")

	save_system.free()


func _create_save_system() -> Node:
	var save_system_script: Script = ResourceLoader.load(
		SAVE_SYSTEM_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	return save_system_script.new()
