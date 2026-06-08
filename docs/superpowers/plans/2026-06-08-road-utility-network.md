# 道路与市政网络第一阶段实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 建立道路临路与电力、净水、污水基础网络判定，让建筑放置和生产状态能反映市政服务缺失。

**Architecture:** 第一阶段把道路网络能力放在 `GridManager`，以网格连通分量查询建筑所在道路网络是否连接电力、水利、污水设施。`BuildingManager` 继续负责建筑配置与资源成本，委托 `GridManager` 做临路判定；`ProductionManager` 在生产状态报告里追加市政阻塞原因。

**Tech Stack:** Godot 4.6、GDScript、Autoload 单例、现有 `McpTestSuite` 测试框架。

---

## 文件结构与职责

- `scripts/grid/grid_manager.gd`：提供道路地块设置、建筑临路检查、道路网络服务节点登记和市政状态查询。
- `scripts/building/building_manager.gd`：对普通建筑应用临路放置限制，基础设施建筑可跳过普通临路限制。
- `scripts/production/production_manager.gd`：把市政服务状态合并进生产链状态报告，供 HUD 和建筑信息面板消费。
- `tests/test_grid_manager.gd`：覆盖道路邻接和道路网络服务状态。
- `tests/test_building_placement_feedback.gd`：覆盖普通建筑未临路时的建造拒绝原因。
- `tests/test_prototype_production.gd`：覆盖生产状态报告中的市政阻塞原因。

---

### Task 1: 道路邻接与道路网络状态

**Files:**
- Modify: `scripts/grid/grid_manager.gd`
- Test: `tests/test_grid_manager.gd`

- [ ] **Step 1: 写道路邻接红灯测试**

在 `tests/test_grid_manager.gd` 增加：

```gdscript
func test_building_footprint_must_touch_service_road() -> void:
	var grid_manager_script: Script = ResourceLoader.load(
		GRID_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var grid_manager: Node = grid_manager_script.new()
	grid_manager.call("initialize_grid_with_size", 5, 5)

	assert_false(
		grid_manager.call("does_footprint_touch_service_road", Vector2i(2, 2), Constants.BuildingSize.SMALL),
		"没有相邻道路时建筑不应满足临路条件"
	)

	grid_manager.call("set_road_tile", Vector2i(2, 1))

	assert_true(
		grid_manager.call("does_footprint_touch_service_road", Vector2i(2, 2), Constants.BuildingSize.SMALL),
		"建筑任意一边贴道路时应满足临路条件"
	)

	grid_manager.free()
```

- [ ] **Step 2: 运行红灯测试**

Run: `godot --headless --path /Users/j/repos/games/city-in-palm --script res://addons/mcp_server/mcp_test_runner.gd --suite grid_manager --test building_footprint_must_touch_service_road`

Expected: FAIL，提示缺少 `does_footprint_touch_service_road` 或 `set_road_tile`。

- [ ] **Step 3: 实现最小道路邻接接口**

在 `scripts/grid/grid_manager.gd` 增加 `set_road_tile()`、`is_service_road_tile()` 和 `does_footprint_touch_service_road()`，只判断四方向邻接，快速路等非服务道路留到后续道路等级阶段。

- [ ] **Step 4: 写道路网络服务红灯测试**

在 `tests/test_grid_manager.gd` 增加：

```gdscript
func test_utility_status_requires_sources_on_connected_road_network() -> void:
	var grid_manager_script: Script = ResourceLoader.load(
		GRID_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var grid_manager: Node = grid_manager_script.new()
	grid_manager.call("initialize_grid_with_size", 6, 6)
	grid_manager.call("set_road_tile", Vector2i(1, 1))
	grid_manager.call("set_road_tile", Vector2i(2, 1))
	grid_manager.call("set_road_tile", Vector2i(3, 1))

	var initial_status: Dictionary = grid_manager.call("get_utility_status_for_footprint", Vector2i(2, 2), Constants.BuildingSize.SMALL)
	assert_false(initial_status.get("has_power", true), "未连接发电设施时道路网络不应供电")
	assert_false(initial_status.get("has_water", true), "未连接水利设施时道路网络不应供水")
	assert_false(initial_status.get("has_sewage", true), "未连接污水设施时道路网络不应处理污水")

	grid_manager.call("register_utility_source", Vector2i(1, 1), "power")
	grid_manager.call("register_utility_source", Vector2i(2, 1), "water")
	grid_manager.call("register_utility_source", Vector2i(3, 1), "sewage")

	var connected_status: Dictionary = grid_manager.call("get_utility_status_for_footprint", Vector2i(2, 2), Constants.BuildingSize.SMALL)
	assert_true(connected_status.get("has_power", false), "同一道路网络连接发电设施后应供电")
	assert_true(connected_status.get("has_water", false), "同一道路网络连接水利设施后应供水")
	assert_true(connected_status.get("has_sewage", false), "同一道路网络连接污水设施后应处理污水")

	grid_manager.free()
```

