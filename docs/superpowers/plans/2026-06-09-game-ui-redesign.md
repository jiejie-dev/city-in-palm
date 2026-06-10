# 游戏界面 UI 重设计实施计划（UI-0 ~ UI-4）

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

> **核对状态（2026-06-10）：** Task 1–11 与 Task 10 均已在代码库落地。下文 Task 1–7 保留逐步清单作历史记录；勾选已与仓库核对一致。关键提交：`4152ba7`（UI-0~2）、`d8ce6e5`（UI-3 首批）、`7a21bf1`（系统菜单模态）、`527b283`（次级模态层级）、`347ceb6`（UIAdapter）。

**Goal:** 建立深色玻璃风格 UI 设计系统，并将主菜单、HUD 顶底栏、建造面板、Toast 通知升级为统一视觉，在保留现有布局测试的前提下提升观感与操作体验。

**Architecture:** 色彩与 StyleBox 集中在 `ui_color_palette.gd` + `ui_theme_builder.gd` 生成 `game_theme.tres`；可复用组件以 `resources/ui/components/*.tscn` 预制体承载外观，业务脚本（`hud.gd`、`build_panel.gd`）只负责数据绑定。动画工具 `ui_animations.gd` 提供 slide/fade 复用。不改 `EventSystem` 与面板锚点布局。

**Tech Stack:** Godot 4.6、GDScript、StyleBoxFlat、Theme、MCP Godot 单元测试（`McpTestSuite`）。

**Spec:** `docs/superpowers/specs/2026-06-09-game-ui-redesign-design.md`

---

## 文件结构与职责

| 路径 | 职责 |
|------|------|
| `scripts/ui/ui_color_palette.gd` | 色彩 token 常量 |
| `scripts/ui/ui_theme_builder.gd` | @tool 脚本，生成/更新 Theme 与 StyleBox |
| `resources/ui/theme/game_theme.tres` | 全局 Theme 资源 |
| `scripts/ui/ui_animations.gd` | 面板 slide/fade/toast 动画 |
| `resources/ui/components/ui_resource_chip.tscn` | 资源芯片 |
| `resources/ui/components/ui_tool_button.tscn` | 底栏工具按钮 |
| `resources/ui/components/ui_building_card.tscn` | 建筑卡片 |
| `resources/ui/components/ui_toast.tscn` | 通知条 |
| `resources/ui/components/ui_placement_hint.tscn` | 放置提示浮动条 |
| `resources/ui/components/ui_pill.tscn` | 顶栏胶囊容器 |
| `scripts/ui/hud.gd` | 资源栏、通知、放置提示改用组件 |
| `scripts/ui/build_panel.gd` | 建筑按钮改用 BuildingCard |
| `scenes/main_menu.tscn` | 主菜单换肤 |
| `scenes/game_scene.tscn` | 注入全局 Theme |
| `tests/test_ui_theme.gd` | Theme 与 StyleBox 测试 |
| `tests/test_ui_building_card.gd` | 建筑卡片状态测试 |
| `tests/test_ui_toast.gd` | Toast 行为测试 |

---

### Task 1: 色彩常量与 Theme 构建器

**Files:**
- Create: `scripts/ui/ui_color_palette.gd`
- Create: `scripts/ui/ui_theme_builder.gd`
- Create: `resources/ui/theme/game_theme.tres`
- Test: `tests/test_ui_theme.gd`

- [x] **Step 1: 写 Theme 红灯测试**

创建 `tests/test_ui_theme.gd`：

```gdscript
@tool
extends McpTestSuite


func suite_name() -> String:
	return "ui_theme"


func test_color_palette_exposes_core_tokens() -> void:
	var palette_script: Script = load("res://scripts/ui/ui_color_palette.gd")
	assert_true(palette_script != null, "UIColorPalette 脚本应存在")
	var palette = palette_script.new()
	assert_true(palette.has_method("get_primary_blue"), "需要 primary_blue")
	assert_true(palette.has_method("get_hud_background"), "需要 hud_background")
	palette.free()


func test_game_theme_resource_exists() -> void:
	var theme: Theme = load("res://resources/ui/theme/game_theme.tres")
	assert_true(theme != null, "game_theme.tres 应存在")
	assert_true(theme.get_stylebox("panel", "PanelContainer") != null, "PanelContainer 需要 panel 样式")
	assert_true(theme.get_stylebox("normal", "Button") != null, "Button 需要 normal 样式")
```

