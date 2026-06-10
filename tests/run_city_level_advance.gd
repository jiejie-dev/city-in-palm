extends SceneTree

var _failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame

	var city_level_manager: Node = root.get_node_or_null("CityLevelManager")
	var game_manager: Node = root.get_node_or_null("GameManager")

	game_manager.set("city_level", 1)
	game_manager.set("population", 500)
	city_level_manager.set("development_xp", 900)

	var evaluation2: Dictionary = city_level_manager.call("evaluate_level", 2)
	_check(evaluation2.get("can_upgrade", false), "Lv.2 条件应满足")

	var evaluation3: Dictionary = city_level_manager.call("evaluate_level", 3)
	_check(evaluation3.get("can_upgrade", false), "Lv.3 条件应满足")

	var evaluation4: Dictionary = city_level_manager.call("evaluate_level", 4)
	_check(not evaluation4.get("can_upgrade", false), "Lv.4 人口/发展度不足时不应晋升")

	city_level_manager.call("sync_and_try_advance")
	_check(int(game_manager.get("city_level")) == 3, "应晋升至 Lv.3 (got %d)" % int(game_manager.get("city_level")))

	game_manager.set("city_level", 13)
	game_manager.set("population", 100)
	city_level_manager.set("development_xp", 200_000)
	city_level_manager.call("sync_and_try_advance")
	_check(
		int(game_manager.get("city_level")) == 1,
		"100人口+高发展度不应保持13级 (got %d)" % int(game_manager.get("city_level"))
	)

	var qualified: int = city_level_manager.call("get_highest_qualified_level")
	_check(qualified == 1, "100人口最高合格等级应为1 (got %d)" % qualified)

	_finish()


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[city level advance] 通过: %s" % message)
	else:
		_failed = true
		push_error("[city level advance] 失败: %s" % message)


func _finish() -> void:
	if _failed:
		print("[city level advance] 结果: 未通过")
		quit(1)
	else:
		print("[city level advance] 结果: 通过")
		quit(0)
