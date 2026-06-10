extends Node
## 生产管理器 - 管理所有生产链的运行

const ProductionChainInstanceScript = preload("res://scripts/production/production_chain_instance.gd")

# 生产设置
@export var production_update_interval: float = 1.0

const WATER_SHORTAGE_EFFICIENCY_MULTIPLIER := 0.6
const ENVIRONMENTAL_BLOCK_THRESHOLD := 100.0
const NIGHT_START_HOUR := 18.0
const NIGHT_END_HOUR := 6.0
const BASIC_EXTRACTION_SUBCATEGORY := "资源采集"
const STRICT_SERVICE_SUBCATEGORIES := ["加工制造", "高级制造"]
const BASIC_EXTRACTION_BUILDING_IDS := ["quarry", "woodcutter", "iron_mine", "coal_mine", "copper_mine"]
const STRICT_SERVICE_BUILDING_IDS := [
	"lumber_mill",
	"steel_mill",
	"textile_mill",
	"food_processing_plant",
	"chemical_plant",
	"electronics_factory",
	"furniture_factory",
	"car_factory",
	"chip_factory",
	"aircraft_factory",
]

# 生产链配置
var _chain_configs: Dictionary = {}  # config_id -> ProductionChain

# 活跃的生产链实例
var _active_chains: Dictionary = {}  # instance_id -> ProductionChainInstance

# 建筑累计环境负荷：building_id -> {"sewage": float, "garbage": float}
var _environmental_load_by_building: Dictionary = {}

# 测试与诊断用覆盖：building_id -> utility_status
var _utility_status_overrides_by_building: Dictionary = {}

# 更新计时器
var _update_timer: float = 0.0


func _ready() -> void:
	_load_chain_configs()
	EventSystem.subscribe(GameEvents.RESOURCE_CHANGED, _on_resource_changed)


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.RESOURCE_CHANGED, _on_resource_changed)


## 重置生产运行时状态
func reset() -> void:
	_active_chains.clear()
	_environmental_load_by_building.clear()
	_utility_status_overrides_by_building.clear()
	_update_timer = 0.0


func _process(delta: float) -> void:
	_update_timer += delta

	if _update_timer >= production_update_interval:
		update_production(_update_timer)
		_update_timer = 0.0


## 加载生产链配置
func _load_chain_configs() -> void:
	var dir_path := "res://resources/production_chains/"

	if not DirAccess.dir_exists_absolute(dir_path):
		push_warning("[ProductionManager] Production chains directory not found")
		return

	var dir := DirAccess.open(dir_path)
	if dir:
		dir.list_dir_begin()
		var file_name := dir.get_next()

		while file_name != "":
			if file_name.ends_with(".tres") or file_name.ends_with(".res"):
				var resource = load(dir_path + file_name)
				if resource is ProductionChain:
					var config: ProductionChain = resource
					if config.id != "":
						_chain_configs[config.id] = config
			file_name = dir.get_next()

		dir.list_dir_end()

	print("[ProductionManager] Loaded %d production chains" % _chain_configs.size())


## 更新所有生产链
func update_production(delta: float) -> void:
	var completed_chains: Array = []

	for instance_id in _active_chains:
		var instance: ProductionChainInstance = _active_chains[instance_id]
		var config: ProductionChain = _chain_configs.get(instance.config_id)
		if not config:
			continue

		var service_effect := _get_service_effect_for_chain(instance, config)
		if bool(service_effect.get("is_blocked", false)):
			if not instance.is_paused:
				instance.is_active = false
				instance.is_paused = true
				_publish_chain_status_changed(instance)
			continue

		if instance.is_paused or not instance.is_active:
			if _has_enough_input_resources(instance, config):
				instance.efficiency = _calculate_instance_efficiency(instance, config, service_effect)
				instance.is_paused = false
				instance.is_active = true
				_consume_input_resources(instance, config)
				_publish_chain_status_changed(instance)
			continue

		instance.efficiency = _calculate_instance_efficiency(instance, config, service_effect)

		# 更新当前步骤的进度
		_update_step_progress(instance, config, delta)

		# 检查步骤是否完成
		if instance.is_current_step_complete():
			# 尝试进入下一步
			if not _advance_to_next_step(instance, config):
				# 生产链完成
				completed_chains.append(instance_id)

	# 处理完成的生产链
	for chain_id in completed_chains:
		_complete_chain(chain_id)


