extends Node
## 网格管理器 - 管理整个游戏地图的网格系统

const TileDataScript = preload("res://scripts/grid/tile_data.gd")
const MapDefinitionScript = preload("res://scripts/map/map_definition.gd")
const DEFAULT_MAP_PATH := "res://resources/maps/default_map.tres"
const EXTRACTION_LAYER_BY_BUILDING_ID := {
	"woodcutter": "forest",
	"quarry": "stone",
	"water_well": "groundwater",
	"iron_mine": "iron_ore",
	"coal_mine": "coal",
	"copper_mine": "copper",
}
const MIN_EXTRACTION_EFFICIENCY := 0.25
const MAX_EXTRACTION_EFFICIENCY := 1.5
const RIVER_ACCESS_MAX_DISTANCE_BY_BUILDING_ID := {
	"small_hydroelectric_plant": 1,
	"wastewater_outlet": 1,
}
const RIVER_POWERED_BUILDING_IDS := {
	"small_hydroelectric_plant": true,
}
const RIVER_GROUNDWATER_BONUS_BY_DISTANCE := {
	0: 0.28,
	1: 0.20,
	2: 0.10,
}
const RIVER_DISTANCE_CACHE_MAX := 3
const RIVER_DISTANCE_UNREACHABLE := -1

# 网格设置
var grid_width: int = Constants.INITIAL_GRID_SIZE
var grid_height: int = Constants.INITIAL_GRID_SIZE

# 地形生成设置
var forest_density: float = 0.2
var mountain_density: float = 0.1
var water_density: float = 0.12
var seed_value: int = 0

var current_map_id: String = "default_map"
var current_map_definition: Resource
var _resource_layers: Dictionary = {}  # layer_id -> Array[Array[float]]
var _river_distance_layer: Array = []  # Array[Array[int]]，到最近河流的曼哈顿距离

# 网格数据
var _grid: Array = []  # 二维数组 [x][y]
var _building_positions: Dictionary = {}  # building_id -> Vector2i
var _building_sizes: Dictionary = {}  # building_id -> Constants.BuildingSize
var _utility_sources_by_position: Dictionary = {}  # Vector2i -> {"power": 1, "water": 1, "sewage": 1}
var _utility_source_positions_by_building: Dictionary = {}  # building_id -> [{pos, utility_type}]


## 初始化网格
func initialize_grid() -> void:
	initialize_grid_with_size(Constants.INITIAL_GRID_SIZE, Constants.INITIAL_GRID_SIZE)


## 初始化指定大小的网格
func initialize_grid_with_size(width: int, height: int) -> void:
	_ensure_map_definition()
	_apply_map_definition_profile()
	var clamped_size := _clamp_grid_size(width, height)
	if current_map_definition and width == Constants.INITIAL_GRID_SIZE and height == Constants.INITIAL_GRID_SIZE:
		clamped_size = _clamp_grid_size(current_map_definition.size.x, current_map_definition.size.y)
	grid_width = clamped_size.x
	grid_height = clamped_size.y
	_building_positions.clear()
	_building_sizes.clear()
	_utility_sources_by_position.clear()
	_utility_source_positions_by_building.clear()
	_resource_layers.clear()
	_river_distance_layer.clear()

	# 初始化网格数组
	_grid.clear()
	_grid.resize(grid_width)

	for x in range(grid_width):
		_grid[x] = []
		_grid[x].resize(grid_height)
		for y in range(grid_height):
			_grid[x][y] = TileDataScript.create(Vector2i(x, y), Constants.TileType.PLAIN)

	# 生成地形
	_generate_terrain()

	print("[GridManager] Grid initialized: %dx%d" % [grid_width, grid_height])


func _clamp_grid_size(width: int, height: int) -> Vector2i:
	return Vector2i(
		clampi(width, Constants.MIN_GRID_SIZE, Constants.MAX_GRID_SIZE),
		clampi(height, Constants.MIN_GRID_SIZE, Constants.MAX_GRID_SIZE)
	)


## 检查网格数据是否已初始化
func has_grid_data() -> bool:
	if grid_width <= 0 or grid_height <= 0:
		return false
	if _grid.size() < grid_width:
		return false

	for x in range(grid_width):
		var column = _grid[x]
		if not column is Array:
			return false
		if column.size() < grid_height:
			return false

	return true


## 生成地形
func _generate_terrain() -> void:
	if seed_value == 0:
		seed_value = randi()

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	# 使用 seed 驱动的分层高度场，保证同一 seed 可复现。
	var offset_x: float = rng.randf_range(0.0, 9999.0)
	var offset_y: float = rng.randf_range(0.0, 9999.0)
	var height_scores := {}

	for x in range(grid_width):
		for y in range(grid_height):
			var noise_value: float = _get_noise(x, y, offset_x, offset_y)
			var tile_type: Constants.TileType = _determine_tile_type(noise_value, x, y)
			_grid[x][y] = TileDataScript.create(Vector2i(x, y), tile_type)
			height_scores[Vector2i(x, y)] = noise_value

	# 确保中心区域是平原（玩家起始位置）
	_ensure_start_position()
	_ensure_minimum_water_coverage(height_scores)
	_generate_rivers(rng, height_scores)
	_generate_resource_layers(height_scores, offset_x, offset_y)


