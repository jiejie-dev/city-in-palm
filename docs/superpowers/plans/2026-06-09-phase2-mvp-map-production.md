# Phase 2 MVP Map Production Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 建立默认地图定义、可复现资源层、采集效率倍率和调试热力图，完成 Phase 2 MVP 的地图到生产闭环。

**Architecture:** `GridManager` 继续作为地图运行时入口，新增资源层生成、查询、存档和采集效率接口；`ProductionManager` 在现有建筑效率与市政倍率之外叠加地图倍率；`GridVisualizer` 复用当前地形网格绘制并增加调试模式颜色。新资源配置用 `MapDefinition` `.tres` 数据驱动，默认地图缺失时由代码回退到内置默认值。

**Tech Stack:** Godot 4.6、GDScript、Resource `.tres`、Autoload 单例、现有 `McpTestSuite` 测试框架。

---

## 文件结构与职责

- Create: `scripts/map/map_definition.gd`：地图定义资源类型，声明默认 seed、尺寸和资源层 profile。
- Create: `resources/maps/default_map.tres`：默认地图模板，供新游戏和旧存档缺失地图字段时使用。
- Modify: `scripts/grid/grid_manager.gd`：加载地图定义，生成资源层，提供资源层查询、采集倍率和存档恢复。
- Modify: `scripts/production/production_manager.gd`：在生产链效率计算中叠加地图资源倍率，并在状态报告中暴露该倍率。
- Modify: `scripts/grid/grid_visualizer.gd`：增加 `debug_overlay_mode`、模式切换和按资源层强度着色。
- Modify: `scripts/game_scene.gd`：增加调试热力图快捷键，调用 `GridVisualizer` 切换模式。
- Modify: `tests/test_grid_manager.gd`：覆盖资源层 seed 复现、资源层存档、采集倍率。
- Modify: `tests/test_prototype_production.gd`：覆盖生产状态报告和生产推进使用地图倍率。
- Modify: `tests/test_grid_visualizer.gd`：覆盖调试热力图模式切换与颜色差异。

---

### Task 1: MapDefinition 与默认地图资源

**Files:**
- Create: `scripts/map/map_definition.gd`
- Create: `resources/maps/default_map.tres`
- Test: `tests/test_grid_manager.gd`

- [ ] **Step 1: 写默认地图定义红灯测试**

在 `tests/test_grid_manager.gd` 顶部常量区添加：

```gdscript
const MAP_DEFINITION_PATH := "res://scripts/map/map_definition.gd"
```

在 `tests/test_grid_manager.gd` 增加：

```gdscript
func test_default_map_definition_resource_exists() -> void:
	var map_definition_script: Script = ResourceLoader.load(
		MAP_DEFINITION_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	assert_true(map_definition_script != null, "Phase 2 MVP 需要 MapDefinition 资源类型")

	var default_map = load("res://resources/maps/default_map.tres")
	assert_true(default_map != null, "默认地图资源需要存在")
	assert_eq(default_map.id, "default_map", "默认地图 id 需要稳定用于存档")
	assert_eq(default_map.size, Vector2i(100, 100), "默认地图应保持 Phase 1 的 100x100 初始尺寸")
	assert_true(default_map.default_seed > 0, "默认地图需要固定 seed 以便复现")
	assert_true(default_map.surface_resource_profile.has("forest"), "默认地图需要声明森林资源层")
	assert_true(default_map.surface_resource_profile.has("stone"), "默认地图需要声明石材资源层")
	assert_true(default_map.underground_resource_profile.has("groundwater"), "默认地图需要声明地下水资源层")
	assert_true(default_map.underground_resource_profile.has("iron_ore"), "默认地图需要声明铁矿资源层")
```

- [ ] **Step 2: 运行红灯测试**

Run: `"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_manager --test default_map_definition_resource_exists`

Expected: FAIL，提示 `scripts/map/map_definition.gd` 或 `resources/maps/default_map.tres` 不存在。

- [ ] **Step 3: 创建 MapDefinition 类型**

创建 `scripts/map/map_definition.gd`：

```gdscript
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
```

- [ ] **Step 4: 创建默认地图资源**

创建 `resources/maps/default_map.tres`：

