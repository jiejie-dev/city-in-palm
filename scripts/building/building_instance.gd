class_name BuildingInstance
extends RefCounted
## 建筑实例数据 - 运行时数据

var id: String
var config_id: String
var position: Vector2i
var level: int
var efficiency: float
var current_workers: int

# 资源存储
var storage: Dictionary = {}  # resource_id -> amount

# 状态
var is_under_construction: bool
var construction_progress: float
var is_active: bool

# 计时器
var production_timer: float
var maintenance_timer: float


static func create(p_config_id: String, p_position: Vector2i) -> BuildingInstance:
	var instance := BuildingInstance.new()
	instance.id = instance._generate_id()
	instance.config_id = p_config_id
	instance.position = p_position
	instance.level = 1
	instance.efficiency = 1.0
	instance.current_workers = 0
	instance.storage = {}
	instance.is_under_construction = true
	instance.construction_progress = 0.0
	instance.is_active = false
	instance.production_timer = 0.0
	instance.maintenance_timer = 0.0
	return instance


## 生成唯一ID
func _generate_id() -> String:
	return "bld_%d_%d" % [int(Time.get_unix_time_from_system()) * 1000, randi() % 10000]


## 获取建筑配置
func get_config() -> BuildingData:
	return BuildingDatabase.get_building_config(config_id)


## 获取当前等级的升级配置
func get_current_upgrade_config() -> Dictionary:
	var config := get_config()
	if config:
		return config.get_upgrade_config(level)
	return {}


## 计算总效率
func calculate_total_efficiency() -> float:
	var config := get_config()
	if not config:
		return efficiency

	var base_efficiency: float = 1.0

	# 工人效率
	var worker_efficiency: float = 1.0
	if config.max_workers > 0:
		worker_efficiency = float(current_workers) / config.max_workers

	# 等级效率加成
	var upgrade_config := get_current_upgrade_config()
	var level_bonus: float = upgrade_config.get("efficiency_bonus", 0.0)

	return base_efficiency * worker_efficiency * (1.0 + level_bonus) * efficiency


## 原型阶段：没有人口/岗位系统前，生产建筑默认满员运行
func assign_default_workers_for_prototype(config: BuildingData) -> void:
	if not config:
		return
	if current_workers == 0 and config.max_workers > 0:
		current_workers = config.max_workers


## 转换为存档字典
func to_dict() -> Dictionary:
	return {
		"id": id,
		"config_id": config_id,
		"x": position.x,
		"y": position.y,
		"level": level,
		"efficiency": efficiency,
		"current_workers": current_workers,
		"storage": storage,
		"is_under_construction": is_under_construction,
		"construction_progress": construction_progress,
		"is_active": is_active
	}


## 从存档字典创建
static func from_dict(data: Dictionary) -> BuildingInstance:
	var pos := Vector2i(data.get("x", 0), data.get("y", 0))
	var instance := BuildingInstance.create(data.get("config_id", ""), pos)
	instance.id = data.get("id", instance.id)
	instance.level = data.get("level", 1)
	instance.efficiency = data.get("efficiency", 1.0)
	instance.current_workers = data.get("current_workers", 0)
	instance.storage = data.get("storage", {})
	instance.is_under_construction = data.get("is_under_construction", false)
	instance.construction_progress = data.get("construction_progress", 1.0)
	instance.is_active = data.get("is_active", true)
	return instance
