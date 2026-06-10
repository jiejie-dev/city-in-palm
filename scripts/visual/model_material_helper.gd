class_name ModelMaterialHelper
extends RefCounted
## 确保导入 GLB 在 GL Compatibility 下正确显示材质与阴影。

const ALBEDO_TINT := Color(0.90, 0.90, 0.88, 1.0)
const MIN_ROUGHNESS := 0.72
const MAX_METALLIC := 0.08
const METALLIC_SPECULAR := 0.32


static func prepare_node(node: Node, cast_shadow: bool = true) -> void:
	if node is MeshInstance3D:
		_prepare_mesh_instance(node as MeshInstance3D, cast_shadow)
	for child in node.get_children():
		prepare_node(child, cast_shadow)


static func set_alpha_recursive(node: Node, alpha: float) -> void:
	if node is MeshInstance3D:
		_set_mesh_alpha(node as MeshInstance3D, alpha)
	for child in node.get_children():
		set_alpha_recursive(child, alpha)


static func restore_opaque_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		_set_mesh_alpha(node as MeshInstance3D, 1.0)
	for child in node.get_children():
		restore_opaque_recursive(child)


static func _prepare_mesh_instance(mesh_instance: MeshInstance3D, cast_shadow: bool) -> void:
	if mesh_instance.mesh == null:
		return

	mesh_instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	for surface_idx in range(mesh_instance.mesh.get_surface_count()):
		var source_material: Material = mesh_instance.get_surface_override_material(surface_idx)
		if source_material == null:
			source_material = mesh_instance.mesh.surface_get_material(surface_idx)
		if source_material == null:
			continue

		var material := source_material.duplicate(true)
		if material is StandardMaterial3D:
			var standard := material as StandardMaterial3D
			standard.cull_mode = BaseMaterial3D.CULL_BACK
			standard.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			if standard.albedo_texture:
				standard.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_tame_pbr_for_outdoor(standard)
		mesh_instance.set_surface_override_material(surface_idx, material)


static func _tame_pbr_for_outdoor(standard: StandardMaterial3D) -> void:
	standard.albedo_color *= ALBEDO_TINT
	standard.metallic = minf(standard.metallic, MAX_METALLIC)
	standard.metallic_specular = METALLIC_SPECULAR
	standard.metallic_texture = null
	standard.roughness = maxf(standard.roughness, MIN_ROUGHNESS)


static func _set_mesh_alpha(mesh_instance: MeshInstance3D, alpha: float) -> void:
	if mesh_instance.mesh == null:
		return

	for surface_idx in range(mesh_instance.mesh.get_surface_count()):
		var material: Material = mesh_instance.get_surface_override_material(surface_idx)
		if material == null:
			material = mesh_instance.mesh.surface_get_material(surface_idx)
		if material == null:
			continue

		if mesh_instance.get_surface_override_material(surface_idx) == null:
			material = material.duplicate(true)
			mesh_instance.set_surface_override_material(surface_idx, material)

		if material is StandardMaterial3D:
			var standard := material as StandardMaterial3D
			if alpha >= 0.999:
				standard.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			else:
				standard.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			standard.albedo_color.a = alpha