```ini
[gd_resource type="Resource" script_class="MapDefinition" load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/map/map_definition.gd" id="1_map_definition"]

[resource]
script = ExtResource("1_map_definition")
id = "default_map"
display_name = "默认平原"
description = "Phase 2 MVP 默认地图，包含森林、石材、地下水和铁矿资源层。"
size = Vector2i(100, 100)
default_seed = 24680
terrain_profile = {"forest_density": 0.2, "mountain_density": 0.1, "water_density": 0.12}
surface_resource_profile = {"forest": {"terrain_weight": 0.8, "noise_weight": 0.2}, "stone": {"terrain_weight": 0.75, "noise_weight": 0.25}}
underground_resource_profile = {"groundwater": {"base": 0.45, "water_bonus": 0.35, "noise_weight": 0.2}, "iron_ore": {"mountain_bonus": 0.55, "noise_weight": 0.45}}
```

- [ ] **Step 5: 运行测试确认通过**

Run: `"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_manager --test default_map_definition_resource_exists`

Expected: PASS。

- [ ] **Step 6: 提交**

```bash
git add scripts/map/map_definition.gd resources/maps/default_map.tres tests/test_grid_manager.gd
git commit -m "feat: add default map definition"
```

---

### Task 2: GridManager 资源层生成与存档

**Files:**
- Modify: `scripts/grid/grid_manager.gd`
- Test: `tests/test_grid_manager.gd`

- [ ] **Step 1: 写资源层 seed 复现红灯测试**

在 `tests/test_grid_manager.gd` 增加：

```gdscript
func test_resource_layers_are_seeded_and_queryable() -> void:
	var first_grid_manager: Node = _create_grid_manager()
	var second_grid_manager: Node = _create_grid_manager()

	first_grid_manager.set("seed_value", 13579)
	second_grid_manager.set("seed_value", 13579)
	first_grid_manager.call("initialize_grid_with_size", 32, 32)
	second_grid_manager.call("initialize_grid_with_size", 32, 32)

	assert_true(first_grid_manager.has_method("get_resource_layer_value"), "GridManager 需要提供资源层查询")
	assert_eq(
		_get_layer_signature(first_grid_manager, "forest"),
		_get_layer_signature(second_grid_manager, "forest"),
		"同一 seed 的森林资源层应完全一致"
	)
	assert_eq(
		_get_layer_signature(first_grid_manager, "groundwater"),
		_get_layer_signature(second_grid_manager, "groundwater"),
		"同一 seed 的地下水资源层应完全一致"
	)
	assert_ne(
		_get_layer_signature(first_grid_manager, "forest"),
		_get_layer_signature(first_grid_manager, "groundwater"),
		"不同资源层应有不同分布"
	)

	first_grid_manager.free()
	second_grid_manager.free()
```

在文件底部增加辅助函数：

```gdscript
func _get_layer_signature(grid_manager: Node, layer_id: String) -> String:
	var parts: Array[String] = []
	for x in range(grid_manager.get("grid_width")):
		for y in range(grid_manager.get("grid_height")):
			var value: float = grid_manager.call("get_resource_layer_value", Vector2i(x, y), layer_id)
			parts.append("%.2f" % value)
	return ",".join(parts)
```

- [ ] **Step 2: 运行红灯测试**

Run: `"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_manager --test resource_layers_are_seeded_and_queryable`

Expected: FAIL，提示缺少 `get_resource_layer_value`。

- [ ] **Step 3: 在 GridManager 添加资源层字段和默认地图加载**

在 `scripts/grid/grid_manager.gd` 顶部 preload 和字段区加入：

```gdscript
const DEFAULT_MAP_PATH := "res://resources/maps/default_map.tres"

var current_map_id: String = "default_map"
var current_map_definition: MapDefinition
var _resource_layers: Dictionary = {}  # layer_id -> Array[Array[float]]
```

在 `initialize_grid_with_size()` 开头设置地图定义与 profile：

```gdscript
func initialize_grid_with_size(width: int, height: int) -> void:
	_ensure_map_definition()
	_apply_map_definition_profile()
	var clamped_size := _clamp_grid_size(width, height)
	if current_map_definition and width == Constants.INITIAL_GRID_SIZE and height == Constants.INITIAL_GRID_SIZE:
		clamped_size = _clamp_grid_size(current_map_definition.size.x, current_map_definition.size.y)
	grid_width = clamped_size.x
	grid_height = clamped_size.y
	_building_positions.clear()
	_building_sizes.clear()
	_utility_sources_by_position.clear()
	_utility_source_positions_by_building.clear()
	_resource_layers.clear()
```

在同文件新增：

