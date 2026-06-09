class_name ResourceData
extends Resource
## 资源配置数据

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var type: Constants.ResourceType = Constants.ResourceType.BASIC
@export var icon: Texture2D

@export_group("经济属性")
@export var base_price: float = 1.0
@export var min_price: float = 0.0
@export var max_price: float = 100.0
@export var price_volatility: float = 0.1

@export_group("存储属性")
@export var default_max_storage: int = 1000
@export var is_tradeable: bool = true
@export var is_storable: bool = true


## 预定义的资源ID常量
class Ids:
	# 基础资源
	const WOOD = "wood"
	const STONE = "stone"
	const IRON_ORE = "iron_ore"
	const FOOD = "food"
	const WATER = "water"
	const ENERGY = "energy"
	const COAL = "coal"
	const COTTON = "cotton"
	const OIL = "oil"
	const SILICON = "silicon"
	const COPPER = "copper"
	const RUBBER = "rubber"
	const RARE_METAL = "rare_metal"

	# 加工资源
	const LUMBER = "lumber"
	const STEEL = "steel"
	const CLOTH = "cloth"
	const PROCESSED_FOOD = "processed_food"
	const CHEMICALS = "chemicals"
	const ELECTRONICS = "electronics"
	const CONCRETE = "concrete"
	const GLASS = "glass"
	const TITANIUM_ALLOY = "titanium_alloy"
	const COMPOSITE_MATERIAL = "composite_material"

	# 高级商品
	const FURNITURE = "furniture"
	const CAR = "car"
	const CHIP = "chip"
	const AIRCRAFT = "aircraft"

	# 特殊资源
	const GOLD = "gold"
	const DIAMOND = "diamond"
	const CREDIT = "credit"

	## 顶部 HUD 资源栏显示顺序（含金币与 Phase 1/2 早期基础资源）
	const HUD_BASIC_RESOURCE_IDS := [
		GOLD,
		WOOD,
		STONE,
		IRON_ORE,
		FOOD,
		WATER,
		ENERGY,
		COAL,
	]
