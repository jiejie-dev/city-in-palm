# v0.1 玩家反馈阶段实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把“系统已经在跑”统一变成玩家可见、可理解、可行动的反馈：HUD、建筑信息面板、地图状态、通知都能说明建造/生产当前发生了什么。

**Architecture:** 生产状态由 `ProductionManager` 统一判断并通过事件发布；HUD、建筑信息面板、地图建筑对象只消费同一份状态报告，不重复推断缺资源原因。玩家文案继续集中在 `PlayerFeedbackFormatter`，运行时验收通过 smoke 脚本覆盖真实局内路径。

**Tech Stack:** Godot 4.6、GDScript、Autoload 事件总线、MCP Godot 单元测试、headless runtime smoke。

---

## 文件结构与职责

- `scripts/utils/game_events.gd`：新增生产状态事件常量。
- `scripts/production/production_manager.gd`：生成生产状态报告、计算输入资源缺口、在暂停/恢复时发布事件。
- `scripts/ui/player_feedback_formatter.gd`：格式化缺资源、暂停、恢复、生产状态摘要。
- `scripts/ui/hud.gd`：HUD 生产列表显示缺口明细，并显示生产暂停/恢复通知。
- `scripts/ui/building_info_panel.gd`：继续消费格式化器与当前资源数量，保持建筑详情里的缺口明细。
- `scripts/building/building_object.gd`：在地图建筑节点上显示生产中/缺资源状态标记。
- `tests/test_player_feedback_formatters.gd`：文案格式化单元测试。
- `tests/test_building_info_panel_feedback.gd`：建筑详情反馈单元测试。
- `tests/test_building_object_visuals.gd`：地图状态标记单元测试。
- `tests/runtime_tutorial_save_smoke.gd`：真实局内 HUD、信息面板、地图状态、存档链路 smoke。

---

### Task 1: 生产诊断源与事件

**Files:**
- Modify: `scripts/utils/game_events.gd`
- Modify: `scripts/production/production_manager.gd`
- Test: `tests/test_prototype_production.gd`

- [ ] **Step 1: 写生产状态报告红灯测试**

在 `tests/test_prototype_production.gd` 增加一个方法，直接检查 `ProductionManager` 脚本具备可消费的状态报告入口：

```gdscript
func test_production_manager_reports_missing_inputs_for_paused_chain() -> void:
	var production_manager_script: Script = ResourceLoader.load(
		"res://scripts/production/production_manager.gd",
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var manager = production_manager_script.new()

	assert_true(manager.has_method("get_missing_inputs_for_step"), "生产管理器需要能计算步骤输入缺口")
	assert_true(manager.has_method("build_chain_status_report"), "生产管理器需要能生成生产链状态报告")
	manager.free()
```

- [ ] **Step 2: 运行红灯测试**

Run: `mcp__godot_ai.test_run {"suite":"prototype_production","test_name":"reports_missing_inputs","verbose":true}`

Expected: FAIL，提示缺少 `get_missing_inputs_for_step` 或 `build_chain_status_report`。

- [ ] **Step 3: 实现最小生产状态报告**

在 `scripts/utils/game_events.gd` 增加：

```gdscript
const PRODUCTION_STATUS_CHANGED: String = "production_status_changed"
```

在 `scripts/production/production_manager.gd` 增加：

```gdscript
func get_missing_inputs_for_step(step: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var input: Array = step.get("input", [])
	for item in input:
		var resource_id: String = item.get("resource_id", "")
		var amount: int = item.get("amount_per_cycle", 0)
		if resource_id == "" or amount <= 0:
			continue
		var current := ResourceManager.get_resource_amount(resource_id)
		var missing := amount - current
		if missing > 0:
			result[resource_id] = {
				"required": amount,
				"current": current,
				"missing": missing,
			}
	return result


func build_chain_status_report(instance: ProductionChainInstance) -> Dictionary:
	var config: ProductionChain = _chain_configs.get(instance.config_id)
	var step := instance.get_current_step(config) if config else {}
	var missing_inputs := get_missing_inputs_for_step(step)
	return {
		"building_id": instance.building_id,
		"chain_id": instance.config_id,
		"chain_name": config.chain_name if config else instance.config_id,
		"status": "paused" if instance.is_paused else "active",
		"is_paused": instance.is_paused,
		"progress": instance.progress,
		"efficiency": instance.efficiency,
		"step": step,
		"missing_inputs": missing_inputs,
	}
```

- [ ] **Step 4: 在暂停/恢复时发布状态事件**

在生产链从活跃变暂停、从暂停变活跃、创建后为暂停时，调用：

```gdscript
func _publish_chain_status_changed(instance: ProductionChainInstance) -> void:
	EventSystem.publish(GameEvents.PRODUCTION_STATUS_CHANGED, build_chain_status_report(instance))
```

- [ ] **Step 5: 运行任务测试**

Run: `mcp__godot_ai.test_run {"suite":"prototype_production","verbose":false}`

Expected: PASS。

---

### Task 2: HUD 生产诊断与通知

**Files:**
- Modify: `scripts/ui/hud.gd`
- Test: `tests/test_player_feedback_formatters.gd`
- Runtime: `tests/runtime_tutorial_save_smoke.gd`

- [ ] **Step 1: 写 HUD 消费生产状态的红灯测试**

在 `tests/test_player_feedback_formatters.gd` 增加恢复通知文案测试：

