extends Node
## 建筑管理器 - 管理所有建筑的创建、升级、拆除

const BuildingInstanceScript = preload("res://scripts/building/building_instance.gd")

const ROAD_BUILDING_IDS := {
	"dirt_road": true,
	"stone_road": true,
	"asphalt_road": true,
}

const POWER_SOURCE_BUILDING_IDS := {
	"power_plant": true,
	"small_coal_power_plant": true,
	"gas_power_plant": true,
	"onshore_wind_turbine": true,
	"solar_power_station": true,
	"small_hydroelectric_plant": true,
	"geothermal_power_station": true,
	"nuclear_power_plant": true,
}

const WATER_SOURCE_BUILDING_IDS := {
	"water_well": true,
}

const SEWAGE_SOURCE_BUILDING_IDS := {
	"wastewater_outlet": true,
	"wastewater_treatment_plant": true,
	"advanced_wastewater_treatment_plant": true,
}

# 所有建筑实例
var _buildings: Dictionary = {}  # building_id -> BuildingInstance

# 正在建造中的建筑
var _construction_queue: Array = []  # building_id列表


## 获取所有建筑
func get_all_buildings() -> Dictionary:
	return _buildings


## 获取建筑数量
func get_building_count() -> int:
	return _buildings.size()


## 重置建筑运行时状态
func reset() -> void:
	_buildings.clear()
	_construction_queue.clear()


func _process(delta: float) -> void:
	# 更新建造进度
	_update_construction(delta)


## 检查是否可以建造指定建筑
func can_build(config_id: String, pos: Vector2i) -> bool:
	return bool(get_build_placement_report(config_id, pos).get("can_place", false))


## 获取建造放置报告，包含地块和资源检查结果
func get_build_placement_report(config_id: String, pos: Vector2i) -> Dictionary:
	var config := BuildingDatabase.get_building_config(config_id)
	if not config:
		return {
			"can_place": false,
			"reason": "建筑配置不存在",
			"tiles": [],
			"blocked_tiles": [],
			"config_id": config_id,
			"building_name": config_id,
		}

	var unlock_reason := _get_building_unlock_block_reason(config)
	if unlock_reason != "":
		return {
			"can_place": false,
			"reason": unlock_reason,
			"tiles": [],
			"blocked_tiles": [],
			"config_id": config_id,
			"building_name": config.building_name,
		}

	var report: Dictionary = GridManager.get_building_placement_report(pos, config.size)
	report["config_id"] = config_id
	report["building_name"] = config.building_name

	if bool(report.get("can_place", false)) and _requires_adjacent_service_road(config):
		if not GridManager.does_footprint_touch_service_road(pos, config.size):
			report["can_place"] = false
			report["reason"] = "建筑必须建在道路两旁"

	if bool(report.get("can_place", false)) and GridManager.has_method("building_requires_river_access"):
		if GridManager.building_requires_river_access(config.id):
			var max_distance := GridManager.get_river_access_max_distance(config.id)
			if not GridManager.footprint_has_river_access(pos, config.size, max_distance):
				report["can_place"] = false
				report["reason"] = "建筑需要邻近河流"

	if bool(report.get("can_place", false)):
		var missing_reason := _get_missing_build_cost_reason(config)
		if missing_reason != "":
			report["can_place"] = false
			report["reason"] = missing_reason

	return report


func _requires_adjacent_service_road(config: BuildingData) -> bool:
	return not (
		_is_road_config(config)
		or config.category == Constants.BuildingCategory.POWER
		or config.category == Constants.BuildingCategory.WATER
	)


func is_road_config_id(config_id: String) -> bool:
	return ROAD_BUILDING_IDS.has(config_id)


func _is_road_config(config: BuildingData) -> bool:
	return ROAD_BUILDING_IDS.has(config.id)


