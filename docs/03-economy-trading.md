# 03 - 经济与交易系统

## 经济系统概述

方寸天地的经济系统分为三个层级：
1. **城市内部经济**: 自动运行的供需市场
2. **城市间交易**: 玩家发起的直接交易
3. **全局交易所**: 撮合交易的市场化平台

---

## 城市内部经济

### 供需平衡系统

```csharp
public class LocalMarket
{
    public Dictionary<string, ResourceDemand> Demands;
    public Dictionary<string, ResourceSupply> Supplies;
    public Dictionary<string, float> Prices;

    public void UpdatePrices()
    {
        foreach (var resource in Demands.Keys)
        {
            float demand = Demands[resource].TotalDemand;
            float supply = Supplies[resource].TotalSupply;
            float priceMultiplier = demand / supply;
            Prices[resource] = BasePrice[resource] * priceMultiplier;
        }
    }
}

public class ResourceDemand
{
    public float PopulationDemand;    // 人口需求
    public float IndustrialDemand;    // 工业需求
    public float ConstructionDemand;  // 建造需求
    public float TotalDemand => PopulationDemand + IndustrialDemand + ConstructionDemand;
}

public class ResourceSupply
{
    public float ProductionSupply;    // 生产供给
    public float ImportSupply;        // 进口供给
    public float TotalSupply => ProductionSupply + ImportSupply;
}
```

### 价格机制

```
价格 = 基础价格 × (需求 / 供给) × 市场情绪系数
```

- **基础价格**: 每种资源的默认价格
- **供需比**: 需求越高价格越高，供给越高价格越低
- **市场情绪**: 随机波动，模拟市场不确定性

### 价格限制

```csharp
public class PriceController
{
    public float MinPriceRatio = 0.3f;   // 最低价格为基础价格的30%
    public float MaxPriceRatio = 3.0f;   // 最高价格为基础价格的300%
    public float PriceStability = 0.1f;  // 每次更新最大变化幅度

    public float ClampPrice(float basePrice, float currentPrice)
    {
        float min = basePrice * MinPriceRatio;
        float max = basePrice * MaxPriceRatio;
        return Mathf.Clamp(currentPrice, min, max);
    }
}
```

### 自动交易规则

城市内部的自动交易遵循以下规则：

1. **建筑自动购买原料**: 当库存低于阈值时自动采购
2. **建筑自动出售产品**: 当库存高于阈值时自动出售
3. **价格影响决策**: 价格过高时减少购买，价格过低时减少出售
4. **库存管理**: 保持合理的库存水平

```csharp
public class AutoTradeSystem
{
    public float BuyThreshold = 0.3f;   // 库存低于30%时购买
    public float SellThreshold = 0.8f;  // 库存高于80%时出售
    public float PriceSensitivity = 0.5f; // 价格敏感度

    public void ProcessAutoTrade(BuildingData building)
    {
        foreach (var resource in building.InputResources)
        {
            float stockRatio = GetStockRatio(building, resource.Key);
            if (stockRatio < BuyThreshold)
            {
                float price = GetResourcePrice(resource.Key);
                if (price < GetMaxAcceptablePrice(resource.Key))
                {
                    PurchaseResource(resource.Key, resource.Value);
                }
            }
        }

        foreach (var resource in building.OutputResources)
        {
            float stockRatio = GetStockRatio(building, resource.Key);
            if (stockRatio > SellThreshold)
            {
                SellResource(resource.Key, resource.Value);
            }
        }
    }
}
```

---

## 城市间交易系统

### 交易发起

玩家可以向其他玩家发起交易请求：

```csharp
public class TradeOffer
{
    public string Id;
    public string SenderCityId;
    public string ReceiverCityId;
    public DateTime CreatedAt;
    public DateTime ExpiresAt;

    // 交易内容
    public Dictionary<string, int> Offering;   // 提供的资源
    public Dictionary<string, int> Requesting; // 请求的资源

    // 交易状态
    public TradeStatus Status;
    public string Message;  // 交易留言
}

public enum TradeStatus
{
    Pending,    // 等待对方响应
    Accepted,   // 已接受
    Rejected,   // 已拒绝
    Cancelled,  // 已取消
    Expired,    // 已过期
    Completed   // 已完成
}
```

### 交易流程

```
发起交易 → 对方收到通知 → 接受/拒绝/还价 → 确认交易 → 资源转移
```

1. **发起交易**
   - 选择交易对象
   - 设置提供的资源
   - 设置请求的资源
   - 添加交易留言

2. **交易响应**
   - 接受: 双方资源交换
   - 拒绝: 交易取消
   - 还价: 修改交易条件重新发起

3. **交易完成**
   - 双方资源自动转移
   - 交易记录保存

### 交易限制

```csharp
public class TradeRestrictions
{
    public int MaxActiveTrades = 10;        // 最大同时进行交易数
    public float TradeTaxRate = 0.05f;      // 交易税率 5%
    public int TradeCooldown = 300;         // 交易冷却时间（秒）
    public int MaxTradeDistance = 1000;      // 最大交易距离（格子数）

    public bool CanTrade(string cityA, string cityB)
    {
        return GetDistance(cityA, cityB) <= MaxTradeDistance
            && GetActiveTrades(cityA) < MaxActiveTrades
            && GetActiveTrades(cityB) < MaxActiveTrades;
    }
}
```

---

## 全局交易所系统

### 交易所概述

