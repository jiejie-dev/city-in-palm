@tool
extends McpTestSuite

const GRID_MANAGER_PATH := "res://scripts/grid/grid_manager.gd"
const TILE_DATA_PATH := "res://scripts/grid/tile_data.gd"


func suite_name() -> String:
	return "grid_manager"


func test_get_tile_returns_null_before_grid_is_initialized() -> void:
	var grid_manager_script: Script = ResourceLoader.load(
		GRID_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var grid_manager: Node = grid_manager_script.new()

	assert_eq(
		grid_manager.call("get_tile", 0, 0),
		null,
		"未初始化网格时读取瓦片应该安全返回 null"
	)

	grid_manager.free()


func test_reports_whether_grid_data_is_initialized() -> void:
	var grid_manager_script: Script = ResourceLoader.load(
		GRID_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var grid_manager: Node = grid_manager_script.new()

	assert_true(grid_manager.has_method("has_grid_data"), "网格管理器需要暴露数据就绪状态")
	if not grid_manager.has_method("has_grid_data"):
		grid_manager.free()
		return

	assert_false(grid_manager.call("has_grid_data"), "新实例尚未初始化网格数据")

	grid_manager.call("initialize_grid_with_size", 2, 2)

	assert_true(grid_manager.call("has_grid_data"), "初始化后应该报告网格数据已就绪")

	grid_manager.free()


func test_building_placement_report_exposes_footprint_and_blocked_reason() -> void:
	var grid_manager_script: Script = ResourceLoader.load(
		GRID_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var tile_data_script: Script = ResourceLoader.load(
		TILE_DATA_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var grid_manager: Node = grid_manager_script.new()
	grid_manager.call("initialize_grid_with_size", 4, 4)

	var grid: Array = grid_manager.get("_grid")
	grid[2][1] = tile_data_script.call("create", Vector2i(2, 1), Constants.TileType.WATER)
	grid_manager.set("_grid", grid)

	assert_true(
		grid_manager.has_method("get_building_placement_report"),
		"网格管理器需要提供建造放置报告"
	)
	if not grid_manager.has_method("get_building_placement_report"):
		grid_manager.free()
		return

	var report: Dictionary = grid_manager.call(
		"get_building_placement_report",
		Vector2i(1, 1),
		Constants.BuildingSize.MEDIUM
	)
	var tiles: Array = report.get("tiles", [])
	var blocked_tiles: Array = report.get("blocked_tiles", [])

	assert_false(report.get("can_place", true), "覆盖水域时应报告不可建造")
	assert_eq(tiles.size(), 4, "2x2 建筑应报告 4 个占地格")
	assert_true(tiles.has(Vector2i(1, 1)), "占地应包含起始格")
	assert_true(tiles.has(Vector2i(2, 2)), "占地应包含右下角格")
	assert_true(blocked_tiles.has(Vector2i(2, 1)), "不可建造格应进入 blocked_tiles")
	assert_eq(report.get("reason", ""), "地形不可建造", "不可建造原因应面向玩家")

	grid_manager.free()


func test_building_world_center_matches_footprint_center() -> void:
	var grid_manager_script: Script = ResourceLoader.load(
		GRID_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var grid_manager: Node = grid_manager_script.new()

	assert_true(
		grid_manager.has_method("get_building_world_center"),
		"网格管理器需要统一计算建筑世界中心"
	)
	if not grid_manager.has_method("get_building_world_center"):
		grid_manager.free()
		return

	var grid_position := Vector2i(3, 4)
	var center: Vector3 = grid_manager.call(
		"get_building_world_center",
		grid_position,
		Constants.BuildingSize.MEDIUM
	)

	assert_eq(center, Vector3(40.0, 0.0, 50.0), "2x2 建筑中心应位于四个占地格的几何中心")

	grid_manager.free()
