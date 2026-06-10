class_name UIIconRegistry
extends RefCounted
## 资源/工具图标占位：Sprint D 前用 emoji，后续换 `assets/ui/icons/` 纹理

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


static func get_resource_glyph(resource_id: String) -> String:
	return RESOURCE_GLYPHS.get(resource_id, "●")


static func get_population_glyph() -> String:
	return POPULATION_GLYPH
