extends Node3D
## 网格可视化系统 - 显示地面网格和地形颜色

@export var cell_size: float = Constants.CELL_SIZE
@export var show_grid_lines: bool = false
@export var show_terrain_colors: bool = true
@export var grid_line_width: float = 0.08
@export var grid_line_height: float = 0.05

const DEBUG_OVERLAY_MODES := ["none", "terrain", "rivers", "forest", "stone", "groundwater", "iron_ore"]
const RIVER_OVERLAY_SEARCH_DISTANCE := 3

## 陆地遮罩灰度：0=不渲染（水域/道路），0.66=建筑占地垫层，1=草皮
const LAND_COVER_DISCARD := 0.0
const LAND_COVER_BUILDING_PAD := 0.66
const LAND_COVER_GRASS := 1.0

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
var _water_mesh_instance: MeshInstance3D
var _decorations_root: Node3D
var _terrain_collision_body: StaticBody3D
var _grid_lines_instance: MeshInstance3D
var _terrain_shader_material: ShaderMaterial
var _debug_tile_texture: ImageTexture
var _land_cover_mask_texture: ImageTexture
var _land_cover_refresh_pending := false


func _ready() -> void:
	# 订阅网格初始化事件
	EventSystem.subscribe(GameEvents.GAME_STATE_CHANGED, _on_game_state_changed)
	EventSystem.subscribe(GameEvents.BUILDING_PLACED, _on_land_cover_changed)
	EventSystem.subscribe(GameEvents.BUILDING_REMOVED, _on_land_cover_changed)

	if GridManager.has_grid_data():
		_create_grid_visualization()


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.GAME_STATE_CHANGED, _on_game_state_changed)
	EventSystem.unsubscribe(GameEvents.BUILDING_PLACED, _on_land_cover_changed)
	EventSystem.unsubscribe(GameEvents.BUILDING_REMOVED, _on_land_cover_changed)


## 道路/建筑占用后移除对应草皮（合并到帧末一次刷新，避免连建卡顿）
func _on_land_cover_changed(_data = null) -> void:
	if not GridManager.has_grid_data():
		return
	if _land_cover_refresh_pending:
		return
	_land_cover_refresh_pending = true
	call_deferred("_flush_land_cover_refresh")


func _flush_land_cover_refresh() -> void:
	_land_cover_refresh_pending = false
	if not GridManager.has_grid_data():
		return
	refresh_land_cover()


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
	_create_water_mesh()

	# 创建地面碰撞体
	_create_terrain_collision()

	# 创建网格线（默认关闭，仅调试或设置中显式开启）
	if show_grid_lines:
		_create_grid_lines()


const TERRAIN_RENDER_DISTANCE := 50
const WATER_SURFACE_Y := 0.06


func _get_terrain_render_bounds() -> Dictionary:
	var center_x := GridManager.grid_width / 2
	var center_y := GridManager.grid_height / 2
	var x0 := maxi(0, center_x - TERRAIN_RENDER_DISTANCE)
	var x1 := mini(GridManager.grid_width, center_x + TERRAIN_RENDER_DISTANCE)
	var y0 := maxi(0, center_y - TERRAIN_RENDER_DISTANCE)
	var y1 := mini(GridManager.grid_height, center_y + TERRAIN_RENDER_DISTANCE)

	var world_x_min := float(x0) * cell_size
	var world_z_min := float(y0) * cell_size
	var world_x_max := float(x1) * cell_size
	var world_z_max := float(y1) * cell_size
	var size := Vector2(world_x_max - world_x_min, world_z_max - world_z_min)

	return {
		"origin": Vector2(world_x_min, world_z_min),
		"size": size,
		"center": Vector3(
			(world_x_min + world_x_max) * 0.5,
			0.0,
			(world_z_min + world_z_max) * 0.5
		),
	}


