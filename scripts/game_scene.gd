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
var camera_speed: float = 80.0
var camera_zoom_speed: float = 15.0
var camera_drag_sensitivity: float = 1.0
var camera_rotate_speed: float = 90.0
var min_height: float = 10.0
var max_height: float = 200.0
var camera_tilt: float = -45.0  ## 相机俯仰角（度）
const MIN_CAMERA_HEIGHT := 10.0
const MAP_FIT_MARGIN := 1.08
const BOTTOM_UI_SCREEN_INSET := 100.0  ## 底部建造栏遮挡区域（像素），用于额外平移与视角上移
const BOTTOM_UI_FRUSTUM_OFFSET_RATIO := 0.82
const MAP_FRAME_BOTTOM_BIAS_RATIO := 0.4
var _camera_drag_button: int = 0
const MAGNIFY_MAX_DELTA := 0.04  ## 单次捏合事件最大缩放比例，避免 macOS 一次跳变


func _ready() -> void:
	var game_theme: Theme = load("res://resources/ui/theme/game_theme.tres")
	if game_theme:
		get_tree().root.theme = game_theme

	MusicManager.play_gameplay()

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

	if bulldozer_tool and bulldozer_tool.has_signal("mode_changed"):
		var mode_changed_callback := Callable(self, "_on_bulldozer_mode_changed")
		if not bulldozer_tool.is_connected("mode_changed", mode_changed_callback):
			bulldozer_tool.connect("mode_changed", mode_changed_callback)

	_reset_bulldozer_state_on_enter()

	_initialize_camera_view()
	call_deferred("_sync_debug_heatmap_legend")
	_setup_world_environment()


func _exit_tree() -> void:
	_stop_bulldozer_mode(false)
	UICursorManager.reset_to_system_cursor()


func _reset_bulldozer_state_on_enter() -> void:
	_stop_bulldozer_mode(false)
	UICursorManager.apply_default_cursor()


func _setup_world_environment() -> void:
	if has_node("WorldEnvironment"):
		return

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.28, 0.52, 0.86)
	sky_material.sky_horizon_color = Color(0.72, 0.84, 0.94)
	sky_material.ground_horizon_color = Color(0.58, 0.62, 0.54)
	sky_material.ground_bottom_color = Color(0.24, 0.28, 0.22)
	sky_material.sun_angle_max = 28.0
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	# 俯视缩放时指数雾会把建筑/地皮/水面统一洗灰，城市建造场景保持无雾
	env.fog_enabled = false
	world_env.environment = env
	add_child(world_env)

	if directional_light:
		directional_light.light_energy = 1.0
		directional_light.light_specular = 0.55
		directional_light.shadow_enabled = true
		directional_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS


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
	if event is InputEventMouseMotion and _is_bulldozer_mode():
		UICursorManager.refresh_bulldozer_cursor(
			get_viewport(),
			_get_bulldozer_cursor_extra_controls()
		)


func _unhandled_input(event: InputEvent) -> void:
	if _is_bulldozer_mode() and bulldozer_tool.has_method("handle_unhandled_input"):
		if bool(bulldozer_tool.call("handle_unhandled_input", event)):
			_mark_input_handled()
			return

	_handle_camera_pointer_input(event)
	_handle_shortcuts(event)


## 处理相机移动（WASD / 方向键相对当前视角平移，Q/E 旋转视角）
func _handle_camera_movement(delta: float) -> void:
	_handle_camera_rotation(delta)

	var screen_move := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		screen_move.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		screen_move.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		screen_move.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		screen_move.x += 1

	if screen_move != Vector2.ZERO:
		screen_move = screen_move.normalized()
		var world_delta := _screen_move_to_world_delta(screen_move)
		var move_speed := camera_speed * _get_camera_movement_speed_scale()
		camera.position.x += world_delta.x * move_speed * delta
		camera.position.z += world_delta.y * move_speed * delta

	_clamp_camera_to_grid()


func _handle_camera_rotation(delta: float) -> void:
	var rotate_input := 0.0
	if Input.is_key_pressed(KEY_Q):
		rotate_input -= 1.0
	if Input.is_key_pressed(KEY_E):
		rotate_input += 1.0
	if is_zero_approx(rotate_input):
		return

	_rotate_camera_yaw(rotate_input * _get_camera_rotate_speed() * delta)
	_clamp_camera_to_grid()


