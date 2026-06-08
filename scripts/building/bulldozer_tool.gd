class_name BulldozerTool
extends Node3D
## 推土机工具 - 处理点击/框选拆除建筑与道路的交互。

const DRAG_SELECT_THRESHOLD := 8.0
const CURSOR_SIZE := 32

@export var drag_fill_color := Color(1.0, 0.78, 0.18, 0.22)

var is_bulldozer_mode: bool = false
var pending_demolish_ids: Array[String] = []
var pending_demolish_names: Array[String] = []
var confirm_dialog: ConfirmationDialog = null

var _camera: Camera3D = null
var _drag_start: Vector2 = Vector2.ZERO
var _drag_current: Vector2 = Vector2.ZERO
var _is_dragging: bool = false
var _selection_layer: CanvasLayer = null
var _selection_rect: ColorRect = null
var _cursor_texture: ImageTexture = null


func _ready() -> void:
	_camera = get_viewport().get_camera_3d()
	_ensure_confirm_dialog()
	_ensure_selection_overlay()


func enter_mode() -> void:
	is_bulldozer_mode = true
	pending_demolish_ids.clear()
	pending_demolish_names.clear()
	_is_dragging = false
	_set_bulldozer_cursor()


func exit_mode() -> void:
	is_bulldozer_mode = false
	_is_dragging = false
	pending_demolish_ids.clear()
	pending_demolish_names.clear()
	_hide_selection_rect()
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)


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
	_ensure_confirm_dialog()
	if not confirm_dialog:
		_confirm_demolish_selection()
		return

	confirm_dialog.title = "确认拆除"
	confirm_dialog.ok_button_text = "拆除"
	confirm_dialog.cancel_button_text = "取消"
	confirm_dialog.dialog_text = _get_confirmation_text()
	if not confirm_dialog.confirmed.is_connected(_confirm_demolish_selection):
		confirm_dialog.confirmed.connect(_confirm_demolish_selection)

	if confirm_dialog.is_inside_tree():
		confirm_dialog.popup_centered()
	else:
		confirm_dialog.visible = true


func _confirm_demolish_selection() -> void:
	var ids_to_demolish := pending_demolish_ids.duplicate()
	pending_demolish_ids.clear()
	pending_demolish_names.clear()

	if confirm_dialog:
		confirm_dialog.hide()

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
	confirm_dialog = get_node_or_null("BulldozerConfirmDialog") as ConfirmationDialog
	if confirm_dialog:
		return
	confirm_dialog = ConfirmationDialog.new()
	confirm_dialog.name = "BulldozerConfirmDialog"
	add_child(confirm_dialog)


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


func _set_bulldozer_cursor() -> void:
	if not _cursor_texture:
		_cursor_texture = _create_bulldozer_cursor_texture()
	Input.set_custom_mouse_cursor(_cursor_texture, Input.CURSOR_ARROW, Vector2(4, 4))


func _create_bulldozer_cursor_texture() -> ImageTexture:
	var image := Image.create(CURSOR_SIZE, CURSOR_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))

	_draw_rect_on_image(image, Rect2i(7, 14, 17, 8), Color(0.95, 0.68, 0.12, 1.0))
	_draw_rect_on_image(image, Rect2i(10, 9, 8, 6), Color(0.95, 0.78, 0.2, 1.0))
	_draw_rect_on_image(image, Rect2i(5, 22, 20, 3), Color(0.12, 0.12, 0.12, 1.0))
	_draw_rect_on_image(image, Rect2i(23, 16, 5, 7), Color(0.8, 0.48, 0.08, 1.0))
	_draw_rect_on_image(image, Rect2i(8, 24, 4, 4), Color(0.03, 0.03, 0.03, 1.0))
	_draw_rect_on_image(image, Rect2i(18, 24, 4, 4), Color(0.03, 0.03, 0.03, 1.0))
	return ImageTexture.create_from_image(image)


func _draw_rect_on_image(image: Image, rect: Rect2i, color: Color) -> void:
	for x in range(rect.position.x, rect.position.x + rect.size.x):
		for y in range(rect.position.y, rect.position.y + rect.size.y):
			if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
				image.set_pixel(x, y, color)


func _refresh_camera() -> void:
	if _camera and is_instance_valid(_camera):
		return
	if is_inside_tree():
		_camera = get_viewport().get_camera_3d()


func _is_mouse_over_ui() -> bool:
	if not is_inside_tree():
		return false
	var viewport := get_viewport()
	return viewport and viewport.gui_get_hovered_control() != null
