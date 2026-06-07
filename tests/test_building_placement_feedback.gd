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


func test_building_manager_reports_missing_resource_rejection() -> void:
	assert_true(BuildingManager.has_method("get_build_rejection_reason"), "建筑管理器需要提供建造拒绝原因")
	if not BuildingManager.has_method("get_build_rejection_reason"):
		return

	ResourceManager.initialize()
	GridManager.initialize_grid_with_size(12, 12)
	BuildingManager.reset()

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


func _create_placer() -> Node3D:
	var placer_script: Script = ResourceLoader.load(
		BUILDING_PLACER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	return placer_script.new()
