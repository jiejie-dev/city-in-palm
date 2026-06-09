extends SceneTree

var _failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	await process_frame

	var city_level_manager: Node = root.get_node_or_null("CityLevelManager")
	var game_manager: Node = root.get_node_or_null("GameManager")
	var grid_manager: Node = root.get_node_or_null("GridManager")
	var resource_manager: Node = root.get_node_or_null("ResourceManager")
	var building_manager: Node = root.get_node_or_null("BuildingManager")

	game_manager.call("start_new_game", "测试城")
	grid_manager.call("initialize_grid")

	for resource_id in ["wood", "stone", "food"]:
		resource_manager.call("add_resource", resource_id, 9999)

	city_level_manager.call("reset")
	_check(int(city_level_manager.get("development_xp")) == 0, "新游戏发展度从 0 开始")

	var instance = building_manager.call("start_building", "dirt_road", Vector2i(10, 10))
	_check(instance != null, "应能放置土路")

	# 土路 build_time=1s，模拟 2 秒游戏时间
	for _i in range(120):
		building_manager.call("_update_construction", 1.0 / 60.0)
		await process_frame

	var xp_after: int = int(city_level_manager.get("development_xp"))
	_check(xp_after >= 160, "土路完工后发展度应至少 160 (got %d)" % xp_after)

	_finish()


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[dev xp integration] 通过: %s" % message)
	else:
		_failed = true
		push_error("[dev xp integration] 失败: %s" % message)


func _finish() -> void:
	if _failed:
		print("[dev xp integration] 结果: 未通过")
		quit(1)
	else:
		print("[dev xp integration] 结果: 通过")
		quit(0)