func find_recommended_build_position(
	config_id: String,
	preferred_pos: Vector2i = Vector2i(-1, -1),
	max_radius: int = 12
) -> Dictionary:
	var config := BuildingDatabase.get_building_config(config_id)
	if not config:
		return {
			"can_place": false,
			"reason": "建筑配置不存在",
			"tiles": [],
			"blocked_tiles": [],
			"config_id": config_id,
			"building_name": config_id,
		}
	if not GridManager.has_grid_data():
		return {
			"can_place": false,
			"reason": "地图尚未初始化",
			"tiles": [],
			"blocked_tiles": [],
			"config_id": config_id,
			"building_name": config.building_name,
		}

	var origin := preferred_pos
	if origin.x < 0 or origin.y < 0:
		origin = Vector2i(GridManager.grid_width / 2, GridManager.grid_height / 2)

	for radius in range(maxi(0, max_radius) + 1):
		for x in range(origin.x - radius, origin.x + radius + 1):
			for y in range(origin.y - radius, origin.y + radius + 1):
				if radius > 0 and abs(x - origin.x) != radius and abs(y - origin.y) != radius:
					continue
				var candidate := Vector2i(x, y)
				var report := get_build_placement_report(config_id, candidate)
				if bool(report.get("can_place", false)):
					report["recommended_position"] = candidate
					report["is_recommended"] = true
					return report

	return {
		"can_place": false,
		"reason": "附近没有可建造地块",
		"tiles": [],
		"blocked_tiles": [],
		"config_id": config_id,
		"building_name": config.building_name,
	}


func get_road_path_placement_report(config_id: String, start: Vector2i, end: Vector2i) -> Dictionary:
	var config := BuildingDatabase.get_building_config(config_id)
	if not config:
		return {
			"can_place": false,
			"can_anchor": false,
			"reason": "建筑配置不存在",
			"tiles": [],
			"buildable_tiles": [],
			"existing_road_tiles": [],
			"blocked_tiles": [],
			"config_id": config_id,
			"building_name": config_id,
		}
	if not _is_road_config(config):
		return {
			"can_place": false,
			"can_anchor": false,
			"reason": "只能用道路建筑绘制道路",
			"tiles": [],
			"buildable_tiles": [],
			"existing_road_tiles": [],
			"blocked_tiles": [],
			"config_id": config_id,
			"building_name": config.building_name,
		}
	if not GridManager.has_grid_data():
		return {
			"can_place": false,
			"can_anchor": false,
			"reason": "地图尚未初始化",
			"tiles": [],
			"buildable_tiles": [],
			"existing_road_tiles": [],
			"blocked_tiles": [],
			"config_id": config_id,
			"building_name": config.building_name,
		}

	var tiles: Array = GridManager.get_orthogonal_road_path(start, end)
	var buildable_tiles: Array[Vector2i] = []
	var existing_road_tiles: Array[Vector2i] = []
	var blocked_tiles: Array[Vector2i] = []
	var reason := ""

	for tile_pos in tiles:
		var tile := GridManager.get_tile_at(tile_pos)
		if tile == null:
			blocked_tiles.append(tile_pos)
			if reason == "":
				reason = "超出地图边界"
		elif GridManager.is_service_road_tile(tile_pos):
			existing_road_tiles.append(tile_pos)
		elif tile.building_id != "":
			blocked_tiles.append(tile_pos)
			if reason == "":
				reason = "已有建筑占用"
		elif not tile.can_build:
			blocked_tiles.append(tile_pos)
			if reason == "":
				reason = _get_road_tile_block_reason(tile)
		else:
			buildable_tiles.append(tile_pos)

	var can_anchor := blocked_tiles.is_empty() and not tiles.is_empty()
	var can_place := can_anchor and not buildable_tiles.is_empty()
	if reason == "" and buildable_tiles.is_empty():
		reason = "道路已存在"

	if can_place:
		var missing_reason := _get_missing_build_cost_reason_for_quantity(config, buildable_tiles.size())
		if missing_reason != "":
			can_place = false
			reason = missing_reason

	return {
		"can_place": can_place,
		"can_anchor": can_anchor,
		"reason": reason,
		"tiles": tiles,
		"buildable_tiles": buildable_tiles,
		"existing_road_tiles": existing_road_tiles,
		"blocked_tiles": blocked_tiles,
		"config_id": config_id,
		"building_name": config.building_name,
		"road_start_position": start,
		"road_end_position": end,
	}


