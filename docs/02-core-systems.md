# 02 - 核心系统设计

## 网格系统

### 概述
网格系统是整个游戏的基础，所有建筑都放置在网格上。采用正方形网格（Square Grid）设计，提供直观的建造体验。

### 网格规格

| 参数 | 值 | 说明 |
|------|-----|------|
| 网格单元大小 | 10m × 10m | 每个格子的实际尺寸 |
| 初始地图大小 | 100 × 100 | 10,000 个格子 |
| 最大地图大小 | 500 × 500 | 250,000 个格子，通过扩展解锁 |
| 高度层级 | 3层 | 地下/地面/空中 |

当前实现中，网格边长会被限制在 1 到 500 之间。新游戏始终使用 100×100 初始地图；读取存档或调试接口传入超出范围的尺寸时，系统会自动夹紧到合法范围，避免意外创建过大的网格。

### 地图系统

地图系统应在 Phase 2 前半引入底层架构，先服务生产链、资源采集、水利和电力系统，不急于在玩家侧开放完整的多地图选择界面。当前 Phase 1 的地形生成只解决“单张可复现随机地形”，后续地图系统需要把地表地形、河流走向、山体分布、地下水和矿产分布统一纳入地图定义。

#### 地图定义

```gdscript
class_name MapDefinition
extends Resource

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var size: Vector2i = Vector2i(100, 100)
@export var default_seed: int = 0
@export var terrain_profile: Dictionary = {}
@export var surface_water_profile: Dictionary = {}
@export var underground_resource_profile: Dictionary = {}
@export var difficulty_tags: Array[StringName] = []
@export var recommended_playstyles: Array[StringName] = []
```

地图定义负责描述“这是一张什么地图”，而存档负责记录“玩家在这张地图上改动了什么”。新游戏应保存 `map_id`、`seed`、地图尺寸和必要的地块覆盖数据；读取存档时先按地图定义和 seed 重建基础地形，再叠加道路、建筑、污染、已开采资源等玩家改动。

#### 地图分层

1. **地表层**
   - 描述平原、森林、农田、山地、水域、河流等可见地貌。
   - 直接影响建筑可建造性、建筑尺寸上限、道路绕行成本和地形加成。
   - 河流应作为连续地貌生成，优先用于取水、排污、渔业、水电和景观价值，而不是简单的随机水域斑块。

2. **地下资源层**
   - 描述地下水、铁矿、煤矿、铜矿、硅、稀有金属、地热等不可直接从地表枚举表达的资源。
   - 资源采集建筑通过资源层判断可建造区域、储量、采集效率和枯竭状态。
   - 地下资源不应被普通道路或住宅直接覆盖规则破坏，但采矿、钻井、地热等建筑会消耗或标记对应资源。

3. **派生玩法层**
   - 由地表层和地下资源层推导出适合建造提示、资源热力图、难度标签和推荐发展方向。
   - 例如“河网密集”“矿产丰富”“平原稀少”“地下水贫乏”等标签，用于后期地图选择界面和新手引导。

#### 引入原则

- Phase 2 前半先引入 `MapDefinition`、地图 seed、地表/地下资源层和存档格式，为生产链与资源建筑提供稳定接口。
- Phase 2 中后段让地图影响生产效率和资源采集，例如矿场依赖矿脉，水井依赖地下水，水电站依赖河流落差。
- Phase 4/5 再开放玩家可见的地图选择、地图预览、难度标签和推荐玩法，避免在经济系统尚未稳定时过早制作大量地图内容。
- Phase 6 将新地图作为持续运营内容，配合新生产链、剧情任务、活动和挑战规则持续扩展。

### 地块类型

```gdscript
enum TileType {
	EMPTY,      # 空地
	PLAIN,      # 平原
	FOREST,     # 森林
	MOUNTAIN,   # 山地
	WATER,      # 水域
	DESERT,     # 沙漠
	FARMLAND,   # 农田
	ROAD,       # 道路
	BUILDING    # 已有建筑
}
```

### 地形属性