func _generate_rivers(rng: RandomNumberGenerator, height_scores: Dictionary) -> void:
	if grid_width < 12 or grid_height < 12:
		return

	var river_count := 1 if mini(grid_width, grid_height) < 40 else 2
	for _river_index in range(river_count):
		_carve_river_path(rng, height_scores)
	_rebuild_river_distance_layer()


func _carve_river_path(rng: RandomNumberGenerator, height_scores: Dictionary) -> void:
	var start := _pick_river_source(rng, height_scores)
	if start.x < 0:
		return

	var current := start
	var visited := {}
	var max_steps := maxi(grid_width, grid_height) * 2

	for step in range(max_steps):
		visited[current] = true
		_mark_river_tile(current)
		if step > 0:
			var current_tile := get_tile_at(current)
			if current_tile != null and current_tile.type == Constants.TileType.WATER and not current_tile.is_river:
				break

		var next := _pick_downhill_river_step(current, height_scores, visited, rng)
		if next.x < 0:
			break
		current = next


func _pick_river_source(rng: RandomNumberGenerator, height_scores: Dictionary) -> Vector2i:
	var candidates: Array[Vector2i] = []
	for x in range(grid_width):
		var pos := Vector2i(x, 0)
		if _is_start_area_position(pos):
			continue
		if float(height_scores.get(pos, 0.0)) >= 0.55:
			candidates.append(pos)

	if candidates.is_empty():
		return Vector2i(-1, -1)

	return candidates[rng.randi_range(0, candidates.size() - 1)]


func _pick_downhill_river_step(
	current: Vector2i,
	height_scores: Dictionary,
	visited: Dictionary,
	rng: RandomNumberGenerator
) -> Vector2i:
	var current_height := float(height_scores.get(current, 1.0))
	var best_neighbors: Array[Vector2i] = []
	var best_height := current_height

	for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var neighbor: Vector2i = current + direction
		if visited.has(neighbor) or not is_valid_grid_position(neighbor) or _is_start_area_position(neighbor):
			continue
		var neighbor_height := float(height_scores.get(neighbor, 1.0))
		if neighbor_height < best_height - 0.0001:
			best_neighbors = [neighbor]
			best_height = neighbor_height
		elif absf(neighbor_height - best_height) <= 0.0001:
			best_neighbors.append(neighbor)

	if best_neighbors.is_empty():
		return Vector2i(-1, -1)

	return best_neighbors[rng.randi_range(0, best_neighbors.size() - 1)]


func _mark_river_tile(pos: Vector2i) -> void:
	var tile := get_tile_at(pos)
	if tile == null:
		return
	tile.is_river = true
	if tile.type != Constants.TileType.WATER and tile.type != Constants.TileType.ROAD and tile.type != Constants.TileType.BUILDING:
		tile.type = Constants.TileType.WATER
		tile._init_properties(Constants.TileType.WATER)


func count_river_tiles() -> int:
	var count := 0
	for x in range(grid_width):
		for y in range(grid_height):
			var tile := get_tile(x, y)
			if tile != null and tile.is_river:
				count += 1
	return count


func _ensure_map_definition() -> void:
	if current_map_definition:
		return
	var loaded = load(DEFAULT_MAP_PATH)
	if loaded != null and loaded.get_script() == MapDefinitionScript:
		current_map_definition = loaded
		current_map_id = current_map_definition.id
		if seed_value == 0:
			seed_value = current_map_definition.default_seed
		return

	push_warning("[GridManager] Default map definition missing, using built-in fallback")
	current_map_definition = MapDefinitionScript.new()
	current_map_id = current_map_definition.id
	if seed_value == 0:
		seed_value = current_map_definition.default_seed


func _apply_map_definition_profile() -> void:
	if not current_map_definition:
		return
	var terrain_profile: Dictionary = current_map_definition.terrain_profile
	forest_density = float(terrain_profile.get("forest_density", forest_density))
	mountain_density = float(terrain_profile.get("mountain_density", mountain_density))
	water_density = float(terrain_profile.get("water_density", water_density))


func _generate_resource_layers(height_scores: Dictionary, offset_x: float, offset_y: float) -> void:
	_resource_layers.clear()
	for layer_id in ["forest", "stone", "groundwater", "iron_ore", "coal", "copper"]:
		_resource_layers[layer_id] = _create_empty_resource_layer()

	for x in range(grid_width):
		for y in range(grid_height):
			var pos := Vector2i(x, y)
			var tile := get_tile_at(pos)
			var height := float(height_scores.get(pos, 0.5))
			var resource_noise := _get_resource_noise(x, y, offset_x, offset_y)
			_set_resource_layer_value(pos, "forest", _calculate_forest_value(tile, resource_noise))
			_set_resource_layer_value(pos, "stone", _calculate_stone_value(tile, height, resource_noise))
			_set_resource_layer_value(pos, "groundwater", _calculate_groundwater_value(tile, height, resource_noise))
			_set_resource_layer_value(pos, "iron_ore", _calculate_iron_ore_value(tile, height, resource_noise))
			_set_resource_layer_value(pos, "coal", _calculate_coal_value(tile, height, resource_noise))
			_set_resource_layer_value(pos, "copper", _calculate_copper_value(tile, height, resource_noise))