## 单 Plane 草皮：贴图在着色器内按世界坐标重复采样
func _create_terrain_mesh() -> void:
	var bounds := _get_terrain_render_bounds()
	var plane := PlaneMesh.new()
	plane.size = bounds["size"]
	plane.subdivide_width = 0
	plane.subdivide_depth = 0

	_mesh_instance.mesh = plane
	_mesh_instance.position = bounds["center"]
	_mesh_instance.material_override = _create_terrain_material()
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh_instance.sorting_offset = -1.0

	if _terrain_shader_material:
		_terrain_shader_material.set_shader_parameter("cell_size", cell_size)
		_terrain_shader_material.set_shader_parameter(
			"grid_size",
			Vector2(float(GridManager.grid_width), float(GridManager.grid_height))
		)
	_update_debug_shader_strength()
	_update_land_cover_mask()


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
	var surface_y := TerrainHeight.get_surface_height(x, y, _get_visual_tile(tile))
	var tile_meta := TerrainHeight.get_tile_uv2(_get_visual_tile(tile))
	var pos := Vector3(x * cell_size, surface_y, y * cell_size)

	surface_tool.set_color(color)
	surface_tool.set_uv2(tile_meta)
	surface_tool.add_vertex(pos)
	surface_tool.set_color(color)
	surface_tool.set_uv2(tile_meta)
	surface_tool.add_vertex(pos + Vector3(cell_size, 0, 0))
	surface_tool.set_color(color)
	surface_tool.set_uv2(tile_meta)
	surface_tool.add_vertex(pos + Vector3(cell_size, 0, cell_size))
	surface_tool.set_color(color)
	surface_tool.set_uv2(tile_meta)
	surface_tool.add_vertex(pos + Vector3(0, 0, cell_size))

	surface_tool.add_index(vertex_index)
	surface_tool.add_index(vertex_index + 1)
	surface_tool.add_index(vertex_index + 2)
	surface_tool.add_index(vertex_index)
	surface_tool.add_index(vertex_index + 2)
	surface_tool.add_index(vertex_index + 3)
	return vertex_index + 4


func _create_water_mesh() -> void:
	var surface_tool := SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	var render_distance := 50
	var center_x := GridManager.grid_width / 2
	var center_y := GridManager.grid_height / 2
	var vertex_index := 0

	for x in range(maxi(0, center_x - render_distance), mini(GridManager.grid_width, center_x + render_distance)):
		for y in range(maxi(0, center_y - render_distance), mini(GridManager.grid_height, center_y + render_distance)):
			var tile := GridManager.get_tile(x, y)
			if tile and _is_water_tile(tile):
				vertex_index = _add_water_tile_to_mesh(surface_tool, x, y, tile, vertex_index)

	if vertex_index == 0:
		return

	surface_tool.generate_normals()
	_water_mesh_instance = MeshInstance3D.new()
	_water_mesh_instance.mesh = surface_tool.commit()
	_water_mesh_instance.material_override = _create_water_material()
	_water_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water_mesh_instance.sorting_offset = 1.0
	add_child(_water_mesh_instance)


func _is_water_tile(tile: GridTileData) -> bool:
	return tile.type == Constants.TileType.WATER or tile.is_river


func _should_render_land_tile(tile: GridTileData) -> bool:
	# 开放水域、道路不铺地面；建筑格使用占地垫层而非草皮
	if _is_water_tile(tile):
		return false
	if tile.type == Constants.TileType.ROAD:
		return false
	return true


func _get_land_cover_mask_value(tile: GridTileData) -> float:
	if tile == null:
		return LAND_COVER_GRASS
	if _is_water_tile(tile):
		return LAND_COVER_DISCARD
	if tile.type == Constants.TileType.ROAD:
		return LAND_COVER_DISCARD
	if tile.type == Constants.TileType.BUILDING:
		return LAND_COVER_BUILDING_PAD
	return LAND_COVER_GRASS


func _add_water_tile_to_mesh(
	surface_tool: SurfaceTool,
	x: int,
	y: int,
	tile: GridTileData,
	vertex_index: int
) -> int:
	var surface_y := WATER_SURFACE_Y
	var pos := Vector3(x * cell_size, surface_y, y * cell_size)
	var tile_meta := TerrainHeight.get_tile_uv2(tile)

	surface_tool.set_uv2(tile_meta)
	surface_tool.add_vertex(pos)
	surface_tool.set_uv2(tile_meta)
	surface_tool.add_vertex(pos + Vector3(cell_size, 0, 0))
	surface_tool.set_uv2(tile_meta)
	surface_tool.add_vertex(pos + Vector3(cell_size, 0, cell_size))
	surface_tool.set_uv2(tile_meta)
	surface_tool.add_vertex(pos + Vector3(0, 0, cell_size))

	surface_tool.add_index(vertex_index)
	surface_tool.add_index(vertex_index + 1)
	surface_tool.add_index(vertex_index + 2)
	surface_tool.add_index(vertex_index)
	surface_tool.add_index(vertex_index + 2)
	surface_tool.add_index(vertex_index + 3)
	return vertex_index + 4


