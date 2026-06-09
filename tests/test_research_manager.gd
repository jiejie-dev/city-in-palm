@tool
extends McpTestSuite

const RESEARCH_MANAGER_PATH := "res://scripts/tech/research_manager.gd"


func suite_name() -> String:
	return "research_manager"


func test_phase2_technology_resources_exist() -> void:
	var wind_power = load("res://resources/technologies/wind_power.tres")
	assert_true(wind_power != null, "风力发电科技资源应存在")
	assert_true(wind_power.prerequisites.has("basic_power_grid"), "风力发电应依赖基础电网")

	var basic_power_grid = load("res://resources/technologies/basic_power_grid.tres")
	assert_true(basic_power_grid != null, "基础电网科技资源应存在")
	assert_true(
		basic_power_grid.prerequisites.has("deep_mining"),
		"基础电网应依赖深层采矿"
	)

	var nuclear := load("res://resources/technologies/nuclear_engineering.tres")
	assert_true(nuclear != null, "核能工程科技资源应存在")
	assert_true(nuclear.prerequisites.has("gas_turbine"), "核能工程应依赖燃气轮机")


func test_research_save_round_trip() -> void:
	var research_manager := _create_research_manager()
	research_manager.researched_techs = ["basic_power_grid", "wind_power"]
	research_manager.current_research_id = "gas_turbine"
	research_manager.research_progress = 42.0

	var save_data: Dictionary = research_manager.get_research_save_data()
	var restored := _create_research_manager()
	restored.load_from_dict(save_data)

	assert_eq(restored.researched_techs.size(), 2, "读档后应恢复已研究科技数量")
	assert_eq(restored.current_research_id, "gas_turbine", "读档后应恢复当前研究科技")
	assert_eq(int(restored.research_progress), 42, "读档后应恢复研究进度")

	research_manager.free()
	restored.free()


func _create_research_manager() -> Node:
	var script: Script = ResourceLoader.load(RESEARCH_MANAGER_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	return script.new()