全局交易所是一个市场化平台，所有玩家可以在这里挂单买卖资源。

### 挂单系统

```csharp
public class MarketOrder
{
    public string Id;
    public string CityId;
    public OrderType Type;          // Buy 或 Sell
    public string ResourceId;
    public int Quantity;
    public float PricePerUnit;
    public DateTime CreatedAt;
    public DateTime ExpiresAt;
    public OrderStatus Status;
}

public enum OrderType
{
    Buy,    // 买单
    Sell    // 卖单
}

public enum OrderStatus
{
    Open,       // 挂单中
    Partial,    // 部分成交
    Filled,     // 完全成交
    Cancelled   // 已取消
}
```

### 撮合引擎

```csharp
public class MatchingEngine
{
    public List<MarketOrder> BuyOrders;
    public List<MarketOrder> SellOrders;

    public void MatchOrders()
    {
        // 按价格排序
        BuyOrders.Sort((a, b) => b.PricePerUnit.CompareTo(a.PricePerUnit));
        SellOrders.Sort((a, b) => a.PricePerUnit.CompareTo(b.PricePerUnit));

        while (BuyOrders.Count > 0 && SellOrders.Count > 0)
        {
            var bestBuy = BuyOrders[0];
            var bestSell = SellOrders[0];

            if (bestBuy.PricePerUnit >= bestSell.PricePerUnit)
            {
                ExecuteTrade(bestBuy, bestSell);
            }
            else
            {
                break; // 没有匹配的订单
            }
        }
    }

    private void ExecuteTrade(MarketOrder buy, MarketOrder sell)
    {
        float tradePrice = (buy.PricePerUnit + sell.PricePerUnit) / 2;
        int tradeQuantity = Mathf.Min(buy.Quantity, sell.Quantity);

        // 执行交易
        TransferResources(sell.CityId, buy.CityId, sell.ResourceId, tradeQuantity);
        TransferFunds(buy.CityId, sell.CityId, tradePrice * tradeQuantity);

        // 更新订单
        buy.Quantity -= tradeQuantity;
        sell.Quantity -= tradeQuantity;

        if (buy.Quantity == 0) buy.Status = OrderStatus.Filled;
        if (sell.Quantity == 0) sell.Status = OrderStatus.Filled;
    }
}
```

### 市场信息

```csharp
public class MarketInfo
{
    public Dictionary<string, float> CurrentPrices;      // 当前价格
    public Dictionary<string, float> PriceHistory24h;    // 24小时价格
    public Dictionary<string, float> PriceChange24h;     // 24小时涨跌幅
    public Dictionary<string, int> Volume24h;            // 24小时成交量
    public Dictionary<string, int> OpenOrders;           // 挂单数量
}
```

### 交易所费用

```csharp
public class ExchangeFees
{
    public float MakerFee = 0.001f;   // 挂单方手续费 0.1%
    public float TakerFee = 0.002f;   // 吃单方手续费 0.2%
    public float WithdrawalFee = 0.005f; // 提现手续费 0.5%

    public float CalculateFee(OrderType type, float amount)
    {
        return type == OrderType.Buy ? amount * TakerFee : amount * MakerFee;
    }
}
```

---

## 货币系统

### 货币类型

```csharp
public enum CurrencyType
{
    Gold,       // 金币 - 主要货币
    Diamond,    // 钻石 - 高级货币（可内购）
    Credit      // 信用点 - 交易专用
}
```

### 货币获取途径

| 货币 | 获取方式 | 用途 |
|------|---------|------|
| 金币 | 出售资源、完成任务、税收 | 购买资源、建造建筑 |
| 钻石 | 内购、成就奖励 | 加速建造、购买特殊物品 |
| 信用点 | 交易所得、交易所收益 | 交易所交易专用 |

### 经济平衡

```csharp
public class EconomyBalancer
{
    public float InflationRate = 0.001f;      // 通胀率 0.1%/天
    public float MoneySinkRatio = 0.3f;       // 货币消耗比例
    public float MoneySourceRatio = 0.7f;     // 货币产出比例

    // 货币水龙头（来源）
    public float ResourceSales;      // 资源出售
    public float QuestRewards;       // 任务奖励
    public float TaxIncome;          // 税收收入

    // 货币水池（消耗）
    public float BuildingCosts;      // 建造成本
    public float UpgradeCosts;       // 升级成本
    public float TradeFees;          // 交易手续费
    public float MaintenanceCosts;   // 维护成本
}
```

---

## 系统间接口

### 本地市场 ↔ 资源系统

```csharp
public interface ILocalMarketResource
{
    float GetResourcePrice(string resourceId);
    bool BuyFromMarket(string resourceId, int quantity);
    bool SellToMarket(string resourceId, int quantity);
    Dictionary<string, float> GetAllPrices();
}
```

### 交易所 ↔ 资源系统

```csharp
public interface IExchangeResource
{
    bool PlaceBuyOrder(string resourceId, int quantity, float price);
    bool PlaceSellOrder(string resourceId, int quantity, float price);
    bool CancelOrder(string orderId);
    List<MarketOrder> GetMyOrders();
}
```

### 交易系统 ↔ 网络系统

```csharp
public interface ITradeNetwork
{
    void SendTradeOffer(TradeOffer offer);
    void RespondToTrade(string offerId, TradeStatus response);
    List<TradeOffer> GetPendingOffers();
    void SyncMarketData();
}
```
