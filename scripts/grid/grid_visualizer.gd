extends Node3D
## 网格可视化系统 - 显示地面网格和地形颜色

@export var cell_size: float = Constants.CELL_SIZE
@export var show_grid_lines: bool = true
@export var show_terrain_colors: bool = true
@export var grid_line_width: float = 0.08
@export var grid_line_height: float = 0.05

const DEBUG_OVERLAY_MODES := ["none", "terrain", "rivers", "forest", "stone", "groundwater", "iron_ore"]
const RIVER_OVERLAY_SEARCH_DISTANCE := 3

@export var debug_overlay_mode: String = "none"

# 地形颜色
var terrain_colors: Dictionary = {
	Constants.TileType.PLAIN: Color(0.4, 0.6, 0.3),      # 绿色平原
	Constants.TileType.FOREST: Color(0.2, 0.5, 0.2),      # 深绿森林
	Constants.TileType.MOUNTAIN: Color(0.5, 0.45, 0.4),   # 灰色山地
	Constants.TileType.WATER: Color(0.2, 0.4, 0.8),       # 蓝色水域
	Constants.TileType.FARMLAND: Color(0.6, 0.5, 0.3),    # 褐色农田
	Constants.TileType.ROAD: Color(0.4, 0.4, 0.4),        # 灰色道路
	Constants.TileType.BUILDING: Color(0.6, 0.6, 0.6),    # 浅灰建筑
}

var _mesh_instance: MeshInstance3D
var _terrain_collision_body: StaticBody3D
var _grid_lines_instance: MeshInstance3D
var _grid_mesh: ArrayMesh


func _ready() -> void:
	# 订阅网格初始化事件
	EventSystem.subscribe(GameEvents.GAME_STATE_CHANGED, _on_game_state_changed)

	if GridManager.has_grid_data():
		_create_grid_visualization()


## 游戏状态变更回调
func _on_game_state_changed(data) -> void:
	if data == Constants.GameState.PLAYING and GridManager.has_grid_data():
		_create_grid_visualization()


## 创建网格可视化
func _create_grid_visualization() -> void:
	if not GridManager.has_grid_data():
		return

	_clear_grid_visualization()

	_mesh_instance = MeshInstance3D.new()
	add_child(_mesh_instance)

	# 创建地面网格
	_create_terrain_mesh()

	# 创建地面碰撞体
	_create_terrain_collision()

	# 创建网格线
	if show_grid_lines:
		_create_grid_lines()


## 创建地形网格
func _create_terrain_mesh() -> void:
	var surface_tool := SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 只渲染一定范围内的网格（性能优化）
	var render_distance := 50
	var center_x := GridManager.grid_width / 2
	var center_y := GridManager.grid_height / 2
	var vertex_index := 0

	for x in range(maxi(0, center_x - render_distance), mini(GridManager.grid_width, center_x + render_distance)):
		for y in range(maxi(0, center_y - render_distance), mini(GridManager.grid_height, center_y + render_distance)):
			var tile := GridManager.get_tile(x, y)
			if tile:
				vertex_index = _add_tile_to_mesh(surface_tool, x, y, tile, vertex_index)

	surface_tool.generate_normals()
	_grid_mesh = surface_tool.commit()
	_mesh_instance.mesh = _grid_mesh
	_mesh_instance.material_override = _create_terrain_material()
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 创建地面碰撞体
func _create_terrain_collision() -> void:
	var static_body := StaticBody3D.new()
	static_body.name = "TerrainCollision"
	_terrain_collision_body = static_body

	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var width: float = GridManager.grid_width * cell_size
	var depth: float = GridManager.grid_height * cell_size
	box.size = Vector3(width, 0.1, depth)
	collision.shape = box
	collision.position = Vector3(width / 2.0, -0.05, depth / 2.0)
	static_body.add_child(collision)

	add_child(static_body)
	print("[GridVisualizer] Terrain collision created: %.0fx%.0f at y=0" % [width, depth])