func _create_empty_resource_layer() -> Array:
	var layer: Array = []
	layer.resize(grid_width)
	for x in range(grid_width):
		layer[x] = []
		layer[x].resize(grid_height)
		for y in range(grid_height):
			layer[x][y] = 0.0
	return layer


func _get_resource_noise(x: int, y: int, offset_x: float, offset_y: float) -> float:
	var broad := sin((x + offset_y) * 0.043) * cos((y + offset_x) * 0.039) * 0.5 + 0.5
	var detail := sin((x + offset_x) * 0.19 + cos((y + offset_y) * 0.17)) * 0.5 + 0.5
	return clampf(broad * 0.7 + detail * 0.3, 0.0, 1.0)


func _calculate_forest_value(tile: GridTileData, noise_value: float) -> float:
	var terrain_bonus := 1.0 if tile and tile.type == Constants.TileType.FOREST else 0.0
	return clampf(terrain_bonus * 0.8 + noise_value * 0.2, 0.0, 1.0)


func _calculate_stone_value(tile: GridTileData, height: float, noise_value: float) -> float:
	var terrain_bonus := 1.0 if tile and tile.type == Constants.TileType.MOUNTAIN else 0.0
	return clampf(terrain_bonus * 0.75 + height * 0.15 + noise_value * 0.1, 0.0, 1.0)


func _calculate_groundwater_value(tile: GridTileData, height: float, noise_value: float) -> float:
	var water_bonus := 0.35 if tile and tile.type == Constants.TileType.WATER else 0.0
	var river_bonus := _get_river_groundwater_bonus(tile.position if tile else Vector2i.ZERO)
	return clampf(
		0.45 + water_bonus + river_bonus + (1.0 - height) * 0.15 + noise_value * 0.05,
		0.0,
		1.0
	)


func _get_river_groundwater_bonus(pos: Vector2i) -> float:
	var distance := get_nearest_river_distance(pos, 2)
	if distance < 0:
		return 0.0
	return float(RIVER_GROUNDWATER_BONUS_BY_DISTANCE.get(distance, 0.0))


func get_nearest_river_distance(pos: Vector2i, max_search: int = 2) -> int:
	if not is_valid_grid_position(pos):
		return RIVER_DISTANCE_UNREACHABLE
	if _has_river_distance_layer():
		var cached_distance := int(_river_distance_layer[pos.x][pos.y])
		if cached_distance < 0 or cached_distance > max_search:
			return RIVER_DISTANCE_UNREACHABLE
		return cached_distance

	var tile := get_tile_at(pos)
	if tile != null and tile.is_river:
		return 0

	for distance in range(1, max_search + 1):
		for dx in range(-distance, distance + 1):
			for dy in range(-distance, distance + 1):
				if maxi(abs(dx), abs(dy)) != distance:
					continue
				var check := pos + Vector2i(dx, dy)
				var check_tile := get_tile_at(check)
				if check_tile != null and check_tile.is_river:
					return distance
	return RIVER_DISTANCE_UNREACHABLE


func _has_river_distance_layer() -> bool:
	return (
		_river_distance_layer.size() == grid_width
		and grid_width > 0
		and _river_distance_layer[0].size() == grid_height
	)


func _create_empty_river_distance_layer() -> Array:
	var layer: Array = []
	layer.resize(grid_width)
	for x in range(grid_width):
		layer[x] = []
		layer[x].resize(grid_height)
		for y in range(grid_height):
			layer[x][y] = RIVER_DISTANCE_UNREACHABLE
	return layer


func _rebuild_river_distance_layer(max_distance: int = RIVER_DISTANCE_CACHE_MAX) -> void:
	if grid_width <= 0 or grid_height <= 0:
		_river_distance_layer.clear()
		return

	_river_distance_layer = _create_empty_river_distance_layer()
	var queue: Array[Vector2i] = []
	for x in range(grid_width):
		for y in range(grid_height):
			var tile := get_tile_at(Vector2i(x, y))
			if tile != null and tile.is_river:
				var pos := Vector2i(x, y)
				_river_distance_layer[x][y] = 0
				queue.append(pos)

	var head := 0
	while head < queue.size():
		var pos := queue[head]
		head += 1
		var current_distance := int(_river_distance_layer[pos.x][pos.y])
		if current_distance >= max_distance:
			continue
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var neighbor: Vector2i = pos + direction
			if not is_valid_grid_position(neighbor):
				continue
			if int(_river_distance_layer[neighbor.x][neighbor.y]) != RIVER_DISTANCE_UNREACHABLE:
				continue
			_river_distance_layer[neighbor.x][neighbor.y] = current_distance + 1
			queue.append(neighbor)


func has_river_within_distance(pos: Vector2i, max_distance: int) -> bool:
	return get_nearest_river_distance(pos, max_distance) >= 0


func building_requires_river_access(building_id: String) -> bool:
	return RIVER_ACCESS_MAX_DISTANCE_BY_BUILDING_ID.has(building_id)