- [ ] **Step 5: 实现道路网络服务查询**

在 `GridManager` 中维护 `_utility_sources_by_position`，通过 BFS 找到临近道路所属连通分量，并返回 `has_power`、`has_water`、`has_sewage`、`blocked_reasons`。

---

### Task 2: 建筑放置临路限制

**Files:**
- Modify: `scripts/building/building_manager.gd`
- Test: `tests/test_building_placement_feedback.gd`

- [ ] **Step 1: 写普通建筑未临路红灯测试**

在 `tests/test_building_placement_feedback.gd` 增加：

```gdscript
func test_regular_building_requires_adjacent_service_road() -> void:
	ResourceManager.initialize()
	GridManager.initialize_grid_with_size(8, 8)
	BuildingManager.reset()

	var blocked: Dictionary = BuildingManager.call("get_build_placement_report", "house", Vector2i(4, 4))
	assert_false(blocked.get("can_place", true), "住宅没有贴道路时应不可建造")
	assert_eq(blocked.get("reason", ""), "建筑必须建在道路两旁", "未临路原因应面向玩家")

	GridManager.call("set_road_tile", Vector2i(4, 3))

	var allowed: Dictionary = BuildingManager.call("get_build_placement_report", "house", Vector2i(4, 4))
	assert_true(allowed.get("can_place", false), "住宅贴道路后应允许建造")

	GridManager.initialize_grid()
	BuildingManager.reset()
```

- [ ] **Step 2: 运行红灯测试**

Run: `godot --headless --path /Users/j/repos/games/city-in-palm --script res://addons/mcp_server/mcp_test_runner.gd --suite building_placement_feedback --test regular_building_requires_adjacent_service_road`

Expected: FAIL，未临路住宅仍可建造。

- [ ] **Step 3: 实现普通建筑临路限制**

在 `BuildingManager.get_build_placement_report()` 中，基础地形和资源检查通过后，对非基础设施建筑调用 `GridManager.does_footprint_touch_service_road()`。失败时设置 `can_place=false` 和 `reason="建筑必须建在道路两旁"`。

---

### Task 3: 生产状态市政阻塞原因

**Files:**
- Modify: `scripts/production/production_manager.gd`
- Test: `tests/test_prototype_production.gd`

- [ ] **Step 1: 写市政阻塞状态红灯测试**

在 `tests/test_prototype_production.gd` 增加：

```gdscript
func test_production_status_report_includes_missing_utility_reasons() -> void:
	GridManager.initialize_grid_with_size(6, 6)
	GridManager.call("set_road_tile", Vector2i(2, 1))
	GridManager.call("place_building", "building_utility_test", Vector2i(2, 2), Constants.BuildingSize.SMALL)

	var production_manager_script: Script = ResourceLoader.load(
		PRODUCTION_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var manager = production_manager_script.new()
	var chain_config := ProductionChain.new()
	chain_config.id = "utility_chain"
	chain_config.chain_name = "市政依赖生产"
	chain_config.steps = [{
		"input": [],
		"output": [{"resource_id": "wood", "amount_per_cycle": 1}],
		"production_time": 1.0
	}]
	manager.set("_chain_configs", {"utility_chain": chain_config})

	var chain: ProductionChainInstance = ProductionChainInstanceScript.create("utility_chain", "building_utility_test")
	var report: Dictionary = manager.call("build_chain_status_report", chain)

	assert_true(report.get("utility_blocked", false), "缺少市政服务时报告应标记 utility_blocked")
	assert_true(report.get("blocked_reasons", []).has("道路网络未连接发电设施"), "报告应包含缺电原因")
	assert_true(report.get("blocked_reasons", []).has("道路网络未连接水利设施"), "报告应包含缺水原因")
	assert_true(report.get("blocked_reasons", []).has("道路网络未连接污水处理设施"), "报告应包含缺污水处理原因")

	manager.free()
	GridManager.initialize_grid()
```

- [ ] **Step 2: 运行红灯测试**

Run: `godot --headless --path /Users/j/repos/games/city-in-palm --script res://addons/mcp_server/mcp_test_runner.gd --suite prototype_production --test production_status_report_includes_missing_utility_reasons`

Expected: FAIL，状态报告缺少 `utility_blocked` 和 `blocked_reasons`。

- [ ] **Step 3: 实现状态报告合并**

在 `ProductionManager.build_chain_status_report()` 中查询 `GridManager.get_utility_status_for_building(instance.building_id)`，把 `blocked_reasons`、`utility_status`、`utility_blocked` 放进报告。若缺少市政服务，报告 `status` 应为 `paused`。

---

## 自查

- 计划覆盖了文档中最关键的第一阶段：建筑必须临路、道路承载基础市政网络、生产建筑缺服务时给出显著原因。
- 第一阶段不实现完整道路等级容量、发电厂/水利建筑自动从配置识别、HUD 面板新增 UI；这些需要在基础规则稳定后单独扩展。
- 所有行为变更均先写测试，再实现代码。