## 为建筑创建生产链
func create_production_chain(chain_config_id: String, building_id: String) -> ProductionChainInstance:
	var config: ProductionChain = _chain_configs.get(chain_config_id)
	if not config:
		push_error("[ProductionManager] Production chain config not found: %s" % chain_config_id)
		return null

	var instance := ProductionChainInstanceScript.create(chain_config_id, building_id)

	# 设置建筑效率
	var building := BuildingManager.get_building(building_id)
	if building:
		building.assign_default_workers_for_prototype(building.get_config())
		instance.efficiency = building.calculate_total_efficiency()

	# 检查服务规则和输入资源
	var service_effect := _get_service_effect_for_chain(instance, config)
	if bool(service_effect.get("is_blocked", false)):
		instance.is_active = false
		instance.is_paused = true
		print("[ProductionManager] Production chain %s paused - service rule blocked" % chain_config_id)
	elif _has_enough_input_resources(instance, config):
		instance.efficiency = _calculate_instance_efficiency(instance, config, service_effect)
		instance.is_active = true
		_consume_input_resources(instance, config)
	else:
		instance.is_paused = true
		print("[ProductionManager] Production chain %s paused - not enough resources" % chain_config_id)

	var instance_id := "%s_%s" % [building_id, chain_config_id]
	_active_chains[instance_id] = instance
	if instance.is_paused:
		_publish_chain_status_changed(instance)

	print("[ProductionManager] Created production chain %s for building %s" % [chain_config_id, building_id])
	return instance


## 移除生产链
func remove_production_chain(building_id: String, chain_config_id: String) -> void:
	var instance_id := "%s_%s" % [building_id, chain_config_id]

	if _active_chains.has(instance_id):
		_active_chains.erase(instance_id)
		print("[ProductionManager] Removed production chain %s from building %s" % [chain_config_id, building_id])


## 移除建筑的所有生产链
func remove_all_chains_for_building(building_id: String) -> void:
	var keys_to_remove: Array = []

	for key in _active_chains:
		if key.begins_with(building_id):
			keys_to_remove.append(key)

	for key in keys_to_remove:
		_active_chains.erase(key)

	print("[ProductionManager] Removed all production chains for building %s" % building_id)


## 更新步骤进度
func _update_step_progress(instance: ProductionChainInstance, config: ProductionChain, delta: float) -> void:
	var step := instance.get_current_step(config)
	if step.is_empty():
		return

	var production_time: float = step.get("production_time", 1.0)
	var base_efficiency: float = step.get("base_efficiency", 1.0)

	# 计算进度（考虑效率）
	var progress_increase: float = (delta / production_time) * instance.efficiency * base_efficiency
	instance.progress = minf(instance.progress + progress_increase, 1.0)


## 进入下一步
func _advance_to_next_step(instance: ProductionChainInstance, config: ProductionChain) -> bool:
	# 产出当前步骤的资源
	var current_step := instance.get_current_step(config)
	if not current_step.is_empty():
		_produce_output_resources(instance, current_step)
		_produce_environmental_outputs(instance, current_step)

	# 移动到下一步
	instance.current_step += 1
	instance.progress = 0.0

	# 检查是否还有下一步
	if instance.is_chain_complete(config):
		return false

	# 检查下一步的输入资源
	var next_step := instance.get_current_step(config)
	if not next_step.is_empty():
		if _has_enough_input_resources_for_step(next_step):
			_consume_input_resources_for_step(next_step)
			instance.is_active = true
			instance.is_paused = false
		else:
			instance.is_active = false
			instance.is_paused = true
			_publish_chain_status_changed(instance)

	return true


