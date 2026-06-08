@tool
extends McpTestSuite

const BUILDING_INSTANCE_PATH := "res://scripts/building/building_instance.gd"
const PRODUCTION_MANAGER_PATH := "res://scripts/production/production_manager.gd"
const ProductionChainInstanceScript = preload("res://scripts/production/production_chain_instance.gd")


func suite_name() -> String:
	return "prototype_production"


func test_production_building_gets_default_workers_for_prototype() -> void:
	var config: BuildingData = load("res://resources/buildings/woodcutter.tres")
	var building_instance_script: Script = ResourceLoader.load(
		BUILDING_INSTANCE_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var instance: BuildingInstance = building_instance_script.create("woodcutter", Vector2i.ZERO)

	assert_true(
		instance.has_method("assign_default_workers_for_prototype"),
		"原型阶段需要给生产建筑自动分配默认工人"
	)
	if not instance.has_method("assign_default_workers_for_prototype"):
		return

	instance.assign_default_workers_for_prototype(config)

	assert_eq(instance.current_workers, config.max_workers, "生产建筑应默认满员以保证生产链实际推进")


func test_non_production_building_keeps_zero_workers_for_prototype() -> void:
	var config: BuildingData = load("res://resources/buildings/house.tres")
	var building_instance_script: Script = ResourceLoader.load(
		BUILDING_INSTANCE_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var instance: BuildingInstance = building_instance_script.create("house", Vector2i.ZERO)

	assert_true(
		instance.has_method("assign_default_workers_for_prototype"),
		"原型阶段需要给生产建筑自动分配默认工人"
	)
	if not instance.has_method("assign_default_workers_for_prototype"):
		return

	instance.assign_default_workers_for_prototype(config)

	assert_eq(instance.current_workers, 0, "非生产建筑不应凭空分配工人")


func test_production_manager_reports_missing_inputs_for_paused_chain() -> void:
	var production_manager_script: Script = ResourceLoader.load(
		PRODUCTION_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var manager = production_manager_script.new()

	assert_true(manager.has_method("get_missing_inputs_for_step"), "生产管理器需要能计算步骤输入缺口")
	assert_true(manager.has_method("build_chain_status_report"), "生产管理器需要能生成生产链状态报告")
	if not manager.has_method("get_missing_inputs_for_step") or not manager.has_method("build_chain_status_report"):
		manager.free()
		return

	var step := {
		"input": [{"resource_id": "water", "amount_per_cycle": 4}],
		"output": [{"resource_id": "food", "amount_per_cycle": 15}],
		"production_time": 8.0
	}
	var missing: Dictionary = manager.call("get_missing_inputs_for_step", step, {"water": 1})
	assert_eq(missing.get("water", {}).get("missing", 0), 3, "生产诊断应计算输入资源差额")

	var chain_config := ProductionChain.new()
	chain_config.id = "water_chain"
	chain_config.chain_name = "灌溉生产"
	chain_config.steps = [step]
	manager.set("_chain_configs", {"water_chain": chain_config})

	var chain: ProductionChainInstance = ProductionChainInstanceScript.create("water_chain", "building_1")
	chain.is_paused = true
	var report: Dictionary = manager.call("build_chain_status_report", chain, {"water": 1})

	assert_eq(report.get("building_id", ""), "building_1", "状态报告应包含建筑 id")
	assert_eq(report.get("status", ""), "paused", "暂停链状态报告应标记 paused")
	assert_eq(report.get("chain_name", ""), "灌溉生产", "状态报告应包含生产链显示名")
	assert_eq(report.get("missing_inputs", {}).get("water", {}).get("missing", 0), 3, "状态报告应包含输入缺口")

	manager.free()


func test_production_status_report_includes_missing_utility_reasons() -> void:
	var production_manager_script: Script = ResourceLoader.load(
		PRODUCTION_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var manager = production_manager_script.new()
	var chain_config := ProductionChain.new()
	chain_config.id = "lumber_mill_chain"
	chain_config.chain_name = "市政依赖生产"
	chain_config.steps = [{
		"building_id": "lumber_mill",
		"input": [],
		"output": [{"resource_id": "wood", "amount_per_cycle": 1}],
		"production_time": 1.0
	}]
	manager.set("_chain_configs", {"lumber_mill_chain": chain_config})

	var chain: ProductionChainInstance = ProductionChainInstanceScript.create("lumber_mill_chain", "missing_grid_building")
	manager.call("set_utility_status_override_for_building", "missing_grid_building", {
		"has_power": false,
		"has_water": false,
		"has_sewage": false,
		"blocked_reasons": [],
	})
	var report: Dictionary = manager.call("build_chain_status_report", chain)

	assert_false(report.get("utility_status", {}).get("has_power", true), "状态报告应使用测试覆盖的缺电状态")
	assert_true(report.get("utility_blocked", false), "制造类建筑缺少必要市政服务时报告应标记 utility_blocked")
	assert_true(report.get("blocked_reasons", []).has("道路网络未连接发电设施"), "报告应包含缺电原因")
	assert_true(report.get("blocked_reasons", []).has("道路网络未连接水利设施"), "报告应包含缺水原因")
	assert_false(report.get("blocked_reasons", []).has("道路网络未连接污水处理设施"), "污水处理缺失不应立刻阻断生产")

	manager.free()


func test_resource_extraction_can_work_without_power_or_water_during_day_with_water_penalty() -> void:
	var production_manager_script: Script = ResourceLoader.load(
		PRODUCTION_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var manager = production_manager_script.new()
	var quarry: BuildingData = load("res://resources/buildings/quarry.tres")
	var report: Dictionary = manager.call(
		"build_service_effect_report",
		quarry,
		{"has_power": false, "has_water": false, "has_sewage": false, "blocked_reasons": []},
		12.0,
		{}
	)

	assert_false(report.get("is_blocked", true), "资源采集设施白天无电无水也应可继续工作")
	assert_eq(report.get("efficiency_multiplier", 0.0), 0.6, "资源采集设施缺水时效率应下降到 60%")
	assert_false(report.get("blocked_reasons", []).has("道路网络未连接污水处理设施"), "采石场产出污水/垃圾不应一产生就停产")

	manager.free()


func test_resource_extraction_without_power_stops_at_night() -> void:
	var production_manager_script: Script = ResourceLoader.load(
		PRODUCTION_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var manager = production_manager_script.new()
	var woodcutter: BuildingData = load("res://resources/buildings/woodcutter.tres")
	var report: Dictionary = manager.call(
		"build_service_effect_report",
		woodcutter,
		{"has_power": false, "has_water": true, "has_sewage": false, "blocked_reasons": []},
		22.0,
		{}
	)

	assert_true(report.get("is_blocked", false), "资源采集设施夜间缺电时应停止工作")
	assert_true(report.get("blocked_reasons", []).has("夜间缺少电力照明"), "夜间缺电停工应给出明确原因")

	manager.free()


func test_manufacturing_requires_power_and_water() -> void:
	var production_manager_script: Script = ResourceLoader.load(
		PRODUCTION_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var manager = production_manager_script.new()
	var lumber_mill: BuildingData = load("res://resources/buildings/lumber_mill.tres")
	var report: Dictionary = manager.call(
		"build_service_effect_report",
		lumber_mill,
		{"has_power": false, "has_water": false, "has_sewage": false, "blocked_reasons": []},
		12.0,
		{}
	)

	assert_true(report.get("is_blocked", false), "加工制造设施必须有电和水才能生产")
	assert_true(report.get("blocked_reasons", []).has("道路网络未连接发电设施"), "加工制造缺电应停产")
	assert_true(report.get("blocked_reasons", []).has("道路网络未连接水利设施"), "加工制造缺水应停产")
	assert_false(report.get("blocked_reasons", []).has("道路网络未连接污水处理设施"), "加工制造不应因缺污水处理立即停产")

	manager.free()


func test_environmental_outputs_only_block_after_threshold() -> void:
	var production_manager_script: Script = ResourceLoader.load(
		PRODUCTION_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var manager = production_manager_script.new()
	var quarry: BuildingData = load("res://resources/buildings/quarry.tres")
	var below_threshold: Dictionary = manager.call(
		"build_service_effect_report",
		quarry,
		{"has_power": true, "has_water": true, "has_sewage": false, "blocked_reasons": []},
		12.0,
		{"sewage": 40.0, "garbage": 40.0}
	)
	var above_threshold: Dictionary = manager.call(
		"build_service_effect_report",
		quarry,
		{"has_power": true, "has_water": true, "has_sewage": false, "blocked_reasons": []},
		12.0,
		{"sewage": 120.0, "garbage": 20.0}
	)

	assert_false(below_threshold.get("is_blocked", true), "污水/垃圾未达阈值时不应影响生产")
	assert_true(above_threshold.get("is_blocked", false), "污水/垃圾超过阈值后应暂停生产")
	assert_true(above_threshold.get("blocked_reasons", []).has("污水或垃圾堆积超过处理阈值"), "超过阈值应给出环境负荷原因")

	manager.free()


func test_production_status_report_includes_map_efficiency_multiplier() -> void:
	assert_true(
		GridManager != null and GridManager.has_method("get_extraction_efficiency"),
		"地图效率测试需要可用的 GridManager 采集倍率接口"
	)
	if GridManager == null or not GridManager.has_method("get_extraction_efficiency"):
		return

	var production_manager_script: Script = ResourceLoader.load(
		PRODUCTION_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var manager = production_manager_script.new()
	var chain_config := ProductionChain.new()
	chain_config.id = "woodcutter_chain"
	chain_config.chain_name = "地图效率生产"
	chain_config.steps = [{
		"building_id": "woodcutter",
		"input": [],
		"output": [{"resource_id": "wood", "amount_per_cycle": 10}],
		"production_time": 1.0
	}]
	manager.set("_chain_configs", {"woodcutter_chain": chain_config})

	GridManager.initialize_grid_with_size(8, 8)
	GridManager.call("restore_building_occupancy", "map_efficiency_building", Vector2i(2, 2), Constants.BuildingSize.SMALL)
	GridManager.call("set_resource_layer_value_for_test", Vector2i(2, 2), "forest", 1.0)

	var chain: ProductionChainInstance = ProductionChainInstanceScript.create("woodcutter_chain", "map_efficiency_building")
	var report: Dictionary = manager.call("build_chain_status_report", chain)

	assert_true(report.has("map_efficiency_multiplier"), "生产状态报告需要暴露地图效率倍率")
	assert_gt(float(report.get("map_efficiency_multiplier", 0.0)), 1.0, "高资源层应提高生产状态报告中的地图倍率")

	GridManager.remove_building("map_efficiency_building")
	manager.free()


func test_hydro_status_report_includes_river_proximity_strength() -> void:
	assert_true(
		GridManager != null and GridManager.has_method("get_river_proximity_strength"),
		"水电生产状态报告需要河流邻近度接口"
	)
	if GridManager == null or not GridManager.has_method("get_river_proximity_strength"):
		return

	var production_manager_script: Script = ResourceLoader.load(
		PRODUCTION_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var manager = production_manager_script.new()
	var chain_config := ProductionChain.new()
	chain_config.id = "small_hydroelectric_plant_chain"
	chain_config.chain_name = "河流水电"
	chain_config.steps = [{
		"building_id": "small_hydroelectric_plant",
		"input": [],
		"output": [{"resource_id": "energy", "amount_per_cycle": 24}],
		"production_time": 9.0
	}]
	manager.set("_chain_configs", {"small_hydroelectric_plant_chain": chain_config})

	GridManager.initialize_grid_with_size(8, 8)
	GridManager.call("set_river_tile_for_test", Vector2i(3, 4))
	GridManager.call("restore_building_occupancy", "river_hydro_building", Vector2i(3, 3), Constants.BuildingSize.MEDIUM)

	var chain: ProductionChainInstance = ProductionChainInstanceScript.create(
		"small_hydroelectric_plant_chain",
		"river_hydro_building"
	)
	var report: Dictionary = manager.call("build_chain_status_report", chain)

	assert_true(report.has("river_proximity_strength"), "水电状态报告需要暴露河流邻近强度")
	assert_gt(float(report.get("river_proximity_strength", 0.0)), 0.0, "临河水电应报告有效河流邻近强度")
	assert_gt(float(report.get("map_efficiency_multiplier", 0.0)), 1.0, "临河水电地图倍率应高于 1.0")

	GridManager.remove_building("river_hydro_building")
	manager.free()