- [x] **Step 2: 运行红灯测试**

Run: Godot MCP `test_run` suite `ui_theme`

Expected: FAIL，提示脚本或 theme 不存在。

- [x] **Step 3: 实现 UIColorPalette**

创建 `scripts/ui/ui_color_palette.gd`：

```gdscript
class_name UIColorPalette
extends RefCounted

static func get_primary_blue() -> Color:
	return Color("3380ccff")

static func get_primary_green() -> Color:
	return Color("4db366ff")

static func get_warning_orange() -> Color:
	return Color("f29933ff")

static func get_danger_red() -> Color:
	return Color("e64d4dff")

static func get_accent_gold() -> Color:
	return Color("e6bf33ff")

static func get_hud_background() -> Color:
	return Color(0.078, 0.086, 0.11, 0.82)

static func get_panel_background() -> Color:
	return Color(0.11, 0.118, 0.149, 0.94)

static func get_text_primary() -> Color:
	return Color("f2f2f2ff")

static func get_text_secondary() -> Color:
	return Color("999999ff")
```

- [x] **Step 4: 实现 UIThemeBuilder 并生成 theme**

创建 `scripts/ui/ui_theme_builder.gd`（@tool）：

```gdscript
@tool
extends EditorScript
## 在编辑器中运行此脚本以重新生成 game_theme.tres

const THEME_PATH := "res://resources/ui/theme/game_theme.tres"


static func build_theme() -> Theme:
	var theme := Theme.new()

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = UIColorPalette.get_panel_background()
	panel_style.set_corner_radius_all(12)
	panel_style.set_content_margin_all(16)
	panel_style.border_width_bottom = 1
	panel_style.border_color = Color(1, 1, 1, 0.08)
	theme.set_stylebox("panel", "PanelContainer", panel_style)

	var button_normal := StyleBoxFlat.new()
	button_normal.bg_color = Color(0.15, 0.17, 0.22, 0.95)
	button_normal.set_corner_radius_all(8)
	button_normal.set_content_margin(SIDE_LEFT, 14)
	button_normal.set_content_margin(SIDE_RIGHT, 14)
	button_normal.set_content_margin(SIDE_TOP, 8)
	button_normal.set_content_margin(SIDE_BOTTOM, 8)
	theme.set_stylebox("normal", "Button", button_normal)

	var button_hover := button_normal.duplicate() as StyleBoxFlat
	button_hover.bg_color = Color(0.2, 0.24, 0.32, 0.98)
	theme.set_stylebox("hover", "Button", button_hover)

	var button_pressed := button_normal.duplicate() as StyleBoxFlat
	button_pressed.bg_color = UIColorPalette.get_primary_blue().darkened(0.15)
	theme.set_stylebox("pressed", "Button", button_pressed)

	theme.set_color("font_color", "Label", UIColorPalette.get_text_primary())
	theme.set_color("font_color", "Button", UIColorPalette.get_text_primary())
	theme.set_font_size("font_size", "Label", 15)
	theme.set_font_size("font_size", "Button", 15)

	var progress_bg := StyleBoxFlat.new()
	progress_bg.bg_color = Color(0.1, 0.1, 0.12, 0.9)
	progress_bg.set_corner_radius_all(4)
	theme.set_stylebox("background", "ProgressBar", progress_bg)

	var progress_fill := StyleBoxFlat.new()
	progress_fill.bg_color = UIColorPalette.get_primary_blue()
	progress_fill.set_corner_radius_all(4)
	theme.set_stylebox("fill", "ProgressBar", progress_fill)

	return theme


func _run() -> void:
	var theme := build_theme()
	ResourceSaver.save(theme, THEME_PATH)
	print("[UIThemeBuilder] Saved ", THEME_PATH)
```

在 Godot 编辑器运行该 EditorScript，或 headless 调用 `UIThemeBuilder.build_theme()` + `ResourceSaver.save` 生成 `resources/ui/theme/game_theme.tres`。

- [x] **Step 5: 运行测试确认 PASS**

Run: `test_run` suite `ui_theme`

Expected: PASS

- [x] **Step 6: Commit**

```bash
git add scripts/ui/ui_color_palette.gd scripts/ui/ui_theme_builder.gd resources/ui/theme/game_theme.tres tests/test_ui_theme.gd
git commit -m "feat(ui): add color palette and global game theme"
```