func _get_viewport_center_screen_position() -> Vector2:
	if not is_inside_tree():
		return Vector2.ZERO
	return get_viewport().get_visible_rect().size * 0.5


func _get_viewport_center_ground_point() -> Vector3:
	return _screen_to_ground_point(_get_viewport_center_screen_position())


func _get_camera_orbit_pivot() -> Vector3:
	if is_inside_tree():
		var center_ground := _get_viewport_center_ground_point()
		if center_ground != Vector3.INF:
			return center_ground

	if not camera:
		return Vector3.ZERO

	var ground_offset := _get_center_ground_offset()
	return Vector3(
		camera.position.x + ground_offset.x,
		0.0,
		camera.position.z + ground_offset.y
	)


func _rotate_camera_yaw(degrees: float) -> void:
	_rotate_camera_yaw_around_pivot(degrees, _get_camera_orbit_pivot())


func _rotate_camera_yaw_around_pivot(degrees: float, pivot: Vector3) -> void:
	if not camera or is_zero_approx(degrees):
		return

	var orbit_center := Vector3(pivot.x, camera.position.y, pivot.z)
	var offset_xz := Vector2(
		camera.position.x - orbit_center.x,
		camera.position.z - orbit_center.z
	)
	if offset_xz.length_squared() < 0.0001:
		return

	offset_xz = offset_xz.rotated(deg_to_rad(degrees))
	camera.position.x = orbit_center.x + offset_xz.x
	camera.position.z = orbit_center.z + offset_xz.y
	_orient_camera_to_look_at_pivot(pivot)
	_snap_viewport_center_to_ground_point(pivot)


func _orient_camera_to_look_at_pivot(pivot: Vector3) -> void:
	var target := Vector3(pivot.x, 0.0, pivot.z)
	var eye := camera.position
	var flat_direction := Vector2(target.x - eye.x, target.z - eye.z)
	if flat_direction.length_squared() < 0.0001:
		return
	var yaw_degrees := rad_to_deg(atan2(-flat_direction.x, -flat_direction.y))
	camera.rotation_degrees = Vector3(camera_tilt, yaw_degrees, 0.0)


func _snap_viewport_center_to_ground_point(target: Vector3) -> void:
	if not camera or not is_inside_tree() or target == Vector3.INF:
		return

	for _attempt in range(4):
		var current := _get_viewport_center_ground_point()
		if current == Vector3.INF:
			return
		var error := Vector2(target.x - current.x, target.z - current.z)
		if error.length_squared() < 0.25:
			return
		camera.position.x += error.x
		camera.position.z += error.y


func _get_camera_rotate_speed() -> float:
	return camera_rotate_speed


func _get_camera_planar_forward() -> Vector2:
	if not camera:
		return Vector2(0.0, -1.0)
	var forward := -camera.global_transform.basis.z
	var planar := Vector2(forward.x, forward.z)
	if planar.length_squared() < 0.0001:
		return Vector2(0.0, -1.0)
	return planar.normalized()


func _get_camera_planar_right() -> Vector2:
	if not camera:
		return Vector2(1.0, 0.0)
	var right := camera.global_transform.basis.x
	var planar := Vector2(right.x, right.z)
	if planar.length_squared() < 0.0001:
		return Vector2(1.0, 0.0)
	return planar.normalized()


func _screen_move_to_world_delta(screen_move: Vector2) -> Vector2:
	if screen_move == Vector2.ZERO:
		return Vector2.ZERO
	var forward := _get_camera_planar_forward()
	var right := _get_camera_planar_right()
	return forward * -screen_move.y + right * screen_move.x


func _get_yaw_axis_span() -> float:
	if not camera:
		return 1.0
	var yaw := deg_to_rad(camera.rotation_degrees.y)
	return absf(sin(yaw)) + absf(cos(yaw))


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

	var previous_screen := event.position - event.relative
	_pan_camera_by_screen_motion(previous_screen, event.position)
	_mark_input_handled()


func _pan_camera_by_screen_motion(from_screen: Vector2, to_screen: Vector2) -> void:
	if from_screen == to_screen or not camera:
		return

	var from_ground := _screen_to_ground_point(from_screen)
	var to_ground := _screen_to_ground_point(to_screen)
	if from_ground == Vector3.INF or to_ground == Vector3.INF:
		return

	camera.position.x += from_ground.x - to_ground.x
	camera.position.z += from_ground.z - to_ground.z
	_clamp_camera_to_grid()


