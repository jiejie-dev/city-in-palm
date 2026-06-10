class_name BuildingFootprintPadHighlighter
extends RefCounted
## 建筑选中时高亮 FootprintPad 地台颜色。

const FOOTPRINT_PAD_NAME := "FootprintPad"
const BASE_COLOR_META := "footprint_pad_base_color"
const SELECTED_BLEND := 0.58
const SELECTED_TINT := Color(0.38, 0.72, 1.0)
const SELECTED_EMISSION := Color(0.10, 0.24, 0.40)


static func set_selected(building_root: Node3D, enabled: bool) -> void:
	var pad := _find_footprint_pad(building_root)
	if pad == null:
		return

	var material := _ensure_pad_material(pad)
	if material == null:
		return

	if enabled:
		_apply_selected_material(pad, material)
	else:
		_restore_base_material(pad, material)


static func clear_selected(building_root: Node3D) -> void:
	set_selected(building_root, false)


static func remember_base_color(pad: MeshInstance3D) -> void:
	if pad == null:
		return
	var material := pad.material_override as StandardMaterial3D
	if material == null:
		return
	pad.set_meta(BASE_COLOR_META, material.albedo_color)


static func _find_footprint_pad(building_root: Node3D) -> MeshInstance3D:
	if building_root == null or not is_instance_valid(building_root):
		return null
	return building_root.get_node_or_null(FOOTPRINT_PAD_NAME) as MeshInstance3D


static func _ensure_pad_material(pad: MeshInstance3D) -> StandardMaterial3D:
	var material := pad.material_override as StandardMaterial3D
	if material == null:
		return null
	if not pad.has_meta(BASE_COLOR_META):
		pad.set_meta(BASE_COLOR_META, material.albedo_color)
	return material


static func _apply_selected_material(pad: MeshInstance3D, material: StandardMaterial3D) -> void:
	var base_color: Color = pad.get_meta(BASE_COLOR_META, material.albedo_color)
	material.albedo_color = base_color.lerp(SELECTED_TINT, SELECTED_BLEND)
	material.emission_enabled = true
	material.emission = SELECTED_EMISSION
	material.roughness = 0.78


static func _restore_base_material(pad: MeshInstance3D, material: StandardMaterial3D) -> void:
	if not pad.has_meta(BASE_COLOR_META):
		return
	material.albedo_color = pad.get_meta(BASE_COLOR_META)
	material.emission_enabled = false
	material.emission = Color.BLACK
	material.roughness = 0.92
