class_name BuildingPlacer
extends Node3D
## 建筑放置器 - 处理建筑放置的交互逻辑

const ModelMaterialHelperScript = preload("res://scripts/visual/model_material_helper.gd")
const BuildingHoverHighlighterScript = preload("res://scripts/visual/building_hover_highlighter.gd")
const BuildingFootprintPadHighlighterScript = preload(
	"res://scripts/visual/building_footprint_pad_highlighter.gd"
)
const BUILDING_HOVER_TOOLTIP_SCENE := preload("res://resources/ui/components/ui_building_hover_tooltip.tscn")

# 放置设置
@export var valid_material: Material
@export var invalid_material: Material

# 当前状态
var is_placing: bool = false
var current_config_id: String = ""
var current_config: BuildingData = null
var preview_object: Node3D = null
var current_grid_position: Vector2i = Vector2i.ZERO
var can_place: bool = false
var current_placement_reason: String = ""
var current_placement_report: Dictionary = {}
var recommended_grid_position: Vector2i = Vector2i(-1, -1)
var recommended_placement_report: Dictionary = {}
var is_defining_road_path: bool = false
var road_start_position: Vector2i = Vector2i(-1, -1)
var current_road_path: Array = []

# 引用
var _camera: Camera3D
var _footprint_feedback_root: Node3D = null
var _recommended_feedback_root: Node3D = null
var _road_preview_root: Node3D = null
var _last_footprint_key: String = ""
var _last_recommended_key: String = ""
var _last_road_preview_key: String = ""
var _last_feedback_key: String = ""
var _hovered_building_id: String = ""
var _selected_building_id: String = ""
var _hover_tooltip: UIBuildingHoverTooltip = null


func _ready() -> void:
	_camera = get_viewport().get_camera_3d()
	EventSystem.subscribe(GameEvents.BUILDING_REMOVED, _on_building_removed)
	EventSystem.subscribe(GameEvents.BUILDING_SELECTED, _on_building_selected)
	EventSystem.subscribe(GameEvents.BUILDING_SELECTION_CLEARED, _on_building_selection_cleared)
	EventSystem.subscribe(GameEvents.GAME_STARTED, _on_game_started)
	EventSystem.subscribe(GameEvents.GAME_LOADED, _on_game_loaded)
	EventSystem.subscribe(GameEvents.PRODUCTION_STATUS_CHANGED, _on_production_status_changed)
	if BuildingManager.get_building_count() > 0:
		rebuild_building_objects()
	print("[BuildingPlacer] Ready, camera: %s" % ("OK" if _camera else "NULL"))


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.BUILDING_REMOVED, _on_building_removed)
	EventSystem.unsubscribe(GameEvents.BUILDING_SELECTED, _on_building_selected)
	EventSystem.unsubscribe(GameEvents.BUILDING_SELECTION_CLEARED, _on_building_selection_cleared)
	EventSystem.unsubscribe(GameEvents.GAME_STARTED, _on_game_started)
	EventSystem.unsubscribe(GameEvents.GAME_LOADED, _on_game_loaded)
	EventSystem.unsubscribe(GameEvents.PRODUCTION_STATUS_CHANGED, _on_production_status_changed)


var _left_was_pressed: bool = false
var _enter_was_pressed: bool = false
var _skip_next_click: bool = false

func _process(_delta: float) -> void:
	if is_placing:
		_clear_building_hover()
		_update_preview_position()

		var mouse_over_ui := _is_pointer_over_game_ui()
		var left_pressed := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		var just_clicked := left_pressed and not _left_was_pressed
		var enter_pressed := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER)
		var just_enter := enter_pressed and not _enter_was_pressed
		var should_confirm := (just_clicked or just_enter) and not mouse_over_ui and not _skip_next_click

		if should_confirm:
			if _is_current_config_road():
				_handle_road_click()
			elif can_place:
				_place_building()
			else:
				_publish_build_failed(_get_current_failure_reason())
				print("[BuildingPlacer] Click detected but can_place=false at %s" % current_grid_position)

		if _skip_next_click:
			_skip_next_click = false

		_left_was_pressed = left_pressed
		_enter_was_pressed = enter_pressed

		if Input.is_action_just_pressed("cancel"):
			cancel_placement()
		return

	_update_building_hover()


