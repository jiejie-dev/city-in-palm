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
