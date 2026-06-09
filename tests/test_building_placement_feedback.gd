@tool
extends McpTestSuite

const BUILDING_PLACER_PATH := "res://scripts/building/building_placer.gd"


func suite_name() -> String:
	return "building_placement_feedback"


func test_building_placer_creates_footprint_feedback_tiles() -> void:
	var placer: Node3D = _create_placer()

	assert_true(placer.has_method("_update_footprint_feedback"), "放置器需要生成占地高亮")
	if not placer.has_method("_update_footprint_feedback"):
		placer.free()
		return

	var report := {
		"tiles": [Vector2i(1, 1), Vector2i(2, 1)],
		"blocked_tiles": [Vector2i(2, 1)],
		"can_place": false,
		"reason": "已有建筑占用",
	}

	placer.call("_update_footprint_feedback", report)

	var feedback_root := placer.get_node_or_null("FootprintFeedback")
	assert_true(feedback_root != null, "占地高亮应有集中根节点")
	if feedback_root:
		assert_eq(
			feedback_root.get_child_count(),
			2,
			"每个占地格应生成一个高亮块，当前为 %d" % feedback_root.get_child_count()
		)
		assert_true(feedback_root.get_node_or_null("FootprintTile_1_1") != null, "可用格应生成高亮块")
		assert_true(feedback_root.get_node_or_null("FootprintTile_2_1") != null, "阻挡格应生成高亮块")

	placer.free()


func test_building_placer_exposes_current_hover_feedback() -> void:
	var placer: Node3D = _create_placer()

	assert_true(placer.has_method("get_current_placement_feedback"), "放置器需要暴露当前悬停反馈")
	if not placer.has_method("get_current_placement_feedback"):
		placer.free()
		return

	placer.set("is_placing", true)
	placer.set("current_grid_position", Vector2i(3, 4))
	placer.set("can_place", false)
	placer.set("current_placement_reason", "已有建筑占用")

	var feedback: Dictionary = placer.call("get_current_placement_feedback")

	assert_true(feedback.get("is_placing", false), "反馈应包含是否正在放置")
	assert_eq(feedback.get("grid_position", Vector2i.ZERO), Vector2i(3, 4), "反馈应包含当前悬停格")
	assert_false(feedback.get("can_place", true), "反馈应包含当前格是否可放")
	assert_eq(feedback.get("reason", ""), "已有建筑占用", "反馈应包含当前不可放原因")

	placer.free()


func test_building_manager_finds_recommended_build_position_near_center() -> void:
	assert_true(BuildingManager.has_method("find_recommended_build_position"), "建筑管理器需要为放置引导提供推荐地块")
	if not BuildingManager.has_method("find_recommended_build_position"):
		return

	ResourceManager.initialize()
	GridManager.initialize_grid_with_size(12, 12)
	BuildingManager.reset()
	if GridManager.has_method("set_road_tile"):
		GridManager.call("set_road_tile", Vector2i(6, 5))

	var report: Dictionary = BuildingManager.call(
		"find_recommended_build_position",
		"house",
		Vector2i(6, 6),
		4
	)

	assert_false(report.is_empty(), "起始区域应能找到推荐建造地块")
	assert_true(report.get("can_place", false), "推荐地块必须可建造")
	assert_eq(report.get("recommended_position", Vector2i.ZERO), Vector2i(6, 6), "中心可建时应优先推荐中心附近地块")
	assert_true(report.get("tiles", []).has(Vector2i(6, 6)), "推荐报告应携带占地格，供地图高亮使用")

	GridManager.initialize_grid()
	BuildingManager.reset()


func test_building_placer_shows_recommended_footprint_when_placement_starts() -> void:
	var placer: Node3D = _create_placer()

	assert_true(placer.has_method("_update_recommended_placement"), "放置器需要生成推荐地块高亮")
	if not placer.has_method("_update_recommended_placement"):
		placer.free()
		return

	ResourceManager.initialize()
	GridManager.initialize_grid_with_size(12, 12)
	BuildingManager.reset()
	if GridManager.has_method("set_road_tile"):
		GridManager.call("set_road_tile", Vector2i(6, 5))

	placer.call("start_placement", "house")
	var feedback: Dictionary = placer.call("get_current_placement_feedback")
	var recommendation_root := placer.get_node_or_null("RecommendedFootprintFeedback")

	assert_eq(feedback.get("recommended_grid_position", Vector2i.ZERO), Vector2i(6, 6), "放置反馈应携带推荐地块")
	assert_true(feedback.get("recommended_tiles", []).has(Vector2i(6, 6)), "放置反馈应携带推荐占地格")
	assert_true(recommendation_root != null, "开始放置后地图上应生成推荐占地高亮")

	placer.call("cancel_placement")
	assert_true(placer.get_node_or_null("RecommendedFootprintFeedback") == null, "取消放置后应清理推荐地块高亮")

	GridManager.initialize_grid()
	BuildingManager.reset()
	placer.free()


