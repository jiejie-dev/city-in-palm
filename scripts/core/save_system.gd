extends Node
## 存档管理器 - 处理游戏数据的保存和加载

const SAVE_DIR = "user://save/"
const SAVE_PREFIX = "save_"
const MAX_SLOTS = 5

var _last_loaded_save_data: Dictionary = {}


func _ready() -> void:
	# 确保存档目录存在
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)


## 保存游戏
func save_game(save_id: String = "autosave", options: Dictionary = {}) -> bool:
	var previous_city_name := GameManager.city_name
	if options.has("city_name"):
		var custom_name := str(options.get("city_name", "")).strip_edges()
		if not custom_name.is_empty():
			GameManager.city_name = custom_name

	EventSystem.publish(GameEvents.GAME_SAVING, {
		"save_id": save_id,
	})

	var save_data := _create_save_data()
	var json_string := JSON.stringify(save_data, "\t")
	var file_path := SAVE_DIR + SAVE_PREFIX + save_id + ".json"

	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file:
		file.store_string(json_string)
		file.close()
		print("[SaveSystem] Game saved to: %s" % file_path)
		EventSystem.publish(GameEvents.GAME_SAVED, {
			"save_id": save_id,
			"file_path": file_path,
		})
		return true

	if options.has("city_name"):
		GameManager.city_name = previous_city_name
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
			_last_loaded_save_data = save_data.duplicate(true)
			_apply_save_data(save_data)
			_notify_game_loaded(save_data)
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


func get_save_info(save_id: String) -> Dictionary:
	return _get_save_info(SAVE_DIR + SAVE_PREFIX + save_id + ".json")


func get_standard_save_slots() -> Array:
	var slots: Array[Dictionary] = [
		{"id": "autosave", "label": "自动存档"},
		{"id": "quicksave", "label": "快速存档"},
	]

	for index in range(1, MAX_SLOTS + 1):
		slots.append({
			"id": "slot_%d" % index,
			"label": "手动槽 %d" % index,
		})

	return slots


func format_game_duration(game_time: float) -> String:
	var total_minutes := maxi(0, int(floor(game_time)))
	var day := int(total_minutes / (24 * 60)) + 1
	var minute_of_day := total_minutes % (24 * 60)
	var hours := int(minute_of_day / 60)
	var minutes := minute_of_day % 60
	return "第 %d 天 %02d:%02d" % [day, hours, minutes]


func format_save_summary(save_info: Dictionary) -> String:
	var city_name: String = save_info.get("city_name", "未命名城市")
	var city_level: int = int(save_info.get("city_level", 1))
	var population: int = int(save_info.get("population", 0))
	var max_population: int = int(save_info.get("max_population", 0))
	var building_count: int = int(save_info.get("building_count", 0))
	var game_time: float = float(save_info.get("game_time", 0.0))

	return "%s Lv.%d | 人口 %d/%d | 建筑 %d | %s" % [
		city_name,
		city_level,
		population,
		max_population,
		building_count,
		format_game_duration(game_time),
	]


func format_save_timestamp(save_time: int) -> String:
	if save_time <= 0:
		return "—"
	var dt := Time.get_datetime_dict_from_unix_time(save_time)
	return "%04d-%02d-%02d %02d:%02d" % [dt.year, dt.month, dt.day, dt.hour, dt.minute]


func format_save_detail_lines(save_info: Dictionary, slot_label: String = "") -> PackedStringArray:
	var lines := PackedStringArray()
	if not slot_label.is_empty():
		lines.append("槽位：%s" % slot_label)

	if save_info.is_empty():
		lines.append("状态：空槽")
		lines.append("选择此槽位后，将写入当前城市进度。")
		return lines

	lines.append("城市：%s" % save_info.get("city_name", "未命名城市"))
	lines.append(
		"等级：Lv.%d" % int(save_info.get("city_level", 1))
	)
	lines.append(
		"人口：%d / %d" % [
			int(save_info.get("population", 0)),
			int(save_info.get("max_population", 0)),
		]
	)
	lines.append("发展度：%d" % int(save_info.get("development_xp", 0)))
	lines.append("建筑数量：%d" % int(save_info.get("building_count", 0)))
	lines.append("游戏时间：%s" % format_game_duration(float(save_info.get("game_time", 0.0))))
	lines.append("保存时间：%s" % format_save_timestamp(int(save_info.get("save_time", 0))))
	return lines


func get_last_loaded_save_data() -> Dictionary:
	return _last_loaded_save_data.duplicate(true)


func get_pending_view_state() -> Dictionary:
	if _last_loaded_save_data.is_empty():
		return {}

	var view_state: Variant = _last_loaded_save_data.get("view_state", {})
	return view_state if view_state is Dictionary else {}


