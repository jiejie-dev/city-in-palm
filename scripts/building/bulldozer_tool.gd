class_name BulldozerTool
extends Node3D
## 推土机工具 - 处理点击/框选拆除建筑与道路的交互。

signal mode_changed(active: bool)

const DRAG_SELECT_THRESHOLD := 8.0

@export var drag_fill_color := Color(1.0, 0.78, 0.18, 0.22)

var is_bulldozer_mode: bool = false
var pending_demolish_ids: Array[String] = []
var pending_demolish_names: Array[String] = []
var confirm_dialog: UIConfirmModal = null

var _camera: Camera3D = null
var _drag_start: Vector2 = Vector2.ZERO
var _drag_current: Vector2 = Vector2.ZERO
var _is_dragging: bool = false
var _selection_layer: CanvasLayer = null
var _selection_rect: ColorRect = null


func _ready() -> void:
	_camera = get_viewport().get_camera_3d()
	_ensure_confirm_dialog()
	_ensure_selection_overlay()


func enter_mode() -> void:
	is_bulldozer_mode = true
	pending_demolish_ids.clear()
	pending_demolish_names.clear()
	_is_dragging = false
	UICursorManager.enter_bulldozer_mode(get_viewport(), _get_extra_interactive_ui_controls())
	mode_changed.emit(true)


func exit_mode(clear_pending: bool = true) -> void:
	if not is_bulldozer_mode:
		return
	is_bulldozer_mode = false
	_is_dragging = false
	if clear_pending:
		pending_demolish_ids.clear()
		pending_demolish_names.clear()
	_hide_selection_rect()
	UICursorManager.exit_bulldozer_mode()
	mode_changed.emit(false)


func handle_unhandled_input(event: InputEvent) -> bool:
	if not is_bulldozer_mode:
		return false

	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and (key_event.keycode == KEY_ESCAPE or key_event.keycode == KEY_B):
			exit_mode()
			return true

	if event is InputEventMouseButton:
		return _handle_mouse_button(event as InputEventMouseButton)

	if event is InputEventMouseMotion:
		return _handle_mouse_motion(event as InputEventMouseMotion)

	return false


func select_instances_for_demolition(instances: Array) -> void:
	pending_demolish_ids.clear()
	pending_demolish_names.clear()

	for value in instances:
		if not value is BuildingInstance:
			continue
		var instance := value as BuildingInstance
		if instance.id == "" or pending_demolish_ids.has(instance.id):
			continue
		pending_demolish_ids.append(instance.id)
		pending_demolish_names.append(_get_instance_display_name(instance))

	if pending_demolish_ids.is_empty():
		return

	_show_demolish_confirmation()


func select_instance_for_demolition(instance: BuildingInstance) -> void:
	select_instances_for_demolition([instance])


func _handle_mouse_button(event: InputEventMouseButton) -> bool:
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		exit_mode()
		return true

	if event.button_index != MOUSE_BUTTON_LEFT:
		return false

	if _is_mouse_over_ui():
		return false

	if event.pressed:
		_drag_start = event.position
		_drag_current = event.position
		_is_dragging = true
		_show_selection_rect(Rect2(_drag_start, Vector2.ZERO))
		return true

	if _is_dragging:
		_drag_current = event.position
		_finish_selection()
		return true

	return false


func _handle_mouse_motion(event: InputEventMouseMotion) -> bool:
	if not _is_dragging:
		return false

	_drag_current = event.position
	_show_selection_rect(_get_drag_rect())
	return true


func _finish_selection() -> void:
	var drag_rect := _get_drag_rect()
	_is_dragging = false
	_hide_selection_rect()

	if drag_rect.size.length() < DRAG_SELECT_THRESHOLD:
		var instance := _get_building_at_screen_position(_drag_current)
		if instance:
			select_instance_for_demolition(instance)
		return

	var selected := _get_buildings_in_screen_rect(drag_rect)
	select_instances_for_demolition(selected)


func _get_drag_rect() -> Rect2:
	var top_left := Vector2(
		minf(_drag_start.x, _drag_current.x),
		minf(_drag_start.y, _drag_current.y)
	)
	var bottom_right := Vector2(
		maxf(_drag_start.x, _drag_current.x),
		maxf(_drag_start.y, _drag_current.y)
	)
	return Rect2(top_left, bottom_right - top_left)


func _get_building_at_screen_position(screen_position: Vector2) -> BuildingInstance:
	_refresh_camera()
	if not _camera:
		return null

	var ray_origin := _camera.project_ray_origin(screen_position)
	var ray_direction := _camera.project_ray_normal(screen_position)
	var space_state := _camera.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_direction * 1000.0)
	var result := space_state.intersect_ray(query)
	if result.is_empty():
		return null

	return _get_building_from_collider(result.get("collider"))


