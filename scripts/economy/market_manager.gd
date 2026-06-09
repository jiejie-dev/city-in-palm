extends Node
## 本地市场管理器 - 供需定价与自动交易

const ResourceDemandScript = preload("res://scripts/economy/resource_demand.gd")
const ResourceSupplyScript = preload("res://scripts/economy/resource_supply.gd")

var auto_trade_enabled: bool = true
var buy_threshold: float = 0.3
var sell_threshold: float = 0.8
var price_sensitivity: float = 0.5
var price_stability: float = 0.1
var market_sentiment: float = 1.0

var _prices: Dictionary = {}
var _base_prices: Dictionary = {}
var _demands: Dictionary = {}  # resource_id -> ResourceDemand
var _supplies: Dictionary = {}  # resource_id -> ResourceSupply
var _update_timer: float = 0.0


func _ready() -> void:
	_init_base_prices()
	EventSystem.subscribe(GameEvents.RESOURCE_CHANGED, _on_resource_changed)
	EventSystem.subscribe(GameEvents.BUILDING_PLACED, _on_building_changed)
	EventSystem.subscribe(GameEvents.BUILDING_REMOVED, _on_building_changed)
	EventSystem.subscribe(GameEvents.BUILDING_COMPLETED, _on_building_changed)


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.RESOURCE_CHANGED, _on_resource_changed)
	EventSystem.unsubscribe(GameEvents.BUILDING_PLACED, _on_building_changed)
	EventSystem.unsubscribe(GameEvents.BUILDING_REMOVED, _on_building_changed)
	EventSystem.unsubscribe(GameEvents.BUILDING_COMPLETED, _on_building_changed)


func reset() -> void:
	_init_base_prices()
	_demands.clear()
	_supplies.clear()
	_update_timer = 0.0
	market_sentiment = 1.0


func _process(delta: float) -> void:
	if GameManager.current_state != Constants.GameState.PLAYING:
		return

	_update_timer += delta
	if _update_timer >= Constants.MARKET_UPDATE_INTERVAL:
		_update_timer = 0.0
		update_market()


func update_market() -> void:
	_aggregate_supply_demand()
	_update_prices()
	if auto_trade_enabled:
		_process_auto_trade()

	EventSystem.publish(GameEvents.MARKET_UPDATE, get_market_snapshot())


func get_resource_price(resource_id: String) -> float:
	if _prices.has(resource_id):
		return float(_prices[resource_id])
	if _base_prices.has(resource_id):
		return float(_base_prices[resource_id])
	return 1.0


func get_all_prices() -> Dictionary:
	return _prices.duplicate()


func buy_from_market(resource_id: String, amount: int) -> bool:
	if amount <= 0:
		return false

	var config := _get_resource_config(resource_id)
	if config and not config.is_tradeable:
		return false

	var unit_price := get_resource_price(resource_id)
	var total_cost := int(ceil(unit_price * float(amount)))
	if not ResourceManager.has_enough_resource(ResourceData.Ids.GOLD, total_cost):
		return false

	ResourceManager.remove_resource(ResourceData.Ids.GOLD, total_cost)
	var added := ResourceManager.add_resource(resource_id, amount)
	if added <= 0:
		ResourceManager.add_resource(ResourceData.Ids.GOLD, total_cost)
		return false

	EventSystem.publish(GameEvents.PRICE_CHANGED, {
		"resource_id": resource_id,
		"price": unit_price,
		"action": "buy",
		"amount": added,
	})
	return true


func sell_to_market(resource_id: String, amount: int) -> bool:
	if amount <= 0:
		return false

	var config := _get_resource_config(resource_id)
	if config and not config.is_tradeable:
		return false

	if not ResourceManager.has_enough_resource(resource_id, amount):
		return false

	var unit_price := get_resource_price(resource_id)
	var revenue := int(floor(unit_price * float(amount) * (1.0 - Constants.TRADE_TAX_RATE)))
	ResourceManager.remove_resource(resource_id, amount)
	if revenue > 0:
		ResourceManager.add_resource(ResourceData.Ids.GOLD, revenue)

	EventSystem.publish(GameEvents.PRICE_CHANGED, {
		"resource_id": resource_id,
		"price": unit_price,
		"action": "sell",
		"amount": amount,
		"revenue": revenue,
	})
	return true


func get_market_snapshot() -> Dictionary:
	var items: Array = []
	for resource_id in _base_prices.keys():
		var demand := _get_demand(resource_id)
		var supply := _get_supply(resource_id)
		items.append({
			"resource_id": resource_id,
			"display_name": _get_resource_display_name(resource_id),
			"price": get_resource_price(resource_id),
			"base_price": _base_prices.get(resource_id, 1.0),
			"demand": demand.total_demand(),
			"supply": supply.total_supply(),
			"stock": ResourceManager.get_resource_amount(resource_id),
			"max_stock": ResourceManager.get_resource_max_amount(resource_id),
		})

	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("price", 0.0)) > float(b.get("price", 0.0))
	)

	return {
		"prices": _prices.duplicate(),
		"sentiment": market_sentiment,
		"items": items,
	}


func get_market_save_data() -> Dictionary:
	return {
		"prices": _prices.duplicate(),
		"sentiment": market_sentiment,
		"auto_trade_enabled": auto_trade_enabled,
	}


func load_from_dict(data: Dictionary) -> void:
	_init_base_prices()
	for resource_id in data.get("prices", {}):
		_prices[str(resource_id)] = float(data["prices"][resource_id])
	market_sentiment = float(data.get("sentiment", 1.0))
	auto_trade_enabled = bool(data.get("auto_trade_enabled", true))


