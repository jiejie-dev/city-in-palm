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
	assert_eq(objectives.get_current_hint(), "先建造一栋石砌小屋", "第一个目标应告诉玩家先做什么")

	var completed: Dictionary = objectives.mark_building_completed("stone_cottage")
	assert_eq(completed.get("id", ""), "build_house", "石砌小屋完成事件应完成首个目标")
	assert_eq(objectives.get_completed_count(), 1, "完成石砌小屋后进度应增加")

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


func test_exposes_stage_guidance_and_reward_feedback() -> void:
	assert_true(ResourceLoader.exists(OBJECTIVES_PATH), "需要轻量新手目标追踪器")
	if not ResourceLoader.exists(OBJECTIVES_PATH):
		return

	var objectives = ResourceLoader.load(
		OBJECTIVES_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	).new()

	assert_true(objectives.has_method("get_current_stage_title"), "目标追踪器需要提供当前阶段标题")
	assert_true(objectives.has_method("get_current_stage_description"), "目标追踪器需要提供当前阶段说明")
	assert_true(objectives.has_method("get_current_reward_text"), "目标追踪器需要提供当前目标奖励提示")
	if (
		not objectives.has_method("get_current_stage_title")
		or not objectives.has_method("get_current_stage_description")
		or not objectives.has_method("get_current_reward_text")
	):
		return

	assert_eq(objectives.get_current_stage_title(), "阶段 1：安顿居民", "首个阶段应清楚说明当前方向")
	assert_eq(objectives.get_current_reward_text(), "奖励：解锁基础生产目标", "面板应提前告诉玩家完成收益")

	var completed: Dictionary = objectives.mark_building_completed("stone_cottage")
	assert_eq(completed.get("reward_text", ""), "奖励：解锁基础生产目标", "完成目标结果应携带奖励反馈")
	assert_eq(objectives.get_current_stage_title(), "阶段 2：建立木材循环", "完成石砌小屋后应推进到下一阶段")
	assert_true(
		objectives.get_current_stage_description().contains("伐木场"),
		"阶段说明应告诉玩家为什么要做下一件事"
	)


func test_exposes_current_target_building_for_build_panel_guidance() -> void:
	assert_true(ResourceLoader.exists(OBJECTIVES_PATH), "需要轻量新手目标追踪器")
	if not ResourceLoader.exists(OBJECTIVES_PATH):
		return

	var objectives = ResourceLoader.load(
		OBJECTIVES_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	).new()

	assert_true(objectives.has_method("get_current_target_building_id"), "目标追踪器需要告诉建造面板当前推荐建筑")
	if not objectives.has_method("get_current_target_building_id"):
		return

	assert_eq(objectives.get_current_target_building_id(), "stone_cottage", "首个目标应推荐石砌小屋")
	objectives.mark_building_completed("stone_cottage")
	assert_eq(objectives.get_current_target_building_id(), "woodcutter", "石砌小屋完成后应推荐伐木场")
	objectives.mark_building_completed("woodcutter")
	assert_eq(objectives.get_current_target_building_id(), "", "非建造目标不应继续推荐建筑")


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

	objectives.mark_building_completed("stone_cottage")
	completed = objectives.mark_building_completed("stone_cottage")
	assert_true(completed.is_empty(), "重复石砌小屋完成事件不应重复完成目标")
	assert_eq(objectives.get_completed_count(), 1, "重复事件不应增加完成数量")


func test_serializes_and_restores_completed_objectives() -> void:
	assert_true(ResourceLoader.exists(OBJECTIVES_PATH), "需要轻量新手目标追踪器")
	if not ResourceLoader.exists(OBJECTIVES_PATH):
		return

	var script: Script = ResourceLoader.load(
		OBJECTIVES_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var objectives = script.new()
	objectives.mark_building_completed("stone_cottage")
	objectives.mark_building_completed("woodcutter")
	objectives.mark_resource_changed({
		"resource_id": ResourceData.Ids.WOOD,
		"change_amount": 10,
		"is_add": true
	})

	assert_true(objectives.has_method("to_dict"), "新手目标需要可写入存档的序列化方法")
	assert_true(objectives.has_method("load_from_dict"), "新手目标需要可从存档恢复的方法")
	if not objectives.has_method("to_dict") or not objectives.has_method("load_from_dict"):
		return

	var save_data: Dictionary = objectives.to_dict()
	var restored = script.new()
	restored.load_from_dict(save_data)

	assert_eq(restored.get_completed_count(), 3, "读档后应恢复已完成的新手目标数量")
	assert_eq(restored.get_current_hint(), "保存一次游戏，确认城市进度可以保留", "读档后应继续提示下一个未完成目标")