---

### Task 2: 全局 Theme 注入与主菜单换肤

**Files:**
- Modify: `scripts/game_scene.gd`
- Modify: `scenes/main_menu.tscn`
- Modify: `scripts/ui/main_menu.gd`（可选：入场动画）
- Test: `tests/test_ui_theme.gd`

- [x] **Step 1: 写主菜单 Theme 测试**

在 `tests/test_ui_theme.gd` 追加：

```gdscript
func test_main_menu_uses_game_theme() -> void:
	var scene: PackedScene = load("res://scenes/main_menu.tscn")
	var menu := scene.instantiate()
	var theme: Theme = load("res://resources/ui/theme/game_theme.tres")
	menu.theme = theme
	var new_game := menu.get_node_or_null("%NewGameButton") as Button
	assert_true(new_game != null, "主菜单应有新游戏按钮")
	assert_true(new_game.custom_minimum_size.y >= 48, "主按钮高度至少 48px")
	menu.free()
```

- [x] **Step 2: game_scene 注入 Theme**

在 `scripts/game_scene.gd` 的 `_ready()` 开头添加：

```gdscript
func _ready() -> void:
	var game_theme: Theme = load("res://resources/ui/theme/game_theme.tres")
	if game_theme:
		get_tree().root.theme = game_theme
	# ... 现有逻辑
```

在 `scripts/ui/main_menu.gd` 的 `_ready()` 同样设置 `theme`（主菜单独立场景也需生效）。

- [x] **Step 3: 更新 main_menu.tscn**

- `Background` ColorRect 改为渐变：顶部 `Color(0.08,0.12,0.18)` → 底部 `Color(0.04,0.06,0.1)`（或用 TextureRect 占位背景）
- 给 `VBoxContainer` 子按钮设置 `theme_type_variation = "PrimaryButton"`（在 Task 1 theme 中追加）或增大 `custom_minimum_size` 为 `Vector2(300, 52)`
- 标题 `theme_override_font_sizes/font_size = 48`，副标题 modulate 0.7

- [x] **Step 4: 运行 test_ui_theme + test_ui_panel_layout**

Expected: 全 PASS（主菜单改动不影响 HUD 布局测试）

- [x] **Step 5: Commit**

```bash
git commit -m "feat(ui): apply game theme to main menu and game scene"
```

---

### Task 3: ResourceChip 与 HUD 顶栏资源区

**Files:**
- Create: `resources/ui/components/ui_resource_chip.tscn`
- Create: `scripts/ui/ui_resource_chip.gd`
- Modify: `scripts/ui/hud.gd` — `_update_resource_display()`
- Test: `tests/test_ui_theme.gd`

- [x] **Step 1: 创建 ResourceChip 场景**

`ui_resource_chip.tscn` 结构：

```
HBoxContainer (script: ui_resource_chip.gd)
├── TextureRect (Icon, 20x20)
├── Label (Name, caption 13px, secondary color)
└── Label (Value, body 15px, primary color)
```

`scripts/ui/ui_resource_chip.gd`：

```gdscript
class_name UIResourceChip
extends HBoxContainer

@onready var _icon: TextureRect = $Icon
@onready var _name_label: Label = $NameLabel
@onready var _value_label: Label = $ValueLabel


func setup(display_name: String, amount: int, icon: Texture2D = null, warning: bool = false) -> void:
	_name_label.text = display_name
	_value_label.text = str(amount)
	if icon:
		_icon.texture = icon
	modulate = Color.WHITE if not warning else Color(1.0, 0.75, 0.75)


func set_warning(enabled: bool) -> void:
	modulate = Color(1.0, 0.75, 0.75) if enabled else Color.WHITE
```

- [x] **Step 2: 改造 hud.gd 资源显示**

将 `_update_resource_display()` 中 `Label.new()` 循环替换为：

```gdscript
const RESOURCE_CHIP_SCENE := preload("res://resources/ui/components/ui_resource_chip.tscn")

# 在循环内：
var chip: UIResourceChip = RESOURCE_CHIP_SCENE.instantiate()
chip.setup(resource_names[i], main_resources[i])
resource_bar.add_child(chip)
```

人口行同样用 chip，`setup("人口", population)`。

- [x] **Step 3: 顶栏 Pill 背景**

