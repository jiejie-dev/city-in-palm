extends CanvasLayer
## 游戏内HUD界面

signal bulldozer_requested

const TutorialObjectivesScript = preload("res://scripts/ui/tutorial_objectives.gd")
const RESOURCE_CHIP_SCENE := preload("res://resources/ui/components/ui_resource_chip.tscn")
const TOAST_SCENE := preload("res://resources/ui/components/ui_toast.tscn")
const OBJECTIVE_ROW_SCENE := preload("res://resources/ui/components/ui_objective_row.tscn")
const MAX_TOASTS := 3
const CATEGORY_TOOLS_PATH := "BottomBar/CategoryToolsScroll/CategoryToolsHBox"

var resource_bar: HBoxContainer = null
var bottom_bar: HBoxContainer = null
var category_tools_hbox: HBoxContainer = null
var road_tool_button: Button = null
var transportation_tool_button: Button = null
var residential_tool_button: Button = null
var commercial_tool_button: Button = null
var industrial_tool_button: Button = null
var agriculture_tool_button: Button = null
var healthcare_tool_button: Button = null
var education_tool_button: Button = null
var civic_tool_button: Button = null
var power_tool_button: Button = null
var water_tool_button: Button = null
var logistics_tool_button: Button = null
var parks_tool_button: Button = null
var special_tool_button: Button = null
var _active_tool_category: int = -1
var bulldozer_tool_button: Button = null
var menu_button: Button = null
var market_button: Button = null
var tech_button: Button = null
var milestone_button: Button = null
var time_label: Label = null
var speed_button: Button = null
var city_summary_label: Label = null
var save_slots_panel: Control = null
var system_menu_panel: Control = null
var resume_button: Button = null
var menu_save_button: Button = null
var menu_load_button: Button = null
var menu_settings_button: Button = null
var return_main_menu_button: Button = null
var return_main_menu_confirm_dialog: ConfirmationDialog = null
var settings_panel: Control = null
var notification_panel: VBoxContainer = null
var objectives_progress_label: Label = null
var objective_stage_label: Label = null
var objectives_hint_label: Label = null
var objective_reward_label: Label = null
var objectives_list: VBoxContainer = null
var objectives_progress_bar: ProgressBar = null
var placement_hint_label: UIPlacementHint = null
var production_banner: UIBanner = null

var current_speed_index: int = 0
var speed_options: Array[float] = [0.5, 1.0, 2.0, 3.0]
var _feedback_formatter := PlayerFeedbackFormatter.new()
var _tutorial_objectives = TutorialObjectivesScript.new()
var _save_slots_action: String = "save"


