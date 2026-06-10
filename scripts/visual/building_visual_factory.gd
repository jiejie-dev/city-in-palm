class_name BuildingVisualFactory
extends RefCounted
## 从混元生3D产物或占位模型创建建筑可视化节点。

const ModelMaterialHelperScript = preload("res://scripts/visual/model_material_helper.gd")

const DETACHED_VILLA_GLB := "res://assets/models/generated/hy3d/city_house_1455825289103556608/city_house_02.glb"

const MODEL_BY_CONFIG_ID := {
	"detached_villa": DETACHED_VILLA_GLB,
	"stone_cottage": "res://assets/models/generated/hy3d/stone_cottage_1456269919448195072/stone_cottage_02.glb",
	"wooden_cottage": "res://assets/models/generated/hy3d/wooden_cottage_1456271036525551616/wooden_cottage_02.glb",
	"grocery_store": "res://assets/models/generated/hy3d/grocery_store_1455657324139749376/grocery_store_02.glb",
	"farm": "res://assets/models/generated/hy3d/farm_1455658540232097792/farm_02.glb",
	"greenhouse": "res://assets/models/generated/hy3d/farm_1455658540232097792/farm_02.glb",
	"city_hall": "res://assets/models/generated/hy3d/city_hall_1455658540215320576/city_hall_02.glb",
	"police_station": "res://assets/models/generated/hy3d/city_hall_1455658540215320576/city_hall_02.glb",
	"quarry": "res://assets/models/generated/hy3d/quarry_1455862544962666497/quarry_02.glb",
	"coal_mine": "res://assets/models/generated/hy3d/coal_mine_1456272067862962176/coal_mine_02.glb",
	"woodcutter": "res://assets/models/generated/hy3d/woodcutter_1455862545101086720/woodcutter_02.glb",
	"park": "res://assets/models/generated/hy3d/park_1456273184860659712/park_02.glb",
	"water_well": "res://assets/models/generated/hy3d/water_well_1456281321672007680/water_well_02.glb",
}

const CATEGORY_FALLBACK_MODEL := {
	Constants.BuildingCategory.RESIDENTIAL: "res://assets/models/generated/hy3d/stone_cottage_1456269919448195072/stone_cottage_02.glb",
	Constants.BuildingCategory.COMMERCIAL: "res://assets/models/generated/hy3d/grocery_store_1455657324139749376/grocery_store_02.glb",
	Constants.BuildingCategory.INDUSTRIAL: "res://assets/models/generated/hy3d/woodcutter_1455862545101086720/woodcutter_02.glb",
	Constants.BuildingCategory.AGRICULTURE: "res://assets/models/generated/hy3d/farm_1455658540232097792/farm_02.glb",
	Constants.BuildingCategory.CIVIC: "res://assets/models/generated/hy3d/city_hall_1455658540215320576/city_hall_02.glb",
	Constants.BuildingCategory.PARKS: "res://assets/models/generated/hy3d/park_1456273184860659712/park_02.glb",
	Constants.BuildingCategory.WATER: "res://assets/models/generated/hy3d/water_well_1456281321672007680/water_well_02.glb",
}


static func create_building_node(config: BuildingData, grid_pos: Vector2i) -> Node3D:
	if BuildingManager.is_road_config_id(config.id):
		return RoadVisualFactory.create_road_node(config.id, grid_pos)

	var model_path := _resolve_model_path(config)
	if model_path != "" and ResourceLoader.exists(model_path):
		var imported := _instantiate_glb(model_path)
		if imported:
			var pivot := Node3D.new()
			pivot.name = "BuildingVisualPivot"
			pivot.add_child(_create_footprint_pad(config))
			pivot.add_child(imported)
			_fit_model_body_to_footprint(imported, config)
			_snap_model_body_on_pad(imported, UrbanWalkwaySpec.PLATFORM_THICKNESS)
			ModelMaterialHelperScript.prepare_node(imported)
			_add_selection_collision(pivot, config)
			return pivot

	return null


static func has_generated_model(config: BuildingData) -> bool:
	return _resolve_model_path(config) != ""


static func _resolve_model_path(config: BuildingData) -> String:
	if MODEL_BY_CONFIG_ID.has(config.id):
		return MODEL_BY_CONFIG_ID[config.id]
	if CATEGORY_FALLBACK_MODEL.has(config.category):
		return CATEGORY_FALLBACK_MODEL[config.category]
	return ""


static func _instantiate_glb(model_path: String) -> Node3D:
	var scene: PackedScene = load(model_path)
	if scene == null:
		return null
	var instance: Node3D = scene.instantiate()
	if instance == null:
		return null
	return instance


static func align_building_y(
	node: Node3D,
	grid_pos: Vector2i,
	size: Constants.BuildingSize = Constants.BuildingSize.SMALL
) -> void:
	var bounds := _calculate_bounds(node)
	var platform_bottom := TerrainHeight.get_platform_bottom_y_for_footprint(grid_pos, size)
	node.position.y = platform_bottom - bounds.position.y


