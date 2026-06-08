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

const DOCUMENTED_BUILDING_IDS := [
	"house",
	"stone_cottage",
	"apartment",
	"premium_apartment",
	"luxury_residence",
	"grocery_store",
	"food_market",
	"shopping_mall",
	"trade_center",
	"global_exchange",
	"woodcutter",
	"quarry",
	"iron_mine",
	"farm",
	"fishery",
	"water_well",
	"power_plant",
	"small_coal_power_plant",
	"gas_power_plant",
	"onshore_wind_turbine",
	"solar_power_station",
	"small_hydroelectric_plant",
	"geothermal_power_station",
	"nuclear_power_plant",
	"battery_station",
	"lumber_mill",
	"steel_mill",
	"textile_mill",
	"food_processing_plant",
	"chemical_plant",
	"electronics_factory",
	"furniture_factory",
	"car_factory",
	"chip_factory",
	"aircraft_factory",
	"elementary_school",
	"middle_school",
	"university",
	"clinic",
	"hospital",
	"police_station",
	"fire_station",
	"park",
	"stadium",
	"dirt_road",
	"stone_road",
	"asphalt_road",
	"power_pole",
	"underground_cable",
	"water_pipe",
	"wastewater_outlet",
	"wastewater_treatment_plant",
	"advanced_wastewater_treatment_plant",
	"warehouse",
	"logistics_center",
	"city_hall",
	"research_lab",
	"landmark",
]

const PRODUCTION_BUILDING_IDS := [
	"woodcutter",
	"quarry",
	"iron_mine",
	"farm",
	"fishery",
	"water_well",
	"power_plant",
	"small_coal_power_plant",
	"gas_power_plant",
	"onshore_wind_turbine",
	"solar_power_station",
	"small_hydroelectric_plant",
	"geothermal_power_station",
	"nuclear_power_plant",
	"lumber_mill",
	"steel_mill",
	"textile_mill",
	"food_processing_plant",
	"chemical_plant",
	"electronics_factory",
	"furniture_factory",
	"car_factory",
	"chip_factory",
	"aircraft_factory",
]

const BASIC_LOOP_BUILDING_IDS := [
	"woodcutter",
	"quarry",
	"water_well",
]
const BASIC_LOOP_DIRT_ROAD_TILES := 10
const BASIC_LOOP_MIN_SURPLUS := {
	ResourceData.Ids.WOOD: 80,
	ResourceData.Ids.STONE: 50,
}
const STARTING_RESOURCE_CONSTANT_NAMES := {
	ResourceData.Ids.WOOD: "WOOD",
	ResourceData.Ids.STONE: "STONE",
}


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


func test_documented_buildings_have_buildable_configs() -> void:
	var resource_configs := _load_configs("res://resources/resources/")
	var building_configs := _load_configs("res://resources/buildings/")

	for building_id in DOCUMENTED_BUILDING_IDS:
		assert_true(
			building_configs.has(building_id),
			"设计文档中的建筑需要可建造配置：%s" % building_id
		)
		if not building_configs.has(building_id):
			continue

		var config: BuildingData = building_configs[building_id]
		assert_eq(config.id, building_id, "建筑配置 id 需要与文件目录中的预期 id 一致：%s" % building_id)
		assert_true(config.build_time >= 0.0, "建筑建造时间不能为负数：%s" % building_id)
		_assert_resource_list_has_configs(config.build_cost, resource_configs, "建造成本", building_id)
		_assert_resource_list_has_configs(config.input_resources, resource_configs, "建筑输入", building_id)
		_assert_resource_list_has_configs(config.output_resources, resource_configs, "建筑输出", building_id)


func test_production_buildings_have_complete_auto_chains() -> void:
	var resource_configs := _load_configs("res://resources/resources/")
	var building_configs := _load_configs("res://resources/buildings/")
	var chain_configs := _load_configs("res://resources/production_chains/")
	var production_outputs := _collect_production_outputs()

	for building_id in PRODUCTION_BUILDING_IDS:
		assert_true(building_configs.has(building_id), "生产建筑需要配置：%s" % building_id)

		var chain_id := "%s_chain" % building_id
		assert_true(
			chain_configs.has(chain_id),
			"生产建筑需要可自动启动的生产链：%s" % chain_id
		)
		if not chain_configs.has(chain_id):
			continue

		var chain: ProductionChain = chain_configs[chain_id]
		assert_true(not chain.steps.is_empty(), "生产链至少需要一个步骤：%s" % chain_id)

		for step in chain.steps:
			assert_eq(step.get("building_id", ""), building_id, "自动生产链步骤建筑 id 需要匹配：%s" % chain_id)
			assert_true(float(step.get("production_time", 0.0)) > 0.0, "生产步骤耗时必须大于 0：%s" % chain_id)
			_assert_resource_list_has_configs(step.get("input", []), resource_configs, "生产输入", chain_id)
			_assert_resource_list_has_configs(step.get("output", []), resource_configs, "生产输出", chain_id)

			for item in step.get("input", []):
				var resource_id: String = item.get("resource_id", "")
				assert_true(
					production_outputs.has(resource_id),
					"生产输入资源需要存在上游来源：%s -> %s" % [chain_id, resource_id]
				)


func test_phase_one_food_and_energy_labels_are_specific() -> void:
	var food: ResourceData = load("res://resources/resources/food.tres")
	var energy: ResourceData = load("res://resources/resources/energy.tres")
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_eq(food.display_name, "粮食", "Phase 1 中 food 应先以粮食表达农场产出")
	assert_eq(energy.display_name, "电力", "Phase 1 中 energy 应先以电力表达建筑运营供给")
	assert_true(hud_script.contains("\"粮食\""), "HUD 资源栏需要显示粮食")
	assert_true(hud_script.contains("\"电力\""), "HUD 资源栏需要显示电力")


