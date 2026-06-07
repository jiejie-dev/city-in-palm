@tool
extends McpTestSuite

const BASIC_RESOURCE_IDS := [
	ResourceData.Ids.WOOD,
	ResourceData.Ids.STONE,
	ResourceData.Ids.IRON_ORE,
	ResourceData.Ids.FOOD,
	ResourceData.Ids.WATER,
	ResourceData.Ids.ENERGY,
]


func suite_name() -> String:
	return "resource_catalog"


func test_basic_resources_have_configs_and_production_sources() -> void:
	var resource_configs := _load_configs("res://resources/resources/")
	var production_outputs := _collect_production_outputs()

	for resource_id in BASIC_RESOURCE_IDS:
		assert_true(
			resource_configs.has(resource_id),
			"基础资源需要配置文件：%s" % resource_id
		)
		assert_true(
			production_outputs.has(resource_id),
			"基础资源需要至少一条生产来源：%s" % resource_id
		)


func test_phase_one_food_and_energy_labels_are_specific() -> void:
	var food: ResourceData = load("res://resources/resources/food.tres")
	var energy: ResourceData = load("res://resources/resources/energy.tres")
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_eq(food.display_name, "粮食", "Phase 1 中 food 应先以粮食表达农场产出")
	assert_eq(energy.display_name, "电力", "Phase 1 中 energy 应先以电力表达建筑运营供给")
	assert_true(hud_script.contains("\"粮食\""), "HUD 资源栏需要显示粮食")
	assert_true(hud_script.contains("\"电力\""), "HUD 资源栏需要显示电力")


func _load_configs(dir_path: String) -> Dictionary:
	var result := {}
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return result

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.ends_with(".tres") or file_name.ends_with(".res"):
			var config = load(dir_path + file_name)
			if config != null and "id" in config and config.id != "":
				result[config.id] = config
		file_name = dir.get_next()
	dir.list_dir_end()
	return result


func _collect_production_outputs() -> Dictionary:
	var result := {}
	for config in _load_configs("res://resources/buildings/").values():
		if config is BuildingData:
			for item in config.output_resources:
				var resource_id: String = item.get("resource_id", "")
				if resource_id != "":
					result[resource_id] = true

	for config in _load_configs("res://resources/production_chains/").values():
		if config is ProductionChain:
			for step in config.steps:
				for item in step.get("output", []):
					var resource_id: String = item.get("resource_id", "")
					if resource_id != "":
						result[resource_id] = true

	return result
