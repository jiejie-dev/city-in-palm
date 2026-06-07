# 03 - 经济与交易系统

## 经济系统概述

方寸天地的经济系统分为三个层级：
1. **城市内部经济**: 自动运行的供需市场
2. **城市间交易**: 玩家发起的直接交易
3. **全局交易所**: 撮合交易的市场化平台

---

## 城市内部经济

### 供需平衡系统

```gdscript
class_name LocalMarket
extends RefCounted

var demands: Dictionary = {}
var supplies: Dictionary = {}
var prices: Dictionary = {}
var base_prices: Dictionary = {}

func update_prices() -> void:
	for resource_id in demands.keys():
		var demand: ResourceDemand = demands[resource_id]
		var supply: ResourceSupply = supplies.get(resource_id, ResourceSupply.new())
		var total_supply := maxf(supply.total_supply(), 0.01)
		var price_multiplier := demand.total_demand() / total_supply
		prices[resource_id] = float(base_prices.get(resource_id, 1.0)) * price_multiplier

class ResourceDemand:
	var population_demand: float = 0.0    # 人口需求
	var industrial_demand: float = 0.0    # 工业需求
	var construction_demand: float = 0.0  # 建造需求

	func total_demand() -> float:
		return population_demand + industrial_demand + construction_demand

class ResourceSupply:
	var production_supply: float = 0.0    # 生产供给
	var import_supply: float = 0.0        # 进口供给

	func total_supply() -> float:
		return production_supply + import_supply
```

### 价格机制

```
价格 = 基础价格 × (需求 / 供给) × 市场情绪系数
```

- **基础价格**: 每种资源的默认价格
- **供需比**: 需求越高价格越高，供给越高价格越低
- **市场情绪**: 随机波动，模拟市场不确定性

### 价格限制

```gdscript
class_name PriceController
extends RefCounted

var min_price_ratio: float = 0.3   # 最低价格为基础价格的30%
var max_price_ratio: float = 3.0   # 最高价格为基础价格的300%
var price_stability: float = 0.1   # 每次更新最大变化幅度

func clamp_price(base_price: float, current_price: float) -> float:
	var min_price := base_price * min_price_ratio
	var max_price := base_price * max_price_ratio
	return clampf(current_price, min_price, max_price)
```

### 自动交易规则

城市内部的自动交易遵循以下规则：

1. **建筑自动购买原料**: 当库存低于阈值时自动采购
2. **建筑自动出售产品**: 当库存高于阈值时自动出售
3. **价格影响决策**: 价格过高时减少购买，价格过低时减少出售
4. **库存管理**: 保持合理的库存水平

```gdscript
class_name AutoTradeSystem
extends Node

var buy_threshold: float = 0.3       # 库存低于30%时购买
var sell_threshold: float = 0.8      # 库存高于80%时出售
var price_sensitivity: float = 0.5   # 价格敏感度

func process_auto_trade(building: BuildingData) -> void:
	for resource_id in building.input_resources.keys():
		var stock_ratio := _get_stock_ratio(building, resource_id)
		if stock_ratio < buy_threshold:
			var price := _get_resource_price(resource_id)
			if price < _get_max_acceptable_price(resource_id):
				_purchase_resource(resource_id, int(building.input_resources[resource_id]))

	for resource_id in building.output_resources.keys():
		var stock_ratio := _get_stock_ratio(building, resource_id)
		if stock_ratio > sell_threshold:
			_sell_resource(resource_id, int(building.output_resources[resource_id]))

func _get_stock_ratio(building: BuildingData, resource_id: StringName) -> float:
	return 0.0

func _get_resource_price(resource_id: StringName) -> float:
	return ResourceManager.get_resource_price(resource_id)

func _get_max_acceptable_price(resource_id: StringName) -> float:
	return _get_resource_price(resource_id) * (1.0 + price_sensitivity)

func _purchase_resource(resource_id: StringName, amount: int) -> void:
	pass

func _sell_resource(resource_id: StringName, amount: int) -> void:
	pass
```

---

## 城市间交易系统

### 交易发起

玩家可以向其他玩家发起交易请求：