func _get_buildings_in_screen_rect(screen_rect: Rect2) -> Array:
	_refresh_camera()
	var result: Array = []
	if not _camera:
		return result

	for instance in BuildingManager.get_all_buildings().values():
		if not instance is BuildingInstance:
			continue
		var config := BuildingDatabase.get_building_config(instance.config_id)
		if not config:
			continue
		var world_pos := GridManager.get_building_world_center(instance.position, config.size)
		if _camera.is_position_behind(world_pos):
			continue
		var screen_pos := _camera.unproject_position(world_pos)
		if screen_rect.has_point(screen_pos):
			result.append(instance)

	return result


func _get_building_from_collider(collider) -> BuildingInstance:
	if not collider is Node:
		return null

	var node := collider as Node
	while node:
		var node_name := str(node.name)
		if node_name.begins_with("Building_"):
			var building_id := node_name.trim_prefix("Building_")
			return BuildingManager.get_building(building_id)
		node = node.get_parent()

	return null


func _show_demolish_confirmation() -> void:
	exit_mode(false)
	_ensure_confirm_dialog()
	if not confirm_dialog:
		_confirm_demolish_selection()
		return

	if not confirm_dialog.confirmed.is_connected(_confirm_demolish_selection):
		confirm_dialog.confirmed.connect(_confirm_demolish_selection)
	if not confirm_dialog.canceled.is_connected(_cancel_demolish_selection):
		confirm_dialog.canceled.connect(_cancel_demolish_selection)

	confirm_dialog.open_confirm(
		"确认拆除",
		_get_confirmation_text(),
		"拆除",
		"取消",
		true
	)


func _cancel_demolish_selection() -> void:
	pending_demolish_ids.clear()
	pending_demolish_names.clear()
	if confirm_dialog:
		confirm_dialog.close_modal()


func _confirm_demolish_selection() -> void:
	var ids_to_demolish := pending_demolish_ids.duplicate()
	pending_demolish_ids.clear()
	pending_demolish_names.clear()

	if confirm_dialog:
		confirm_dialog.close_modal()

	for building_id in ids_to_demolish:
		BuildingManager.demolish_building(building_id)


func _get_confirmation_text() -> String:
	if pending_demolish_ids.size() == 1:
		var building_name := pending_demolish_names[0] if not pending_demolish_names.is_empty() else pending_demolish_ids[0]
		return "拆除 %s 将返还部分建造资源，是否继续？" % building_name

	return "将拆除 %d 个建筑或道路，返还部分建造资源，是否继续？" % pending_demolish_ids.size()


func _get_instance_display_name(instance: BuildingInstance) -> String:
	if not Engine.is_editor_hint():
		var config := BuildingDatabase.get_building_config(instance.config_id)
		if config:
			return config.building_name
	return instance.config_id if instance.config_id != "" else instance.id


func _ensure_confirm_dialog() -> void:
	if confirm_dialog:
		return
	confirm_dialog = get_node_or_null("BulldozerConfirmModal") as UIConfirmModal
	if confirm_dialog:
		return

	var game_scene := get_parent()
	var hud := game_scene.get_node_or_null("HUD") if game_scene else null
	if hud:
		confirm_dialog = UIConfirmDialog.create(hud, "BulldozerConfirmModal")


func _ensure_selection_overlay() -> void:
	if _selection_rect:
		return

	_selection_layer = CanvasLayer.new()
	_selection_layer.name = "BulldozerSelectionLayer"
	add_child(_selection_layer)

	_selection_rect = ColorRect.new()
	_selection_rect.name = "BulldozerSelectionRect"
	_selection_rect.color = drag_fill_color
	_selection_rect.visible = false
	_selection_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selection_layer.add_child(_selection_rect)


func _show_selection_rect(rect: Rect2) -> void:
	_ensure_selection_overlay()
	if not _selection_rect:
		return
	_selection_rect.position = rect.position
	_selection_rect.size = rect.size
	_selection_rect.visible = true


func _hide_selection_rect() -> void:
	if _selection_rect:
		_selection_rect.visible = false


func _refresh_camera() -> void:
	if _camera and is_instance_valid(_camera):
		return
	if is_inside_tree():
		_camera = get_viewport().get_camera_3d()


func _is_mouse_over_ui() -> bool:
	if not is_inside_tree():
		return false
	return UICursorManager.is_global_point_over_interactive_ui(
		get_viewport(),
		get_viewport().get_mouse_position(),
		_get_extra_interactive_ui_controls()
	)


func _get_extra_interactive_ui_controls() -> Array:
	var extras: Array = []
	var game_scene := get_parent()
	if game_scene == null:
		return extras
	var building_info := game_scene.get_node_or_null("BuildingInfoPanel") as Control
	if building_info:
		extras.append(building_info)
	var build_panel := game_scene.get_node_or_null("BuildPanel") as Control
	if build_panel:
		extras.append(build_panel)
	return extras
