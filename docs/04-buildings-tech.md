# 04 - 建筑与科技树

## 建筑分类体系

### 主要分类

```
建筑
├── 住宅 (Residential)
│   ├── 小型住宅
│   ├── 中型住宅
│   └── 高级住宅
├── 商业 (Commercial)
│   ├── 零售商店
│   ├── 市场
│   └── 交易中心
├── 工业 (Industrial)
│   ├── 资源采集
│   ├── 加工制造
│   └── 高级制造
├── 公共服务 (Service)
│   ├── 教育
│   ├── 医疗
│   ├── 安全
│   └── 娱乐
├── 基础设施 (Infrastructure)
│   ├── 道路
│   ├── 电力
│   ├── 水利
│   └── 物流
└── 特殊 (Special)
	├── 市政厅
	├── 研究所
	└── 地标建筑
```

---

## 详细建筑列表

### 住宅建筑

| 建筑 | 尺寸 | 容量 | 解锁条件 | 建造成本 |
|------|------|------|---------|---------|
| 简易木屋 | 1×1 | 4人 | 初始 | 木材×20 |
| 石砌小屋 | 1×1 | 6人 | 城市等级2 | 石材×30, 木材×10 |
| 公寓楼 | 2×2 | 24人 | 城市等级4 | 石材×100, 钢材×50 |
| 高级公寓 | 2×2 | 36人 | 城市等级6 | 钢材×150, 混凝土×100 |
| 豪华住宅 | 3×3 | 60人 | 城市等级8 | 钢材×300, 混凝土×200, 玻璃×100 |

### 商业建筑

| 建筑 | 尺寸 | 功能 | 解锁条件 | 建造成本 |
|------|------|------|---------|---------|
| 杂货店 | 1×1 | 基础零售 | 初始 | 木材×15 |
| 食品市场 | 2×2 | 食品交易 | 城市等级2 | 木材×40, 石材×20 |
| 综合商场 | 2×2 | 多品类零售 | 城市等级5 | 石材×80, 钢材×40 |
| 交易中心 | 3×3 | 资源交易 | 城市等级7 | 钢材×200, 混凝土×150 |
| 全球交易所 | 4×4 | 全局交易 | 城市等级10 | 钢材×500, 混凝土×300, 电子元件×100 |

### 工业建筑 - 资源采集

| 建筑 | 尺寸 | 产出 | 地形要求 | 解锁条件 |
|------|------|------|---------|---------|
| 伐木场 | 1×1 | 木材 | 森林 | 初始 |
| 采石场 | 1×1 | 石材 | 山地 | 初始 |
| 铁矿场 | 1×1 | 铁矿 | 矿脉 | 城市等级2 |
| 农场 | 2×2 | 粮食 | 平原 | 初始 |
| 渔场 | 1×1 | 鱼获（后续可并入粮食或拆分） | 水域 | 城市等级2 |
| 水井 | 1×1 | 水 | 任意 | 初始 |
| 发电厂 | 2×2 | 电力 | 任意 | 城市等级3 |

### 工业建筑 - 加工制造

| 建筑 | 尺寸 | 输入 | 输出 | 解锁条件 |
|------|------|------|------|---------|
| 木材加工厂 | 2×2 | 木材 | 木材加工品 | 城市等级3 |
| 钢铁厂 | 2×2 | 铁矿, 煤炭 | 钢材 | 城市等级4 |
| 纺织厂 | 2×2 | 棉花 | 布料 | 城市等级4 |
| 食品加工厂 | 2×2 | 粮食 | 加工食品 | 城市等级3 |
| 化工厂 | 2×2 | 原油 | 化工品 | 城市等级5 |
| 电子元件厂 | 2×2 | 硅, 铜 | 电子元件 | 城市等级6 |

### 工业建筑 - 高级制造

| 建筑 | 尺寸 | 输入 | 输出 | 解锁条件 |
|------|------|------|------|---------|
| 家具厂 | 2×2 | 木材加工品, 钢材 | 家具 | 城市等级5 |
| 汽车厂 | 3×3 | 钢材, 电子元件, 橡胶 | 汽车 | 城市等级8 |
| 芯片厂 | 2×2 | 硅, 稀有金属 | 芯片 | 城市等级9 |
| 飞机制造厂 | 4×4 | 钛合金, 电子元件, 复合材料 | 飞机 | 城市等级12 |

