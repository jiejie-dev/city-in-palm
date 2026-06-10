class_name UIIconRegistry
extends RefCounted
## 资源与 HUD 图标：优先加载 `assets/ui/icons/` 矢量纹理，缺失时回退 emoji
## SVG 导入倍率见 `SVG_IMPORT_SCALE`（与 `assets/ui/icons/**/*.svg.import` 同步）

const SVG_IMPORT_SCALE := 4.0
const RESOURCE_ICON_DIR := "res://assets/ui/icons/resources/"
const TOOL_ICON_DIR := "res://assets/ui/icons/tools/"
const BUILDING_ICON_DIR := "res://assets/ui/icons/buildings/"
const SUBCATEGORY_ICON_DIR := "res://assets/ui/icons/subcategories/"
const UI_ICON_DIR := "res://assets/ui/icons/ui/"
const POPULATION_ID := "population"

const CATEGORY_ICON_IDS := {
	Constants.BuildingCategory.ROAD: "road",
	Constants.BuildingCategory.TRANSPORTATION: "transportation",
	Constants.BuildingCategory.RESIDENTIAL: "residential",
	Constants.BuildingCategory.COMMERCIAL: "commercial",
	Constants.BuildingCategory.INDUSTRIAL: "industrial",
	Constants.BuildingCategory.AGRICULTURE: "agriculture",
	Constants.BuildingCategory.HEALTHCARE: "healthcare",
	Constants.BuildingCategory.EDUCATION: "education",
	Constants.BuildingCategory.CIVIC: "civic",
	Constants.BuildingCategory.WATER: "water",
	Constants.BuildingCategory.POWER: "power",
	Constants.BuildingCategory.LOGISTICS: "logistics",
	Constants.BuildingCategory.PARKS: "parks",
	Constants.BuildingCategory.SPECIAL: "special",
}

const HUD_ACTION_ICON_IDS := {
	"market": "market",
	"tech": "tech",
	"milestone": "milestone",
	"bulldozer": "bulldozer",
	"menu": "menu",
}

const RESOURCE_GLYPHS := {
	ResourceData.Ids.GOLD: "🪙",
	ResourceData.Ids.WOOD: "🪵",
	ResourceData.Ids.STONE: "🪨",
	ResourceData.Ids.IRON_ORE: "⛏",
	ResourceData.Ids.FOOD: "🌾",
	ResourceData.Ids.WATER: "💧",
	ResourceData.Ids.ENERGY: "⚡",
	ResourceData.Ids.COAL: "🪨",
}

const CATEGORY_GLYPHS := {
	Constants.BuildingCategory.ROAD: "🛣️",
	Constants.BuildingCategory.TRANSPORTATION: "🚇",
	Constants.BuildingCategory.RESIDENTIAL: "🏠",
	Constants.BuildingCategory.COMMERCIAL: "🏪",
	Constants.BuildingCategory.INDUSTRIAL: "🏭",
	Constants.BuildingCategory.AGRICULTURE: "🌾",
	Constants.BuildingCategory.HEALTHCARE: "🏥",
	Constants.BuildingCategory.EDUCATION: "📚",
	Constants.BuildingCategory.CIVIC: "🏛️",
	Constants.BuildingCategory.WATER: "💧",
	Constants.BuildingCategory.POWER: "⚡",
	Constants.BuildingCategory.LOGISTICS: "📦",
	Constants.BuildingCategory.PARKS: "🌳",
	Constants.BuildingCategory.SPECIAL: "⭐",
}

const HUD_ACTION_GLYPHS := {
	"market": "🛒",
	"tech": "🔬",
	"milestone": "🏆",
	"bulldozer": "🚜",
	"menu": "☰",
}

const SUBCATEGORY_ICON_IDS := {
	"低密住宅": "low_density_housing",
	"中密住宅": "mid_density_housing",
	"高密住宅": "high_density_housing",
	"高级住宅": "luxury_housing",
	"零售": "retail",
	"市场": "market",
	"商场": "mall",
	"交易中心": "trade_center",
	"诊所": "clinic",
	"医院": "hospital",
	"急救中心": "emergency",
	"公共卫生": "public_health",
	"小学": "elementary",
	"中学": "middle_school",
	"大学": "university",
	"研究所": "research",
	"火力发电": "coal_power",
	"水力发电": "hydro_power",
	"天然气发电": "gas_power",
	"风力发电": "wind_power",
	"太阳能发电": "solar_power",
	"地热发电": "geo_power",
	"核能发电": "nuclear_power",
	"输配电与储能": "grid_storage",
	"取水": "water_intake",
	"净水": "water_purify",
	"排污": "sewage_outlet",
	"污水处理": "sewage_treatment",
	"独立管线": "pipeline",
	"小型道路": "road_small",
	"中型道路": "road_medium",
	"大型道路": "road_large",
	"快速路": "expressway",
	"特殊道路": "road_special",
	"公交": "bus",
	"客运铁路": "passenger_rail",
	"货运铁路": "freight_rail",
	"港口": "harbor",
	"机场": "airport",
	"枢纽": "transport_hub",
	"资源采集": "extraction",
	"加工制造": "manufacturing",
	"高级制造": "advanced_mfg",
	"污染控制": "pollution_control",
	"农场": "farm",
	"畜牧": "ranch",
	"渔业": "fishery",
	"温室": "greenhouse",
	"农业加工": "agri_processing",
	"行政": "administration",
	"警察": "police",
	"消防": "fire",
	"垃圾处理": "waste",
	"行政服务": "admin_service",
	"仓库": "warehouse",
	"物流中心": "logistics_center",
	"货运站": "freight_station",
	"配送中心": "distribution",
	"公园": "park",
	"体育馆": "stadium",
	"广场": "plaza",
	"文化设施": "culture",
	"地标": "landmark",
	"纪念建筑": "monument",
	"剧情建筑": "story",
	"全部": "grid_storage",
}

