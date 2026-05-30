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
| 农场 | 2×2 | 食物 | 平原 | 初始 |
| 渔场 | 1×1 | 食物 | 水域 | 城市等级2 |
| 水井 | 1×1 | 水 | 任意 | 初始 |
| 发电厂 | 2×2 | 能源 | 任意 | 城市等级3 |

### 工业建筑 - 加工制造

| 建筑 | 尺寸 | 输入 | 输出 | 解锁条件 |
|------|------|------|------|---------|
| 木材加工厂 | 2×2 | 木材 | 木材加工品 | 城市等级3 |
| 钢铁厂 | 2×2 | 铁矿, 煤炭 | 钢材 | 城市等级4 |
| 纺织厂 | 2×2 | 棉花 | 布料 | 城市等级4 |
| 食品加工厂 | 2×2 | 食物 | 加工食品 | 城市等级3 |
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

```csharp
public class BuildingAttributes
{
    // 基础属性
    public int MaxHealth;           // 最大耐久
    public int CurrentHealth;       // 当前耐久
    public float MaintenanceCost;   // 维护成本/天
    public int MaxWorkers;          // 最大工人数
    public int CurrentWorkers;      // 当前工人数

    // 效率属性
    public float BaseEfficiency;    // 基础效率
    public float WorkerEfficiency;  // 工人效率加成
    public float TechEfficiency;    // 科技效率加成
    public float LocationEfficiency;// 位置效率加成

    // 计算总效率
    public float TotalEfficiency =>
        BaseEfficiency
        * WorkerEfficiency
        * TechEfficiency
        * LocationEfficiency;
}
```

### 建筑升级系统

```csharp
public class BuildingUpgrade
{
    public int Level;
    public Dictionary<string, int> Cost;
    public float EfficiencyBonus;
    public int WorkerBonus;
    public int StorageBonus;
    public string NewAbility;  // 新增功能
}

// 示例：伐木场升级
var lumberMillUpgrades = new List<BuildingUpgrade>
{
    new BuildingUpgrade
    {
        Level = 2,
        Cost = new Dictionary<string, int> { {"wood", 50}, {"stone", 30} },
        EfficiencyBonus = 0.2f,
        WorkerBonus = 2,
        StorageBonus = 100
    },
    new BuildingUpgrade
    {
        Level = 3,
        Cost = new Dictionary<string, int> { {"wood", 100}, {"stone", 60}, {"steel", 20} },
        EfficiencyBonus = 0.3f,
        WorkerBonus = 3,
        StorageBonus = 200,
        NewAbility = "AutoReplant"  // 自动补种
    }
};
```

---

## 科技树系统

### 科技分类

