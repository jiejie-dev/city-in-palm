class_name BuildingObject
extends Node3D
## 建筑对象组件 - 挂载在场景中的建筑对象上

const ModelMaterialHelperScript = preload("res://scripts/visual/model_material_helper.gd")
const BuildingEffectsScript = preload("res://scripts/visual/building_effects.gd")

const PRODUCTION_SMOKE_NAME := "ProductionSmoke"

var instance: BuildingInstance
var construction_progress: float = 0.0
var is_under_construction: bool = false
var min_construction_scale: float = 0.25
var min_construction_alpha: float = 0.35
var completion_highlight_duration: float = 2.5

const PRODUCTION_STATUS_MARKER_NAME := "ProductionStatusMarker"


func initialize(p_instance: BuildingInstance) -> void:
	instance = p_instance
	is_under_construction = instance.is_under_construction
	construction_progress = instance.construction_progress

	# 订阅事件
	EventSystem.subscribe(GameEvents.BUILDING_COMPLETED, _on_building_completed)
	EventSystem.subscribe(GameEvents.BUILDING_UPGRADED, _on_building_upgraded)
	EventSystem.subscribe(GameEvents.PRODUCTION_STATUS_CHANGED, _on_production_status_changed)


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
	var alpha := lerpf(min_construction_alpha, 1.0, progress)
	ModelMaterialHelperScript.set_alpha_recursive(building_root, alpha)


## 建造完成回调
func _on_building_completed(data) -> void:
	if data is BuildingInstance and data.id == instance.id:
		is_under_construction = false
		_restore_full_scale()
		_restore_opaque_materials()
		_show_completion_highlight()
		_play_sound("build")
		print("[BuildingObject] Construction completed: %s" % name)


## 建筑升级回调
func _on_building_upgraded(data) -> void:
	if data is BuildingInstance and data.id == instance.id:
		_show_upgrade_burst()
		_play_sound("upgrade")
		print("[BuildingObject] Building upgraded: %s to level %d" % [name, data.level])


func _on_production_status_changed(data) -> void:
	if not instance or not (data is Dictionary):
		return

	if data.get("building_id", "") != instance.id:
		return

	var status := str(data.get("status", ""))
	var missing_inputs = data.get("missing_inputs", {})
	var has_missing_inputs := _has_missing_inputs(missing_inputs)

	if status == "active" and not bool(data.get("is_paused", false)):
		_show_production_smoke()
		_remove_production_status_marker()
	elif status == "paused" and has_missing_inputs:
		_remove_production_smoke()
		_show_production_status_marker()
	else:
		_remove_production_smoke()
		_remove_production_status_marker()


func _exit_tree() -> void:
	# 取消事件订阅
	EventSystem.unsubscribe(GameEvents.BUILDING_COMPLETED, _on_building_completed)
	EventSystem.unsubscribe(GameEvents.BUILDING_UPGRADED, _on_building_upgraded)
	EventSystem.unsubscribe(GameEvents.PRODUCTION_STATUS_CHANGED, _on_production_status_changed)


## 建造完成后恢复建筑为不透明材质
func _restore_opaque_materials() -> void:
	var building_root := get_parent()
	if building_root:
		ModelMaterialHelperScript.restore_opaque_recursive(building_root)


func _restore_full_scale() -> void:
	var building_root := get_parent()
	if not building_root:
		return
	if building_root.has_meta("visual_base_scale"):
		building_root.scale = building_root.get_meta("visual_base_scale")


func _show_completion_highlight() -> void:
	var building_root := get_parent()
	if not building_root:
		return

	var existing := building_root.get_node_or_null("CompletionHighlight")
	if existing:
		_remove_completion_highlight(existing)

	var highlight_root := Node3D.new()
	highlight_root.name = "CompletionHighlight"
	building_root.add_child(highlight_root)

	var tile := MeshInstance3D.new()
	tile.name = "HighlightTile"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(Constants.CELL_SIZE * 1.2, 0.08, Constants.CELL_SIZE * 1.2)
	tile.mesh = mesh
	tile.material_override = _create_completion_highlight_material()
	tile.position = Vector3(0.0, 0.18, 0.0)
	highlight_root.add_child(tile)

	var cleanup_timer := Timer.new()
	cleanup_timer.name = "CleanupTimer"
	cleanup_timer.one_shot = true
	cleanup_timer.wait_time = completion_highlight_duration
	cleanup_timer.timeout.connect(_remove_completion_highlight.bind(highlight_root))
	highlight_root.add_child(cleanup_timer)
	if is_inside_tree():
		cleanup_timer.start()