```gdscript
class TileProperties:
	var build_speed: float = 1.0      # 建造速度加成 (0.5 - 2.0)
	var resource_bonus: float = 1.0   # 资源产出加成
	var can_build: bool = true        # 是否可建造
	var max_building_size: int = 1    # 最大建筑占用格子数
	var movement_cost: float = 1.0    # 移动消耗
```

### 道路与市政网络

道路是城市的基础生命线，不只是交通地块。除道路、管线、电力设施、水利设施、污水设施和少数特殊设施外，所有建筑必须至少有一条边与道路相邻，才能被放置和运营。道路默认内置净水管道与污水管道，不再要求玩家单独铺设普通水管；独立管线仅作为后期跨地形、地下化或高容量升级使用。

#### 道路等级

道路等级主要按车道数量和通行能力划分，参考《都市：天际线 2》的城市道路层级：

| 等级 | 示例 | 车道 | 主要用途 | 解锁 |
|------|------|------|----------|------|
| 小型道路 | 土路、双向二车道 | 1-2 | 初期街区、低密住宅 | 初始 |
| 中型道路 | 四车道道路 | 4 | 商业街、工业区主路 | 城市等级3 |
| 大型道路 | 六车道道路、带中央隔离道路 | 6 | 高流量主干道、区间连接 | 城市等级6 |
| 快速路 | 高速/快速路 | 4-8 | 远距离交通，不直接服务普通建筑 | 城市等级8 |
| 特殊道路 | 步行街、服务道路、单行道 | 1-4 | 专门化交通组织 | 科技解锁 |

#### 道路连接规则

1. **建筑临路**
   - 建筑占地范围的任意一条边必须与可服务道路相邻。
   - 快速路默认不提供临街服务，必须通过匝道或服务道路连接。
   - 资源采集建筑仍需满足地形要求，但也必须连接道路网络后才能运营。

2. **网络连通**
   - 道路形成连续网络，系统按连通分量计算服务范围。
   - 每个道路网络至少连接一个发电设施，才能向该网络内建筑供电。
   - 每个道路网络至少连接一个取水/净水设施，才能向该网络内建筑供水。
   - 污水排放、污水处理和垃圾处理设施用于消纳建筑副产物，但副产物不会在产生瞬间直接阻断生产。

3. **容量约束**
   - 道路等级决定交通容量、管线基础容量和可承载服务建筑密度。
   - 当用电、用水、污水或垃圾负荷超过网络容量时，建筑效率下降，并在严重超载或超过处理阈值时暂停生产。
   - 高等级道路提供更高管线容量，但维护成本和建造成本更高。

#### 市政网络状态

```gdscript
class_name UtilityNetworkState
extends RefCounted

var road_component_id: int = -1
var has_power_source: bool = false
var has_water_source: bool = false
var has_sewage_sink: bool = false
var power_capacity: float = 0.0
var power_demand: float = 0.0
var water_capacity: float = 0.0
var water_demand: float = 0.0
var sewage_capacity: float = 0.0
var sewage_load: float = 0.0
```

---

### 网格坐标系统

```gdscript
class_name GridPosition
extends RefCounted

const CELL_SIZE := 10.0

var x: int
var y: int

func _init(p_x: int = 0, p_y: int = 0) -> void:
	x = p_x
	y = p_y

# 世界坐标转换
func to_world_position() -> Vector3:
	return Vector3(x * CELL_SIZE, 0.0, y * CELL_SIZE)

# 从世界坐标转换
static func from_world_position(world_pos: Vector3) -> GridPosition:
	return GridPosition.new(
		floori(world_pos.x / CELL_SIZE),
		floori(world_pos.z / CELL_SIZE)
	)
```

---

## 建造系统

### 建筑分类来源

建筑一级分类、二级分类、具体建筑清单和解锁口径统一维护在 `docs/04-buildings-tech.md`。本文件只描述建造系统如何消费这些分类：建造对话框按一级分类组织入口，二级分类由建筑数据声明并用于筛选建筑卡片，未解锁建筑在所属分类中灰显展示主要阻塞条件。

代码中的 `Constants.BuildingCategory` 必须与 `docs/04-buildings-tech.md` 的一级分类保持一致；新增或改名建筑类型时，只更新 `docs/04-buildings-tech.md` 与对应 `resources/buildings/*.tres`，不要在本文件重复维护清单。