```gdscript
func _ensure_map_definition() -> void:
	if current_map_definition:
		return
	var loaded = load(DEFAULT_MAP_PATH)
	if loaded is MapDefinition:
		current_map_definition = loaded
		current_map_id = current_map_definition.id
		if seed_value == 0:
			seed_value = current_map_definition.default_seed
		return

	push_warning("[GridManager] Default map definition missing, using built-in fallback")
	current_map_definition = MapDefinition.new()
	current_map_id = current_map_definition.id
	if seed_value == 0:
		seed_value = current_map_definition.default_seed


func _apply_map_definition_profile() -> void:
	if not current_map_definition:
		return
	var terrain_profile := current_map_definition.terrain_profile
	forest_density = float(terrain_profile.get("forest_density", forest_density))
	mountain_density = float(terrain_profile.get("mountain_density", mountain_density))
	water_density = float(terrain_profile.get("water_density", water_density))
```

- [ ] **Step 4: 生成资源层**

在 `_generate_terrain()` 末尾追加：

```gdscript
	_generate_resource_layers(height_scores, offset_x, offset_y)
```

在 `scripts/grid/grid_manager.gd` 新增：

```gdscript
func _generate_resource_layers(height_scores: Dictionary, offset_x: float, offset_y: float) -> void:
	_resource_layers.clear()
	for layer_id in ["forest", "stone", "groundwater", "iron_ore"]:
		_resource_layers[layer_id] = _create_empty_resource_layer()

	for x in range(grid_width):
		for y in range(grid_height):
			var pos := Vector2i(x, y)
			var tile := get_tile_at(pos)
			var height := float(height_scores.get(pos, 0.5))
			var resource_noise := _get_resource_noise(x, y, offset_x, offset_y)
			_set_resource_layer_value(pos, "forest", _calculate_forest_value(tile, resource_noise))
			_set_resource_layer_value(pos, "stone", _calculate_stone_value(tile, height, resource_noise))
			_set_resource_layer_value(pos, "groundwater", _calculate_groundwater_value(tile, height, resource_noise))
			_set_resource_layer_value(pos, "iron_ore", _calculate_iron_ore_value(tile, height, resource_noise))


func _create_empty_resource_layer() -> Array:
	var layer: Array = []
	layer.resize(grid_width)
	for x in range(grid_width):
		layer[x] = []
		layer[x].resize(grid_height)
		for y in range(grid_height):
			layer[x][y] = 0.0
	return layer


func _get_resource_noise(x: int, y: int, offset_x: float, offset_y: float) -> float:
	var broad := sin((x + offset_y) * 0.043) * cos((y + offset_x) * 0.039) * 0.5 + 0.5
	var detail := sin((x + offset_x) * 0.19 + cos((y + offset_y) * 0.17)) * 0.5 + 0.5
	return clampf(broad * 0.7 + detail * 0.3, 0.0, 1.0)


func _calculate_forest_value(tile: GridTileData, noise_value: float) -> float:
	var terrain_bonus := 1.0 if tile and tile.type == Constants.TileType.FOREST else 0.0
	return clampf(terrain_bonus * 0.8 + noise_value * 0.2, 0.0, 1.0)


func _calculate_stone_value(tile: GridTileData, height: float, noise_value: float) -> float:
	var terrain_bonus := 1.0 if tile and tile.type == Constants.TileType.MOUNTAIN else 0.0
	return clampf(terrain_bonus * 0.75 + height * 0.15 + noise_value * 0.1, 0.0, 1.0)


func _calculate_groundwater_value(tile: GridTileData, height: float, noise_value: float) -> float:
	var water_bonus := 0.35 if tile and tile.type == Constants.TileType.WATER else 0.0
	return clampf(0.45 + water_bonus + (1.0 - height) * 0.15 + noise_value * 0.05, 0.0, 1.0)


func _calculate_iron_ore_value(tile: GridTileData, height: float, noise_value: float) -> float:
	var mountain_bonus := 0.55 if tile and tile.type == Constants.TileType.MOUNTAIN else 0.0
	return clampf(mountain_bonus + height * 0.25 + noise_value * 0.2, 0.0, 1.0)
```

- [ ] **Step 5: 增加查询接口**

在 `scripts/grid/grid_manager.gd` 新增：