## 完成生产链
func _complete_chain(instance_id: String) -> void:
	if _active_chains.has(instance_id):
		var instance: ProductionChainInstance = _active_chains[instance_id]
		var config: ProductionChain = _chain_configs.get(instance.config_id)

		# 重置到第一步
		instance.current_step = 0
		instance.progress = 0.0

		# 检查是否可以继续生产
		var service_effect := _get_service_effect_for_chain(instance, config)
		if bool(service_effect.get("is_blocked", false)):
			instance.is_active = false
			instance.is_paused = true
			_publish_chain_status_changed(instance)
		elif _has_enough_input_resources(instance, config):
			instance.efficiency = _calculate_instance_efficiency(instance, config, service_effect)
			_consume_input_resources(instance, config)
			instance.is_active = true
			instance.is_paused = false
		else:
			instance.is_active = false
			instance.is_paused = true
			_publish_chain_status_changed(instance)

		print("[ProductionManager] Production chain completed and reset: %s" % instance.config_id)


## 检查是否有足够的输入资源
func _has_enough_input_resources(instance: ProductionChainInstance, config: ProductionChain) -> bool:
	var step := instance.get_current_step(config)
	if step.is_empty():
		return false

	return _has_enough_input_resources_for_step(step)


## 检查步骤是否有足够的输入资源
func _has_enough_input_resources_for_step(step: Dictionary) -> bool:
	return get_missing_inputs_for_step(step).is_empty()


func get_missing_inputs_for_step(step: Dictionary, current_amounts: Dictionary = {}) -> Dictionary:
	var result: Dictionary = {}
	var input: Array = step.get("input", [])

	for item in input:
		var resource_id: String = item.get("resource_id", "")
		var amount: int = item.get("amount_per_cycle", 0)
		if resource_id == "" or amount <= 0:
			continue

		var current: int = 0
		if current_amounts.has(resource_id):
			current = int(current_amounts.get(resource_id, 0))
		else:
			current = ResourceManager.get_resource_amount(resource_id)

		var missing := amount - current
		if missing > 0:
			result[resource_id] = {
				"required": amount,
				"current": current,
				"missing": missing,
			}

	return result


func build_chain_status_report(
	instance: ProductionChainInstance,
	current_amounts: Dictionary = {}
) -> Dictionary:
	var config: ProductionChain = _chain_configs.get(instance.config_id)
	var step := instance.get_current_step(config) if config else {}
	var missing_inputs := get_missing_inputs_for_step(step, current_amounts)
	var utility_status := _get_utility_status_for_building(instance.building_id)
	var service_effect := _get_service_effect_for_chain(instance, config, utility_status)
	var utility_blocked := bool(service_effect.get("is_blocked", false))

	return {
		"building_id": instance.building_id,
		"chain_id": instance.config_id,
		"chain_name": config.chain_name if config else instance.config_id,
		"status": "paused" if instance.is_paused or utility_blocked else "active",
		"is_paused": instance.is_paused or utility_blocked,
		"progress": instance.progress,
		"efficiency": instance.efficiency,
		"step": step,
		"missing_inputs": missing_inputs,
		"utility_status": utility_status,
		"utility_blocked": utility_blocked,
		"service_efficiency_multiplier": service_effect.get("efficiency_multiplier", 1.0),
		"map_efficiency_multiplier": _get_map_efficiency_multiplier(instance, config),
		"river_proximity_strength": _get_river_proximity_strength(instance, config),
		"blocked_reasons": service_effect.get("blocked_reasons", []),
	}


## 消耗输入资源
func _consume_input_resources(instance: ProductionChainInstance, config: ProductionChain) -> void:
	var step := instance.get_current_step(config)
	if not step.is_empty():
		_consume_input_resources_for_step(step)


## 消耗步骤的输入资源
func _consume_input_resources_for_step(step: Dictionary) -> void:
	var input: Array = step.get("input", [])

	for item in input:
		var resource_id: String = item.get("resource_id", "")
		var amount: int = item.get("amount_per_cycle", 0)
		ResourceManager.remove_resource(resource_id, amount)


## 产出资源
func _produce_output_resources(instance: ProductionChainInstance, step: Dictionary) -> void:
	var output: Array = step.get("output", [])

	for item in output:
		var resource_id: String = item.get("resource_id", "")
		var amount: int = item.get("amount_per_cycle", 0)
		var produced_amount: int = roundi(amount * instance.efficiency)
		ResourceManager.add_resource(resource_id, produced_amount)