### 建造对话框分类规则

1. **一级分类稳定**
   - 一级分类不随存档进度增删，未开放分类可显示锁定入口，提示城市等级或前置科技。
   - 当前 Phase 1 可以先实现核心分类：道路、住宅、商业、工业、农业、水利、电力、教育、医疗、市政。

2. **二级分类可扩展**
   - 二级分类由建筑数据声明，用于同一系统内的细分标签。
   - 电力、水利、交通这类后期内容较多的系统必须使用二级分类，避免所有建筑堆在同一个列表里。

3. **锁定信息前置展示**
   - 未解锁建筑在对应分类内灰显，显示“城市等级”“科技”“任务”中最主要的一条要求。
   - 未解锁建筑可以隐藏详细数值，但必须显示名称、类型和解锁方向，帮助玩家规划发展路线。

### 建筑尺寸

```gdscript
enum BuildingSize {
	SMALL,    # 1×1 格子
	MEDIUM,   # 2×2 格子
	LARGE,    # 3×3 格子
	HUGE      # 4×4 或更大
}
```

基础资源采集默认尺寸（Phase 2）：

| 建筑 | 尺寸 | 说明 |
|------|------|------|
| 伐木场 | 2×2 (`MEDIUM`) | 堆场与设备区 |
| 采石场 | 3×3 (`LARGE`) | 露天矿坑 |
| 铁矿场 | 2×2 (`MEDIUM`) | 地表采矿 |
| 水井 | 1×1 (`SMALL`) | 小型取水点 |
| 石砌小屋 | 1×1 (`SMALL`) | 低密住宅 T1，对照基准 |

### 建筑数据结构

```gdscript
class_name BuildingData
extends Resource

@export var id: StringName
@export var building_name: String
@export_multiline var description: String
@export var category: Constants.BuildingCategory
@export var subcategory: StringName = &""
@export var size: Constants.BuildingSize
var position: GridPosition = GridPosition.new()

# 建造需求
@export var build_cost: Dictionary = {}
@export var build_time: float = 0.0

# 解锁条件
@export var required_city_level: int = 1
@export var required_technologies: Array[StringName] = []

# 运营属性
@export var max_workers: int = 0
var current_workers: int = 0
var efficiency: float = 1.0

# 资源相关
@export var input_resources: Dictionary = {}   # 消耗
@export var output_resources: Dictionary = {}  # 产出

# 等级系统
var level: int = 1
@export var max_level: int = 1
@export var upgrade_cost: Dictionary = {}
```

### 建造流程

```
选择建筑类型 → 选择位置 → 检查条件 → 确认建造 → 等待完成
	 ↓              ↓          ↓          ↓          ↓
   UI选择        网格检测    资源检查    扣除资源    建筑激活
```

### 放置规则

1. **基础规则**
   - 目标地块必须为空或可替换
   - 建筑不能重叠
   - 必须在可建造区域内

2. **地形限制**
   - 某些建筑只能建在特定地形上
   - 水域需要特殊建筑（码头等）
   - 山地需要额外建造成本

3. **道路限制**
   - 普通建筑必须贴道路建造，至少一条边与道路相邻
   - 道路、水电污设施和少数特殊建筑可作为网络节点，不受普通临路限制
   - 建筑可建造后再根据自身类型判断运营条件：基础资源采集设施不要求供水供电，制造类设施需要水电，污水/垃圾只在累计负荷超过阈值时影响生产

4. **相邻效果**
   - 某些建筑有相邻加成/惩罚
   - 工业区远离住宅区有负面影响
   - 医疗、教育、市政、公园等服务建筑有覆盖范围

### 建筑升级

```gdscript
class_name UpgradeSystem
extends RefCounted

func can_upgrade(building: BuildingData) -> bool:
	return (
		building.level < building.max_level
		and _has_enough_resources(building.upgrade_cost)
		and _meets_requirements(building)
	)

func upgrade(building: BuildingData) -> void:
	building.level += 1
	_update_building_stats(building)
	_apply_upgrade_effects(building)

func _has_enough_resources(cost: Dictionary) -> bool:
	return ResourceManager.has_resources(cost)

func _meets_requirements(building: BuildingData) -> bool:
	return true

func _update_building_stats(building: BuildingData) -> void:
	pass

func _apply_upgrade_effects(building: BuildingData) -> void:
	pass
```