## 开始放置建筑
func start_placement(config_id: String) -> void:
	var config := BuildingDatabase.get_building_config(config_id)
	if not config:
		push_error("[BuildingPlacer] Building config not found: %s" % config_id)
		return

	current_config_id = config_id
	current_config = config
	is_placing = true
	is_defining_road_path = false
	road_start_position = Vector2i(-1, -1)
	current_road_path = []
	_skip_next_click = true
	_left_was_pressed = true

	# 创建预览对象
	_create_preview_object()
	if not _is_current_config_road() and preview_object == null:
		push_error("[BuildingPlacer] Preview creation failed for: %s" % config_id)
		cancel_placement()
		return
	if not _is_current_config_road():
		_update_recommended_placement()
	current_placement_reason = "选择道路起点" if _is_current_config_road() else "选择位置放置 %s" % config.building_name
	_publish_placement_feedback(get_current_placement_feedback())

	print("[BuildingPlacer] Started placing: %s" % config.building_name)


## 取消放置
func cancel_placement() -> void:
	is_placing = false
	current_config_id = ""
	current_config = null
	current_placement_reason = ""
	current_placement_report = {}
	recommended_grid_position = Vector2i(-1, -1)
	recommended_placement_report = {}
	is_defining_road_path = false
	road_start_position = Vector2i(-1, -1)
	current_road_path = []

	# 销毁预览对象
	if preview_object:
		preview_object.queue_free()
		preview_object = null
	_clear_footprint_feedback()
	_clear_recommended_footprint_feedback()
	_clear_road_path_preview()
	_publish_placement_feedback({"is_placing": false})

	print("[BuildingPlacer] Placement cancelled")


## 创建预览对象
func _create_preview_object() -> void:
	if preview_object:
		preview_object.queue_free()
		preview_object = null

	if _is_current_config_road():
		_clear_road_path_preview()
		return

	if current_config.prefab:
		preview_object = current_config.prefab.instantiate()
	else:
		preview_object = _instantiate_building_visual(current_config, current_grid_position)
		if preview_object == null:
			preview_object = _create_procedural_building(current_config)

	if preview_object == null:
		push_error("[BuildingPlacer] Failed to create preview for: %s" % current_config_id)
		return

	preview_object.name = "BuildingPreview"
	add_child(preview_object)

	# 禁用预览碰撞体，避免它挡住地形射线
	_set_collision_enabled(preview_object, false)

	# 设置为半透明
	_set_preview_material(valid_material)


## 更新预览位置
func _update_preview_position() -> void:
	_camera = get_viewport().get_camera_3d()
	if not _camera:
		push_warning("[BuildingPlacer] Camera is null!")
		return

	var viewport := _camera.get_viewport()
	var mouse_pos := viewport.get_mouse_position()
	var ground_point := _screen_to_ground_point(mouse_pos)

	if ground_point == Vector3.INF:
		can_place = false
		current_placement_reason = "将鼠标移到地图上"
		current_placement_report = get_current_placement_feedback()
		if preview_object:
			preview_object.visible = false
		_clear_footprint_feedback()
		_clear_road_path_preview()
		_publish_placement_feedback(current_placement_report)
		return

	# 使用 y=0 地面平面求交，避免射线先命中附近建筑碰撞体导致预览偏移
	current_grid_position = GridManager.world_to_grid(ground_point)

	# 对齐到网格中心
	var world_pos := GridManager.get_building_world_center(current_grid_position, current_config.size)

	if _is_current_config_road():
		_update_road_preview_report()
		return

	if BuildingVisualFactory.has_generated_model(current_config):
		if preview_object:
			BuildingVisualFactory.apply_world_footprint_position(
				preview_object,
				world_pos,
				current_grid_position,
				current_config.size
			)
	elif preview_object:
		preview_object.position = world_pos
	if preview_object:
		preview_object.visible = true

	# 检查是否可以放置
	var placement_report := BuildingManager.get_build_placement_report(current_config_id, current_grid_position)
	can_place = placement_report.get("can_place", false)
	current_placement_reason = placement_report.get("reason", "")
	current_placement_report = placement_report
	current_placement_report["is_placing"] = true
	current_placement_report["grid_position"] = current_grid_position
	_add_recommendation_to_feedback(current_placement_report)

	# 更新预览材质
	_set_preview_material(valid_material if can_place else invalid_material)
	_update_footprint_feedback(current_placement_report)
	_publish_placement_feedback(current_placement_report)


func _screen_to_ground_point(screen_pos: Vector2) -> Vector3:
	if not _camera:
		return Vector3.INF

	var ray_origin := _camera.project_ray_origin(screen_pos)
	var ray_direction := _camera.project_ray_normal(screen_pos)
	if absf(ray_direction.y) < 0.0001:
		return Vector3.INF

	var intersection_t := -ray_origin.y / ray_direction.y
	if intersection_t < 0.0:
		return Vector3.INF

	return ray_origin + ray_direction * intersection_t