```gdscript
func get_resource_layer_value(pos: Vector2i, layer_id: String) -> float:
	if not is_valid_grid_position(pos):
		return 0.0
	if not _resource_layers.has(layer_id):
		return 0.0
	var layer: Array = _resource_layers[layer_id]
	if pos.x >= layer.size() or pos.y >= layer[pos.x].size():
		return 0.0
	return float(layer[pos.x][pos.y])


func get_average_resource_layer_value(pos: Vector2i, size: Constants.BuildingSize, layer_id: String) -> float:
	var footprint := get_building_footprint(pos, size)
	if footprint.is_empty():
		return 0.0
	var total := 0.0
	var valid_count := 0
	for tile_pos in footprint:
		if is_valid_grid_position(tile_pos):
			total += get_resource_layer_value(tile_pos, layer_id)
			valid_count += 1
	if valid_count == 0:
		return 0.0
	return total / float(valid_count)


func _set_resource_layer_value(pos: Vector2i, layer_id: String, value: float) -> void:
	if not is_valid_grid_position(pos):
		return
	if not _resource_layers.has(layer_id):
		_resource_layers[layer_id] = _create_empty_resource_layer()
	_resource_layers[layer_id][pos.x][pos.y] = clampf(value, 0.0, 1.0)
```

- [ ] **Step 6: 写资源层存档红灯测试**

在 `tests/test_grid_manager.gd` 增加：

```gdscript
func test_resource_layers_round_trip_through_grid_save_data() -> void:
	var grid_manager: Node = _create_grid_manager()
	grid_manager.set("seed_value", 97531)
	grid_manager.call("initialize_grid_with_size", 24, 24)

	var before := grid_manager.call("get_resource_layer_value", Vector2i(7, 8), "iron_ore")
	var save_data: Dictionary = grid_manager.call("get_grid_save_data")

	assert_eq(save_data.get("map_id", ""), "default_map", "网格存档需要记录地图 id")
	assert_true(save_data.has("resource_layers"), "网格存档需要记录资源层")

	var restored: Node = _create_grid_manager()
	restored.call("load_from_dict", save_data)
	var after := restored.call("get_resource_layer_value", Vector2i(7, 8), "iron_ore")

	assert_eq(after, before, "读档后资源层强度应保持一致")

	grid_manager.free()
	restored.free()
```

- [ ] **Step 7: 实现资源层存档恢复**

更新 `get_grid_save_data()` 返回值：

```gdscript
	return {
		"width": grid_width,
		"height": grid_height,
		"seed": seed_value,
		"map_id": current_map_id,
		"resource_layers": _serialize_resource_layers(),
		"tiles": tiles_data
	}
```

在 `load_from_dict()` 中读取 map 字段，并在应用 tiles 前恢复资源层：

```gdscript
	current_map_id = data.get("map_id", "default_map")
	seed_value = data.get("seed", 0)

	initialize_grid_with_size(width, height)
	if data.has("resource_layers"):
		_load_resource_layers(data.get("resource_layers", {}))
```

新增序列化辅助：

```gdscript
func _serialize_resource_layers() -> Dictionary:
	var result := {}
	for layer_id in _resource_layers:
		var values: Array = []
		for x in range(grid_width):
			for y in range(grid_height):
				values.append(float(_resource_layers[layer_id][x][y]))
		result[layer_id] = values
	return result


func _load_resource_layers(data: Dictionary) -> void:
	for layer_id in data:
		var values: Array = data.get(layer_id, [])
		var layer := _create_empty_resource_layer()
		var index := 0
		for x in range(grid_width):
			for y in range(grid_height):
				if index < values.size():
					layer[x][y] = clampf(float(values[index]), 0.0, 1.0)
				index += 1
		_resource_layers[layer_id] = layer
```

- [ ] **Step 8: 运行测试确认通过**

Run:

```bash
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_manager --test resource_layers_are_seeded_and_queryable
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_manager --test resource_layers_round_trip_through_grid_save_data
```

Expected: 两个测试 PASS。

- [ ] **Step 9: 提交**

```bash
git add scripts/grid/grid_manager.gd tests/test_grid_manager.gd
git commit -m "feat: generate map resource layers"
```

---

### Task 3: 采集建筑地图效率倍率

**Files:**
- Modify: `scripts/grid/grid_manager.gd`
- Modify: `scripts/production/production_manager.gd`
- Test: `tests/test_grid_manager.gd`
- Test: `tests/test_prototype_production.gd`

- [ ] **Step 1: 写 GridManager 采集倍率红灯测试**

在 `tests/test_grid_manager.gd` 增加：