func clear_last_loaded_save_data() -> void:
	_last_loaded_save_data.clear()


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
		"production_chains": [],
		"researched_techs": [],
		"research_state": {},
		"market_state": {},
		"city_level_state": {},
		"tutorial_objectives": {},
		"view_state": {},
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

	if ResearchManager:
		data["research_state"] = ResearchManager.get_research_save_data()
		data["researched_techs"] = ResearchManager.researched_techs.duplicate()

	if MarketManager:
		data["market_state"] = MarketManager.get_market_save_data()

	if CityLevelManager:
		data["city_level_state"] = CityLevelManager.get_save_data()

	var tutorial_data := _get_tutorial_objectives_save_data()
	if not tutorial_data.is_empty():
		data["tutorial_objectives"] = tutorial_data

	data["view_state"] = _get_view_state_save_data()

	return data


func _get_tutorial_objectives_save_data() -> Dictionary:
	var current_scene := get_tree().current_scene
	if not current_scene:
		return {}

	var hud := current_scene.get_node_or_null("HUD")
	if hud and hud.has_method("get_tutorial_save_data"):
		var data = hud.call("get_tutorial_save_data")
		if data is Dictionary:
			return data
	return {}


func _get_view_state_save_data() -> Dictionary:
	var current_scene := get_tree().current_scene
	if current_scene and current_scene.has_method("get_view_state_save_data"):
		var data = current_scene.call("get_view_state_save_data")
		if data is Dictionary:
			return data
	return {}


## 应用存档数据
func _apply_save_data(save_data: Dictionary) -> void:
	# 恢复游戏时间
	GameManager.game_time = save_data.get("game_time", 0.0)
	GameManager.city_name = save_data.get("city_name", "")
	GameManager.city_level = CityLevelManager.migrate_legacy_city_level(
		int(save_data.get("city_level", 1))
	)
	GameManager.population = save_data.get("population", 0)
	GameManager.max_population = save_data.get("max_population", 0)
	GameManager._last_maintenance_day = save_data.get("last_maintenance_day", -1)

	# 恢复网格
	if GridManager and save_data.has("grid"):
		GridManager.load_from_dict(save_data["grid"])

	# 恢复资源
	if ResourceManager:
		ResourceManager.load_from_dict(save_data.get("resources", {}))

	# 恢复建筑
	if BuildingManager:
		BuildingManager.load_from_array(save_data.get("buildings", []))

	# 恢复生产链
	if ProductionManager:
		ProductionManager.load_from_array(save_data.get("production_chains", []))

	if ResearchManager:
		if save_data.has("research_state"):
			ResearchManager.load_from_dict(save_data.get("research_state", {}))
		elif save_data.has("researched_techs"):
			ResearchManager.load_from_dict({
				"researched_techs": save_data.get("researched_techs", []),
			})

	if MarketManager and save_data.has("market_state"):
		MarketManager.load_from_dict(save_data.get("market_state", {}))

	if CityLevelManager:
		if save_data.has("city_level_state"):
			CityLevelManager.load_from_dict(save_data.get("city_level_state", {}))
		else:
			CityLevelManager.recalculate_from_existing_city()
		CityLevelManager.sync_and_try_advance()

	var view_state: Dictionary = save_data.get("view_state", {})
	if view_state.has("time_scale"):
		GameManager.set_time_scale(float(view_state.get("time_scale", GameManager.time_scale)))


## 通知场景读档完成
func _notify_game_loaded(save_data: Dictionary) -> void:
	EventSystem.publish(GameEvents.GAME_LOADED, save_data)

	var current_scene := get_tree().current_scene
	if not current_scene:
		return
	var placer := current_scene.get_node_or_null("BuildingPlacer")
	if placer and placer.has_method("rebuild_building_objects"):
		placer.call("rebuild_building_objects")

	var view_state: Dictionary = save_data.get("view_state", {})
	if view_state.is_empty():
		return

	# 主菜单读档时当前场景还不是 game_scene，改由 game_scene._ready 恢复视图状态。
	if (
		current_scene.has_method("apply_view_state_save_data")
		and current_scene.has_method("get_view_state_save_data")
	):
		current_scene.call_deferred("apply_view_state_save_data", view_state)


## 获取存档信息
func _get_save_info(file_path: String) -> Dictionary:
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file:
		var json_string := file.get_as_text()
		file.close()

		var json := JSON.new()
		if json.parse(json_string) == OK:
			var data: Dictionary = json.data
			var city_level_state: Dictionary = data.get("city_level_state", {})
			return {
				"save_id": file_path.get_file().trim_prefix(SAVE_PREFIX).trim_suffix(".json"),
				"city_name": data.get("city_name", "Unknown"),
				"city_level": data.get("city_level", 1),
				"population": data.get("population", 0),
				"max_population": data.get("max_population", 0),
				"building_count": data.get("buildings", []).size(),
				"game_time": data.get("game_time", 0.0),
				"save_time": data.get("save_time", 0),
				"development_xp": city_level_state.get("development_xp", 0),
			}
	return {}