## 设置预览材质
func _set_preview_material(material: Material) -> void:
	if not material or not preview_object or current_config == null:
		return

	if BuildingVisualFactory.has_generated_model(current_config):
		var alpha := 0.62 if material == valid_material else 0.38
		ModelMaterialHelperScript.set_alpha_recursive(preview_object, alpha)
		return

	if preview_object is MeshInstance3D:
		preview_object.material_override = material
	else:
		for child in preview_object.get_children():
			if child is MeshInstance3D:
				child.material_override = material


func _update_road_preview_report() -> void:
	var start_pos := road_start_position if is_defining_road_path else current_grid_position
	var placement_report: Dictionary = BuildingManager.call(
		"get_road_path_placement_report",
		current_config_id,
		start_pos,
		current_grid_position
	)
	current_road_path = placement_report.get("tiles", [])
	can_place = (
		bool(placement_report.get("can_place", false))
		if is_defining_road_path
		else bool(placement_report.get("can_anchor", false))
	)
	current_placement_reason = placement_report.get("reason", "")
	if not is_defining_road_path and can_place:
		current_placement_reason = "选择道路起点"
	elif is_defining_road_path and current_placement_reason == "":
		current_placement_reason = "选择道路终点"

	current_placement_report = placement_report
	current_placement_report["can_place"] = can_place
	current_placement_report["is_placing"] = true
	current_placement_report["grid_position"] = current_grid_position
	current_placement_report["road_start_position"] = road_start_position
	current_placement_report["road_path_tiles"] = current_road_path

	_update_road_path_preview(current_placement_report)
	_publish_placement_feedback(current_placement_report)


func _handle_road_click() -> void:
	if not is_defining_road_path:
		if bool(current_placement_report.get("can_anchor", false)) or can_place:
			is_defining_road_path = true
			road_start_position = current_grid_position
			current_placement_reason = "选择道路终点"
			current_placement_report["road_start_position"] = road_start_position
			current_placement_report["reason"] = current_placement_reason
			_publish_placement_feedback(current_placement_report)
			return

		_publish_build_failed(_get_current_failure_reason())
		return

	if can_place:
		_place_road_path()
	else:
		_publish_build_failed(_get_current_failure_reason())


func _place_road_path() -> void:
	var instances: Array = BuildingManager.call(
		"start_road_path",
		current_config_id,
		road_start_position,
		current_grid_position
	)

	if instances.is_empty():
		_publish_build_failed(_get_current_failure_reason())
		return

	for instance in instances:
		if instance is BuildingInstance:
			_spawn_building_object(instance)

	print("[BuildingPlacer] Road path placed: %s -> %s (%d tiles)" % [
		road_start_position,
		current_grid_position,
		instances.size(),
	])

	if Input.is_key_pressed(KEY_SHIFT):
		road_start_position = current_grid_position
		is_defining_road_path = true
		current_placement_reason = "选择道路终点"
		_clear_footprint_feedback()
		_clear_road_path_preview()
		return

	_finish_placement()


func _finish_placement() -> void:
	is_placing = false
	current_config_id = ""
	current_config = null
	current_placement_reason = ""
	current_placement_report = {}
	recommended_grid_position = Vector2i(-1, -1)
	recommended_placement_report = {}
	is_defining_road_path = false
	road_start_position = Vector2i(-1, -1)
	current_road_path = []
	if preview_object:
		preview_object.queue_free()
		preview_object = null
	_clear_footprint_feedback()
	_clear_recommended_footprint_feedback()
	_clear_road_path_preview()
	_publish_placement_feedback({"is_placing": false})


func get_current_placement_feedback() -> Dictionary:
	var feedback := {
		"is_placing": is_placing,
		"grid_position": current_grid_position,
		"can_place": can_place,
		"reason": current_placement_reason,
		"config_id": current_config_id,
		"building_name": current_config.building_name if current_config else current_config_id,
	}
	if _is_current_config_road():
		feedback["is_defining_road_path"] = is_defining_road_path
		feedback["road_start_position"] = road_start_position
		feedback["road_path_tiles"] = current_road_path
	_add_recommendation_to_feedback(feedback)
	return feedback


func _add_recommendation_to_feedback(feedback: Dictionary) -> void:
	if recommended_placement_report.is_empty():
		return
	feedback["recommended_grid_position"] = recommended_grid_position
	feedback["recommended_tiles"] = recommended_placement_report.get("tiles", [])
	feedback["recommended_reason"] = recommended_placement_report.get("reason", "")


func _update_recommended_placement() -> void:
	_clear_recommended_footprint_feedback()
	recommended_grid_position = Vector2i(-1, -1)
	recommended_placement_report = {}
	if current_config_id == "":
		return

	var preferred_pos := Vector2i(GridManager.grid_width / 2, GridManager.grid_height / 2)
	var report: Dictionary = BuildingManager.find_recommended_build_position(
		current_config_id,
		preferred_pos,
		12
	)
	if not bool(report.get("can_place", false)):
		return

	recommended_placement_report = report
	recommended_grid_position = report.get("recommended_position", preferred_pos)
	_update_recommended_footprint_feedback(report)