## 添加地块到网格
func _add_tile_to_mesh(
	surface_tool: SurfaceTool,
	x: int,
	y: int,
	tile: GridTileData,
	vertex_index: int
) -> int:
	var color: Color = _get_tile_color(x, y, tile)
	var pos := Vector3(x * cell_size, 0, y * cell_size)

	# 添加一个四边形（两个三角形）
	surface_tool.set_color(color)
	surface_tool.add_vertex(pos)
	surface_tool.set_color(color)
	surface_tool.add_vertex(pos + Vector3(cell_size, 0, 0))
	surface_tool.set_color(color)
	surface_tool.add_vertex(pos + Vector3(cell_size, 0, cell_size))
	surface_tool.set_color(color)
	surface_tool.add_vertex(pos + Vector3(0, 0, cell_size))

	surface_tool.add_index(vertex_index)
	surface_tool.add_index(vertex_index + 1)
	surface_tool.add_index(vertex_index + 2)
	surface_tool.add_index(vertex_index)
	surface_tool.add_index(vertex_index + 2)
	surface_tool.add_index(vertex_index + 3)
	return vertex_index + 4


func _create_terrain_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


## 创建网格线
func _create_grid_lines() -> void:
	var surface_tool := SurfaceTool.new()
	var mesh_instance := MeshInstance3D.new()
	_grid_lines_instance = mesh_instance

	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	var render_distance := 50
	var center_x := GridManager.grid_width / 2
	var center_y := GridManager.grid_height / 2

	# 水平线
	for y in range(maxi(0, center_y - render_distance), mini(GridManager.grid_height, center_y + render_distance) + 1):
		var start := Vector3(
			maxi(0, center_x - render_distance) * cell_size,
			grid_line_height,
			y * cell_size
		)
		var end := Vector3(
			mini(GridManager.grid_width, center_x + render_distance) * cell_size,
			grid_line_height,
			y * cell_size
		)
		_add_grid_line_strip(surface_tool, start, end)

	# 垂直线
	for x in range(maxi(0, center_x - render_distance), mini(GridManager.grid_width, center_x + render_distance) + 1):
		var start := Vector3(
			x * cell_size,
			grid_line_height,
			maxi(0, center_y - render_distance) * cell_size
		)
		var end := Vector3(
			x * cell_size,
			grid_line_height,
			mini(GridManager.grid_height, center_y + render_distance) * cell_size
		)
		_add_grid_line_strip(surface_tool, start, end)

	mesh_instance.mesh = surface_tool.commit()
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.material_override = _create_grid_line_material()
	add_child(mesh_instance)


func _add_grid_line_strip(surface_tool: SurfaceTool, start: Vector3, end: Vector3) -> void:
	var direction := end - start
	if direction.length_squared() <= 0.0:
		return

	var half_width := maxf(grid_line_width, 0.01) * 0.5
	var offset := Vector3(-direction.z, 0.0, direction.x).normalized() * half_width
	var corner_a := start - offset
	var corner_b := end - offset
	var corner_c := end + offset
	var corner_d := start + offset

	_add_grid_line_vertex(surface_tool, corner_a)
	_add_grid_line_vertex(surface_tool, corner_b)
	_add_grid_line_vertex(surface_tool, corner_c)
	_add_grid_line_vertex(surface_tool, corner_a)
	_add_grid_line_vertex(surface_tool, corner_c)
	_add_grid_line_vertex(surface_tool, corner_d)


func _add_grid_line_vertex(surface_tool: SurfaceTool, position: Vector3) -> void:
	surface_tool.set_color(Color(0.3, 0.3, 0.3, 0.55))
	surface_tool.add_vertex(position)