func get_river_access_max_distance(building_id: String) -> int:
	return int(RIVER_ACCESS_MAX_DISTANCE_BY_BUILDING_ID.get(building_id, 0))


func footprint_has_river_access(
	pos: Vector2i,
	size: Constants.BuildingSize,
	max_distance: int = 1
) -> bool:
	for tile_pos in get_building_footprint(pos, size):
		if get_nearest_river_distance(tile_pos, max_distance) >= 0:
			return true
	return false


func get_river_proximity_strength(pos: Vector2i, size: Constants.BuildingSize) -> float:
	var best := 0.0
	for tile_pos in get_building_footprint(pos, size):
		var distance := get_nearest_river_distance(tile_pos, 2)
		if distance < 0:
			continue
		var strength := 1.0 - float(distance) * 0.35
		best = maxf(best, strength)
	return clampf(best, 0.0, 1.0)


func _calculate_iron_ore_value(tile: GridTileData, height: float, noise_value: float) -> float:
	var mountain_bonus := 0.55 if tile and tile.type == Constants.TileType.MOUNTAIN else 0.0
	return clampf(mountain_bonus + height * 0.25 + noise_value * 0.2, 0.0, 1.0)


func _calculate_coal_value(tile: GridTileData, height: float, noise_value: float) -> float:
	var mountain_bonus := 0.45 if tile and tile.type == Constants.TileType.MOUNTAIN else 0.0
	return clampf(mountain_bonus + height * 0.2 + (1.0 - noise_value) * 0.15, 0.0, 1.0)


func _calculate_copper_value(tile: GridTileData, height: float, noise_value: float) -> float:
	var plain_bonus := 0.2 if tile and tile.type == Constants.TileType.PLAIN else 0.0
	return clampf(plain_bonus + height * 0.18 + noise_value * 0.22, 0.0, 1.0)


func get_resource_layer_value(pos: Vector2i, layer_id: String) -> float:
	if not is_valid_grid_position(pos):
		return 0.0
	if not _resource_layers.has(layer_id):
		return 0.0
	var layer: Array = _resource_layers[layer_id]
	if pos.x >= layer.size() or pos.y >= layer[pos.x].size():
		return 0.0
	return float(layer[pos.x][pos.y])


func get_average_resource_layer_value(pos: Vector2i, size: Constants.BuildingSize, layer_id: String) -> float:
	var footprint := get_building_footprint(pos, size)
	if footprint.is_empty():
		return 0.0
	var total := 0.0
	var valid_count := 0
	for tile_pos in footprint:
		if is_valid_grid_position(tile_pos):
			total += get_resource_layer_value(tile_pos, layer_id)
			valid_count += 1
	if valid_count == 0:
		return 0.0
	return total / float(valid_count)


func _set_resource_layer_value(pos: Vector2i, layer_id: String, value: float) -> void:
	if not is_valid_grid_position(pos):
		return
	if not _resource_layers.has(layer_id):
		_resource_layers[layer_id] = _create_empty_resource_layer()
	_resource_layers[layer_id][pos.x][pos.y] = clampf(value, 0.0, 1.0)


func get_extraction_efficiency(
	pos: Vector2i,
	size: Constants.BuildingSize,
	building_config: BuildingData
) -> float:
	if building_config == null:
		return 1.0
	if RIVER_POWERED_BUILDING_IDS.has(building_config.id):
		return _get_river_power_efficiency(pos, size)
	var layer_id: String = EXTRACTION_LAYER_BY_BUILDING_ID.get(building_config.id, "")
	if layer_id == "":
		return 1.0
	if not _resource_layers.has(layer_id):
		return 1.0
	var layer_value := get_average_resource_layer_value(pos, size, layer_id)
	return clampf(
		MIN_EXTRACTION_EFFICIENCY + layer_value * (MAX_EXTRACTION_EFFICIENCY - MIN_EXTRACTION_EFFICIENCY),
		MIN_EXTRACTION_EFFICIENCY,
		MAX_EXTRACTION_EFFICIENCY
	)


func set_resource_layer_value_for_test(pos: Vector2i, layer_id: String, value: float) -> void:
	_set_resource_layer_value(pos, layer_id, value)


func set_river_tile_for_test(pos: Vector2i) -> void:
	_mark_river_tile(pos)
	_rebuild_river_distance_layer()


func _get_river_power_efficiency(pos: Vector2i, size: Constants.BuildingSize) -> float:
	var strength := get_river_proximity_strength(pos, size)
	return clampf(
		MIN_EXTRACTION_EFFICIENCY + strength * (MAX_EXTRACTION_EFFICIENCY - MIN_EXTRACTION_EFFICIENCY),
		MIN_EXTRACTION_EFFICIENCY,
		MAX_EXTRACTION_EFFICIENCY
	)


func _serialize_resource_layers() -> Dictionary:
	var result := {}
	for layer_id in _resource_layers:
		var values: Array = []
		for x in range(grid_width):
			for y in range(grid_height):
				values.append(float(_resource_layers[layer_id][x][y]))
		result[layer_id] = values
	return result


func _load_resource_layers(data: Dictionary) -> void:
	for layer_id in data:
		var values: Array = data.get(layer_id, [])
		var layer := _create_empty_resource_layer()
		var index := 0
		for x in range(grid_width):
			for y in range(grid_height):
				if index < values.size():
					layer[x][y] = clampf(float(values[index]), 0.0, 1.0)
				index += 1
		_resource_layers[layer_id] = layer


