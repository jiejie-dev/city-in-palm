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

```csharp
public enum TileType
{
    Empty,          // 空地
    Plain,          // 平原
    Forest,         // 森林
    Mountain,       // 山地
    Water,          // 水域
    Desert,         // 沙漠
    Farmland,       // 农田
    Road,           // 道路
    Building        // 已有建筑
}
```

### 地形属性

```csharp
public class TileProperties
{
    public float BuildSpeed;      // 建造速度加成 (0.5 - 2.0)
    public float ResourceBonus;   // 资源产出加成
    public bool CanBuild;         // 是否可建造
    public int MaxBuildingSize;   // 最大建筑占用格子数
    public MovementCost;          // 移动消耗
}
```

### 网格坐标系统

```csharp
public struct GridPosition
{
    public int X;
    public int Y;

    // 世界坐标转换
    public Vector3 ToWorldPosition()
    {
        return new Vector3(X * CELL_SIZE, 0, Y * CELL_SIZE);
    }

    // 从世界坐标转换
    public static GridPosition FromWorldPosition(Vector3 worldPos)
    {
        return new GridPosition(
            Mathf.FloorToInt(worldPos.x / CELL_SIZE),
            Mathf.FloorToInt(worldPos.z / CELL_SIZE)
        );
    }
}
```

---

## 建造系统

### 建筑分类

```csharp
public enum BuildingCategory
{
    Residential,    // 住宅
    Commercial,     // 商业
    Industrial,     // 工业
    Service,        // 公共服务
    Special,        // 特殊建筑
    Infrastructure  // 基础设施
}
```

### 建筑尺寸

```csharp
public enum BuildingSize
{
    Small,    // 1×1 格子
    Medium,   // 2×2 格子
    Large,    // 3×3 格子
    Huge      // 4×4 或更大
}
```

### 建筑数据结构

```csharp
public class BuildingData
{
    public string Id;
    public string Name;
    public string Description;
    public BuildingCategory Category;
    public BuildingSize Size;
    public GridPosition Position;

    // 建造需求
    public Dictionary<string, int> BuildCost;
    public float BuildTime;

    // 解锁条件
    public int RequiredCityLevel;
    public List<string> RequiredTechnologies;

    // 运营属性
    public int MaxWorkers;
    public int CurrentWorkers;
    public float Efficiency;

    // 资源相关
    public Dictionary<string, int> InputResources;   // 消耗
    public Dictionary<string, int> OutputResources;  // 产出

    // 等级系统
    public int Level;
    public int MaxLevel;
    public Dictionary<string, int> UpgradeCost;
}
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

```csharp
public class UpgradeSystem
{
    public bool CanUpgrade(BuildingData building)
    {
        return building.Level < building.MaxLevel
            && HasEnoughResources(building.UpgradeCost)
            && MeetsRequirements(building);
    }

    public void Upgrade(BuildingData building)
    {
        building.Level++;
        UpdateBuildingStats(building);
        ApplyUpgradeEffects(building);
    }
}
```

---

## 资源系统

### 资源分类

```csharp
public enum ResourceType
{
    Basic,      // 基础资源
    Processed,  // 加工资源
    Advanced,   // 高级商品
    Rare,       // 稀有资源
    Special     // 特殊资源
}
```

### 资源列表

#### 基础资源 (Basic)
| 资源 | 获取方式 | 用途 |
|------|---------|------|
| 木材 | 伐木场 | 建筑材料、加工原料 |
| 石材 | 采石场 | 建筑材料、加工原料 |
| 铁矿 | 铁矿场 | 金属加工原料 |
| 食物 | 农场/渔场 | 人口维持、加工原料 |
| 水 | 水井/水厂 | 人口维持、工业用水 |
| 能源 | 发电厂 | 建筑运营 |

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

```csharp
public class ResourceStorage
{
    public Dictionary<string, int> CurrentResources;
    public Dictionary<string, int> MaxCapacity;

    public bool CanAdd(string resourceId, int amount)
    {
        int current = CurrentResources.GetValueOrDefault(resourceId, 0);
        int max = MaxCapacity.GetValueOrDefault(resourceId, 0);
        return current + amount <= max;
    }

    public bool CanRemove(string resourceId, int amount)
    {
        int current = CurrentResources.GetValueOrDefault(resourceId, 0);
        return current >= amount;
    }
}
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

```csharp
public class ProductionChain
{
    public string Id;
    public string Name;
    public List<ProductionStep> Steps;
}

public class ProductionStep
{
    public string BuildingId;           // 生产建筑
    public Dictionary<string, int> Input;  // 输入资源
    public Dictionary<string, int> Output; // 输出资源
    public float ProductionTime;        // 生产时间
    public float Efficiency;            // 效率（受多种因素影响）
}
```

### 生产效率影响因素

1. **工人数量**: 满员工作时效率最高
2. **资源供应**: 原料充足时才能持续生产
3. **科技加成**: 相关科技提升生产效率
4. **相邻加成**: 某些建筑组合有加成效果
5. **地形加成**: 特定地形提升特定生产

### 生产链示例

```csharp
// 家具生产链
var furnitureChain = new ProductionChain
{
    Id = "furniture",
    Name = "家具生产",
    Steps = new List<ProductionStep>
    {
        new ProductionStep
        {
            BuildingId = "lumber_mill",
            Input = new Dictionary<string, int> { {"wood", 10} },
            Output = new Dictionary<string, int> { {"lumber", 5} },
            ProductionTime = 2.0f
        },
        new ProductionStep
        {
            BuildingId = "furniture_factory",
            Input = new Dictionary<string, int> { {"lumber", 5}, {"metal", 2} },
            Output = new Dictionary<string, int> { {"furniture", 2} },
            ProductionTime = 3.0f
        }
    }
};
```

---

## 系统间接口

### 网格系统 ↔ 建造系统

```csharp
public interface IGridBuildSystem
{
    bool CanPlaceBuilding(GridPosition pos, BuildingSize size);
    void PlaceBuilding(GridPosition pos, BuildingData building);
    void RemoveBuilding(GridPosition pos);
    BuildingData GetBuildingAt(GridPosition pos);
}
```

### 建造系统 ↔ 资源系统

```csharp
public interface IBuildResourceSystem
{
    bool HasBuildCost(Dictionary<string, int> cost);
    void DeductBuildCost(Dictionary<string, int> cost);
    void RefundBuildCost(Dictionary<string, int> cost);
}
```

### 资源系统 ↔ 生产链系统

```csharp
public interface IResourceProductionSystem
{
    bool HasResources(Dictionary<string, int> resources);
    void ConsumeResources(Dictionary<string, int> resources);
    void AddResources(Dictionary<string, int> resources);
    bool CanStoreResources(Dictionary<string, int> resources);
}
```