```gdscript
class_name TradeOffer
extends Resource

enum TradeStatus {
	PENDING,    # 等待对方响应
	ACCEPTED,   # 已接受
	REJECTED,   # 已拒绝
	CANCELLED,  # 已取消
	EXPIRED,    # 已过期
	COMPLETED   # 已完成
}

@export var id: StringName
@export var sender_city_id: StringName
@export var receiver_city_id: StringName
@export var created_at: int = 0   # Unix 时间戳
@export var expires_at: int = 0   # Unix 时间戳

# 交易内容
@export var offering: Dictionary = {}    # 提供的资源
@export var requesting: Dictionary = {}  # 请求的资源

# 交易状态
@export var status: TradeStatus = TradeStatus.PENDING
@export_multiline var message: String = ""  # 交易留言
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

```gdscript
class_name TradeRestrictions
extends RefCounted

var max_active_trades: int = 10       # 最大同时进行交易数
var trade_tax_rate: float = 0.05      # 交易税率 5%
var trade_cooldown: int = 300         # 交易冷却时间（秒）
var max_trade_distance: int = 1000    # 最大交易距离（格子数）

func can_trade(city_a: StringName, city_b: StringName) -> bool:
	return (
		_get_distance(city_a, city_b) <= max_trade_distance
		and _get_active_trades(city_a) < max_active_trades
		and _get_active_trades(city_b) < max_active_trades
	)

func _get_distance(city_a: StringName, city_b: StringName) -> int:
	return 0

func _get_active_trades(city_id: StringName) -> int:
	return 0
```

---

## 全局交易所系统

### 交易所概述

全局交易所是一个市场化平台，所有玩家可以在这里挂单买卖资源。

### 挂单系统

```gdscript
class_name MarketOrder
extends Resource

enum OrderType {
	BUY,    # 买单
	SELL    # 卖单
}

enum OrderStatus {
	OPEN,       # 挂单中
	PARTIAL,    # 部分成交
	FILLED,     # 完全成交
	CANCELLED   # 已取消
}

@export var id: StringName
@export var city_id: StringName
@export var type: OrderType = OrderType.BUY
@export var resource_id: StringName
@export var quantity: int = 0
@export var price_per_unit: float = 0.0
@export var created_at: int = 0
@export var expires_at: int = 0
@export var status: OrderStatus = OrderStatus.OPEN
```

### 撮合引擎

```gdscript
class_name MatchingEngine
extends RefCounted

var buy_orders: Array[MarketOrder] = []
var sell_orders: Array[MarketOrder] = []

func match_orders() -> void:
	# 按价格排序
	buy_orders.sort_custom(func(a: MarketOrder, b: MarketOrder) -> bool:
		return a.price_per_unit > b.price_per_unit
	)
	sell_orders.sort_custom(func(a: MarketOrder, b: MarketOrder) -> bool:
		return a.price_per_unit < b.price_per_unit
	)

	while buy_orders.size() > 0 and sell_orders.size() > 0:
		var best_buy := buy_orders[0]
		var best_sell := sell_orders[0]

		if best_buy.price_per_unit >= best_sell.price_per_unit:
			_execute_trade(best_buy, best_sell)
		else:
			break # 没有匹配的订单

func _execute_trade(buy: MarketOrder, sell: MarketOrder) -> void:
	var trade_price := (buy.price_per_unit + sell.price_per_unit) / 2.0
	var trade_quantity := mini(buy.quantity, sell.quantity)

	# 执行交易
	_transfer_resources(sell.city_id, buy.city_id, sell.resource_id, trade_quantity)
	_transfer_funds(buy.city_id, sell.city_id, trade_price * trade_quantity)

	# 更新订单
	buy.quantity -= trade_quantity
	sell.quantity -= trade_quantity

	if buy.quantity == 0:
		buy.status = MarketOrder.OrderStatus.FILLED
	if sell.quantity == 0:
		sell.status = MarketOrder.OrderStatus.FILLED

func _transfer_resources(from_city: StringName, to_city: StringName, resource_id: StringName, quantity: int) -> void:
	pass

func _transfer_funds(from_city: StringName, to_city: StringName, amount: float) -> void:
	pass
```

### 市场信息

```gdscript
class_name MarketInfo
extends Resource

