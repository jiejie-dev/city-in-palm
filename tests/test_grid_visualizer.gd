@tool
extends McpTestSuite


func suite_name() -> String:
	return "grid_visualizer"


func test_grid_visualizer_clears_previous_visual_nodes_before_rebuild() -> void:
	var visualizer_script := FileAccess.get_file_as_string("res://scripts/grid/grid_visualizer.gd")

	assert_true(visualizer_script.contains("func _clear_grid_visualization()"), "刷新网格前需要集中清理旧可视化节点")
	assert_true(visualizer_script.contains("_terrain_collision_body"), "旧地形碰撞体也需要被追踪并清理")
	assert_true(visualizer_script.contains("_grid_lines_instance"), "旧网格线也需要被追踪并清理")


func test_grid_lines_use_stable_mesh_strips_instead_of_gpu_lines() -> void:
	var visualizer_script := FileAccess.get_file_as_string("res://scripts/grid/grid_visualizer.gd")

	assert_true(
		visualizer_script.contains("Mesh.PRIMITIVE_TRIANGLES"),
		"网格线需要使用有宽度的三角形网格条，避免相机移动时 1 像素线段丢失"
	)
	assert_true(
		visualizer_script.contains("_add_grid_line_strip"),
		"网格线生成应集中通过条带辅助函数创建"
	)
	assert_false(
		visualizer_script.contains("Mesh.PRIMITIVE_LINES"),
		"网格线不应继续使用易闪烁的 GPU 线段"
	)
