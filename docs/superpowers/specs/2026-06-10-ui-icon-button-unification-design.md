# UI 图标按钮与圆角统一规格

## 背景

Phase UI-0 ~ UI-4 已建立 Theme 与 HUD 框架，但关闭按钮、底栏分类、顶栏功能入口仍混用纯文字 Button 与不一致的圆角（8 / 10 / 12 / 20 混用）。本轮在**不改变布局测试锚点与事件流**前提下，统一图标按钮形态与圆角令牌。

## 目标

1. 新增 `UIIconButton` 圆角正方形组件，供 HUD、面板、Banner 复用。
2. 所有关闭操作统一为红色 `✕` 图标按钮（`ButtonVariant.DANGER`）。
3. 底栏 14 个建造分类 + 推土机 + 菜单均为图标按钮（tooltip 承载说明）。
4. 顶栏市场 / 科技 / 里程碑改为与底栏一致的 44×44 圆角正方形。
5. 圆角通过 `UITokens` 集中管理，消除零散魔法数字。

## 非目标

- 不替换主菜单 Primary/Secondary 文字按钮。
- 不更换 Unicode 占位图标为 PNG 资产（后续素材阶段再补）。
- 不改变 `tests/test_ui_panel_layout.gd` 锚点与右侧面板宽度断言。

## 设计令牌（`scripts/ui/ui_tokens.gd`）

| Token | 值 | 用途 |
|-------|-----|------|
| `RADIUS_BUTTON` | 8 | 按钮、图标按钮、建造卡片 |
| `RADIUS_PANEL` | 12 | 玻璃面板、模态、调试图例 |
| `RADIUS_PILL` | 20 | HUD 顶栏胶囊 |
| `RADIUS_PROGRESS` | 4 | 进度条 |
| `ICON_BUTTON_SIZE` | 44 | 默认图标按钮边长 |
| `ICON_BUTTON_SIZE_COMPACT` | 40 | 移动端紧凑模式 |
| `ICON_FONT_SIZE` | 20 | 图标字符字号 |

## 组件

### `UIIconButton`（`resources/ui/components/ui_icon_button.tscn`）

| 变体 | 背景 | 用途 |
|------|------|------|
| `DEFAULT` | 深灰半透明 | 顶栏入口、推土机、菜单 |
| `DANGER` | 红色 | 所有关闭 / 横幅 dismiss |
| `SELECTED` | 提亮 + 金色底边 | 底栏当前建造分类 |

API：

- `configure(icon_text, tooltip)` — 普通图标按钮
- `configure_as_close(tooltip)` — 红色关闭按钮
- `set_compact_mode(enabled)` — 44 → 40px

### `UIToolButton`（继承 `UIIconButton`）

- 保留 `category_id`、`setup()`、`set_selected()` 以兼容 `hud.gd` / `build_panel.gd`。
- 移除图标下文字标签；分类名通过 tooltip 展示。
- `CATEGORY_ICONS` 字典提供 14 类 Unicode 占位图标。

## 界面变更

| 区域 | 变更 |
|------|------|
| 模态面板 Header | `CloseButton` → `UIIconButton` danger |
| 建造面板 / 建筑详情 | 同上 |
| 存档槽面板 | 同上 |
| 生产 Banner | `DismissButton` → danger 图标按钮 |
| HUD 顶栏 | 市场 🛒、科技 🔬、里程碑 🏆 → `UIIconButton` |
| HUD 底栏 | 分类 `UIToolButton` 仅图标；推土机 🚜、菜单 ☰ → `UIIconButton` |
| 底栏高度 | 82 → 64px（桌面），建造面板 `offset_bottom` 同步 -74 |

## 模态框约定

`UIModalFrame._wire_modal_chrome()` 对 `%CloseButton` 调用 `configure_as_close()`，确保运行时仍为红色关闭样式。

## 测试

| 测试 | 内容 |
|------|------|
| `tests/test_ui_icon_button.gd` | 令牌、正方形、danger 关闭、分类 tooltip、HUD 挂载 |
| 保留 | `test_ui_panel_layout`、`test_ui_modal_frame`、`test_ui_adapter` |

## 成功标准

- 所有面板 `%CloseButton` 为 44×44 红色 `✕`。
- HUD 顶底栏功能入口无纯文字工具按钮。
- 按钮圆角均为 8px，面板 12px，胶囊 20px。
- 布局与模态相关测试全绿。