---

## 城市等级与里程碑系统

> **文档状态：已实现 v1.0（2026-06）**  
> 代码与 `resources/buildings/*.tres` 已按本节 **20 级里程碑** 落地；旧 12 级存档/发展度通过 `CityLevelManager` 迁移函数兼容。

### 设计目标

1. **量级对齐竞品终局**：《都市：天际线 2》共 **20 个里程碑**，终局「巨型都市圈（Megalopolis）」在完整运营的城市中通常对应 **数十万至上百万** 居民；本作终局「超级都市」目标定为 **≥ 100 万人口**。
2. **双轨晋升（保留现有方向）**：
   - **人口门槛**：参考《模拟城市 / 天际线 1》里程碑的人口节奏（早期数百、中期数万、后期数十万），按本作地图可扩展至 500×500 网格做量级放大。
   - **发展度（XP）**：参考《天际线 2》扩展点思路——主动（道路、服务建筑、地标）+ 被动（人口、幸福度/运营健康、每日结算）双线积累；**同时满足**人口与发展度才晋升。
3. **解锁节奏**：20 级 × 5 大阶段 × 每阶段 4 小里程碑，与 CS2 结构一致，便于玩家建立「村庄 → 小镇 → 城市 → 大都会 → 超级都市」的心智模型。
4. **与建筑/科技联动**：`required_city_level` 与里程碑等级一一对应；现有 12 级建筑门槛将 **线性拉伸并重映射到 20 级**（见下文迁移表），避免终局建筑在 Lv.12 就全部解锁。

### 竞品对照（摘要）

| 作品 | 里程碑数量 | 人口角色 | 终局人口量级（典型存档） |
|------|-----------|----------|--------------------------|
| 天际线 1 | 13 | **人口达标**即晋升（地图平整度修正门槛） | 约 2 万～9 万（Megalopolis，因地图而异） |
| 天际线 2 | 20 | 人口主要贡献 **被动 XP**，晋升看 **扩展点 XP** | 完整城市通常 **10 万～100 万+** |
| 本作（现原型） | 12 | 人口 + 发展度双门槛 | 最高门槛仅 **1,000**（过低） |
| **本作（目标）** | **20** | 人口 + 发展度双门槛 | 终局 **≥ 100 万** |

天际线 1 典型最低人口线（平地图参考）：120 → 240 → 360 → 650 → 1,200 → 1,800 → 2,600 → 4,000 → 5,000 → 8,000 → 11,000 → 16,000 → 20,000。

天际线 2 里程碑命名（20 级）：Tiny Village → … → Megalopolis；被动 XP 每 1.5 游戏小时结算一次，主动 XP 来自道路与服务建设。

### 五阶段二十里程碑（目标表）

**阶段（Tier）**：村庄 → 小镇 → 城市 → 大都会 → 超级都市（各 4 级）

