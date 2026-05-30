class_name ProductionRecord
extends RefCounted
## 资源生产记录

var resource_id: String
var total_produced: int
var total_consumed: int
var production_rate: float  ## 每小时产量
var consumption_rate: float ## 每小时消耗量

var _recent_produced: int
var _recent_consumed: int
var _record_timer: float

const RECORD_INTERVAL: float = 60.0  # 每分钟计算一次


static func create(p_resource_id: String) -> ProductionRecord:
	var instance := ProductionRecord.new()
	instance.resource_id = p_resource_id
	instance.total_produced = 0
	instance.total_consumed = 0
	instance.production_rate = 0.0
	instance.consumption_rate = 0.0
	instance._recent_produced = 0
	instance._recent_consumed = 0
	instance._record_timer = 0.0
	return instance


## 记录生产
func record_production(amount: int) -> void:
	total_produced += amount
	_recent_produced += amount


## 记录消耗
func record_consumption(amount: int) -> void:
	total_consumed += amount
	_recent_consumed += amount


## 更新
func update(delta: float) -> void:
	_record_timer += delta

	if _record_timer >= RECORD_INTERVAL:
		# 计算速率（每小时）
		var hours: float = _record_timer / 3600.0
		if hours > 0:
			production_rate = _recent_produced / hours
			consumption_rate = _recent_consumed / hours

		# 重置最近记录
		_recent_produced = 0
		_recent_consumed = 0
		_record_timer = 0.0


## 获取净产量（正数为盈余，负数为亏损）
func get_net_production() -> float:
	return production_rate - consumption_rate