func _create_grid_line_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.3, 0.3, 0.55)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _clear_grid_visualization() -> void:
	if _mesh_instance:
		_mesh_instance.queue_free()
		_mesh_instance = null
	if _terrain_collision_body:
		_terrain_collision_body.queue_free()
		_terrain_collision_body = null
	if _grid_lines_instance:
		_grid_lines_instance.queue_free()
		_grid_lines_instance = null


func set_debug_overlay_mode(mode: String) -> void:
	debug_overlay_mode = mode if DEBUG_OVERLAY_MODES.has(mode) else "none"
	refresh_overlay()


func cycle_debug_overlay_mode() -> String:
	var current_index := DEBUG_OVERLAY_MODES.find(debug_overlay_mode)
	if current_index < 0:
		current_index = 0
	var next_index := (current_index + 1) % DEBUG_OVERLAY_MODES.size()
	set_debug_overlay_mode(DEBUG_OVERLAY_MODES[next_index])
	return debug_overlay_mode


func _get_tile_color(x: int, y: int, tile: GridTileData) -> Color:
	if debug_overlay_mode == "none":
		if tile.is_river:
			return Color(0.15, 0.45, 0.82, 1.0)
		return terrain_colors.get(tile.type, Color.WHITE)
	if debug_overlay_mode == "terrain":
		if tile.is_river:
			return Color(0.1, 0.55, 0.95, 1.0)
		var base_color: Color = terrain_colors.get(tile.type, Color.WHITE)
		return base_color.lightened(0.12)
	if debug_overlay_mode == "rivers":
		return get_debug_tile_color("rivers", get_river_overlay_intensity(tile, Vector2i(x, y)))
	var value := 0.0
	if GridManager.has_method("get_resource_layer_value"):
		value = float(GridManager.call("get_resource_layer_value", Vector2i(x, y), debug_overlay_mode))
	return get_debug_tile_color(debug_overlay_mode, value)


func get_river_overlay_intensity(tile: GridTileData, pos: Vector2i) -> float:
	if tile != null and tile.is_river:
		return 1.0
	if not GridManager.has_method("get_nearest_river_distance"):
		return 0.0
	var distance := int(GridManager.call("get_nearest_river_distance", pos, RIVER_OVERLAY_SEARCH_DISTANCE))
	if distance < 0:
		return 0.0
	return clampf(1.0 - float(distance) * 0.28, 0.0, 1.0)


func get_debug_tile_color(mode: String, value: float) -> Color:
	var intensity := clampf(value, 0.0, 1.0)
	match mode:
		"rivers":
			if intensity >= 0.99:
				return Color(0.08, 0.62, 1.0, 1.0)
			return Color(
				0.1 + intensity * 0.06,
				0.12 + intensity * 0.5,
				0.14 + intensity * 0.72,
				1.0
			)
		"forest":
			return Color(0.08, 0.18 + intensity * 0.65, 0.08, 1.0)
		"stone":
			return Color(0.25 + intensity * 0.55, 0.25 + intensity * 0.5, 0.25 + intensity * 0.45, 1.0)
		"groundwater":
			return Color(0.05, 0.2 + intensity * 0.35, 0.45 + intensity * 0.5, 1.0)
		"iron_ore":
			return Color(0.25 + intensity * 0.65, 0.12 + intensity * 0.2, 0.05 + intensity * 0.08, 1.0)
		_:
			return Color(0.4, 0.4, 0.4, 1.0)


## 仅刷新地形颜色（热力图切换用，避免重复重建碰撞体与网格线）
func refresh_overlay() -> void:
	if not GridManager.has_grid_data():
		return
	if _mesh_instance == null or _terrain_collision_body == null:
		_create_grid_visualization()
		return

	if _mesh_instance:
		_mesh_instance.queue_free()
		_mesh_instance = null
	_mesh_instance = MeshInstance3D.new()
	add_child(_mesh_instance)
	_create_terrain_mesh()


## 完整刷新网格可视化
func refresh() -> void:
	_create_grid_visualization()