| Lv | 里程碑名称 | 阶段 | 人口 ≥ | 发展度 ≥ | 金币奖励（参考） | 主要解锁方向（示例） |
|----|-----------|------|--------|----------|------------------|---------------------|
| 1 | 微型村落 | 村庄 | 0 | 0 | — | 土路、基础住宅、采集农业 |
| 2 | 小村庄 | 村庄 | 200 | 400 | 5,000 | 诊所、小学、污水排放、铁矿 |
| 3 | 村庄 | 村庄 | 500 | 900 | 10,000 | 警察消防、仓库、木材加工 |
| 4 | 大村庄 | 村庄 | 1,000 | 1,600 | 15,000 | 风力发电、公交站、牧场渔场 |
| 5 | 小镇 | 小镇 | 2,000 | 2,800 | 25,000 | 燃气发电、净水厂、食品市场 |
| 6 | 兴起小镇 | 小镇 | 3,500 | 4,500 | 35,000 | 研究所、钢铁厂、石板路 |
| 7 | 繁忙小镇 | 小镇 | 5,500 | 7,000 | 50,000 | 警察局、消防局、客运铁路 |
| 8 | 大镇 | 小镇 | 8,000 | 10,500 | 70,000 | 医院前置、六车道、物流中心 |
| 9 | 繁荣小镇 | 小镇 | 12,000 | 15,000 | 90,000 | 太阳能、家具厂、中学 |
| 10 | 小城市 | 城市 | 18,000 | 22,000 | 120,000 | 公寓楼、化工厂、港口前置 |
| 11 | 城市 | 城市 | 26,000 | 32,000 | 160,000 | 大学前置、机场前置、汽车厂 |
| 12 | 大城市 | 城市 | 38,000 | 48,000 | 220,000 | 芯片厂、地热、货运铁路 |
| 13 | 特大城 | 城市 | 55,000 | 70,000 | 300,000 | 高级污水、地下电缆、体育馆 |
| 14 | 巨大城市 | 城市 | 80,000 | 105,000 | 400,000 | 核电站前置、全球交易所前置 |
| 15 | 都会 | 大都会 | 120,000 | 160,000 | 550,000 | 快速路、地标建筑、高密度商业 |
| 16 | 繁荣都会 | 大都会 | 180,000 | 240,000 | 750,000 | 综合枢纽、高级市政 |
| 17 | 兴盛都会 | 大都会 | 270,000 | 360,000 | 1,000,000 | 飞机制造前置、纪念建筑 |
| 18 | 广袤都会 | 大都会 | 400,000 | 520,000 | 1,300,000 | 超大规模物流、政策槽位扩展 |
| 19 | 巨型都会 | 大都会 | 600,000 | 800,000 | 1,800,000 | 顶级地标、跨区贸易加成 |
| 20 | **超级都市** | 超级都市 | **1,000,000** | **1,200,000** | **2,500,000** | 终局内容：巨型都市圈、最高级生产链 |

**数值设计说明**

- **人口曲线**：早期对齐 CS1 最低线并略抬高（本作单栋住宅承载需后续调高，见下文）；中期 1 万～10 万对应「城市」阶段；后期 10 万～100 万对应「大都会」；Lv.20 固定 **100 万** 作为超级都市象征门槛。
- **发展度曲线**：大致为人口门槛的 **1.0～1.2 倍**（前期略紧、后期略松），保证玩家不能只铺住宅「刷人口」，也必须建设道路与服务（CS2 主动 XP 体验）。
- **金币奖励**：随等级指数增长，终局单笔奖励可达百万级，支撑后期大型基建贷款循环（对齐 CS2 里程碑现金奖励量级思路）。
- **幸福度/健康度（预留）**：发展度被动部分在 CS2 中与 Happiness 挂钩；本作 Phase 3+ 可将市政覆盖、污染、失业等纳入被动 XP 修正系数，文档先预留接口，不在本表写死公式。

### 发展度来源（规则草案，与现原型一致并放大）

| 来源 | 规则 | 设计意图 |
|------|------|----------|
| 建筑完工 | 按 `BuildingCategory` 基础分 + 建造成本加成 | 鼓励铺路网、建服务 |
| 建筑升级 | 基础完工分的 40% | 鼓励存量提质 |
| 人口增长 | 增长量 × 2 | 人口仍是核心指标 |
| 每日被动 | 当前人口 × 1（每日维护结算时） | 大城市持续缓慢积累 |
| 市政健康（预留） | 覆盖率、满意度修正 0.5～1.5 | 对标 CS2 Happiness |

> 实现 20 级后，发展度总量级约为现原型的 **300～400 倍**；需同步调高单建筑 XP 或引入「里程碑完成系数」，避免中期升级过慢。具体系数在实现阶段用模拟器跑一局 30 游戏日校准。

### 人口与经济配套（实现前置条件）

当前原型：`population_per_house = 10`，100×100 地图理论住宅上限远低于百万人口。要达到 Lv.20 设计目标，需 **并行规划**（不必与里程碑同一次提交）：

