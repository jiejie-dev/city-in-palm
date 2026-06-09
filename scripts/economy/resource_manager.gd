extends Node
## 资源管理器 - 管理玩家城市的所有资源

const ResourceInstanceScript = preload("res://scripts/economy/resource_instance.gd")
const ProductionRecordScript = preload("res://scripts/economy/production_record.gd")

# 资源存储
var _resources: Dictionary = {}  # resource_id -> ResourceInstance

# 资源生产记录
var _production_records: Dictionary = {}  # resource_id -> ProductionRecord


## 初始化资源系统
func initialize() -> void:
	_resources.clear()
	_production_records.clear()

	_load_resource_configs()

	# 添加初始资源
	_add_starting_resources()

	print("[ResourceManager] Initialized with %d resource types" % _resources.size())


## 从数据库加载所有资源配置
func _load_resource_configs() -> void:
	var dir_path := "res://resources/resources/"

	if DirAccess.dir_exists_absolute(dir_path):
		var dir := DirAccess.open(dir_path)
		if dir:
			dir.list_dir_begin()
			var file_name := dir.get_next()

			while file_name != "":
				if file_name.ends_with(".tres") or file_name.ends_with(".res"):
					var resource = load(dir_path + file_name)
					if resource is ResourceData:
						var config: ResourceData = resource
						if config.id != "":
							_resources[config.id] = ResourceInstanceScript.create(config.id, config.default_max_storage)
				file_name = dir.get_next()

			dir.list_dir_end()


## 添加初始资源
func _add_starting_resources() -> void:
	# 覆盖 10 段土路、伐木场、采石场和水井后，仍保留一轮扩建余量。
	# 煤炭、铁矿石等采集型资源初始数量为 0，存储上限由 resources/resources/*.tres 的 default_max_storage 提供。
	add_resource(ResourceData.Ids.WOOD, 200)
	add_resource(ResourceData.Ids.STONE, 120)
	add_resource(ResourceData.Ids.FOOD, 200)
	add_resource(ResourceData.Ids.WATER, 100)
	add_resource(ResourceData.Ids.ENERGY, 50)
	add_resource(ResourceData.Ids.GOLD, 1000)


func _process(delta: float) -> void:
	# 更新生产记录
	_update_production_records(delta)


## 更新资源（每帧调用）
func update_resources(_delta: float) -> void:
	# 可以在这里添加周期性的资源更新逻辑
	pass


## 获取指定资源的数量
func get_resource_amount(resource_id: String) -> int:
	if _resources.has(resource_id):
		return _resources[resource_id].amount
	return 0


## 获取指定资源的最大存储量
func get_resource_max_amount(resource_id: String) -> int:
	if _resources.has(resource_id):
		return _resources[resource_id].max_amount
	return 0


## 获取所有资源
func get_all_resources() -> Dictionary:
	return _resources


## 获取所有资源字典（用于存档）
func get_all_resources_dict() -> Dictionary:
	var result: Dictionary = {}
	for resource_id in _resources:
		var instance: ResourceInstance = _resources[resource_id]
		if instance.amount > 0:
			result[resource_id] = instance.to_dict()
	return result


## 添加资源
func add_resource(resource_id: String, amount: int) -> int:
	if amount <= 0:
		return 0

	if _resources.has(resource_id):
		var instance: ResourceInstance = _resources[resource_id]
		var actual_added: int = instance.add(amount)

		if actual_added > 0:
			# 记录生产
			_record_production(resource_id, actual_added)

			# 发布资源变更事件
			EventSystem.publish(GameEvents.RESOURCE_CHANGED, {
				"resource_id": resource_id,
				"change_amount": actual_added,
				"new_amount": instance.amount,
				"is_add": true
			})

			# 检查是否已满
			if instance.is_full():
				EventSystem.publish(GameEvents.RESOURCE_FULL, resource_id)

		return actual_added

	push_warning("[ResourceManager] Resource not found: %s" % resource_id)
	return 0


