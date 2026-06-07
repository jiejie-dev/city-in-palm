@tool
extends McpTestSuite

const GRID_MANAGER_PATH := "res://scripts/grid/grid_manager.gd"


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
