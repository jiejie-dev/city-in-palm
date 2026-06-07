# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

<!-- agentsync:agent-config-layout:start -->
## Agent config layout

`.agents/` is the canonical source for shared instructions, skills, and commands in this project.

- Instructions: `.agents/AGENTS.md` is the canonical instructions file, and these `symlink` targets reflect it directly in `CLAUDE.md`, `.github/copilot-instructions.md`, `GEMINI.md`, `OPENCODE.md`, `AGENTS.md`.

- Skills: `.agents/skills/` is the canonical skills directory.
  - `.claude/skills` reflects `.agents/skills/` directly because this target uses `symlink`.
  - `.codex/skills` reflects `.agents/skills/` directly because this target uses `symlink`.
  - `.gemini/skills` reflects `.agents/skills/` directly because this target uses `symlink`.
  - `.opencode/skills` reflects `.agents/skills/` directly because this target uses `symlink`.

- Commands: `.agents/commands/` is the canonical commands directory, and `agentsync apply` populates command entries into `.claude/commands`, `.gemini/commands`, `.opencode/command`.

<!-- agentsync:agent-config-layout:end -->

## 语言要求

所有文档、注释、回复均使用中文。

## 项目概述

方寸天地 (City-in-Palm) — 3D 写实风格城市建造与经营游戏。引擎：Godot 4.6，语言：GDScript，渲染器：GL Compatibility。目标平台：iOS、Android、Windows、macOS、Linux（Steam、App Store）。

当前阶段：Phase 1 — 核心玩法原型开发。

## 运行项目

在 Godot 4.6 编辑器中打开项目并按 F5，或命令行运行：
```
godot --path /Users/j/repos/games/city-in-palm
```
主场景：`res://scenes/main_menu.tscn`

## 架构设计

### 自动加载单例（Autoload）

所有单例在 `project.godot` 的 [autoload] 中注册，通过 `EventSystem`（发布/订阅总线）通信：

1. **EventSystem** (`scripts/core/event_system.gd`) — 全局事件总线。`subscribe(事件名, 回调)`、`publish(事件名, 数据)`。事件名定义在 `scripts/utils/game_events.gd`。
2. **GameManager** (`scripts/core/game_manager.gd`) — 游戏状态机（`Constants.GameState`）、时间缩放、自动存档调度。
3. **ResourceManager** (`scripts/economy/resource_manager.gd`) — 资源存储/追踪。从 `res://resources/resources/` 加载 `ResourceData` .tres 文件。
4. **GridManager** (`scripts/grid/grid_manager.gd`) — 二维瓦片网格、程序化地形生成、放置验证。网格数据存储为 `GridTileData` 的二维数组。
5. **BuildingManager** (`scripts/building/building_manager.gd`) — 建筑生命周期：can_build 检查、建造队列（带时间进度）、升级、拆除（返还 50% 资源）。
6. **BuildingDatabase** (`scripts/building/building_database.gd`) — 索引 `res://resources/buildings/` 中的所有 `BuildingData` .tres 文件。
7. **ProductionManager** (`scripts/production/production_manager.gd`) — 生产链生命周期，每秒 tick 推进步骤。
8. **SaveSystem** (`scripts/core/save_system.gd`) — JSON 存档/读档，存储路径 `user://save/`。5 个存档槽 + 自动存档。

### 核心设计模式

- **数据驱动：** 游戏配置使用 Godot `.tres` 资源文件（`BuildingData`、`ResourceData`、`ProductionChain`）。运行时状态使用独立的 Instance 类（`BuildingInstance`、`ResourceInstance`、`ProductionChainInstance`）。
- **序列化：** 每个 Instance 类实现 `to_dict()` / `from_dict()` 方法用于存档/读档。
- **事件驱动：** 系统间不直接引用状态变更，而是发布事件让订阅者响应。在 `_ready()` 中订阅，在 `_exit_tree()` 中取消订阅。
- **class_name 类型安全：** 所有数据/实例类使用 `class_name`，可在 GDScript 中直接引用（如 `BuildingData`、`Constants`、`ResourceData.Ids`）。
- **常量类：** 所有枚举（`GameState`、`TileType`、`BuildingCategory`、`BuildingSize`、`ResourceType`）和魔法数字定义在 `scripts/utils/constants.gd`。

### 资源配置格式（.tres）

建筑配置：`resources/buildings/*.tres` — 字段：id、building_name、category、size、build_cost（数组，元素为 `{resource_id, amount}`）、build_time、input_resources、output_resources 等。

资源配置：`resources/resources/*.tres` — 字段：id、display_name、type、base_price、default_max_storage。

生产链配置：`resources/production_chains/*.tres` — 当前为空（代码就绪但无配置文件）。

### 场景结构

- `scenes/main_menu.tscn` — 入口场景，脚本：`scripts/ui/main_menu.gd`
- `scenes/game_scene.tscn` — 主 3D 场景，包含相机、网格、建筑放置器。脚本：`scripts/game_scene.gd`
- `scenes/ui/hud.tscn` — 游戏内 HUD 覆盖层（资源栏、时间、速度、通知）
- `scenes/ui/build_panel.tscn` — 建筑选择面板，按分类标签页显示

### 网格与相机

网格 100×100（可配置，最大 500），格子尺寸 10 米。相机：WASD/方向键平移，滚轮缩放（范围 10–200），鼠标中键拖拽。暂无相机旋转。

## 设计文档

`docs/` 目录下有 10 份详细设计文档（中文），涵盖游戏概述、核心系统、经济交易、建筑科技、任务剧情、多人社交、UI/UX、技术架构、美术风格、开发路线图。

## 当前缺口

- 无 3D 建筑预制体（所有 `BuildingData.prefab` 字段为空）
- 无美术资源（地形为纯色程序化网格）
- 生产链代码就绪，但无任何 `.tres` 配置可加载
- 任务系统、交易/市场、科技树、多人游戏 — 事件名已定义，尚无实现
