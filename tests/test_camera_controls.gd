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


func teardown() -> void:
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


func test_camera_controls_read_sensitivity_from_settings_manager() -> void:
	var game_scene_script_text := FileAccess.get_file_as_string("res://scripts/game_scene.gd")

	assert_true(game_scene_script_text.contains("get_camera_drag_sensitivity"), "相机拖动灵敏度应来自设置")
	assert_true(game_scene_script_text.contains("get_camera_zoom_speed"), "相机缩放速度应来自设置")
	assert_true(game_scene_script_text.contains('get_node_or_null("SettingsManager")'), "相机应通过 SettingsManager 读取本地设置")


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
