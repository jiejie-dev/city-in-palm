@tool
extends McpTestSuite

const ART_SPEC_PATH := "res://scripts/visual/building_art_spec.gd"
const TERRAIN_HEIGHT_PATH := "res://scripts/visual/terrain_height.gd"
const ROAD_FACTORY_PATH := "res://scripts/visual/road_visual_factory.gd"
const BUILDING_FACTORY_PATH := "res://scripts/visual/building_visual_factory.gd"


func suite_name() -> String:
	return "urban_walkway"


func test_walkway_constants_align_road_and_pad() -> void:
	assert_eq(UrbanWalkwaySpec.URBAN_LIFT, 0.19)
	assert_eq(UrbanWalkwaySpec.PLATFORM_THICKNESS, 0.08)
	assert_eq(UrbanWalkwaySpec.WALKABLE_Y_OFFSET, 0.27)
	assert_eq(BuildingArtSpec.FOOTPRINT_PAD_HEIGHT, UrbanWalkwaySpec.PLATFORM_THICKNESS)


func test_terrain_height_exposes_walkable_api() -> void:
	var terrain_script := FileAccess.get_file_as_string(TERRAIN_HEIGHT_PATH)
	assert_true(terrain_script.contains("get_platform_bottom_y"))
	assert_true(terrain_script.contains("get_walkable_y_for_footprint"))
	assert_true(terrain_script.contains("get_urban_terrain_y_for_footprint"))


func test_road_and_building_factories_use_unified_platform() -> void:
	var road_script := FileAccess.get_file_as_string(ROAD_FACTORY_PATH)
	var building_script := FileAccess.get_file_as_string(BUILDING_FACTORY_PATH)
	assert_true(road_script.contains("get_platform_bottom_y"))
	assert_true(building_script.contains("get_platform_bottom_y_for_footprint"))
	assert_true(building_script.contains("UrbanWalkwaySpec.PLATFORM_THICKNESS"))
