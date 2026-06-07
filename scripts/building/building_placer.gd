class_name BuildingPlacer
extends Node3D
## 建筑放置器 - 处理建筑放置的交互逻辑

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

# 引用
var _camera: Camera3D


func _ready() -> void:
	_camera = get_viewport().get_camera_3d()
	EventSystem.subscribe(GameEvents.BUILDING_REMOVED, _on_building_removed)
	EventSystem.subscribe(GameEvents.GAME_STARTED, _on_game_started)
	EventSystem.subscribe(GameEvents.GAME_LOADED, _on_game_loaded)
	if BuildingManager.get_building_count() > 0:
		rebuild_building_objects()
	print("[BuildingPlacer] Ready, camera: %s" % ("OK" if _camera else "NULL"))


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.BUILDING_REMOVED, _on_building_removed)
	EventSystem.unsubscribe(GameEvents.GAME_STARTED, _on_game_started)
	EventSystem.unsubscribe(GameEvents.GAME_LOADED, _on_game_loaded)


var _left_was_pressed: bool = false
var _skip_next_click: bool = false

func _process(_delta: float) -> void:
	if not is_placing:
		_left_was_pressed = false
		_skip_next_click = false
		return

	# 更新预览位置
	_update_preview_position()

	# 检测左键放置（仅在按下瞬间 + 鼠标不在 UI 上）
	var mouse_over_ui := get_viewport().gui_get_hovered_control() != null
	var left_pressed := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var just_clicked := left_pressed and not _left_was_pressed

	if just_clicked and not mouse_over_ui and not _skip_next_click:
		if can_place:
			_place_building()
		else:
			print("[BuildingPlacer] Click detected but can_place=false at %s" % current_grid_position)

	if _skip_next_click:
		_skip_next_click = false

	_left_was_pressed = left_pressed

	# 取消放置（ESC）
	if Input.is_action_just_pressed("cancel"):
		cancel_placement()


## 开始放置建筑
func start_placement(config_id: String) -> void:
	var config := BuildingDatabase.get_building_config(config_id)
	if not config:
		push_error("[BuildingPlacer] Building config not found: %s" % config_id)
		return

	current_config_id = config_id
	current_config = config
	is_placing = true
	_skip_next_click = true
	_left_was_pressed = true

	# 创建预览对象
	_create_preview_object()

	print("[BuildingPlacer] Started placing: %s" % config.building_name)


## 取消放置
func cancel_placement() -> void:
	is_placing = false
	current_config_id = ""
	current_config = null

	# 销毁预览对象
	if preview_object:
		preview_object.queue_free()
		preview_object = null

	print("[BuildingPlacer] Placement cancelled")


## 创建预览对象
func _create_preview_object() -> void:
	if preview_object:
		preview_object.queue_free()

	if current_config.prefab:
		preview_object = current_config.prefab.instantiate()
	else:
		preview_object = _create_procedural_building(current_config)

	preview_object.name = "BuildingPreview"
	add_child(preview_object)

	# 禁用预览碰撞体，避免它挡住地形射线
	_set_collision_enabled(preview_object, false)

	# 设置为半透明
	_set_preview_material(valid_material)


## 更新预览位置
func _update_preview_position() -> void:
	if not _camera:
		push_warning("[BuildingPlacer] Camera is null!")
		return

	var viewport := _camera.get_viewport()
	var mouse_pos := viewport.get_mouse_position()
	var ray_origin := _camera.project_ray_origin(mouse_pos)
	var ray_direction := _camera.project_ray_normal(mouse_pos)

	var space_state := _camera.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_direction * 1000)
	var result := space_state.intersect_ray(query)

	if not result:
		# 射线未命中任何物体
		can_place = false
		if preview_object:
			preview_object.visible = false
		return

	if result:
		# 转换为网格坐标
		current_grid_position = GridManager.world_to_grid(result.position)

		# 对齐到网格中心
		var world_pos := GridManager.grid_to_world(current_grid_position)
		var size_value: int = current_config.size + 1
		var cell_size: float = Constants.CELL_SIZE
		world_pos.x += (size_value * cell_size) / 2.0 - cell_size / 2.0
		world_pos.z += (size_value * cell_size) / 2.0 - cell_size / 2.0

		preview_object.position = world_pos
		preview_object.visible = true

		# 检查是否可以放置
		can_place = BuildingManager.can_build(current_config_id, current_grid_position)

		# 更新预览材质
		_set_preview_material(valid_material if can_place else invalid_material)