func _update_footprint_feedback(report: Dictionary) -> void:
	var tiles: Array = report.get("tiles", [])
	var blocked_tiles: Array = report.get("blocked_tiles", [])
	var key := _get_footprint_key(report)
	if key == _last_footprint_key:
		return

	_clear_footprint_feedback()
	_last_footprint_key = key

	if tiles.is_empty():
		return

	_footprint_feedback_root = Node3D.new()
	_footprint_feedback_root.name = "FootprintFeedback"
	add_child(_footprint_feedback_root)

	var all_valid := bool(report.get("can_place", false))
	for tile_index in range(tiles.size()):
		var tile_pos := _normalize_grid_position(tiles[tile_index])
		var blocked := (not all_valid) and (blocked_tiles.is_empty() or blocked_tiles.has(tile_pos))
		_footprint_feedback_root.add_child(_create_footprint_tile(tile_pos, not blocked))


func _update_recommended_footprint_feedback(report: Dictionary) -> void:
	var tiles: Array = report.get("tiles", [])
	var key := _get_recommended_footprint_key(report)
	if key == _last_recommended_key:
		return

	_clear_recommended_footprint_feedback()
	_last_recommended_key = key

	if tiles.is_empty():
		return

	_recommended_feedback_root = Node3D.new()
	_recommended_feedback_root.name = "RecommendedFootprintFeedback"
	add_child(_recommended_feedback_root)

	for tile_pos in tiles:
		_recommended_feedback_root.add_child(_create_recommended_footprint_tile(_normalize_grid_position(tile_pos)))


func _clear_footprint_feedback() -> void:
	_last_footprint_key = ""
	if _footprint_feedback_root and is_instance_valid(_footprint_feedback_root):
		remove_child(_footprint_feedback_root)
		_footprint_feedback_root.queue_free()
	_footprint_feedback_root = null


func _clear_recommended_footprint_feedback() -> void:
	_last_recommended_key = ""
	if _recommended_feedback_root and is_instance_valid(_recommended_feedback_root):
		remove_child(_recommended_feedback_root)
		_recommended_feedback_root.queue_free()
	_recommended_feedback_root = null


func _update_road_path_preview(report: Dictionary) -> void:
	var tiles: Array = report.get("tiles", [])
	var key := _get_road_preview_key(report)
	if key == _last_road_preview_key:
		return

	_clear_road_path_preview()
	_last_road_preview_key = key

	if tiles.is_empty() or current_config == null:
		return

	_road_preview_root = Node3D.new()
	_road_preview_root.name = "RoadPathPreview"
	add_child(_road_preview_root)

	var path_valid := bool(report.get("can_place", false)) if is_defining_road_path else bool(report.get("can_anchor", false))
	var blocked_tiles: Array = report.get("blocked_tiles", [])
	for tile_pos in tiles:
		var grid_pos := _normalize_grid_position(tile_pos)
		var tile_valid := path_valid and not _is_road_preview_tile_blocked(blocked_tiles, grid_pos)
		var road := RoadVisualFactory.create_road_node(current_config_id, grid_pos)
		var world_center := GridManager.get_building_world_center(grid_pos, current_config.size)
		road.position = Vector3(world_center.x, 0.0, world_center.z)
		_apply_road_preview_style(road, tile_valid)
		_road_preview_root.add_child(road)


func _clear_road_path_preview() -> void:
	_last_road_preview_key = ""
	if _road_preview_root and is_instance_valid(_road_preview_root):
		remove_child(_road_preview_root)
		_road_preview_root.queue_free()
	_road_preview_root = null


func _get_road_preview_key(report: Dictionary) -> String:
	var parts: Array[String] = [
		str(report.get("can_place", false)),
		str(report.get("can_anchor", false)),
		str(is_defining_road_path),
		str(report.get("road_start_position", Vector2i(-1, -1))),
	]
	for tile_pos in report.get("tiles", []):
		parts.append(str(tile_pos))
	for tile_pos in report.get("blocked_tiles", []):
		parts.append("b:" + str(tile_pos))
	return ";".join(parts)


func _is_road_preview_tile_blocked(blocked_tiles: Array, grid_pos: Vector2i) -> bool:
	for tile_pos in blocked_tiles:
		if _normalize_grid_position(tile_pos) == grid_pos:
			return true
	return false


func _apply_road_preview_style(road: Node3D, valid: bool) -> void:
	var alpha := 0.72 if valid else 0.42
	_set_road_node_preview_appearance(road, alpha, not valid)


