# 09 - 美术风格指南

## 整体风格定义

### 风格关键词
- **写实风格**: 基于真实世界的视觉表现
- **精致细节**: 建筑和环境的精细刻画
- **自然色彩**: 接近真实世界的色彩搭配
- **现代感**: 符合现代审美趋势

### 参考游戏
- Cities: Skylines (城市天际线)
- SimCity (模拟城市)
- Anno 1800
- Transport Fever 2

### 混元生3D 统一风格锚点

所有建筑 3D 模型必须使用同一套视觉语言，避免混搭违和。生成时以 [`.agents/skills/hy-3d-generation/reference.md`](../.agents/skills/hy-3d-generation/reference.md) 中的**统一风格前缀**开头，并按 `config_id` 查表取主体描述。

**统一前缀关键词**：城市天际线/模拟城市风格、中性日光、米白灰褐暖色基调、清晰体量、写实 PBR、适度细节。

**占地比例**：1×1 = 10m、2×2 = 20m、3×3 = 30m、4×4 = 40m；运行时由 `BuildingVisualFactory` 生成完整 footprint 程序化地台，GLB 主体按 `BuildingArtSpec` 留边缩放并落在地台之上。

**城市可行走面**：道路顶面与建筑地台顶面共用 `UrbanWalkwaySpec`（`URBAN_LIFT` + `PLATFORM_THICKNESS` = `WALKABLE_Y_OFFSET`）；地形基准统一为 `TerrainHeight.get_urban_terrain_y*()`，与道路 `get_road_base_y` 一致，便于日后行人 NavMesh 从室内走到马路无台阶。

**混元生3D 主体**：prompt 要求无独立底座地台、主体直接落地；占格边界由程序化地台负责，不由模型自带底座定义。

全量 85 栋建筑的文生3D 提示词已写入上述 reference，含已接入与待生成状态，供后续批量生成。

---

## 建筑设计规范

### 建筑风格分类

#### 住宅建筑

住宅按 **密度档位** 区分视觉语言。中高密度（公寓、塔楼）才采用现代玻璃与垂直体量；**低密度住宅**走「村落 → 乡镇平房」演进线，与 [`docs/04-buildings-tech.md`](./04-buildings-tech.md) 玩法顺序一致。

##### 低密度住宅（低密住宅）— 视觉规格

**等级顺序（由低到高）**：石砌小屋 → 木质小屋 → 简易住宅。三者均为 **1×1** 占地，通过材质精致度、体量饱满度与檐口高度递进，**禁止**用楼层数跳级。

| 等级 | 建筑 | 楼层 | 檐口高度 | 占地填充 | 风格关键词 | 色彩 |
|------|------|------|----------|----------|------------|------|
| T1 | 石砌小屋 | 单层 | 3.5～4.0m | 55%～65% | 粗糙石墙、茅草/旧瓦、小方窗 | 灰褐石、土黄、深木色 |
| T2 | 木质小屋 | 单层 | 4.0～4.8m | 60%～70% | 原木/木板、木瓦坡顶、可有小门廊 | 暖木、深褐顶、米白窗框 |
| T3 | 简易住宅 | 单层 | 4.5～5.5m | 65%～75% | 砖砌或粉刷平房、对称小窗、整洁朴素 | 米白/浅灰墙、深灰或红褐屋顶 |

**共同约束（混元生3D 与手工建模均须遵守）**：

- 严格 **单层**；禁止两层及以上、阁楼跃层、现代玻璃幕墙、豪华别墅造型。
- 门窗尺寸克制，避免大面积落地窗与三角形高层窗。
- 混元主体 **无独立底座地台**，底面平整即可；占格与可行走高度由运行时 **FootprintPad**（`UrbanWalkwaySpec.PLATFORM_THICKNESS`，与道路同厚）及 `TerrainHeight.get_platform_bottom_y_for_footprint()` 定义，地台顶面 = 道路 walkable 顶面。
- 比例以 **10m × 10m** 格子为基准；代码侧默认按 `BuildingArtSpec` 住宅高度比（约 0.82×边长）缩放，低密三档后续可引入按 `config_id` 的高度覆盖（T1 偏低、T3 略高）。

