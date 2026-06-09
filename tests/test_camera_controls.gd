@tool
extends McpTestSuite

var game_scene: Node3D
var camera: Camera3D
var building_placer: BuildingPlacer


func suite_name() -> String:
	return "camera_controls"


func setup() -> void:
	var game_scene_script: Script = ResourceLoader.load(
		"res://scripts/game_scene.gd",
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	game_scene = game_scene_script.new()
	camera = Camera3D.new()
	building_placer = BuildingPlacer.new()

	game_scene.camera = camera
	game_scene.building_placer = building_placer
	Engine.get_main_loop().root.add_child(camera)
	camera.rotation_degrees = Vector3(-45.0, 0.0, 0.0)


func teardown() -> void:
	if camera and camera.is_inside_tree():
		camera.get_parent().remove_child(camera)
	if game_scene:
		game_scene.free()
	if camera:
		camera.free()
	if building_placer:
		building_placer.free()


func test_wheel_up_event_zooms_camera_in() -> void:
	camera.position = Vector3(500.0, 80.0, 470.0)

	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_WHEEL_UP
	event.pressed = true

	game_scene._input(event)

	assert_eq(camera.position.y, 65.0, "滚轮上滚应该直接拉近相机")


func test_wheel_zoom_uses_input_before_ui_can_block_it() -> void:
	var game_scene_script := FileAccess.get_file_as_string("res://scripts/game_scene.gd")

	assert_true(game_scene_script.contains("func _input(event: InputEvent)"), "滚轮缩放应在 _input 中优先处理")
	assert_true(game_scene_script.contains("func _try_handle_camera_zoom"), "滚轮缩放需要集中处理函数")
	assert_true(game_scene_script.contains("InputEventMagnifyGesture"), "需要支持触控板捏合缩放")


func test_magnify_factor_above_one_zooms_in() -> void:
	camera.position = Vector3(500.0, 80.0, 470.0)

	var event := InputEventMagnifyGesture.new()
	event.factor = 1.03
	event.position = Vector2(960.0, 540.0)

	game_scene._input(event)

	assert_true(camera.position.y < 80.0, "factor > 1 时应渐进拉近相机")


func test_magnify_factor_below_one_zooms_out() -> void:
	camera.position = Vector3(500.0, 80.0, 470.0)

	var event := InputEventMagnifyGesture.new()
	event.factor = 0.97
	event.position = Vector2(960.0, 540.0)

	game_scene._input(event)

	assert_true(camera.position.y > 80.0, "factor < 1 时应渐进拉远相机")


func test_magnify_large_jump_is_clamped_to_gradual_zoom() -> void:
	camera.position = Vector3(500.0, 80.0, 470.0)

	var event := InputEventMagnifyGesture.new()
	event.factor = 2.0
	event.position = Vector2(960.0, 540.0)

	game_scene._input(event)

	assert_true(camera.position.y > 10.0, "异常大的捏合因子不应一次性缩放到最近距离")
	assert_true(camera.position.y < 80.0, "捏合放大仍应拉近，但幅度受单次上限约束")


func test_q_and_e_keys_rotate_camera_yaw() -> void:
	var game_scene_script := FileAccess.get_file_as_string("res://scripts/game_scene.gd")

	assert_true(game_scene_script.contains("KEY_Q"), "应支持 Q 键旋转视角")
	assert_true(game_scene_script.contains("KEY_E"), "应支持 E 键旋转视角")
	assert_true(game_scene_script.contains("_rotate_camera_yaw"), "旋转逻辑应集中处理")
	assert_true(game_scene_script.contains("_get_camera_orbit_pivot"), "应绕屏幕中心地面点旋转")
	assert_true(game_scene_script.contains("_snap_viewport_center_to_ground_point"), "旋转后应校正屏幕中心落点")

	camera.position = Vector3(300.0, 80.0, 500.0)
	camera.rotation_degrees = Vector3(-45.0, 0.0, 0.0)
	var pivot := Vector3(300.0, 0.0, 420.0)
	var before_forward: Vector2 = game_scene.call("_get_camera_planar_forward")
	game_scene.call("_rotate_camera_yaw_around_pivot", 30.0, pivot)
	var after_forward: Vector2 = game_scene.call("_get_camera_planar_forward")
	assert_true(
		before_forward.dot(after_forward) < 0.95,
		"顺时针旋转应改变屏幕前进方向"
	)
	assert_true(
		Vector2(camera.position.x, camera.position.z).distance_to(Vector2(260.0, 489.28)) < 5.0,
		"相机应绕支点在水平面内公转"
	)


func test_screen_move_follows_camera_yaw() -> void:
	camera.rotation_degrees = Vector3(-45.0, 0.0, 0.0)
	var north_move: Vector2 = game_scene.call("_screen_move_to_world_delta", Vector2(0.0, -1.0))
	assert_true(absf(north_move.x) < 0.1, "默认朝向下 W 应主要沿 Z 轴移动")
	assert_true(north_move.y < -0.9, "默认朝向下 W 应向北移动")

	camera.rotation_degrees = Vector3(-45.0, 90.0, 0.0)
	var turned_move: Vector2 = game_scene.call("_screen_move_to_world_delta", Vector2(0.0, -1.0))
	assert_true(absf(turned_move.y) < 0.1, "旋转 90° 后 W 不应仍沿 Z 轴")
	assert_true(absf(turned_move.x) > 0.9, "旋转 90° 后 W 应沿 X 轴移动")


func test_left_drag_event_pans_camera_when_not_placing() -> void:
	camera.position = Vector3(500.0, 80.0, 470.0)
	building_placer.is_placing = false

	var press_event := InputEventMouseButton.new()
	press_event.button_index = MOUSE_BUTTON_LEFT
	press_event.pressed = true
	press_event.position = Vector2(500.0, 500.0)
	game_scene._unhandled_input(press_event)

	var drag_event := InputEventMouseMotion.new()
	drag_event.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag_event.position = Vector2(440.0, 470.0)
	drag_event.relative = Vector2(-60.0, -30.0)
	game_scene._unhandled_input(drag_event)

	assert_true(
		camera.position.x != 500.0 or camera.position.z != 470.0,
		"左键拖拽地图空白区域应该平移相机"
	)


func test_mouse_drag_uses_ground_anchor_pan() -> void:
	var game_scene_script := FileAccess.get_file_as_string("res://scripts/game_scene.gd")

	assert_true(game_scene_script.contains("_pan_camera_by_screen_motion"), "鼠标拖拽应基于地面锚点平移")
	assert_true(
		game_scene_script.contains("from_ground.x - to_ground.x"),
		"拖拽平移应让鼠标下的地面点保持在光标位置"
	)
	assert_false(
		game_scene_script.contains("drag_sensitivity * height_scale"),
		"鼠标拖拽不应再使用近似灵敏度系数，否则会产生相对滑移"
	)


func test_keyboard_pan_scales_with_zoom_and_settings() -> void:
	var game_scene_script := FileAccess.get_file_as_string("res://scripts/game_scene.gd")

	assert_true(game_scene_script.contains("_get_camera_movement_speed_scale"), "键盘平移应随缩放倍率调整")
	assert_true(
		game_scene_script.contains("move_speed := camera_speed * _get_camera_movement_speed_scale()"),
		"WASD 平移应使用设置中的平移速度倍率"
	)

	camera.position = Vector3(500.0, 800.0, 470.0)
	var low_zoom_scale: float = game_scene.call("_get_camera_movement_speed_scale")
	camera.position.y = 80.0
	var high_zoom_scale: float = game_scene.call("_get_camera_movement_speed_scale")
	assert_true(
		low_zoom_scale > high_zoom_scale,
		"地图缩得越远，键盘平移速度应越快"
	)


func test_bottom_ui_padding_allows_extra_north_pan() -> void:
	var padding: float = game_scene.call(
		"_compute_bottom_ui_world_padding",
		50.0,
		1080.0
	)

	assert_true(padding > 0.0, "底部 UI 应换算为额外平移距离")
	assert_true(
		padding > game_scene.call("_compute_bottom_ui_world_padding", 50.0, 2160.0),
		"相同视野下 4K 屏幕应换算更小的世界平移补偿"
	)


func test_game_scene_compensates_bottom_ui_overlay() -> void:
	var game_scene_script := FileAccess.get_file_as_string("res://scripts/game_scene.gd")

	assert_true(game_scene_script.contains("frustum_offset"), "应通过视角偏移抬高地图，避开底部建造栏")
	assert_true(game_scene_script.contains("_get_bottom_ui_world_padding"), "应允许向北额外平移一段距离")
	assert_true(game_scene_script.contains("_get_camera_pan_limits"), "应基于视野动态计算平移边界")


func test_pan_limits_allow_camera_south_of_map_when_zoomed_out() -> void:
	camera.rotation_degrees = Vector3(-45.0, 0.0, 0.0)
	camera.position = Vector3(500.0, 900.0, 1600.0)
	game_scene.max_height = 1000.0

	game_scene.call("_clamp_camera_to_grid")

	assert_true(
		camera.position.z > 1000.0,
		"拉远后应允许相机位于地图南侧，才能把视线中心移到地图中部"
	)


func test_pan_limits_allow_north_pan_for_bottom_ui() -> void:
	camera.rotation_degrees = Vector3(-45.0, 0.0, 0.0)
	camera.position = Vector3(500.0, 120.0, -200.0)

	game_scene.call("_clamp_camera_to_grid")

	assert_true(
		camera.position.z < 0.0,
		"应允许向北平移，把被底部 UI 遮挡的地图区域拖回视野"
	)


func test_max_zoom_height_fits_full_map() -> void:
	var required_height: float = game_scene.call(
		"_compute_max_zoom_height_for_map",
		1000.0,
		1000.0,
		45.0,
		45.0,
		16.0 / 9.0
	)

	assert_true(required_height > 500.0, "1000x1000 米地图需要更高的最大相机高度才能看全")
	assert_true(
		game_scene.call("_compute_max_zoom_height_for_map", 100.0, 100.0, 45.0, 45.0, 16.0 / 9.0)
		< required_height,
		"更大地图应允许拉远到更高相机位置"
	)


func test_camera_controls_read_sensitivity_from_settings_manager() -> void:
	var game_scene_script_text := FileAccess.get_file_as_string("res://scripts/game_scene.gd")

	assert_true(game_scene_script_text.contains("get_camera_drag_sensitivity"), "相机拖动灵敏度应来自设置")
	assert_true(game_scene_script_text.contains("get_camera_zoom_speed"), "相机缩放速度应来自设置")
	assert_true(game_scene_script_text.contains('get_node_or_null("SettingsManager")'), "相机应通过 SettingsManager 读取本地设置")
	assert_true(game_scene_script_text.contains("_compute_max_zoom_height"), "最大缩放高度应随地图尺寸动态计算")


func test_game_scene_exposes_debug_overlay_shortcut() -> void:
	var game_scene_script := FileAccess.get_file_as_string("res://scripts/game_scene.gd")

	assert_true(game_scene_script.contains("KEY_H"), "游戏场景需要使用 H 键切换调试热力图")
	assert_true(game_scene_script.contains("_try_handle_debug_overlay_shortcut"), "H 键应在 _input 中优先处理，避免被 UI 拦截")
	assert_true(game_scene_script.contains("_cycle_debug_overlay"), "游戏场景需要把快捷键委托给调试热力图切换函数")
	assert_true(game_scene_script.contains("cycle_debug_overlay_mode"), "游戏场景需要调用 GridVisualizer 的循环模式接口")
	assert_true(game_scene_script.contains("_update_debug_heatmap_legend"), "切换热力图时应直接更新独立图例层")
	assert_true(game_scene_script.contains("HeatmapLegendOverlay"), "图例应挂在独立 CanvasLayer 上避免被 HUD 遮挡")


func test_game_scene_exposes_heatmap_legend_overlay() -> void:
	var game_scene: PackedScene = load("res://scenes/game_scene.tscn")
	var scene_root := game_scene.instantiate()
	var legend_panel := scene_root.get_node_or_null("HeatmapLegendOverlay/ResourceHeatmapLegendPanel")

	assert_true(legend_panel != null, "游戏场景需要独立的热力图图例层")
	assert_true(legend_panel.has_method("apply_mode"), "图例面板需要 apply_mode 接口")

	var overlay := scene_root.get_node_or_null("HeatmapLegendOverlay") as CanvasLayer
	assert_true(overlay != null and overlay.layer >= 50, "图例层应高于普通 HUD 避免被遮挡")

	scene_root.free()