## 获取噪声值
func _get_noise(x: int, y: int, offset_x: float, offset_y: float) -> float:
	var broad := sin((x + offset_x) * 0.055) * cos((y + offset_y) * 0.055) * 0.5 + 0.5
	var regional := sin((x + offset_y) * 0.027 + cos((y + offset_x) * 0.031)) * 0.5 + 0.5
	var detail := sin((x + offset_x) * 0.14) * cos((y + offset_y) * 0.13) * 0.5 + 0.5
	return clampf(broad * 0.62 + regional * 0.28 + detail * 0.1, 0.0, 1.0)


## 根据噪声值确定地形类型
func _determine_tile_type(noise_value: float, _x: int, _y: int) -> Constants.TileType:
	# 水域 - 低洼区域
	if noise_value < water_density:
		return Constants.TileType.WATER

	# 山地 - 高海拔区域
	if noise_value > 1.0 - mountain_density:
		return Constants.TileType.MOUNTAIN

	# 森林 - 中等区域
	if noise_value > 0.4 and noise_value < 0.4 + forest_density:
		return Constants.TileType.FOREST

	# 农田 - 森林附近
	if noise_value > 0.35 and noise_value < 0.4:
		return Constants.TileType.FARMLAND

	# 平原 - 其他区域
	return Constants.TileType.PLAIN


## 确保起始位置是平原
func _ensure_start_position() -> void:
	var center_x: int = grid_width / 2
	var center_y: int = grid_height / 2
	var clear_radius: int = 5

	for x in range(center_x - clear_radius, center_x + clear_radius + 1):
		for y in range(center_y - clear_radius, center_y + clear_radius + 1):
			if is_valid_position(x, y):
				_grid[x][y] = TileDataScript.create(Vector2i(x, y), Constants.TileType.PLAIN)


func _ensure_minimum_water_coverage(height_scores: Dictionary) -> void:
	if grid_width < 20 or grid_height < 20:
		return

	var target_water_tiles := int(ceil(float(grid_width * grid_height) * water_density))
	var current_water_tiles := _count_tile_type(Constants.TileType.WATER)
	if current_water_tiles >= target_water_tiles:
		return

	var candidates: Array = []
	for x in range(grid_width):
		for y in range(grid_height):
			var pos := Vector2i(x, y)
			if _is_start_area_position(pos):
				continue
			var tile := get_tile_at(pos)
			if tile == null or tile.type == Constants.TileType.WATER:
				continue
			candidates.append({
				"position": pos,
				"height": float(height_scores.get(pos, 1.0)),
			})

	candidates.sort_custom(func(a, b): return a["height"] < b["height"])

	var needed_tiles := target_water_tiles - current_water_tiles
	for index in range(mini(needed_tiles, candidates.size())):
		var pos: Vector2i = candidates[index]["position"]
		_grid[pos.x][pos.y] = TileDataScript.create(pos, Constants.TileType.WATER)


func _count_tile_type(tile_type: Constants.TileType) -> int:
	var count := 0
	for x in range(grid_width):
		for y in range(grid_height):
			var tile := get_tile(x, y)
			if tile != null and tile.type == tile_type:
				count += 1
	return count


func _is_start_area_position(pos: Vector2i) -> bool:
	var center := Vector2i(grid_width / 2, grid_height / 2)
	var clear_radius := 5
	return abs(pos.x - center.x) <= clear_radius and abs(pos.y - center.y) <= clear_radius


## 检查位置是否有效
func is_valid_position(x: int, y: int) -> bool:
	return x >= 0 and x < grid_width and y >= 0 and y < grid_height


## 检查网格位置是否有效
func is_valid_grid_position(pos: Vector2i) -> bool:
	return is_valid_position(pos.x, pos.y)


## 获取指定位置的地块数据
func get_tile(x: int, y: int) -> GridTileData:
	if not is_valid_position(x, y):
		return null
	if not has_grid_data():
		return null
	return _grid[x][y]


## 获取指定位置的地块数据
func get_tile_at(pos: Vector2i) -> GridTileData:
	return get_tile(pos.x, pos.y)


## 从世界坐标获取地块数据
func get_tile_from_world(world_pos: Vector3) -> GridTileData:
	var grid_pos := world_to_grid(world_pos)
	return get_tile_at(grid_pos)


## 世界坐标转网格坐标
func world_to_grid(world_pos: Vector3) -> Vector2i:
	return Vector2i(
		floori(world_pos.x / Constants.CELL_SIZE),
		floori(world_pos.z / Constants.CELL_SIZE)
	)


## 网格坐标转世界坐标
func grid_to_world(grid_pos: Vector2i) -> Vector3:
	return Vector3(
		grid_pos.x * Constants.CELL_SIZE,
		0.0,
		grid_pos.y * Constants.CELL_SIZE
	)