func _produce_environmental_outputs(instance: ProductionChainInstance, step: Dictionary) -> void:
	var sewage_output := float(step.get("sewage_output", 0.0)) * instance.efficiency
	var garbage_output := float(step.get("garbage_output", 0.0)) * instance.efficiency
	if sewage_output <= 0.0 and garbage_output <= 0.0:
		return
	var load: Dictionary = _environmental_load_by_building.get(instance.building_id, {})
	load["sewage"] = float(load.get("sewage", 0.0)) + sewage_output
	load["garbage"] = float(load.get("garbage", 0.0)) + garbage_output
	_environmental_load_by_building[instance.building_id] = load


func set_environmental_load_for_building(building_id: String, sewage: float, garbage: float) -> void:
	_environmental_load_by_building[building_id] = {
		"sewage": maxf(sewage, 0.0),
		"garbage": maxf(garbage, 0.0),
	}


func set_utility_status_override_for_building(building_id: String, utility_status: Dictionary) -> void:
	_utility_status_overrides_by_building[building_id] = utility_status


## 获取建筑的活跃生产链
func get_active_chains_for_building(building_id: String) -> Array:
	var result: Array = []
	for chain in _active_chains.values():
		if chain.building_id == building_id:
			result.append(chain)
	return result


## 获取所有活跃的生产链
func get_all_active_chains() -> Dictionary:
	return _active_chains


## 暂停生产链
func pause_production_chain(building_id: String, chain_config_id: String) -> void:
	var instance_id := "%s_%s" % [building_id, chain_config_id]
	if _active_chains.has(instance_id):
		var instance: ProductionChainInstance = _active_chains[instance_id]
		instance.is_paused = true
		instance.is_active = false
		_publish_chain_status_changed(instance)


## 恢复生产链
func resume_production_chain(building_id: String, chain_config_id: String) -> void:
	var instance_id := "%s_%s" % [building_id, chain_config_id]
	if _active_chains.has(instance_id):
		var instance: ProductionChainInstance = _active_chains[instance_id]
		var config: ProductionChain = _chain_configs.get(instance.config_id)
		var service_effect := _get_service_effect_for_chain(instance, config)
		if config and not bool(service_effect.get("is_blocked", false)) and _has_enough_input_resources(instance, config):
			instance.efficiency = _calculate_instance_efficiency(instance, config, service_effect)
			instance.is_paused = false
			instance.is_active = true
			_publish_chain_status_changed(instance)


## 尝试恢复所有暂停的生产链
func try_resume_all_paused_chains() -> void:
	for instance in _active_chains.values():
		if instance.is_paused:
			var config: ProductionChain = _chain_configs.get(instance.config_id)
			var service_effect := _get_service_effect_for_chain(instance, config)
			if config and not bool(service_effect.get("is_blocked", false)) and _has_enough_input_resources(instance, config):
				instance.efficiency = _calculate_instance_efficiency(instance, config, service_effect)
				instance.is_paused = false
				instance.is_active = true
				_consume_input_resources(instance, config)
				_publish_chain_status_changed(instance)


## 获取所有生产链配置
func get_all_chain_configs() -> Dictionary:
	return _chain_configs


## 从存档数据加载生产链
func load_from_array(chains_data: Array) -> void:
	reset()

	for chain_dict in chains_data:
		var instance := ProductionChainInstanceScript.from_dict(chain_dict)
		var instance_id := "%s_%s" % [instance.building_id, instance.config_id]
		_active_chains[instance_id] = instance


## 获取指定建筑的所有生产链配置
func get_chains_by_building(building_id: String) -> Array:
	var result: Array = []

	for config in _chain_configs.values():
		for step in config.steps:
			if step.get("building_id", "") == building_id:
				result.append(config)
				break

	return result


func _on_resource_changed(_data = null) -> void:
	try_resume_all_paused_chains()


func _publish_chain_status_changed(instance: ProductionChainInstance) -> void:
	EventSystem.publish(GameEvents.PRODUCTION_STATUS_CHANGED, build_chain_status_report(instance))


