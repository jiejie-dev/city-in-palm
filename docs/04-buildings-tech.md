# 04 - 建筑与科技树

## 建筑分类体系

### 建造对话框一级分类

建造对话框采用“一级分类 + 二级标签 + 建筑卡片”的结构，参考《都市：天际线 2》的城市服务分类方式，同时保留本项目资源生产与经营交易的核心分类。一级分类用于底部或侧边工具栏，二级标签用于同一系统内的进一步筛选。

```
建筑
├── 道路 (Road)
│   ├── 小型道路
│   ├── 中型道路
│   ├── 大型道路
│   ├── 快速路
│   └── 特殊道路
├── 交通 (Transportation)
│   ├── 公共交通
│   ├── 铁路
│   ├── 港口
│   ├── 航空
│   └── 综合枢纽
├── 住宅 (Residential)
│   ├── 低密住宅
│   ├── 中密住宅
│   ├── 高密住宅
│   └── 高级住宅
├── 商业 (Commercial)
│   ├── 零售
│   ├── 市场
│   ├── 商场
│   └── 交易中心
├── 工业 (Industrial)
│   ├── 资源采集
│   ├── 加工制造
│   ├── 高级制造
│   └── 污染控制
├── 农业 (Agriculture)
│   ├── 农场
│   ├── 畜牧
│   ├── 渔业
│   ├── 温室
│   └── 农业加工
├── 医疗 (Healthcare)
│   ├── 诊所
│   ├── 医院
│   ├── 急救
│   └── 公共卫生
├── 教育 (Education)
│   ├── 小学
│   ├── 中学
│   ├── 大学
│   └── 研究机构
├── 市政 (Civic)
│   ├── 市政厅
│   ├── 警察
│   ├── 消防
│   ├── 垃圾处理
│   └── 行政服务
├── 水利 (Water)
│   ├── 取水
│   ├── 净水
│   ├── 排污
│   ├── 污水处理
│   └── 独立管线
├── 电力 (Power)
│   ├── 火力发电
│   ├── 水力发电
│   ├── 天然气发电
│   ├── 风力发电
│   ├── 太阳能发电
│   ├── 地热发电
│   ├── 核能发电
│   └── 输配电与储能
├── 物流 (Logistics)
│   ├── 仓储
│   ├── 配送
│   ├── 货运站
│   └── 资源中转
├── 公园与娱乐 (Parks)
│   ├── 公园
│   ├── 广场
│   ├── 体育
│   └── 文化娱乐
└── 特殊与地标 (Special)
	├── 地标建筑
	├── 剧情建筑
	└── 成就建筑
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

### 工业建筑

| 二级分类 | 建筑 | 尺寸 | 输入 | 输出/功能 | 解锁条件 |
|----------|------|------|------|-----------|---------|
| 资源采集 | 伐木场 | 1×1 | - | 木材 | 初始 |
| 资源采集 | 采石场 | 1×1 | - | 石材 | 初始 |
| 资源采集 | 铁矿场 | 1×1 | - | 铁矿 | 城市等级2 |
| 加工制造 | 木材加工厂 | 2×2 | 木材 | 木材加工品 | 城市等级3 |
| 加工制造 | 钢铁厂 | 2×2 | 铁矿, 煤炭 | 钢材 | 城市等级4 + 高炉技术 |
| 加工制造 | 化工厂 | 2×2 | 原油 | 化工品 | 城市等级5 |
| 加工制造 | 电子元件厂 | 2×2 | 硅, 铜 | 电子元件 | 城市等级6 |
| 高级制造 | 家具厂 | 2×2 | 木材加工品, 钢材 | 家具 | 城市等级5 |
| 高级制造 | 汽车厂 | 3×3 | 钢材, 电子元件, 橡胶 | 汽车 | 城市等级8 |
| 高级制造 | 芯片厂 | 2×2 | 硅, 稀有金属 | 芯片 | 城市等级9 |
| 高级制造 | 飞机制造厂 | 4×4 | 钛合金, 电子元件, 复合材料 | 飞机 | 城市等级12 |

### 农业建筑

| 二级分类 | 建筑 | 尺寸 | 产出 | 地形要求 | 解锁条件 |
|----------|------|------|------|---------|---------|
| 农场 | 基础农场 | 2×2 | 粮食 | 平原/农田 | 初始 |
| 农场 | 灌溉农场 | 2×2 | 粮食 | 平原/农田 + 水利覆盖 | 城市等级3 + 灌溉技术 |
| 畜牧 | 牧场 | 2×2 | 肉类/皮革 | 平原 | 城市等级3 |
| 渔业 | 渔场 | 1×1 | 鱼获 | 水域 | 城市等级2 |
| 温室 | 温室农场 | 2×2 | 高效粮食 | 电力 + 净水 | 城市等级6 + 温室技术 |
| 农业加工 | 食品加工厂 | 2×2 | 加工食品 | 工业用地或农业区 | 城市等级3 |

### 医疗建筑

| 建筑 | 尺寸 | 功能 | 覆盖范围 | 解锁条件 |
|------|------|------|---------|---------|
| 诊所 | 1×1 | 基础医疗 | 5格 | 城市等级2 |
| 医院 | 2×2 | 综合医疗 | 10格 | 城市等级6 |
| 急救中心 | 2×2 | 提升事故响应速度 | 10格 | 城市等级7 |
| 公共卫生中心 | 2×2 | 降低疾病风险 | 全城加成 | 城市等级8 + 公共卫生 |

### 教育建筑

| 建筑 | 尺寸 | 功能 | 覆盖范围 | 解锁条件 |
|------|------|------|---------|---------|
| 小学 | 1×1 | 基础教育 | 5格 | 城市等级2 |
| 中学 | 2×2 | 中等教育 | 8格 | 城市等级5 |
| 大学 | 3×3 | 高等教育 | 12格 | 城市等级8 |
| 研究所 | 3×3 | 提升研究速度，解锁高级科技 | 全城加成 | 城市等级7 |

### 市政建筑

| 二级分类 | 建筑 | 尺寸 | 功能 | 覆盖范围 | 解锁条件 |
|----------|------|------|------|---------|---------|
| 行政 | 市政厅 | 2×2 | 城市等级、税率和政策管理 | 全城 | 初始 |
| 警察 | 警察局 | 1×1 | 治安 | 6格 | 城市等级3 |
| 消防 | 消防局 | 1×1 | 消防 | 6格 | 城市等级3 |
| 垃圾处理 | 垃圾收集站 | 2×2 | 基础垃圾处理 | 8格 | 城市等级4 |
| 垃圾处理 | 回收中心 | 2×2 | 降低垃圾污染，回收部分资源 | 10格 | 城市等级6 + 回收技术 |

### 道路建筑

| 建筑 | 尺寸 | 车道 | 功能 | 解锁条件 |
|------|------|------|------|---------|
| 土路 | 1×1 | 1-2 | 低成本道路，交通容量低，内置基础净水/污水管线 | 初始 |
| 小型双向道路 | 1×1 | 2 | 初期街区道路，支持普通建筑临路服务 | 初始 |
| 中型四车道道路 | 1×1 | 4 | 商业街和工业区主路，提升交通与管线容量 | 城市等级3 |
| 大型六车道道路 | 1×1 | 6 | 城市主干道，高容量交通与管线 | 城市等级6 |
| 快速路 | 1×1 | 4-8 | 远距离高速连接，不直接提供普通建筑临路服务 | 城市等级8 |
| 单行道 | 1×1 | 1-3 | 精细交通组织，降低拥堵 | 交通工程 |
| 步行街 | 1×1 | 0 | 商业与旅游加成，仅允许服务车辆 | 城市等级5 |

### 交通建筑

| 二级分类 | 建筑 | 尺寸 | 功能 | 解锁条件 |
|----------|------|------|------|---------|
| 公共交通 | 公交站 | 1×1 | 提供基础公共交通停靠点 | 城市等级3 |
| 公共交通 | 公交车场 | 2×2 | 启用公交线路 | 城市等级3 |
| 铁路 | 客运火车站 | 3×2 | 城市间客运连接 | 城市等级6 + 铁路运输 |
| 铁路 | 货运火车站 | 3×2 | 大宗资源进出口 | 城市等级7 + 货运铁路 |
| 港口 | 货运码头 | 4×3 | 水路资源贸易 | 城市等级8 + 港口工程 |
| 航空 | 小型机场 | 4×4 | 高级客运与高价值货物 | 城市等级10 + 航空运输 |
| 综合枢纽 | 综合交通枢纽 | 4×4 | 多交通方式换乘 | 城市等级11 |

### 电力建筑

| 二级分类 | 建筑 | 尺寸 | 功能 | 解锁条件 |
|----------|------|------|------|---------|
| 火力发电 | 小型燃煤发电厂 | 2×2 | 初期稳定发电，污染高 | 城市等级2 |
| 火力发电 | 大型燃煤发电厂 | 3×3 | 高容量发电，污染和维护成本高 | 城市等级8 + 高效锅炉 |
| 天然气发电 | 燃气发电厂 | 2×2 | 中期稳定发电，污染中等 | 城市等级4 |
| 天然气发电 | 联合循环燃气电站 | 3×3 | 高效率稳定发电，依赖天然气供应 | 城市等级7 + 燃气轮机 |
| 水力发电 | 小型水电站 | 2×2 | 清洁稳定发电，依赖河流落差 | 城市等级5 + 水利工程 |
| 水力发电 | 大坝水电站 | 4×3 | 大容量清洁发电，改变水域地形 | 城市等级9 + 大坝工程 |
| 风力发电 | 陆上风力发电机 | 1×1 | 清洁发电，受风力影响 | 城市等级3 |
| 风力发电 | 海上风电机组 | 2×2 | 高容量清洁发电，要求海岸/水域 | 城市等级8 + 海上风电 |
| 太阳能发电 | 太阳能电站 | 2×2 | 清洁发电，白天效率高 | 城市等级5 |
| 地热发电 | 地热发电站 | 2×2 | 稳定清洁发电，受地形限制 | 城市等级7 + 地热勘探 |
| 核能发电 | 核电站 | 4×4 | 超高容量发电，建造成本高且需要高安全等级 | 城市等级10 + 核能工程 |
| 输配电与储能 | 变电站 | 1×1 | 扩展电力覆盖与网络容量 | 城市等级4 |
| 输配电与储能 | 地下电缆 | 1×1 | 跨地形电力传输，不承载道路交通 | 城市等级7 |
| 输配电与储能 | 蓄电池站 | 2×2 | 平滑可再生能源波动 | 城市等级6 + 电网储能 |

### 水利建筑

| 建筑 | 尺寸 | 功能 | 解锁条件 |
|------|------|------|---------|
| 水井 | 1×1 | 初期取水，容量低，可建在多数地形 | 初始 |
| 抽水站 | 1×1 | 从水域取水，容量中等 | 城市等级2 |
| 水塔 | 1×1 | 取水与调压，适合远离水域的街区 | 城市等级3 |
| 净水厂 | 2×2 | 大容量供水并降低污染风险 | 城市等级5 |
| 海水淡化厂 | 3×3 | 沿海高容量供水，耗电高 | 城市等级8 |
| 污水排放口 | 1×1 | 初期污水排放，污染水域 | 城市等级2 |
| 污水处理厂 | 2×2 | 处理中等污水负荷，降低污染 | 城市等级4 |
| 高级污水处理厂 | 3×3 | 高容量处理，可回收部分净水 | 城市等级8 |
| 独立水管 | 1×1 | 跨地形供水/污水连接，普通道路已默认内置管线 | 城市等级3 |

### 物流建筑

| 建筑 | 尺寸 | 功能 | 解锁条件 |
|------|------|------|---------|
| 仓库 | 2×2 | 资源存储 | 城市等级2 |
| 物流中心 | 2×2 | 物流优化 | 城市等级5 |
| 货运站 | 3×2 | 与铁路、港口或道路货运联动 | 城市等级7 |
| 配送中心 | 2×2 | 提升商业补货与最后一公里效率 | 城市等级6 |

### 公园与娱乐建筑

| 建筑 | 尺寸 | 功能 | 覆盖范围 | 解锁条件 |
|------|------|------|---------|---------|
| 公园 | 1×1 | 娱乐与满意度 | 4格 | 城市等级1 |
| 城市广场 | 2×2 | 区域吸引力 | 6格 | 城市等级4 |
| 体育馆 | 2×2 | 娱乐与大型活动 | 8格 | 城市等级7 |
| 文化中心 | 3×3 | 高级娱乐与旅游 | 10格 | 城市等级9 |

### 建造分类与运营规则

1. **临路建造**
   - 住宅、商业、工业、农业、医疗、教育、市政、物流、公园与特殊建筑通常必须建在道路两旁。
   - 建筑占地至少一条边与可服务道路相邻才允许放置。
   - 快速路不直接服务普通建筑，必须通过小型/中型/大型道路或匝道接入。

2. **道路承载管线**
   - 所有道路默认包含净水管道和污水管道。
   - 道路等级越高，基础水量、污水和电力服务容量越高。
   - 独立水管、地下电缆用于跨越山地、水域、铁路或后期地下化，不是初期必需建筑。

3. **电力、水利与污水依赖**
   - 一个道路网络至少连接一座发电设施，才为网络内建筑提供电力。
   - 一个道路网络至少连接一座取水或净水设施，才为网络内建筑提供净水。
   - 一个道路网络至少连接一座污水排放或污水处理设施，才处理网络内建筑污水。
   - 生产建筑缺少电力、净水或污水处理时暂停生产；住宅和商业建筑则降低满意度、人口容量或销售效率。

4. **分类与解锁展示**
   - 建筑卡片必须显示所属一级分类、二级分类、城市等级要求和主要科技要求。
   - 未解锁建筑在分类中灰显，显示最关键的阻塞条件，例如“需要城市等级7”或“需要核能工程”。
   - 分类入口可以先显示锁定状态；点击锁定入口时打开说明面板，而不是空列表。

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
	ROAD,            # 道路
	TRANSPORTATION,  # 交通
	WATER,           # 水利
	POWER,           # 电力
	HEALTHCARE,      # 医疗
	EDUCATION,       # 教育
	CIVIC,           # 市政
	ADVANCED         # 高级科技
}
```

