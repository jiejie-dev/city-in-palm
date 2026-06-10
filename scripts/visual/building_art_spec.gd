class_name BuildingArtSpec
extends RefCounted
## 建筑视觉尺寸规范，对齐 docs/09-art-style-guide.md

const FOOTPRINT_PAD_HEIGHT := UrbanWalkwaySpec.PLATFORM_THICKNESS
const FOOTPRINT_PAD_FILL_RATIO := 1.0
const FOOTPRINT_BODY_FILL_RATIO := 0.76
const ROAD_WIDTH_RATIO := 0.58


## 程序化 footprint 地台边长（完整逻辑占地，如 1×1 = 10m）
static func get_full_footprint_extent(config: BuildingData) -> float:
	var size_value: int = config.size + 1
	return float(size_value) * Constants.CELL_SIZE * FOOTPRINT_PAD_FILL_RATIO


## 建筑主体水平缩放目标边长（留边，如 1×1 ≈ 7.6m）
static func get_footprint_extent(config: BuildingData) -> float:
	var size_value: int = config.size + 1
	return float(size_value) * Constants.CELL_SIZE * FOOTPRINT_BODY_FILL_RATIO


static func get_target_height(config: BuildingData) -> float:
	var size_value: int = config.size + 1
	var base_size := float(size_value) * Constants.CELL_SIZE
	match config.category:
		Constants.BuildingCategory.RESIDENTIAL:
			return base_size * 0.82
		Constants.BuildingCategory.COMMERCIAL:
			return base_size * 1.05
		Constants.BuildingCategory.INDUSTRIAL:
			return base_size * 0.62
		Constants.BuildingCategory.AGRICULTURE:
			return base_size * 0.48
		Constants.BuildingCategory.HEALTHCARE:
			return base_size * 0.95
		Constants.BuildingCategory.EDUCATION:
			return base_size * 0.92
		Constants.BuildingCategory.CIVIC:
			return base_size * 1.0
		Constants.BuildingCategory.WATER:
			return base_size * 0.45
		Constants.BuildingCategory.POWER:
			return base_size * 0.68
		Constants.BuildingCategory.LOGISTICS:
			return base_size * 0.72
		Constants.BuildingCategory.PARKS:
			return base_size * 0.32
		Constants.BuildingCategory.SPECIAL:
			return base_size * 1.25
		Constants.BuildingCategory.TRANSPORTATION:
			return base_size * 0.75
		_:
			return base_size * 0.78
