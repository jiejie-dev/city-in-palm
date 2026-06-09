# 游戏界面 UI 重设计规格

## 背景

当前游戏 UI 已具备完整的信息架构与交互逻辑（HUD 顶底栏、建造面板、右侧信息栈、模态面板、玩家反馈文案），但视觉层仍停留在 Godot 默认主题：无统一 Theme、无 `assets/ui/` 图标资产、底栏与资源区以纯文字按钮为主，主菜单为占位样式。设计文档 `docs/07-ui-ux.md` 与 `docs/09-art-style-guide.md` 中的色彩、字体、组件规范尚未落地。

本轮目标：在**不改变现有事件流与布局测试约束**的前提下，建立设计系统并将核心游玩界面（主菜单、HUD、建造面板、通知）升级为深色半透明玻璃风格，达到「好看且好用」的 Phase 1 发布水准。

## 已确认决策

| 项 | 决策 |
|----|------|
| 实现路径 | **主题先行（方案 A）**：先建 Theme + 组件库，再逐屏替换 |
| 视觉方向 | **深色半透明玻璃 HUD**（借鉴城市建造类信息层级，不复制美术） |
| HUD / 侧栏 | Godot 4.6、GL Compatibility；顶栏/底栏/右侧面板用半透明 `StyleBoxFlat`，**不做**实时模糊 |
| 模态框遮罩 | **居中模态 + 毛玻璃模糊遮罩**：对话框外区域使用 frosted glass blur；对话框本体仍为玻璃面板 |
| 系统菜单形态 | **保持居中模态框**，**不**改为侧边抽屉；与市场/设置/里程碑等同框架 |
| 模态动效 | 打开/关闭整体 **淡入淡出**（遮罩 + 面板同步，约 200–250ms）；Tween 须 `set_ignore_time_scale(true)`，避免暂停时 alpha 卡在 0 |
| 布局约束 | 保留 `tests/test_ui_panel_layout.gd` 全部断言（锚点、宽度、右侧面板堆叠） |

## 目标

1. 建立可复用的 UI 设计系统（色彩、字体、StyleBox、组件预制体）。
2. 核心游玩路径视觉统一：主菜单 → HUD 顶栏/底栏 → 建造面板 → Toast 通知。
3. 资源、建造、服务状态支持绿/黄/红语义色，一眼可读。
4. 所有改动通过现有布局测试 + 新增 Theme/组件测试。

## 非目标

1. 不重构 `EventSystem` 订阅或玩法逻辑。
2. 不要求本轮接入全部 85 栋建筑的独立缩略图（先用分类占位图）。
3. 不购买外包 UI Kit；图标 MVP 用占位 + 后续 MiniMax/素材补全。

## 实施状态（截至 2026-06-09）

| 阶段 | 状态 | 说明 |
|------|------|------|
| UI-0 | ✅ | Theme、6 组件、图标 MVP |
| UI-1 | ✅ | HUD 顶底栏、建造卡片、Toast、放置提示 |
| UI-2 | ✅ | 目标/详情换肤、`UIModalFrame` 基类 |
| UI-3 | ✅ | 市场/科技/里程碑/系统菜单模态、毛玻璃遮罩、淡入淡出、Banner、HUD 音效、Esc 关闭 |
| UI-4 | ✅ | `UIAdapter` 断点/安全区/底栏紧凑模式/小屏模态/存档设置/建造面板边距 |
| UI-4 余 | ✅ | Enter 确认建造（`building_placer`） |

**UI-3 关键提交：** `7a21bf1` — 系统菜单毛玻璃模态 + 暂停时 UI 动画忽略 `time_scale`。

**模态挂载约定：** 全屏模态（系统菜单、市场、科技、里程碑、设置、存档）统一作为 `HUD`（`CanvasLayer` layer 10）子节点，避免被 HUD 遮挡；`game_scene` 仅保留 3D 与 `BuildPanel`/`BuildingInfoPanel` 等非全屏覆盖 UI。

## 设计系统

### 目录结构

```
resources/ui/
├── theme/
│   ├── game_theme.tres
│   └── styleboxes/
│       ├── panel_glass.tres
│       ├── button_primary.tres
│       ├── button_secondary.tres
│       ├── button_tool.tres
│       └── pill_background.tres
├── fonts/                    # 标题/正文字体（可选，先用系统字体）
└── components/
    ├── ui_pill.tscn
    ├── ui_toast.tscn
    ├── ui_building_card.tscn
    ├── ui_resource_chip.tscn
    ├── ui_tool_button.tscn
    ├── ui_icon_button.tscn
    ├── ui_modal_frame.tscn
    └── ui_placement_hint.tscn

assets/ui/
├── icons/
│   ├── resources/            # 金币、木材、石材等
│   └── categories/           # 道路、住宅、工业等
└── nine_patch/               # 可选九宫格

scripts/ui/
├── ui_color_palette.gd       # 色彩常量
├── ui_tokens.gd              # 圆角/尺寸令牌
├── ui_icon_button.gd         # 圆角正方形图标按钮
├── ui_theme_builder.gd       # Theme 构建（@tool，便于迭代）
└── ui_animations.gd          # 过渡动画工具
```

