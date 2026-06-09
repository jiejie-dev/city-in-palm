@tool
extends McpTestSuite

const MARKET_MANAGER_PATH := "res://scripts/economy/market_manager.gd"


func suite_name() -> String:
	return "market_manager"


func test_market_manager_clamps_dynamic_prices() -> void:
	var market_manager := _create_market_manager()
	market_manager._base_prices = {"wood": 5.0}
	market_manager._prices = {"wood": 5.0}

	var demand := ResourceDemand.new()
	demand.industrial_demand = 100.0
	market_manager._demands = {"wood": demand}

	var supply := ResourceSupply.new()
	supply.production_supply = 1.0
	market_manager._supplies = {"wood": supply}

	market_manager._update_prices()
	var price := market_manager.get_resource_price("wood")
	assert_true(price <= 5.0 * Constants.PRICE_MAX_RATIO, "价格应受上限约束")
	assert_true(price >= 5.0 * Constants.PRICE_MIN_RATIO, "价格应受下限约束")

	market_manager.free()


func test_market_snapshot_contains_trade_items() -> void:
	var market_manager := _create_market_manager()
	market_manager._base_prices = {"wood": 5.0, "stone": 4.0}
	market_manager._prices = {"wood": 6.0, "stone": 4.0}

	var snapshot: Dictionary = market_manager.get_market_snapshot()
	assert_true(snapshot.has("items"), "市场快照应包含条目列表")
	assert_true(snapshot.get("items", []).size() >= 2, "市场快照应覆盖已配置资源")

	market_manager.free()


func _create_market_manager() -> Node:
	var script: Script = ResourceLoader.load(MARKET_MANAGER_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	return script.new()
