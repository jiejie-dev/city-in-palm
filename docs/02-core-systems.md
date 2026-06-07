# 02 - 核心系统设计

## 网格系统

### 概述
网格系统是整个游戏的基础，所有建筑都放置在网格上。采用正方形网格（Square Grid）设计，提供直观的建造体验。

### 网格规格

| 参数 | 值 | 说明 |
|------|-----|------|
| 网格单元大小 | 10m × 10m | 每个格子的实际尺寸 |
| 初始地图大小 | 100 × 100 | 1000个格子 |
| 最大地图大小 | 500 × 500 | 通过扩展解锁 |
| 高度层级 | 3层 | 地下/地面/空中 |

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

### 建筑分类

```gdscript
enum BuildingCategory {
	RESIDENTIAL,     # 住宅
	COMMERCIAL,      # 商业
	INDUSTRIAL,      # 工业
	SERVICE,         # 公共服务
	SPECIAL,         # 特殊建筑
	INFRASTRUCTURE   # 基础设施
}
```

### 建筑尺寸

```gdscript
enum BuildingSize {
	SMALL,    # 1×1 格子
	MEDIUM,   # 2×2 格子
	LARGE,    # 3×3 格子
	HUGE      # 4×4 或更大
}
```

### 建筑数据结构

```gdscript
class_name BuildingData
extends Resource

@export var id: StringName
@export var building_name: String
@export_multiline var description: String
@export var category: Constants.BuildingCategory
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

3. **相邻效果**
   - 某些建筑有相邻加成/惩罚
   - 工业区远离住宅区有负面影响
   - 公共服务建筑有覆盖范围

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
| 水 | 水井/水厂 | 人口维持、工业用水 |
| 电力 | 发电厂 | 建筑运营 |

> Phase 1 保留代码 ID `food` 和 `energy`，但玩家可见名称分别收窄为“粮食”和“电力”。后续如果渔场、畜牧或燃料系统上线，可再拆分为作物/鱼获/肉类，以及燃料库存与电力供给能力。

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
