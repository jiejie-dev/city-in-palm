class_name ProductionChain
extends Resource
## 生产链配置数据

@export var id: String = ""
@export var chain_name: String = ""
@export var description: String = ""
@export var icon: Texture2D

@export var steps: Array[Dictionary] = []
## 步骤格式：
## {
##   "step_name": "伐木",
##   "building_id": "woodcutter",
##   "input": [{"resource_id": "wood", "amount_per_cycle": 10}],
##   "output": [{"resource_id": "lumber", "amount_per_cycle": 5}],
##   "production_time": 2.0,
##   "base_efficiency": 1.0
## }


## 预定义的生产链ID常量
class Ids:
	const IRON_MINE_CHAIN = "iron_mine_chain"
	const WATER_WELL_CHAIN = "water_well_chain"
	const POWER_PLANT_CHAIN = "power_plant_chain"
	const LUMBER_CHAIN = "lumber_chain"
	const STEEL_CHAIN = "steel_chain"
	const FOOD_CHAIN = "food_chain"
	const FURNITURE_CHAIN = "furniture_chain"
	const ELECTRONICS_CHAIN = "electronics_chain"
	const CAR_CHAIN = "car_chain"
