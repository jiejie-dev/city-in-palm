extends SceneTree

const SAVE_ID := "v01_smoke_test"

var _failed := false
var _game_manager: Node
var _resource_manager: Node
var _grid_manager: Node
var _building_manager: Node
var _production_manager: Node
var _save_system: Node


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	_find_autoloads()
	if _failed:
		_finish()
		return

	_prepare_fresh_game()
	_prepare_test_road_network()

	var house = _building_manager.call("start_building", "house", Vector2i(50, 50))
	var woodcutter = _building_manager.call("start_building", "woodcutter", Vector2i(52, 50))
	var farm_position := Vector2i(54, 50)
	var farm = _building_manager.call("start_building", "farm", farm_position)

	_check(house != null, "可以建造住宅")
	_check(woodcutter != null, "可以建造伐木场")
	_check(farm != null, "可以建造农场")
	if _failed:
		_finish()
		return

	var wood_after_cost: int = _resource_manager.call("get_resource_amount", ResourceData.Ids.WOOD)
	var stone_after_cost: int = _resource_manager.call("get_resource_amount", ResourceData.Ids.STONE)
	var food_before_production: int = _resource_manager.call("get_resource_amount", ResourceData.Ids.FOOD)
	_check_eq(wood_after_cost, 130, "三栋基础建筑扣除木材后剩余")
	_check_eq(stone_after_cost, 85, "三栋基础建筑扣除石材后剩余")

	_building_manager.call("_process", 11.0)
	_check(not house.is_under_construction, "住宅完成建造")
	_check(not woodcutter.is_under_construction, "伐木场完成建造")
	_check(not farm.is_under_construction, "农场完成建造")

	var woodcutter_chains: Array = _production_manager.call("get_active_chains_for_building", woodcutter.id)
	var farm_chains: Array = _production_manager.call("get_active_chains_for_building", farm.id)
	_check_eq(woodcutter_chains.size(), 1, "伐木场启动生产链")
	_check_eq(farm_chains.size(), 1, "农场启动生产链")

	_production_manager.call("update_production", 8.0)
	var wood_after_production: int = _resource_manager.call("get_resource_amount", ResourceData.Ids.WOOD)
	var food_after_production: int = _resource_manager.call("get_resource_amount", ResourceData.Ids.FOOD)
	_check_eq(wood_after_production, wood_after_cost + 10, "伐木生产链产出木材")
	_check_eq(food_after_production, food_before_production + 15, "农场生产链产出粮食")

	_check(_save_system.call("save_game", SAVE_ID), "可以保存游戏")

	var saved_farm_id: String = farm.id
	_building_manager.call("reset")
	_production_manager.call("reset")
	_resource_manager.call("initialize")
	_grid_manager.call("initialize_grid")
	_check(_save_system.call("load_game", SAVE_ID), "可以读取刚保存的游戏")

	_check_eq(_building_manager.call("get_building_count"), 3, "读档后恢复建筑数量")
	_check_eq(_resource_manager.call("get_resource_amount", ResourceData.Ids.WOOD), wood_after_production, "读档后恢复木材数量")
	_check_eq(_resource_manager.call("get_resource_amount", ResourceData.Ids.FOOD), food_after_production, "读档后恢复粮食数量")

	_check(_building_manager.call("demolish_building", saved_farm_id), "可以拆除建筑")
	var can_rebuild_farm: bool = _building_manager.call("can_build", "farm", farm_position)
	if not can_rebuild_farm:
		_print_rebuild_debug(farm_position)
	_check(can_rebuild_farm, "拆除农场后原位置可以再次建造")

	_finish()


func _prepare_fresh_game() -> void:
	_save_system.call("delete_save", SAVE_ID)
	_game_manager.set("auto_save_enabled", false)
	_game_manager.call("start_new_game", "v0.1 smoke")


func _prepare_test_road_network() -> void:
	var road_positions := [
		Vector2i(50, 49),
		Vector2i(51, 49),
		Vector2i(52, 49),
		Vector2i(53, 49),
		Vector2i(54, 49),
	]
	for pos in road_positions:
		_grid_manager.call("set_road_tile", pos)

	_grid_manager.call("register_utility_source", Vector2i(50, 49), "power")
	_grid_manager.call("register_utility_source", Vector2i(52, 49), "water")
	_grid_manager.call("register_utility_source", Vector2i(54, 49), "sewage")

	# 起始区被清为平原，森林资源层偏低；固定高资源以保证 smoke 产出断言稳定
	if _grid_manager.has_method("set_resource_layer_value_for_test"):
		# 0.6 强度对应地图倍率 1.0，保持 smoke 产出 +10 木材的断言
		_grid_manager.call("set_resource_layer_value_for_test", Vector2i(52, 50), "forest", 0.6)


func _find_autoloads() -> void:
	_game_manager = _find_autoload("GameManager")
	_resource_manager = _find_autoload("ResourceManager")
	_grid_manager = _find_autoload("GridManager")
	_building_manager = _find_autoload("BuildingManager")
	_production_manager = _find_autoload("ProductionManager")
	_save_system = _find_autoload("SaveSystem")


func _find_autoload(node_name: String) -> Node:
	var node := root.get_node_or_null(node_name)
	_check(node != null, "找到 Autoload: %s" % node_name)
	return node


func _print_rebuild_debug(pos: Vector2i) -> void:
	print("[v0.1 smoke] 再建诊断: 木材=%s 石材=%s" % [
		str(_resource_manager.call("get_resource_amount", ResourceData.Ids.WOOD)),
		str(_resource_manager.call("get_resource_amount", ResourceData.Ids.STONE))
	])
	for x in range(pos.x, pos.x + 2):
		for y in range(pos.y, pos.y + 2):
			var tile = _grid_manager.call("get_tile", x, y)
			if tile:
				print("[v0.1 smoke] 再建诊断: tile(%d,%d) type=%s can_build=%s building_id=%s" % [
					x,
					y,
					str(tile.type),
					str(tile.can_build),
					tile.building_id
				])


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[v0.1 smoke] 通过: %s" % message)
	else:
		_failed = true
		push_error("[v0.1 smoke] 失败: %s" % message)


func _check_eq(actual, expected, message: String) -> void:
	if actual == expected:
		print("[v0.1 smoke] 通过: %s = %s" % [message, str(expected)])
	else:
		_failed = true
		push_error("[v0.1 smoke] 失败: %s，实际 %s，期望 %s" % [message, str(actual), str(expected)])


func _finish() -> void:
	if _save_system:
		_save_system.call("delete_save", SAVE_ID)
	if _game_manager:
		_game_manager.set("current_state", Constants.GameState.MAIN_MENU)
	if _failed:
		print("[v0.1 smoke] 结果: 未通过")
		quit(1)
	else:
		print("[v0.1 smoke] 结果: 通过")
		quit(0)
