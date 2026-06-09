extends SceneTree
## 城市等级 smoke 测试

var _failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var city_level_manager: Node = root.get_node_or_null("CityLevelManager")
	_check(city_level_manager != null, "CityLevelManager Autoload 存在")

	var report: Dictionary = city_level_manager.get_progress_report(1)
	_check(report.get("next_level", 0) == 2, "1级下一目标应为2级")
	_check(str(report.get("description", "")).contains("发展度"), "应提供发展度升级说明")
	_check(str(report.get("next_name", "")) == "小村庄", "1级下一里程碑应为小村庄")

	var max_level: int = city_level_manager.get("MAX_CITY_LEVEL")
	var max_report: Dictionary = city_level_manager.get_progress_report(max_level)
	_check(max_report.get("is_max_level", false), "最高等级报告正确")

	_finish()


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[city level smoke] 通过: %s" % message)
	else:
		_failed = true
		push_error("[city level smoke] 失败: %s" % message)


func _finish() -> void:
	if _failed:
		print("[city level smoke] 结果: 未通过")
		quit(1)
	else:
		print("[city level smoke] 结果: 通过")
		quit(0)