```gdscript
func test_formats_production_status_notification() -> void:
	var formatter = _create_formatter()
	assert_true(formatter.has_method("format_production_status_notification"), "需要格式化生产暂停/恢复通知")
	if not formatter.has_method("format_production_status_notification"):
		return

	assert_eq(
		formatter.format_production_status_notification("农场", "paused", "缺少：水资源还差 4"),
		"农场 生产暂停：缺少：水资源还差 4"
	)
	assert_eq(
		formatter.format_production_status_notification("农场", "active", ""),
		"农场 生产已恢复"
	)
```

- [ ] **Step 2: 运行红灯测试**

Run: `mcp__godot_ai.test_run {"suite":"player_feedback_formatters","test_name":"production_status_notification","verbose":true}`

Expected: FAIL，提示缺少 `format_production_status_notification`。

- [ ] **Step 3: 实现 HUD 生产列表缺口明细**

`hud.gd` 的 `_add_production_chain_row()` 对暂停链使用 `ProductionManager.build_chain_status_report(chain)` 或同等报告，然后让列表文字包含 `缺少：...`。资源名读取要同时覆盖 step 的 `input` 与 `output`。

- [ ] **Step 4: 订阅生产状态事件通知**

`hud.gd` 在 `_ready()` 订阅 `GameEvents.PRODUCTION_STATUS_CHANGED`，在 `_exit_tree()` 取消订阅。回调根据 payload 显示暂停/恢复通知，并刷新生产列表。

- [ ] **Step 5: 运行任务测试**

Run: `mcp__godot_ai.test_run {"suite":"player_feedback_formatters","verbose":false}`

Expected: PASS。

---

### Task 3: 地图建筑状态标记

**Files:**
- Modify: `scripts/building/building_object.gd`
- Test: `tests/test_building_object_visuals.gd`

- [ ] **Step 1: 写地图状态标记红灯测试**

在 `tests/test_building_object_visuals.gd` 增加：

```gdscript
func test_production_status_event_creates_missing_resource_marker() -> void:
	var building_object_script: Script = ResourceLoader.load(
		BUILDING_OBJECT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var root := Node3D.new()
	var building_object = building_object_script.new()
	root.add_child(building_object)
	var instance: BuildingInstance = BuildingInstanceScript.create("farm", Vector2i.ZERO)
	building_object.instance = instance

	assert_true(building_object.has_method("_on_production_status_changed"), "建筑对象需要响应生产状态事件")
	if not building_object.has_method("_on_production_status_changed"):
		root.free()
		return

	building_object.call("_on_production_status_changed", {
		"building_id": instance.id,
		"status": "paused",
		"missing_inputs": {"water": {"missing": 4}},
	})

	assert_true(root.get_node_or_null("ProductionStatusMarker") != null, "缺资源时地图建筑应显示状态标记")
	root.free()
```

- [ ] **Step 2: 运行红灯测试**

Run: `mcp__godot_ai.test_run {"suite":"building_object_visuals","test_name":"production_status_event","verbose":true}`

Expected: FAIL，提示缺少 `_on_production_status_changed`。

- [ ] **Step 3: 实现状态标记**

`BuildingObject.initialize()` 订阅 `GameEvents.PRODUCTION_STATUS_CHANGED`；`_exit_tree()` 取消订阅。缺资源时在建筑根节点创建 `ProductionStatusMarker`，恢复生产时移除。标记使用小型红橙色 `SphereMesh` 或 `BoxMesh`，位置在建筑上方，不遮挡完成高亮。

- [ ] **Step 4: 运行任务测试**

Run: `mcp__godot_ai.test_run {"suite":"building_object_visuals","verbose":false}`

Expected: PASS。

---

### Task 4: 运行时集成验收

**Files:**
- Modify: `tests/runtime_tutorial_save_smoke.gd`

- [ ] **Step 1: 扩展 smoke 覆盖三端反馈**

在现有 `_building_info_shows_paused_production_missing_inputs()` 中，同时检查：

```gdscript
var hud := game_scene.get_node_or_null("HUD")
var production_list := hud.get_node_or_null("ProductionPanel/MarginContainer/VBoxContainer/ProductionList") if hud else null
var hud_shows_missing := production_list != null and _node_tree_contains_text(production_list, "缺少：水资源还差 4")
var building_node := game_scene.get_node_or_null("BuildingPlacer/Building_%s" % instance.id)
var map_marker_visible := building_node != null and building_node.get_node_or_null("ProductionStatusMarker") != null
```

返回值需要同时要求信息面板、HUD、地图标记都成立。

- [ ] **Step 2: 运行 runtime smoke**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/j/repos/games/city-in-palm --script res://tests/runtime_tutorial_save_smoke.gd
```

Expected: `结果: 通过`。

- [ ] **Step 3: 运行完整单元测试**

Run: `mcp__godot_ai.test_run {"verbose":false}`

Expected: 所有测试通过。

- [ ] **Step 4: 运行 v0.1 核心 smoke**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/j/repos/games/city-in-palm --script res://tests/runtime_v01_smoke.gd
```

Expected: `结果: 通过`。

---

## 验收标准

- 建筑信息面板、HUD 生产列表、地图建筑标记都能显示生产暂停的具体缺口。
- 生产链恢复时 HUD 给出“生产已恢复”通知，地图缺资源标记消失。
- 建造、教程、存档、读档 smoke 不回退。
- 完整 Godot 单元测试通过。
