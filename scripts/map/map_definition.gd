class_name MapDefinition
extends Resource
## 地图模板定义，用于生成可复现地形和资源层。

@export var id: String = "default_map"
@export var display_name: String = "默认平原"
@export_multiline var description: String = ""
@export var size: Vector2i = Vector2i(Constants.INITIAL_GRID_SIZE, Constants.INITIAL_GRID_SIZE)
@export var default_seed: int = 24680
@export var terrain_profile: Dictionary = {
	"forest_density": 0.2,
	"mountain_density": 0.1,
	"water_density": 0.12,
}
@export var surface_resource_profile: Dictionary = {
	"forest": {"terrain_weight": 0.8, "noise_weight": 0.2},
	"stone": {"terrain_weight": 0.75, "noise_weight": 0.25},
}
@export var underground_resource_profile: Dictionary = {
	"groundwater": {"base": 0.45, "water_bonus": 0.35, "noise_weight": 0.2},
	"iron_ore": {"mountain_bonus": 0.55, "noise_weight": 0.45},
}