func test_building_manager_reports_missing_resource_rejection() -> void:
	assert_true(BuildingManager.has_method("get_build_rejection_reason"), "建筑管理器需要提供建造拒绝原因")
	if not BuildingManager.has_method("get_build_rejection_reason"):
		return

	ResourceManager.initialize()
	GridManager.initialize_grid_with_size(12, 12)
	BuildingManager.reset()
	if GridManager.has_method("set_road_tile"):
		GridManager.call("set_road_tile", Vector2i(6, 5))

	ResourceManager.remove_resource(ResourceData.Ids.WOOD, ResourceManager.get_resource_amount(ResourceData.Ids.WOOD))
	ResourceManager.remove_resource(ResourceData.Ids.STONE, ResourceManager.get_resource_amount(ResourceData.Ids.STONE))

	var reason: String = BuildingManager.call(
		"get_build_rejection_reason",
		"house",
		Vector2i(6, 6)
	)

	assert_true(reason.contains("资源不足"), "资源不足时原因应直接说明")
	assert_true(reason.contains("木材"), "资源不足原因应使用资源显示名")

	ResourceManager.initialize()
	GridManager.initialize_grid()
	BuildingManager.reset()


func test_river_dependent_buildings_require_nearby_river() -> void:
	if not GridManager.has_method("set_river_tile_for_test"):
		skip("当前编辑器会话尚未重载 GridManager 河流辅助方法")
		return

	ResourceManager.initialize()
	ResourceManager.add_resource(ResourceData.Ids.STONE, 500)
	ResourceManager.add_resource("steel", 500)
	GridManager.initialize_grid_with_size(8, 8)
	BuildingManager.reset()

	var blocked: Dictionary = BuildingManager.call(
		"get_build_placement_report",
		"small_hydroelectric_plant",
		Vector2i(2, 2)
	)
	assert_false(blocked.get("can_place", true), "水电站远离河流时不应允许建造")
	assert_eq(blocked.get("reason", ""), "建筑需要邻近河流", "缺少河流时应给出明确原因")

	GridManager.call("set_river_tile_for_test", Vector2i(2, 4))
	var allowed: Dictionary = BuildingManager.call(
		"get_build_placement_report",
		"small_hydroelectric_plant",
		Vector2i(2, 2)
	)
	assert_true(allowed.get("can_place", false), "水电站临河时应允许建造")

	GridManager.initialize_grid()
	BuildingManager.reset()


func test_regular_building_requires_adjacent_service_road() -> void:
	if not GridManager.has_method("set_road_tile"):
		skip("当前编辑器会话尚未重载 GridManager 新方法")
		return

	ResourceManager.initialize()
	GridManager.initialize_grid_with_size(8, 8)
	BuildingManager.reset()

	var blocked: Dictionary = BuildingManager.call("get_build_placement_report", "house", Vector2i(4, 4))
	assert_false(blocked.get("can_place", true), "住宅没有贴道路时应不可建造")
	assert_eq(blocked.get("reason", ""), "建筑必须建在道路两旁", "未临路原因应面向玩家")

	GridManager.call("set_road_tile", Vector2i(4, 3))

	var allowed: Dictionary = BuildingManager.call("get_build_placement_report", "house", Vector2i(4, 4))
	assert_true(allowed.get("can_place", false), "住宅贴道路后应允许建造")

	GridManager.initialize_grid()
	BuildingManager.reset()


func test_road_building_places_road_tile() -> void:
	if not GridManager.has_method("place_road"):
		skip("当前编辑器会话尚未重载 GridManager 新方法")
		return

	ResourceManager.initialize()
	GridManager.initialize_grid_with_size(8, 8)
	BuildingManager.reset()

	var road := BuildingManager.start_building("dirt_road", Vector2i(4, 4))
	assert_true(road != null, "道路建筑应可被建造")
	if road == null:
		return

	var tile := GridManager.get_tile_at(Vector2i(4, 4))
	assert_true(tile != null, "道路地块应存在")
	assert_eq(tile.type, Constants.TileType.ROAD, "道路建筑应把地块设置为 ROAD 类型")
	assert_eq(tile.building_id, road.id, "道路地块应保留道路建筑实例归属")

	GridManager.initialize_grid()
	BuildingManager.reset()