1. **住宅密度档位**：低密线 **石砌小屋 → 木质小屋 → 简易住宅**（均为 1×1 单层平房），其后接公寓 → 高级公寓 → **独栋别墅**（1×1 两层现代独栋，沿用 `city_house` 模型）→ 豪华住宅；单位占地人口从早期个位数逐步提升至 **50～500**（高密度塔楼后期可达 **1,000+ / 2×2**）。低密视觉与生成提示词见 [`docs/09-art-style-guide.md`](./09-art-style-guide.md) 与 [`.agents/skills/hy-3d-generation/reference.md`](../.agents/skills/hy-3d-generation/reference.md)。
2. **地图扩展**：100×100 起步，通过里程碑奖励 **扩张许可**（对齐 CS2 Expansion Permit），逐步开放至 300×300、500×500。
3. **时间尺度**：百万人口应为 **数十至上百游戏小时** 的终局目标，而非单局前期可达。
4. **性能预算**：人口统计、市政覆盖与热力图需分块更新，避免百万人口逐帧全量重算。

### 现有 12 级建筑门槛 → 20 级迁移（草案）

将现有 `required_city_level`（1～12）按终局内容重要性映射到 20 级，**拉伸中后期、保护终局建筑**：

| 原等级 | 新等级（建议） | 典型建筑 |
|--------|---------------|----------|
| 1 | 1 | 土路、住宅、采集 |
| 2 | 3～4 | 诊所、铁矿、小学 |
| 3 | 5～6 | 柏油路、风力、木材厂 |
| 4 | 7～8 | 钢铁厂、研究所、燃气 |
| 5 | 9～10 | 铁路、太阳能、商场 |
| 6 | 11～12 | 医院、六车道、货运 |
| 7 | 13～14 | 港口、地热、交易中心 |
| 8 | 15～16 | 大学、机场、汽车厂 |
| 9 | 17 | 芯片厂、地下电缆 |
| 10 | 18 | 核电站、全球交易所 |
| 11 | 19 | 纪念建筑、高级市政 |
| 12 | **20** | 飞机制造厂、顶级地标 |

完整建筑逐项映射在确认本表后更新 `docs/04-buildings-tech.md`，避免文档与 `.tres` 双重漂移。

### UI 与存档

- HUD 显示：`{里程碑名称} Lv.{n} | 人口 | 发展度`，里程碑面板展示 20 级完整列表与双条件进度条。
- 存档字段：`city_level`（1～20）、`city_level_state.development_xp`；旧存档读档后按已建成建筑估算发展度并 **重算应达等级**（现有逻辑可复用）。

### 实现参数（`CityLevelManager`）

| 项目 | 值 |
|------|-----|
| 最高等级 | **20** |
| 最高人口门槛 | **1,000,000** |
| 最高发展度门槛 | **1,200,000** |
| 建筑完工发展度倍率 | `DEVELOPMENT_XP_BUILDING_SCALE = 20` |
| 人口增长发展度倍率 | `×20` |
| 旧存档等级迁移 | `1→1, 2→3, …, 12→20` |
| 旧存档发展度迁移 | `< 50,000` 时 ×300 |

---

## 资源系统

### 资源分类

```gdscript
enum ResourceType {
	BASIC,      # 基础资源
	PROCESSED,  # 加工资源
	ADVANCED,   # 高级商品
	RARE,       # 稀有资源
	SPECIAL     # 特殊资源
}
```

### 资源列表

#### 基础资源 (Basic)
| 资源 | 获取方式 | 用途 |
|------|---------|------|
| 木材 | 伐木场 | 建筑材料、加工原料 |
| 石材 | 采石场 | 建筑材料、加工原料 |
| 铁矿 | 铁矿场 | 金属加工原料 |
| 粮食 | 农场（渔场后续拆分） | 人口维持、食品加工原料 |
| 水 | 水井/抽水站/净水厂，通过道路管网输送 | 人口维持、工业用水 |
| 电力 | 发电设施，通过道路网络供给 | 建筑运营 |
| 煤炭 | 煤矿场 | 小型燃煤发电厂、钢铁厂 |
| 铁矿石 | 铁矿场 | 金属加工、煤矿场建造 |