```gdscript
func test_extraction_efficiency_uses_building_resource_layer() -> void:
	var grid_manager: Node = _create_grid_manager()
	grid_manager.call("initialize_grid_with_size", 8, 8)

	var woodcutter: BuildingData = load("res://resources/buildings/woodcutter.tres")
	var water_well: BuildingData = load("res://resources/buildings/water_well.tres")

	grid_manager.call("set_resource_layer_value_for_test", Vector2i(2, 2), "forest", 1.0)
	grid_manager.call("set_resource_layer_value_for_test", Vector2i(4, 4), "forest", 0.0)
	grid_manager.call("set_resource_layer_value_for_test", Vector2i(3, 3), "groundwater", 1.0)

	var rich_forest_multiplier: float = grid_manager.call("get_extraction_efficiency", Vector2i(2, 2), Constants.BuildingSize.SMALL, woodcutter)
	var poor_forest_multiplier: float = grid_manager.call("get_extraction_efficiency", Vector2i(4, 4), Constants.BuildingSize.SMALL, woodcutter)
	var water_multiplier: float = grid_manager.call("get_extraction_efficiency", Vector2i(3, 3), Constants.BuildingSize.SMALL, water_well)

	assert_gt(rich_forest_multiplier, poor_forest_multiplier, "森林资源越高，伐木场效率倍率应越高")
	assert_gt(water_multiplier, 1.0, "高地下水区域应提高水井效率")
	assert_gt(poor_forest_multiplier, 0.24, "低资源区也应保留可诊断的最低倍率")

	grid_manager.free()
```

- [ ] **Step 2: 运行红灯测试**

Run: `"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_manager --test extraction_efficiency_uses_building_resource_layer`

Expected: FAIL，提示缺少 `set_resource_layer_value_for_test` 或 `get_extraction_efficiency`。

- [ ] **Step 3: 实现采集倍率接口**

在 `scripts/grid/grid_manager.gd` 新增常量：

```gdscript
const EXTRACTION_LAYER_BY_BUILDING_ID := {
	"woodcutter": "forest",
	"quarry": "stone",
	"water_well": "groundwater",
	"iron_mine": "iron_ore",
}
const MIN_EXTRACTION_EFFICIENCY := 0.25
const MAX_EXTRACTION_EFFICIENCY := 1.5
```

新增方法：

```gdscript
func get_extraction_efficiency(
	pos: Vector2i,
	size: Constants.BuildingSize,
	building_config: BuildingData
) -> float:
	if building_config == null:
		return 1.0
	var layer_id: String = EXTRACTION_LAYER_BY_BUILDING_ID.get(building_config.id, "")
	if layer_id == "":
		return 1.0
	if not _resource_layers.has(layer_id):
		return 1.0
	var layer_value := get_average_resource_layer_value(pos, size, layer_id)
	return clampf(
		MIN_EXTRACTION_EFFICIENCY + layer_value * (MAX_EXTRACTION_EFFICIENCY - MIN_EXTRACTION_EFFICIENCY),
		MIN_EXTRACTION_EFFICIENCY,
		MAX_EXTRACTION_EFFICIENCY
	)


func set_resource_layer_value_for_test(pos: Vector2i, layer_id: String, value: float) -> void:
	_set_resource_layer_value(pos, layer_id, value)
```

- [ ] **Step 4: 写 ProductionManager 地图倍率红灯测试**

在 `tests/test_prototype_production.gd` 增加：

```gdscript
func test_production_status_report_includes_map_efficiency_multiplier() -> void:
	var production_manager_script: Script = ResourceLoader.load(
		PRODUCTION_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var manager = production_manager_script.new()
	var chain_config := ProductionChain.new()
	chain_config.id = "woodcutter_chain"
	chain_config.chain_name = "地图效率生产"
	chain_config.steps = [{
		"building_id": "woodcutter",
		"input": [],
		"output": [{"resource_id": "wood", "amount_per_cycle": 10}],
		"production_time": 1.0
	}]
	manager.set("_chain_configs", {"woodcutter_chain": chain_config})

	GridManager.initialize_grid_with_size(8, 8)
	GridManager.call("restore_building_occupancy", "map_efficiency_building", Vector2i(2, 2), Constants.BuildingSize.SMALL)
	GridManager.call("set_resource_layer_value_for_test", Vector2i(2, 2), "forest", 1.0)

	var chain: ProductionChainInstance = ProductionChainInstanceScript.create("woodcutter_chain", "map_efficiency_building")
	var report: Dictionary = manager.call("build_chain_status_report", chain)

	assert_true(report.has("map_efficiency_multiplier"), "生产状态报告需要暴露地图效率倍率")
	assert_gt(float(report.get("map_efficiency_multiplier", 0.0)), 1.0, "高资源层应提高生产状态报告中的地图倍率")

	GridManager.remove_building("map_efficiency_building")
	manager.free()
```

