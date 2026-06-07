@tool
extends McpTestSuite

const HUD_SCENE_PATH := "res://scenes/ui/hud.tscn"
const BUILDING_INFO_SCENE_PATH := "res://scenes/ui/building_info_panel.tscn"
const MAIN_MENU_SCENE_PATH := "res://scenes/main_menu.tscn"


func suite_name() -> String:
	return "ui_panel_layout"


func test_right_side_panels_stack_without_overlap() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var building_info_scene: PackedScene = load(BUILDING_INFO_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var building_info := building_info_scene.instantiate() as Control
	var objectives := hud.get_node("ObjectivesPanel") as Control
	var notification_panel := hud.get_node("NotificationPanel") as Control

	assert_true(_is_above(objectives, building_info, 20.0), "新手目标面板应在建筑信息面板上方并留出间距")
	assert_true(_is_above(building_info, notification_panel, 20.0), "通知面板应在建筑信息面板下方，避免右侧信息互相遮挡")

	hud.free()
	building_info.free()


func test_hud_exposes_visible_save_button() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var save_button := hud.get_node_or_null("BottomBar/SaveButton") as Button

	assert_true(save_button != null, "HUD 底部应提供可见保存按钮")
	if save_button:
		assert_eq(save_button.text, "保存", "保存按钮文案应清楚直接")
	assert_true(hud.has_method("save_current_game"), "HUD 需要可测试的保存入口")

	hud.free()


func test_hud_save_button_writes_autosave_slot() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(
		hud_script.contains('SaveSystem.save_game("autosave")'),
		"HUD 保存按钮应写入 autosave，确保主菜单继续游戏可读取"
	)


func test_hud_exposes_tutorial_state_for_save_system() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud_script.contains("func get_tutorial_save_data()"), "HUD 需要向 SaveSystem 暴露新手目标存档数据")
	assert_true(hud_script.contains("GameEvents.GAME_SAVING"), "HUD 需要在写入存档前同步保存目标")
	assert_true(hud_script.contains("_tutorial_objectives.to_dict()"), "HUD 存档数据应来自新手目标追踪器")


func test_hud_notifications_use_owned_timer_nodes() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud_script.contains("Timer.new()"), "通知自动清理计时器应该跟随 HUD 场景释放")
	assert_false(hud_script.contains("create_timer(duration)"), "通知不应使用 SceneTreeTimer 避免场景快速释放时泄漏")


func test_main_menu_shows_autosave_summary() -> void:
	var main_menu_scene: PackedScene = load(MAIN_MENU_SCENE_PATH)
	var main_menu := main_menu_scene.instantiate()
	var save_info_label := main_menu.get_node_or_null("%SaveInfoLabel") as Label
	var main_menu_script := FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")

	assert_true(save_info_label != null, "主菜单需要展示自动存档摘要")
	assert_true(main_menu_script.contains("SaveSystem.get_save_info(\"autosave\")"), "主菜单应读取 autosave 摘要")
	assert_true(main_menu_script.contains("SaveSystem.format_save_summary"), "主菜单应使用统一的存档摘要格式")

	main_menu.free()


func test_hud_shows_city_summary_and_loaded_feedback() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var city_summary_label := hud.get_node_or_null("%CitySummaryLabel") as Label
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(city_summary_label != null, "HUD 顶部需要展示当前城市摘要")
	assert_true(hud_script.contains("已载入"), "读档进入游戏后需要给玩家明确提示")
	assert_true(hud_script.contains("_update_city_summary_display"), "HUD 应集中刷新城市摘要")

	hud.free()


func _is_above(upper: Control, lower: Control, gap: float) -> bool:
	return upper.offset_bottom + gap <= lower.offset_top