func _get_camera_movement_speed_scale() -> float:
	var height_scale := maxf(camera.position.y / 80.0, 0.5) if camera else 1.0
	return height_scale * _get_camera_drag_sensitivity()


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
	_update_bottom_ui_camera_offset()

	var reached_max_zoom := new_height > old_height and is_equal_approx(new_height, max_height)
	if reached_max_zoom:
		_frame_map_for_full_view(new_height, true)
	elif focal_point != Vector3.INF:
		var adjusted_point := _screen_to_ground_point(focal_screen_pos)
		if adjusted_point != Vector3.INF:
			camera.position.x += focal_point.x - adjusted_point.x
			camera.position.z += focal_point.z - adjusted_point.z

	_clamp_camera_to_grid()


func _screen_to_ground_point(screen_pos: Vector2) -> Vector3:
	if screen_pos == Vector2.INF or not camera or not camera.is_inside_tree():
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


func _update_camera_zoom_limits() -> void:
	min_height = MIN_CAMERA_HEIGHT
	max_height = _compute_max_zoom_height()


func _compute_max_zoom_height() -> float:
	var map_width := _get_map_world_width()
	var map_height := _get_map_world_height()
	if camera and is_inside_tree():
		var fitted_height := _search_max_height_fitting_map(map_width, map_height)
		if fitted_height > 0.0:
			return fitted_height

	var fov_degrees := camera.fov if camera else 45.0
	return _compute_max_zoom_height_for_map(
		map_width,
		map_height,
		fov_degrees,
		absf(camera_tilt),
		_get_viewport_aspect()
	)


func _compute_max_zoom_height_for_map(
	map_width: float,
	map_height: float,
	fov_degrees: float,
	pitch_degrees: float,
	aspect: float
) -> float:
	if map_width <= 0.0 or map_height <= 0.0:
		return 200.0

	var fov_v := deg_to_rad(fov_degrees)
	var fov_h := 2.0 * atan(tan(fov_v * 0.5) * maxf(aspect, 0.1))
	var pitch := deg_to_rad(maxf(pitch_degrees, 5.0))
	var pitch_scale := 1.0 / sin(pitch)
	var half_width := map_width * 0.5
	var half_depth := map_height * 0.5

	var height_for_width := half_width / maxf(tan(fov_h * 0.5) * pitch_scale, 0.001)
	var height_for_depth := half_depth / maxf(tan(fov_v * 0.5) * pitch_scale, 0.001)
	return maxf(maxf(height_for_width, height_for_depth) * MAP_FIT_MARGIN, 120.0)


func _get_map_world_width() -> float:
	return float(_get_grid_size_value("grid_width")) * Constants.CELL_SIZE


func _get_map_world_height() -> float:
	return float(_get_grid_size_value("grid_height")) * Constants.CELL_SIZE


func _get_viewport_aspect() -> float:
	if not is_inside_tree():
		return 16.0 / 9.0
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return 16.0 / 9.0
	return viewport_size.x / viewport_size.y


func _get_visible_ground_half_extent() -> Vector2:
	var fov_v := deg_to_rad(camera.fov)
	var aspect := _get_viewport_aspect()
	var fov_h := 2.0 * atan(tan(fov_v * 0.5) * aspect)
	var pitch_scale := 1.0 / sin(deg_to_rad(maxf(absf(camera_tilt), 5.0)))
	var height := camera.position.y
	return Vector2(
		height * tan(fov_h * 0.5) * pitch_scale,
		height * tan(fov_v * 0.5) * pitch_scale
	)


func _get_viewport_height() -> float:
	if not is_inside_tree():
		return 1080.0
	return maxf(get_viewport().get_visible_rect().size.y, 1.0)


func _compute_bottom_ui_world_padding(visible_half_depth: float, viewport_height: float) -> float:
	if viewport_height <= 0.0 or visible_half_depth <= 0.0:
		return 0.0
	var screen_ratio := BOTTOM_UI_SCREEN_INSET / viewport_height
	return visible_half_depth * 2.0 * screen_ratio


func _get_bottom_ui_world_padding() -> float:
	return _compute_bottom_ui_world_padding(
		_get_visible_ground_half_extent().y,
		_get_viewport_height()
	)


func _update_bottom_ui_camera_offset() -> void:
	if not camera:
		return
	camera.frustum_offset.y = -BOTTOM_UI_SCREEN_INSET * BOTTOM_UI_FRUSTUM_OFFSET_RATIO


