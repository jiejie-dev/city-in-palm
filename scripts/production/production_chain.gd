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
	const WOODCUTTER_CHAIN = "woodcutter_chain"
	const QUARRY_CHAIN = "quarry_chain"
	const IRON_MINE_CHAIN = "iron_mine_chain"
	const FARM_CHAIN = "farm_chain"
	const FISHERY_CHAIN = "fishery_chain"
	const WATER_WELL_CHAIN = "water_well_chain"
	const POWER_PLANT_CHAIN = "power_plant_chain"
	const LUMBER_MILL_CHAIN = "lumber_mill_chain"
	const STEEL_MILL_CHAIN = "steel_mill_chain"
	const TEXTILE_MILL_CHAIN = "textile_mill_chain"
	const FOOD_PROCESSING_PLANT_CHAIN = "food_processing_plant_chain"
	const CHEMICAL_PLANT_CHAIN = "chemical_plant_chain"
	const ELECTRONICS_FACTORY_CHAIN = "electronics_factory_chain"
	const FURNITURE_CHAIN = "furniture_chain"
	const FURNITURE_FACTORY_CHAIN = "furniture_factory_chain"
	const CAR_FACTORY_CHAIN = "car_factory_chain"
	const CHIP_FACTORY_CHAIN = "chip_factory_chain"
	const AIRCRAFT_FACTORY_CHAIN = "aircraft_factory_chain"
