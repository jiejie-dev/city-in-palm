extends Node
## 存档管理器 - 处理游戏数据的保存和加载

const ProductionChainInstanceScript = preload("res://scripts/production/production_chain_instance.gd")
const SAVE_DIR = "user://save/"
const SAVE_PREFIX = "save_"
const MAX_SLOTS = 5


func _ready() -> void:
	# 确保存档目录存在
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)


## 保存游戏
func save_game(save_id: String = "autosave") -> bool:
	var save_data := _create_save_data()
	var json_string := JSON.stringify(save_data, "\t")
	var file_path := SAVE_DIR + SAVE_PREFIX + save_id + ".json"

	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file:
		file.store_string(json_string)
		file.close()
		print("[SaveSystem] Game saved to: %s" % file_path)
		return true
	else:
		push_error("[SaveSystem] Failed to save game: %s" % file_path)
		return false


## 自动存档
func auto_save() -> void:
	save_game("autosave")


## 加载游戏
func load_game(save_id: String) -> bool:
	var file_path := SAVE_DIR + SAVE_PREFIX + save_id + ".json"

	if not FileAccess.file_exists(file_path):
		push_warning("[SaveSystem] Save file not found: %s" % file_path)
		return false

	var file := FileAccess.open(file_path, FileAccess.READ)
	if file:
		var json_string := file.get_as_text()
		file.close()

		var json := JSON.new()
		var error := json.parse(json_string)
		if error == OK:
			var save_data: Dictionary = json.data
			_apply_save_data(save_data)
			print("[SaveSystem] Game loaded from: %s" % file_path)
			return true
		else:
			push_error("[SaveSystem] Failed to parse save file")
			return false
	else:
		push_error("[SaveSystem] Failed to open save file")
		return false


## 删除存档
func delete_save(save_id: String) -> bool:
	var file_path := SAVE_DIR + SAVE_PREFIX + save_id + ".json"

	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(file_path)
		print("[SaveSystem] Save deleted: %s" % file_path)
		return true
	return false


## 获取所有存档信息
func get_all_saves() -> Array:
	var saves: Array = []
	var dir := DirAccess.open(SAVE_DIR)

	if dir:
		dir.list_dir_begin()
		var file_name := dir.get_next()

		while file_name != "":
			if file_name.begins_with(SAVE_PREFIX) and file_name.ends_with(".json"):
				var save_info := _get_save_info(SAVE_DIR + file_name)
				if not save_info.is_empty():
					saves.append(save_info)
			file_name = dir.get_next()

		dir.list_dir_end()

	# 按保存时间排序
	saves.sort_custom(func(a, b): return a.get("save_time", 0) > b.get("save_time", 0))
	return saves


## 检查存档是否存在
func save_exists(save_id: String) -> bool:
	var file_path := SAVE_DIR + SAVE_PREFIX + save_id + ".json"
	return FileAccess.file_exists(file_path)


## 创建存档数据
func _create_save_data() -> Dictionary:
	var data := {
		"save_version": "1.0.0",
		"save_time": int(Time.get_unix_time_from_system()),
		"game_time": GameManager.game_time,
		"city_name": GameManager.city_name,
		"city_level": GameManager.city_level,
		"population": GameManager.population,
		"max_population": GameManager.max_population,
		"last_maintenance_day": GameManager._last_maintenance_day,
		"resources": {},
		"buildings": [],
		"grid": {},
		"production_chains": []
	}

	# 资源数据
	if ResourceManager:
		data["resources"] = ResourceManager.get_all_resources_dict()

	# 建筑数据
	if BuildingManager:
		data["buildings"] = BuildingManager.get_all_buildings_array()

	# 网格数据
	if GridManager:
		data["grid"] = GridManager.get_grid_save_data()

	# 生产链数据
	if ProductionManager:
		var chains: Array = []
		for chain in ProductionManager.get_all_active_chains().values():
			chains.append(chain.to_dict())
		data["production_chains"] = chains

	return data


## 应用存档数据
func _apply_save_data(save_data: Dictionary) -> void:
	# 恢复游戏时间
	GameManager.game_time = save_data.get("game_time", 0.0)
	GameManager.city_name = save_data.get("city_name", "")
	GameManager.city_level = save_data.get("city_level", 1)
	GameManager.population = save_data.get("population", 0)
	GameManager.max_population = save_data.get("max_population", 0)
	GameManager._last_maintenance_day = save_data.get("last_maintenance_day", -1)

	# 恢复网格
	if GridManager and save_data.has("grid"):
		GridManager.load_from_dict(save_data["grid"])

	# 恢复资源
	if ResourceManager and save_data.has("resources"):
		ResourceManager.load_from_dict(save_data["resources"])

	# 恢复建筑
	if BuildingManager and save_data.has("buildings"):
		BuildingManager.load_from_array(save_data["buildings"])

	# 恢复生产链
	if ProductionManager and save_data.has("production_chains"):
		_load_production_chains(save_data["production_chains"])


## 加载生产链数据
func _load_production_chains(chains_data: Array) -> void:
	for chain_dict in chains_data:
		var instance := ProductionChainInstanceScript.from_dict(chain_dict)
		var instance_id := "%s_%s" % [instance.building_id, instance.config_id]
		ProductionManager.get_all_active_chains()[instance_id] = instance


## 获取存档信息
func _get_save_info(file_path: String) -> Dictionary:
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file:
		var json_string := file.get_as_text()
		file.close()

		var json := JSON.new()
		if json.parse(json_string) == OK:
			var data: Dictionary = json.data
			return {
				"save_id": file_path.get_file().trim_prefix(SAVE_PREFIX).trim_suffix(".json"),
				"city_name": data.get("city_name", "Unknown"),
				"city_level": data.get("city_level", 1),
				"game_time": data.get("game_time", 0.0),
				"save_time": data.get("save_time", 0)
			}
	return {}