func start_road_path(config_id: String, start: Vector2i, end: Vector2i) -> Array:
	var report := get_road_path_placement_report(config_id, start, end)
	if not bool(report.get("can_place", false)):
		push_warning("[BuildingManager] Cannot build road path %s -> %s: %s" % [start, end, report.get("reason", "")])
		return []

	var instances: Array = []
	for tile_pos in report.get("buildable_tiles", []):
		var instance := start_building(config_id, tile_pos)
		if instance:
			instances.append(instance)

	return instances


## 获取不可建造原因，供点击失败反馈使用
func get_build_rejection_reason(config_id: String, pos: Vector2i) -> String:
	var report := get_build_placement_report(config_id, pos)
	return report.get("reason", "无法建造")


## 开始建造建筑
func start_building(config_id: String, pos: Vector2i) -> BuildingInstance:
	var config := BuildingDatabase.get_building_config(config_id)
	if not config:
		push_error("[BuildingManager] Building config not found: %s" % config_id)
		return null

	# 检查是否可以建造
	if not can_build(config_id, pos):
		push_warning("[BuildingManager] Cannot build %s at %s" % [config_id, pos])
		return null

	# 扣除建造成本
	_deduct_build_cost(config)

	# 创建建筑实例
	var instance := BuildingInstanceScript.create(config_id, pos)

	# 在网格上放置建筑。道路保留 ROAD 类型，普通建筑占用 BUILDING 类型。
	if _is_road_config(config):
		GridManager.place_road(instance.id, pos, config.size)
	else:
		GridManager.place_building(instance.id, pos, config.size)

	# 添加到建筑列表
	_buildings[instance.id] = instance

	# 如果建造时间为0，立即完成
	if config.build_time <= 0:
		_complete_construction(instance)
	else:
		# 添加到建造队列
		_construction_queue.append(instance.id)
		instance.is_under_construction = true

	print("[BuildingManager] Started building %s at %s" % [config_id, pos])

	# 发布建筑放置事件
	EventSystem.publish(GameEvents.BUILDING_PLACED, instance)

	return instance


## 完成建造
func _complete_construction(instance: BuildingInstance) -> void:
	instance.is_under_construction = false
	instance.construction_progress = 1.0
	instance.is_active = true

	_construction_queue.erase(instance.id)

	print("[BuildingManager] Construction completed: %s" % instance.config_id)

	_register_utility_source(instance)

	# 自动启动生产链
	_try_start_production(instance)

	CityLevelManager.on_building_completed(instance)

	# 发布建造完成事件
	EventSystem.publish(GameEvents.BUILDING_COMPLETED, instance)


## 尝试为建筑启动生产链
func _try_start_production(instance: BuildingInstance) -> void:
	var chain_id: String = instance.config_id + "_chain"
	var chain_configs := ProductionManager.get_all_chain_configs()
	if chain_configs.has(chain_id):
		ProductionManager.create_production_chain(chain_id, instance.id)
		print("[BuildingManager] Started production chain %s for building %s" % [chain_id, instance.id])


func _register_utility_source(instance: BuildingInstance) -> void:
	var utility_type := _get_utility_type_for_config_id(instance.config_id)
	if utility_type == "":
		return

	var config := BuildingDatabase.get_building_config(instance.config_id)
	if not config:
		return

	GridManager.register_utility_source_for_building(
		instance.id,
		instance.position,
		config.size,
		utility_type
	)


func _get_utility_type_for_config_id(config_id: String) -> String:
	if POWER_SOURCE_BUILDING_IDS.has(config_id):
		return "power"
	if WATER_SOURCE_BUILDING_IDS.has(config_id):
		return "water"
	if SEWAGE_SOURCE_BUILDING_IDS.has(config_id):
		return "sewage"
	return ""