给 `CityStatusPill`、`CityMetricsPill`、`TimeControlPill` 套用 `ui_pill.tscn` 或直接在 .tscn 设置 `theme_override_styles/panel` 为圆角 20px 的 StyleBoxFlat（`UIColorPalette.get_hud_background()`）。

- [x] **Step 4: 运行 test_ui_panel_layout**

Expected: PASS（不改 resource_bar 父节点路径）

- [x] **Step 5: Commit**

```bash
git commit -m "feat(ui): replace HUD resource labels with resource chips"
```

---

### Task 4: ToolButton 底栏组件

**Files:**
- Create: `resources/ui/components/ui_tool_button.tscn`
- Create: `scripts/ui/ui_tool_button.gd`
- Modify: `scenes/ui/hud.tscn` — BottomBar 按钮换为 ToolButton 实例或统一脚本
- Modify: `scripts/ui/hud.gd` — 选中态高亮
- Test: `tests/test_ui_panel_layout.gd`（确认路径仍有效）

- [x] **Step 1: 创建 ui_tool_button**

结构：

```
Button (ui_tool_button.gd, custom_minimum_size 82x56)
└── VBoxContainer
    ├── TextureRect (Icon 32x32)
    └── Label (Caption 12px)
```

```gdscript
class_name UIToolButton
extends Button

signal tool_selected

@export var category_id: int = -1
@export var caption_text: String = ""

var _selected: bool = false


func setup(icon: Texture2D, caption: String, category: int) -> void:
	$VBoxContainer/Icon.texture = icon
	$VBoxContainer/Caption.text = caption
	category_id = category
	caption_text = caption


func set_selected(selected: bool) -> void:
	_selected = selected
	if selected:
		add_theme_color_override("font_color", UIColorPalette.get_accent_gold())
	else:
		remove_theme_color_override("font_color")
```

- [x] **Step 2: hud.gd 选中态**

在 `_on_category_tool_pressed` 末尾调用 `_update_tool_selection(category)`：

```gdscript
func _update_tool_selection(active_category: int) -> void:
	for child in bottom_bar.get_children():
		if child is UIToolButton:
			child.set_selected(child.category_id == active_category)
```

- [x] **Step 3: 底栏 ScrollContainer**

将 `BottomBar` 包入 `ScrollContainer`（horizontal），`grow_horizontal = 2`，`offset_left/right` 保持 80。推土机、菜单按钮放在 Scroll 外的右侧 `HBoxContainer`，满足测试中对 `BottomBar/MenuButton` 路径的查找——**方案**：保持 `BottomBar` 节点名，内部改为 `HBoxContainer` = `[ScrollContainer(工具按钮...), Spacer, Bulldozer, Menu]`，更新 `_bind_nodes()` 路径。

- [x] **Step 4: 运行 test_ui_panel_layout**

若测试查找 `BottomBar/MenuButton` 失败，更新测试路径为 `BottomBar/RightActions/MenuButton` 并同步更新 `_bind_nodes()`——**优先保持原路径**，将 Menu/Bulldozer 作为 BottomBar 直接子节点放在 Scroll 之后。

- [x] **Step 5: Commit**

```bash
git commit -m "feat(ui): add tool button component with selection state"
```

---

### Task 5: BuildingCard 与建造面板

**Files:**
- Create: `resources/ui/components/ui_building_card.tscn`
- Create: `scripts/ui/ui_building_card.gd`
- Modify: `scripts/ui/build_panel.gd` — `_add_building_buttons()`
- Test: `tests/test_ui_building_card.gd`

- [x] **Step 1: 写 BuildingCard 测试**

创建 `tests/test_ui_building_card.gd`：

```gdscript
@tool
extends McpTestSuite

const CARD_SCENE := "res://resources/ui/components/ui_building_card.tscn"


func suite_name() -> String:
	return "ui_building_card"


func test_building_card_shows_locked_state() -> void:
	var scene: PackedScene = load(CARD_SCENE)
	var card = scene.instantiate()
	card.call("setup_locked", "核电站", "城市等级 10")
	assert_true(card.call("is_locked"), "应处于锁定态")
	scene.free()
	card.free()


func test_building_card_shows_recommended_badge() -> void:
	var scene: PackedScene = load(CARD_SCENE)
	var card = scene.instantiate()
	card.call("setup_available", "石砌小屋", "1×1", true)
	assert_true(card.call("is_recommended"), "应显示推荐态")
	scene.free()
	card.free()
```

