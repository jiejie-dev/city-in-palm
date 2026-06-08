@tool
extends McpTestSuite

const HUD_SCENE_PATH := "res://scenes/ui/hud.tscn"
const BUILDING_INFO_SCENE_PATH := "res://scenes/ui/building_info_panel.tscn"
const BUILD_PANEL_SCRIPT_PATH := "res://scripts/ui/build_panel.gd"
const MAIN_MENU_SCENE_PATH := "res://scenes/main_menu.tscn"
const SAVE_SLOTS_SCENE_PATH := "res://scenes/ui/save_slots_panel.tscn"
const SETTINGS_PANEL_SCENE_PATH := "res://scenes/ui/settings_panel.tscn"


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


func test_building_info_panel_exposes_management_controls() -> void:
	var building_info_scene: PackedScene = load(BUILDING_INFO_SCENE_PATH)
	var building_info := building_info_scene.instantiate() as Control
	var panel_script := FileAccess.get_file_as_string("res://scripts/ui/building_info_panel.gd")

	assert_true(building_info.get_node_or_null("%ManagementSummaryLabel") != null, "建筑信息面板需要管理摘要标签")
	assert_true(building_info.get_node_or_null("%ConstructionRemainingLabel") != null, "建筑信息面板需要显示建造剩余时间")
	assert_true(building_info.get_node_or_null("%DemolishConfirmDialog") != null, "建筑拆除前需要确认弹窗")
	assert_true(panel_script.contains("_format_management_summary"), "建筑信息面板应集中格式化状态/产能摘要")
	assert_true(panel_script.contains("_format_construction_remaining_time"), "建筑信息面板应集中格式化建造剩余时间")
	assert_true(panel_script.contains("_confirm_demolish"), "确认后才应执行拆除")

	building_info.free()


func test_hud_exposes_visible_save_button() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var save_button := hud.get_node_or_null("BottomBar/SaveButton") as Button
	var menu_button := hud.get_node_or_null("BottomBar/MenuButton") as Button

	assert_true(save_button != null, "HUD 底部应提供可见保存按钮")
	if save_button:
		assert_eq(save_button.text, "保存", "保存按钮文案应清楚直接")
	assert_true(hud.has_method("save_current_game"), "HUD 需要可测试的保存入口")
	assert_true(menu_button != null, "HUD 底部应提供系统菜单按钮")

	hud.free()


func test_hud_resource_bar_includes_all_v01_resources() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud_script.contains("ResourceData.Ids.GOLD"), "资源栏需要显示金币")
	assert_true(hud_script.contains("ResourceData.Ids.WOOD"), "资源栏需要显示木材")
	assert_true(hud_script.contains("ResourceData.Ids.STONE"), "资源栏需要显示石材")
	assert_true(hud_script.contains("ResourceData.Ids.FOOD"), "资源栏需要显示粮食")
	assert_true(hud_script.contains("ResourceData.Ids.WATER"), "资源栏需要显示水资源")
	assert_true(hud_script.contains("ResourceData.Ids.ENERGY"), "资源栏需要显示电力")
	assert_true(hud_script.contains("\"水资源\""), "资源栏文案需要包含水资源")


func test_hud_save_button_opens_slots_with_autosave_fallback() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud_script.contains("open_for_save"), "HUD 保存按钮应打开存档槽面板")
	assert_true(hud_script.contains('_on_save_slot_selected("autosave")'), "面板缺失时应保留 autosave 兜底")


func test_hud_exposes_tutorial_state_for_save_system() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud_script.contains("func get_tutorial_save_data()"), "HUD 需要向 SaveSystem 暴露新手目标存档数据")
	assert_true(hud_script.contains("GameEvents.GAME_SAVING"), "HUD 需要在写入存档前同步保存目标")
	assert_true(hud_script.contains("_tutorial_objectives.to_dict()"), "HUD 存档数据应来自新手目标追踪器")


