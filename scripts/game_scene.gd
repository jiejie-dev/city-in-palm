extends Node3D
## 游戏主场景

const DebugHeatmapLegendPanelScript = preload("res://scripts/ui/debug_heatmap_legend_panel.gd")

@onready var camera: Camera3D = $Camera3D
@onready var directional_light: DirectionalLight3D = $DirectionalLight3D
@onready var grid_visualizer: Node3D = $GridVisualizer
@onready var building_placer: BuildingPlacer = $BuildingPlacer
@onready var bulldozer_tool: Node = $BulldozerTool
@onready var hud: CanvasLayer = $HUD
@onready var heatmap_legend_panel: PanelContainer = $HeatmapLegendOverlay/ResourceHeatmapLegendPanel
@onready var build_panel: Control = $BuildPanel

# 相机控制
var camera_speed: float = 50.0
var camera_zoom_speed: float = 15.0
var camera_drag_sensitivity: float = 0.25
var min_height: float = 10.0
var max_height: float = 200.0
var camera_tilt: float = -45.0  ## 相机俯仰角（度）
var _camera_drag_button: int = 0
const MAGNIFY_MAX_DELTA := 0.04  ## 单次捏合事件最大缩放比例，避免 macOS 一次跳变


func _ready() -> void:
	# 初始化游戏系统
	if GameManager.current_state == Constants.GameState.MAIN_MENU:
		GameManager.start_new_game("新城市")

	var bulldozer_request_callback := Callable(self, "_on_bulldozer_requested")
	if (
		hud
		and hud.has_signal("bulldozer_requested")
		and not hud.is_connected("bulldozer_requested", bulldozer_request_callback)
	):
		hud.connect("bulldozer_requested", bulldozer_request_callback)

	# 设置相机初始位置（网格中心上方）
	var center_x: float = GridManager.grid_width * Constants.CELL_SIZE / 2.0
	var center_z: float = GridManager.grid_height * Constants.CELL_SIZE / 2.0
	camera.position = Vector3(center_x, 80.0, center_z - 30.0)
	camera.rotation_degrees = Vector3(camera_tilt, 0, 0)
	call_deferred("_sync_debug_heatmap_legend")


func _process(delta: float) -> void:
	if _is_bulldozer_mode() and building_placer and building_placer.is_placing:
		bulldozer_tool.call("exit_mode")
	_handle_camera_movement(delta)


func _input(event: InputEvent) -> void:
	if _try_handle_camera_zoom(event):
		_mark_input_handled()
		return
	if _try_handle_debug_overlay_shortcut(event):
		_mark_input_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _is_bulldozer_mode() and bulldozer_tool.has_method("handle_unhandled_input"):
		if bool(bulldozer_tool.call("handle_unhandled_input", event)):
			_mark_input_handled()
			return

	_handle_camera_pointer_input(event)
	_handle_shortcuts(event)


## 处理相机移动（直接修改位置，WASD 对应屏幕方向）
func _handle_camera_movement(delta: float) -> void:
	var move := Vector3.ZERO

	# WASD / 方向键（W=屏幕上方=Z负方向，S=下方=Z正方向，A=左=X负，D=右=X正）
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move.z -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move.z += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move.x += 1

	if move != Vector3.ZERO:
		move = move.normalized()
		camera.position.x += move.x * camera_speed * delta
		camera.position.z += move.z * camera_speed * delta

	_clamp_camera_to_grid()


## 处理鼠标/触控板相机输入
func _handle_camera_pointer_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_handle_camera_mouse_button(event)
	elif event is InputEventMouseMotion:
		_handle_camera_mouse_motion(event)


func _handle_camera_mouse_button(event: InputEventMouseButton) -> void:
	if not _is_camera_drag_button(event.button_index):
		return

	if event.pressed:
		if _can_start_camera_drag(event.button_index):
			_camera_drag_button = event.button_index
	else:
		if _camera_drag_button == event.button_index:
			_camera_drag_button = 0


func _handle_camera_mouse_motion(event: InputEventMouseMotion) -> void:
	if _camera_drag_button == 0:
		return
	if not _is_drag_button_pressed(event, _camera_drag_button):
		return

	var height_scale: float = maxf(camera.position.y / 80.0, 0.5)
	var drag_sensitivity := _get_camera_drag_sensitivity()
	camera.position.x -= event.relative.x * drag_sensitivity * height_scale
	camera.position.z -= event.relative.y * drag_sensitivity * height_scale
	_clamp_camera_to_grid()
	_mark_input_handled()


