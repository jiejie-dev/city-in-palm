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

	game_scene._unhandled_input(event)

	assert_eq(camera.position.y, 65.0, "滚轮上滚应该直接拉近相机")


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
	assert_true(game_scene_script.contains("_cycle_debug_overlay"), "游戏场景需要把快捷键委托给调试热力图切换函数")
	assert_true(game_scene_script.contains("cycle_debug_overlay_mode"), "游戏场景需要调用 GridVisualizer 的循环模式接口")