- [ ] **Step 5: 在 ProductionManager 叠加地图倍率**

在 `build_chain_status_report()` 返回字典中加入：

```gdscript
		"map_efficiency_multiplier": _get_map_efficiency_multiplier(instance, config),
```

在 `scripts/production/production_manager.gd` 新增统一效率计算辅助：

```gdscript
func _calculate_instance_efficiency(
	instance: ProductionChainInstance,
	config: ProductionChain,
	service_effect: Dictionary
) -> float:
	return (
		_get_base_building_efficiency(instance)
		* float(service_effect.get("efficiency_multiplier", 1.0))
		* _get_map_efficiency_multiplier(instance, config)
	)
```

把以下 5 个函数内的 `instance.efficiency = _get_base_building_efficiency(instance) * float(service_effect.get("efficiency_multiplier", 1.0))` 替换为：

```gdscript
instance.efficiency = _calculate_instance_efficiency(instance, config, service_effect)
```

替换位置必须覆盖：

- `create_production_chain()`
- `update_production()`
- `_complete_chain()`
- `resume_production_chain()`
- `try_resume_all_paused_chains()`

新增地图倍率辅助：

```gdscript
func _get_map_efficiency_multiplier(instance: ProductionChainInstance, config: ProductionChain) -> float:
	if not GridManager.has_method("get_extraction_efficiency"):
		return 1.0
	var building_config := _get_building_config_for_chain(instance, config)
	if building_config == null:
		return 1.0
	var pos: Variant = GridManager.get_building_position(instance.building_id)
	if pos == null:
		return 1.0
	return float(GridManager.call(
		"get_extraction_efficiency",
		pos,
		building_config.size,
		building_config
	))
```

- [ ] **Step 6: 运行测试确认通过**

Run:

```bash
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_manager --test extraction_efficiency_uses_building_resource_layer
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite prototype_production --test production_status_report_includes_map_efficiency_multiplier
```

Expected: 两个测试 PASS。

- [ ] **Step 7: 提交**

```bash
git add scripts/grid/grid_manager.gd scripts/production/production_manager.gd tests/test_grid_manager.gd tests/test_prototype_production.gd
git commit -m "feat: apply map resource efficiency to production"
```

---

### Task 4: 调试热力图模式

**Files:**
- Modify: `scripts/grid/grid_visualizer.gd`
- Test: `tests/test_grid_visualizer.gd`

- [ ] **Step 1: 写热力图模式红灯测试**

在 `tests/test_grid_visualizer.gd` 增加：

```gdscript
func test_grid_visualizer_supports_resource_debug_overlay_modes() -> void:
	var visualizer_script := FileAccess.get_file_as_string("res://scripts/grid/grid_visualizer.gd")

	assert_true(visualizer_script.contains("debug_overlay_mode"), "GridVisualizer 需要记录调试热力图模式")
	assert_true(visualizer_script.contains("set_debug_overlay_mode"), "GridVisualizer 需要提供模式切换接口")
	assert_true(visualizer_script.contains("cycle_debug_overlay_mode"), "GridVisualizer 需要提供快捷键循环接口")
	assert_true(visualizer_script.contains("get_debug_tile_color"), "GridVisualizer 需要集中计算调试颜色")
	assert_true(visualizer_script.contains("\"forest\""), "热力图需要支持森林资源层")
	assert_true(visualizer_script.contains("\"groundwater\""), "热力图需要支持地下水资源层")
	assert_true(visualizer_script.contains("\"iron_ore\""), "热力图需要支持铁矿资源层")
```

再增加一个对象级测试：

```gdscript
func test_debug_tile_color_changes_by_resource_strength() -> void:
	var visualizer_script: Script = ResourceLoader.load(
		"res://scripts/grid/grid_visualizer.gd",
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var visualizer = visualizer_script.new()

	assert_true(visualizer.has_method("get_debug_tile_color"), "GridVisualizer 需要暴露调试颜色计算便于测试")
	var low_color: Color = visualizer.call("get_debug_tile_color", "forest", 0.0)
	var high_color: Color = visualizer.call("get_debug_tile_color", "forest", 1.0)

	assert_ne(low_color, high_color, "不同资源强度应产生不同热力图颜色")

	visualizer.free()
```