**简易住宅模型**：T3 待按 [`.agents/skills/hy-3d-generation/reference.md`](../.agents/skills/hy-3d-generation/reference.md) 重新生成单层平房 `simple_house`；在模型就绪前，游戏内使用程序化色块占位。

##### 独栋别墅（高级住宅）

| 属性 | 规格 |
|------|------|
| config_id | `detached_villa` |
| 占地 | 1×1（10m × 10m） |
| 楼层 | 两层现代独栋 |
| 风格 | 现代简约、坡屋顶、白墙米色立面、大面积玻璃窗 |
| 模型 | `res://assets/models/generated/hy3d/city_house_1455825289103556608/city_house_02.glb` |
| 说明 | 自 v0.1 起从「简易住宅」迁移而来，不再用于低密住宅线 |

##### 中高密度与高级住宅（公寓 / 豪宅）

- **风格**: 现代简约 / 都市公寓
- **特点**: 简洁几何、玻璃与阳台、垂直体量
- **色彩**: 白、灰、米色为主
- **细节**: 阳台、窗带、屋顶设备（塔楼）

#### 商业建筑
- **风格**: 现代商业风格
- **特点**: 高大的玻璃幕墙，醒目的店招
- **色彩**: 蓝色、银色、金色
- **细节**: 广告牌、霓虹灯、入口设计

#### 工业建筑
- **风格**: 工业实用风格
- **特点**: 厂房结构，烟囱，管道
- **色彩**: 灰色、铁锈色、深蓝
- **细节**: 机械设备，储料罐，传送带

#### 医疗、教育与市政建筑
- **风格**: 现代公共建筑风格
- **特点**: 医疗强调清洁高效，教育强调开放与秩序，市政强调权威与可识别性
- **色彩**: 医疗以白色、浅蓝、绿色为主；教育以砖红、木色、暖白为主；市政以石材灰、深蓝、金属色为主
- **细节**: 急救入口、操场、旗杆、广场、消防车库、警用标识等

### 建筑尺寸规范

```gdscript
class_name BuildingArtSpec
extends Resource

# 1×1 建筑 (10m × 10m)
const SMALL_SIZE := Vector3(10.0, 10.0, 10.0)

# 2×2 建筑 (20m × 20m)
const MEDIUM_SIZE := Vector3(20.0, 20.0, 20.0)

# 3×3 建筑 (30m × 30m)
const LARGE_SIZE := Vector3(30.0, 30.0, 30.0)

# 4×4 建筑 (40m × 40m)
const HUGE_SIZE := Vector3(40.0, 40.0, 40.0)
```

资源采集类建筑视觉尺度：

| 建筑 | 占地 | 视觉要点 |
|------|------|----------|
| 伐木场 | 2×2 | 圆木堆、锯木棚、集材通道，工业高度偏低 |
| 采石场 | 3×3 | 矿坑、碎石堆、输送线，footprint 内留出作业面 |
| 铁矿场 | 2×2 | 井架/破碎站、料堆，与伐木场同级 |
| 水井 | 1×1 | 井口与小型泵房 |

### 建筑多边形预算

| 建筑类型 | LOD0 (近景) | LOD1 (中景) | LOD2 (远景) |
|---------|-------------|-------------|-------------|
| 小型建筑 | 5,000-10,000 | 2,000-5,000 | 500-1,000 |
| 中型建筑 | 10,000-20,000 | 5,000-10,000 | 1,000-2,000 |
| 大型建筑 | 20,000-40,000 | 10,000-20,000 | 2,000-4,000 |
| 特殊建筑 | 40,000-80,000 | 20,000-40,000 | 4,000-8,000 |

---

## 地形设计规范

### 地形类型

#### 平原
- **颜色**: 浅绿色草地，深褐色土地
- **纹理**: 草地纹理，土地纹理
- **细节**: 小草，野花，小石子

#### 森林
- **颜色**: 深绿色树冠，褐色树干
- **模型**: 多种树木混合
- **密度**: 根据森林密度调整

#### 山地
- **颜色**: 灰色岩石，褐色土壤
- **纹理**: 岩石纹理，土壤纹理
- **高度**: 0-100米高度变化

#### 水域
- **颜色**: 蓝绿色，透明度变化
- **效果**: 水面反射，波纹动画
- **深度**: 浅水区和深水区