## 获取建筑占地中心的世界坐标
func get_building_world_center(grid_pos: Vector2i, size: Constants.BuildingSize) -> Vector3:
	var world_pos := grid_to_world(grid_pos)
	var size_value: int = size + 1
	var half_extent := (size_value * Constants.CELL_SIZE) / 2.0
	return Vector3(
		world_pos.x + half_extent,
		0.0,
		world_pos.z + half_extent
	)


## 检查是否可以在指定位置放置建筑
func can_place_building(pos: Vector2i, size: Constants.BuildingSize) -> bool:
	return bool(get_building_placement_report(pos, size).get("can_place", false))


## 获取建筑占地格列表
func get_building_footprint(pos: Vector2i, size: Constants.BuildingSize) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var size_value: int = size + 1
	for x in range(pos.x, pos.x + size_value):
		for y in range(pos.y, pos.y + size_value):
			tiles.append(Vector2i(x, y))
	return tiles


## 生成道路拖拽路径。斜向终点按“先水平、后竖直”自动转成直角道路。
func get_orthogonal_road_path(start: Vector2i, end: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var current := start
	path.append(current)

	while current.x != end.x:
		current.x += 1 if end.x > current.x else -1
		path.append(current)

	while current.y != end.y:
		current.y += 1 if end.y > current.y else -1
		path.append(current)

	return path


## 将指定地块设为道路
func set_road_tile(pos: Vector2i) -> bool:
	if not is_valid_grid_position(pos):
		return false

	_grid[pos.x][pos.y] = TileDataScript.create(pos, Constants.TileType.ROAD)
	_utility_sources_by_position.erase(pos)
	return true


## 判断指定地块是否为可服务道路
func is_service_road_tile(pos: Vector2i) -> bool:
	var tile := get_tile_at(pos)
	return tile != null and tile.type == Constants.TileType.ROAD


## 判断建筑占地是否贴着可服务道路
func does_footprint_touch_service_road(pos: Vector2i, size: Constants.BuildingSize) -> bool:
	return not _get_adjacent_service_roads_for_footprint(pos, size).is_empty()


## 登记道路网络上的市政服务源
func register_utility_source(pos: Vector2i, utility_type: String) -> bool:
	if not is_service_road_tile(pos):
		return false

	var normalized_type := utility_type.to_lower()
	if not ["power", "water", "sewage"].has(normalized_type):
		return false

	_add_utility_source(pos, normalized_type)
	return true


## 将建筑占地相邻的服务道路登记为市政服务源
func register_utility_source_for_building(
	building_id: String,
	pos: Vector2i,
	size: Constants.BuildingSize,
	utility_type: String
) -> bool:
	var normalized_type := utility_type.to_lower()
	if not ["power", "water", "sewage"].has(normalized_type):
		return false

	var roads := _get_adjacent_service_roads_for_footprint(pos, size)
	if roads.is_empty():
		return false

	var registered_sources: Array = []
	for road_pos in roads:
		_add_utility_source(road_pos, normalized_type)
		registered_sources.append({
			"pos": road_pos,
			"utility_type": normalized_type,
		})

	_utility_source_positions_by_building[building_id] = registered_sources
	return true


## 移除指定建筑登记过的市政服务源
func unregister_utility_sources_for_building(building_id: String) -> void:
	var registered_sources: Array = _utility_source_positions_by_building.get(building_id, [])
	for source in registered_sources:
		var pos: Vector2i = source.get("pos", Vector2i(-1, -1))
		var utility_type: String = source.get("utility_type", "")
		if not _utility_sources_by_position.has(pos):
			continue

		var sources: Dictionary = _utility_sources_by_position.get(pos, {})
		var count := int(sources.get(utility_type, 0)) - 1
		if count > 0:
			sources[utility_type] = count
		else:
			sources.erase(utility_type)

		if sources.is_empty():
			_utility_sources_by_position.erase(pos)
		else:
			_utility_sources_by_position[pos] = sources

	_utility_source_positions_by_building.erase(building_id)


func _add_utility_source(pos: Vector2i, utility_type: String) -> void:
	var sources: Dictionary = _utility_sources_by_position.get(pos, {})
	sources[utility_type] = int(sources.get(utility_type, 0)) + 1
	_utility_sources_by_position[pos] = sources


## 查询建筑占地相邻道路网络的市政服务状态
func get_utility_status_for_footprint(pos: Vector2i, size: Constants.BuildingSize) -> Dictionary:
	var road_positions := _get_connected_service_roads_for_footprint(pos, size)
	var status := {
		"has_road": not road_positions.is_empty(),
		"has_power": false,
		"has_water": false,
		"has_sewage": false,
		"blocked_reasons": [],
	}

	if road_positions.is_empty():
		var blocked_reasons: Array = status.get("blocked_reasons", [])
		blocked_reasons.append("建筑未连接道路")
		status["blocked_reasons"] = blocked_reasons
		_append_missing_utility_reasons(status)
		return status

	for road_pos in road_positions:
		var sources: Dictionary = _utility_sources_by_position.get(road_pos, {})
		if bool(sources.get("power", false)):
			status["has_power"] = true
		if bool(sources.get("water", false)):
			status["has_water"] = true
		if bool(sources.get("sewage", false)):
			status["has_sewage"] = true

	_append_missing_utility_reasons(status)
	return status


## 查询已放置建筑所在道路网络的市政服务状态
func get_utility_status_for_building(building_id: String) -> Dictionary:
	var pos: Variant = get_building_position(building_id)
	if pos == null:
		return {
			"has_road": false,
			"has_power": false,
			"has_water": false,
			"has_sewage": false,
			"blocked_reasons": ["建筑未连接道路", "道路网络未连接发电设施", "道路网络未连接水利设施", "道路网络未连接污水处理设施"],
		}

	var size = _building_sizes.get(building_id, Constants.BuildingSize.SMALL)
	return get_utility_status_for_footprint(pos, size)


func _append_missing_utility_reasons(status: Dictionary) -> void:
	var blocked_reasons: Array = status.get("blocked_reasons", [])
	if not bool(status.get("has_power", false)):
		blocked_reasons.append("道路网络未连接发电设施")
	if not bool(status.get("has_water", false)):
		blocked_reasons.append("道路网络未连接水利设施")
	if not bool(status.get("has_sewage", false)):
		blocked_reasons.append("道路网络未连接污水处理设施")
	status["blocked_reasons"] = blocked_reasons


func _get_adjacent_service_roads_for_footprint(pos: Vector2i, size: Constants.BuildingSize) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var footprint := get_building_footprint(pos, size)
	var footprint_lookup := {}
	for tile_pos in footprint:
		footprint_lookup[tile_pos] = true

	for tile_pos in footprint:
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var neighbor: Vector2i = tile_pos + direction
			if footprint_lookup.has(neighbor):
				continue
			if is_service_road_tile(neighbor) and not result.has(neighbor):
				result.append(neighbor)

	return result


func _get_connected_service_roads_for_footprint(pos: Vector2i, size: Constants.BuildingSize) -> Array[Vector2i]:
	var starts := _get_adjacent_service_roads_for_footprint(pos, size)
	if starts.is_empty():
		return []

	var visited := {}
	var queue: Array[Vector2i] = []
	for road_pos in starts:
		visited[road_pos] = true
		queue.append(road_pos)

	var index := 0
	while index < queue.size():
		var current: Vector2i = queue[index]
		index += 1

		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var neighbor: Vector2i = current + direction
			if visited.has(neighbor) or not is_service_road_tile(neighbor):
				continue
			visited[neighbor] = true
			queue.append(neighbor)

	return queue


## 获取建筑放置报告，供预览高亮和玩家提示使用
func get_building_placement_report(pos: Vector2i, size: Constants.BuildingSize) -> Dictionary:
	var footprint := get_building_footprint(pos, size)
	var blocked_tiles: Array[Vector2i] = []
	var reason := ""
	var size_value: int = size + 1
	var start_tile := get_tile_at(pos)

	if start_tile == null:
		return {
			"can_place": false,
			"reason": "超出地图边界",
			"tiles": footprint,
			"blocked_tiles": footprint,
		}

	if not start_tile.can_build:
		return {
			"can_place": false,
			"reason": _get_tile_block_reason(start_tile),
			"tiles": footprint,
			"blocked_tiles": [pos],
		}

	if size_value > start_tile.max_building_size:
		return {
			"can_place": false,
			"reason": "地形不支持该尺寸",
			"tiles": footprint,
			"blocked_tiles": [pos],
		}

	for tile_pos in footprint:
		var tile := get_tile_at(tile_pos)
		if tile == null:
			blocked_tiles.append(tile_pos)
			if reason == "":
				reason = "超出地图边界"
		elif tile.building_id != "":
			blocked_tiles.append(tile_pos)
			if reason == "":
				reason = "已有建筑占用"
		elif not tile.can_build:
			blocked_tiles.append(tile_pos)
			if reason == "":
				reason = _get_tile_block_reason(tile)

	return {
		"can_place": blocked_tiles.is_empty(),
		"reason": reason,
		"tiles": footprint,
		"blocked_tiles": blocked_tiles,
	}


func _get_tile_block_reason(tile: GridTileData) -> String:
	if tile.building_id != "":
		return "已有建筑占用"

	match tile.type:
		Constants.TileType.WATER:
			return "水域不可建造"
		Constants.TileType.ROAD:
			return "道路不可建造"
		Constants.TileType.BUILDING:
			return "已有建筑占用"
		_:
			return "地形不可建造"


## 放置建筑
func place_building(building_id: String, pos: Vector2i, size: Constants.BuildingSize) -> bool:
	if not can_place_building(pos, size):
		return false

	var size_value: int = size + 1
	for x in range(pos.x, pos.x + size_value):
		for y in range(pos.y, pos.y + size_value):
			get_tile(x, y).place_building(building_id)

	_building_positions[building_id] = pos
	_building_sizes[building_id] = size

	print("[GridManager] Building %s placed at %s" % [building_id, pos])
	return true


## 放置道路，保留道路类型并记录占用归属
func place_road(building_id: String, pos: Vector2i, size: Constants.BuildingSize) -> bool:
	if not can_place_building(pos, size):
		return false

	for tile_pos in get_building_footprint(pos, size):
		set_road_tile(tile_pos)
		var tile := get_tile_at(tile_pos)
		if tile:
			tile.building_id = building_id

	_building_positions[building_id] = pos
	_building_sizes[building_id] = size

	print("[GridManager] Road %s placed at %s" % [building_id, pos])
	return true


## 移除建筑
func remove_building(building_id: String) -> bool:
	var removed := false
	var pos: Variant = _building_positions.get(building_id, null)

	for x in range(grid_width):
		for y in range(grid_height):
			var tile := get_tile(x, y)
			if tile and tile.building_id == building_id:
				tile.remove_building()
				removed = true

	if not removed:
		push_warning("[GridManager] Building not found: %s" % building_id)
		return false

	unregister_utility_sources_for_building(building_id)
	_building_positions.erase(building_id)
	_building_sizes.erase(building_id)

	print("[GridManager] Building %s removed from %s" % [building_id, pos])
	return true


## 从存档恢复建筑占用格，不执行常规放置校验
func restore_building_occupancy(building_id: String, pos: Vector2i, size: Constants.BuildingSize) -> bool:
	var size_value: int = size + 1
	for x in range(pos.x, pos.x + size_value):
		for y in range(pos.y, pos.y + size_value):
			var tile := get_tile(x, y)
			if tile == null:
				push_warning("[GridManager] Cannot restore building %s outside grid at %s" % [building_id, Vector2i(x, y)])
				return false

	for x in range(pos.x, pos.x + size_value):
		for y in range(pos.y, pos.y + size_value):
			get_tile(x, y).place_building(building_id)

	_building_positions[building_id] = pos
	_building_sizes[building_id] = size
	return true


## 从存档恢复道路占用格，保留 ROAD 地块类型
func restore_road_occupancy(building_id: String, pos: Vector2i, size: Constants.BuildingSize) -> bool:
	var size_value: int = size + 1
	for x in range(pos.x, pos.x + size_value):
		for y in range(pos.y, pos.y + size_value):
			var tile := get_tile(x, y)
			if tile == null:
				push_warning("[GridManager] Cannot restore road %s outside grid at %s" % [building_id, Vector2i(x, y)])
				return false

	for x in range(pos.x, pos.x + size_value):
		for y in range(pos.y, pos.y + size_value):
			var tile_pos := Vector2i(x, y)
			set_road_tile(tile_pos)
			var tile := get_tile_at(tile_pos)
			if tile:
				tile.building_id = building_id

	_building_positions[building_id] = pos
	_building_sizes[building_id] = size
	return true


## 获取建筑位置
func get_building_position(building_id: String) -> Variant:
	if _building_positions.has(building_id):
		return _building_positions[building_id]
	return null


## 获取指定区域内的所有地块
func get_tiles_in_area(center: Vector2i, radius: int) -> Array:
	var tiles: Array = []

	for x in range(center.x - radius, center.x + radius + 1):
		for y in range(center.y - radius, center.y + radius + 1):
			var tile := get_tile(x, y)
			if tile:
				tiles.append(tile)

	return tiles


## 获取指定类型的所有地块
func get_tiles_by_type(tile_type: Constants.TileType) -> Array:
	var tiles: Array = []

	for x in range(grid_width):
		for y in range(grid_height):
			if _grid[x][y].type == tile_type:
				tiles.append(_grid[x][y])

	return tiles


## 获取两个位置之间的距离
func get_distance(a: Vector2i, b: Vector2i) -> float:
	return sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2))


