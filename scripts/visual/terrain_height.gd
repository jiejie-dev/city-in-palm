class_name TerrainHeight
extends RefCounted
## 地形高度与元数据工具，供 GridVisualizer 与 BuildingPlacer 共用。

const TILE_TYPE_COUNT := 8


static func get_surface_height(x: int, y: int, tile: GridTileData) -> float:
	if tile == null:
		return 0.0

	if tile.type == Constants.TileType.WATER:
		return -0.45

	if tile.is_river:
		return -0.18

	match tile.type:
		Constants.TileType.MOUNTAIN:
			return 2.5 + _height_noise(x, y) * 5.5
		Constants.TileType.FOREST:
			return 0.08 + _height_noise(x, y) * 0.35
		Constants.TileType.FARMLAND:
			return 0.04 + _height_noise(x, y) * 0.12
		Constants.TileType.PLAIN:
			return _height_noise(x, y) * 0.18
		Constants.TileType.ROAD, Constants.TileType.BUILDING:
			return 0.02
		_:
			return _height_noise(x, y) * 0.1


static func get_tile_uv2(tile: GridTileData) -> Vector2:
	if tile == null:
		return Vector2.ZERO
	var type_index := clampi(int(tile.type), 0, TILE_TYPE_COUNT - 1)
	return Vector2(float(type_index) / float(TILE_TYPE_COUNT), 1.0 if tile.is_river else 0.0)


static func _height_noise(x: int, y: int) -> float:
	var value := sin(float(x) * 0.73 + float(y) * 0.41) * 0.5
	value += sin(float(x) * 0.19 - float(y) * 0.27) * 0.35
	value += cos(float(x + y) * 0.11) * 0.15
	return clampf(value * 0.5 + 0.5, 0.0, 1.0)