- [x] **Step 2: 实现 BuildingCard**

`ui_building_card.gd` 提供：

```gdscript
class_name UIBuildingCard
extends PanelContainer

signal card_pressed

func setup_from_building_data(building: BuildingData, unlocked: bool, recommended: bool) -> void
func setup_locked(name: String, requirement: String) -> void
func setup_available(name: String, size_text: String, recommended: bool) -> void
func is_locked() -> bool
func is_recommended() -> bool
```

视觉：88×108 卡片，顶部占位图标区，名称 body，尺寸 caption，锁定半透明遮罩 + 🔒，推荐金色角标。

- [x] **Step 3: 改造 build_panel.gd**

```gdscript
const BUILDING_CARD_SCENE := preload("res://resources/ui/components/ui_building_card.tscn")

# _add_building_buttons 内：
var card: UIBuildingCard = BUILDING_CARD_SCENE.instantiate()
card.setup_from_building_data(building, _is_building_unlocked(building), _is_recommended_building(building))
card.card_pressed.connect(_on_building_build_requested.bind(building))
card.mouse_entered.connect(_on_building_hovered.bind(building))
grid.add_child(card)
```

删除 `_apply_building_button_style` / `_apply_recommended_button_style` 中对 Button 的 override（逻辑迁入 card）。

- [x] **Step 4: 运行 test_ui_building_card + test_ui_panel_layout**

Expected: PASS

- [x] **Step 5: Commit**

```bash
git commit -m "feat(ui): replace build panel text buttons with building cards"
```

---

### Task 6: Toast 通知系统

**Files:**
- Create: `resources/ui/components/ui_toast.tscn`
- Create: `scripts/ui/ui_toast.gd`
- Modify: `scripts/ui/hud.gd` — `show_notification()`
- Test: `tests/test_ui_toast.gd`

- [x] **Step 1: 写 Toast 测试**

```gdscript
@tool
extends McpTestSuite

const TOAST_SCENE := "res://resources/ui/components/ui_toast.tscn"


func suite_name() -> String:
	return "ui_toast"


func test_toast_auto_dismisses() -> void:
	var scene: PackedScene = load(TOAST_SCENE)
	var toast = scene.instantiate()
	add_child(toast)
	toast.call("show_message", "测试通知", 0.1)
	await get_tree().create_timer(0.25).timeout
	assert_false(is_instance_valid(toast), "Toast 应在超时后销毁")
```

- [x] **Step 2: 实现 ui_toast.gd**

```gdscript
class_name UIToast
extends PanelContainer

@onready var _label: Label = $MarginContainer/HBoxContainer/MessageLabel
@onready var _accent: ColorRect = $MarginContainer/HBoxContainer/AccentBar

enum ToastLevel { INFO, SUCCESS, WARNING, DANGER }


func show_message(text: String, duration: float = 3.0, level: ToastLevel = ToastLevel.INFO) -> void:
	_label.text = text
	_accent.color = _color_for_level(level)
	var timer := get_tree().create_timer(duration)
	timer.timeout.connect(queue_free)


func _color_for_level(level: ToastLevel) -> Color:
	match level:
		ToastLevel.SUCCESS: return UIColorPalette.get_primary_green()
		ToastLevel.WARNING: return UIColorPalette.get_warning_orange()
		ToastLevel.DANGER: return UIColorPalette.get_danger_red()
		_: return UIColorPalette.get_primary_blue()
```

- [x] **Step 3: 改造 hud.show_notification**

```gdscript
const TOAST_SCENE := preload("res://resources/ui/components/ui_toast.tscn")
const MAX_TOASTS := 3

func show_notification(text: String, duration: float = 3.0) -> void:
	_bind_nodes()
	if not notification_panel:
		return
	while notification_panel.get_child_count() >= MAX_TOASTS:
		var oldest := notification_panel.get_child(0)
		notification_panel.remove_child(oldest)
		oldest.queue_free()
	var toast: UIToast = TOAST_SCENE.instantiate()
	notification_panel.add_child(toast)
	toast.show_message(text, duration)
```

- [x] **Step 4: 运行 test_ui_toast + test_ui_panel_layout**

Expected: PASS

- [x] **Step 5: Commit**

```bash
git commit -m "feat(ui): replace plain notification labels with toast component"
```