## 获取指定位置周围指定类型的地块数量
func get_nearby_tile_count(center: Vector2i, tile_type: Constants.TileType, radius: int) -> int:
	var count: int = 0

	for x in range(center.x - radius, center.x + radius + 1):
		for y in range(center.y - radius, center.y + radius + 1):
			var tile := get_tile(x, y)
			if tile and tile.type == tile_type:
				count += 1

	return count


## 获取网格存档数据
func get_grid_save_data() -> Dictionary:
	var tiles_data: Array = []

	for x in range(grid_width):
		for y in range(grid_height):
			var tile: GridTileData = _grid[x][y]
			# 只保存非默认地形或有建筑的地块
			if tile.type != Constants.TileType.PLAIN or tile.building_id != "":
				tiles_data.append(tile.to_dict())

	return {
		"width": grid_width,
		"height": grid_height,
		"seed": seed_value,
		"map_id": current_map_id,
		"resource_layers": _serialize_resource_layers(),
		"tiles": tiles_data
	}


## 从存档数据加载
func load_from_dict(data: Dictionary) -> void:
	var width: int = data.get("width", Constants.INITIAL_GRID_SIZE)
	var height: int = data.get("height", Constants.INITIAL_GRID_SIZE)
	current_map_id = data.get("map_id", "default_map")
	current_map_definition = null
	seed_value = data.get("seed", 0)

	initialize_grid_with_size(width, height)
	if data.has("resource_layers"):
		_load_resource_layers(data.get("resource_layers", {}))

	# 应用保存的地块数据
	var tiles_data: Array = data.get("tiles", [])
	for tile_dict in tiles_data:
		var tile := TileDataScript.from_dict(tile_dict)
		if is_valid_grid_position(tile.position):
			_grid[tile.position.x][tile.position.y] = tile
			if tile.building_id != "":
				_building_positions[tile.building_id] = tile.position

	_rebuild_river_distance_layer()