## 更新建造进度
func _update_construction(delta: float) -> void:
	var completed_buildings: Array = []

	for building_id in _construction_queue:
		if _buildings.has(building_id):
			var instance: BuildingInstance = _buildings[building_id]
			var config := BuildingDatabase.get_building_config(instance.config_id)

			if config:
				# 计算建造速度（考虑地形加成）
				var build_speed: float = 1.0
				var tile := GridManager.get_tile_at(instance.position)
				if tile:
					build_speed = tile.build_speed_bonus

				# 更新建造进度
				instance.construction_progress += (delta / config.build_time) * build_speed

				if instance.construction_progress >= 1.0:
					completed_buildings.append(building_id)

	# 完成建造
	for building_id in completed_buildings:
		if _buildings.has(building_id):
			_complete_construction(_buildings[building_id])


## 升级建筑
func upgrade_building(building_id: String) -> bool:
	if not _buildings.has(building_id):
		push_warning("[BuildingManager] Building not found: %s" % building_id)
		return false

	var instance: BuildingInstance = _buildings[building_id]
	var config := BuildingDatabase.get_building_config(instance.config_id)

	if not config:
		return false

	# 检查是否可以升级
	if instance.level >= config.max_level:
		push_warning("[BuildingManager] Building %s already at max level" % building_id)
		return false

	# 获取升级配置
	var upgrade_config := config.get_upgrade_config(instance.level + 1)
	if upgrade_config.is_empty():
		return false

	# 检查升级资源
	if not _has_upgrade_cost(upgrade_config):
		push_warning("[BuildingManager] Not enough resources to upgrade %s" % building_id)
		return false

	# 扣除升级资源
	_deduct_upgrade_cost(upgrade_config)

	# 执行升级
	instance.level += 1

	print("[BuildingManager] Building %s upgraded to level %d" % [building_id, instance.level])

	CityLevelManager.on_building_upgraded(instance)

	# 发布升级事件
	EventSystem.publish(GameEvents.BUILDING_UPGRADED, instance)

	return true


## 拆除建筑
func demolish_building(building_id: String) -> bool:
	if not _buildings.has(building_id):
		push_warning("[BuildingManager] Building not found: %s" % building_id)
		return false

	var instance: BuildingInstance = _buildings[building_id]
	var config := BuildingDatabase.get_building_config(instance.config_id)

	# 从建造队列中移除
	_construction_queue.erase(building_id)

	# 从网格中移除
	GridManager.remove_building(building_id)

	# 移除建筑的生产链
	ProductionManager.remove_all_chains_for_building(building_id)

	# 返还部分建造资源（50%）
	if config:
		_refund_build_cost(config, 0.5)

	# 从建筑列表中移除
	_buildings.erase(building_id)

	print("[BuildingManager] Building %s demolished" % building_id)

	# 发布拆除事件
	EventSystem.publish(GameEvents.BUILDING_REMOVED, instance)

	return true


## 获取建筑实例
func get_building(building_id: String) -> BuildingInstance:
	if _buildings.has(building_id):
		return _buildings[building_id]
	return null


## 获取指定位置的建筑
func get_building_at(pos: Vector2i) -> BuildingInstance:
	for building in _buildings.values():
		if building.position == pos:
			return building
	return null


## 获取指定类型的所有建筑
func get_buildings_by_category(category: Constants.BuildingCategory) -> Array:
	var result: Array = []
	for building in _buildings.values():
		var config := BuildingDatabase.get_building_config(building.config_id)
		if config and config.category == category:
			result.append(building)
	return result


## 检查是否有足够的建造资源
func _has_build_cost(config: BuildingData) -> bool:
	return config.has_build_cost()


func _get_building_unlock_block_reason(config: BuildingData) -> String:
	var city_level := GameManager.city_level if GameManager else 1
	var researched_techs: Array = []
	if Engine.get_main_loop() and Engine.get_main_loop().root.has_node("ResearchManager"):
		researched_techs = ResearchManager.researched_techs

	if BuildingDatabase.is_building_unlocked(config, city_level, researched_techs):
		return ""

	if config.required_city_level > city_level:
		return "需要城市等级%d" % config.required_city_level

	for tech_id in config.required_technologies:
		if not researched_techs.has(tech_id):
			var tech := TechDatabase.get_technology(tech_id)
			var tech_name := tech.display_name if tech else tech_id
			return "需要科技：%s" % tech_name

	return "尚未解锁"


