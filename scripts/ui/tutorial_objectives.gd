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
			"stage_title": "阶段 1：安顿居民",
			"stage_description": "住宅提供基础居住空间，是城市开始运转的第一步。",
			"text": "建造一栋石砌小屋",
			"hint": "先建造一栋石砌小屋",
			"target_building_id": "stone_cottage",
			"reward_text": "奖励：解锁基础生产目标",
			"completed": false,
		},
		{
			"id": BUILD_WOODCUTTER,
			"stage_title": "阶段 2：建立木材循环",
			"stage_description": "伐木场会让城市获得第一条基础资源生产线。",
			"text": "建造一座伐木场",
			"hint": "接着建造伐木场，让木材循环跑起来",
			"target_building_id": "woodcutter",
			"reward_text": "奖励：开始稳定获取木材",
			"completed": false,
		},
		{
			"id": PRODUCE_WOOD,
			"stage_title": "阶段 3：验证生产循环",
			"stage_description": "等待伐木场完成一次生产，确认资源会自动流入仓库。",
			"text": "产出第一批木材",
			"hint": "等待伐木场完成一次生产",
			"reward_text": "奖励：确认生产系统可持续运行",
			"completed": false,
		},
		{
			"id": SAVE_GAME,
			"stage_title": "阶段 4：保存城市进度",
			"stage_description": "保存一次游戏，确认当前城市进度可以保留下来。",
			"text": "保存一次游戏",
			"hint": "保存一次游戏，确认城市进度可以保留",
			"reward_text": "奖励：本次城市进度已保留",
			"completed": false,
		},
	]


func mark_building_completed(config_id: String) -> Dictionary:
	match config_id:
		"stone_cottage":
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
	var objective := _get_current_objective()
	if not objective.is_empty():
		return objective.get("hint", "")
	return "v0.1 引导目标已完成"


func get_current_stage_title() -> String:
	var objective := _get_current_objective()
	if not objective.is_empty():
		return objective.get("stage_title", "")
	return "阶段完成：城市起步"


func get_current_stage_description() -> String:
	var objective := _get_current_objective()
	if not objective.is_empty():
		return objective.get("stage_description", "")
	return "基础建造、生产和保存流程已经完成，可以继续扩建城市。"


func get_current_reward_text() -> String:
	var objective := _get_current_objective()
	if not objective.is_empty():
		return objective.get("reward_text", "")
	return "奖励：新手引导已完成"


func get_current_target_building_id() -> String:
	var objective := _get_current_objective()
	if not objective.is_empty():
		return objective.get("target_building_id", "")
	return ""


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


func _get_current_objective() -> Dictionary:
	for objective in _objectives:
		if not objective.get("completed", false):
			return objective
	return {}


func _set_objective_completed(objective_id: String) -> void:
	for objective in _objectives:
		if objective.get("id", "") == objective_id:
			objective["completed"] = true
			return