func build_service_effect_report(
	building_config: BuildingData,
	utility_status: Dictionary,
	hour: float = -1.0,
	environmental_load: Dictionary = {}
) -> Dictionary:
	var blocked_reasons: Array = []
	var efficiency_multiplier := 1.0
	var has_power := bool(utility_status.get("has_power", false))
	var has_water := bool(utility_status.get("has_water", false))
	var effective_hour := hour if hour >= 0.0 else _get_current_hour()

	if building_config and _is_basic_extraction_building(building_config):
		if not has_power and _is_night_hour(effective_hour):
			blocked_reasons.append("夜间缺少电力照明")
		if not has_water:
			efficiency_multiplier *= WATER_SHORTAGE_EFFICIENCY_MULTIPLIER
	elif building_config and _requires_power_and_water(building_config):
		if not has_power:
			blocked_reasons.append("道路网络未连接发电设施")
		if not has_water:
			blocked_reasons.append("道路网络未连接水利设施")

	if _is_environmental_load_blocked(environmental_load):
		blocked_reasons.append("污水或垃圾堆积超过处理阈值")

	return {
		"is_blocked": not blocked_reasons.is_empty(),
		"efficiency_multiplier": efficiency_multiplier,
		"blocked_reasons": blocked_reasons,
	}


func _get_service_effect_for_chain(
	instance: ProductionChainInstance,
	config: ProductionChain,
	utility_status_override: Dictionary = {}
) -> Dictionary:
	var utility_status := utility_status_override
	if utility_status.is_empty():
		utility_status = _get_utility_status_for_building(instance.building_id)
	var building_config := _get_building_config_for_chain(instance, config)
	if not building_config:
		return _build_service_effect_report_for_building_ids(
			_get_candidate_building_config_ids_for_chain(instance, config),
			utility_status,
			_get_current_hour(),
			_environmental_load_by_building.get(instance.building_id, {})
		)
	return build_service_effect_report(
		building_config,
		utility_status,
		_get_current_hour(),
		_environmental_load_by_building.get(instance.building_id, {})
	)