func _create_terrain_decorations() -> void:
	_decorations_root = Node3D.new()
	_decorations_root.name = "TerrainDecorations"
	add_child(_decorations_root)

	var tree_mesh := _create_simple_tree_mesh()
	var render_distance := 50
	var center_x := GridManager.grid_width / 2
	var center_y := GridManager.grid_height / 2

	for x in range(maxi(0, center_x - render_distance), mini(GridManager.grid_width, center_x + render_distance)):
		for y in range(maxi(0, center_y - render_distance), mini(GridManager.grid_height, center_y + render_distance)):
			var tile := GridManager.get_tile(x, y)
			if tile == null:
				continue
			if tile.type == Constants.TileType.FOREST and (x + y) % 2 == 0:
				_spawn_tree_instance(tree_mesh, x, y, tile)
			elif tile.type == Constants.TileType.MOUNTAIN and (x * 3 + y) % 5 == 0:
				_spawn_rock_instance(x, y, tile)


func _create_simple_tree_mesh() -> ArrayMesh:
	var surface_tool := SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	var trunk_color := Color(0.35, 0.22, 0.12)
	var leaf_color := Color(0.12, 0.42, 0.14)
	var vertex_index := 0
	vertex_index = _add_box(surface_tool, Vector3(-0.35, 0.0, -0.35), Vector3(0.35, 2.2, 0.35), trunk_color, vertex_index)
	_add_box(surface_tool, Vector3(-1.1, 1.8, -1.1), Vector3(1.1, 4.6, 1.1), leaf_color, vertex_index)

	surface_tool.generate_normals()
	return surface_tool.commit()


func _add_box(surface_tool: SurfaceTool, min_pos: Vector3, max_pos: Vector3, color: Color, vertex_index: int) -> int:
	var corners := [
		Vector3(min_pos.x, min_pos.y, min_pos.z),
		Vector3(max_pos.x, min_pos.y, min_pos.z),
		Vector3(max_pos.x, min_pos.y, max_pos.z),
		Vector3(min_pos.x, min_pos.y, max_pos.z),
	]
	var top := [
		Vector3(min_pos.x, max_pos.y, min_pos.z),
		Vector3(max_pos.x, max_pos.y, min_pos.z),
		Vector3(max_pos.x, max_pos.y, max_pos.z),
		Vector3(min_pos.x, max_pos.y, max_pos.z),
	]
	var start := vertex_index
	for corner in corners:
		surface_tool.set_color(color)
		surface_tool.add_vertex(corner)
	for corner in top:
		surface_tool.set_color(color)
		surface_tool.add_vertex(corner)

	var faces := [
		[0, 1, 2], [0, 2, 3],
		[4, 6, 5], [4, 7, 6],
		[0, 4, 5], [0, 5, 1],
		[1, 5, 6], [1, 6, 2],
		[2, 6, 7], [2, 7, 3],
		[3, 7, 4], [3, 4, 0],
	]
	for face in faces:
		surface_tool.add_index(start + face[0])
		surface_tool.add_index(start + face[1])
		surface_tool.add_index(start + face[2])
	return start + 8


func _spawn_tree_instance(tree_mesh: ArrayMesh, x: int, y: int, tile: GridTileData) -> void:
	var tree := MeshInstance3D.new()
	tree.mesh = tree_mesh
	tree.material_override = _create_decoration_material()
	var surface_y := TerrainHeight.get_surface_height(x, y, tile)
	tree.position = Vector3(
		x * cell_size + cell_size * 0.5,
		surface_y,
		y * cell_size + cell_size * 0.5
	)
	tree.rotation.y = deg_to_rad(float((x * 17 + y * 29) % 360))
	tree.scale = Vector3.ONE * (0.85 + float((x + y) % 4) * 0.08)
	_decorations_root.add_child(tree)


