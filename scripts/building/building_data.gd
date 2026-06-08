class_name BuildingData
extends Resource
## 建筑配置数据

@export var id: String = ""
@export var building_name: String = ""
@export var description: String = ""
@export var category: Constants.BuildingCategory = Constants.BuildingCategory.RESIDENTIAL
@export var subcategory: String = ""
@export var size: Constants.BuildingSize = Constants.BuildingSize.SMALL
@export var icon: Texture2D
@export var prefab: PackedScene

@export_group("建造需求")
@export var build_cost: Array[Dictionary] = []  # [{"resource_id": "wood", "amount": 20}]
@export var build_time: float = 0.0

@export_group("解锁条件")
@export var required_city_level: int = 1
@export var required_technologies: Array[String] = []

@export_group("运营属性")
@export var max_workers: int = 0
@export var maintenance_cost: float = 0.0
@export var storage_capacity: int = 0

@export_group("资源")
@export var input_resources: Array[Dictionary] = []  # [{"resource_id": "wood", "amount_per_cycle": 10}]
@export var output_resources: Array[Dictionary] = []  # [{"resource_id": "lumber", "amount_per_cycle": 5}]

@export_group("升级配置")
@export var max_level: int = 3
@export var upgrades: Array[Dictionary] = []  # [{"level": 2, "cost": [...], "efficiency_bonus": 0.2}]

@export_group("效果")
@export var effect_radius: float = 0.0
@export var effect_type: String = ""


## 检查是否有足够的建造资源
func has_build_cost() -> bool:
	if build_cost.is_empty():
		return true

	for cost in build_cost:
		var resource_id: String = cost.get("resource_id", "")
		var amount: int = cost.get("amount", 0)
		if ResourceManager.get_resource_amount(resource_id) < amount:
			return false
	return true


## 获取建造成本字典
func get_build_cost_dict() -> Dictionary:
	var result: Dictionary = {}
	for cost in build_cost:
		result[cost.get("resource_id", "")] = cost.get("amount", 0)
	return result


## 获取升级配置
func get_upgrade_config(level: int) -> Dictionary:
	for upgrade in upgrades:
		if upgrade.get("level", 0) == level:
			return upgrade
	return {}