func _set_road_node_preview_appearance(node: Node, alpha: float, invalid: bool) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		var material := mesh_instance.material_override
		if material is StandardMaterial3D:
			var preview_mat := (material as StandardMaterial3D).duplicate()
			preview_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			preview_mat.albedo_color.a = alpha
			if invalid:
				preview_mat.albedo_color = preview_mat.albedo_color.lerp(Color(0.85, 0.2, 0.15), 0.35)
			mesh_instance.material_override = preview_mat
	for child in node.get_children():
		if child is CollisionObject3D:
			continue
		_set_road_node_preview_appearance(child, alpha, invalid)


func _create_footprint_tile(grid_pos: Vector2i, valid: bool) -> MeshInstance3D:
	var tile := MeshInstance3D.new()
	tile.name = "FootprintTile_%d_%d" % [grid_pos.x, grid_pos.y]

	var mesh := BoxMesh.new()
	mesh.size = Vector3(Constants.CELL_SIZE * 0.92, 0.05, Constants.CELL_SIZE * 0.92)
	tile.mesh = mesh
	tile.material_override = _create_footprint_material(
		Color(0.2, 0.95, 0.45, 0.35) if valid else Color(1.0, 0.18, 0.12, 0.45)
	)

	var world_pos := Vector3(
		grid_pos.x * Constants.CELL_SIZE,
		0.0,
		grid_pos.y * Constants.CELL_SIZE
	)
	tile.position = Vector3(
		world_pos.x + Constants.CELL_SIZE / 2.0,
		0.08,
		world_pos.z + Constants.CELL_SIZE / 2.0
	)
	return tile


func _create_recommended_footprint_tile(grid_pos: Vector2i) -> MeshInstance3D:
	var tile := MeshInstance3D.new()
	tile.name = "RecommendedFootprintTile_%d_%d" % [grid_pos.x, grid_pos.y]

	var mesh := BoxMesh.new()
	mesh.size = Vector3(Constants.CELL_SIZE * 0.84, 0.06, Constants.CELL_SIZE * 0.84)
	tile.mesh = mesh
	tile.material_override = _create_footprint_material(Color(1.0, 0.78, 0.18, 0.42))

	var world_pos := Vector3(
		grid_pos.x * Constants.CELL_SIZE,
		0.0,
		grid_pos.y * Constants.CELL_SIZE
	)
	tile.position = Vector3(
		world_pos.x + Constants.CELL_SIZE / 2.0,
		0.13,
		world_pos.z + Constants.CELL_SIZE / 2.0
	)
	return tile


func _normalize_grid_position(value) -> Vector2i:
	if value is Vector2i:
		return value
	if value is Vector2:
		return Vector2i(roundi(value.x), roundi(value.y))
	return Vector2i.ZERO


func _create_footprint_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _get_footprint_key(report: Dictionary) -> String:
	var parts: Array[String] = [
		str(report.get("can_place", false)),
		report.get("reason", ""),
	]
	for tile_pos in report.get("tiles", []):
		parts.append(str(tile_pos))
	parts.append("|")
	for tile_pos in report.get("blocked_tiles", []):
		parts.append(str(tile_pos))
	return ";".join(parts)


func _get_recommended_footprint_key(report: Dictionary) -> String:
	var parts: Array[String] = [str(report.get("recommended_position", Vector2i(-1, -1)))]
	for tile_pos in report.get("tiles", []):
		parts.append(str(tile_pos))
	return ";".join(parts)


func _is_current_config_road() -> bool:
	return current_config_id != "" and BuildingManager.has_method("is_road_config_id") and BuildingManager.call("is_road_config_id", current_config_id)


func _publish_placement_feedback(report: Dictionary) -> void:
	var key := "%s|%s|%s|%s|%s" % [
		str(report.get("is_placing", false)),
		str(report.get("grid_position", Vector2i.ZERO)),
		str(report.get("can_place", false)),
		report.get("reason", ""),
		report.get("building_name", "") + str(report.get("recommended_grid_position", Vector2i(-1, -1))) + str(report.get("road_start_position", Vector2i(-1, -1))) + str(report.get("road_path_tiles", [])),
	]
	if key == _last_feedback_key:
		return

	_last_feedback_key = key
	EventSystem.publish(GameEvents.BUILDING_PLACEMENT_FEEDBACK, report)


func _publish_build_failed(reason: String) -> void:
	EventSystem.publish(GameEvents.BUILDING_BUILD_FAILED, {
		"config_id": current_config_id,
		"building_name": current_config.building_name if current_config else current_config_id,
		"reason": reason,
	})