func _get_building_config_for_chain(instance: ProductionChainInstance, config: ProductionChain) -> BuildingData:
	var building := BuildingManager.get_building(instance.building_id)
	if building:
		var runtime_config := BuildingDatabase.get_building_config(building.config_id)
		if runtime_config:
			return runtime_config

	var candidate_ids := _get_candidate_building_config_ids_for_chain(instance, config)
	for config_id in candidate_ids:
		var step_config := BuildingDatabase.get_building_config(config_id)
		if step_config:
			return step_config
		var resource_path := "res://resources/buildings/%s.tres" % config_id
		var resource = ResourceLoader.load(resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
		var building_data := resource as BuildingData
		if building_data:
			return building_data
	return null


func _get_candidate_building_config_ids_for_chain(
	instance: ProductionChainInstance,
	config: ProductionChain
) -> Array[String]:
	var result: Array[String] = []
	var step := instance.get_current_step(config) if config else {}
	var step_building_id: String = step.get("building_id", "")
	if step_building_id != "":
		result.append(step_building_id)
	if config and config.id.ends_with("_chain"):
		result.append(config.id.trim_suffix("_chain"))
	if instance.config_id.ends_with("_chain"):
		result.append(instance.config_id.trim_suffix("_chain"))
	return result


func _build_service_effect_report_for_building_ids(
	building_ids: Array[String],
	utility_status: Dictionary,
	hour: float,
	environmental_load: Dictionary
) -> Dictionary:
	var fallback_config := BuildingData.new()
	fallback_config.category = Constants.BuildingCategory.INDUSTRIAL
	if _candidate_ids_include_any(building_ids, BASIC_EXTRACTION_BUILDING_IDS):
		fallback_config.subcategory = BASIC_EXTRACTION_SUBCATEGORY
	elif _candidate_ids_include_any(building_ids, STRICT_SERVICE_BUILDING_IDS):
		fallback_config.subcategory = STRICT_SERVICE_SUBCATEGORIES[0]
	else:
		fallback_config.category = Constants.BuildingCategory.RESIDENTIAL
	return build_service_effect_report(fallback_config, utility_status, hour, environmental_load)


func _candidate_ids_include_any(candidate_ids: Array[String], expected_ids: Array) -> bool:
	for candidate_id in candidate_ids:
		if expected_ids.has(candidate_id):
			return true
	return false


func _get_base_building_efficiency(instance: ProductionChainInstance) -> float:
	var building := BuildingManager.get_building(instance.building_id)
	if building:
		return building.calculate_total_efficiency()
	return 1.0


func _calculate_instance_efficiency(
	instance: ProductionChainInstance,
	config: ProductionChain,
	service_effect: Dictionary
) -> float:
	var building_config := _get_building_config_for_chain(instance, config)
	var category_hint := building_config.subcategory if building_config else ""
	return (
		_get_base_building_efficiency(instance)
		* float(service_effect.get("efficiency_multiplier", 1.0))
		* _get_map_efficiency_multiplier(instance, config)
		* _get_tech_efficiency_multiplier(category_hint)
	)


func _get_tech_efficiency_multiplier(category_hint: String) -> float:
	if not Engine.get_main_loop() or not Engine.get_main_loop().root.has_node("ResearchManager"):
		return 1.0
	return ResearchManager.get_production_efficiency_multiplier(category_hint)


func _get_river_proximity_strength(instance: ProductionChainInstance, config: ProductionChain) -> float:
	if not GridManager.has_method("get_river_proximity_strength"):
		return 0.0
	var building_config := _get_building_config_for_chain(instance, config)
	if building_config == null or building_config.id != "small_hydroelectric_plant":
		return 0.0
	var pos: Variant = GridManager.get_building_position(instance.building_id)
	if pos == null:
		return 0.0
	return float(GridManager.call("get_river_proximity_strength", pos, building_config.size))


func _get_map_efficiency_multiplier(instance: ProductionChainInstance, config: ProductionChain) -> float:
	if not GridManager.has_method("get_extraction_efficiency"):
		return 1.0
	var building_config := _get_building_config_for_chain(instance, config)
	if building_config == null:
		return 1.0
	var pos: Variant = GridManager.get_building_position(instance.building_id)
	if pos == null:
		return 1.0
	return float(GridManager.call(
		"get_extraction_efficiency",
		pos,
		building_config.size,
		building_config
	))


func _is_basic_extraction_building(building_config: BuildingData) -> bool:
	return building_config.category == Constants.BuildingCategory.INDUSTRIAL and building_config.subcategory == BASIC_EXTRACTION_SUBCATEGORY


func _requires_power_and_water(building_config: BuildingData) -> bool:
	return building_config.category == Constants.BuildingCategory.INDUSTRIAL and STRICT_SERVICE_SUBCATEGORIES.has(building_config.subcategory)


func _is_night_hour(hour: float) -> bool:
	return hour >= NIGHT_START_HOUR or hour < NIGHT_END_HOUR


func _get_current_hour() -> float:
	if Engine.get_main_loop() and Engine.get_main_loop().root.has_node("GameManager"):
		var game_manager: Node = Engine.get_main_loop().root.get_node("GameManager")
		return fmod(float(game_manager.get("game_time")) / 60.0, 24.0)
	return 12.0


func _is_environmental_load_blocked(environmental_load: Dictionary) -> bool:
	return (
		float(environmental_load.get("sewage", 0.0)) >= ENVIRONMENTAL_BLOCK_THRESHOLD
		or float(environmental_load.get("garbage", 0.0)) >= ENVIRONMENTAL_BLOCK_THRESHOLD
	)


func _get_utility_status_for_building(building_id: String) -> Dictionary:
	if _utility_status_overrides_by_building.has(building_id):
		return _utility_status_overrides_by_building[building_id]
	if not GridManager.has_method("get_utility_status_for_building"):
		return {
			"has_road": true,
			"has_power": true,
			"has_water": true,
			"has_sewage": true,
			"blocked_reasons": [],
		}
	return GridManager.get_utility_status_for_building(building_id)


func _is_utility_blocked(building_id: String) -> bool:
	return _is_utility_status_blocked(_get_utility_status_for_building(building_id))


func _is_utility_status_blocked(utility_status: Dictionary) -> bool:
	return (
		not bool(utility_status.get("has_power", false))
		or not bool(utility_status.get("has_water", false))
	)