@export var current_prices: Dictionary = {}     # 当前价格
@export var price_history_24h: Dictionary = {}   # 24小时价格
@export var price_change_24h: Dictionary = {}    # 24小时涨跌幅
@export var volume_24h: Dictionary = {}          # 24小时成交量
@export var open_orders: Dictionary = {}         # 挂单数量
```

### 交易所费用

```gdscript
class_name ExchangeFees
extends RefCounted

var maker_fee: float = 0.001      # 挂单方手续费 0.1%
var taker_fee: float = 0.002      # 吃单方手续费 0.2%
var withdrawal_fee: float = 0.005 # 提现手续费 0.5%

func calculate_fee(type: MarketOrder.OrderType, amount: float) -> float:
	return amount * taker_fee if type == MarketOrder.OrderType.BUY else amount * maker_fee
```

---

## 货币系统

### 货币类型

```gdscript
enum CurrencyType {
	GOLD,       # 金币 - 主要货币
	DIAMOND,    # 钻石 - 高级货币（可内购）
	CREDIT      # 信用点 - 交易专用
}
```

### 货币获取途径

| 货币 | 获取方式 | 用途 |
|------|---------|------|
| 金币 | 出售资源、完成任务、税收 | 购买资源、建造建筑 |
| 钻石 | 内购、成就奖励 | 加速建造、购买特殊物品 |
| 信用点 | 交易所得、交易所收益 | 交易所交易专用 |

### 经济平衡

```gdscript
class_name EconomyBalancer
extends Resource

@export var inflation_rate: float = 0.001       # 通胀率 0.1%/天
@export var money_sink_ratio: float = 0.3       # 货币消耗比例
@export var money_source_ratio: float = 0.7     # 货币产出比例

# 货币水龙头（来源）
var resource_sales: float = 0.0       # 资源出售
var quest_rewards: float = 0.0        # 任务奖励
var tax_income: float = 0.0           # 税收收入

# 货币水池（消耗）
var building_costs: float = 0.0       # 建造成本
var upgrade_costs: float = 0.0        # 升级成本
var trade_fees: float = 0.0           # 交易手续费
var maintenance_costs: float = 0.0    # 维护成本
```

---

## 系统间接口

### 本地市场 ↔ 资源系统

```gdscript
class_name LocalMarketResource
extends RefCounted

func get_resource_price(resource_id: StringName) -> float:
	push_error("get_resource_price() 需要由具体系统实现")
	return 0.0

func buy_from_market(resource_id: StringName, quantity: int) -> bool:
	push_error("buy_from_market() 需要由具体系统实现")
	return false

func sell_to_market(resource_id: StringName, quantity: int) -> bool:
	push_error("sell_to_market() 需要由具体系统实现")
	return false

func get_all_prices() -> Dictionary:
	push_error("get_all_prices() 需要由具体系统实现")
	return {}
```

### 交易所 ↔ 资源系统

```gdscript
class_name ExchangeResource
extends RefCounted

func place_buy_order(resource_id: StringName, quantity: int, price: float) -> bool:
	push_error("place_buy_order() 需要由具体系统实现")
	return false

func place_sell_order(resource_id: StringName, quantity: int, price: float) -> bool:
	push_error("place_sell_order() 需要由具体系统实现")
	return false

func cancel_order(order_id: StringName) -> bool:
	push_error("cancel_order() 需要由具体系统实现")
	return false

func get_my_orders() -> Array[MarketOrder]:
	push_error("get_my_orders() 需要由具体系统实现")
	return []
```

### 交易系统 ↔ 网络系统

```gdscript
class_name TradeNetwork
extends RefCounted

func send_trade_offer(offer: TradeOffer) -> void:
	push_error("send_trade_offer() 需要由具体系统实现")

func respond_to_trade(offer_id: StringName, response: TradeOffer.TradeStatus) -> void:
	push_error("respond_to_trade() 需要由具体系统实现")

func get_pending_offers() -> Array[TradeOffer]:
	push_error("get_pending_offers() 需要由具体系统实现")
	return []

func sync_market_data() -> void:
	push_error("sync_market_data() 需要由具体系统实现")
```