### 科技树结构

```
						┌─────────────┐
						│  基础科技   │
						└──────┬──────┘
	┌───────────────┼───────────────┬───────────────┐
	▼               ▼               ▼               ▼
┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐
│  农业线  │    │  工业线  │    │  电力线  │    │  水利线  │
└────┬─────┘    └────┬─────┘    └────┬─────┘    └────┬─────┘
	 ▼               ▼               ▼               ▼
┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐
│ 高级农业 │    │ 高级制造 │    │ 核能/储能 │    │ 高级处理 │
└──────────┘    └──────────┘    └──────────┘    └──────────┘
```

除上图核心生产线外，交通、教育、医疗和市政科技以城市等级为主线逐步开放，用于扩展建造分类入口和提高服务效率。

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

#### 电力线

```gdscript
var power_tree := TechTree.new()
power_tree.category = TechCategory.POWER
power_tree.technologies = [
	_create_technology(
		"basic_power_grid",
		"基础电网",
		"解锁小型燃煤发电厂和基础输电设施",
		100,
		[],
		["small_coal_power_plant", "power_pole"]
	),
	_create_technology(
		"wind_power",
		"风力发电",
		"解锁陆上风力发电机",
		180,
		["basic_power_grid"],
		["onshore_wind_turbine"]
	),
	_create_technology(
		"gas_turbine",
		"燃气轮机",
		"解锁燃气发电厂和联合循环燃气电站",
		350,
		["basic_power_grid"],
		["gas_power_plant", "combined_cycle_gas_plant"]
	),
	_create_technology(
		"hydraulic_engineering",
		"水利工程",
		"解锁小型水电站",
		400,
		["basic_power_grid"],
		["small_hydroelectric_plant"]
	),
	_create_technology(
		"dam_engineering",
		"大坝工程",
		"解锁大坝水电站",
		900,
		["hydraulic_engineering"],
		["hydroelectric_dam"]
	),
	_create_technology(
		"offshore_wind_power",
		"海上风电",
		"解锁海上风电机组",
		800,
		["wind_power"],
		["offshore_wind_turbine"]
	),
	_create_technology(
		"grid_storage",
		"电网储能",
		"解锁蓄电池站，降低可再生能源波动",
		650,
		["wind_power"],
		["battery_station"]
	),
	_create_technology(
		"nuclear_engineering",
		"核能工程",
		"解锁核电站",
		1200,
		["gas_turbine", "grid_storage"],
		["nuclear_power_plant"]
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
