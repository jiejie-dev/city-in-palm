class_name TerrainHeight
extends RefCounted
## 地形高度与元数据工具，供 GridVisualizer 与 BuildingPlacer 共用。

const TILE_TYPE_COUNT := 8


static func get_surface_height(x: int, y: int, tile: GridTileData) -> float:
	var world_x := (float(x) + 0.5) * Constants.CELL_SIZE
	var world_z := (float(y) + 0.5) * Constants.CELL_SIZE
	return get_height_at_world(world_x, world_z, tile)


static func get_corner_height(grid_x: int, grid_y: int) -> float:
	return get_visual_corner_height(grid_x, grid_y)


## 可视化用地形高度：草皮区连续噪声，避免 10 米格线处法线/明暗突变
static func get_visual_corner_height(grid_x: int, grid_y: int) -> float:
	var world_x := float(grid_x) * Constants.CELL_SIZE
	var world_z := float(grid_y) * Constants.CELL_SIZE
	var tile := _pick_land_reference_tile(grid_x, grid_y)
	if tile == null:
		return 0.0

	if tile.type == Constants.TileType.WATER and not tile.is_river:
		return -0.45

	if tile.is_river:
		return -0.18

	if tile.type == Constants.TileType.MOUNTAIN:
		return get_height_at_world(world_x, world_z, tile)

	# 平原/森林/农田：可视化用近乎平坦的连续高度，避免格线阴影
	return _grass_height_world(world_x, world_z)


static func get_grass_height_at_world(world_x: float, world_z: float) -> float:
	var tile_x := int(floor(world_x / Constants.CELL_SIZE))
	var tile_y := int(floor(world_z / Constants.CELL_SIZE))
	if not GridManager.is_valid_grid_position(Vector2i(tile_x, tile_y)):
		return 0.0

	var tile := GridManager.get_tile_at(Vector2i(tile_x, tile_y))
	if tile == null:
		return 0.0

	if tile.type == Constants.TileType.WATER and not tile.is_river:
		return -0.45

	if tile.is_river:
		return -0.18

	if tile.type == Constants.TileType.MOUNTAIN:
		return get_height_at_world(world_x, world_z, tile)

	return _grass_height_world(world_x, world_z)


static func _grass_height_world(world_x: float, world_z: float) -> float:
	var noise := _height_noise_world(world_x, world_z)
	return noise * 0.04


static func get_height_at_world(world_x: float, world_z: float, tile: GridTileData) -> float:
	if tile == null:
		return 0.0

	if tile.type == Constants.TileType.WATER:
		return -0.45

	if tile.is_river:
		return -0.18

	var noise := _height_noise_world(world_x, world_z)
	match tile.type:
		Constants.TileType.MOUNTAIN:
			return 2.5 + noise * 5.5
		Constants.TileType.FOREST:
			return 0.08 + noise * 0.35
		Constants.TileType.FARMLAND:
			return 0.04 + noise * 0.12
		Constants.TileType.PLAIN:
			return noise * 0.18
		Constants.TileType.ROAD, Constants.TileType.BUILDING:
			return 0.02
		_:
			return noise * 0.1


static func get_urban_terrain_y(grid_pos: Vector2i) -> float:
	return get_road_base_y(grid_pos)


static func get_urban_terrain_y_for_footprint(origin: Vector2i, size: Constants.BuildingSize) -> float:
	var size_value: int = size + 1
	var max_h := 0.0
	for dx in range(size_value + 1):
		for dy in range(size_value + 1):
			max_h = maxf(max_h, get_corner_height(origin.x + dx, origin.y + dy))
	return max_h


static func get_platform_bottom_y(grid_pos: Vector2i) -> float:
	return get_urban_terrain_y(grid_pos) + UrbanWalkwaySpec.URBAN_LIFT


static func get_platform_bottom_y_for_footprint(origin: Vector2i, size: Constants.BuildingSize) -> float:
	return get_urban_terrain_y_for_footprint(origin, size) + UrbanWalkwaySpec.URBAN_LIFT


static func get_walkable_y(grid_pos: Vector2i) -> float:
	return get_urban_terrain_y(grid_pos) + UrbanWalkwaySpec.WALKABLE_Y_OFFSET


static func get_walkable_y_for_footprint(origin: Vector2i, size: Constants.BuildingSize) -> float:
	return get_urban_terrain_y_for_footprint(origin, size) + UrbanWalkwaySpec.WALKABLE_Y_OFFSET


static func get_road_base_y(grid_pos: Vector2i) -> float:
	var max_h := 0.0
	for dx in range(2):
		for dy in range(2):
			max_h = maxf(max_h, get_corner_height(grid_pos.x + dx, grid_pos.y + dy))
	return max_h


static func get_tile_uv2(tile: GridTileData) -> Vector2:
	if tile == null:
		return Vector2.ZERO
	var type_index := clampi(int(tile.type), 0, TILE_TYPE_COUNT - 1)
	return Vector2(float(type_index) / float(TILE_TYPE_COUNT), 1.0 if tile.is_river else 0.0)


static func _pick_land_reference_tile(grid_x: int, grid_y: int) -> GridTileData:
	var candidates := [
		Vector2i(grid_x - 1, grid_y - 1),
		Vector2i(grid_x, grid_y - 1),
		Vector2i(grid_x - 1, grid_y),
		Vector2i(grid_x, grid_y),
	]
	for pos in candidates:
		if not GridManager.is_valid_grid_position(pos):
			continue
		var tile := GridManager.get_tile_at(pos)
		if tile == null:
			continue
		if tile.type == Constants.TileType.WATER and not tile.is_river:
			continue
		if tile.type == Constants.TileType.ROAD or tile.type == Constants.TileType.BUILDING:
			return GridTileData.create(pos, Constants.TileType.PLAIN)
		return tile
	return null


static func _height_noise_world(world_x: float, world_z: float) -> float:
	var value := sin(world_x * 0.073 + world_z * 0.041) * 0.5
	value += sin(world_x * 0.019 - world_z * 0.027) * 0.35
	value += cos((world_x + world_z) * 0.011) * 0.15
	return clampf(value * 0.5 + 0.5, 0.0, 1.0)


static func _height_noise(x: int, y: int) -> float:
	return _height_noise_world(float(x) * Constants.CELL_SIZE, float(y) * Constants.CELL_SIZE)
