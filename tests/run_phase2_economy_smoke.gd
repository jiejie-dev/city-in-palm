extends SceneTree
## Phase 2 经济/科技 smoke 测试（headless 可退出）

const RESEARCH_MANAGER_PATH := "res://scripts/tech/research_manager.gd"
const MARKET_MANAGER_PATH := "res://scripts/economy/market_manager.gd"

var _failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	_test_technology_resources()
	_test_research_save_round_trip()
	_test_market_price_clamp()
	_test_market_snapshot()
	_finish()


func _test_technology_resources() -> void:
	var wind_power = load("res://resources/technologies/wind_power.tres")
	_check(wind_power != null, "风力发电科技资源存在")
	_check(wind_power.prerequisites.has("basic_power_grid"), "风力发电依赖基础电网")


func _test_research_save_round_trip() -> void:
	var script: Script = ResourceLoader.load(RESEARCH_MANAGER_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	var manager: Node = script.new()
	manager.researched_techs.assign(["basic_power_grid", "wind_power"])
	manager.current_research_id = "gas_turbine"
	manager.research_progress = 42.0

	var save_data: Dictionary = manager.get_research_save_data()
	var restored: Node = script.new()
	restored.load_from_dict(save_data)

	_check_eq(restored.researched_techs.size(), 2, "科研存档恢复科技数量")
	_check_eq(restored.current_research_id, "gas_turbine", "科研存档恢复当前研究")
	manager.free()
	restored.free()


func _test_market_price_clamp() -> void:
	var script: Script = ResourceLoader.load(MARKET_MANAGER_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	var market: Node = script.new()
	market._base_prices = {"wood": 5.0}
	market._prices = {"wood": 5.0}

	var demand := ResourceDemand.new()
	demand.industrial_demand = 100.0
	market._demands = {"wood": demand}

	var supply := ResourceSupply.new()
	supply.production_supply = 1.0
	market._supplies = {"wood": supply}

	market._update_prices()
	var price: float = market.get_resource_price("wood")
	_check(price <= 5.0 * Constants.PRICE_MAX_RATIO, "市场价格受上限约束")
	_check(price >= 5.0 * Constants.PRICE_MIN_RATIO, "市场价格受下限约束")
	market.free()


func _test_market_snapshot() -> void:
	var script: Script = ResourceLoader.load(MARKET_MANAGER_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	var market: Node = script.new()
	market._base_prices = {"wood": 5.0, "stone": 4.0}
	market._prices = {"wood": 6.0, "stone": 4.0}

	var snapshot: Dictionary = market.get_market_snapshot()
	_check(snapshot.has("items"), "市场快照包含条目")
	_check(snapshot.get("items", []).size() >= 2, "市场快照覆盖多种资源")
	market.free()


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[phase2 smoke] 通过: %s" % message)
	else:
		_failed = true
		push_error("[phase2 smoke] 失败: %s" % message)


func _check_eq(actual, expected, message: String) -> void:
	if actual == expected:
		print("[phase2 smoke] 通过: %s = %s" % [message, str(expected)])
	else:
		_failed = true
		push_error("[phase2 smoke] 失败: %s，实际 %s，期望 %s" % [message, str(actual), str(expected)])


func _finish() -> void:
	if _failed:
		print("[phase2 smoke] 结果: 未通过")
		quit(1)
	else:
		print("[phase2 smoke] 结果: 通过")
		quit(0)