---

### Task 7: 放置提示浮动条与 UI 动画

**Files:**
- Create: `resources/ui/components/ui_placement_hint.tscn`
- Create: `scripts/ui/ui_placement_hint.gd`
- Create: `scripts/ui/ui_animations.gd`
- Modify: `scenes/ui/hud.tscn` — 替换 PlacementHintLabel
- Modify: `scripts/ui/hud.gd`
- Test: `tests/test_ui_panel_layout.gd`

- [x] **Step 1: 实现 ui_placement_hint**

左侧 4px 色条 + 居中 Label。方法：

```gdscript
enum HintState { OK, WARNING, ERROR }

func set_hint(text: String, state: HintState) -> void
```

- [x] **Step 2: ui_animations.gd**

```gdscript
class_name UIAnimations
extends RefCounted

static func fade_in(node: CanvasItem, duration: float = 0.25) -> Tween:
	node.modulate.a = 0.0
	var tween := node.create_tween()
	tween.tween_property(node, "modulate:a", 1.0, duration)
	return tween

static func slide_up(panel: Control, offset_px: float = 24.0, duration: float = 0.25) -> Tween:
	var target := panel.position
	panel.position.y += offset_px
	panel.modulate.a = 0.0
	var tween := panel.create_tween()
	tween.parallel().tween_property(panel, "position", target, duration)
	tween.parallel().tween_property(panel, "modulate:a", 1.0, duration)
	return tween
```

- [x] **Step 3: build_panel 打开时 slide_up**

在 `build_panel.gd` 的 `open_category()` 末尾：

```gdscript
UIAnimations.slide_up(self)
```

- [x] **Step 4: 运行全部 ui 相关测试**

Run: `test_run` suites `ui_theme`, `ui_building_card`, `ui_toast`, `ui_panel_layout`

Expected: 全 PASS

- [x] **Step 5: Commit**

```bash
git commit -m "feat(ui): add placement hint bar and panel slide animations"
```

---

## Phase UI-2/3/4（后续计划）

> **规格更新（2026-06-10）：** 系统菜单**不**做侧边抽屉，改为与市场/设置一致的**居中模态框**；遮罩区使用**毛玻璃模糊**，打开/关闭使用**淡入淡出**。详见 `docs/superpowers/specs/2026-06-09-game-ui-redesign-design.md` § 模态面板。

### 阶段总览

| 阶段 | 关键任务 | 状态 |
|------|----------|------|
| UI-2 | `ui_modal_frame`、ObjectivesPanel 卡片化、BuildingInfoPanel 换肤 | ✅ 已完成 |
| UI-3 | 市场/科技/里程碑模态统一、停产 Banner、HUD 音效、Esc 关闭、顶栏图标化、主菜单入场动画、毛玻璃遮罩、淡入淡出、系统菜单模态化 | ✅ 已完成（`7a21bf1`） |
| UI-3 余 | 次级模态迁入 HUD `CanvasLayer`（修复层级遮挡） | ✅ 已完成（`527b283`） |
| UI-4 | `UIAdapter` 断点、安全区、移动端底栏折叠、小屏模态宽度 | ✅ 已完成（`347ceb6`） |
| UI-4 余 | Enter 确认建造、存档/设置/建造面板响应式 | ✅ 已完成 |

---

### Task 8: 模态毛玻璃遮罩 + 淡入淡出（UIModalFrame 增强）

**Files:**
- Create: `assets/shaders/modal_backdrop_blur.gdshader`（或等效轻量模糊）
- Modify: `scripts/ui/ui_modal_frame.gd` — 遮罩模糊、双向 fade
- Modify: `scripts/ui/ui_animations.gd` — 补充 `fade_out()`
- Modify: `scenes/ui/market_panel.tscn`、`tech_tree_panel.tscn`、`settings_panel.tscn`、`milestone_panel.tscn` — `Backdrop` 节点结构
- Test: `tests/test_ui_modal_frame.gd` — 打开/关闭不破坏布局断言

- [x] **Step 1: 遮罩模糊 shader**

`Backdrop` 子结构建议：

```
Backdrop (Control, full rect)
├── BackBufferCopy (COPY_MODE_VIEWPORT)
└── BlurRect (ColorRect + modal_backdrop_blur.gdshader)
    └── 叠色 ColorRect（可选，压暗 rgba(2,3,5,0.45)）
```

