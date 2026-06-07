class_name BuildingObject
extends Node3D
## 建筑对象组件 - 挂载在场景中的建筑对象上

var instance: BuildingInstance
var construction_progress: float = 0.0
var is_under_construction: bool = false


func initialize(p_instance: BuildingInstance) -> void:
	instance = p_instance
	is_under_construction = instance.is_under_construction
	construction_progress = instance.construction_progress

	# 订阅事件
	EventSystem.subscribe(GameEvents.BUILDING_COMPLETED, _on_building_completed)
	EventSystem.subscribe(GameEvents.BUILDING_UPGRADED, _on_building_upgraded)


func _process(_delta: float) -> void:
	if is_under_construction:
		_update_construction_visual()


## 更新建造中的视觉效果
func _update_construction_visual() -> void:
	if not instance:
		return

	# 更新建造进度
	construction_progress = instance.construction_progress

	# 可以在这里添加建造中的视觉效果
	# 例如：逐渐显示建筑、添加脚手架等


## 建造完成回调
func _on_building_completed(data) -> void:
	if data is BuildingInstance and data.id == instance.id:
		is_under_construction = false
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