### 色彩（落地 docs/09）

| Token | 色值 | 用途 |
|-------|------|------|
| `primary_blue` | `#3380CC` | 主按钮、选中态 |
| `primary_green` | `#4DB366` | 成功、可建造、服务正常 |
| `warning_orange` | `#F29933` | 警告、接近满载 |
| `danger_red` | `#E64D4D` | 错误、不可建造 |
| `accent_gold` | `#E6BF33` | 推荐、里程碑、奖励 |
| `hud_bg` | `rgba(20,22,28,0.82)` | 顶栏/底栏/侧栏底 |
| `panel_bg` | `rgba(28,30,38,0.94)` | 模态、建造面板 |
| `text_primary` | `#F2F2F2` | 正文 |
| `text_secondary` | `#999999` | 辅助说明 |

### 字体层级

| Token | 字号 | 用途 |
|-------|------|------|
| `display` | 48 | 主菜单标题 |
| `h1` | 24 | 面板标题 |
| `h2` | 18 | 区块标题、游戏时间 |
| `body` | 15 | 正文、资源数值 |
| `caption` | 13 | 提示、解锁条件 |

### 间距与圆角

- 网格基数：4px
- 面板内边距：16–20px
- 组件间距：8 / 12 / 16px
- 圆角令牌（`scripts/ui/ui_tokens.gd`）：按钮/图标按钮 8px、面板 12px、胶囊 20px、进度条 4px
- 图标按钮：44×44 圆角正方形（紧凑 40×40）；关闭按钮统一红色 danger 变体 + `✕`

> 详见 `docs/superpowers/specs/2026-06-10-ui-icon-button-unification-design.md`

## 界面规格

### 主菜单

- 背景：深色城市鸟瞰图或渐变 + vignette 暗角
- 标题「方寸天地」+ 副标题「City In Palm」
- 按钮分 Primary（新游戏/继续）与 Secondary（设置/退出）
- 继续游戏区域显示最近存档摘要卡片
- 入场动画：标题 fade + 按钮 stagger 200ms

### HUD 顶栏

三段胶囊（Pill）布局，保持现有节点路径：

1. **城市状态**：城市名 + Lv 徽章
2. **经营概览**：`ResourceChip` 列表（图标 + 数值 + 可选微型条）；人口独立芯片；资源不足时边框闪红
3. **时间控制**：时钟 + 图标化倍速按钮组（0.5x/1x/2x/3x）
4. **功能入口**：市场、科技、里程碑为 44×44 `UIIconButton` + tooltip

### HUD 底栏

- 15 个分类工具改为 `ui_tool_button.tscn`（44×44 圆角正方形图标 + tooltip）
- 选中态：底部 3px 金色指示条 + 背景提亮
- 推土机 🚜、菜单 ☰ 使用 `ui_icon_button.tscn`
- 溢出：`ScrollContainer` 横向滚动

### 建造面板

- 保留 `open_category()` / `_populate_categories()` 逻辑
- 建筑按钮从 `Button.new()` 改为实例化 `ui_building_card.tscn`
- 二级标签：`ChipTabBar` 风格（HBox + ButtonGroup），替代 TabContainer 视觉
- 底部详情栏：名称、功能、成本、地形要求、「定位适合地形」「选择建造」
- 面板从底栏 slide-up 250ms

### 右侧信息栈

保持测试约束（目标在上、建筑详情居中、通知在下，宽度 320px）：

| 面板 | 升级 |
|------|------|
| 新手目标 | 折叠卡片、进度 0/N、checkbox 图标 |
| 建筑详情 | 换肤 + 统一进度条组件 |
| 通知 | `ui_toast.tscn` 替换动态 Label；最多 3 条 |
| 放置提示 | `ui_placement_hint.tscn` 浮动条，绿/黄/红左边框 |

### 模态面板（Phase UI-2/3）

市场、科技、里程碑、设置、存档、**系统菜单**统一 `ui_modal_frame.tscn`（或继承其行为的模态组件）：