func _get_current_failure_reason() -> String:
	if current_placement_reason != "":
		return current_placement_reason
	if current_config:
		return BuildingManager.get_build_rejection_reason(current_config_id, current_grid_position)
	return "无法建造"


## 放置建筑
func _place_building() -> void:
	var instance := BuildingManager.start_building(current_config_id, current_grid_position)

	if instance:
		print("[BuildingPlacer] Building placed: %s at %s" % [current_config_id, current_grid_position])

		# 销毁预览对象
		if preview_object:
			preview_object.queue_free()
			preview_object = null

		# 实例化实际建筑对象
		_spawn_building_object(instance)

		# 继续放置（如果按住Shift）
		if not Input.is_key_pressed(KEY_SHIFT):
			_finish_placement()
	else:
		_publish_build_failed(BuildingManager.get_build_rejection_reason(current_config_id, current_grid_position))


## 生成建筑对象
func _spawn_building_object(instance: BuildingInstance) -> void:
	var config := BuildingDatabase.get_building_config(instance.config_id)
	if not config:
		return

	# 计算世界位置
	var world_pos := GridManager.get_building_world_center(instance.position, config.size)

	var building_obj: Node3D

	if config.prefab:
		building_obj = config.prefab.instantiate()
	else:
		building_obj = _instantiate_building_visual(config, instance.position)

	if building_obj == null:
		building_obj = _create_procedural_building(config)

	building_obj.name = "Building_%s" % instance.id
	if BuildingVisualFactory.has_generated_model(config) and not BuildingManager.is_road_config_id(config.id):
		BuildingVisualFactory.apply_world_footprint_position(building_obj, world_pos, instance.position, config.size)
	else:
		building_obj.position = world_pos
	add_child(building_obj)
	_connect_building_selection(building_obj, instance)

	# 添加建筑组件
	var building_component := BuildingObject.new()
	building_component.initialize(instance)
	building_obj.add_child(building_component)

	# 如果正在建造中，设置半透明（GLB 保留原材质，仅调整 alpha）
	if instance.is_under_construction:
		ModelMaterialHelperScript.set_alpha_recursive(building_obj, 0.5)


## 从建筑管理器重建场景中的建筑对象
func rebuild_building_objects() -> void:
	clear_building_objects()

	for instance in BuildingManager.get_all_buildings().values():
		if instance is BuildingInstance:
			_spawn_building_object(instance)


## 清空场景中的建筑对象
func clear_building_objects() -> void:
	_clear_building_hover()
	_on_building_selection_cleared()
	for child in get_children():
		if str(child.name).begins_with("Building_"):
			remove_child(child)
			child.queue_free()


func _on_game_started(_data = null) -> void:
	clear_building_objects()


func _on_game_loaded(_data = null) -> void:
	rebuild_building_objects()


func _on_building_removed(instance) -> void:
	if not instance is BuildingInstance:
		return
	if instance.id == _selected_building_id:
		_clear_selected_building_visual()
		_selected_building_id = ""
	var building_node := get_node_or_null("Building_%s" % instance.id)
	if building_node:
		remove_child(building_node)
		building_node.queue_free()


func _on_building_selected(instance) -> void:
	if not instance is BuildingInstance:
		return
	if instance.id == _selected_building_id:
		return
	_clear_selected_building_visual()
	_selected_building_id = instance.id
	var building_root := get_node_or_null("Building_%s" % _selected_building_id) as Node3D
	if building_root:
		BuildingFootprintPadHighlighterScript.set_selected(building_root, true)


func _on_building_selection_cleared(_data = null) -> void:
	_clear_selected_building_visual()
	_selected_building_id = ""


func _clear_selected_building_visual() -> void:
	if _selected_building_id.is_empty():
		return
	var building_root := get_node_or_null("Building_%s" % _selected_building_id) as Node3D
	if building_root:
		BuildingFootprintPadHighlighterScript.clear_selected(building_root)


func _connect_building_selection(node: Node, instance: BuildingInstance) -> void:
	if node is CollisionObject3D:
		var collision_object := node as CollisionObject3D
		collision_object.input_ray_pickable = true
		collision_object.input_event.connect(_on_building_input_event.bind(instance))

	for child in node.get_children():
		_connect_building_selection(child, instance)


func _on_building_input_event(
	_camera_node: Node,
	event: InputEvent,
	_position: Vector3,
	_normal: Vector3,
	_shape_idx: int,
	instance: BuildingInstance
) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if _is_bulldozer_mode_active():
				return
			EventSystem.publish(GameEvents.BUILDING_SELECTED, instance)


func _is_bulldozer_mode_active() -> bool:
	var bulldozer_tool := get_node_or_null("../BulldozerTool")
	return bulldozer_tool != null and bool(bulldozer_tool.get("is_bulldozer_mode"))


