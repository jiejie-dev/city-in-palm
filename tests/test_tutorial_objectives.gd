@tool
extends McpTestSuite

const OBJECTIVES_PATH := "res://scripts/ui/tutorial_objectives.gd"


func suite_name() -> String:
	return "tutorial_objectives"


func test_tracks_v01_onboarding_objectives_from_events() -> void:
	assert_true(ResourceLoader.exists(OBJECTIVES_PATH), "需要轻量新手目标追踪器")
	if not ResourceLoader.exists(OBJECTIVES_PATH):
		return

	var objectives = ResourceLoader.load(
		OBJECTIVES_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	).new()

	assert_eq(objectives.get_completed_count(), 0, "新游戏开始时目标应全部未完成")
	assert_eq(objectives.get_total_count(), 4, "v0.1 只需要少量早期目标")
	assert_eq(objectives.get_current_hint(), "先建造一栋简易住宅", "第一个目标应告诉玩家先做什么")

	var completed: Dictionary = objectives.mark_building_completed("house")
	assert_eq(completed.get("id", ""), "build_house", "住宅完成事件应完成住宅目标")
	assert_eq(objectives.get_completed_count(), 1, "完成住宅后进度应增加")

	completed = objectives.mark_building_completed("woodcutter")
	assert_eq(completed.get("id", ""), "build_woodcutter", "伐木场完成事件应完成伐木场目标")

	completed = objectives.mark_resource_changed({
		"resource_id": ResourceData.Ids.WOOD,
		"change_amount": 10,
		"is_add": true
	})
	assert_eq(completed.get("id", ""), "produce_wood", "首次木材产出应完成生产目标")

	completed = objectives.mark_saved()
	assert_eq(completed.get("id", ""), "save_game", "保存事件应完成保存目标")
	assert_true(objectives.is_all_completed(), "四个目标都完成后应进入完成状态")


func test_ignores_unrelated_or_duplicate_progress() -> void:
	assert_true(ResourceLoader.exists(OBJECTIVES_PATH), "需要轻量新手目标追踪器")
	if not ResourceLoader.exists(OBJECTIVES_PATH):
		return

	var objectives = ResourceLoader.load(
		OBJECTIVES_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	).new()

	var completed: Dictionary = objectives.mark_resource_changed({
		"resource_id": ResourceData.Ids.STONE,
		"change_amount": 8,
		"is_add": true
	})
	assert_true(completed.is_empty(), "石材变化不应完成木材生产目标")

	objectives.mark_building_completed("house")
	completed = objectives.mark_building_completed("house")
	assert_true(completed.is_empty(), "重复住宅完成事件不应重复完成目标")
	assert_eq(objectives.get_completed_count(), 1, "重复事件不应增加完成数量")