> Phase 1 保留代码 ID `food` 和 `energy`，但玩家可见名称分别收窄为“粮食”和“电力”。后续如果渔场、畜牧或燃料系统上线，可再拆分为作物/鱼获/肉类，以及燃料库存与电力供给能力。
> 水、电力、污水处理和垃圾处理在设计上属于“网络容量服务”，可在资源面板显示为供需数值。生产判定优先检查建筑类型与网络状态：制造类需要水电，基础采集可降效运行；污水/垃圾按累计阈值影响生产，而不是按单次产出立即停产。

#### 加工资源 (Processed)
| 资源 | 加工来源 | 用途 |
|------|---------|------|
| 木材加工品 | 木材加工厂 | 家具、高级建筑 |
| 钢材 | 钢铁厂 | 机械、高级建筑 |
| 布料 | 纺织厂 | 服装、消费品 |
| 食品加工 | 食品加工厂 | 零售商品 |
| 化工品 | 化工厂 | 各种工业原料 |

#### 高级商品 (Advanced)
| 商品 | 生产链 | 价值 |
|------|-------|------|
| 家具 | 木材→木材加工→家具厂 | 中 |
| 汽车 | 钢材→零部件→组装厂 | 高 |
| 电子产品 | 芯片→电路板→组装厂 | 高 |
| 奢侈品 | 多种原料→精加工 | 极高 |

### 资源存储

```gdscript
class_name ResourceStorage
extends RefCounted

var current_resources: Dictionary = {}
var max_capacity: Dictionary = {}

func can_add(resource_id: StringName, amount: int) -> bool:
	var current := int(current_resources.get(resource_id, 0))
	var max_value := int(max_capacity.get(resource_id, 0))
	return current + amount <= max_value

func can_remove(resource_id: StringName, amount: int) -> bool:
	var current := int(current_resources.get(resource_id, 0))
	return current >= amount
```

### 初始资源配给

新游戏由 `ResourceManager._add_starting_resources()` 注入一批可直接建造基础闭环的物资；其余基础资源在 `_load_resource_configs()` 阶段即注册存储上限（`default_max_storage`），初始数量为 0。

| 资源 ID | 显示名 | 初始数量 | 存储上限来源 | 说明 |
|---------|--------|---------|-------------|------|
| `gold` | 金币 | 1000 | `gold.tres` | 通用货币 |
| `wood` | 木材 | 200 | `wood.tres` | 覆盖 10 段土路 + 伐木场 + 余量 |
| `stone` | 石材 | 120 | `stone.tres` | 覆盖 10 段土路 + 采石场 + 余量 |
| `food` | 粮食 | 200 | `food.tres` | 人口维持 |
| `water` | 水资源 | 100 | `water.tres` | 覆盖水井与首轮用水 |
| `energy` | 电力 | 50 | `energy.tres` | 开局少量备用电力 |
| `coal` | 煤炭 | 0 | `coal.tres`（1800） | 由煤矿场生产后再供给燃煤电厂 |
| `iron_ore` | 铁矿石 | 0 | `iron_ore.tres`（1500） | 由铁矿场生产，供煤矿场/钢铁链使用 |

未列入上表的加工品与高级商品同样会在初始化时注册存储槽位，只是开局数量为 0。若新增 Phase 2 早期基础资源，需同步更新 `.tres` 的 `default_max_storage`、上表与 `test_resource_catalog.gd` 中的存储断言。

---

## 生产链系统

### 生产链结构

```
原材料 → 加工厂 → 中间产品 → 组装厂 → 最终商品
  ↓         ↓          ↓          ↓          ↓
木材     木材加工厂   木板      家具厂     家具
铁矿     钢铁厂      钢材      汽车厂     汽车
```

### 生产链数据

```gdscript
class_name ProductionChain
extends Resource

class ProductionStep:
	extends Resource

	@export var building_id: StringName          # 生产建筑
	@export var input: Dictionary = {}           # 输入资源
	@export var output: Dictionary = {}          # 输出资源
	@export var production_time: float = 0.0     # 生产时间
	@export var efficiency: float = 1.0          # 效率（受多种因素影响）

@export var id: StringName
@export var chain_name: String
@export var steps: Array[ProductionStep] = []
```