const POPULATION_GLYPH := "👥"

static var _icon_cache: Dictionary = {}


static func get_resource_icon(resource_id: String) -> Texture2D:
	return _load_icon(RESOURCE_ICON_DIR, resource_id)


static func get_population_icon() -> Texture2D:
	return _load_icon(RESOURCE_ICON_DIR, POPULATION_ID)


static func get_category_icon(category_id: int) -> Texture2D:
	var icon_id: String = CATEGORY_ICON_IDS.get(category_id, "")
	if icon_id == "":
		return null
	return _load_icon(TOOL_ICON_DIR, icon_id)


static func get_hud_action_icon(action_id: String) -> Texture2D:
	var icon_id: String = HUD_ACTION_ICON_IDS.get(action_id, "")
	if icon_id == "":
		return null
	return _load_icon(TOOL_ICON_DIR, icon_id)


static func get_building_icon(building_id: String) -> Texture2D:
	if building_id == "":
		return null
	return _load_icon(BUILDING_ICON_DIR, building_id)


static func get_subcategory_icon(subcategory: String) -> Texture2D:
	var icon_id: String = SUBCATEGORY_ICON_IDS.get(subcategory, "")
	if icon_id == "":
		return null
	return _load_icon(SUBCATEGORY_ICON_DIR, icon_id)


static func get_lock_icon() -> Texture2D:
	return _load_icon(UI_ICON_DIR, "lock")


static func get_resource_glyph(resource_id: String) -> String:
	return RESOURCE_GLYPHS.get(resource_id, "●")


static func get_category_glyph(category_id: int) -> String:
	return CATEGORY_GLYPHS.get(category_id, "🏗️")


static func get_hud_action_glyph(action_id: String) -> String:
	return HUD_ACTION_GLYPHS.get(action_id, "●")


static func get_population_glyph() -> String:
	return POPULATION_GLYPH


static func configure_icon_texture_rect(texture_rect: TextureRect) -> void:
	if texture_rect == null:
		return
	texture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	texture_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED


static func get_resource_display(resource_id: String) -> Dictionary:
	var icon := get_resource_icon(resource_id)
	return {
		"icon": icon,
		"glyph": "" if icon else get_resource_glyph(resource_id),
	}


static func get_population_display() -> Dictionary:
	var icon := get_population_icon()
	return {
		"icon": icon,
		"glyph": "" if icon else get_population_glyph(),
	}


static func get_category_display(category_id: int) -> Dictionary:
	var icon := get_category_icon(category_id)
	return {
		"icon": icon,
		"glyph": "" if icon else get_category_glyph(category_id),
	}


static func get_hud_action_display(action_id: String) -> Dictionary:
	var icon := get_hud_action_icon(action_id)
	return {
		"icon": icon,
		"glyph": "" if icon else get_hud_action_glyph(action_id),
	}


static func has_category_icon(category_id: int) -> bool:
	var icon_id: String = CATEGORY_ICON_IDS.get(category_id, "")
	return icon_id != "" and FileAccess.file_exists(_icon_path(TOOL_ICON_DIR, icon_id))


static func has_hud_action_icon(action_id: String) -> bool:
	var icon_id: String = HUD_ACTION_ICON_IDS.get(action_id, "")
	return icon_id != "" and FileAccess.file_exists(_icon_path(TOOL_ICON_DIR, icon_id))


static func has_resource_icon(resource_id: String) -> bool:
	return FileAccess.file_exists(_icon_path(RESOURCE_ICON_DIR, resource_id))


static func _load_icon(icon_dir: String, icon_id: String) -> Texture2D:
	var cache_key := "%s:%s" % [icon_dir, icon_id]
	if _icon_cache.has(cache_key):
		var cached = _icon_cache[cache_key]
		return cached as Texture2D if cached else null

	var path := _icon_path(icon_dir, icon_id)
	if not FileAccess.file_exists(path):
		_icon_cache[cache_key] = null
		return null

	if not ResourceLoader.exists(path):
		_icon_cache[cache_key] = null
		return null

	var texture := load(path) as Texture2D
	_icon_cache[cache_key] = texture
	return texture


static func _icon_path(icon_dir: String, icon_id: String) -> String:
	return "%s%s.svg" % [icon_dir, icon_id]