## 设置预览材质
func _set_preview_material(material: Material) -> void:
	if not material or not preview_object:
		return

	if preview_object is MeshInstance3D:
		preview_object.material_override = material
	else:
		for child in preview_object.get_children():
			if child is MeshInstance3D:
				child.material_override = material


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
			is_placing = false
			current_config_id = ""
			current_config = null
	else:
		EventSystem.publish(GameEvents.BUILDING_BUILD_FAILED, {
			"config_id": current_config_id,
			"building_name": current_config.building_name if current_config else current_config_id,
			"reason": "资源不足" if current_config and not current_config.has_build_cost() else "当前位置不可建造"
		})


## 生成建筑对象
func _spawn_building_object(instance: BuildingInstance) -> void:
	var config := BuildingDatabase.get_building_config(instance.config_id)
	if not config:
		return

	# 计算世界位置
	var world_pos := GridManager.grid_to_world(instance.position)
	var size_value: int = config.size + 1
	var cell_size: float = Constants.CELL_SIZE
	world_pos.x += (size_value * cell_size) / 2.0 - cell_size / 2.0
	world_pos.z += (size_value * cell_size) / 2.0 - cell_size / 2.0

	var building_obj: Node3D

	if config.prefab:
		building_obj = config.prefab.instantiate()
	else:
		building_obj = _create_procedural_building(config)

	building_obj.name = "Building_%s" % instance.id
	building_obj.position = world_pos
	add_child(building_obj)
	_connect_building_selection(building_obj, instance)

	# 添加建筑组件
	var building_component := BuildingObject.new()
	building_component.initialize(instance)
	building_obj.add_child(building_component)

	# 如果正在建造中，设置半透明
	if instance.is_under_construction:
		_set_building_transparency(building_obj, 0.5)


## 从建筑管理器重建场景中的建筑对象
func rebuild_building_objects() -> void:
	clear_building_objects()

	for instance in BuildingManager.get_all_buildings().values():
		if instance is BuildingInstance:
			_spawn_building_object(instance)


## 清空场景中的建筑对象
func clear_building_objects() -> void:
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
	var building_node := get_node_or_null("Building_%s" % instance.id)
	if building_node:
		remove_child(building_node)
		building_node.queue_free()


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
			EventSystem.publish(GameEvents.BUILDING_SELECTED, instance)


func _set_collision_enabled(node: Node, enabled: bool) -> void:
	if node is CollisionObject3D:
		(node as CollisionObject3D).input_ray_pickable = enabled
	if node is CollisionShape3D:
		(node as CollisionShape3D).disabled = not enabled

	for child in node.get_children():
		_set_collision_enabled(child, enabled)


## 创建程序化建筑模型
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
		Constants.BuildingCategory.RESIDENTIAL:
			return Color(0.85, 0.75, 0.55)  # 暖黄色
		Constants.BuildingCategory.COMMERCIAL:
			return Color(0.4, 0.55, 0.8)    # 蓝色
		Constants.BuildingCategory.INDUSTRIAL:
			return Color(0.5, 0.5, 0.5)     # 灰色
		Constants.BuildingCategory.SERVICE:
			return Color(0.85, 0.85, 0.85)  # 白色
		Constants.BuildingCategory.INFRASTRUCTURE:
			return Color(0.35, 0.35, 0.4)   # 深灰
		Constants.BuildingCategory.SPECIAL:
			return Color(0.9, 0.8, 0.3)     # 金色
		_:
			return Color(0.6, 0.6, 0.6)


## 获取建筑高度
func _get_building_height(config: BuildingData) -> float:
	match config.category:
		Constants.BuildingCategory.RESIDENTIAL:
			return Constants.CELL_SIZE * 0.8
		Constants.BuildingCategory.COMMERCIAL:
			return Constants.CELL_SIZE * 1.2
		Constants.BuildingCategory.INDUSTRIAL:
			return Constants.CELL_SIZE * 0.6
		Constants.BuildingCategory.SERVICE:
			return Constants.CELL_SIZE * 1.0
		Constants.BuildingCategory.INFRASTRUCTURE:
			return Constants.CELL_SIZE * 0.5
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