func _get_missing_build_cost_reason(config: BuildingData) -> String:
	return _get_missing_build_cost_reason_for_quantity(config, 1)


func _get_missing_build_cost_reason_for_quantity(config: BuildingData, quantity: int) -> String:
	var missing_parts: Array[String] = []
	var multiplier := maxi(1, quantity)

	for cost in config.build_cost:
		var resource_id: String = cost.get("resource_id", "")
		var amount: int = cost.get("amount", 0) * multiplier
		var current_amount := ResourceManager.get_resource_amount(resource_id)
		var missing_amount := amount - current_amount
		if missing_amount > 0:
			missing_parts.append("%s还差 %d" % [
				_get_resource_display_name(resource_id),
				missing_amount,
			])

	if missing_parts.is_empty():
		return ""

	return "资源不足：%s" % "，".join(missing_parts)


func _get_road_tile_block_reason(tile: GridTileData) -> String:
	if tile.building_id != "":
		return "已有建筑占用"

	match tile.type:
		Constants.TileType.WATER:
			return "水域不可建造"
		Constants.TileType.BUILDING:
			return "已有建筑占用"
		_:
			return "地形不可建造"


func _get_resource_display_name(resource_id: String) -> String:
	var resource_path := "res://resources/resources/%s.tres" % resource_id
	if FileAccess.file_exists(resource_path):
		var resource = load(resource_path)
		if resource is ResourceData:
			return (resource as ResourceData).display_name
	return resource_id


## 扣除建造资源
func _deduct_build_cost(config: BuildingData) -> void:
	var cost_dict := config.get_build_cost_dict()
	for resource_id in cost_dict:
		ResourceManager.remove_resource(resource_id, cost_dict[resource_id])


## 返还建造资源
func _refund_build_cost(config: BuildingData, refund_rate: float) -> void:
	var cost_dict := config.get_build_cost_dict()
	for resource_id in cost_dict:
		var refund_amount: int = floori(cost_dict[resource_id] * refund_rate)
		ResourceManager.add_resource(resource_id, refund_amount)


## 检查是否有足够的升级资源
func _has_upgrade_cost(upgrade_config: Dictionary) -> bool:
	var costs: Array = upgrade_config.get("cost", [])
	for cost in costs:
		var resource_id: String = cost.get("resource_id", "")
		var amount: int = cost.get("amount", 0)
		if ResourceManager.get_resource_amount(resource_id) < amount:
			return false
	return true


## 扣除升级资源
func _deduct_upgrade_cost(upgrade_config: Dictionary) -> void:
	var costs: Array = upgrade_config.get("cost", [])
	for cost in costs:
		var resource_id: String = cost.get("resource_id", "")
		var amount: int = cost.get("amount", 0)
		ResourceManager.remove_resource(resource_id, amount)


## 获取所有建筑数组（用于存档）
func get_all_buildings_array() -> Array:
	var result: Array = []
	for building in _buildings.values():
		result.append(building.to_dict())
	return result


## 从存档数据加载
func load_from_array(data: Array) -> void:
	reset()

	for building_dict in data:
		var instance := BuildingInstanceScript.from_dict(building_dict)
		_buildings[instance.id] = instance

		# 在网格上放置建筑
		var config := BuildingDatabase.get_building_config(instance.config_id)
		if config:
			if _is_road_config(config):
				GridManager.restore_road_occupancy(instance.id, instance.position, config.size)
			else:
				GridManager.restore_building_occupancy(instance.id, instance.position, config.size)

		# 如果正在建造中，添加到建造队列
		if instance.is_under_construction:
			_construction_queue.append(instance.id)

	# 所有道路恢复后再注册市政服务，避免加载顺序影响连通判定
	for instance in _buildings.values():
		if not instance.is_under_construction:
			_register_utility_source(instance)

	print("[BuildingManager] Loaded %d buildings" % _buildings.size())