func test_hud_objectives_panel_shows_stage_and_reward_guidance() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud.get_node_or_null("%ObjectiveStageLabel") != null, "新手目标面板需要当前阶段标题")
	assert_true(hud.get_node_or_null("%ObjectiveRewardLabel") != null, "新手目标面板需要奖励提示")
	assert_true(hud_script.contains("get_current_stage_title"), "HUD 应显示当前阶段标题")
	assert_true(hud_script.contains("get_current_reward_text"), "HUD 应显示当前目标奖励")
	assert_true(hud_script.contains("reward_text"), "目标完成通知应包含奖励反馈")

	hud.free()


func test_build_panel_accepts_tutorial_recommendation() -> void:
	var panel_script_text := FileAccess.get_file_as_string(BUILD_PANEL_SCRIPT_PATH)
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	var panel_script: Script = ResourceLoader.load(
		BUILD_PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	assert_true(panel_script != null, "建造面板脚本必须能成功加载")
	if panel_script == null:
		return
	var panel = panel_script.new()
	var house := BuildingData.new()
	var farm := BuildingData.new()

	house.id = "house"
	house.building_name = "简易住宅"
	farm.id = "farm"
	farm.building_name = "农场"

	assert_true(panel.has_method("set_recommended_building_id"), "建造面板需要接收当前目标推荐建筑")
	assert_true(panel.has_method("_format_building_button_text"), "建造按钮文案需要标记推荐项")
	assert_true(panel_script_text.contains("_select_recommended_building"), "建造面板打开后应自动选中推荐建筑")
	assert_true(hud_script.contains("get_current_target_building_id"), "HUD 打开建造面板时应读取当前目标建筑")
	assert_true(hud_script.contains("set_recommended_building_id"), "HUD 应把推荐建筑传给建造面板")
	if not panel.has_method("set_recommended_building_id") or not panel.has_method("_format_building_button_text"):
		panel.free()
		return

	panel.call("set_recommended_building_id", "house")
	assert_true(panel.call("_format_building_button_text", house).contains("推荐"), "当前目标建筑按钮应显示推荐标记")
	assert_eq(panel.call("_format_building_button_text", farm), "农场", "非推荐建筑不应被额外标记")

	panel.free()


func test_build_panel_exposes_city_service_categories_and_subcategories() -> void:
	var panel_script_text := FileAccess.get_file_as_string(BUILD_PANEL_SCRIPT_PATH)
	var panel_script: Script = ResourceLoader.load(
		BUILD_PANEL_SCRIPT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	assert_true(panel_script != null, "建造面板脚本必须能成功加载")
	assert_true(panel_script_text.contains("func get_category_definitions()"), "建造面板需要暴露一级分类定义，供 UI 与测试共享")
	assert_true(panel_script_text.contains("func get_subcategories_for_category"), "建造面板需要按一级分类提供二级标签")
	assert_true(panel_script_text.contains("func _format_unlock_requirement"), "建造面板需要集中格式化锁定条件")
	assert_true(panel_script_text.contains("Constants.BuildingCategory.ROAD"), "建造面板需要包含道路分类")
	assert_true(panel_script_text.contains("Constants.BuildingCategory.POWER"), "建造面板需要包含电力分类")
	assert_true(panel_script_text.find('"道路"') < panel_script_text.find('"交通"'), "道路分类应排在交通前")
	assert_true(panel_script_text.find('"交通"') < panel_script_text.find('"住宅"'), "交通分类应排在住宅前")
	assert_true(panel_script_text.find('"住宅"') < panel_script_text.find('"商业"'), "住宅分类应排在商业前")
	assert_true(panel_script_text.find('"工业"') < panel_script_text.find('"农业"'), "工业分类应排在农业前")
	assert_true(panel_script_text.find('"市政"') < panel_script_text.find('"水利"'), "市政分类应排在水利前")
	assert_true(panel_script_text.find('"水利"') < panel_script_text.find('"电力"'), "水利分类应排在电力前")
	assert_true(panel_script_text.contains('return ["火力发电", "水力发电", "天然气发电", "风力发电", "太阳能发电", "地热发电", "核能发电", "输配电与储能"]'), "电力分类需要按能源类型拆分二级标签")
	assert_true(panel_script_text.contains('"需要%s" % " + ".join(requirements)'), "未解锁建筑应展示城市等级和科技要求")
	assert_true(panel_script_text.contains('"nuclear_engineering": "核能工程"'), "核能工程科技需要中文解锁文案")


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


func test_save_slots_panel_exposes_reusable_slot_controls() -> void:
	assert_true(ResourceLoader.exists(SAVE_SLOTS_SCENE_PATH), "需要可复用的存档槽面板场景")
	if not ResourceLoader.exists(SAVE_SLOTS_SCENE_PATH):
		return

	var panel_scene: PackedScene = ResourceLoader.load(
		SAVE_SLOTS_SCENE_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var panel := panel_scene.instantiate()
	var panel_script := FileAccess.get_file_as_string("res://scripts/ui/save_slots_panel.gd")

	assert_true(panel.has_method("open_for_load"), "存档槽面板需要读取模式入口")
	assert_true(panel.has_method("open_for_save"), "存档槽面板需要保存模式入口")
	assert_true(panel_script.contains("func refresh_slot_summaries()"), "保存后需要刷新槽位摘要")
	assert_true(panel.get_node_or_null("%SlotList") != null, "存档槽面板需要槽位列表")
	assert_true(panel.get_node_or_null("%CloseButton") != null, "存档槽面板需要关闭按钮")
	assert_true(panel.get_node_or_null("%OverwriteConfirmDialog") != null, "覆盖已有存档前需要确认")

	panel.free()


func test_save_slots_panel_renders_standard_slots() -> void:
	var panel_script := FileAccess.get_file_as_string("res://scripts/ui/save_slots_panel.gd")

	assert_true(panel_script.contains('call("get_standard_save_slots")'), "面板应按标准槽列表渲染")
	assert_true(panel_script.contains('row.disabled = _mode == "load" and not has_save'), "读取模式下空槽应不可点击")
	assert_true(panel_script.contains('call("save_exists", save_id)'), "保存到已有槽前应检查覆盖")
	assert_true(panel_script.contains("_show_overwrite_confirm"), "已有存档覆盖应进入确认流程")


func test_main_menu_mounts_save_slots_panel_for_loading() -> void:
	var main_menu_scene: PackedScene = load(MAIN_MENU_SCENE_PATH)
	var main_menu := main_menu_scene.instantiate()
	var save_slots_panel := main_menu.get_node_or_null("%SaveSlotsPanel")
	var main_menu_script := FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")

	assert_true(save_slots_panel != null, "主菜单需要挂载存档槽面板")
	assert_true(main_menu_script.contains("open_for_load"), "继续游戏应打开读取槽界面")
	assert_true(main_menu_script.contains("GameManager.load_game"), "主菜单读取槽位后应进入游戏")
	assert_true(main_menu_script.contains("读取失败"), "读取失败时应给玩家明确提示")

	main_menu.free()


func test_main_menu_reports_loading_state_before_slot_load() -> void:
	var main_menu_script := FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")
	var loading_index := main_menu_script.find("save_info_label.text = \"读取中")
	var load_index := main_menu_script.find("GameManager.load_game(save_id)")

	assert_true(loading_index >= 0, "主菜单选择存档后应先显示读取中状态")
	assert_true(load_index > loading_index, "主菜单读取存档前应先刷新读取状态文案")


func test_hud_shows_city_summary_and_loaded_feedback() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var city_summary_label := hud.get_node_or_null("%CitySummaryLabel") as Label
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(city_summary_label != null, "HUD 顶部需要展示当前城市摘要")
	assert_true(hud_script.contains("已载入"), "读档进入游戏后需要给玩家明确提示")
	assert_true(hud_script.contains("_update_city_summary_display"), "HUD 应集中刷新城市摘要")

	hud.free()


func test_hud_load_slot_reports_loading_state() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	var load_func_index := hud_script.find("func _load_selected_slot")
	var loading_index := hud_script.find("show_notification(\"读取中", load_func_index)
	var load_index := hud_script.find("SaveSystem.load_game(save_id)", load_func_index)

	assert_true(load_func_index >= 0, "HUD 需要集中处理读取槽位")
	assert_true(loading_index > load_func_index, "HUD 读档时应先显示读取中通知")
	assert_true(load_index > loading_index, "HUD 执行读档前应先刷新读取状态通知")


func test_hud_mounts_save_slots_panel_for_saving() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var save_slots_panel := hud.get_node_or_null("%SaveSlotsPanel")
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(save_slots_panel != null, "HUD 需要挂载存档槽面板")
	assert_true(hud_script.contains("open_for_save"), "保存按钮应打开保存槽界面")
	assert_true(hud_script.contains("SaveSystem.save_game"), "HUD 选择槽位后应执行保存")
	assert_true(hud_script.contains("refresh_slot_summaries"), "保存成功后应刷新槽位摘要")

	hud.free()


func test_hud_return_main_menu_requires_confirmation() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var confirm_dialog := hud.get_node_or_null("%ReturnMainMenuConfirmDialog") as ConfirmationDialog
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(confirm_dialog != null, "返回主菜单前需要确认弹窗")
	assert_true(hud_script.contains("_show_return_main_menu_confirmation"), "返回主菜单按钮应先打开确认弹窗")
	assert_true(hud_script.contains("return_main_menu_confirm_dialog.confirmed.connect(_return_to_main_menu)"), "确认后才应真正返回主菜单")
	assert_true(hud_script.contains("popup_centered"), "确认弹窗应以弹窗形式展示给玩家")
	assert_true(hud_script.contains("change_scene_to_file(\"res://scenes/main_menu.tscn\")"), "确认后仍应切换到主菜单场景")

	hud.free()


func test_hud_shows_building_placement_hint() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var placement_hint := hud.get_node_or_null("%PlacementHintLabel") as Label
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	var events_script := FileAccess.get_file_as_string("res://scripts/utils/game_events.gd")

	assert_true(placement_hint != null, "HUD 需要显示建造放置悬停提示")
	assert_true(events_script.contains("BUILDING_PLACEMENT_FEEDBACK"), "需要建造放置反馈事件")
	assert_true(hud_script.contains("GameEvents.BUILDING_PLACEMENT_FEEDBACK"), "HUD 应订阅建造放置反馈")
	assert_true(hud_script.contains("_on_placement_feedback"), "HUD 应集中更新放置提示")

	hud.free()


func test_hud_shows_building_started_notification() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(hud_script.contains("GameEvents.BUILDING_PLACED"), "HUD 应订阅建造开始事件")
	assert_true(hud_script.contains("_on_building_placed"), "HUD 应集中处理建造开始通知")
	assert_true(hud_script.contains("format_building_started"), "HUD 建造开始通知应使用统一格式化器")


func test_hud_placement_hint_mentions_recommended_tile() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var placement_hint := hud.get_node_or_null("PlacementHintLabel") as Label
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(placement_hint != null, "HUD 需要显示推荐放置地块")
	assert_true(hud_script.contains("recommended_grid_position"), "HUD 放置提示应读取推荐地块字段")
	if placement_hint == null:
		hud.free()
		return

	hud.call("_on_placement_feedback", {
		"is_placing": true,
		"building_name": "简易住宅",
		"grid_position": Vector2i.ZERO,
		"can_place": false,
		"reason": "将鼠标移到地图上",
		"recommended_grid_position": Vector2i(6, 6),
	})

	assert_true(placement_hint.visible, "放置中应显示 HUD 提示")
	assert_true(placement_hint.text.contains("推荐地块"), "HUD 放置提示应包含推荐地块文案")
	assert_true(placement_hint.text.contains("6,6"), "HUD 放置提示应显示推荐地块坐标")

	hud.free()


func test_hud_exposes_system_menu_controls() -> void:
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var hud := hud_scene.instantiate()
	var system_menu := hud.get_node_or_null("%SystemMenuPanel") as Control
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(system_menu != null, "HUD 需要系统菜单面板")
	assert_true(system_menu.get_node_or_null("%ResumeButton") != null, "系统菜单需要继续游戏按钮")
	assert_true(system_menu.get_node_or_null("%MenuSaveButton") != null, "系统菜单需要保存入口")
	assert_true(system_menu.get_node_or_null("%MenuLoadButton") != null, "系统菜单需要读取入口")
	assert_true(system_menu.get_node_or_null("%ReturnMainMenuButton") != null, "系统菜单需要返回主菜单入口")
	assert_true(system_menu.get_node_or_null("%SettingsButton") != null, "系统菜单需要可用设置入口")
	assert_true(hud_script.contains("GameEvents.GAME_STATE_CHANGED"), "HUD 应根据游戏状态显示/隐藏系统菜单")
	assert_true(hud_script.contains("change_scene_to_file(\"res://scenes/main_menu.tscn\")"), "返回主菜单应切换到主菜单场景")
	assert_true(hud_script.contains("open_settings_panel"), "系统菜单设置按钮应打开设置面板")

	hud.free()


func test_settings_panel_exposes_player_controls() -> void:
	assert_true(ResourceLoader.exists(SETTINGS_PANEL_SCENE_PATH), "需要可复用的设置面板场景")
	if not ResourceLoader.exists(SETTINGS_PANEL_SCENE_PATH):
		return

	var panel_scene: PackedScene = ResourceLoader.load(
		SETTINGS_PANEL_SCENE_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var panel := panel_scene.instantiate()
	var panel_script := FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd")

	assert_true(panel_script.contains("func open_settings_panel()"), "设置面板需要打开入口")
	assert_true(panel.get_node_or_null("%MasterVolumeSlider") != null, "设置面板需要音量滑块")
	assert_true(panel.get_node_or_null("%CameraDragSlider") != null, "设置面板需要镜头拖动灵敏度滑块")
	assert_true(panel.get_node_or_null("%CameraZoomSlider") != null, "设置面板需要镜头缩放速度滑块")
	assert_true(panel.get_node_or_null("%AutoSaveToggle") != null, "设置面板需要自动保存开关")
	assert_true(panel.get_node_or_null("%CloseButton") != null, "设置面板需要关闭按钮")

	panel.free()


func test_main_menu_and_hud_mount_settings_panel() -> void:
	var main_menu_scene: PackedScene = load(MAIN_MENU_SCENE_PATH)
	var hud_scene: PackedScene = load(HUD_SCENE_PATH)
	var main_menu := main_menu_scene.instantiate()
	var hud := hud_scene.instantiate()
	var main_menu_script := FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")

	assert_true(main_menu.get_node_or_null("%SettingsPanel") != null, "主菜单需要挂载设置面板")
	assert_true(hud.get_node_or_null("%SettingsPanel") != null, "HUD 需要挂载设置面板")
	assert_true(main_menu_script.contains("open_settings_panel"), "主菜单设置按钮应打开设置面板")
	assert_true(hud_script.contains("open_settings_panel"), "HUD 设置按钮应打开设置面板")

	main_menu.free()
	hud.free()


func _is_above(upper: Control, lower: Control, gap: float) -> bool:
	return upper.offset_bottom + gap <= lower.offset_top