### 地形材质

```gdscript
class_name TerrainMaterial
extends Resource

# 基础地形材质
@export var grass_material: BaseMaterial3D  # 草地
@export var dirt_material: BaseMaterial3D   # 泥土
@export var rock_material: BaseMaterial3D   # 岩石
@export var sand_material: BaseMaterial3D   # 沙地
@export var water_material: BaseMaterial3D  # 水面

# 混合材质
@export var grass_to_dirt: ShaderMaterial
@export var grass_to_rock: ShaderMaterial
@export var dirt_to_rock: ShaderMaterial
```

---

## 角色设计规范

### 市民设计

- **风格**: 简约写实风格
- **比例**: 7-8头身比例
- **服装**: 现代休闲服装
- **颜色**: 中性色调，避免过于鲜艳

### 角色类型

```gdscript
enum CitizenType {
	WORKER,    # 工人
	RESIDENT,  # 居民
	MERCHANT,  # 商人
	OFFICIAL,  # 官员
	TOURIST    # 游客
}
```

### 角色动画

| 动画类型 | 描述 | 时长 |
|---------|------|------|
| Idle | 站立待机 | 循环 |
| Walk | 行走 | 循环 |
| Work | 工作 | 2-3秒 |
| Celebrate | 庆祝 | 1-2秒 |
| Idle_Sit | 坐下休息 | 循环 |

---

## UI视觉规范

### 色彩系统

```gdscript
class_name UIColorPalette
extends Resource

# 主色调
@export var primary_blue := Color(0.2, 0.5, 0.8)      # #3380CC
@export var primary_green := Color(0.3, 0.7, 0.4)     # #4DB366
@export var primary_gold := Color(0.9, 0.75, 0.2)     # #E6BF33

# 辅助色
@export var secondary_red := Color(0.9, 0.3, 0.3)     # #E64D4D
@export var secondary_orange := Color(0.95, 0.6, 0.2) # #F29933
@export var secondary_purple := Color(0.6, 0.3, 0.8)  # #994DCC

# 中性色
@export var neutral_white := Color(0.95, 0.95, 0.95)  # #F2F2F2
@export var neutral_gray := Color(0.6, 0.6, 0.6)      # #999999
@export var neutral_dark := Color(0.2, 0.2, 0.2)      # #333333

# 背景色
@export var background_light := Color(0.95, 0.95, 0.95, 0.9)
@export var background_dark := Color(0.15, 0.15, 0.15, 0.95)
```

### 字体规范

```gdscript
class_name UIFontSpec
extends Resource

# 标题字体
@export var title_font: Font        # 衬线字体，用于标题
@export var title_large: int = 36   # 大标题
@export var title_medium: int = 28  # 中标题
@export var title_small: int = 22   # 小标题

# 正文字体
@export var body_font: Font         # 无衬线字体，用于正文
@export var body_large: int = 18    # 大正文
@export var body_medium: int = 16   # 中正文
@export var body_small: int = 14    # 小正文

# 数字字体
@export var number_font: Font       # 等宽字体，用于数字
```

### 按钮样式

```gdscript
class_name UIButtonStyle
extends Resource

# 主要按钮
@export var primary_normal := Color(0.2, 0.5, 0.8)
@export var primary_hover := Color(0.3, 0.6, 0.9)
@export var primary_pressed := Color(0.1, 0.4, 0.7)
@export var primary_disabled := Color(0.5, 0.5, 0.5)

# 次要按钮
@export var secondary_normal := Color(0.9, 0.75, 0.2)
@export var secondary_hover := Color(0.95, 0.8, 0.3)
@export var secondary_pressed := Color(0.85, 0.7, 0.15)

# 危险按钮
@export var danger_normal := Color(0.9, 0.3, 0.3)
@export var danger_hover := Color(0.95, 0.4, 0.4)
@export var danger_pressed := Color(0.85, 0.2, 0.2)

# 圆角（须与 UITokens.RADIUS_BUTTON 一致）
@export var corner_radius: float = 8.0

# 阴影
@export var shadow_color := Color(0.0, 0.0, 0.0, 0.3)
@export var shadow_offset := Vector2(2.0, -2.0)
```