### 公共服务建筑

| 建筑 | 尺寸 | 功能 | 覆盖范围 | 解锁条件 |
|------|------|------|---------|---------|
| 小学 | 1×1 | 教育 | 5格 | 城市等级2 |
| 中学 | 2×2 | 教育 | 8格 | 城市等级5 |
| 大学 | 3×3 | 高等教育 | 12格 | 城市等级8 |
| 诊所 | 1×1 | 医疗 | 5格 | 城市等级2 |
| 医院 | 2×2 | 医疗 | 10格 | 城市等级6 |
| 警察局 | 1×1 | 治安 | 6格 | 城市等级3 |
| 消防局 | 1×1 | 消防 | 6格 | 城市等级3 |
| 公园 | 1×1 | 娱乐 | 4格 | 城市等级1 |
| 体育馆 | 2×2 | 娱乐 | 8格 | 城市等级7 |

### 基础设施建筑

| 建筑 | 尺寸 | 功能 | 解锁条件 |
|------|------|------|---------|
| 土路 | 1×1 | 基础交通 | 初始 |
| 石板路 | 1×1 | 改善交通 | 城市等级3 |
| 柏油路 | 1×1 | 高效交通 | 城市等级6 |
| 电线杆 | 1×1 | 电力传输 | 城市等级3 |
| 地下电缆 | 1×1 | 电力传输 | 城市等级7 |
| 水管 | 1×1 | 水力传输 | 城市等级3 |
| 仓库 | 2×2 | 资源存储 | 城市等级2 |
| 物流中心 | 2×2 | 物流优化 | 城市等级5 |

---

## 建筑属性详解

### 建筑基础属性

```gdscript
class_name BuildingAttributes
extends Resource

# 基础属性
@export var max_health: int = 100          # 最大耐久
var current_health: int = 100              # 当前耐久
@export var maintenance_cost: float = 0.0  # 维护成本/天
@export var max_workers: int = 0           # 最大工人数
var current_workers: int = 0               # 当前工人数

# 效率属性
@export var base_efficiency: float = 1.0      # 基础效率
var worker_efficiency: float = 1.0            # 工人效率加成
var tech_efficiency: float = 1.0              # 科技效率加成
var location_efficiency: float = 1.0          # 位置效率加成

# 计算总效率
func total_efficiency() -> float:
	return base_efficiency * worker_efficiency * tech_efficiency * location_efficiency
```

### 建筑升级系统

```gdscript
class_name BuildingUpgrade
extends Resource

@export var level: int = 1
@export var cost: Dictionary = {}
@export var efficiency_bonus: float = 0.0
@export var worker_bonus: int = 0
@export var storage_bonus: int = 0
@export var new_ability: StringName = &""  # 新增功能

# 示例：伐木场升级
var lumber_mill_upgrades: Array[BuildingUpgrade] = [
	_create_upgrade(2, {"wood": 50, "stone": 30}, 0.2, 2, 100),
	_create_upgrade(3, {"wood": 100, "stone": 60, "steel": 20}, 0.3, 3, 200, "auto_replant")
]

func _create_upgrade(
	level: int,
	cost: Dictionary,
	efficiency_bonus: float,
	worker_bonus: int,
	storage_bonus: int,
	new_ability: StringName = &""
) -> BuildingUpgrade:
	var upgrade := BuildingUpgrade.new()
	upgrade.level = level
	upgrade.cost = cost
	upgrade.efficiency_bonus = efficiency_bonus
	upgrade.worker_bonus = worker_bonus
	upgrade.storage_bonus = storage_bonus
	upgrade.new_ability = new_ability
	return upgrade
```

---

## 科技树系统

### 科技分类

```gdscript
enum TechCategory {
	AGRICULTURE,     # 农业
	MINING,          # 采矿
	MANUFACTURING,   # 制造
	COMMERCE,        # 商业
	INFRASTRUCTURE,  # 基础设施
	MILITARY,        # 军事（如果有）
	ADVANCED         # 高级科技
}
```

### 科技树结构