模糊失败时回退：仅纯色半透明 `ColorRect`（与当前行为一致）。

- [x] **Step 2: UIModalFrame 淡入淡出**

```gdscript
func open_modal() -> void:
    visible = true
    var backdrop := get_node_or_null("Backdrop")
    var panel := _get_modal_panel()
    if backdrop:
        UIAnimations.fade_in(backdrop, 0.22)
    if panel:
        UIAnimations.fade_in(panel, 0.22)

func close_modal() -> void:
    # await fade_out 完成后再 visible = false
    ...
```

关闭时遮罩与面板**同步**淡出，时长 200–250ms。

- [x] **Step 3: 运行 `test_ui_modal_frame` + `test_ui_panel_layout`**

Expected: PASS ✅（2026-06-09 验证通过）

> 市场/设置等既有模态的 `ColorRect` 遮罩在运行时由 `_migrate_colorrect_backdrop()` 自动升级为模糊结构，无需逐个改 `.tscn`。

---

### Task 9: 系统菜单模态化（非抽屉）

**Files:**
- Create: `scenes/ui/system_menu_panel.tscn`（继承 `UIModalFrame` 结构）
- Create: `scripts/ui/system_menu_panel.gd`
- Modify: `scenes/ui/hud.tscn` — 移除内嵌居中 `SystemMenuPanel`
- Modify: `scripts/ui/hud.gd` — `open_system_menu()` 改为打开模态场景实例
- Modify: `scenes/ui/hud.tscn` — 挂载 `SystemMenuPanel` 实例（与存档/设置同级）

**约束：**

- **保持居中模态**，不从屏幕边缘滑入（非 Drawer）
- 打开时：暂停游戏（现有逻辑）+ 毛玻璃遮罩淡入 + 菜单面板淡入
- 关闭时：淡出后 `resume_game()`（Esc / 继续 / 点遮罩）
- 按钮列表不变：继续、保存、读取、设置、返回主菜单
- 保留 `tests/test_ui_panel_layout.gd` 对 `SystemMenuPanel` 节点路径的断言——迁移后更新为 `HUD` 子节点路径

- [x] **Step 1: 从 `hud.tscn` 抽取系统菜单为独立模态场景**

- [x] **Step 2: 接入 Task 8 的 blur + fade**

- [x] **Step 3: 更新布局测试中的节点查找路径**

- [x] **Step 4: Commit** — `7a21bf1`

---

### Task 11: 次级模态迁入 HUD CanvasLayer

**背景：** 市场/科技/里程碑模态若挂在 `game_scene`（`Node3D` 子节点、canvas layer 0），会被 HUD `CanvasLayer`（layer 10）遮挡，与系统菜单迁移前同类问题。

**Files:**
- Modify: `scenes/ui/hud.tscn` — 实例化 `MarketPanel`、`TechTreePanel`、`MilestonePanel`
- Modify: `scenes/game_scene.tscn` — 移除上述三个面板
- Modify: `scripts/ui/hud.gd` — `HUD_MODAL_NAMES` + `_get_hud_modal()`
- Test: `tests/test_ui_modal_frame.gd` — `test_hud_mounts_secondary_modal_overlays`

- [x] **Step 1: 迁移场景挂载点**

- [x] **Step 2: 更新 HUD 打开/Esc 关闭路径**

- [x] **Step 3: 运行 `test_ui_modal_frame`**

- [x] **Step 4: Commit** — `527b283`

---

### Task 10: UI-4 移动端适配

**Files:**
- Create: `scripts/ui/ui_adapter.gd`
- Modify: `scripts/ui/hud.gd` — 视口变化时调用 `UIAdapter.apply_hud_layout()`
- Modify: `scripts/ui/ui_tool_button.gd` — `set_compact_mode()` 隐藏底栏文字
- Test: `tests/test_ui_adapter.gd`

| 项 | 说明 |
|----|------|
| `UIAdapter` | 断点检测（desktop / tablet / mobile） |
| 安全区 | `DisplayServer.get_display_safe_area()` 偏移顶栏/底栏/Banner |
| 底栏折叠 | 手机断点隐藏分类按钮 caption、压缩工具带高度 |
| 模态宽度 | 小屏下系统菜单/市场/科技/里程碑模态近全宽（仍居中） |

- [x] **Step 1: 实现 `UIAdapter` 与断点/安全区逻辑**