> **落地说明：** 游玩界面 HUD 与模态框的实际实现见 `scripts/ui/ui_color_palette.gd`、`scripts/ui/ui_tokens.gd`、`scripts/ui/ui_icon_button.gd`、`scripts/ui/ui_close_button.gd`、`scripts/ui/ui_confirm_modal.gd`、`scripts/ui/ui_modal_frame.gd`；详细交付规格见 `docs/superpowers/specs/2026-06-10-ui-icon-button-unification-design.md`。

### 圆角与尺寸令牌

所有 UI 圆角与图标按钮尺寸**必须**引用 `UITokens`，禁止在单个组件中硬编码不同数值。

| Token | 值 | 用途 |
|-------|-----|------|
| `RADIUS_BUTTON` | 8px | 文字按钮、图标按钮、建造卡片 |
| `RADIUS_PANEL` | 12px | 玻璃面板、模态框、侧栏卡片 |
| `RADIUS_PILL` | 20px | HUD 顶栏胶囊（城市状态、资源、时间） |
| `RADIUS_PROGRESS` | 4px | 进度条轨道与填充 |
| `ICON_BUTTON_SIZE` | 44px | 默认图标按钮边长（正方形） |
| `ICON_BUTTON_SIZE_COMPACT` | 40px | 移动端 / 窄屏紧凑模式 |
| `CLOSE_BUTTON_HIT_SIZE` | 40px | 关闭按钮点击区 / 悬停高亮圆直径 |
| `CLOSE_BUTTON_ICON_SIZE` | 18px | 关闭按钮 ✕ 字号 |
| `ICON_FONT_SIZE` | 20px | 普通图标字符字号 |

```gdscript
class_name UITokens
extends RefCounted

const RADIUS_BUTTON := 8
const RADIUS_PANEL := 12
const RADIUS_PILL := 20
const RADIUS_PROGRESS := 4
const ICON_BUTTON_SIZE := 44
const ICON_BUTTON_SIZE_COMPACT := 40
const CLOSE_BUTTON_HIT_SIZE := 40
const CLOSE_BUTTON_ICON_SIZE := 18
const ICON_FONT_SIZE := 20
```

### 图标按钮（UIIconButton）

HUD 工具栏、顶栏功能入口等交互使用圆角正方形图标按钮，预制体：`resources/ui/components/ui_icon_button.tscn`。

**形态要求：**

- 宽高相等，圆角 = `RADIUS_BUTTON`（8px）
- 默认 44×44；紧凑模式 40×40
- 图标居中，字号 `ICON_FONT_SIZE`
- 悬停 / 按下时显示**浅色半透明正圆**高亮（无实心底色）
- 功能说明通过 **tooltip** 展示，不在按钮下方堆文字标签

**变体：**

| 变体 | 背景 / 高亮 | 图标色 | 用途 |
|------|-------------|--------|------|
| `DEFAULT` | 默认透明，悬停浅色圆 | 主文字色 | 顶栏市场/科技/里程碑、推土机、菜单 |
| `SELECTED` | 悬停浅色圆 + 金色描边 | 金色 | 底栏当前建造分类 |
| `CLOSE` | 默认透明，悬停浅色圆 | 次要文字色，悬停提亮 | **所有关闭按钮**（见下节） |
| `DANGER` | 危险红实心圆 | 白色 | 仅用于需要红色强调的破坏性图标（非关闭） |

### 关闭按钮（UICloseButton）

所有面板 Header、Banner dismiss 等**关闭**操作必须使用独立组件，预制体：`resources/ui/components/ui_close_button.tscn`（继承 `UIIconButton`）。

**形态要求：**

- **仅显示 `✕` 图标**，禁止红色圆形底或危险红填充
- 点击区 = 悬停高亮圆 = `CLOSE_BUTTON_HIT_SIZE`（40×40）
- 图标字号 `CLOSE_BUTTON_ICON_SIZE`（18px）
- 悬停 / 按下：与其他图标按钮相同的浅色半透明正圆高亮
- 不得使用「关闭」文字按钮或裸 `X` 文字

```gdscript
class_name UICloseButton
extends UIIconButton

# 运行时自动 configure_as_close()；也可在 UIModalFrame 中再次调用以兜底
```