func _spawn_rock_instance(x: int, y: int, tile: GridTileData) -> void:
	var rock := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(2.2, 1.4 + float((x + y) % 3) * 0.6, 2.0)
	rock.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.48, 0.46, 0.42)
	material.roughness = 0.95
	rock.material_override = material
	var surface_y := TerrainHeight.get_surface_height(x, y, tile)
	rock.position = Vector3(
		x * cell_size + cell_size * 0.5,
		surface_y + mesh.size.y * 0.5,
		y * cell_size + cell_size * 0.5
	)
	rock.rotation.y = deg_to_rad(float((x * 13 + y * 7) % 360))
	_decorations_root.add_child(rock)


func _create_decoration_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	return material


func _create_terrain_material() -> ShaderMaterial:
	if _terrain_shader_material == null:
		var shader := load("res://assets/shaders/grass_terrain.gdshader")
		_terrain_shader_material = ShaderMaterial.new()
		_terrain_shader_material.shader = shader
		_terrain_shader_material.set_shader_parameter("meters_per_tile", 10.0)
		_terrain_shader_material.set_shader_parameter("macro_variation", 0.08)
		_terrain_shader_material.set_shader_parameter("uv_distortion", 0.18)
		_terrain_shader_material.set_shader_parameter("texture_strength", 0.82)
		_terrain_shader_material.set_shader_parameter("brightness_boost", 0.06)
		_terrain_shader_material.set_shader_parameter("pad_texture_strength", 0.38)
		_terrain_shader_material.set_shader_parameter("pad_brightness_boost", 0.14)
		_apply_grass_textures_if_ready(_terrain_shader_material)
	_update_debug_shader_strength()
	return _terrain_shader_material


func _apply_grass_textures_if_ready(material: ShaderMaterial) -> void:
	const SEAMLESS_PATH := "res://assets/textures/terrain/grass_albedo_seamless.png"
	const AI_PATH := "res://assets/textures/terrain/grass_albedo.png"

	material.set_shader_parameter("use_grass_texture", 0.0)

	var texture_path := ""
	if ResourceLoader.exists(SEAMLESS_PATH):
		texture_path = SEAMLESS_PATH
	elif ResourceLoader.exists(AI_PATH):
		push_warning(
			"[GridVisualizer] 未找到无缝草皮贴图，AI 贴图可能产生格线；"
			+ "请运行 scripts/tools/generate_seamless_grass_albedo.py"
		)
		texture_path = AI_PATH

	if texture_path == "":
		return

	var albedo: Texture2D = load(texture_path)
	if albedo == null:
		push_warning("[GridVisualizer] 草皮贴图导入未完成，回退程序化草皮")
		return

	material.set_shader_parameter("grass_albedo", albedo)
	material.set_shader_parameter("use_grass_texture", 1.0)
	material.set_shader_parameter("texture_strength", 0.55 if texture_path == SEAMLESS_PATH else 0.35)


func _create_water_material() -> ShaderMaterial:
	var shader := load("res://assets/shaders/water_surface.gdshader")
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("time_scale", 1.35)
	return material


func _update_debug_shader_strength() -> void:
	if _terrain_shader_material == null:
		return
	var strength := 0.0 if debug_overlay_mode == "none" else 1.0
	_terrain_shader_material.set_shader_parameter("debug_overlay_strength", strength)
	_update_debug_tile_map()


func _update_debug_tile_map() -> void:
	if _terrain_shader_material == null or not GridManager.has_grid_data():
		return

	if debug_overlay_mode == "none":
		_terrain_shader_material.set_shader_parameter("use_debug_tile_map", 0.0)
		return

	var width := GridManager.grid_width
	var height := GridManager.grid_height
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	for x in range(width):
		for y in range(height):
			var tile := GridManager.get_tile(x, y)
			var color := _get_tile_color(x, y, tile if tile else GridTileData.create(Vector2i(x, y), Constants.TileType.PLAIN))
			image.set_pixel(x, y, color)

	if _debug_tile_texture == null:
		_debug_tile_texture = ImageTexture.create_from_image(image)
	else:
		_debug_tile_texture.update(image)

	_terrain_shader_material.set_shader_parameter("debug_tile_map", _debug_tile_texture)
	_terrain_shader_material.set_shader_parameter("use_debug_tile_map", 1.0)
	_terrain_shader_material.set_shader_parameter(
		"grid_size",
		Vector2(float(width), float(height))
	)