func _try_handle_camera_zoom(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(-_get_scaled_zoom_delta(), event.position)
			return true
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(_get_scaled_zoom_delta(), event.position)
			return true

	if event is InputEventMagnifyGesture:
		_zoom_camera_by_magnify_factor(event.factor, event.position)
		return true

	if InputMap.has_action("zoom_in") and event.is_action_pressed("zoom_in"):
		_zoom_camera(-_get_scaled_zoom_delta(), _get_viewport_mouse_position())
		return true

	if InputMap.has_action("zoom_out") and event.is_action_pressed("zoom_out"):
		_zoom_camera(_get_scaled_zoom_delta(), _get_viewport_mouse_position())
		return true

	return false


func _get_scaled_zoom_delta() -> float:
	return _get_camera_zoom_speed() * maxf(camera.position.y / 80.0, 0.35)


func _get_viewport_mouse_position() -> Vector2:
	if not is_inside_tree():
		return Vector2.ZERO
	return get_viewport().get_mouse_position()


func _zoom_camera(height_delta: float, focal_screen_pos: Vector2 = Vector2.INF) -> void:
	_apply_camera_height(camera.position.y + height_delta, focal_screen_pos)


func _zoom_camera_by_magnify_factor(magnify_factor: float, focal_screen_pos: Vector2) -> void:
	var adjusted_factor := _adjust_magnify_factor(magnify_factor)
	if is_equal_approx(adjusted_factor, 1.0):
		return
	_apply_camera_height(camera.position.y / adjusted_factor, focal_screen_pos)


func _adjust_magnify_factor(magnify_factor: float) -> float:
	if magnify_factor <= 0.0:
		return 1.0

	var delta := magnify_factor - 1.0
	if is_equal_approx(delta, 0.0):
		return 1.0

	delta = clampf(delta, -MAGNIFY_MAX_DELTA, MAGNIFY_MAX_DELTA)
	delta *= _get_magnify_zoom_sensitivity()
	return 1.0 + delta


func _get_magnify_zoom_sensitivity() -> float:
	return clampf(_get_camera_zoom_speed() / 15.0, 0.35, 2.0)


func _apply_camera_height(new_height: float, focal_screen_pos: Vector2 = Vector2.INF) -> void:
	var old_height := camera.position.y
	new_height = clampf(new_height, min_height, max_height)
	if is_equal_approx(old_height, new_height):
		return

	var focal_point := _screen_to_ground_point(focal_screen_pos)
	camera.position.y = new_height

	if focal_point != Vector3.INF:
		var adjusted_point := _screen_to_ground_point(focal_screen_pos)
		if adjusted_point != Vector3.INF:
			camera.position.x += focal_point.x - adjusted_point.x
			camera.position.z += focal_point.z - adjusted_point.z

	_clamp_camera_to_grid()


func _screen_to_ground_point(screen_pos: Vector2) -> Vector3:
	if screen_pos == Vector2.INF or not is_inside_tree():
		return Vector3.INF

	var ray_origin := camera.project_ray_origin(screen_pos)
	var ray_direction := camera.project_ray_normal(screen_pos)
	if absf(ray_direction.y) < 0.0001:
		return Vector3.INF

	var intersection_t := -ray_origin.y / ray_direction.y
	if intersection_t < 0.0:
		return Vector3.INF

	return ray_origin + ray_direction * intersection_t


func _get_camera_drag_sensitivity() -> float:
	var settings_manager := _get_settings_manager()
	if settings_manager and settings_manager.has_method("get_camera_drag_sensitivity"):
		return settings_manager.call("get_camera_drag_sensitivity")
	return camera_drag_sensitivity


func _get_camera_zoom_speed() -> float:
	var settings_manager := _get_settings_manager()
	if settings_manager and settings_manager.has_method("get_camera_zoom_speed"):
		return settings_manager.call("get_camera_zoom_speed")
	return camera_zoom_speed


func _get_settings_manager() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().root.get_node_or_null("SettingsManager")


func _clamp_camera_to_grid() -> void:
	var grid_width_value: int = _get_grid_size_value("grid_width")
	var grid_height_value: int = _get_grid_size_value("grid_height")
	var max_x: float = grid_width_value * Constants.CELL_SIZE
	var max_z: float = grid_height_value * Constants.CELL_SIZE
	camera.position.x = clampf(camera.position.x, 0, max_x)
	camera.position.z = clampf(camera.position.z, 0, max_z)


func _get_grid_size_value(property_name: String) -> int:
	var value = GridManager.get(property_name)
	if value == null:
		return Constants.INITIAL_GRID_SIZE
	return int(value)


func _can_start_camera_drag(button_index: int) -> bool:
	if _is_mouse_over_ui():
		return false
	if button_index == MOUSE_BUTTON_LEFT:
		return not building_placer.is_placing
	if button_index == MOUSE_BUTTON_RIGHT:
		return not building_placer.is_placing
	return button_index == MOUSE_BUTTON_MIDDLE


func _is_camera_drag_button(button_index: int) -> bool:
	return (
		button_index == MOUSE_BUTTON_LEFT
		or button_index == MOUSE_BUTTON_MIDDLE
		or button_index == MOUSE_BUTTON_RIGHT
	)


func _is_drag_button_pressed(event: InputEventMouseMotion, button_index: int) -> bool:
	match button_index:
		MOUSE_BUTTON_LEFT:
			return (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		MOUSE_BUTTON_MIDDLE:
			return (event.button_mask & MOUSE_BUTTON_MASK_MIDDLE) != 0
		MOUSE_BUTTON_RIGHT:
			return (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
	return false


func _is_mouse_over_ui() -> bool:
	if not is_inside_tree():
		return false
	var viewport := get_viewport()
	return viewport and viewport.gui_get_hovered_control() != null


func _mark_input_handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()


## 处理快捷键
func _handle_shortcuts(event: InputEvent) -> void:
	if InputMap.has_action("cancel") and event.is_action_pressed("cancel"):
		if GameManager.current_state == Constants.GameState.PLAYING:
			GameManager.pause_game()
		elif GameManager.current_state == Constants.GameState.PAUSED:
			GameManager.resume_game()

	if event is InputEventKey and event.pressed and event.keycode == KEY_B:
		start_bulldozer_mode()

	if event is InputEventKey and event.pressed and event.keycode == KEY_F5:
		SaveSystem.save_game("quicksave")

	if event is InputEventKey and event.pressed and event.keycode == KEY_F9:
		SaveSystem.load_game("quicksave")

func _try_handle_debug_overlay_shortcut(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and event.keycode == KEY_H:
		_cycle_debug_overlay()
		return true
	return false


func _sync_debug_heatmap_legend() -> void:
	if not grid_visualizer:
		return
	_update_debug_heatmap_legend(String(grid_visualizer.get("debug_overlay_mode")))


func _update_debug_heatmap_legend(mode: String) -> void:
	if not heatmap_legend_panel or not heatmap_legend_panel.has_method("apply_mode"):
		return
	heatmap_legend_panel.call("apply_mode", mode)


func _cycle_debug_overlay() -> void:
	if not grid_visualizer or not grid_visualizer.has_method("cycle_debug_overlay_mode"):
		return
	var mode: String = grid_visualizer.call("cycle_debug_overlay_mode")
	_update_debug_heatmap_legend(mode)
	if hud and hud.has_method("show_notification"):
		var notice := DebugHeatmapLegendPanelScript.build_notification_text(mode)
		hud.call("show_notification", notice, 3.5)


func _format_debug_overlay_mode(mode: String) -> String:
	match mode:
		"terrain":
			return "地形"
		"forest":
			return "森林"
		"stone":
			return "石材"
		"groundwater":
			return "地下水"
		"iron_ore":
			return "铁矿"
		_:
			return "关闭"


func start_bulldozer_mode() -> void:
	if build_panel:
		build_panel.visible = false
	if building_placer and building_placer.is_placing:
		building_placer.cancel_placement()
	if bulldozer_tool and bulldozer_tool.has_method("enter_mode"):
		bulldozer_tool.call("enter_mode")
	if hud and hud.has_method("show_notification"):
		hud.call("show_notification", "推土机模式：点击建筑/道路，或拖拽框选多个目标后确认拆除。右键或 Esc 退出。", 4.0)


func _on_bulldozer_requested() -> void:
	start_bulldozer_mode()


func _is_bulldozer_mode() -> bool:
	return bulldozer_tool != null and bool(bulldozer_tool.get("is_bulldozer_mode"))