func _remove_completion_highlight(highlight_root: Node = null) -> void:
	var target := highlight_root
	if not target:
		var building_root := get_parent()
		if building_root:
			target = building_root.get_node_or_null("CompletionHighlight")
	if target and is_instance_valid(target):
		if target.get_parent():
			target.get_parent().remove_child(target)
		target.queue_free()


func _create_completion_highlight_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.82, 0.18, 0.45)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _show_production_status_marker() -> void:
	var building_root := get_parent()
	if not building_root:
		return

	if building_root.get_node_or_null(PRODUCTION_STATUS_MARKER_NAME):
		return

	var marker_root := Node3D.new()
	marker_root.name = PRODUCTION_STATUS_MARKER_NAME
	marker_root.position = Vector3(0.0, _get_production_marker_height(building_root), 0.0)
	building_root.add_child(marker_root)

	var marker_body := MeshInstance3D.new()
	marker_body.name = "MarkerBody"
	var sphere := SphereMesh.new()
	sphere.radius = Constants.CELL_SIZE * 0.08
	sphere.height = Constants.CELL_SIZE * 0.16
	marker_body.mesh = sphere
	marker_body.material_override = _create_production_status_marker_material()
	marker_root.add_child(marker_body)


func _remove_production_status_marker() -> void:
	var building_root := get_parent()
	if not building_root:
		return

	var marker := building_root.get_node_or_null(PRODUCTION_STATUS_MARKER_NAME)
	if marker and is_instance_valid(marker):
		if marker.get_parent():
			marker.get_parent().remove_child(marker)
		marker.queue_free()


func _create_production_status_marker_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.25, 0.04, 1.0)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.18, 0.02)
	material.emission_energy_multiplier = 1.4
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _get_production_marker_height(building_root: Node) -> float:
	var top_y := 0.0
	for child in building_root.get_children():
		if child == self or child.name == PRODUCTION_STATUS_MARKER_NAME:
			continue
		top_y = maxf(top_y, _get_visual_top_y(child, Transform3D.IDENTITY))

	return maxf(top_y + Constants.CELL_SIZE * 0.22, Constants.CELL_SIZE * 0.9)


func _get_visual_top_y(node: Node, parent_transform: Transform3D) -> float:
	var node_transform := parent_transform
	if node is Node3D:
		node_transform = parent_transform * (node as Node3D).transform

	var top_y := 0.0
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh:
			var aabb := mesh_instance.mesh.get_aabb()
			for corner in _get_aabb_corners(aabb):
				top_y = maxf(top_y, (node_transform * corner).y)

	for child in node.get_children():
		top_y = maxf(top_y, _get_visual_top_y(child, node_transform))

	return top_y


func _get_aabb_corners(aabb: AABB) -> Array[Vector3]:
	var end := aabb.end
	return [
		Vector3(aabb.position.x, aabb.position.y, aabb.position.z),
		Vector3(end.x, aabb.position.y, aabb.position.z),
		Vector3(aabb.position.x, end.y, aabb.position.z),
		Vector3(end.x, end.y, aabb.position.z),
		Vector3(aabb.position.x, aabb.position.y, end.z),
		Vector3(end.x, aabb.position.y, end.z),
		Vector3(aabb.position.x, end.y, end.z),
		Vector3(end.x, end.y, end.z),
	]


func _has_missing_inputs(missing_inputs) -> bool:
	return missing_inputs is Dictionary and not missing_inputs.is_empty()


func _show_production_smoke() -> void:
	var building_root := get_parent()
	if not building_root or building_root.get_node_or_null(PRODUCTION_SMOKE_NAME):
		return
	var smoke := BuildingEffectsScript.create_production_smoke(building_root)
	smoke.position = Vector3(0.0, _get_production_marker_height(building_root) * 0.7, 0.0)


func _remove_production_smoke() -> void:
	var building_root := get_parent()
	if not building_root:
		return
	var smoke := building_root.get_node_or_null(PRODUCTION_SMOKE_NAME)
	if smoke and is_instance_valid(smoke):
		smoke.queue_free()


func _show_upgrade_burst() -> void:
	var building_root := get_parent()
	if not building_root:
		return
	BuildingEffectsScript.create_upgrade_burst(building_root)


func _play_sound(event_name: String) -> void:
	if not Engine.get_main_loop() or not Engine.get_main_loop().root.has_node("SoundEffectsManager"):
		return
	var sfx: Node = Engine.get_main_loop().root.get_node("SoundEffectsManager")
	match event_name:
		"build":
			if sfx.has_method("play_build"):
				sfx.call("play_build")
		"upgrade":
			if sfx.has_method("play_upgrade"):
				sfx.call("play_upgrade")
		_:
			pass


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