func test_starting_resources_cover_basic_production_loop_with_surplus() -> void:
	var building_configs := _load_configs("res://resources/buildings/")
	var loop_costs := _calculate_basic_loop_costs(building_configs)
	var starting_resources := _read_starting_resource_amounts()

	for resource_id in BASIC_LOOP_MIN_SURPLUS:
		var starting_amount: int = starting_resources.get(resource_id, 0)
		var required_amount: int = loop_costs.get(resource_id, 0) + BASIC_LOOP_MIN_SURPLUS[resource_id]
		assert_true(
			starting_amount >= required_amount,
			"初始%s需要覆盖基础闭环成本 %d 并保留至少 %d，当前为 %d" % [
				_get_resource_display_name(resource_id),
				loop_costs.get(resource_id, 0),
				BASIC_LOOP_MIN_SURPLUS[resource_id],
				starting_amount,
			]
		)


func test_building_catalog_uses_city_service_categories_and_subcategories() -> void:
	var constants_script := FileAccess.get_file_as_string("res://scripts/utils/constants.gd")
	var building_data_script := FileAccess.get_file_as_string("res://scripts/building/building_data.gd")
	var building_configs := _load_configs("res://resources/buildings/")

	for category_name in [
		"ROAD",
		"TRANSPORTATION",
		"RESIDENTIAL",
		"COMMERCIAL",
		"INDUSTRIAL",
		"AGRICULTURE",
		"HEALTHCARE",
		"EDUCATION",
		"CIVIC",
		"WATER",
		"POWER",
		"LOGISTICS",
		"PARKS",
		"SPECIAL",
	]:
		assert_true(constants_script.contains(category_name), "Constants.BuildingCategory 需要包含新分类：%s" % category_name)

	assert_true(building_data_script.contains("subcategory"), "BuildingData 需要支持二级分类字段")
	_assert_building_category(building_configs, "dirt_road", 0, "小型道路")
	_assert_building_category(building_configs, "farm", 5, "农场")
	_assert_building_category(building_configs, "water_well", 9, "取水")
	_assert_building_category(building_configs, "small_coal_power_plant", 10, "火力发电")
	_assert_building_category(building_configs, "gas_power_plant", 10, "天然气发电")
	_assert_building_category(building_configs, "onshore_wind_turbine", 10, "风力发电")
	_assert_building_category(building_configs, "nuclear_power_plant", 10, "核能发电")
	_assert_building_category(building_configs, "city_hall", 8, "行政")
	_assert_building_category(building_configs, "park", 12, "公园")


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


func _calculate_basic_loop_costs(building_configs: Dictionary) -> Dictionary:
	var costs := {}
	_add_build_costs(costs, building_configs.get("dirt_road"), BASIC_LOOP_DIRT_ROAD_TILES)
	for building_id in BASIC_LOOP_BUILDING_IDS:
		_add_build_costs(costs, building_configs.get(building_id), 1)
	return costs


func _add_build_costs(costs: Dictionary, config, multiplier: int) -> void:
	assert_true(config is BuildingData, "基础闭环建筑配置需要存在")
	if not config is BuildingData:
		return

	for item in (config as BuildingData).build_cost:
		var resource_id: String = item.get("resource_id", "")
		var amount: int = item.get("amount", 0) * multiplier
		costs[resource_id] = costs.get(resource_id, 0) + amount


func _get_resource_display_name(resource_id: String) -> String:
	var resource: ResourceData = load("res://resources/resources/%s.tres" % resource_id)
	if resource != null:
		return resource.display_name
	return resource_id


func _read_starting_resource_amounts() -> Dictionary:
	var result := {}
	var resource_manager_script := FileAccess.get_file_as_string("res://scripts/economy/resource_manager.gd")

	for resource_id in STARTING_RESOURCE_CONSTANT_NAMES:
		var constant_name: String = STARTING_RESOURCE_CONSTANT_NAMES[resource_id]
		var regex := RegEx.new()
		var error := regex.compile(
			"add_resource\\(ResourceData\\.Ids\\.%s,\\s*(\\d+)\\)" % constant_name
		)
		assert_eq(error, OK, "初始资源正则应能编译：%s" % resource_id)

		var match_result := regex.search(resource_manager_script)
		assert_true(match_result != null, "ResourceManager 需要配置初始资源：%s" % resource_id)
		if match_result != null:
			result[resource_id] = int(match_result.get_string(1))

	return result


func _assert_resource_list_has_configs(
	items: Array,
	resource_configs: Dictionary,
	list_name: String,
	owner_id: String
) -> void:
	for item in items:
		var resource_id: String = item.get("resource_id", "")
		assert_true(resource_id != "", "%s 不能出现空资源 id：%s" % [list_name, owner_id])
		assert_true(
			resource_configs.has(resource_id),
			"%s 引用的资源需要存在配置：%s -> %s" % [list_name, owner_id, resource_id]
		)


func _assert_building_category(
	building_configs: Dictionary,
	building_id: String,
	expected_category: int,
	expected_subcategory: String
) -> void:
	assert_true(building_configs.has(building_id), "建筑配置需要存在：%s" % building_id)
	if not building_configs.has(building_id):
		return

	var config: BuildingData = building_configs[building_id]
	assert_eq(int(config.category), expected_category, "建筑一级分类不正确：%s" % building_id)
	assert_eq(String(config.get("subcategory")), expected_subcategory, "建筑二级分类不正确：%s" % building_id)