func _get_center_ground_offset() -> Vector2:
	if camera and is_inside_tree():
		var viewport_center := get_viewport().get_visible_rect().size * 0.5
		var ray_origin := camera.project_ray_origin(viewport_center)
		var ray_direction := camera.project_ray_normal(viewport_center)
		if absf(ray_direction.y) > 0.0001:
			var intersection_t := -ray_origin.y / ray_direction.y
			var hit := ray_origin + ray_direction * intersection_t
			return Vector2(hit.x - camera.position.x, hit.z - camera.position.z)

	var height := camera.position.y if camera else MIN_CAMERA_HEIGHT
	var pitch := deg_to_rad(maxf(absf(camera_tilt), 5.0))
	return Vector2(0.0, -height / tan(pitch))


func _get_camera_pan_limits() -> Dictionary:
	var map_width := _get_map_world_width()
	var map_height := _get_map_world_height()
	var visible_half := _get_visible_ground_half_extent() * _get_yaw_axis_span()
	var bottom_pad := _get_bottom_ui_world_padding()
	var ground_offset := _get_center_ground_offset()

	var geom_min_z := -ground_offset.y - visible_half.y - bottom_pad
	var ui_north_min_z := -bottom_pad * 2.0 - visible_half.y
	return {
		"min_x": -ground_offset.x - visible_half.x - bottom_pad * 0.25,
		"max_x": map_width - ground_offset.x + visible_half.x + bottom_pad * 0.25,
		"min_z": minf(geom_min_z, ui_north_min_z),
		"max_z": map_height - ground_offset.y + visible_half.y + bottom_pad,
	}


func _frame_map_for_full_view(height: float, apply_bottom_bias: bool) -> void:
	var map_width := _get_map_world_width()
	var map_height := _get_map_world_height()
	camera.position.y = height
	_update_bottom_ui_camera_offset()
	var ground_offset := _get_center_ground_offset()
	var bottom_pad := _get_bottom_ui_world_padding() if apply_bottom_bias else 0.0
	camera.position.x = map_width * 0.5 - ground_offset.x
	camera.position.z = map_height * 0.5 - ground_offset.y - bottom_pad * MAP_FRAME_BOTTOM_BIAS_RATIO


func _search_max_height_fitting_map(map_width: float, map_height: float) -> float:
	var corners := [
		Vector3(0.0, 0.0, 0.0),
		Vector3(map_width, 0.0, 0.0),
		Vector3(0.0, 0.0, map_height),
		Vector3(map_width, 0.0, map_height),
	]
	var low := MIN_CAMERA_HEIGHT
	var high := maxf(map_width, map_height) * 4.0
	for _attempt in range(22):
		var mid := (low + high) * 0.5
		if _map_corners_fit_viewport(mid, corners, map_width, map_height):
			high = mid
		else:
			low = mid
	return high * MAP_FIT_MARGIN


func _map_corners_fit_viewport(
	height: float,
	corners: Array,
	map_width: float,
	map_height: float
) -> bool:
	var saved_position := camera.position
	var saved_frustum_offset := camera.frustum_offset
	_frame_map_for_full_view(height, true)
	var viewport_size := get_viewport().get_visible_rect().size
	var screen_margin := 8.0
	var all_visible := true

	for corner: Vector3 in corners:
		var ground_corner: Vector3 = corner + Vector3(0.0, 0.5, 0.0)
		if camera.is_position_behind(ground_corner):
			all_visible = false
			break
		var screen_pos := camera.unproject_position(ground_corner)
		if (
			screen_pos.x < -screen_margin
			or screen_pos.y < -screen_margin
			or screen_pos.x > viewport_size.x + screen_margin
			or screen_pos.y > viewport_size.y + screen_margin
		):
			all_visible = false
			break

	camera.position = saved_position
	camera.frustum_offset = saved_frustum_offset
	return all_visible


func _clamp_camera_to_grid() -> void:
	var limits := _get_camera_pan_limits()
	camera.position.x = clampf(camera.position.x, limits["min_x"], limits["max_x"])
	camera.position.z = clampf(camera.position.z, limits["min_z"], limits["max_z"])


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
		toggle_bulldozer_mode()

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
		"rivers":
			return "河流"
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


func clear_building_selection() -> void:
	var building_info := get_node_or_null("BuildingInfoPanel")
	if building_info and building_info.has_method("clear_selection"):
		building_info.call("clear_selection")


