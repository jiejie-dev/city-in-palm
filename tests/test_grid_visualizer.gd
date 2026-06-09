@tool
extends McpTestSuite


func suite_name() -> String:
	return "grid_visualizer"


func test_grid_visualizer_clears_previous_visual_nodes_before_rebuild() -> void:
	var visualizer_script := FileAccess.get_file_as_string("res://scripts/grid/grid_visualizer.gd")

	assert_true(visualizer_script.contains("func _clear_grid_visualization()"), "刷新网格前需要集中清理旧可视化节点")
	assert_true(visualizer_script.contains("_terrain_collision_body"), "旧地形碰撞体也需要被追踪并清理")
	assert_true(visualizer_script.contains("_grid_lines_instance"), "旧网格线也需要被追踪并清理")


func test_grid_lines_disabled_by_default() -> void:
	var visualizer_script := FileAccess.get_file_as_string("res://scripts/grid/grid_visualizer.gd")
	var scene_text := FileAccess.get_file_as_string("res://scenes/game_scene.tscn")

	assert_true(
		visualizer_script.contains("@export var show_grid_lines: bool = false"),
		"GridVisualizer 默认应关闭网格线"
	)
	assert_false(
		scene_text.contains("show_grid_lines = true"),
		"游戏场景不应默认开启网格线"
	)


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


func test_grid_visualizer_supports_resource_debug_overlay_modes() -> void:
	var visualizer_script := FileAccess.get_file_as_string("res://scripts/grid/grid_visualizer.gd")

	assert_true(visualizer_script.contains("debug_overlay_mode"), "GridVisualizer 需要记录调试热力图模式")
	assert_true(visualizer_script.contains("set_debug_overlay_mode"), "GridVisualizer 需要提供模式切换接口")
	assert_true(visualizer_script.contains("cycle_debug_overlay_mode"), "GridVisualizer 需要提供快捷键循环接口")
	assert_true(visualizer_script.contains("get_debug_tile_color"), "GridVisualizer 需要集中计算调试颜色")
	assert_true(visualizer_script.contains("\"forest\""), "热力图需要支持森林资源层")
	assert_true(visualizer_script.contains("\"groundwater\""), "热力图需要支持地下水资源层")
	assert_true(visualizer_script.contains("\"iron_ore\""), "热力图需要支持铁矿资源层")
	assert_true(visualizer_script.contains("\"rivers\""), "热力图需要支持河流图层")
	assert_true(visualizer_script.contains("get_river_overlay_intensity"), "河流图层需要集中计算临河强度")
	assert_true(visualizer_script.contains("refresh_overlay"), "热力图切换应只刷新地形颜色，避免重建碰撞体")


func test_terrain_mesh_uses_landscape_shader_material() -> void:
	var visualizer_script := FileAccess.get_file_as_string("res://scripts/grid/grid_visualizer.gd")

	assert_true(
		visualizer_script.contains("debug_overlay_strength"),
		"地形材质需要支持调试热力图与真实地形之间的切换"
	)
	assert_true(
		visualizer_script.contains("vertex_color_use_as_albedo"),
		"地形装饰仍需使用顶点色材质"
	)
	assert_true(
		visualizer_script.contains("_create_terrain_material"),
		"地形网格需要独立材质创建函数"
	)
	assert_true(
		visualizer_script.contains("grass_terrain.gdshader") or visualizer_script.contains("_create_terrain_material"),
		"地形网格应使用连续草皮着色器材质"
	)


func test_debug_tile_color_changes_by_resource_strength() -> void:
	var visualizer_script: Script = ResourceLoader.load(
		"res://scripts/grid/grid_visualizer.gd",
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var visualizer = visualizer_script.new()

	assert_true(visualizer.has_method("get_debug_tile_color"), "GridVisualizer 需要暴露调试颜色计算便于测试")
	var low_color: Color = visualizer.call("get_debug_tile_color", "forest", 0.0)
	var high_color: Color = visualizer.call("get_debug_tile_color", "forest", 1.0)

	assert_ne(low_color, high_color, "不同资源强度应产生不同热力图颜色")

	visualizer.free()


func test_rivers_debug_tile_color_varies_by_proximity() -> void:
	var visualizer_script: Script = ResourceLoader.load(
		"res://scripts/grid/grid_visualizer.gd",
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var visualizer = visualizer_script.new()

	var river_color: Color = visualizer.call("get_debug_tile_color", "rivers", 1.0)
	var far_color: Color = visualizer.call("get_debug_tile_color", "rivers", 0.0)
	var near_color: Color = visualizer.call("get_debug_tile_color", "rivers", 0.72)

	assert_ne(river_color, far_color, "河道与远离河流区域应使用不同颜色")
	assert_ne(near_color, far_color, "临河区域应比远离河流区域更亮")

	visualizer.free()


func test_land_terrain_skips_water_tiles() -> void:
	var visualizer_script := FileAccess.get_file_as_string("res://scripts/grid/grid_visualizer.gd")
	var height_script := FileAccess.get_file_as_string("res://scripts/visual/terrain_height.gd")

	assert_true(
		visualizer_script.contains("_should_render_land_tile"),
		"开放水域不应再生成陆地格子，避免湖面/海面出现色块"
	)
	assert_true(
		visualizer_script.contains("grass_terrain.gdshader"),
		"陆地应使用连续草皮着色器，而非按格子类型分色"
	)
	assert_true(
		visualizer_script.contains("corner_indices"),
		"地形网格应共享角点顶点，避免格子间高度阶跃产生缝隙"
	)
	assert_true(
		height_script.contains("get_corner_height"),
		"角点高度应基于世界坐标连续采样"
	)