`UIModalFrame._wire_modal_chrome()` 会对 `%CloseButton` 调用 `configure_as_close()`，与场景内 `UICloseButton` 行为一致。

### 确认模态框（UIConfirmModal）

拆除、返回主菜单、覆盖存档、推土机批量拆除等确认流程**不再使用**引擎原生 `ConfirmationDialog`，统一改用与系统菜单同类的 `UIConfirmModal`（继承 `UIModalFrame`）：

- 全屏毛玻璃遮罩 + 居中玻璃面板（单层，无内嵌深色圆角窗）
- 布局：横向宽面板 — 标题 → 正文 → 底部并排「取消 / 确认」
- 系统菜单为竖向长面板；确认模态为横向宽面板（约 560×240）
- 破坏性操作（拆除、覆盖存档）确认钮使用危险红；取消为次要灰钮
- 按钮尺寸与建筑详情面板操作钮一致：`120×40`，居中排列，不撑满容器宽度

预制体：`resources/ui/components/ui_confirm_modal.tscn`

```gdscript
confirm_modal.open_confirm(
	"确认拆除",
	"拆除 xxx 将返还部分建造资源，是否继续？",
	"拆除",
	"取消",
	true  # destructive_ok
)
confirm_modal.confirmed.connect(_on_confirmed)
```

需要动态创建时可用 `UIConfirmDialog.create(parent, "MyConfirmModal")`。

```gdscript
class_name UIIconButton
extends Button

enum ButtonVariant { DEFAULT, DANGER, SELECTED, CLOSE }

func configure_as_close(tooltip: String = "关闭") -> void
```

### HUD 图标按钮布局

| 区域 | 组件 | 说明 |
|------|------|------|
| 顶栏右侧 | `UIIconButton` ×3 | 本地市场 🛒、科技树 🔬、城市里程碑 🏆 |
| 底栏分类 | `UIToolButton` ×14 | 仅 emoji 图标 + tooltip；选中态金色底边 |
| 底栏右侧 | `UIIconButton` ×2 | 推土机 🚜、系统菜单 ☰ |
| 模态 Header | `UICloseButton` | 与市场/建造/设置等所有面板一致 |
| 生产 Banner | `UICloseButton` | dismiss 与面板关闭同规格 |

底栏建造分类按钮继承 `UIIconButton`（`UIToolButton`），分类 emoji 映射维护于 `scripts/ui/ui_tool_button.gd` 的 `CATEGORY_ICONS`。

**主菜单**仍使用带文案的 Primary / Secondary 文字按钮，不适用图标按钮规范。

---

## 特效设计

### 建筑特效

```gdscript
class_name BuildingEffects
extends Resource

# 建造动画
@export var build_particles: GPUParticles3D      # 建造粒子
@export var build_scale_curve: Curve             # 建造缩放曲线

# 升级特效
@export var upgrade_particles: GPUParticles3D    # 升级粒子
@export var upgrade_glow_material: ShaderMaterial # 升级发光材质

# 生产特效
@export var smoke_particles: GPUParticles3D      # 烟囱烟雾
@export var spark_particles: GPUParticles3D      # 火花特效

# 拆除特效
@export var demolish_particles: GPUParticles3D   # 拆除灰尘
@export var demolish_animation: Animation        # 拆除动画
```

### 环境特效

```gdscript
class_name EnvironmentEffects
extends Resource

# 天气效果
@export var rain_particles: GPUParticles3D
@export var snow_particles: GPUParticles3D
@export var fog_environment: Environment

# 时间效果
@export var sun_light: DirectionalLight3D
@export var sky_material: ProceduralSkyMaterial
@export var day_night_gradient: Gradient

# 季节效果
@export var spring_grass: BaseMaterial3D
@export var summer_grass: BaseMaterial3D
@export var autumn_grass: BaseMaterial3D
@export var winter_grass: BaseMaterial3D
```

### UI特效

```gdscript
class_name UIEffects
extends Resource

# 资源变化特效
@export var resource_gain_effect: PackedScene     # 资源增加
@export var resource_loss_effect: PackedScene     # 资源减少

# 成就特效
@export var achievement_effect: PackedScene       # 成就达成
@export var level_up_effect: PackedScene          # 升级特效

# 交易特效
@export var trade_complete_effect: PackedScene    # 交易完成
@export var coin_effect: PackedScene              # 金币特效
```