- [ ] **Step 2: 运行红灯测试**

Run:

```bash
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_visualizer --test grid_visualizer_supports_resource_debug_overlay_modes
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_visualizer --test debug_tile_color_changes_by_resource_strength
```

Expected: 两个测试 FAIL，提示缺少热力图相关方法。

- [ ] **Step 3: 添加模式字段和切换接口**

在 `scripts/grid/grid_visualizer.gd` 字段区新增：

```gdscript
const DEBUG_OVERLAY_MODES := ["none", "terrain", "forest", "stone", "groundwater", "iron_ore"]

@export var debug_overlay_mode: String = "none"
```

新增方法：

```gdscript
func set_debug_overlay_mode(mode: String) -> void:
	debug_overlay_mode = mode if DEBUG_OVERLAY_MODES.has(mode) else "none"
	refresh()


func cycle_debug_overlay_mode() -> String:
	var current_index := DEBUG_OVERLAY_MODES.find(debug_overlay_mode)
	if current_index < 0:
		current_index = 0
	var next_index := (current_index + 1) % DEBUG_OVERLAY_MODES.size()
	set_debug_overlay_mode(DEBUG_OVERLAY_MODES[next_index])
	return debug_overlay_mode
```

- [ ] **Step 4: 添加颜色计算并接入瓦片绘制**

把 `_add_tile_to_mesh()` 中：

```gdscript
var color: Color = terrain_colors.get(tile.type, Color.WHITE)
```

替换为：

```gdscript
var color: Color = _get_tile_color(x, y, tile)
```

新增：

```gdscript
func _get_tile_color(x: int, y: int, tile: GridTileData) -> Color:
	if debug_overlay_mode == "none" or debug_overlay_mode == "terrain":
		return terrain_colors.get(tile.type, Color.WHITE)
	var value := 0.0
	if GridManager.has_method("get_resource_layer_value"):
		value = float(GridManager.call("get_resource_layer_value", Vector2i(x, y), debug_overlay_mode))
	return get_debug_tile_color(debug_overlay_mode, value)


func get_debug_tile_color(mode: String, value: float) -> Color:
	var intensity := clampf(value, 0.0, 1.0)
	match mode:
		"forest":
			return Color(0.08, 0.18 + intensity * 0.65, 0.08, 1.0)
		"stone":
			return Color(0.25 + intensity * 0.55, 0.25 + intensity * 0.5, 0.25 + intensity * 0.45, 1.0)
		"groundwater":
			return Color(0.05, 0.2 + intensity * 0.35, 0.45 + intensity * 0.5, 1.0)
		"iron_ore":
			return Color(0.25 + intensity * 0.65, 0.12 + intensity * 0.2, 0.05 + intensity * 0.08, 1.0)
		_:
			return Color(0.4, 0.4, 0.4, 1.0)
```

- [ ] **Step 5: 运行测试确认通过**

Run:

```bash
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_visualizer --test grid_visualizer_supports_resource_debug_overlay_modes
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_visualizer --test debug_tile_color_changes_by_resource_strength
```

Expected: 两个测试 PASS。

- [ ] **Step 6: 提交**

```bash
git add scripts/grid/grid_visualizer.gd tests/test_grid_visualizer.gd
git commit -m "feat: add resource debug heatmap modes"
```

---

### Task 5: 游戏场景调试快捷键接入

**Files:**
- Modify: `scripts/game_scene.gd`
- Test: `tests/test_camera_controls.gd`

- [ ] **Step 1: 写快捷键接入红灯测试**

在 `tests/test_camera_controls.gd` 增加：

```gdscript
func test_game_scene_exposes_debug_overlay_shortcut() -> void:
	var game_scene_script := FileAccess.get_file_as_string("res://scripts/game_scene.gd")

	assert_true(game_scene_script.contains("KEY_H"), "游戏场景需要使用 H 键切换调试热力图")
	assert_true(game_scene_script.contains("_cycle_debug_overlay"), "游戏场景需要把快捷键委托给调试热力图切换函数")
	assert_true(game_scene_script.contains("cycle_debug_overlay_mode"), "游戏场景需要调用 GridVisualizer 的循环模式接口")
```