func _init_base_prices() -> void:
	_prices.clear()
	_base_prices.clear()

	var dir_path := "res://resources/resources/"
	if not DirAccess.dir_exists_absolute(dir_path):
		return

	var dir := DirAccess.open(dir_path)
	if not dir:
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.ends_with(".tres"):
			var resource = load(dir_path + file_name)
			if resource is ResourceData:
				var config: ResourceData = resource
				if config.id != "":
					_base_prices[config.id] = config.base_price
					_prices[config.id] = config.base_price
		file_name = dir.get_next()
	dir.list_dir_end()


func _aggregate_supply_demand() -> void:
	_demands.clear()
	_supplies.clear()

	for resource_id in _base_prices.keys():
		var demand := ResourceDemandScript.new()
		var supply := ResourceSupplyScript.new()

		var stock := ResourceManager.get_resource_amount(resource_id)
		var max_stock := maxi(ResourceManager.get_resource_max_amount(resource_id), 1)
		var stock_ratio := float(stock) / float(max_stock)
		if stock_ratio < buy_threshold:
			demand.industrial_demand += float(max_stock - stock) * 0.1
		if stock_ratio > sell_threshold:
			supply.production_supply += float(stock) * 0.05

		var record := ResourceManager.get_production_record(resource_id)
		if record:
			supply.production_supply += float(record.production_rate) * 0.01

		demand.population_demand += float(GameManager.population) * 0.01 * _get_population_demand_weight(resource_id)
		_add_building_trade_demand(resource_id, demand, supply)

		_demands[resource_id] = demand
		_supplies[resource_id] = supply


func _add_building_trade_demand(resource_id: String, demand: ResourceDemand, supply: ResourceSupply) -> void:
	for building in BuildingManager.get_all_buildings().values():
		if not building.is_active:
			continue
		var config := BuildingDatabase.get_building_config(building.config_id)
		if not config:
			continue

		for input in config.input_resources:
			if str(input.get("resource_id", "")) == resource_id:
				demand.industrial_demand += float(input.get("amount_per_cycle", 0))

		for output in config.output_resources:
			if str(output.get("resource_id", "")) == resource_id:
				supply.production_supply += float(output.get("amount_per_cycle", 0))


func _update_prices() -> void:
	market_sentiment = clampf(market_sentiment + randf_range(-0.05, 0.05), 0.85, 1.15)

	for resource_id in _base_prices.keys():
		var base_price := float(_base_prices[resource_id])
		var demand := _get_demand(resource_id)
		var supply := _get_supply(resource_id)
		var total_demand := maxf(demand.total_demand(), 0.01)
		var total_supply := maxf(supply.total_supply(), 0.01)
		var target_price := base_price * (total_demand / total_supply) * market_sentiment
		target_price = _clamp_price(base_price, target_price)

		var current_price := get_resource_price(resource_id)
		var max_change := base_price * price_stability
		var new_price := clampf(
			lerpf(current_price, target_price, 0.35),
			current_price - max_change,
			current_price + max_change
		)
		new_price = _clamp_price(base_price, new_price)
		_prices[resource_id] = new_price


func _process_auto_trade() -> void:
	for resource_id in _base_prices.keys():
		var config := _get_resource_config(resource_id)
		if config and not config.is_tradeable:
			continue

		var stock_ratio := ResourceManager.get_resource_usage_ratio(resource_id)
		var price := get_resource_price(resource_id)
		var base_price := float(_base_prices.get(resource_id, price))

		if stock_ratio < buy_threshold and price < base_price * (1.0 + price_sensitivity):
			var deficit := int(
				(ResourceManager.get_resource_max_amount(resource_id) * buy_threshold)
				- ResourceManager.get_resource_amount(resource_id)
			)
			if deficit > 0:
				buy_from_market(resource_id, mini(deficit, 20))

		if stock_ratio > sell_threshold and price > base_price * (1.0 - price_sensitivity * 0.5):
			var surplus := ResourceManager.get_resource_amount(resource_id) - int(
				ResourceManager.get_resource_max_amount(resource_id) * sell_threshold
			)
			if surplus > 0:
				sell_to_market(resource_id, mini(surplus, 20))


func _clamp_price(base_price: float, price: float) -> float:
	return clampf(price, base_price * Constants.PRICE_MIN_RATIO, base_price * Constants.PRICE_MAX_RATIO)


func _get_demand(resource_id: String) -> ResourceDemand:
	if _demands.has(resource_id):
		return _demands[resource_id]
	return ResourceDemandScript.new()


func _get_supply(resource_id: String) -> ResourceSupply:
	if _supplies.has(resource_id):
		return _supplies[resource_id]
	return ResourceSupplyScript.new()


func _get_population_demand_weight(resource_id: String) -> float:
	match resource_id:
		ResourceData.Ids.FOOD, ResourceData.Ids.WATER:
			return 1.0
		ResourceData.Ids.ENERGY:
			return 0.5
		_:
			return 0.1


func _get_resource_config(resource_id: String) -> ResourceData:
	var file_path := "res://resources/resources/%s.tres" % resource_id
	if FileAccess.file_exists(file_path):
		var resource = load(file_path)
		if resource is ResourceData:
			return resource
	return null


func _get_resource_display_name(resource_id: String) -> String:
	var config := _get_resource_config(resource_id)
	if config:
		return config.display_name
	return resource_id


func _on_resource_changed(_data = null) -> void:
	pass


func _on_building_changed(_data = null) -> void:
	pass