func _update_building_hover() -> void:
	if _is_bulldozer_mode_active():
		_clear_building_hover()
		return

	var viewport := get_viewport()
	if viewport == null or _is_pointer_over_game_ui():
		_clear_building_hover()
		return

	var instance := _pick_building_instance_at_screen(viewport.get_mouse_position())
	var building_id := instance.id if instance else ""
	if building_id == _hovered_building_id:
		_refresh_building_hover_tooltip(instance)
		return

	if not _hovered_building_id.is_empty():
		var previous := get_node_or_null("Building_%s" % _hovered_building_id) as Node3D
		if previous:
			BuildingHoverHighlighterScript.clear_hover(previous)

	_hovered_building_id = building_id
	if building_id.is_empty():
		_clear_building_hover_tooltip()
		return

	var building_root := get_node_or_null("Building_%s" % building_id) as Node3D
	if building_root:
		BuildingHoverHighlighterScript.set_hover(building_root, true)
	_refresh_building_hover_tooltip(instance)


func _clear_building_hover() -> void:
	if _hovered_building_id.is_empty():
		_clear_building_hover_tooltip()
		return

	var building_root := get_node_or_null("Building_%s" % _hovered_building_id) as Node3D
	if building_root:
		BuildingHoverHighlighterScript.clear_hover(building_root)
	_hovered_building_id = ""
	_clear_building_hover_tooltip()


func _ensure_building_hover_tooltip() -> UIBuildingHoverTooltip:
	if _hover_tooltip:
		return _hover_tooltip

	var hud := get_node_or_null("../HUD")
	if hud == null:
		return null

	_hover_tooltip = BUILDING_HOVER_TOOLTIP_SCENE.instantiate() as UIBuildingHoverTooltip
	hud.add_child(_hover_tooltip)
	return _hover_tooltip


func _refresh_building_hover_tooltip(instance: BuildingInstance) -> void:
	var tooltip := _ensure_building_hover_tooltip()
	if tooltip == null:
		return

	if instance == null:
		tooltip.hide_tooltip()
		return

	tooltip.show_for_instance(instance, get_viewport().get_mouse_position())


func _clear_building_hover_tooltip() -> void:
	if _hover_tooltip:
		_hover_tooltip.hide_tooltip()


func _is_pointer_over_game_ui() -> bool:
	var viewport := get_viewport()
	if viewport == null:
		return false
	if viewport.gui_get_hovered_control() != null:
		return true

	var mouse_pos := viewport.get_mouse_position()
	var hud := get_node_or_null("../HUD") as Control
	if hud and hud.has_method("is_global_point_over_interactive_cursor_ui"):
		if hud.call("is_global_point_over_interactive_cursor_ui", mouse_pos):
			return true

	for panel_path in ["../BuildPanel", "../BuildingInfoPanel"]:
		var panel := get_node_or_null(panel_path) as Control
		if panel and panel.visible and panel.get_global_rect().has_point(mouse_pos):
			return true
	return false


func _on_production_status_changed(data) -> void:
	if _hovered_building_id.is_empty() or not data is Dictionary:
		return
	if data.get("building_id", "") != _hovered_building_id:
		return
	_refresh_building_hover_tooltip(BuildingManager.get_building(_hovered_building_id))


func _pick_building_instance_at_screen(screen_pos: Vector2) -> BuildingInstance:
	if _camera == null:
		_camera = get_viewport().get_camera_3d()
	if _camera == null:
		return null

	var origin := _camera.project_ray_origin(screen_pos)
	var direction := _camera.project_ray_normal(screen_pos)
	var space_state := get_world_3d().direct_space_state
	if space_state == null:
		return null

	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 10000.0)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := space_state.intersect_ray(query)
	if hit.is_empty():
		return null

	var collider: Node = hit.get("collider") as Node
	if collider == null:
		return null
	return _find_building_instance_from_collider(collider)


func _find_building_instance_from_collider(node: Node) -> BuildingInstance:
	var current := node
	while current:
		if str(current.name).begins_with("Building_"):
			var building_id := str(current.name).trim_prefix("Building_")
			return BuildingManager.get_building(building_id)
		current = current.get_parent()
	return null


func _set_collision_enabled(node: Node, enabled: bool) -> void:
	if node is CollisionObject3D:
		(node as CollisionObject3D).input_ray_pickable = enabled
	if node is CollisionShape3D:
		(node as CollisionShape3D).disabled = not enabled

	for child in node.get_children():
		_set_collision_enabled(child, enabled)


## 创建程序化建筑模型
func _instantiate_building_visual(config: BuildingData, grid_pos: Vector2i) -> Node3D:
	return BuildingVisualFactory.create_building_node(config, grid_pos)


