class_name BuildingObject
extends Node3D
## 建筑对象组件 - 挂载在场景中的建筑对象上

var instance: BuildingInstance
var construction_progress: float = 0.0
var is_under_construction: bool = false
var min_construction_scale: float = 0.25
var min_construction_alpha: float = 0.35


func initialize(p_instance: BuildingInstance) -> void:
	instance = p_instance
	is_under_construction = instance.is_under_construction
	construction_progress = instance.construction_progress

	# 订阅事件
	EventSystem.subscribe(GameEvents.BUILDING_COMPLETED, _on_building_completed)
	EventSystem.subscribe(GameEvents.BUILDING_UPGRADED, _on_building_upgraded)


func _process(_delta: float) -> void:
	if instance and instance.is_under_construction:
		sync_construction_visual_from_instance()


## 更新建造中的视觉效果
func _update_construction_visual() -> void:
	sync_construction_visual_from_instance()


func sync_construction_visual_from_instance() -> void:
	if not instance:
		return

	is_under_construction = instance.is_under_construction
	construction_progress = clampf(instance.construction_progress, 0.0, 1.0)
	apply_construction_visual_progress()


## 根据建造进度更新建筑视觉
func apply_construction_visual_progress() -> void:
	if not instance:
		return

	var building_root := get_parent()
	if not building_root:
		return

	var progress := clampf(instance.construction_progress, 0.0, 1.0)
	var visual_scale := lerpf(min_construction_scale, 1.0, progress)
	building_root.scale.y = visual_scale

	var alpha := lerpf(min_construction_alpha, 1.0, progress)
	_set_node_alpha(building_root, alpha)


## 建造完成回调
func _on_building_completed(data) -> void:
	if data is BuildingInstance and data.id == instance.id:
		is_under_construction = false
		_restore_full_scale()
		_restore_opaque_materials()
		print("[BuildingObject] Construction completed: %s" % name)


## 建筑升级回调
func _on_building_upgraded(data) -> void:
	if data is BuildingInstance and data.id == instance.id:
		print("[BuildingObject] Building upgraded: %s to level %d" % [name, data.level])


func _exit_tree() -> void:
	# 取消事件订阅
	EventSystem.unsubscribe(GameEvents.BUILDING_COMPLETED, _on_building_completed)
	EventSystem.unsubscribe(GameEvents.BUILDING_UPGRADED, _on_building_upgraded)


## 建造完成后恢复建筑为不透明材质
func _restore_opaque_materials() -> void:
	var building_root := get_parent()
	if building_root:
		_set_node_opaque(building_root)


func _restore_full_scale() -> void:
	var building_root := get_parent()
	if building_root:
		building_root.scale.y = 1.0


func _set_node_alpha(node: Node, alpha: float) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.material_override is StandardMaterial3D:
			var material := mesh.material_override as StandardMaterial3D
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color.a = alpha

	for child in node.get_children():
		_set_node_alpha(child, alpha)


func _set_node_opaque(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.material_override is StandardMaterial3D:
			var material := mesh.material_override as StandardMaterial3D
			material.albedo_color.a = 1.0
			material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED

	for child in node.get_children():
		_set_node_opaque(child)


## 点击建筑时调用
func _input_event(_camera: Node, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			# 显示建筑信息面板
			EventSystem.publish(GameEvents.BUILDING_SELECTED, instance)
