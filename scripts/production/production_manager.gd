extends Node
## 生产管理器 - 管理所有生产链的运行

const ProductionChainInstanceScript = preload("res://scripts/production/production_chain_instance.gd")

# 生产设置
@export var production_update_interval: float = 1.0

# 生产链配置
var _chain_configs: Dictionary = {}  # config_id -> ProductionChain

# 活跃的生产链实例
var _active_chains: Dictionary = {}  # instance_id -> ProductionChainInstance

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
		if not instance.is_active or instance.is_paused:
			continue

		if _is_utility_blocked(instance.building_id):
			instance.is_active = false
			instance.is_paused = true
			_publish_chain_status_changed(instance)
			continue

		var config: ProductionChain = _chain_configs.get(instance.config_id)
		if not config:
			continue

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

	# 检查市政服务和输入资源
	if _is_utility_blocked(instance.building_id):
		instance.is_active = false
		instance.is_paused = true
		print("[ProductionManager] Production chain %s paused - missing utility service" % chain_config_id)
	elif _has_enough_input_resources(instance, config):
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
		if _is_utility_blocked(instance.building_id):
			instance.is_active = false
			instance.is_paused = true
			_publish_chain_status_changed(instance)
		elif _has_enough_input_resources(instance, config):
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
	var utility_blocked := _is_utility_status_blocked(utility_status)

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
		"blocked_reasons": utility_status.get("blocked_reasons", []),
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
		if config and not _is_utility_blocked(instance.building_id) and _has_enough_input_resources(instance, config):
			instance.is_paused = false
			instance.is_active = true
			_publish_chain_status_changed(instance)


## 尝试恢复所有暂停的生产链
func try_resume_all_paused_chains() -> void:
	for instance in _active_chains.values():
		if instance.is_paused:
			var config: ProductionChain = _chain_configs.get(instance.config_id)
			if config and not _is_utility_blocked(instance.building_id) and _has_enough_input_resources(instance, config):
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


func _get_utility_status_for_building(building_id: String) -> Dictionary:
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
		or not bool(utility_status.get("has_sewage", false))
	)
