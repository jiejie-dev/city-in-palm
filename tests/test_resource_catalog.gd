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
	"wooden_cottage",
	"detached_villa",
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
	"coal_mine",
	"copper_mine",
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
	"six_lane_road",
	"expressway",
	"pedestrian_street",
	"bus_stop",
	"passenger_rail_station",
	"cargo_rail_terminal",
	"harbor",
	"airport",
	"transport_hub",
	"power_pole",
	"underground_cable",
	"water_pipe",
	"water_purification_plant",
	"wastewater_outlet",
	"wastewater_treatment_plant",
	"advanced_wastewater_treatment_plant",
	"warehouse",
	"logistics_center",
	"freight_station",
	"distribution_center",
	"city_hall",
	"research_lab",
	"landmark",
	"pollution_control_station",
	"ranch",
	"greenhouse",
	"emergency_center",
	"public_health_center",
	"waste_management_center",
	"administrative_service_center",
	"plaza",
	"cultural_center",
	"monument",
	"story_site",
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
const EXTRACTION_BUILDING_SIZES := {
	"woodcutter": Constants.BuildingSize.MEDIUM,
	"quarry": Constants.BuildingSize.LARGE,
	"iron_mine": Constants.BuildingSize.MEDIUM,
	"water_well": Constants.BuildingSize.SMALL,
}
const BASIC_LOOP_DIRT_ROAD_TILES := 10
const BASIC_LOOP_MIN_SURPLUS := {
	ResourceData.Ids.WOOD: 80,
	ResourceData.Ids.STONE: 50,
}
const STARTING_RESOURCE_CONSTANT_NAMES := {
	ResourceData.Ids.WOOD: "WOOD",
	ResourceData.Ids.STONE: "STONE",
}
const DOCUMENTED_CATEGORY_SUBCATEGORIES := {
	Constants.BuildingCategory.ROAD: ["小型道路", "中型道路", "大型道路", "快速路", "特殊道路"],
	Constants.BuildingCategory.TRANSPORTATION: ["公交", "客运铁路", "货运铁路", "港口", "机场", "枢纽"],
	Constants.BuildingCategory.RESIDENTIAL: ["低密住宅", "中密住宅", "高密住宅", "高级住宅"],
	Constants.BuildingCategory.COMMERCIAL: ["零售", "市场", "商场", "交易中心"],
	Constants.BuildingCategory.INDUSTRIAL: ["资源采集", "加工制造", "高级制造", "污染控制"],
	Constants.BuildingCategory.AGRICULTURE: ["农场", "畜牧", "渔业", "温室", "农业加工"],
	Constants.BuildingCategory.HEALTHCARE: ["诊所", "医院", "急救中心", "公共卫生"],
	Constants.BuildingCategory.EDUCATION: ["小学", "中学", "大学", "研究所"],
	Constants.BuildingCategory.CIVIC: ["行政", "警察", "消防", "垃圾处理", "行政服务"],
	Constants.BuildingCategory.WATER: ["取水", "净水", "排污", "污水处理", "独立管线"],
	Constants.BuildingCategory.POWER: ["火力发电", "水力发电", "天然气发电", "风力发电", "太阳能发电", "地热发电", "核能发电", "输配电与储能"],
	Constants.BuildingCategory.LOGISTICS: ["仓库", "物流中心", "货运站", "配送中心"],
	Constants.BuildingCategory.PARKS: ["公园", "体育馆", "广场", "文化设施"],
	Constants.BuildingCategory.SPECIAL: ["地标", "纪念建筑", "剧情建筑"],
}
const DOCUMENTED_ROAD_LEVELS := {
	"小型道路": 1,
	"中型道路": 3,
	"大型道路": 6,
	"快速路": 8,
	"特殊道路": 1,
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


func test_extraction_buildings_match_documented_footprints() -> void:
	var building_configs := _load_configs("res://resources/buildings/")

	for building_id in EXTRACTION_BUILDING_SIZES:
		assert_true(building_configs.has(building_id), "采集建筑需要配置：%s" % building_id)
		if not building_configs.has(building_id):
			continue

		var config: BuildingData = building_configs[building_id]
		assert_eq(
			config.size,
			EXTRACTION_BUILDING_SIZES[building_id],
			"采集建筑占地需与设计文档一致：%s" % building_id
		)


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
	assert_true(hud_script.contains("ResourceData.Ids.HUD_BASIC_RESOURCE_IDS"), "HUD 资源栏应使用统一基础资源列表")
	assert_true(hud_script.contains("_get_resource_display_name"), "HUD 资源栏应从配置读取显示名")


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


func test_early_basic_resources_have_default_storage_quota() -> void:
	var expected_storage := {
		ResourceData.Ids.COAL: 1800,
		ResourceData.Ids.IRON_ORE: 1500,
	}
	for resource_id in expected_storage:
		var resource: ResourceData = load("res://resources/resources/%s.tres" % resource_id)
		assert_true(resource != null, "早期基础资源需要存在配置：%s" % resource_id)
		assert_eq(
			resource.default_max_storage,
			expected_storage[resource_id],
			"%s 需要配置默认存储上限" % _get_resource_display_name(resource_id)
		)


func test_coal_power_progression_unlocks_coal_mine_before_power_plant() -> void:
	var building_configs := _load_configs("res://resources/buildings/")
	var coal_mine: BuildingData = building_configs.get("coal_mine")
	var power_plant: BuildingData = building_configs.get("small_coal_power_plant")
	var deep_mining = load("res://resources/technologies/deep_mining.tres")
	var basic_power_grid = load("res://resources/technologies/basic_power_grid.tres")

	assert_true(coal_mine != null, "煤矿场配置需要存在")
	assert_true(power_plant != null, "小型燃煤发电厂配置需要存在")
	assert_true(deep_mining != null, "深层采矿科技需要存在")
	assert_true(basic_power_grid != null, "基础电网科技需要存在")

	assert_true(
		coal_mine.required_city_level <= 2,
		"煤矿场应在早期城市等级即可建造"
	)
	assert_true(
		deep_mining.unlocks_buildings.has("coal_mine"),
		"深层采矿应标注解锁煤矿场"
	)
	assert_true(
		power_plant.required_technologies.has("basic_power_grid"),
		"小型燃煤发电厂应依赖基础电网"
	)
	assert_true(
		basic_power_grid.prerequisites.has("deep_mining"),
		"基础电网应依赖深层采矿"
	)
	assert_true(
		coal_mine.required_city_level < power_plant.required_city_level,
		"煤矿场应早于小型燃煤发电厂达到城市等级门槛"
	)


func test_building_catalog_uses_city_service_categories_and_subcategories() -> void:
	var constants_script := FileAccess.get_file_as_string("res://scripts/utils/constants.gd")
	var building_data_script := FileAccess.get_file_as_string("res://scripts/building/building_data.gd")
	var building_configs := _load_configs("res://resources/buildings/")
	var build_panel_script := FileAccess.get_file_as_string("res://scripts/ui/build_panel.gd")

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
	for category in DOCUMENTED_CATEGORY_SUBCATEGORIES:
		for subcategory in DOCUMENTED_CATEGORY_SUBCATEGORIES[category]:
			if _build_panel_has_static_subcategories(category):
				assert_true(
					build_panel_script.contains("\"%s\"" % subcategory),
					"建造面板需要包含文档二级分类：%s" % subcategory
				)
			assert_true(
				_has_building_in_subcategory(building_configs, category, subcategory),
				"文档二级分类需要至少一个建筑配置：%s" % subcategory
			)

	for road_subcategory in DOCUMENTED_ROAD_LEVELS:
		assert_true(
			_has_road_at_documented_level(building_configs, road_subcategory, DOCUMENTED_ROAD_LEVELS[road_subcategory]),
			"道路等级需要按文档解锁：%s 城市等级%d" % [
				road_subcategory,
				DOCUMENTED_ROAD_LEVELS[road_subcategory],
			]
		)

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


func _has_building_in_subcategory(building_configs: Dictionary, category: int, subcategory: String) -> bool:
	for config in building_configs.values():
		if int(config.category) == category and String(config.get("subcategory")) == subcategory:
			return true
	return false


func _build_panel_has_static_subcategories(category: int) -> bool:
	return [
		Constants.BuildingCategory.ROAD,
		Constants.BuildingCategory.TRANSPORTATION,
		Constants.BuildingCategory.RESIDENTIAL,
		Constants.BuildingCategory.COMMERCIAL,
		Constants.BuildingCategory.INDUSTRIAL,
		Constants.BuildingCategory.AGRICULTURE,
		Constants.BuildingCategory.HEALTHCARE,
		Constants.BuildingCategory.EDUCATION,
		Constants.BuildingCategory.CIVIC,
		Constants.BuildingCategory.WATER,
		Constants.BuildingCategory.POWER,
		Constants.BuildingCategory.LOGISTICS,
		Constants.BuildingCategory.PARKS,
		Constants.BuildingCategory.SPECIAL,
	].has(category)


func _has_road_at_documented_level(
	building_configs: Dictionary,
	subcategory: String,
	required_city_level: int
) -> bool:
	for config in building_configs.values():
		if (
			int(config.category) == Constants.BuildingCategory.ROAD
			and String(config.get("subcategory")) == subcategory
			and int(config.required_city_level) == required_city_level
		):
			return true
	return false