- [ ] **Step 2: 运行红灯测试**

Run: `"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite camera_controls --test game_scene_exposes_debug_overlay_shortcut`

Expected: FAIL，提示缺少 `KEY_H` 或 `_cycle_debug_overlay`。

- [ ] **Step 3: 接入 H 键快捷键**

在 `scripts/game_scene.gd` 的 `_handle_shortcuts(event)` 中追加：

```gdscript
	if event is InputEventKey and event.pressed and event.keycode == KEY_H:
		_cycle_debug_overlay()
```

新增：

```gdscript
func _cycle_debug_overlay() -> void:
	if not grid_visualizer or not grid_visualizer.has_method("cycle_debug_overlay_mode"):
		return
	var mode: String = grid_visualizer.call("cycle_debug_overlay_mode")
	if hud and hud.has_method("show_notification"):
		hud.call("show_notification", "资源热力图：%s" % _format_debug_overlay_mode(mode), 2.0)


func _format_debug_overlay_mode(mode: String) -> String:
	match mode:
		"terrain":
			return "地形"
		"forest":
			return "森林"
		"stone":
			return "石材"
		"groundwater":
			return "地下水"
		"iron_ore":
			return "铁矿"
		_:
			return "关闭"
```

- [ ] **Step 4: 运行测试确认通过**

Run: `"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite camera_controls --test game_scene_exposes_debug_overlay_shortcut`

Expected: PASS。

- [ ] **Step 5: 提交**

```bash
git add scripts/game_scene.gd tests/test_camera_controls.gd
git commit -m "feat: wire resource heatmap shortcut"
```

---

### Task 6: 整体验证与文档更新

**Files:**
- Modify: `docs/10-roadmap.md`

- [ ] **Step 1: 运行相关自动测试**

Run:

```bash
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_manager
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite prototype_production
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite grid_visualizer
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://addons/godot_ai/testing/test_runner.gd --suite camera_controls
```

Expected: 四个 suite PASS。

- [ ] **Step 2: 运行运行时 smoke 测试**

Run:

```bash
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://tests/runtime_v01_smoke.gd
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path /Users/j/repos/games/city-in-palm/.worktrees/phase2-mvp-map-production --script res://tests/runtime_tutorial_save_smoke.gd
```

Expected: 两个 smoke 测试完成且不报错。

- [ ] **Step 3: 更新路线图状态**

在 `docs/10-roadmap.md` 的 Phase 2 区域，把本轮已经实现的条目标记为完成或补充说明。只更新与 M2.0/M2.1 MVP 直接对应的行，不把未实现的河流生成、高级资源完整玩法、市场或科技树标记为完成。

```markdown
#### M2.0: 地图系统底层 (第1-2周)

- [x] MapDefinition 数据结构
- [x] 地表地貌层：水域、山地、森林、农田（河流保持后续地图内容扩展项）
- [x] 地下资源层：地下水、铁矿（煤矿、铜矿、硅、稀有金属保留扩展口，后续里程碑接入）
- [x] 地图 seed 与存档格式
- [x] 默认地图保持可复现生成
```

在 M2.1 中只标记已完成的 MVP 项：

```markdown
#### M2.1: 生产链系统 (第1-3周)

- [x] 生产建筑实现
- [x] 生产链逻辑
- [x] 生产效率计算
- [x] 地图资源层影响采集建筑效率
- [ ] 生产动画/特效
```

- [ ] **Step 4: 检查工作区**

Run: `git status --short`

Expected: 只看到本任务相关文件变更。不要提交 `.superpowers/` 内容；它已被 `.gitignore` 忽略。

- [ ] **Step 5: 提交最终文档更新**

```bash
git add docs/10-roadmap.md
git commit -m "docs: update phase 2 MVP roadmap status"
```

---

## 自审结果

- 规格覆盖：计划覆盖 `MapDefinition`、默认 seed、地表/地下资源层、资源层存档、采集效率接入、调试热力图和自动测试。
- 范围控制：本计划没有实现市场、完整科技树 UI、多地图选择或高级资源完整玩法。
- 类型一致：计划使用的 `MapDefinition`、`get_resource_layer_value()`、`get_average_resource_layer_value()`、`get_extraction_efficiency()`、`cycle_debug_overlay_mode()` 名称在任务中均有定义。
- 提交边界：每个任务都有独立 Conventional Commit，最终文档更新单独提交。

