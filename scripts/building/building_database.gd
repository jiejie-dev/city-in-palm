extends Node
## 建筑配置数据库

# 所有建筑配置
var _buildings: Dictionary = {}  # id -> BuildingData


func _ready() -> void:
	_load_buildings()


## 加载所有建筑配置
func _load_buildings() -> void:
	var dir_path := "res://resources/buildings/"

	if not DirAccess.dir_exists_absolute(dir_path):
		push_warning("[BuildingDatabase] Buildings directory not found: %s" % dir_path)
		return

	var dir := DirAccess.open(dir_path)
	if dir:
		dir.list_dir_begin()
		var file_name := dir.get_next()

		while file_name != "":
			if file_name.ends_with(".tres") or file_name.ends_with(".res"):
				var resource = load(dir_path + file_name)
				if resource is BuildingData:
					var building_data: BuildingData = resource
					if building_data.id != "":
						_buildings[building_data.id] = building_data
					else:
						push_warning("[BuildingDatabase] Building has no ID: %s" % file_name)
			file_name = dir.get_next()

		dir.list_dir_end()

	print("[BuildingDatabase] Loaded %d buildings" % _buildings.size())


## 获取建筑配置
static func get_building_config(id: String) -> BuildingData:
	var instance := _get_instance()
	if instance and instance._buildings.has(id):
		return instance._buildings[id]
	push_warning("[BuildingDatabase] Building not found: %s" % id)
	return null


## 获取指定分类的所有建筑
static func get_buildings_by_category(category: Constants.BuildingCategory) -> Array:
	var instance := _get_instance()
	if not instance:
		return []

	var result: Array = []
	for building in instance._buildings.values():
		if building.category == category:
			result.append(building)
	return result


## 获取所有可建造的建筑
static func get_available_buildings(city_level: int, researched_techs: Array) -> Array:
	var instance := _get_instance()
	if not instance:
		return []

	var result: Array = []
	for building in instance._buildings.values():
		if _is_building_available(building, city_level, researched_techs):
			result.append(building)
	return result


## 检查建筑是否可用
static func _is_building_available(config: BuildingData, city_level: int, researched_techs: Array) -> bool:
	if config.required_city_level > city_level:
		return false

	for tech in config.required_technologies:
		if tech not in researched_techs:
			return false

	return true


## 获取单例实例
static func _get_instance() -> Node:
	return Engine.get_main_loop().root.get_node_or_null("BuildingDatabase")