func start_bulldozer_mode() -> void:
	if _is_bulldozer_mode():
		return
	clear_building_selection()
	if build_panel:
		if build_panel.has_method("close_panel"):
			build_panel.call("close_panel")
		else:
			build_panel.visible = false
	if building_placer and building_placer.is_placing:
		building_placer.cancel_placement()
	if bulldozer_tool and bulldozer_tool.has_method("enter_mode"):
		bulldozer_tool.call("enter_mode")
	UICursorManager.refresh_bulldozer_cursor(
		get_viewport(),
		_get_bulldozer_cursor_extra_controls()
	)
	if hud and hud.has_method("set_bulldozer_selected"):
		hud.call("set_bulldozer_selected", true)
	if hud and hud.has_method("clear_category_tool_selection"):
		hud.call("clear_category_tool_selection")
	if hud and hud.has_method("show_notification"):
		hud.call("show_notification", "推土机模式：点击建筑/道路，或拖拽框选多个目标后确认拆除。再次点击推土机或按 B 退出。", 4.0)


func stop_bulldozer_mode(show_notice: bool = true) -> void:
	if not _is_bulldozer_mode():
		if hud and hud.has_method("set_bulldozer_selected"):
			hud.call("set_bulldozer_selected", false)
		return
	if bulldozer_tool and bulldozer_tool.has_method("exit_mode"):
		bulldozer_tool.call("exit_mode")
	if hud and hud.has_method("set_bulldozer_selected"):
		hud.call("set_bulldozer_selected", false)
	if show_notice and hud and hud.has_method("show_notification"):
		hud.call("show_notification", "已退出推土机模式", 2.0)


func toggle_bulldozer_mode() -> void:
	if _is_bulldozer_mode():
		stop_bulldozer_mode()
	else:
		start_bulldozer_mode()


func _stop_bulldozer_mode(show_notice: bool) -> void:
	stop_bulldozer_mode(show_notice)


func _on_bulldozer_mode_changed(active: bool) -> void:
	if hud and hud.has_method("set_bulldozer_selected"):
		hud.call("set_bulldozer_selected", active)


func _on_bulldozer_requested() -> void:
	toggle_bulldozer_mode()


func _is_bulldozer_mode() -> bool:
	return bulldozer_tool != null and bool(bulldozer_tool.get("is_bulldozer_mode"))


func _get_bulldozer_cursor_extra_controls() -> Array:
	var extras: Array = []
	var building_info := get_node_or_null("BuildingInfoPanel") as Control
	if building_info:
		extras.append(building_info)
	if build_panel:
		extras.append(build_panel)
	return extras


func _initialize_camera_view() -> void:
	_update_camera_zoom_limits()
	camera.rotation_degrees = Vector3(camera_tilt, 0, 0)

	var pending_view_state := _get_pending_view_state_save_data()
	if not pending_view_state.is_empty():
		call_deferred("apply_view_state_save_data", pending_view_state)
		return

	var initial_height := 80.0
	camera.position.y = initial_height
	_update_bottom_ui_camera_offset()
	_frame_map_for_full_view(initial_height, false)


func _get_pending_view_state_save_data() -> Dictionary:
	return SaveSystem.get_pending_view_state()


func get_view_state_save_data() -> Dictionary:
	if camera == null:
		return {}

	return {
		"time_scale": GameManager.time_scale,
		"camera_position": {
			"x": camera.position.x,
			"y": camera.position.y,
			"z": camera.position.z,
		},
		"camera_yaw": camera.rotation_degrees.y,
	}


func apply_view_state_save_data(view_state: Dictionary) -> void:
	if view_state.is_empty() or camera == null:
		return

	if view_state.has("time_scale"):
		GameManager.set_time_scale(float(view_state.get("time_scale", GameManager.time_scale)))

	var camera_position: Variant = view_state.get("camera_position", {})
	if camera_position is Dictionary and not camera_position.is_empty():
		camera.position.x = float(camera_position.get("x", camera.position.x))
		camera.position.y = clampf(
			float(camera_position.get("y", camera.position.y)),
			min_height,
			max_height
		)
		camera.position.z = float(camera_position.get("z", camera.position.z))

	if view_state.has("camera_yaw"):
		camera.rotation_degrees = Vector3(
			camera_tilt,
			float(view_state.get("camera_yaw", camera.rotation_degrees.y)),
			0.0
		)

	_clamp_camera_to_grid()
	_update_bottom_ui_camera_offset()

	if hud and hud.has_method("sync_speed_from_manager"):
		hud.call("sync_speed_from_manager")