### 生产效率影响因素

1. **工人数量**: 满员工作时效率最高
2. **资源供应**: 原料充足时才能持续生产
3. **科技加成**: 相关科技提升生产效率
4. **相邻加成**: 某些建筑组合有加成效果
5. **地形加成**: 特定地形提升特定生产
6. **市政服务**: 按建筑类型分层影响生产，而不是统一硬阻塞：
   - 资源采集类基础生产设施（如采石场、伐木场、铁矿场）不强制要求水和电。白天缺电仍可生产，夜间缺电会暂停；缺水时不暂停，但效率降至 60%。
   - 加工制造和高级制造设施（如木材加工厂、钢铁厂、电子工厂、汽车厂）必须接入供电和供水，缺少任一服务时暂停生产。
   - 生产副产物（污水、垃圾）先计入环境负荷，不会一产生就影响生产；当累计负荷达到阈值后，相关生产链暂停，直到处理能力恢复或负荷下降。

### 生产链示例

```gdscript
# 家具生产链
var furniture_chain := ProductionChain.new()
furniture_chain.id = "furniture"
furniture_chain.chain_name = "家具生产"
furniture_chain.steps = [
	_create_step("lumber_mill", {"wood": 10}, {"lumber": 5}, 2.0),
	_create_step("furniture_factory", {"lumber": 5, "metal": 2}, {"furniture": 2}, 3.0)
]

func _create_step(
	building_id: StringName,
	input: Dictionary,
	output: Dictionary,
	production_time: float
) -> ProductionStep:
	var step := ProductionStep.new()
	step.building_id = building_id
	step.input = input
	step.output = output
	step.production_time = production_time
	return step
```

---

## 系统间接口

### 网格系统 ↔ 建造系统

```gdscript
class_name GridBuildSystem
extends RefCounted

func can_place_building(pos: GridPosition, size: Constants.BuildingSize) -> bool:
	push_error("can_place_building() 需要由具体系统实现")
	return false

func place_building(pos: GridPosition, building: BuildingData) -> void:
	push_error("place_building() 需要由具体系统实现")

func remove_building(pos: GridPosition) -> void:
	push_error("remove_building() 需要由具体系统实现")

func get_building_at(pos: GridPosition) -> BuildingData:
	push_error("get_building_at() 需要由具体系统实现")
	return null
```

### 建造系统 ↔ 资源系统

```gdscript
class_name BuildResourceSystem
extends RefCounted

func has_build_cost(cost: Dictionary) -> bool:
	push_error("has_build_cost() 需要由具体系统实现")
	return false

func deduct_build_cost(cost: Dictionary) -> void:
	push_error("deduct_build_cost() 需要由具体系统实现")

func refund_build_cost(cost: Dictionary) -> void:
	push_error("refund_build_cost() 需要由具体系统实现")
```

### 资源系统 ↔ 生产链系统

```gdscript
class_name ResourceProductionSystem
extends RefCounted

func has_resources(resources: Dictionary) -> bool:
	push_error("has_resources() 需要由具体系统实现")
	return false

func consume_resources(resources: Dictionary) -> void:
	push_error("consume_resources() 需要由具体系统实现")

func add_resources(resources: Dictionary) -> void:
	push_error("add_resources() 需要由具体系统实现")

func can_store_resources(resources: Dictionary) -> bool:
	push_error("can_store_resources() 需要由具体系统实现")
	return false
```

### 道路网络 ↔ 生产链系统

```gdscript
class_name UtilityProductionSystem
extends RefCounted

func get_utility_status(building_id: StringName) -> Dictionary:
	push_error("get_utility_status() 需要由具体系统实现")
	return {
		"has_power": false,
		"has_water": false,
		"has_sewage": false,
		"blocked_reasons": []
	}

func can_building_operate(building_id: StringName) -> bool:
	var status := get_utility_status(building_id)
	return (
		bool(status.get("has_power", false))
		and bool(status.get("has_water", false))
		and bool(status.get("has_sewage", false))
	)
```
