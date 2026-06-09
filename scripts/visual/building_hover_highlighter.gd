class_name BuildingHoverHighlighter
extends RefCounted
## 建筑悬停蓝色棱边高亮（Inverted hull outline）

const OUTLINE_ROOT_NAME := "HoverOutline"
const OUTLINE_SCALE := 1.035
const OUTLINE_COLOR := Color(0.35, 0.68, 1.0, 0.92)


static func set_hover(building_root: Node3D, enabled: bool) -> void:
	if building_root == null or not is_instance_valid(building_root):
		return

	var outline_root := building_root.get_node_or_null(OUTLINE_ROOT_NAME) as Node3D
	if enabled:
		if outline_root == null:
			outline_root = _create_outline_root(building_root)
		outline_root.visible = true
	elif outline_root:
		outline_root.visible = false


static func clear_hover(building_root: Node3D) -> void:
	set_hover(building_root, false)


static func _create_outline_root(building_root: Node3D) -> Node3D:
	var outline_root := Node3D.new()
	outline_root.name = OUTLINE_ROOT_NAME
	building_root.add_child(outline_root)
	_duplicate_outline_meshes(building_root, outline_root)
	return outline_root


static func _duplicate_outline_meshes(source: Node, target: Node3D) -> void:
	for child in source.get_children():
		if child.name == OUTLINE_ROOT_NAME or child is BuildingObject:
			continue

		if child is MeshInstance3D:
			var mesh_instance := child as MeshInstance3D
			if mesh_instance.mesh == null:
				continue

			var outline_mesh := MeshInstance3D.new()
			outline_mesh.mesh = mesh_instance.mesh
			outline_mesh.transform = mesh_instance.transform
			outline_mesh.scale = mesh_instance.scale * OUTLINE_SCALE
			outline_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			outline_mesh.material_override = _make_outline_material()
			target.add_child(outline_mesh)
		elif child is Node3D:
			var branch := Node3D.new()
			branch.transform = (child as Node3D).transform
			target.add_child(branch)
			_duplicate_outline_meshes(child, branch)


static func _make_outline_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = OUTLINE_COLOR
	material.cull_mode = BaseMaterial3D.CULL_FRONT
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material
