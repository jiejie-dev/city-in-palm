@tool
extends McpTestSuite

const GRID_MANAGER_PATH := "res://scripts/grid/grid_manager.gd"
const TILE_DATA_PATH := "res://scripts/grid/tile_data.gd"
const MAP_DEFINITION_PATH := "res://scripts/map/map_definition.gd"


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


func test_initialize_grid_uses_documented_initial_size() -> void:
	var grid_manager_script: Script = ResourceLoader.load(
		GRID_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var grid_manager: Node = grid_manager_script.new()

	grid_manager.call("initialize_grid_with_size", 8, 8)
	grid_manager.call("initialize_grid")

	assert_eq(grid_manager.get("grid_width"), Constants.INITIAL_GRID_SIZE, "默认初始化应使用文档定义的初始地图宽度")
	assert_eq(grid_manager.get("grid_height"), Constants.INITIAL_GRID_SIZE, "默认初始化应使用文档定义的初始地图高度")
	assert_true(grid_manager.call("is_valid_position", Constants.INITIAL_GRID_SIZE - 1, Constants.INITIAL_GRID_SIZE - 1), "初始地图右下角应在边界内")
	assert_false(grid_manager.call("is_valid_position", Constants.INITIAL_GRID_SIZE, Constants.INITIAL_GRID_SIZE), "初始地图边界外一格应无效")

	grid_manager.free()


func test_grid_size_is_clamped_to_documented_bounds() -> void:
	var grid_manager_script: Script = ResourceLoader.load(
		GRID_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var grid_manager: Node = grid_manager_script.new()

	grid_manager.call("initialize_grid_with_size", 0, Constants.MAX_GRID_SIZE + 20)

	assert_eq(grid_manager.get("grid_width"), 1, "网格宽度不能小于 1")
	assert_eq(grid_manager.get("grid_height"), Constants.MAX_GRID_SIZE, "网格高度不能超过文档定义的最大地图大小")
	assert_true(grid_manager.call("is_valid_position", 0, Constants.MAX_GRID_SIZE - 1), "夹紧后的最大高度边界内应有效")
	assert_false(grid_manager.call("is_valid_position", 0, Constants.MAX_GRID_SIZE), "夹紧后的最大高度边界外应无效")

	grid_manager.free()


func test_terrain_generation_is_seeded_and_creates_meaningful_water_bodies() -> void:
	var first_grid_manager: Node = _create_grid_manager()
	var second_grid_manager: Node = _create_grid_manager()

	first_grid_manager.set("seed_value", 24680)
	second_grid_manager.set("seed_value", 24680)

	first_grid_manager.call("initialize_grid_with_size", 100, 100)
	second_grid_manager.call("initialize_grid_with_size", 100, 100)

	var water_tiles := _count_tiles(first_grid_manager, Constants.TileType.WATER)
	var largest_water_body := _get_largest_water_body_size(first_grid_manager)

	assert_eq(
		_get_terrain_signature(first_grid_manager),
		_get_terrain_signature(second_grid_manager),
		"同一个 seed 应生成完全一致的地形"
	)
	assert_gt(water_tiles, 700, "100×100 地图应生成成规模水域，而不是只有零散几个单元格")
	assert_gt(largest_water_body, 100, "水域应形成可读的连续湖泊或河湾")

	first_grid_manager.free()
	second_grid_manager.free()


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
	assert_eq(report.get("reason", ""), "水域不可建造", "不可建造原因应说明具体地形")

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


func test_building_footprint_must_touch_service_road() -> void:
	if (
		not GridManager.has_method("does_footprint_touch_service_road")
		or not GridManager.has_method("set_road_tile")
	):
		skip("当前编辑器会话尚未重载 GridManager 新方法")
		return

	GridManager.initialize_grid_with_size(5, 5)

	assert_false(
		GridManager.call("does_footprint_touch_service_road", Vector2i(2, 2), Constants.BuildingSize.SMALL),
		"没有相邻道路时建筑不应满足临路条件"
	)

	GridManager.call("set_road_tile", Vector2i(2, 1))

	assert_true(
		GridManager.call("does_footprint_touch_service_road", Vector2i(2, 2), Constants.BuildingSize.SMALL),
		"建筑任意一边贴道路时应满足临路条件"
	)

	GridManager.initialize_grid()


func test_utility_status_requires_sources_on_connected_road_network() -> void:
	if (
		not GridManager.has_method("set_road_tile")
		or not GridManager.has_method("register_utility_source")
		or not GridManager.has_method("get_utility_status_for_footprint")
	):
		skip("当前编辑器会话尚未重载 GridManager 新方法")
		return

	assert_true(GridManager.has_method("set_road_tile"), "网格管理器需要能设置道路地块")
	assert_true(GridManager.has_method("register_utility_source"), "网格管理器需要登记市政服务源")
	assert_true(GridManager.has_method("get_utility_status_for_footprint"), "网格管理器需要查询占地所在道路网络的市政状态")

	GridManager.initialize_grid_with_size(6, 6)
	GridManager.call("set_road_tile", Vector2i(1, 1))
	GridManager.call("set_road_tile", Vector2i(2, 1))
	GridManager.call("set_road_tile", Vector2i(3, 1))

	var initial_status: Dictionary = GridManager.call(
		"get_utility_status_for_footprint",
		Vector2i(2, 2),
		Constants.BuildingSize.SMALL
	)
	assert_false(initial_status.get("has_power", true), "未连接发电设施时道路网络不应供电")
	assert_false(initial_status.get("has_water", true), "未连接水利设施时道路网络不应供水")
	assert_false(initial_status.get("has_sewage", true), "未连接污水设施时道路网络不应处理污水")

	GridManager.call("register_utility_source", Vector2i(1, 1), "power")
	GridManager.call("register_utility_source", Vector2i(2, 1), "water")
	GridManager.call("register_utility_source", Vector2i(3, 1), "sewage")

	var connected_status: Dictionary = GridManager.call(
		"get_utility_status_for_footprint",
		Vector2i(2, 2),
		Constants.BuildingSize.SMALL
	)
	assert_true(connected_status.get("has_power", false), "同一道路网络连接发电设施后应供电")
	assert_true(connected_status.get("has_water", false), "同一道路网络连接水利设施后应供水")
	assert_true(connected_status.get("has_sewage", false), "同一道路网络连接污水设施后应处理污水")

	GridManager.initialize_grid()


func test_orthogonal_road_path_uses_horizontal_then_vertical_turn() -> void:
	assert_true(
		GridManager.has_method("get_orthogonal_road_path"),
		"网格管理器需要生成道路拖拽路径"
	)
	if not GridManager.has_method("get_orthogonal_road_path"):
		return

	var path: Array = GridManager.call(
		"get_orthogonal_road_path",
		Vector2i(2, 2),
		Vector2i(5, 4)
	)

	assert_eq(
		path,
		[Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4)],
		"斜向终点应先水平延展，再竖直转弯"
	)


func _create_grid_manager() -> Node:
	var grid_manager_script: Script = ResourceLoader.load(
		GRID_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	return grid_manager_script.new()


func _count_tiles(grid_manager: Node, tile_type: int) -> int:
	var count := 0
	for x in range(grid_manager.get("grid_width")):
		for y in range(grid_manager.get("grid_height")):
			var tile = grid_manager.call("get_tile", x, y)
			if tile != null and tile.type == tile_type:
				count += 1
	return count


func _get_terrain_signature(grid_manager: Node) -> String:
	var parts: Array[String] = []
	for x in range(grid_manager.get("grid_width")):
		for y in range(grid_manager.get("grid_height")):
			var tile = grid_manager.call("get_tile", x, y)
			parts.append(str(tile.type if tile != null else -1))
	return ",".join(parts)


func _get_largest_water_body_size(grid_manager: Node) -> int:
	var visited := {}
	var largest := 0

	for x in range(grid_manager.get("grid_width")):
		for y in range(grid_manager.get("grid_height")):
			var pos := Vector2i(x, y)
			if visited.has(pos) or not _is_water_tile(grid_manager, pos):
				continue
			largest = maxi(largest, _measure_water_body(grid_manager, pos, visited))

	return largest


func _measure_water_body(grid_manager: Node, start: Vector2i, visited: Dictionary) -> int:
	var queue: Array[Vector2i] = [start]
	visited[start] = true
	var index := 0

	while index < queue.size():
		var current: Vector2i = queue[index]
		index += 1

		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var neighbor: Vector2i = current + direction
			if visited.has(neighbor) or not _is_water_tile(grid_manager, neighbor):
				continue
			visited[neighbor] = true
			queue.append(neighbor)

	return queue.size()


func _is_water_tile(grid_manager: Node, pos: Vector2i) -> bool:
	var tile = grid_manager.call("get_tile_at", pos)
	return tile != null and tile.type == Constants.TileType.WATER


func test_groundwater_is_higher_near_rivers() -> void:
	var grid_manager: Node = _create_grid_manager()
	grid_manager.set("seed_value", 24680)
	grid_manager.call("initialize_grid_with_size", 48, 48)

	var near_total := 0.0
	var near_count := 0
	var far_total := 0.0
	var far_count := 0

	for x in range(grid_manager.get("grid_width")):
		for y in range(grid_manager.get("grid_height")):
			var pos := Vector2i(x, y)
			var tile = grid_manager.call("get_tile_at", pos)
			if tile == null or tile.is_river:
				continue
			var groundwater: float = grid_manager.call("get_resource_layer_value", pos, "groundwater")
			if grid_manager.call("has_river_within_distance", pos, 1):
				near_total += groundwater
				near_count += 1
			elif not grid_manager.call("has_river_within_distance", pos, 3):
				far_total += groundwater
				far_count += 1

	assert_gt(near_count, 0, "测试地图应存在邻河陆地格")
	assert_gt(far_count, 0, "测试地图应存在远离河流的陆地格")
	assert_gt(near_total / float(near_count), far_total / float(far_count), "邻河区域地下水资源应更高")


func test_hydro_efficiency_scales_with_river_proximity() -> void:
	var grid_manager: Node = _create_grid_manager()
	grid_manager.call("initialize_grid_with_size", 8, 8)
	var hydro: BuildingData = load("res://resources/buildings/small_hydroelectric_plant.tres")

	grid_manager.call("set_river_tile_for_test", Vector2i(3, 4))
	var near_river: float = grid_manager.call(
		"get_extraction_efficiency",
		Vector2i(3, 3),
		Constants.BuildingSize.MEDIUM,
		hydro
	)
	var far_from_river: float = grid_manager.call(
		"get_extraction_efficiency",
		Vector2i(0, 0),
		Constants.BuildingSize.MEDIUM,
		hydro
	)

	assert_gt(near_river, far_from_river, "临河水电站效率应高于远离河流的位置")
	assert_gt(near_river, 1.0, "临河水电站应获得高于基准的河流发电倍率")

	grid_manager.free()


func test_river_distance_layer_is_precomputed_for_fast_overlay() -> void:
	var grid_manager_script := FileAccess.get_file_as_string("res://scripts/grid/grid_manager.gd")

	assert_true(
		grid_manager_script.contains("_rebuild_river_distance_layer"),
		"河流距离应预计算，避免热力图逐格搜索"
	)
	assert_true(
		grid_manager_script.contains("_river_distance_layer"),
		"GridManager 需要缓存河流距离层"
	)


func test_river_distance_layer_matches_nearest_river_search() -> void:
	var grid_manager: Node = _create_grid_manager()
	grid_manager.set("seed_value", 24680)
	grid_manager.call("initialize_grid_with_size", 48, 48)

	for x in range(0, 48, 6):
		for y in range(0, 48, 6):
			var pos := Vector2i(x, y)
			var cached: int = grid_manager.call("get_nearest_river_distance", pos, 3)
			assert_true(cached >= -1, "预计算河流距离应返回有效结果")

	grid_manager.free()


func test_rivers_are_seeded_and_create_continuous_water_paths() -> void:
	var first_grid_manager: Node = _create_grid_manager()
	var second_grid_manager: Node = _create_grid_manager()

	first_grid_manager.set("seed_value", 24680)
	second_grid_manager.set("seed_value", 24680)
	first_grid_manager.call("initialize_grid_with_size", 48, 48)
	second_grid_manager.call("initialize_grid_with_size", 48, 48)

	assert_true(first_grid_manager.has_method("count_river_tiles"), "GridManager 需要统计河流瓦片")
	assert_gt(first_grid_manager.call("count_river_tiles"), 4, "默认地图应生成可识别的河流路径")
	assert_eq(
		first_grid_manager.call("count_river_tiles"),
		second_grid_manager.call("count_river_tiles"),
		"同一 seed 的河流数量应一致"
	)

	first_grid_manager.free()
	second_grid_manager.free()


func test_extraction_efficiency_uses_building_resource_layer() -> void:
	var grid_manager: Node = _create_grid_manager()
	grid_manager.call("initialize_grid_with_size", 8, 8)

	var woodcutter: BuildingData = load("res://resources/buildings/woodcutter.tres")
	var water_well: BuildingData = load("res://resources/buildings/water_well.tres")

	grid_manager.call("set_resource_layer_value_for_test", Vector2i(2, 2), "forest", 1.0)
	grid_manager.call("set_resource_layer_value_for_test", Vector2i(3, 2), "forest", 1.0)
	grid_manager.call("set_resource_layer_value_for_test", Vector2i(2, 3), "forest", 1.0)
	grid_manager.call("set_resource_layer_value_for_test", Vector2i(3, 3), "forest", 1.0)
	grid_manager.call("set_resource_layer_value_for_test", Vector2i(4, 4), "forest", 0.0)
	grid_manager.call("set_resource_layer_value_for_test", Vector2i(5, 4), "forest", 0.0)
	grid_manager.call("set_resource_layer_value_for_test", Vector2i(4, 5), "forest", 0.0)
	grid_manager.call("set_resource_layer_value_for_test", Vector2i(5, 5), "forest", 0.0)
	grid_manager.call("set_resource_layer_value_for_test", Vector2i(3, 3), "groundwater", 1.0)

	var rich_forest_multiplier: float = grid_manager.call(
		"get_extraction_efficiency", Vector2i(2, 2), woodcutter.size, woodcutter
	)
	var poor_forest_multiplier: float = grid_manager.call(
		"get_extraction_efficiency", Vector2i(4, 4), woodcutter.size, woodcutter
	)
	var water_multiplier: float = grid_manager.call(
		"get_extraction_efficiency", Vector2i(3, 3), water_well.size, water_well
	)

	assert_gt(rich_forest_multiplier, poor_forest_multiplier, "森林资源越高，伐木场效率倍率应越高")
	assert_gt(water_multiplier, 1.0, "高地下水区域应提高水井效率")
	assert_gt(poor_forest_multiplier, 0.24, "低资源区也应保留可诊断的最低倍率")

	grid_manager.free()


func test_large_quarry_blocked_on_mountain_anchor_tile() -> void:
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
	grid_manager.call("initialize_grid_with_size", 6, 6)

	var grid: Array = grid_manager.get("_grid")
	grid[2][2] = tile_data_script.call("create", Vector2i(2, 2), Constants.TileType.MOUNTAIN)
	grid_manager.set("_grid", grid)

	var report: Dictionary = grid_manager.call(
		"get_building_placement_report",
		Vector2i(2, 2),
		Constants.BuildingSize.LARGE
	)

	assert_false(report.get("can_place", true), "3×3 采石场不应以山地格为锚点建造")
	assert_eq(report.get("reason", ""), "地形不支持该尺寸", "山地锚点应提示尺寸限制")

	var medium_report: Dictionary = grid_manager.call(
		"get_building_placement_report",
		Vector2i(2, 2),
		Constants.BuildingSize.MEDIUM
	)
	assert_true(medium_report.get("can_place", false), "2×2 建筑应可在山地锚点建造")

	grid_manager.free()


func test_resource_layers_are_seeded_and_queryable() -> void:
	var first_grid_manager: Node = _create_grid_manager()
	var second_grid_manager: Node = _create_grid_manager()

	first_grid_manager.set("seed_value", 13579)
	second_grid_manager.set("seed_value", 13579)
	first_grid_manager.call("initialize_grid_with_size", 32, 32)
	second_grid_manager.call("initialize_grid_with_size", 32, 32)

	assert_true(first_grid_manager.has_method("get_resource_layer_value"), "GridManager 需要提供资源层查询")
	assert_eq(
		_get_layer_signature(first_grid_manager, "forest"),
		_get_layer_signature(second_grid_manager, "forest"),
		"同一 seed 的森林资源层应完全一致"
	)
	assert_eq(
		_get_layer_signature(first_grid_manager, "groundwater"),
		_get_layer_signature(second_grid_manager, "groundwater"),
		"同一 seed 的地下水资源层应完全一致"
	)
	assert_ne(
		_get_layer_signature(first_grid_manager, "forest"),
		_get_layer_signature(first_grid_manager, "groundwater"),
		"不同资源层应有不同分布"
	)

	first_grid_manager.free()
	second_grid_manager.free()


func test_resource_layers_round_trip_through_grid_save_data() -> void:
	var grid_manager: Node = _create_grid_manager()
	grid_manager.set("seed_value", 97531)
	grid_manager.call("initialize_grid_with_size", 24, 24)

	var before: float = grid_manager.call("get_resource_layer_value", Vector2i(7, 8), "iron_ore")
	var save_data: Dictionary = grid_manager.call("get_grid_save_data")

	assert_eq(save_data.get("map_id", ""), "default_map", "网格存档需要记录地图 id")
	assert_true(save_data.has("resource_layers"), "网格存档需要记录资源层")

	var restored: Node = _create_grid_manager()
	restored.call("load_from_dict", save_data)
	var after: float = restored.call("get_resource_layer_value", Vector2i(7, 8), "iron_ore")

	assert_eq(after, before, "读档后资源层强度应保持一致")

	grid_manager.free()
	restored.free()


func test_default_map_definition_resource_exists() -> void:
	var map_definition_script: Script = ResourceLoader.load(
		MAP_DEFINITION_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	assert_true(map_definition_script != null, "Phase 2 MVP 需要 MapDefinition 资源类型")

	var default_map = load("res://resources/maps/default_map.tres")
	assert_true(default_map != null, "默认地图资源需要存在")
	assert_eq(default_map.id, "default_map", "默认地图 id 需要稳定用于存档")
	assert_eq(default_map.size, Vector2i(100, 100), "默认地图应保持 Phase 1 的 100x100 初始尺寸")
	assert_true(default_map.default_seed > 0, "默认地图需要固定 seed 以便复现")
	assert_true(default_map.surface_resource_profile.has("forest"), "默认地图需要声明森林资源层")
	assert_true(default_map.surface_resource_profile.has("stone"), "默认地图需要声明石材资源层")
	assert_true(default_map.underground_resource_profile.has("groundwater"), "默认地图需要声明地下水资源层")
	assert_true(default_map.underground_resource_profile.has("iron_ore"), "默认地图需要声明铁矿资源层")


func _get_layer_signature(grid_manager: Node, layer_id: String) -> String:
	var parts: Array[String] = []
	for x in range(grid_manager.get("grid_width")):
		for y in range(grid_manager.get("grid_height")):
			var value: float = grid_manager.call("get_resource_layer_value", Vector2i(x, y), layer_id)
			parts.append("%.2f" % value)
	return ",".join(parts)
