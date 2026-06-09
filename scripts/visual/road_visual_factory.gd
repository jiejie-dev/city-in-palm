class_name RoadVisualFactory
extends RefCounted
## 按道路类型生成可视化网格与材质。

const ROAD_SURFACE_Y := 0.12
const ROAD_THICKNESS := 0.08

const ROAD_STYLE := {
	"dirt_road": {
		"color": Color(0.52, 0.38, 0.22),
		"roughness": 0.98,
		"lane_color": Color(0.0, 0.0, 0.0, 0.0),
		"lane_width_ratio": 0.0,
		"edge_color": Color(0.35, 0.28, 0.16),
	},
	"stone_road": {
		"color": Color(0.62, 0.6, 0.58),
		"roughness": 0.9,
		"lane_color": Color(0.0, 0.0, 0.0, 0.0),
		"lane_width_ratio": 0.0,
		"edge_color": Color(0.48, 0.46, 0.42),
	},
	"asphalt_road": {
		"color": Color(0.18, 0.18, 0.2),
		"roughness": 0.82,
		"lane_color": Color(0.92, 0.82, 0.18),
		"lane_width_ratio": 0.06,
		"edge_color": Color(0.28, 0.28, 0.3),
	},
	"six_lane_road": {
		"color": Color(0.14, 0.14, 0.16),
		"roughness": 0.78,
		"lane_color": Color(0.95, 0.85, 0.2),
		"lane_width_ratio": 0.04,
		"edge_color": Color(0.42, 0.42, 0.44),
	},
	"expressway": {
		"color": Color(0.12, 0.12, 0.14),
		"roughness": 0.72,
		"lane_color": Color(0.98, 0.92, 0.22),
		"lane_width_ratio": 0.035,
		"edge_color": Color(0.55, 0.55, 0.58),
	},
	"pedestrian_street": {
		"color": Color(0.72, 0.7, 0.66),
		"roughness": 0.94,
		"lane_color": Color(0.0, 0.0, 0.0, 0.0),
		"lane_width_ratio": 0.0,
		"edge_color": Color(0.58, 0.56, 0.52),
	},
}


static func create_road_node(config_id: String, grid_pos: Vector2i) -> Node3D:
	var root := Node3D.new()
	root.name = "RoadVisual_%s" % config_id

	var style: Dictionary = ROAD_STYLE.get(config_id, ROAD_STYLE["dirt_road"])
	var surface_y := TerrainHeight.get_surface_height(grid_pos.x, grid_pos.y, GridManager.get_tile_at(grid_pos))
	var center_y := surface_y + ROAD_SURFACE_Y

	var body := MeshInstance3D.new()
	body.mesh = _create_road_mesh(config_id)
	body.material_override = _create_road_material(style)
	body.position.y = center_y + ROAD_THICKNESS * 0.5
	root.add_child(body)

	_add_road_shoulders(root, config_id, style, center_y)

	if float(style.get("lane_width_ratio", 0.0)) > 0.0:
		var lane := MeshInstance3D.new()
		lane.mesh = _create_lane_marking_mesh(float(style["lane_width_ratio"]))
		lane.material_override = _create_lane_material(style)
		lane.position.y = center_y + ROAD_THICKNESS + 0.01
		root.add_child(lane)

	var static_body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(Constants.CELL_SIZE * _get_road_width_ratio(config_id), ROAD_THICKNESS, Constants.CELL_SIZE * _get_road_width_ratio(config_id))
	collision.shape = shape
	static_body.add_child(collision)
	static_body.position.y = center_y + ROAD_THICKNESS * 0.5
	root.add_child(static_body)

	return root


static func _create_road_mesh(config_id: String) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(Constants.CELL_SIZE * _get_road_width_ratio(config_id), ROAD_THICKNESS, Constants.CELL_SIZE * _get_road_width_ratio(config_id))
	return mesh


static func _get_road_width_ratio(config_id: String) -> float:
	match config_id:
		"six_lane_road":
			return 0.92
		"expressway":
			return 0.96
		"asphalt_road":
			return 0.68
		"stone_road":
			return 0.62
		"pedestrian_street":
			return 0.52
		_:
			return BuildingArtSpec.ROAD_WIDTH_RATIO


static func _add_road_shoulders(root: Node3D, config_id: String, style: Dictionary, center_y: float) -> void:
	if config_id in ["expressway", "six_lane_road"]:
		return

	var road_width := Constants.CELL_SIZE * _get_road_width_ratio(config_id)
	var shoulder_size := Vector3(
		(Constants.CELL_SIZE - road_width) * 0.5,
		ROAD_THICKNESS * 0.85,
		Constants.CELL_SIZE * 0.94
	)
	if shoulder_size.x <= 0.2:
		return

	var shoulder_material := StandardMaterial3D.new()
	shoulder_material.albedo_color = style.get("edge_color", Color(0.42, 0.4, 0.36))
	shoulder_material.roughness = 0.94

	for side in [-1.0, 1.0]:
		var shoulder := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = shoulder_size
		shoulder.mesh = mesh
		shoulder.material_override = shoulder_material
		shoulder.position = Vector3(
			side * (road_width * 0.5 + shoulder_size.x * 0.5),
			center_y + ROAD_THICKNESS * 0.42,
			0.0
		)
		root.add_child(shoulder)


static func _create_lane_marking_mesh(lane_width_ratio: float) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(Constants.CELL_SIZE * lane_width_ratio, 0.015, Constants.CELL_SIZE * 0.72)
	return mesh


static func _create_road_material(style: Dictionary) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = style.get("color", Color.GRAY)
	material.roughness = float(style.get("roughness", 0.9))
	material.metallic = 0.02
	return material


static func _create_lane_material(style: Dictionary) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = style.get("lane_color", Color.YELLOW)
	material.roughness = 0.55
	material.metallic = 0.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
