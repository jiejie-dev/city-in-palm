class_name UIIconRegistry
extends RefCounted
## 资源/工具图标：优先加载 `assets/ui/icons/` 矢量纹理，缺失时回退 emoji

const ICON_DIR := "res://assets/ui/icons/resources/"
const POPULATION_ID := "population"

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

const POPULATION_GLYPH := "👥"

static var _icon_cache: Dictionary = {}


static func get_resource_icon(resource_id: String) -> Texture2D:
	return _load_icon(resource_id)


static func get_population_icon() -> Texture2D:
	return _load_icon(POPULATION_ID)


static func get_resource_glyph(resource_id: String) -> String:
	return RESOURCE_GLYPHS.get(resource_id, "●")


static func get_population_glyph() -> String:
	return POPULATION_GLYPH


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


static func has_resource_icon(resource_id: String) -> bool:
	return ResourceLoader.exists(_icon_path(resource_id))


static func _load_icon(icon_id: String) -> Texture2D:
	if _icon_cache.has(icon_id):
		var cached = _icon_cache[icon_id]
		return cached as Texture2D if cached else null

	var path := _icon_path(icon_id)
	if not ResourceLoader.exists(path):
		_icon_cache[icon_id] = null
		return null

	var texture := load(path) as Texture2D
	_icon_cache[icon_id] = texture
	return texture


static func _icon_path(icon_id: String) -> String:
	return "%s%s.svg" % [ICON_DIR, icon_id]
