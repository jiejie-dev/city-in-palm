class_name ProductionChainInstance
extends RefCounted
## 生产链实例 - 运行时状态

var config_id: String
var building_id: String
var current_step: int
var progress: float
var is_active: bool
var is_paused: bool
var efficiency: float

# 输入/输出缓冲
var input_buffer: Dictionary = {}
var output_buffer: Dictionary = {}


static func create(p_config_id: String, p_building_id: String) -> ProductionChainInstance:
	var instance := ProductionChainInstance.new()
	instance.config_id = p_config_id
	instance.building_id = p_building_id
	instance.current_step = 0
	instance.progress = 0.0
	instance.is_active = false
	instance.is_paused = false
	instance.efficiency = 1.0
	instance.input_buffer = {}
	instance.output_buffer = {}
	return instance


## 获取当前步骤配置
func get_current_step(config: ProductionChain) -> Dictionary:
	if config and current_step < config.steps.size():
		return config.steps[current_step]
	return {}


## 是否完成当前步骤
func is_current_step_complete() -> bool:
	return progress >= 1.0


## 是否完成整个生产链
func is_chain_complete(config: ProductionChain) -> bool:
	return config != null and current_step >= config.steps.size()


## 转换为字典
func to_dict() -> Dictionary:
	return {
		"config_id": config_id,
		"building_id": building_id,
		"current_step": current_step,
		"progress": progress,
		"is_active": is_active,
		"is_paused": is_paused,
		"efficiency": efficiency
	}


## 从字典创建
static func from_dict(data: Dictionary) -> ProductionChainInstance:
	var instance := ProductionChainInstance.create(
		data.get("config_id", ""),
		data.get("building_id", "")
	)
	instance.current_step = data.get("current_step", 0)
	instance.progress = data.get("progress", 0.0)
	instance.is_active = data.get("is_active", false)
	instance.is_paused = data.get("is_paused", false)
	instance.efficiency = data.get("efficiency", 1.0)
	return instance