- [x] **Step 2: HUD 接入视口 resize + 底栏紧凑模式**

- [x] **Step 3: 模态面板响应式宽度**

- [x] **Step 4: 运行 `test_ui_adapter` + `test_ui_panel_layout`**

- [x] **Step 5: Commit** — `347ceb6`

---

### Task 12: 快捷键与响应式补全

**背景：** 规格 § 快捷键要求 Enter 确认建造；`UIAdapter` 初版未覆盖存档/设置面板与 `BuildPanel` 边距。

**Files:**
- Modify: `scripts/building/building_placer.gd` — Enter / 小键盘 Enter 确认放置
- Modify: `scripts/ui/ui_adapter.gd` — `apply_game_scene_ui_layout()`、`_apply_hud_overlay_panels()`
- Modify: `scripts/ui/hud.gd` — 响应式布局时同步适配 `game_scene`
- Test: `tests/test_ui_adapter.gd`

| 项 | 说明 |
|----|------|
| Enter 建造 | 放置模式下 Enter 等效左键确认（仍尊重 `can_place`） |
| 存档/设置 | 小屏近全宽居中，与系统菜单一致 |
| 建造面板 | 手机断点缩小左右 inset，避开安全区 |

- [x] **Step 1: Enter 确认建造**

- [x] **Step 2: 扩展 UIAdapter 覆盖 overlay + BuildPanel**

- [x] **Step 3: 运行 `test_ui_adapter`** ✅（2026-06-10 验证通过）

- [x] **Step 4: Commit** — `7dd7e96`

---

## UI-5 视觉抛光（Sprint A～D）

**Spec:** `docs/superpowers/specs/2026-06-10-ui-polish-phase-design.md`

### Task 13: Sprint A1 主菜单抛光

- [x] Primary/Secondary 按钮分层
- [x] 自动存档摘要玻璃卡片（`ContinueSummaryCard`）
- [x] 背景径向暗角（`Vignette`）

### Task 14: Sprint A2–A3 HUD 资源与倍速

- [x] `UIIconRegistry` + 资源 Chip emoji 图标与 `set_warning`
- [x] `UISpeedButtonGroup` 替换单按钮倍速

### Task 15: Sprint A4 建造面板玻璃化

- [x] `apply_panel_style` + `apply_tab_container_style`

### Task 16: Sprint A5 Toast / 放置提示

- [x] `UIToast` / `UIPlacementHint` `_ready` 玻璃底
- [x] HUD 改用 `ui_placement_hint.tscn` 预制体

### Task 17: Sprint B 列表行组件化

- [x] `UIActionListRow` + `UIInfoListRow` 玻璃列表行
- [x] 市场/科技/里程碑面板改用预制体
- [x] 科技树 Tab 换肤

### Task 18: Sprint C 系统菜单与设置控件

- [x] 系统菜单 Primary/Secondary/Danger 按钮分层
- [x] 设置面板 Slider / CheckBox / 标签换肤

### Task 19: Sprint D 矢量图标

- [x] `assets/ui/icons/resources/*.svg` 资源图标资产
- [x] `UIIconRegistry` 纹理加载与 emoji 回退
- [x] HUD 资源 Chip 与市场列表行接入

### Task 20: UI-5 收尾（可选）

- [ ] 全量 UI 回归与截图验收

---

## 计划自检

| 规格章节 | 对应 Task |
|----------|-----------|
| 设计系统目录 | Task 1 |
| 全局 Theme | Task 2 |
| HUD 顶栏 ResourceChip | Task 3 |
| 底栏 ToolButton | Task 4 |
| 建造 BuildingCard | Task 5 |
| Toast 通知 | Task 6 |
| 放置提示 + 动画 | Task 7 |
| 主菜单换肤 | Task 2 |
| 布局测试保留 | 每 Task 末验证 `ui_panel_layout` |

**说明：** `ui_pill.tscn` 未单独建预制体，顶栏胶囊通过 `UIPanelStyles.make_hud_pill()` 实现，与 Task 3 意图等价。模态 `.tscn` 遮罩由 `_migrate_colorrect_backdrop()` 运行时升级，与 Task 8 意图等价。

无 TBD/占位步骤；音频资产（`bgm_celebration`、`sfx_upgrade` 等）见 `docs/audio-asset-inventory.md`，不在本 UI 计划范围。
