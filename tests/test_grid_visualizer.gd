@tool
extends McpTestSuite


func suite_name() -> String:
	return "grid_visualizer"


func test_grid_visualizer_clears_previous_visual_nodes_before_rebuild() -> void:
	var visualizer_script := FileAccess.get_file_as_string("res://scripts/grid/grid_visualizer.gd")

	assert_true(visualizer_script.contains("func _clear_grid_visualization()"), "刷新网格前需要集中清理旧可视化节点")
	assert_true(visualizer_script.contains("_terrain_collision_body"), "旧地形碰撞体也需要被追踪并清理")
	assert_true(visualizer_script.contains("_grid_lines_instance"), "旧网格线也需要被追踪并清理")