static func apply_world_footprint_position(
	node: Node3D,
	world_pos: Vector3,
	grid_pos: Vector2i,
	size: Constants.BuildingSize = Constants.BuildingSize.SMALL
) -> void:
	node.position.x = world_pos.x
	node.position.z = world_pos.z
	align_building_y(node, grid_pos, size)


static func _create_footprint_pad(config: BuildingData) -> MeshInstance3D:
	var pad_height := UrbanWalkwaySpec.PLATFORM_THICKNESS
	var extent := BuildingArtSpec.get_full_footprint_extent(config)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(extent, pad_height, extent)

	var pad := MeshInstance3D.new()
	pad.name = "FootprintPad"
	pad.mesh = mesh
	pad.position.y = pad_height * 0.5
	pad.material_override = _create_footprint_pad_material(config)
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	BuildingFootprintPadHighlighter.remember_base_color(pad)
	return pad


static func _create_footprint_pad_material(config: BuildingData) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.roughness = 0.92
	material.metallic = 0.0
	material.albedo_color = _get_footprint_pad_color(config)
	return material


static func _get_footprint_pad_color(config: BuildingData) -> Color:
	match config.category:
		Constants.BuildingCategory.RESIDENTIAL:
			return Color(0.76, 0.74, 0.70)
		Constants.BuildingCategory.COMMERCIAL:
			return Color(0.72, 0.71, 0.68)
		Constants.BuildingCategory.INDUSTRIAL:
			return Color(0.46, 0.45, 0.43)
		Constants.BuildingCategory.AGRICULTURE:
			return Color(0.58, 0.50, 0.38)
		Constants.BuildingCategory.HEALTHCARE, Constants.BuildingCategory.EDUCATION:
			return Color(0.78, 0.78, 0.76)
		Constants.BuildingCategory.CIVIC:
			return Color(0.74, 0.73, 0.71)
		Constants.BuildingCategory.WATER:
			return Color(0.68, 0.68, 0.66)
		Constants.BuildingCategory.POWER, Constants.BuildingCategory.LOGISTICS:
			return Color(0.50, 0.49, 0.47)
		Constants.BuildingCategory.PARKS:
			return Color(0.40, 0.56, 0.34)
		Constants.BuildingCategory.SPECIAL:
			return Color(0.70, 0.69, 0.66)
		Constants.BuildingCategory.TRANSPORTATION:
			return Color(0.55, 0.54, 0.52)
		_:
			return Color(0.72, 0.71, 0.68)


static func _fit_model_body_to_footprint(node: Node3D, config: BuildingData) -> void:
	var bounds := _calculate_bounds(node)
	if bounds.size.length_squared() <= 0.0001:
		return

	var body_extent := BuildingArtSpec.get_footprint_extent(config)
	var target_height := BuildingArtSpec.get_target_height(config)
	var horizontal_scale := body_extent / maxf(maxf(bounds.size.x, bounds.size.z), 0.001)
	var vertical_scale := target_height / maxf(bounds.size.y, 0.001)

	node.scale = Vector3(horizontal_scale, vertical_scale, horizontal_scale)
	node.set_meta("visual_base_scale", node.scale)


static func _snap_model_body_on_pad(node: Node3D, pad_height: float) -> void:
	var bounds := _calculate_bounds(node)
	if bounds.size.length_squared() <= 0.0001:
		return

	var shift := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	node.position -= shift
	node.position.y += pad_height


static func _calculate_bounds(node: Node3D) -> AABB:
	return _accumulate_bounds(node, Transform3D.IDENTITY)


static func _accumulate_bounds(node: Node, parent_transform: Transform3D) -> AABB:
	var node_transform := parent_transform
	if node is Node3D:
		node_transform = parent_transform * node.transform

	var combined := AABB()
	var started := false

	if node is MeshInstance3D and node.mesh:
		var mesh_aabb := _transform_aabb(node.mesh.get_aabb(), node_transform)
		combined = mesh_aabb
		started = true

	for child in node.get_children():
		var child_aabb := _accumulate_bounds(child, node_transform)
		if child_aabb.size.length_squared() <= 0.0:
			continue
		combined = child_aabb if not started else combined.merge(child_aabb)
		started = true

	return combined if started else AABB(Vector3.ZERO, Vector3.ONE)


static func _transform_aabb(aabb: AABB, transform: Transform3D) -> AABB:
	var result := AABB()
	var started := false
	for i in range(8):
		var corner := aabb.get_endpoint(i)
		var transformed := transform * corner
		if not started:
			result = AABB(transformed, Vector3.ZERO)
			started = true
		else:
			result = result.expand(transformed)
	return result


static func _find_mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		result.append(node)
	for child in node.get_children():
		result.append_array(_find_mesh_instances(child))
	return result


static func _add_selection_collision(node: Node3D, config: BuildingData) -> void:
	if _find_static_body(node):
		return

	var bounds := _calculate_bounds(node)
	var static_body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = bounds.size
	collision.shape = shape
	static_body.add_child(collision)
	static_body.position = bounds.get_center()
	node.add_child(static_body)


static func _find_static_body(node: Node) -> StaticBody3D:
	if node is StaticBody3D:
		return node
	for child in node.get_children():
		var found := _find_static_body(child)
		if found:
			return found
	return null