func _ready() -> void:
	_bind_nodes()
	_apply_top_bar_pill_styles()
	_apply_objectives_panel_style()
	_setup_category_tool_buttons()
	_setup_top_bar_action_buttons()
	if road_tool_button and not road_tool_button.pressed.is_connected(_on_category_tool_pressed):
		road_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.ROAD))
	if transportation_tool_button and not transportation_tool_button.pressed.is_connected(_on_category_tool_pressed):
		transportation_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.TRANSPORTATION))
	if residential_tool_button and not residential_tool_button.pressed.is_connected(_on_category_tool_pressed):
		residential_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.RESIDENTIAL))
	if commercial_tool_button and not commercial_tool_button.pressed.is_connected(_on_category_tool_pressed):
		commercial_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.COMMERCIAL))
	if industrial_tool_button and not industrial_tool_button.pressed.is_connected(_on_category_tool_pressed):
		industrial_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.INDUSTRIAL))
	if agriculture_tool_button and not agriculture_tool_button.pressed.is_connected(_on_category_tool_pressed):
		agriculture_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.AGRICULTURE))
	if healthcare_tool_button and not healthcare_tool_button.pressed.is_connected(_on_category_tool_pressed):
		healthcare_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.HEALTHCARE))
	if education_tool_button and not education_tool_button.pressed.is_connected(_on_category_tool_pressed):
		education_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.EDUCATION))
	if civic_tool_button and not civic_tool_button.pressed.is_connected(_on_category_tool_pressed):
		civic_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.CIVIC))
	if power_tool_button and not power_tool_button.pressed.is_connected(_on_category_tool_pressed):
		power_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.POWER))
	if water_tool_button and not water_tool_button.pressed.is_connected(_on_category_tool_pressed):
		water_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.WATER))
	if logistics_tool_button and not logistics_tool_button.pressed.is_connected(_on_category_tool_pressed):
		logistics_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.LOGISTICS))
	if parks_tool_button and not parks_tool_button.pressed.is_connected(_on_category_tool_pressed):
		parks_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.PARKS))
	if special_tool_button and not special_tool_button.pressed.is_connected(_on_category_tool_pressed):
		special_tool_button.pressed.connect(_on_category_tool_pressed.bind(Constants.BuildingCategory.SPECIAL))
	if bulldozer_tool_button and not bulldozer_tool_button.pressed.is_connected(_on_bulldozer_pressed):
		bulldozer_tool_button.pressed.connect(_on_bulldozer_pressed)
	if menu_button and not menu_button.pressed.is_connected(open_system_menu):
		menu_button.pressed.connect(open_system_menu)
	if market_button and not market_button.pressed.is_connected(_on_market_pressed):
		market_button.pressed.connect(_on_market_pressed)
	if tech_button and not tech_button.pressed.is_connected(_on_tech_pressed):
		tech_button.pressed.connect(_on_tech_pressed)
	if milestone_button and not milestone_button.pressed.is_connected(_on_milestone_pressed):
		milestone_button.pressed.connect(_on_milestone_pressed)
	if save_slots_panel and not save_slots_panel.slot_selected.is_connected(_on_save_slot_selected):
		save_slots_panel.slot_selected.connect(_on_save_slot_selected)
	if speed_button and not speed_button.pressed.is_connected(_on_speed_pressed):
		speed_button.pressed.connect(_on_speed_pressed)
	if resume_button and not resume_button.pressed.is_connected(_on_resume_pressed):
		resume_button.pressed.connect(_on_resume_pressed)
	if menu_save_button and not menu_save_button.pressed.is_connected(_on_system_menu_save_pressed):
		menu_save_button.pressed.connect(_on_system_menu_save_pressed)
	if menu_load_button and not menu_load_button.pressed.is_connected(_on_system_menu_load_pressed):
		menu_load_button.pressed.connect(_on_system_menu_load_pressed)
	if menu_settings_button and not menu_settings_button.pressed.is_connected(_on_system_menu_settings_pressed):
		menu_settings_button.pressed.connect(_on_system_menu_settings_pressed)
	if return_main_menu_button and not return_main_menu_button.pressed.is_connected(_on_return_main_menu_pressed):
		return_main_menu_button.pressed.connect(_on_return_main_menu_pressed)
	if return_main_menu_confirm_dialog and not return_main_menu_confirm_dialog.confirmed.is_connected(_return_to_main_menu):
		return_main_menu_confirm_dialog.confirmed.connect(_return_to_main_menu)

	EventSystem.subscribe(GameEvents.RESOURCE_CHANGED, _on_resource_changed)
	EventSystem.subscribe(GameEvents.BUILDING_PLACED, _on_building_placed)
	EventSystem.subscribe(GameEvents.BUILDING_COMPLETED, _on_building_completed)
	EventSystem.subscribe(GameEvents.BUILDING_BUILD_FAILED, _on_build_failed)
	EventSystem.subscribe(GameEvents.GAME_STATE_CHANGED, _on_game_state_changed)
	EventSystem.subscribe(GameEvents.GAME_STARTED, _on_game_feedback_refresh)
	EventSystem.subscribe(GameEvents.GAME_LOADED, _on_game_loaded)
	EventSystem.subscribe(GameEvents.PRODUCTION_STATUS_CHANGED, _on_production_status_changed)
	EventSystem.subscribe(GameEvents.GAME_SAVING, _on_game_saving)
	EventSystem.subscribe(GameEvents.GAME_SAVED, _on_game_saved)
	EventSystem.subscribe(GameEvents.BUILDING_PLACEMENT_FEEDBACK, _on_placement_feedback)
	EventSystem.subscribe(GameEvents.CITY_LEVEL_UP, _on_city_level_up)
	EventSystem.subscribe(GameEvents.DEVELOPMENT_XP_CHANGED, _on_development_xp_changed)

	# 初始化显示
	_sync_tutorial_from_current_game()
	_restore_tutorial_from_last_loaded_save()
	_update_resource_display()
	_update_time_display()
	_update_city_summary_display()
	_update_system_menu_visibility(GameManager.current_state)
	_update_tutorial_display()
	_show_loaded_game_feedback_from_last_loaded_save()


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.RESOURCE_CHANGED, _on_resource_changed)
	EventSystem.unsubscribe(GameEvents.BUILDING_PLACED, _on_building_placed)
	EventSystem.unsubscribe(GameEvents.BUILDING_COMPLETED, _on_building_completed)
	EventSystem.unsubscribe(GameEvents.BUILDING_BUILD_FAILED, _on_build_failed)
	EventSystem.unsubscribe(GameEvents.GAME_STATE_CHANGED, _on_game_state_changed)
	EventSystem.unsubscribe(GameEvents.GAME_STARTED, _on_game_feedback_refresh)
	EventSystem.unsubscribe(GameEvents.GAME_LOADED, _on_game_loaded)
	EventSystem.unsubscribe(GameEvents.PRODUCTION_STATUS_CHANGED, _on_production_status_changed)
	EventSystem.unsubscribe(GameEvents.GAME_SAVING, _on_game_saving)
	EventSystem.unsubscribe(GameEvents.GAME_SAVED, _on_game_saved)
	EventSystem.unsubscribe(GameEvents.BUILDING_PLACEMENT_FEEDBACK, _on_placement_feedback)
	EventSystem.unsubscribe(GameEvents.CITY_LEVEL_UP, _on_city_level_up)
	EventSystem.unsubscribe(GameEvents.DEVELOPMENT_XP_CHANGED, _on_development_xp_changed)