| 元素 | 规格 |
|------|------|
| 布局 | 全屏根节点 + 居中 `ModalPanel`（宽 ~320px，系统菜单；宽 ~840px，市场/科技等） |
| 遮罩 `Backdrop` | 覆盖视口；**毛玻璃模糊** + 深色半透明叠层（建议 `Color(0.02,0.03,0.05,0.45)` 叠在模糊之上） |
| 面板本体 | `UIPanelStyles` 玻璃面板；无 blur（仅遮罩区模糊） |
| 打开 | `open_modal()`：`Backdrop` 与 `ModalPanel` 同时 `fade_in`（modulate.a 0→1） |
| 关闭 | `close_modal()`：先 `fade_out` 再 `visible = false`；点击遮罩 / 关闭按钮 / Esc 行为不变 |
| 系统菜单 | 独立 `system_menu_panel.tscn` 实例，挂于 `HUD` 子节点；暂停游戏逻辑不变 |
| 挂载层级 | 全屏模态均为 `HUD`（`CanvasLayer`）子节点，**不**挂 `game_scene` 根下 |

**遮罩模糊实现（GL Compatibility）：**

- `Backdrop` 下挂 `BackBufferCopy`（`COPY_MODE_VIEWPORT` 或 rect 覆盖）+ `ColorRect` + `ShaderMaterial`（简易高斯/盒式模糊 + 亮度压暗）
- 模糊强度适中（radius 约 4–8px 等效），保证中端机可接受；模糊失败时回退为当前纯色半透明遮罩
- 仅模态打开时启用 `BackBufferCopy`，关闭时停用以控性能

**明确不做：** 系统菜单侧边抽屉、从底栏菜单按钮横向滑出的 Drawer 交互。

## 交互与反馈

### 通知层级

| 级别 | 组件 | 场景 |
|------|------|------|
| Toast | `ui_toast` | 保存、目标完成、资源变化 |
| Banner | 顶栏下横幅（Phase UI-2） | 生产停产 |
| Modal | 换肤 ConfirmationDialog | 拆除、返回主菜单 |

### 动画

- 快：150ms（hover）
- 常：250ms（面板开关、**模态淡入淡出**）
- 慢：350ms（主菜单入场）
- 禁止超过 400ms 的阻塞动画
- 模态：**遮罩与面板同进同出**（`UIAnimations.fade_in` / `fade_out`），建造面板仍可用 `slide_up` 与模态区分

### 快捷键（Phase UI-3 完善）

- Esc：关闭最顶层面板
- B：推土机（已有）
- Enter：确认建造（`BuildingPlacer` 放置模式下等效左键）

## 技术约束

1. **Theme 注入**：`game_scene.gd` 或根节点 `_ready()` 设置 `get_tree().root.theme`
2. **不改事件流**：`hud.gd`、`build_panel.gd` 仅改展示层与组件实例化
3. **保留 `_bind_nodes()`**：兼容运行时节点查找与测试
4. **GL Compatibility**：HUD 用半透明 StyleBoxFlat；**仅模态遮罩**允许轻量 blur shader + `BackBufferCopy`

## 分阶段交付

| 阶段 | 范围 | 验收 |
|------|------|------|
| UI-0 | Theme + 6 组件 + 图标 MVP | 主菜单一块区域应用新 Theme |
| UI-1 | HUD 顶底栏、建造卡片、Toast、放置提示 | 教程建造全程无「调试面板」感 |
| UI-2 | 目标/详情/ModalFrame | 右侧面板换肤，布局测试全绿 |
| UI-3 | 市场/科技/里程碑、系统菜单模态、毛玻璃遮罩、淡入淡出、Banner、音效 | 次要面板与系统菜单视觉统一 |
| UI-4 | 移动端断点、安全区 | 手机可玩 |

**UI-0 ~ UI-4 已交付**；后续可按设备实测继续微调断点阈值与模态边距。

## 测试策略

| 测试 | 内容 |
|------|------|
| 保留 | `tests/test_ui_panel_layout.gd` 全部 |
| 新增 | `tests/test_ui_theme.gd` — Theme 挂载、StyleBox 存在 |
| 新增 | `tests/test_ui_building_card.gd` — 锁定/推荐/成本不足三态 |
| 新增 | `tests/test_ui_toast.gd` — Toast 创建与自动销毁 |

## 成功标准

| 指标 | 目标 |
|------|------|
| 布局回归 | `test_ui_panel_layout` 全绿 |
| 视觉一致性 | 核心场景无裸默认 Button 样式 |
| 状态可读 | 可建/受限/不可建三色在放置提示与卡片上可见 |
| 性能 | UI 换皮不导致帧率下降 > 2fps（中端机） |

## 风险与规避

| 风险 | 规避 |
|------|------|
| 换皮破坏布局 | 只改 Theme/子节点样式，不改 offset/锚点 |
| 图标缺失 | Phase UI-0 用 Unicode/占位 Texture2D |
| 底栏拥挤 | ScrollContainer + 固定右侧按钮 |
| Theme .tres 难维护 | `ui_theme_builder.gd` @tool 脚本生成 |