func _update_land_cover_mask() -> void:
	if _terrain_shader_material == null or not GridManager.has_grid_data():
		return

	var width := GridManager.grid_width
	var height := GridManager.grid_height
	var image := Image.create(width, height, false, Image.FORMAT_R8)
	for x in range(width):
		for y in range(height):
			var tile := GridManager.get_tile(x, y)
			var mask_value := _get_land_cover_mask_value(tile)
			image.set_pixel(x, y, Color(mask_value, mask_value, mask_value))

	if _land_cover_mask_texture == null:
		_land_cover_mask_texture = ImageTexture.create_from_image(image)
	else:
		_land_cover_mask_texture.update(image)

	_terrain_shader_material.set_shader_parameter("land_cover_mask", _land_cover_mask_texture)
	_terrain_shader_material.set_shader_parameter("use_land_cover_mask", 1.0)
	_terrain_shader_material.set_shader_parameter(
		"grid_size",
		Vector2(float(width), float(height))
	)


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
	if _water_mesh_instance:
		_water_mesh_instance.queue_free()
		_water_mesh_instance = null
	if _decorations_root:
		_decorations_root.queue_free()
		_decorations_root = null
	if _terrain_collision_body:
		_terrain_collision_body.queue_free()
		_terrain_collision_body = null
	if _grid_lines_instance:
		_grid_lines_instance.queue_free()
		_grid_lines_instance = null


func set_debug_overlay_mode(mode: String) -> void:
	debug_overlay_mode = mode if DEBUG_OVERLAY_MODES.has(mode) else "none"
	_update_debug_shader_strength()
	refresh_overlay()


func cycle_debug_overlay_mode() -> String:
	var current_index := DEBUG_OVERLAY_MODES.find(debug_overlay_mode)
	if current_index < 0:
		current_index = 0
	var next_index := (current_index + 1) % DEBUG_OVERLAY_MODES.size()
	set_debug_overlay_mode(DEBUG_OVERLAY_MODES[next_index])
	return debug_overlay_mode


func _get_tile_color(x: int, y: int, tile: GridTileData) -> Color:
	var visual_tile := _get_visual_tile(tile)
	# 正常游戏：顶点色仅用于 H 键资源热力图，陆地统一草绿色
	if debug_overlay_mode == "none":
		return Color(0.30, 0.52, 0.24, 1.0)
	if debug_overlay_mode == "terrain":
		if visual_tile.is_river:
			return Color(0.1, 0.55, 0.95, 1.0)
		var base_color: Color = terrain_colors.get(visual_tile.type, Color.WHITE)
		return base_color.lightened(0.12)
	if debug_overlay_mode == "rivers":
		return get_debug_tile_color("rivers", get_river_overlay_intensity(tile, Vector2i(x, y)))
	var value := 0.0
	if GridManager.has_method("get_resource_layer_value"):
		value = float(GridManager.call("get_resource_layer_value", Vector2i(x, y), debug_overlay_mode))
	return get_debug_tile_color(debug_overlay_mode, value)


func _get_visual_tile(tile: GridTileData) -> GridTileData:
	if tile.type == Constants.TileType.ROAD or tile.type == Constants.TileType.BUILDING:
		return GridTileData.create(tile.position, Constants.TileType.PLAIN)
	return tile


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

	_update_debug_shader_strength()
	refresh_water_mesh()


## 仅更新陆地遮罩（水域/道路不渲染；建筑格使用占地垫层）
func refresh_land_cover() -> void:
	_update_land_cover_mask()


func refresh_water_mesh() -> void:
	if _water_mesh_instance and is_instance_valid(_water_mesh_instance):
		_water_mesh_instance.queue_free()
		_water_mesh_instance = null
	_create_water_mesh()


## 完整刷新网格可视化
func refresh() -> void:
	_create_grid_visualization()
