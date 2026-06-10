# UI-5 视觉抛光阶段设计规格

**状态：** 已确认（2026-06-10）  
**前置：** UI-0～UI-4 框架交付（`2026-06-09-game-ui-redesign-design.md`）  
**目标：** 将主菜单、HUD 资源/倍速、建造面板、Toast/放置提示统一到玻璃风设计系统，达到可演示的发布级观感。

---

## 范围

### Sprint A（本阶段）

| ID | 内容 | 验收标准 |
|----|------|----------|
| A1 | 主菜单按钮分层 + 存档摘要卡片 + 暗角 | 新游戏/继续为 Primary，其余 Secondary；自动存档摘要以玻璃卡片展示；背景有径向暗角 |
| A2 | 资源 Chip 图标与告警 | HUD 基础资源显示 emoji 占位图标；数量为 0 时 `set_warning(true)` |
| A3 | 倍速按钮组 | 0.5/1/2/3 四档分段按钮，选中态 Primary |
| A4 | 建造面板玻璃化 | `apply_panel_style` + TabContainer 换肤 |
| A5 | Toast / 放置提示玻璃底 | `_ready` 应用 `make_glass_panel`；HUD 使用 `ui_placement_hint.tscn` 预制体 |

### Sprint B（本阶段）

| ID | 内容 | 验收标准 |
|----|------|----------|
| B1 | `UIActionListRow` | 玻璃列表行 + 标题/详情/状态 + Primary/Secondary 操作按钮 |
| B2 | `UIInfoListRow` | 纵向信息卡片，支持 PENDING/CURRENT/COMPLETED 状态色 |
| B3 | 面板接入 | 市场/科技/里程碑动态列表改用预制体，移除内联 `Label`/`Button` 拼装 |

### Sprint C（本阶段）

| ID | 内容 | 验收标准 |
|----|------|----------|
| C1 | 系统菜单按钮分层 | 继续 Primary；保存/读取/设置 Secondary；返回主菜单 Danger |
| C2 | 设置 Slider 定制 | `apply_slider_style` 统一轨道/填充/滑块；复选框与标签换肤 |

### Sprint D（本阶段）

| ID | 内容 | 验收标准 |
|----|------|----------|
| D1 | 资源 SVG 资产 | `assets/ui/icons/resources/*.svg` 覆盖 HUD 基础资源 + 人口 |
| D2 | `UIIconRegistry` 纹理加载 | `get_resource_icon` 优先纹理，缺失回退 emoji |
| D3 | HUD / 市场接入 | 资源 Chip 与市场列表行显示矢量图标 |

---

## 设计约定

- 样式入口：`UIPanelStyles`（`make_primary_button`、`make_secondary_button`、`apply_panel_style`、`apply_tab_container_style`）
- 图标：`UIIconRegistry.get_resource_display(resource_id)` 优先 SVG 纹理，缺失回退 emoji
- 资源告警：HUD 基础资源 `amount <= 0` 触发警告着色
- 倍速：`UISpeedButtonGroup` 发射 `speed_selected(index)`，HUD 同步 `GameManager.time_scale`

---

## 文件清单

| 路径 | 变更 |
|------|------|
| `scripts/ui/ui_icon_registry.gd` | 新建，资源 emoji 映射 |
| `scripts/ui/ui_speed_button_group.gd` | 新建 |
| `resources/ui/components/ui_speed_button_group.tscn` | 新建 |
| `scenes/main_menu.tscn` / `scripts/ui/main_menu.gd` | A1 |
| `scripts/ui/hud.gd` / `scenes/ui/hud.tscn` | A2、A3、A5 |
| `resources/ui/components/ui_resource_chip.tscn` | A2 IconGlyph |
| `scripts/ui/build_panel.gd` | A4 |
| `scripts/ui/ui_toast.gd` / `scripts/ui/ui_placement_hint.gd` | A5 |
| `scripts/ui/ui_panel_styles.gd` | `apply_tab_container_style` |
| `tests/test_ui_theme.gd` | 主菜单 Primary/Secondary 断言 |
| `resources/ui/components/ui_action_list_row.tscn` | B1 操作列表行 |
| `resources/ui/components/ui_info_list_row.tscn` | B2 信息列表行 |
| `scripts/ui/market_panel.gd` / `tech_tree_panel.gd` / `milestone_panel.gd` | B3 面板接入 |
| `tests/test_ui_list_row.gd` | B 组件与面板断言 |
| `assets/ui/icons/resources/*.svg` | D1 资源矢量图标 |
| `tests/test_ui_icon_registry.gd` | D 图标资产与接入断言 |

---

## 非目标

- 不改 EventSystem、存档格式、建筑数据
- 不新增 3D 建筑预制体或缩略图资产
- 不在本阶段提交 `assets/models/generated/hy3d/*.zip`