func _process(delta: float) -> void:
	_update_time_display()
	_update_city_summary_display()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cancel"):
		if _try_close_top_overlay():
			get_viewport().set_input_as_handled()


## 绑定场景节点
func _bind_nodes() -> void:
	if not resource_bar:
		resource_bar = get_node_or_null("TopBar/MarginContainer/HBoxContainer/CityMetricsPill/MarginContainer/ResourceBar") as HBoxContainer
	if not bottom_bar:
		bottom_bar = get_node_or_null("BottomBar") as HBoxContainer
	if not category_tools_hbox:
		category_tools_hbox = get_node_or_null("%s" % CATEGORY_TOOLS_PATH) as HBoxContainer
	if not road_tool_button:
		road_tool_button = get_node_or_null("%s/RoadToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not transportation_tool_button:
		transportation_tool_button = get_node_or_null("%s/TransportationToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not residential_tool_button:
		residential_tool_button = get_node_or_null("%s/ResidentialToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not commercial_tool_button:
		commercial_tool_button = get_node_or_null("%s/CommercialToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not industrial_tool_button:
		industrial_tool_button = get_node_or_null("%s/IndustrialToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not agriculture_tool_button:
		agriculture_tool_button = get_node_or_null("%s/AgricultureToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not healthcare_tool_button:
		healthcare_tool_button = get_node_or_null("%s/HealthcareToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not education_tool_button:
		education_tool_button = get_node_or_null("%s/EducationToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not civic_tool_button:
		civic_tool_button = get_node_or_null("%s/CivicToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not power_tool_button:
		power_tool_button = get_node_or_null("%s/PowerToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not water_tool_button:
		water_tool_button = get_node_or_null("%s/WaterToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not logistics_tool_button:
		logistics_tool_button = get_node_or_null("%s/LogisticsToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not parks_tool_button:
		parks_tool_button = get_node_or_null("%s/ParksToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not special_tool_button:
		special_tool_button = get_node_or_null("%s/SpecialToolButton" % CATEGORY_TOOLS_PATH) as Button
	if not bulldozer_tool_button:
		bulldozer_tool_button = get_node_or_null("BottomBar/BulldozerToolButton") as Button
	if not market_button:
		market_button = get_node_or_null("TopBar/MarginContainer/HBoxContainer/MarketButton") as Button
	if not tech_button:
		tech_button = get_node_or_null("TopBar/MarginContainer/HBoxContainer/TechButton") as Button
	if not milestone_button:
		milestone_button = get_node_or_null("TopBar/MarginContainer/HBoxContainer/MilestoneButton") as Button
	if not menu_button:
		menu_button = get_node_or_null("BottomBar/MenuButton") as Button
	if not time_label:
		time_label = get_node_or_null("TopBar/MarginContainer/HBoxContainer/TimeControlPill/MarginContainer/TimeSection/TimeLabel") as Label
	if not speed_button:
		speed_button = get_node_or_null("TopBar/MarginContainer/HBoxContainer/TimeControlPill/MarginContainer/TimeSection/SpeedButton") as Button
	if not city_summary_label:
		city_summary_label = get_node_or_null("TopBar/MarginContainer/HBoxContainer/CityStatusPill/MarginContainer/CitySummaryLabel") as Label
	if not save_slots_panel:
		save_slots_panel = get_node_or_null("SaveSlotsPanel") as Control
	if not system_menu_panel:
		system_menu_panel = get_node_or_null("SystemMenuPanel") as Control
	if not resume_button:
		resume_button = get_node_or_null("SystemMenuPanel/MarginContainer/VBoxContainer/ResumeButton") as Button
	if not menu_save_button:
		menu_save_button = get_node_or_null("SystemMenuPanel/MarginContainer/VBoxContainer/MenuSaveButton") as Button
	if not menu_load_button:
		menu_load_button = get_node_or_null("SystemMenuPanel/MarginContainer/VBoxContainer/MenuLoadButton") as Button
	if not menu_settings_button:
		menu_settings_button = get_node_or_null("SystemMenuPanel/MarginContainer/VBoxContainer/SettingsButton") as Button
	if not return_main_menu_button:
		return_main_menu_button = get_node_or_null("SystemMenuPanel/MarginContainer/VBoxContainer/ReturnMainMenuButton") as Button
	if not return_main_menu_confirm_dialog:
		return_main_menu_confirm_dialog = get_node_or_null("ReturnMainMenuConfirmDialog") as ConfirmationDialog
	if not settings_panel:
		settings_panel = get_node_or_null("SettingsPanel") as Control
	if not notification_panel:
		notification_panel = get_node_or_null("NotificationPanel") as VBoxContainer
	if not objectives_progress_label:
		objectives_progress_label = get_node_or_null("ObjectivesPanel/MarginContainer/VBoxContainer/Header/ProgressLabel") as Label
	if not objective_stage_label:
		objective_stage_label = get_node_or_null("ObjectivesPanel/MarginContainer/VBoxContainer/ObjectiveStageLabel") as Label
	if not objectives_hint_label:
		objectives_hint_label = get_node_or_null("ObjectivesPanel/MarginContainer/VBoxContainer/HintLabel") as Label
	if not objective_reward_label:
		objective_reward_label = get_node_or_null("ObjectivesPanel/MarginContainer/VBoxContainer/ObjectiveRewardLabel") as Label
	if not objectives_list:
		objectives_list = get_node_or_null("ObjectivesPanel/MarginContainer/VBoxContainer/ObjectivesList") as VBoxContainer
	if not objectives_progress_bar:
		objectives_progress_bar = get_node_or_null("%ObjectivesProgressBar") as ProgressBar
	if not placement_hint_label:
		placement_hint_label = get_node_or_null("PlacementHintLabel") as UIPlacementHint
	if not production_banner:
		production_banner = get_node_or_null("%ProductionBanner") as UIBanner


func _setup_category_tool_buttons() -> void:
	var tool_entries: Array = [
		[road_tool_button, "道路", Constants.BuildingCategory.ROAD],
		[transportation_tool_button, "交通", Constants.BuildingCategory.TRANSPORTATION],
		[residential_tool_button, "住宅", Constants.BuildingCategory.RESIDENTIAL],
		[commercial_tool_button, "商业", Constants.BuildingCategory.COMMERCIAL],
		[industrial_tool_button, "工业", Constants.BuildingCategory.INDUSTRIAL],
		[agriculture_tool_button, "农业", Constants.BuildingCategory.AGRICULTURE],
		[healthcare_tool_button, "医疗", Constants.BuildingCategory.HEALTHCARE],
		[education_tool_button, "教育", Constants.BuildingCategory.EDUCATION],
		[civic_tool_button, "市政", Constants.BuildingCategory.CIVIC],
		[water_tool_button, "水利", Constants.BuildingCategory.WATER],
		[power_tool_button, "电力", Constants.BuildingCategory.POWER],
		[logistics_tool_button, "物流", Constants.BuildingCategory.LOGISTICS],
		[parks_tool_button, "公园", Constants.BuildingCategory.PARKS],
		[special_tool_button, "特殊", Constants.BuildingCategory.SPECIAL],
	]
	for entry in tool_entries:
		var tool_button: Button = entry[0]
		if tool_button and tool_button.has_method("setup"):
			tool_button.call("setup", null, entry[1], entry[2])


func _update_tool_selection(active_category: int) -> void:
	_bind_nodes()
	_active_tool_category = active_category
	if not category_tools_hbox:
		return
	for child in category_tools_hbox.get_children():
		if child is Button and child.has_method("set_selected"):
			child.call("set_selected", child.get("category_id") == active_category)


func _apply_top_bar_pill_styles() -> void:
	var pill_paths := [
		"TopBar/MarginContainer/HBoxContainer/CityStatusPill",
		"TopBar/MarginContainer/HBoxContainer/CityMetricsPill",
		"TopBar/MarginContainer/HBoxContainer/TimeControlPill",
	]
	for pill_path in pill_paths:
		var pill := get_node_or_null(pill_path) as PanelContainer
		if not pill:
			continue
		pill.add_theme_stylebox_override("panel", UIPanelStyles.make_hud_pill())


func _setup_top_bar_action_buttons() -> void:
	for button in [market_button, tech_button, milestone_button, speed_button, menu_button, bulldozer_tool_button]:
		if button:
			button.add_theme_font_size_override("font_size", 18)


func _play_ui_click() -> void:
	SoundEffectsManager.play_ui_click()


func _try_close_top_overlay() -> bool:
	if settings_panel and settings_panel.visible and settings_panel.has_method("close_settings_panel"):
		settings_panel.close_settings_panel()
		return true

	for panel_path in ["../MarketPanel", "../TechTreePanel", "../MilestonePanel"]:
		var panel := get_node_or_null(panel_path)
		if panel and panel.visible and panel.has_method("close_modal"):
			panel.close_modal()
			return true

	if save_slots_panel and save_slots_panel.visible and save_slots_panel.has_method("close"):
		save_slots_panel.close()
		return true

	if system_menu_panel and system_menu_panel.visible:
		GameManager.resume_game()
		return true

	var build_panel := get_node_or_null("../BuildPanel")
	if build_panel and build_panel.visible:
		build_panel.hide()
		return true

	return false


func _apply_objectives_panel_style() -> void:
	var panel := get_node_or_null("ObjectivesPanel") as PanelContainer
	if panel:
		UIPanelStyles.apply_panel_style(panel)
	var title := get_node_or_null("ObjectivesPanel/MarginContainer/VBoxContainer/Header/Title") as Label
	if title:
		title.add_theme_font_size_override("font_size", 18)
		title.add_theme_color_override("font_color", UIColorPalette.get_text_primary())


## 更新资源显示
func _update_resource_display() -> void:
	_bind_nodes()
	if not resource_bar:
		return

	# 清除现有显示
	for child in resource_bar.get_children():
		resource_bar.remove_child(child)
		child.queue_free()

	# 显示主要资源
	var main_resources := [
		ResourceManager.get_resource_amount(ResourceData.Ids.GOLD),
		ResourceManager.get_resource_amount(ResourceData.Ids.WOOD),
		ResourceManager.get_resource_amount(ResourceData.Ids.STONE),
		ResourceManager.get_resource_amount(ResourceData.Ids.FOOD),
		ResourceManager.get_resource_amount(ResourceData.Ids.WATER),
		ResourceManager.get_resource_amount(ResourceData.Ids.ENERGY)
	]

	var resource_names := ["金币", "木材", "石材", "粮食", "水资源", "电力"]

	var pop_chip: UIResourceChip = RESOURCE_CHIP_SCENE.instantiate()
	pop_chip.setup("人口", GameManager.population)
	resource_bar.add_child(pop_chip)

	for i in range(resource_names.size()):
		var chip: UIResourceChip = RESOURCE_CHIP_SCENE.instantiate()
		chip.setup(resource_names[i], main_resources[i])
		resource_bar.add_child(chip)


## 更新时间显示
func _update_time_display() -> void:
	_bind_nodes()
	if not time_label or not speed_button:
		return

	var game_time := GameManager.game_time
	var hours := fmod(game_time / 60.0, 24.0)
	var minutes := fmod(game_time, 60.0)
	time_label.text = "%02d:%02d" % [int(hours), int(minutes)]

	# 显示游戏速度
	speed_button.text = "x%.1f" % GameManager.time_scale


func _update_city_summary_display() -> void:
	_bind_nodes()
	if not city_summary_label:
		return

	city_summary_label.text = "%s | %s Lv.%d | 人口 %d/%d | 发展度 %d" % [
		GameManager.city_name if GameManager.city_name != "" else "未命名城市",
		CityLevelManager.get_milestone_name(GameManager.city_level),
		GameManager.city_level,
		GameManager.population,
		GameManager.max_population,
		CityLevelManager.development_xp,
	]


## 资源变更回调
func _on_resource_changed(_data) -> void:
	if _data is Dictionary:
		_handle_tutorial_completion(_tutorial_objectives.mark_resource_changed(_data))
	_update_resource_display()


func _get_building_name(building_id: String) -> String:
	var building := BuildingManager.get_building(building_id)
	if building:
		var config := BuildingDatabase.get_building_config(building.config_id)
		if config:
			return config.building_name
	return building_id


func _get_resource_names_from_step(step: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key in ["input", "output"]:
		var items: Array = step.get(key, [])
		for item in items:
			var resource_id: String = item.get("resource_id", "")
			if resource_id != "":
				result[resource_id] = _get_resource_display_name(resource_id)
	return result


func _get_current_amounts_from_step(step: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var input: Array = step.get("input", [])
	for item in input:
		var resource_id: String = item.get("resource_id", "")
		if resource_id != "":
			result[resource_id] = ResourceManager.get_resource_amount(resource_id)
	return result


func _get_resource_display_name(resource_id: String) -> String:
	var resource_path := "res://resources/resources/%s.tres" % resource_id
	if FileAccess.file_exists(resource_path):
		var resource = load(resource_path)
		if resource is ResourceData:
			return (resource as ResourceData).display_name
	return resource_id


## 建造开始回调
func _on_building_placed(instance) -> void:
	if not instance is BuildingInstance:
		return

	var config := BuildingDatabase.get_building_config(instance.config_id)
	var building_name: String = config.building_name if config else instance.config_id
	var build_time: float = config.build_time if config else 0.0
	show_notification(_feedback_formatter.format_building_started(building_name, build_time), 4.0)
	_update_city_summary_display()


## 建造完成回调
func _on_building_completed(instance) -> void:
	if not instance is BuildingInstance:
		return

	var config := BuildingDatabase.get_building_config(instance.config_id)
	var building_name: String = config.building_name if config else instance.config_id
	show_notification(_feedback_formatter.format_building_completed(building_name))
	_update_city_summary_display()
	_handle_tutorial_completion(_tutorial_objectives.mark_building_completed(instance.config_id))


## 建造失败回调
func _on_build_failed(data) -> void:
	if not data is Dictionary:
		return

	var building_name: String = data.get("building_name", "建筑")
	var reason: String = data.get("reason", "无法建造")
	show_notification("无法建造 %s：%s" % [building_name, reason])


func _on_production_status_changed(data) -> void:
	if not data is Dictionary:
		return

	_bind_nodes()
	var building_id: String = data.get("building_id", "")
	var building_name := _get_building_name(building_id)
	var status: String = data.get("status", "")
	var step: Dictionary = data.get("step", {})
	var reason := ""
	if status == "paused":
		reason = _feedback_formatter.format_production_blocked_reasons(data.get("blocked_reasons", []))
		if reason == "":
			reason = _feedback_formatter.format_missing_production_inputs(
				step,
				_get_current_amounts_from_step(step),
				_get_resource_names_from_step(step)
			)
	var notification_text := _feedback_formatter.format_production_status_notification(
		building_name,
		status,
		reason
	)

	if status == "paused" and notification_text != "":
		if production_banner:
			production_banner.show_banner(notification_text, UIBanner.BannerLevel.WARNING)
		return

	if status == "active" or status == "running":
		if production_banner:
			production_banner.clear_dismissed()
			production_banner.hide_banner()

	if notification_text != "":
		show_notification(notification_text, 4.0)


func _on_placement_feedback(data) -> void:
	_bind_nodes()
	if not placement_hint_label or not (data is Dictionary):
		return

	if not bool(data.get("is_placing", false)):
		placement_hint_label.visible = false
		return

	var building_name: String = data.get("building_name", "建筑")
	var grid_position: Vector2i = data.get("grid_position", Vector2i.ZERO)
	var can_place_here := bool(data.get("can_place", false))
	var reason: String = data.get("reason", "")
	var recommended_position: Vector2i = data.get("recommended_grid_position", Vector2i(-1, -1))
	var recommendation_text := ""
	if recommended_position.x >= 0 and recommended_position.y >= 0:
		recommendation_text = " | 推荐地块 %d,%d" % [
			recommended_position.x,
			recommended_position.y,
		]

	if can_place_here:
		placement_hint_label.set_hint(
			"%s 可建造 | 地块 %d,%d%s" % [
				building_name,
				grid_position.x,
				grid_position.y,
				recommendation_text,
			],
			UIPlacementHint.HintState.OK
		)
	else:
		placement_hint_label.set_hint(
			"%s 不可建造：%s | 地块 %d,%d%s" % [
				building_name,
				reason if reason != "" else "请选择可建造地块",
				grid_position.x,
				grid_position.y,
				recommendation_text,
			],
			UIPlacementHint.HintState.ERROR
		)

	placement_hint_label.visible = true


func _on_game_feedback_refresh(_data = null) -> void:
	_tutorial_objectives.reset()
	_sync_tutorial_from_current_game()
	if _data is Dictionary:
		_restore_tutorial_from_save_data(_data)
	_update_resource_display()
	_update_city_summary_display()
	_update_tutorial_display()


func _on_game_loaded(data = null) -> void:
	_on_game_feedback_refresh(data)
	if data is Dictionary:
		_show_loaded_game_feedback(data)


func _on_game_state_changed(state) -> void:
	_update_system_menu_visibility(state)


func _update_system_menu_visibility(state) -> void:
	_bind_nodes()
	if not system_menu_panel:
		return
	system_menu_panel.visible = state == Constants.GameState.PAUSED


func _on_game_saving(_data = null) -> void:
	_handle_tutorial_completion(_tutorial_objectives.mark_saved())


func _on_game_saved(_data = null) -> void:
	_handle_tutorial_completion(_tutorial_objectives.mark_saved())


func _sync_tutorial_from_current_game() -> void:
	_tutorial_objectives.mark_existing_buildings(BuildingManager.get_all_buildings())


func _restore_tutorial_from_last_loaded_save() -> void:
	var save_data := SaveSystem.get_last_loaded_save_data()
	if not save_data.is_empty():
		_restore_tutorial_from_save_data(save_data)


func _show_loaded_game_feedback_from_last_loaded_save() -> void:
	var save_data := SaveSystem.get_last_loaded_save_data()
	if not save_data.is_empty():
		_show_loaded_game_feedback(save_data)


func _show_loaded_game_feedback(save_data: Dictionary) -> void:
	var city_name: String = save_data.get("city_name", GameManager.city_name)
	var summary := SaveSystem.format_save_summary({
		"city_name": city_name,
		"city_level": save_data.get("city_level", GameManager.city_level),
		"population": save_data.get("population", GameManager.population),
		"max_population": save_data.get("max_population", GameManager.max_population),
		"building_count": save_data.get("buildings", BuildingManager.get_all_buildings()).size(),
		"game_time": save_data.get("game_time", GameManager.game_time),
	})
	show_notification("已载入 %s\n%s" % [city_name, summary], 4.0)


func _restore_tutorial_from_save_data(save_data: Dictionary) -> void:
	var tutorial_data: Dictionary = save_data.get("tutorial_objectives", {})
	if tutorial_data.is_empty():
		return
	_tutorial_objectives.load_from_dict(tutorial_data)


func get_tutorial_save_data() -> Dictionary:
	return _tutorial_objectives.to_dict()


func _handle_tutorial_completion(completed: Dictionary) -> void:
	if completed.is_empty():
		return
	_update_tutorial_display()
	var reward_text: String = completed.get("reward_text", "")
	if reward_text != "":
		show_notification("目标完成：%s\n%s" % [completed.get("text", "新手目标"), reward_text])
	else:
		show_notification("目标完成：%s" % completed.get("text", "新手目标"))


func _update_tutorial_display() -> void:
	_bind_nodes()
	if not objectives_list:
		return

	var completed_count := _tutorial_objectives.get_completed_count()
	var total_count := _tutorial_objectives.get_total_count()
	if objectives_progress_label:
		objectives_progress_label.text = "%d/%d" % [completed_count, total_count]
	if objectives_progress_bar and total_count > 0:
		objectives_progress_bar.max_value = float(total_count)
		objectives_progress_bar.value = float(completed_count)
	if objective_stage_label:
		objective_stage_label.text = _tutorial_objectives.get_current_stage_title()
	if objectives_hint_label:
		objectives_hint_label.text = _tutorial_objectives.get_current_stage_description() + "\n下一步：" + _tutorial_objectives.get_current_hint()
	if objective_reward_label:
		objective_reward_label.text = _tutorial_objectives.get_current_reward_text()

	for child in objectives_list.get_children():
		objectives_list.remove_child(child)
		child.queue_free()

	for objective in _tutorial_objectives.get_display_rows():
		var row: UIObjectiveRow = OBJECTIVE_ROW_SCENE.instantiate()
		row.custom_minimum_size = Vector2(296, 0)
		row.setup(objective.get("text", ""), bool(objective.get("completed", false)))
		objectives_list.add_child(row)

	_sync_visible_build_panel_recommendation()


## 打开建造面板
func _on_build_pressed() -> void:
	_on_category_tool_pressed(Constants.BuildingCategory.RESIDENTIAL)


func _sync_visible_build_panel_recommendation() -> void:
	var build_panel := get_node_or_null("../BuildPanel")
	if build_panel and build_panel.visible:
		_sync_build_panel_recommendation(build_panel)


func _sync_build_panel_recommendation(build_panel: Node) -> void:
	if build_panel and build_panel.has_method("set_recommended_building_id"):
		build_panel.call(
			"set_recommended_building_id",
			_tutorial_objectives.get_current_target_building_id()
		)


func _on_category_tool_pressed(category: int) -> void:
	_play_ui_click()
	var build_panel := get_node_or_null("../BuildPanel")
	if build_panel and build_panel.has_method("open_category"):
		_sync_build_panel_recommendation(build_panel)
		build_panel.call("open_category", category)
	_update_tool_selection(category)


func _on_bulldozer_pressed() -> void:
	_play_ui_click()
	_update_tool_selection(-1)
	bulldozer_requested.emit()


func _on_market_pressed() -> void:
	_play_ui_click()
	var market_panel := get_node_or_null("../MarketPanel")
	if market_panel and market_panel.has_method("open_panel"):
		market_panel.call("open_panel")


func _on_tech_pressed() -> void:
	_play_ui_click()
	var tech_panel := get_node_or_null("../TechTreePanel")
	if tech_panel and tech_panel.has_method("open_panel"):
		tech_panel.call("open_panel")


func _on_development_xp_changed(_data = null) -> void:
	_update_city_summary_display()


func _on_milestone_pressed() -> void:
	_play_ui_click()
	var milestone_panel := get_node_or_null("../MilestonePanel")
	if milestone_panel and milestone_panel.has_method("open_panel"):
		milestone_panel.call("open_panel")


func _on_city_level_up(data = null) -> void:
	_update_city_summary_display()
	var milestone_name := CityLevelManager.get_milestone_name(GameManager.city_level)
	var reward_gold := 0
	if data is Dictionary:
		if data.has("milestone_name"):
			milestone_name = str(data.get("milestone_name", milestone_name))
		var report = data.get("report", {})
		if report is Dictionary:
			reward_gold = int(report.get("reward_gold", 0))
	var reward_text := ""
	if reward_gold > 0:
		reward_text = "\n奖励金币 %d" % reward_gold
	show_notification("里程碑达成：%s（Lv.%d）%s" % [
		milestone_name,
		GameManager.city_level,
		reward_text,
	], 5.0)


## 保存当前游戏
func save_current_game() -> void:
	_bind_nodes()
	_save_slots_action = "save"
	if save_slots_panel and save_slots_panel.has_method("open_for_save"):
		save_slots_panel.open_for_save()
	else:
		_on_save_slot_selected("autosave")


func _on_save_slot_selected(save_id: String) -> void:
	if _save_slots_action == "load":
		_load_selected_slot(save_id)
		return

	if SaveSystem.save_game(save_id):
		if save_slots_panel and save_slots_panel.has_method("refresh_slot_summaries"):
			save_slots_panel.refresh_slot_summaries()
		show_notification("游戏已保存：%s" % _get_save_slot_label(save_id))
	else:
		show_notification("保存失败：%s" % _get_save_slot_label(save_id))


func _load_selected_slot(save_id: String) -> void:
	var slot_label := _get_save_slot_label(save_id)
	show_notification("读取中：%s" % slot_label, 1.2)
	await get_tree().process_frame
	if SaveSystem.load_game(save_id):
		GameManager.resume_game()
		if system_menu_panel:
			system_menu_panel.visible = false
		show_notification("已读取：%s" % slot_label)
	else:
		show_notification("读取失败：%s" % slot_label)
		if save_slots_panel and save_slots_panel.has_method("refresh_slot_summaries"):
			save_slots_panel.refresh_slot_summaries()


func _get_save_slot_label(save_id: String) -> String:
	for slot in SaveSystem.get_standard_save_slots():
		if slot.get("id", "") == save_id:
			return slot.get("label", save_id)
	return save_id


func open_system_menu() -> void:
	_play_ui_click()
	if GameManager.current_state == Constants.GameState.PLAYING:
		GameManager.pause_game()
	else:
		_update_system_menu_visibility(Constants.GameState.PAUSED)


func _on_resume_pressed() -> void:
	GameManager.resume_game()


func _on_system_menu_save_pressed() -> void:
	_save_slots_action = "save"
	if save_slots_panel:
		save_slots_panel.open_for_save()


func _on_system_menu_load_pressed() -> void:
	_save_slots_action = "load"
	if save_slots_panel:
		save_slots_panel.open_for_load()


func _on_system_menu_settings_pressed() -> void:
	open_settings_panel()


func open_settings_panel() -> void:
	if settings_panel and settings_panel.has_method("open_settings_panel"):
		settings_panel.open_settings_panel()


func _on_return_main_menu_pressed() -> void:
	_show_return_main_menu_confirmation()


func _show_return_main_menu_confirmation() -> void:
	_bind_nodes()
	if return_main_menu_confirm_dialog:
		return_main_menu_confirm_dialog.dialog_text = "返回主菜单会离开当前城市，请确认已经保存。"
		return_main_menu_confirm_dialog.popup_centered()
	else:
		_return_to_main_menu()


func _return_to_main_menu() -> void:
	GameManager.change_state(Constants.GameState.MAIN_MENU)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


## 切换游戏速度
func _on_speed_pressed() -> void:
	_play_ui_click()
	current_speed_index = (current_speed_index + 1) % speed_options.size()
	GameManager.set_time_scale(speed_options[current_speed_index])


## 显示通知
func show_notification(text: String, duration: float = 3.0) -> void:
	_bind_nodes()
	if not notification_panel:
		return

	while notification_panel.get_child_count() >= MAX_TOASTS:
		var oldest := notification_panel.get_child(0)
		notification_panel.remove_child(oldest)
		oldest.queue_free()

	var toast: UIToast = TOAST_SCENE.instantiate()
	notification_panel.add_child(toast)
	toast.show_message(text, duration)