---

## 光照与渲染

### 光照设置

```gdscript
class_name LightingSettings
extends Resource

# 主光源（太阳）
@export var sun_light: DirectionalLight3D
@export var sun_color := Color(1.0, 0.95, 0.8)
@export var sun_intensity: float = 1.2
@export var sun_rotation := Vector3(50.0, -30.0, 0.0)

# 环境光
@export var ambient_color := Color(0.4, 0.45, 0.5)
@export var ambient_intensity: float = 0.6

# 反射探针
@export var global_probe: ReflectionProbe
@export var local_probes: Array[ReflectionProbe] = []

# 后处理与环境
@export var world_environment: WorldEnvironment
```

### 渲染管线设置

```gdscript
class_name RenderPipelineSettings
extends Resource

# 使用 Godot GL Compatibility 渲染器
@export var renderer_name: String = "GL Compatibility"

# 阴影设置
@export var shadow_atlas_size: int = 2048
@export var shadow_distance: float = 200.0
@export var shadow_cascade_count: int = 4

# 抗锯齿
@export var msaa_3d: Viewport.MSAA = Viewport.MSAA_4X

# 后处理
@export var enable_bloom: bool = true
@export var enable_ssao: bool = true
@export var enable_color_adjustment: bool = true
```

---

## 音频设计

完整资产清单与生成进度见 [`docs/audio-asset-inventory.md`](audio-asset-inventory.md)。

### 音乐

```gdscript
class_name MusicManager
extends Node

@export var audio_player: AudioStreamPlayer
@export var main_menu_theme: AudioStream
@export var gameplay_theme: AudioStream
@export var night_theme: AudioStream
@export var celebration_theme: AudioStream

func play_theme(state: Constants.GameState) -> void:
	match state:
		Constants.GameState.MAIN_MENU:
			_play_music(main_menu_theme)
		Constants.GameState.PLAYING:
			_play_music(gameplay_theme)

func _play_music(stream: AudioStream) -> void:
	if audio_player.stream == stream and audio_player.playing:
		return
	audio_player.stream = stream
	audio_player.play()
```

### 音效

```gdscript
class_name SoundEffects
extends Resource

# 建筑音效
@export var build_sound: AudioStream
@export var upgrade_sound: AudioStream
@export var demolish_sound: AudioStream

# UI音效
@export var button_click: AudioStream
@export var button_hover: AudioStream
@export var menu_open: AudioStream
@export var menu_close: AudioStream

# 环境音效
@export var ambient_sounds: Array[AudioStream] = []
@export var traffic_sound: AudioStream
@export var nature_sound: AudioStream

# 资源音效
@export var collect_sound: AudioStream
@export var trade_sound: AudioStream
@export var coin_sound: AudioStream
```

---

## 资产制作流程

### 建筑制作流程

```
概念设计 → 3D建模 → UV展开 → 材质制作 → 灯光烘焙 → LOD制作 → 导入Godot
```

### 资产命名规范

```
[类型]_[名称]_[变体]_[LOD级别]

示例:
bld_residential_house_01_lod0.fbx
bld_commercial_shop_02_lod1.fbx
bld_industrial_factory_03_lod2.fbx
env_tree_pine_01.fbx
env_rock_large_01.fbx
```

### 材质命名规范

```
[类型]_[名称]_[属性]

示例:
mat_bld_house_wall
mat_bld_house_roof
mat_env_grass
mat_env_rock
mat_ui_button_primary
```

---

## 性能优化建议

### 纹理优化

| 资产类型 | 建议分辨率 | 格式 |
|---------|-----------|------|
| 建筑贴图 | 1024×1024 | DXT5/BC7 |
| 地形贴图 | 512×512 | DXT1/BC1 |
| UI图标 | 256×256 | RGBA32 |
| 特效贴图 | 256×256 | RGBA32 |

### 模型优化

- 使用合理的多边形数量
- 制作3级LOD
- 合并相同材质的网格
- 使用 MultiMeshInstance3D / GPU 实例化

### 渲染优化

- 使用遮挡剔除
- 合理设置阴影距离
- 使用光照探针
- 控制实时光源数量