func _create_procedural_building(config: BuildingData) -> Node3D:
	var root := Node3D.new()
	var size_value: int = config.size + 1
	var cell_size: float = Constants.CELL_SIZE

	# 建筑主体
	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	var height: float = _get_building_height(config)
	box_mesh.size = Vector3(
		size_value * cell_size * 0.85,
		height,
		size_value * cell_size * 0.85
	)
	mesh_instance.mesh = box_mesh
	mesh_instance.position.y = height / 2.0

	# 设置材质颜色
	var material := StandardMaterial3D.new()
	material.albedo_color = _get_building_color(config)
	mesh_instance.material_override = material

	root.add_child(mesh_instance)

	# 碰撞体（用于点击检测）
	var static_body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_mesh.size
	collision.shape = shape
	static_body.add_child(collision)
	static_body.position.y = height / 2.0
	root.add_child(static_body)

	return root


## 获取建筑颜色
func _get_building_color(config: BuildingData) -> Color:
	match config.category:
		Constants.BuildingCategory.ROAD:
			return Color(0.35, 0.35, 0.4)   # 深灰
		Constants.BuildingCategory.TRANSPORTATION:
			return Color(0.25, 0.35, 0.5)   # 交通蓝灰
		Constants.BuildingCategory.RESIDENTIAL:
			return Color(0.85, 0.75, 0.55)  # 暖黄色
		Constants.BuildingCategory.COMMERCIAL:
			return Color(0.4, 0.55, 0.8)    # 蓝色
		Constants.BuildingCategory.INDUSTRIAL:
			return Color(0.5, 0.5, 0.5)     # 灰色
		Constants.BuildingCategory.AGRICULTURE:
			return Color(0.45, 0.65, 0.35)  # 农业绿
		Constants.BuildingCategory.HEALTHCARE:
			return Color(0.85, 0.85, 0.85)  # 白色
		Constants.BuildingCategory.EDUCATION:
			return Color(0.65, 0.45, 0.3)   # 砖红
		Constants.BuildingCategory.CIVIC:
			return Color(0.55, 0.55, 0.65)  # 市政灰蓝
		Constants.BuildingCategory.WATER:
			return Color(0.25, 0.55, 0.85)  # 水蓝
		Constants.BuildingCategory.POWER:
			return Color(0.9, 0.75, 0.25)   # 能源黄
		Constants.BuildingCategory.LOGISTICS:
			return Color(0.45, 0.35, 0.25)  # 仓储棕
		Constants.BuildingCategory.PARKS:
			return Color(0.25, 0.65, 0.35)  # 公园绿
		Constants.BuildingCategory.SPECIAL:
			return Color(0.9, 0.8, 0.3)     # 金色
		_:
			return Color(0.6, 0.6, 0.6)


## 获取建筑高度
func _get_building_height(config: BuildingData) -> float:
	match config.category:
		Constants.BuildingCategory.ROAD:
			return Constants.CELL_SIZE * 0.15
		Constants.BuildingCategory.TRANSPORTATION:
			return Constants.CELL_SIZE * 0.8
		Constants.BuildingCategory.RESIDENTIAL:
			return Constants.CELL_SIZE * 0.8
		Constants.BuildingCategory.COMMERCIAL:
			return Constants.CELL_SIZE * 1.2
		Constants.BuildingCategory.INDUSTRIAL:
			return Constants.CELL_SIZE * 0.6
		Constants.BuildingCategory.AGRICULTURE:
			return Constants.CELL_SIZE * 0.45
		Constants.BuildingCategory.HEALTHCARE:
			return Constants.CELL_SIZE * 1.0
		Constants.BuildingCategory.EDUCATION:
			return Constants.CELL_SIZE * 1.0
		Constants.BuildingCategory.CIVIC:
			return Constants.CELL_SIZE * 1.1
		Constants.BuildingCategory.WATER:
			return Constants.CELL_SIZE * 0.5
		Constants.BuildingCategory.POWER:
			return Constants.CELL_SIZE * 0.7
		Constants.BuildingCategory.LOGISTICS:
			return Constants.CELL_SIZE * 0.75
		Constants.BuildingCategory.PARKS:
			return Constants.CELL_SIZE * 0.35
		Constants.BuildingCategory.SPECIAL:
			return Constants.CELL_SIZE * 1.5
		_:
			return Constants.CELL_SIZE * 0.7


## 设置建筑透明度
func _set_building_transparency(node: Node3D, alpha: float) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mat: StandardMaterial3D = child.material_override
			if mat:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a = alpha
		elif child is Node3D:
			_set_building_transparency(child, alpha)