```
						┌─────────────┐
						│  基础科技   │
						└──────┬──────┘
			   ┌───────────────┼───────────────┐
			   ▼               ▼               ▼
		┌──────────┐    ┌──────────┐    ┌──────────┐
		│  农业线  │    │  采矿线  │    │  制造线  │
		└────┬─────┘    └────┬─────┘    └────┬─────┘
			 ▼               ▼               ▼
		┌──────────┐    ┌──────────┐    ┌──────────┐
		│ 高级农业 │    │ 高级采矿 │    │ 高级制造 │
		└──────────┘    └──────────┘    └──────────┘
```

### 详细科技树

#### 农业线

```gdscript
var agriculture_tree := TechTree.new()
agriculture_tree.category = TechCategory.AGRICULTURE
agriculture_tree.technologies = [
	_create_technology(
		"basic_farming",
		"基础农业",
		"解锁基础农场",
		100,
		[],
		["farm"]
	),
	_create_technology(
		"irrigation",
		"灌溉技术",
		"提升农场产量30%",
		200,
		["basic_farming"],
		[],
		{"farm_yield": 0.3}
	),
	_create_technology(
		"fertilizer",
		"化肥技术",
		"提升农场产量50%",
		400,
		["irrigation"],
		[],
		{"farm_yield": 0.5}
	),
	_create_technology(
		"mechanized_farming",
		"机械化农业",
		"减少农场工人数50%",
		800,
		["fertilizer"],
		[],
		{"farm_workers": -0.5}
	)
]
```

#### 采矿线

```gdscript
var mining_tree := TechTree.new()
mining_tree.category = TechCategory.MINING
mining_tree.technologies = [
	_create_technology(
		"basic_mining",
		"基础采矿",
		"解锁基础矿场",
		100,
		[],
		["quarry", "iron_mine"]
	),
	_create_technology(
		"deep_mining",
		"深层采矿",
		"解锁稀有矿石开采",
		300,
		["basic_mining"],
		["rare_metal_mine"]
	),
	_create_technology(
		"blast_furnace",
		"高炉技术",
		"解锁钢铁厂",
		500,
		["deep_mining"],
		["steel_mill"]
	)
]
```

#### 制造线

```gdscript
var manufacturing_tree := TechTree.new()
manufacturing_tree.category = TechCategory.MANUFACTURING
manufacturing_tree.technologies = [
	_create_technology(
		"basic_manufacturing",
		"基础制造",
		"解锁木材加工厂",
		150,
		[],
		["lumber_mill"]
	),
	_create_technology(
		"assembly_line",
		"流水线技术",
		"提升制造效率40%",
		400,
		["basic_manufacturing"],
		[],
		{"manufacturing_efficiency": 0.4}
	),
	_create_technology(
		"automation",
		"自动化技术",
		"减少制造工人数50%",
		800,
		["assembly_line"],
		[],
		{"manufacturing_workers": -0.5}
	)
]
```

### 科技研究系统

```gdscript
class_name ResearchSystem
extends Node

var researched_techs: Dictionary = {}
var current_research: Technology
var research_progress: float = 0.0
var research_speed: float = 1.0

func can_research(tech: Technology) -> bool:
	# 检查前置科技
	for prereq in tech.prerequisites:
		if not researched_techs.has(prereq):
			return false
	return true

func start_research(tech: Technology) -> void:
	if can_research(tech):
		current_research = tech
		research_progress = 0.0

func update_research(delta_time: float) -> void:
	if current_research != null:
		research_progress += research_speed * delta_time
		if research_progress >= current_research.cost:
			_complete_research(current_research)

func _complete_research(tech: Technology) -> void:
	researched_techs[tech.id] = tech
	_apply_tech_effects(tech)
	current_research = null
	research_progress = 0.0

func _apply_tech_effects(tech: Technology) -> void:
	pass
```

---

## 建筑解锁流程

```
满足前置条件 → 解锁建筑 → 消耗资源建造 → 建筑可使用
	  ↓              ↓           ↓            ↓
   科技/等级      建筑列表     资源检查      功能激活
```

### 解锁条件类型

```gdscript
enum UnlockConditionType {
	CITY_LEVEL,   # 城市等级
	TECHNOLOGY,   # 科技研究
	POPULATION,   # 人口数量
	RESOURCE,     # 资源数量
	BUILDING,     # 特定建筑存在
	QUEST,        # 完成特定任务
	ACHIEVEMENT   # 达成特定成就
}

class_name UnlockCondition
extends Resource

@export var type: UnlockConditionType
@export var target_id: StringName
@export var required_value: int = 0
```
