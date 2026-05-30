class_name ResourceInstance
extends RefCounted
## 资源实例数据

var resource_id: String
var amount: int
var max_amount: int


static func create(p_resource_id: String, p_max_amount: int) -> ResourceInstance:
	var instance := ResourceInstance.new()
	instance.resource_id = p_resource_id
	instance.amount = 0
	instance.max_amount = p_max_amount
	return instance


## 添加资源
func add(add_amount: int) -> int:
	var actual_add: int = mini(add_amount, max_amount - amount)
	amount += actual_add
	return actual_add


## 移除资源
func remove(remove_amount: int) -> int:
	var actual_remove: int = mini(remove_amount, amount)
	amount -= actual_remove
	return actual_remove


## 是否有足够的资源
func has_enough(check_amount: int) -> bool:
	return amount >= check_amount


## 是否已满
func is_full() -> bool:
	return amount >= max_amount


## 获取存储使用率
func get_usage_ratio() -> float:
	if max_amount > 0:
		return float(amount) / max_amount
	return 0.0


## 转换为字典
func to_dict() -> Dictionary:
	return {
		"resource_id": resource_id,
		"amount": amount,
		"max_amount": max_amount
	}


## 从字典创建
static func from_dict(data: Dictionary) -> ResourceInstance:
	var instance := ResourceInstance.create(
		data.get("resource_id", ""),
		data.get("max_amount", 0)
	)
	instance.amount = data.get("amount", 0)
	return instance
