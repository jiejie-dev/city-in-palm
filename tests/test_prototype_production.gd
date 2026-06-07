@tool
extends McpTestSuite

const BUILDING_INSTANCE_PATH := "res://scripts/building/building_instance.gd"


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