func test_road_path_builds_only_missing_tiles_and_allows_existing_roads() -> void:
	assert_true(BuildingManager.has_method("get_road_path_placement_report"), "建筑管理器需要提供道路路径放置报告")
	assert_true(BuildingManager.has_method("start_road_path"), "建筑管理器需要支持道路路径建造")
	if (
		not BuildingManager.has_method("get_road_path_placement_report")
		or not BuildingManager.has_method("start_road_path")
	):
		return

	ResourceManager.initialize()
	GridManager.initialize_grid_with_size(8, 8)
	BuildingManager.reset()
	GridManager.call("set_road_tile", Vector2i(2, 2))

	var report: Dictionary = BuildingManager.call(
		"get_road_path_placement_report",
		"dirt_road",
		Vector2i(2, 2),
		Vector2i(4, 2)
	)
	assert_true(report.get("can_place", false), "已有道路应允许作为道路拖拽起点")
	assert_eq(report.get("tiles", []), [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2)], "道路路径应包含起点到终点")
	assert_eq(report.get("buildable_tiles", []), [Vector2i(3, 2), Vector2i(4, 2)], "已有道路不应重复建造")

	var built_roads: Array = BuildingManager.call(
		"start_road_path",
		"dirt_road",
		Vector2i(2, 2),
		Vector2i(4, 2)
	)
	assert_eq(built_roads.size(), 2, "只应为缺失的两个格子创建道路实例")
	assert_eq(GridManager.get_tile_at(Vector2i(2, 2)).type, Constants.TileType.ROAD, "已有道路应保留")
	assert_eq(GridManager.get_tile_at(Vector2i(3, 2)).type, Constants.TileType.ROAD, "路径中间格应成为道路")
	assert_eq(GridManager.get_tile_at(Vector2i(4, 2)).type, Constants.TileType.ROAD, "路径终点格应成为道路")

	GridManager.initialize_grid()
	BuildingManager.reset()


func test_road_path_reports_specific_blocked_terrain_reason() -> void:
	assert_true(BuildingManager.has_method("get_road_path_placement_report"), "建筑管理器需要提供道路路径放置报告")
	if not BuildingManager.has_method("get_road_path_placement_report"):
		return

	var tile_data_script: Script = ResourceLoader.load(
		"res://scripts/grid/tile_data.gd",
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)

	ResourceManager.initialize()
	GridManager.initialize_grid_with_size(8, 8)
	BuildingManager.reset()

	var grid: Array = GridManager.get("_grid")
	grid[3][2] = tile_data_script.call("create", Vector2i(3, 2), Constants.TileType.WATER)
	GridManager.set("_grid", grid)

	var report: Dictionary = BuildingManager.call(
		"get_road_path_placement_report",
		"dirt_road",
		Vector2i(2, 2),
		Vector2i(4, 2)
	)

	assert_false(report.get("can_place", true), "道路路径经过水域时应不可建造")
	assert_true(report.get("blocked_tiles", []).has(Vector2i(3, 2)), "水域格应进入道路阻挡格")
	assert_eq(report.get("reason", ""), "水域不可建造", "道路阻挡原因应说明具体地形")

	GridManager.initialize_grid()
	BuildingManager.reset()


func test_utility_building_registers_service_on_adjacent_road_when_completed() -> void:
	if not GridManager.has_method("register_utility_source_for_building"):
		skip("当前编辑器会话尚未重载 GridManager 新方法")
		return

	ResourceManager.initialize()
	GridManager.initialize_grid_with_size(8, 8)
	BuildingManager.reset()
	GridManager.call("set_road_tile", Vector2i(4, 3))

	var well := BuildingManager.start_building("water_well", Vector2i(4, 4))
	assert_true(well != null, "水井贴道路时应可建造")
	if well == null:
		return

	BuildingManager.call("_complete_construction", well)
	var status: Dictionary = GridManager.call(
		"get_utility_status_for_footprint",
		Vector2i(4, 4),
		Constants.BuildingSize.SMALL
	)
	assert_true(status.get("has_water", false), "水井建成后应为相邻道路网络提供供水")

	GridManager.initialize_grid()
	BuildingManager.reset()


func test_building_placer_creates_preview_for_water_well_without_glb() -> void:
	var placer: Node3D = _create_placer()

	ResourceManager.initialize()
	GridManager.initialize_grid_with_size(8, 8)
	BuildingManager.reset()

	placer.call("start_placement", "water_well")

	assert_true(bool(placer.get("is_placing")), "水井应进入放置模式")
	assert_true(
		placer.get("preview_object") != null,
		"无 GLB 模型的水井应回退到程序化预览，避免 preview_object 为空报错"
	)

	placer.call("cancel_placement")

	GridManager.initialize_grid()
	BuildingManager.reset()
	placer.free()


func test_building_placer_renders_road_path_preview() -> void:
	var placer_script := FileAccess.get_file_as_string(BUILDING_PLACER_PATH)
	assert_true(placer_script.contains("_update_road_path_preview"), "道路放置应生成真实道路预览")
	assert_true(placer_script.contains("RoadPathPreview"), "道路预览需要独立根节点")


func _create_placer() -> Node3D:
	var placer_script: Script = ResourceLoader.load(
		BUILDING_PLACER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	return placer_script.new()
