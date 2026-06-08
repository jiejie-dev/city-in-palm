class_name GridTileData
extends RefCounted
## 地块数据

var position: Vector2i
var type: Constants.TileType
var can_build: bool
var build_speed_bonus: float
var resource_bonus: float
var max_building_size: int

## 地块上的建筑ID（如果有）
var building_id: String = ""

## 是否为河流（连续水道，区别于湖泊/池塘）
var is_river: bool = false


## 工厂方法：创建地块
static func create(pos: Vector2i, tile_type: Constants.TileType) -> GridTileData:
	var tile := GridTileData.new()
	tile.position = pos
	tile.type = tile_type
	tile._init_properties(tile_type)
	return tile


## 初始化属性
func _init_properties(tile_type: Constants.TileType) -> void:
	match tile_type:
		Constants.TileType.EMPTY, Constants.TileType.PLAIN:
			can_build = true
			build_speed_bonus = 1.0
			resource_bonus = 1.0
			max_building_size = 4

		Constants.TileType.FOREST:
			can_build = true
			build_speed_bonus = 0.8
			resource_bonus = 1.5
			max_building_size = 3

		Constants.TileType.MOUNTAIN:
			can_build = true
			build_speed_bonus = 0.5
			resource_bonus = 2.0
			max_building_size = 2

		Constants.TileType.WATER:
			can_build = false
			build_speed_bonus = 0.0
			resource_bonus = 1.0
			max_building_size = 0

		Constants.TileType.FARMLAND:
			can_build = true
			build_speed_bonus = 1.2
			resource_bonus = 2.0
			max_building_size = 3

		Constants.TileType.ROAD:
			can_build = false
			build_speed_bonus = 1.0
			resource_bonus = 1.0
			max_building_size = 0

		Constants.TileType.BUILDING:
			can_build = false
			build_speed_bonus = 1.0
			resource_bonus = 1.0
			max_building_size = 0

		_:
			can_build = true
			build_speed_bonus = 1.0
			resource_bonus = 1.0
			max_building_size = 4


## 检查是否可以放置指定大小的建筑
func can_place_building(size: Constants.BuildingSize) -> bool:
	if not can_build:
		return false

	var size_value: int = size + 1
	return size_value <= max_building_size


## 放置建筑
func place_building(p_building_id: String) -> void:
	building_id = p_building_id
	type = Constants.TileType.BUILDING
	can_build = false


## 移除建筑
func remove_building() -> void:
	building_id = ""
	type = Constants.TileType.PLAIN
	_init_properties(type)


## 转换为存档字典
func to_dict() -> Dictionary:
	return {
		"x": position.x,
		"y": position.y,
		"type": type,
		"building_id": building_id,
		"is_river": is_river,
	}


## 从存档字典创建
static func from_dict(data: Dictionary) -> GridTileData:
	var pos := Vector2i(data.get("x", 0), data.get("y", 0))
	var tile_type: Constants.TileType = data.get("type", 0) as Constants.TileType
	var tile := GridTileData.create(pos, tile_type)
	tile.building_id = data.get("building_id", "")
	tile.is_river = bool(data.get("is_river", false))
	return tile
