class_name TutorialObjectives
extends RefCounted
## v0.1 轻量新手目标追踪器

const BUILD_HOUSE := "build_house"
const BUILD_WOODCUTTER := "build_woodcutter"
const PRODUCE_WOOD := "produce_wood"
const SAVE_GAME := "save_game"

var _objectives: Array[Dictionary] = []


func _init() -> void:
	reset()


func reset() -> void:
	_objectives = [
		{
			"id": BUILD_HOUSE,
			"text": "建造一栋简易住宅",
			"hint": "先建造一栋简易住宅",
			"completed": false,
		},
		{
			"id": BUILD_WOODCUTTER,
			"text": "建造一座伐木场",
			"hint": "接着建造伐木场，让木材循环跑起来",
			"completed": false,
		},
		{
			"id": PRODUCE_WOOD,
			"text": "产出第一批木材",
			"hint": "等待伐木场完成一次生产",
			"completed": false,
		},
		{
			"id": SAVE_GAME,
			"text": "保存一次游戏",
			"hint": "保存一次游戏，确认城市进度可以保留",
			"completed": false,
		},
	]


func mark_building_completed(config_id: String) -> Dictionary:
	match config_id:
		"house":
			return _complete_objective(BUILD_HOUSE)
		"woodcutter":
			return _complete_objective(BUILD_WOODCUTTER)
	return {}


func mark_existing_buildings(buildings: Dictionary) -> Array[Dictionary]:
	var completed: Array[Dictionary] = []
	for building in buildings.values():
		if building is BuildingInstance and not building.is_under_construction:
			var result := mark_building_completed(building.config_id)
			if not result.is_empty():
				completed.append(result)
	return completed


func mark_resource_changed(data: Dictionary) -> Dictionary:
	var resource_id: String = data.get("resource_id", "")
	var is_add: bool = data.get("is_add", false)
	var change_amount: int = data.get("change_amount", 0)

	if resource_id == ResourceData.Ids.WOOD and is_add and change_amount > 0:
		return _complete_objective(PRODUCE_WOOD)
	return {}


func mark_saved() -> Dictionary:
	return _complete_objective(SAVE_GAME)


func get_display_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for objective in _objectives:
		rows.append(objective.duplicate(true))
	return rows


func to_dict() -> Dictionary:
	var completed_ids: Array[String] = []
	for objective in _objectives:
		if objective.get("completed", false):
			completed_ids.append(objective.get("id", ""))

	return {
		"completed_ids": completed_ids,
	}


func load_from_dict(data: Dictionary) -> void:
	reset()
	var completed_ids: Array = data.get("completed_ids", [])
	for objective_id in completed_ids:
		if objective_id is String:
			_set_objective_completed(objective_id)


func get_current_hint() -> String:
	for objective in _objectives:
		if not objective.get("completed", false):
			return objective.get("hint", "")
	return "v0.1 引导目标已完成"


func get_completed_count() -> int:
	var count := 0
	for objective in _objectives:
		if objective.get("completed", false):
			count += 1
	return count


func get_total_count() -> int:
	return _objectives.size()


func is_all_completed() -> bool:
	return get_completed_count() == get_total_count()


func _complete_objective(objective_id: String) -> Dictionary:
	for objective in _objectives:
		if objective.get("id", "") == objective_id:
			if objective.get("completed", false):
				return {}
			objective["completed"] = true
			return objective.duplicate(true)
	return {}


func _set_objective_completed(objective_id: String) -> void:
	for objective in _objectives:
		if objective.get("id", "") == objective_id:
			objective["completed"] = true
			return
