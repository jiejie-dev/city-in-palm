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
| 简易住宅 | 1×1 (`SMALL`) | 对照基准 |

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
