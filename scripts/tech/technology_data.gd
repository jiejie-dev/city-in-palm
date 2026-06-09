class_name TechnologyData
extends Resource
## 科技配置数据

enum TechCategory {
	AGRICULTURE,
	MINING,
	MANUFACTURING,
	COMMERCE,
	ROAD,
	TRANSPORTATION,
	WATER,
	POWER,
	HEALTHCARE,
	EDUCATION,
	CIVIC,
	ADVANCED,
}

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var category: TechCategory = TechCategory.ADVANCED
@export var research_cost: float = 100.0
@export var prerequisites: Array[String] = []
@export var unlocks_buildings: Array[String] = []
@export var effects: Dictionary = {}


static func category_display_name(category: TechCategory) -> String:
	match category:
		TechCategory.AGRICULTURE:
			return "农业"
		TechCategory.MINING:
			return "采矿"
		TechCategory.MANUFACTURING:
			return "制造"
		TechCategory.COMMERCE:
			return "商业"
		TechCategory.ROAD:
			return "道路"
		TechCategory.TRANSPORTATION:
			return "交通"
		TechCategory.WATER:
			return "水利"
		TechCategory.POWER:
			return "电力"
		TechCategory.HEALTHCARE:
			return "医疗"
		TechCategory.EDUCATION:
			return "教育"
		TechCategory.CIVIC:
			return "市政"
		_:
			return "高级"