```csharp
public enum TechCategory
{
    Agriculture,    // 农业
    Mining,         // 采矿
    Manufacturing,  // 制造
    Commerce,       // 商业
    Infrastructure, // 基础设施
    Military,       // 军事（如果有）
    Advanced        // 高级科技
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

```csharp
var agricultureTree = new TechTree
{
    Category = TechCategory.Agriculture,
    Technologies = new List<Technology>
    {
        new Technology
        {
            Id = "basic_farming",
            Name = "基础农业",
            Description = "解锁基础农场",
            Cost = 100,
            Prerequisites = new List<string>(),
            Unlocks = new List<string> { "farm" }
        },
        new Technology
        {
            Id = "irrigation",
            Name = "灌溉技术",
            Description = "提升农场产量30%",
            Cost = 200,
            Prerequisites = new List<string> { "basic_farming" },
            Effects = new Dictionary<string, float> { {"farm_yield", 0.3f} }
        },
        new Technology
        {
            Id = "fertilizer",
            Name = "化肥技术",
            Description = "提升农场产量50%",
            Cost = 400,
            Prerequisites = new List<string> { "irrigation" },
            Effects = new Dictionary<string, float> { {"farm_yield", 0.5f} }
        },
        new Technology
        {
            Id = "mechanized_farming",
            Name = "机械化农业",
            Description = "减少农场工人数50%",
            Cost = 800,
            Prerequisites = new List<string> { "fertilizer" },
            Effects = new Dictionary<string, float> { {"farm_workers", -0.5f} }
        }
    }
};
```

#### 采矿线

```csharp
var miningTree = new TechTree
{
    Category = TechCategory.Mining,
    Technologies = new List<Technology>
    {
        new Technology
        {
            Id = "basic_mining",
            Name = "基础采矿",
            Description = "解锁基础矿场",
            Cost = 100,
            Prerequisites = new List<string>(),
            Unlocks = new List<string> { "quarry", "iron_mine" }
        },
        new Technology
        {
            Id = "deep_mining",
            Name = "深层采矿",
            Description = "解锁稀有矿石开采",
            Cost = 300,
            Prerequisites = new List<string> { "basic_mining" },
            Unlocks = new List<string> { "rare_metal_mine" }
        },
        new Technology
        {
            Id = "blast_furnace",
            Name = "高炉技术",
            Description = "解锁钢铁厂",
            Cost = 500,
            Prerequisites = new List<string> { "deep_mining" },
            Unlocks = new List<string> { "steel_mill" }
        }
    }
};
```

#### 制造线

```csharp
var manufacturingTree = new TechTree
{
    Category = TechCategory.Manufacturing,
    Technologies = new List<Technology>
    {
        new Technology
        {
            Id = "basic_manufacturing",
            Name = "基础制造",
            Description = "解锁木材加工厂",
            Cost = 150,
            Prerequisites = new List<string>(),
            Unlocks = new List<string> { "lumber_mill" }
        },
        new Technology
        {
            Id = "assembly_line",
            Name = "流水线技术",
            Description = "提升制造效率40%",
            Cost = 400,
            Prerequisites = new List<string> { "basic_manufacturing" },
            Effects = new Dictionary<string, float> { {"manufacturing_efficiency", 0.4f} }
        },
        new Technology
        {
            Id = "automation",
            Name = "自动化技术",
            Description = "减少制造工人数50%",
            Cost = 800,
            Prerequisites = new List<string> { "assembly_line" },
            Effects = new Dictionary<string, float> { {"manufacturing_workers", -0.5f} }
        }
    }
};
```

### 科技研究系统

```csharp
public class ResearchSystem
{
    public Dictionary<string, Technology> ResearchedTechs;
    public Technology CurrentResearch;
    public float ResearchProgress;
    public float ResearchSpeed;

    public bool CanResearch(Technology tech)
    {
        // 检查前置科技
        foreach (var prereq in tech.Prerequisites)
        {
            if (!ResearchedTechs.ContainsKey(prereq))
                return false;
        }
        return true;
    }

    public void StartResearch(Technology tech)
    {
        if (CanResearch(tech))
        {
            CurrentResearch = tech;
            ResearchProgress = 0;
        }
    }

    public void UpdateResearch(float deltaTime)
    {
        if (CurrentResearch != null)
        {
            ResearchProgress += ResearchSpeed * deltaTime;
            if (ResearchProgress >= CurrentResearch.Cost)
            {
                CompleteResearch(CurrentResearch);
            }
        }
    }

    private void CompleteResearch(Technology tech)
    {
        ResearchedTechs[tech.Id] = tech;
        ApplyTechEffects(tech);
        CurrentResearch = null;
        ResearchProgress = 0;
    }
}
```

---

## 建筑解锁流程

```
满足前置条件 → 解锁建筑 → 消耗资源建造 → 建筑可使用
      ↓              ↓           ↓            ↓
   科技/等级      建筑列表     资源检查      功能激活
```

### 解锁条件类型

```csharp
public enum UnlockConditionType
{
    CityLevel,          // 城市等级
    Technology,         // 科技研究
    Population,         // 人口数量
    Resource,           // 资源数量
    Building,           // 特定建筑存在
    Quest,              // 完成特定任务
    Achievement         // 达成特定成就
}

public class UnlockCondition
{
    public UnlockConditionType Type;
    public string TargetId;
    public int RequiredValue;
}
```