## 移除资源
func remove_resource(resource_id: String, amount: int) -> int:
	if amount <= 0:
		return 0

	if _resources.has(resource_id):
		var instance: ResourceInstance = _resources[resource_id]
		var actual_removed: int = instance.remove(amount)

		if actual_removed > 0:
			# 发布资源变更事件
			EventSystem.publish(GameEvents.RESOURCE_CHANGED, {
				"resource_id": resource_id,
				"change_amount": -actual_removed,
				"new_amount": instance.amount,
				"is_add": false
			})

		return actual_removed

	push_warning("[ResourceManager] Resource not found: %s" % resource_id)
	return 0


## 检查是否有足够的资源
func has_enough_resource(resource_id: String, amount: int) -> bool:
	if _resources.has(resource_id):
		return _resources[resource_id].has_enough(amount)
	return false


## 检查是否有足够的资源（多资源检查）
func has_enough_resources(resources_to_check: Dictionary) -> bool:
	for resource_id in resources_to_check:
		if not has_enough_resource(resource_id, resources_to_check[resource_id]):
			return false
	return true


## 批量添加资源
func add_resources(resources_to_add: Dictionary) -> Dictionary:
	var actual_added: Dictionary = {}

	for resource_id in resources_to_add:
		var added: int = add_resource(resource_id, resources_to_add[resource_id])
		if added > 0:
			actual_added[resource_id] = added

	return actual_added


## 批量移除资源
func remove_resources(resources_to_remove: Dictionary) -> Dictionary:
	var actual_removed: Dictionary = {}

	for resource_id in resources_to_remove:
		var removed: int = remove_resource(resource_id, resources_to_remove[resource_id])
		if removed > 0:
			actual_removed[resource_id] = removed

	return actual_removed


## 扩展资源存储容量
func expand_storage(resource_id: String, additional_capacity: int) -> void:
	if _resources.has(resource_id):
		var instance: ResourceInstance = _resources[resource_id]
		instance.max_amount += additional_capacity
		print("[ResourceManager] Expanded %s storage by %d" % [resource_id, additional_capacity])


## 获取资源使用率
func get_resource_usage_ratio(resource_id: String) -> float:
	if _resources.has(resource_id):
		return _resources[resource_id].get_usage_ratio()
	return 0.0


## 记录生产
func _record_production(resource_id: String, amount: int) -> void:
	if not _production_records.has(resource_id):
		_production_records[resource_id] = ProductionRecordScript.create(resource_id)

	_production_records[resource_id].record_production(amount)


## 更新生产记录
func _update_production_records(delta: float) -> void:
	for record in _production_records.values():
		record.update(delta)


## 获取资源生产记录
func get_production_record(resource_id: String) -> ProductionRecord:
	if _production_records.has(resource_id):
		return _production_records[resource_id]
	return null


## 获取资源当前市场价格
func get_resource_price(resource_id: String) -> float:
	if Engine.get_main_loop() and Engine.get_main_loop().root.has_node("MarketManager"):
		return MarketManager.get_resource_price(resource_id)

	var config := _get_resource_config(resource_id)
	if config:
		return config.base_price
	return 1.0


## 获取所有资源的总价值
func get_total_wealth() -> float:
	var total_wealth: float = 0.0

	for resource_id in _resources:
		var instance: ResourceInstance = _resources[resource_id]
		total_wealth += instance.amount * get_resource_price(resource_id)

	return total_wealth


## 获取资源配置
func _get_resource_config(resource_id: String) -> ResourceData:
	var dir_path := "res://resources/resources/"
	var file_path := dir_path + resource_id + ".tres"

	if FileAccess.file_exists(file_path):
		var resource = load(file_path)
		if resource is ResourceData:
			return resource

	return null


## 从存档数据加载
func load_from_dict(data: Dictionary) -> void:
	_resources.clear()
	_production_records.clear()
	_load_resource_configs()

	for resource_id in data:
		if data[resource_id] is Dictionary:
			_resources[resource_id] = ResourceInstanceScript.from_dict(data[resource_id])

	print("[ResourceManager] Loaded %d resources" % _resources.size())
