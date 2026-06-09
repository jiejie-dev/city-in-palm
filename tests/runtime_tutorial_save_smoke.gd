extends SceneTree

const SAVE_ID := "tutorial_objectives_smoke"

var _failed := false
var _save_system: Node
var _game_manager: Node
var _settings_manager: Node
var _event_system: Node
var _building_manager: Node
var _grid_manager: Node
var _resource_manager: Node
var _production_manager: Node


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame

	_save_system = root.get_node_or_null("SaveSystem")
	_game_manager = root.get_node_or_null("GameManager")
	_settings_manager = root.get_node_or_null("SettingsManager")
	_event_system = root.get_node_or_null("EventSystem")
	_building_manager = root.get_node_or_null("BuildingManager")
	_grid_manager = root.get_node_or_null("GridManager")
	_resource_manager = root.get_node_or_null("ResourceManager")
	_production_manager = root.get_node_or_null("ProductionManager")
	_check(_save_system != null, "找到 SaveSystem")
	_check(_game_manager != null, "找到 GameManager")
	_check(_settings_manager != null, "找到 SettingsManager")
	_check(_event_system != null, "找到 EventSystem")
	_check(_building_manager != null, "找到 BuildingManager")
	_check(_grid_manager != null, "找到 GridManager")
	_check(_resource_manager != null, "找到 ResourceManager")
	_check(_production_manager != null, "找到 ProductionManager")
	if _failed:
		_finish(null)
		return

	var game_scene: Node = load("res://scenes/game_scene.tscn").instantiate()
	root.add_child(game_scene)
	current_scene = game_scene
	await process_frame
	await process_frame
	_prepare_test_road_network()

	var hud := game_scene.get_node_or_null("HUD")
	if hud and hud.has_method("_update_resource_display"):
		hud.call("_update_resource_display")
	_check(hud != null, "游戏场景包含 HUD")
	_check(_hud_resource_bar_shows_v01_resources(hud), "HUD 资源栏显示 v0.1 主要资源")
	_check(await _hud_build_panel_highlights_current_objective(game_scene), "建造面板高亮并选中当前目标建筑")
	_check(await _placement_mode_shows_recommended_tile(game_scene), "放置模式显示推荐地块")
	_check(await _hud_building_started_notification(game_scene), "HUD 显示建造开始与预计完成时间")
	_check(await _building_info_shows_construction_remaining_time(game_scene), "建筑信息面板显示建造进度与剩余时间")
	_check(await _building_info_shows_paused_production_missing_inputs(game_scene), "建筑信息面板显示生产资源缺口")
	_check(await _hud_objectives_show_stage_and_reward(hud), "HUD 新手目标显示阶段与奖励反馈")
	_check(await _completed_building_gets_map_highlight(game_scene), "建造完成后地图高亮完成建筑")
	_check(_hud_placement_feedback_updates_hint(hud), "HUD 显示建造放置反馈")
	_check(await _building_info_demolish_requires_confirmation(game_scene), "建筑信息面板拆除前需要确认")
	_check(_hud_save_slots_panel_can_save(hud), "HUD 存档槽面板可以保存到手动槽")
	_check(await _hud_system_menu_can_pause_and_resume(hud), "HUD 系统菜单可以暂停并继续游戏")
	_check(_hud_settings_panel_can_update_settings(hud), "HUD 设置面板可以更新并应用本地设置")

	_save_system.call("delete_save", SAVE_ID)
	_check(_save_system.call("save_game", SAVE_ID), "可以保存带 HUD 的临时存档")

	var save_data := _read_save_file(SAVE_ID)
	var tutorial_data: Dictionary = save_data.get("tutorial_objectives", {})
	var completed_ids: Array = tutorial_data.get("completed_ids", [])
	_check(completed_ids.has("save_game"), "存档写入保存目标完成状态")

	_check(_save_system.call("load_game", SAVE_ID), "可以读取临时存档")

	var loaded_scene := _reload_game_scene(game_scene)
	await process_frame

	var loaded_hud := loaded_scene.get_node_or_null("HUD")
	_check(_hud_has_loaded_notification(loaded_hud), "读档后 HUD 显示已载入通知")
	_check(_hud_city_summary_mentions_city(loaded_hud, "新城市"), "读档后 HUD 显示当前城市摘要")
	_check(await _hud_return_main_menu_requires_confirmation(loaded_hud), "HUD 返回主菜单前需要确认")

	_finish(loaded_scene)


func _hud_resource_bar_shows_v01_resources(hud: Node) -> bool:
	if not hud:
		return false
	var resource_bar := hud.get_node_or_null("TopBar/MarginContainer/HBoxContainer/CityMetricsPill/MarginContainer/ResourceBar")
	if not resource_bar:
		return false
	return (
		_node_tree_contains_text(resource_bar, "金币")
		and _node_tree_contains_text(resource_bar, "木材")
		and _node_tree_contains_text(resource_bar, "石材")
		and _node_tree_contains_text(resource_bar, "铁矿石")
		and _node_tree_contains_text(resource_bar, "粮食")
		and _node_tree_contains_text(resource_bar, "水资源")
		and _node_tree_contains_text(resource_bar, "电力")
		and _node_tree_contains_text(resource_bar, "煤炭")
	)


func _prepare_test_road_network() -> void:
	if not _grid_manager:
		return

	for x in range(45, 51):
		_grid_manager.call("set_road_tile", Vector2i(x, 45))
	for y in range(45, 50):
		_grid_manager.call("set_road_tile", Vector2i(50, y))

	_grid_manager.call("register_utility_source", Vector2i(45, 45), "power")
	_grid_manager.call("register_utility_source", Vector2i(47, 45), "water")
	_grid_manager.call("register_utility_source", Vector2i(49, 45), "sewage")


func _hud_build_panel_highlights_current_objective(game_scene: Node) -> bool:
	if not game_scene:
		return false

	var hud := game_scene.get_node_or_null("HUD")
	var build_panel := game_scene.get_node_or_null("BuildPanel")
	if not hud or not build_panel:
		return false

	hud.call("_on_build_pressed")
	await process_frame

	var selected = build_panel.get("selected_building")
	var recommended_id: String = build_panel.get("recommended_building_id")
	var highlighted := _node_tree_contains_text(build_panel, "推荐")
	var selected_stone_cottage := false
	if selected is Object:
		selected_stone_cottage = selected.get("id") == "stone_cottage"
	var showed_panel: bool = build_panel.visible

	build_panel.visible = false
	return showed_panel and recommended_id == "stone_cottage" and highlighted and selected_stone_cottage


func _placement_mode_shows_recommended_tile(game_scene: Node) -> bool:
	if not game_scene:
		return false

	var hud := game_scene.get_node_or_null("HUD")
	var build_panel := game_scene.get_node_or_null("BuildPanel")
	var placer := game_scene.get_node_or_null("BuildingPlacer")
	if not hud or not build_panel or not placer:
		return false

	hud.call("_on_build_pressed")
	await process_frame
	build_panel.call("_on_build_pressed")
	await process_frame

	var placement_hint: Node = hud.get_node_or_null("%PlacementHintLabel")
	var recommendation_root := placer.get_node_or_null("RecommendedFootprintFeedback")
	var feedback: Dictionary = placer.call("get_current_placement_feedback")
	var recommended_position: Vector2i = feedback.get("recommended_grid_position", Vector2i.ZERO)

	var has_recommendation := (
		bool(placer.get("is_placing"))
		and recommendation_root != null
		and recommended_position == Vector2i(50, 50)
		and placement_hint != null
		and placement_hint.visible
		and str(placement_hint.get("text")).contains("推荐地块")
		and str(placement_hint.get("text")).contains("50,50")
	)

	placer.call("cancel_placement")
	await process_frame
	return has_recommendation


func _hud_building_started_notification(game_scene: Node) -> bool:
	if not game_scene or not _building_manager:
		return false

	var hud := game_scene.get_node_or_null("HUD")
	var notification_panel := hud.get_node_or_null("NotificationPanel") if hud else null
	if not hud or not notification_panel:
		return false

	var instance = _building_manager.call("start_building", "stone_cottage", Vector2i(47, 46))
	await process_frame
	if not instance:
		return false

	var showed_started := _node_tree_contains_text(notification_panel, "已开始建造")
	var showed_name := _node_tree_contains_text(notification_panel, "石砌小屋")
	var showed_estimate := _node_tree_contains_text(notification_panel, "预计 8秒完成")

	_building_manager.call("demolish_building", instance.id)
	return showed_started and showed_name and showed_estimate


func _building_info_shows_construction_remaining_time(game_scene: Node) -> bool:
	if not game_scene or not _building_manager or not _event_system:
		return false

	var panel := game_scene.get_node_or_null("BuildingInfoPanel")
	var hud := game_scene.get_node_or_null("HUD")
	var placer := game_scene.get_node_or_null("BuildingPlacer")
	if not panel or not hud or not placer:
		return false

	var instance = _building_manager.call("start_building", "farm", Vector2i(48, 46))
	await process_frame
	if not instance:
		return false

	panel.call("_on_building_selected", instance)
	await process_frame

	var status_label := panel.get_node_or_null("%StatusLabel") as Label
	var remaining_label := panel.get_node_or_null("%ConstructionRemainingLabel") as Label
	var progress_bar := panel.get_node_or_null("%ProgressBar") as ProgressBar
	var production_label := panel.get_node_or_null("%ProductionLabel") as Label
	if not status_label or not remaining_label or not progress_bar or not production_label:
		_building_manager.call("demolish_building", instance.id)
		return false

	var showed_initial: bool = (
		panel.visible
		and status_label.text.contains("建造中")
		and remaining_label.visible
		and remaining_label.text.begins_with("剩余: ")
		and remaining_label.text.ends_with("秒")
		and progress_bar.visible
	)

	instance.construction_progress = 0.6
	panel.call("refresh_selected_building")
	await process_frame

	var refreshed_progress: bool = (
		status_label.text.contains("60%")
		and progress_bar.value >= 59.0
		and progress_bar.value <= 61.0
	)

	instance.is_under_construction = false
	instance.construction_progress = 1.0
	_event_system.call("publish", GameEvents.BUILDING_COMPLETED, instance)
	await process_frame

	var completed_refresh: bool = (
		status_label.text == "运行中"
		and remaining_label.visible == false
		and not production_label.text.contains("建造中")
		and production_label.text != ""
	)

	_building_manager.call("demolish_building", instance.id)
	panel.hide()
	return showed_initial and refreshed_progress and completed_refresh


func _building_info_shows_paused_production_missing_inputs(game_scene: Node) -> bool:
	if not game_scene or not _building_manager or not _resource_manager or not _production_manager:
		return false

	var panel := game_scene.get_node_or_null("BuildingInfoPanel")
	var hud := game_scene.get_node_or_null("HUD")
	var placer := game_scene.get_node_or_null("BuildingPlacer")
	if not panel or not hud or not placer:
		return false

	var chain_id := "smoke_water_chain"
	var chain_configs: Dictionary = _production_manager.call("get_all_chain_configs")
	var had_previous_config := chain_configs.has(chain_id)
	var previous_config = chain_configs.get(chain_id)
	var water_before: int = _resource_manager.call("get_resource_amount", ResourceData.Ids.WATER)

	var chain_config := ProductionChain.new()
	chain_config.id = chain_id
	chain_config.chain_name = "灌溉生产"
	chain_config.steps = [{
		"step_name": "灌溉",
		"building_id": "farm",
		"input": [{"resource_id": ResourceData.Ids.WATER, "amount_per_cycle": 4}],
		"output": [{"resource_id": ResourceData.Ids.FOOD, "amount_per_cycle": 15}],
		"production_time": 8.0,
		"base_efficiency": 1.0
	}]
	chain_configs[chain_id] = chain_config

	var instance = _building_manager.call("start_building", "farm", Vector2i(45, 46))
	await process_frame
	if not instance:
		_restore_smoke_chain_config(chain_configs, chain_id, had_previous_config, previous_config)
		return false

	instance.is_under_construction = false
	instance.construction_progress = 0.0
	placer.call("_spawn_building_object", instance)
	await process_frame

	var building_node: Node = placer.get_node_or_null("Building_%s" % instance.id)
	if not building_node:
		_building_manager.call("demolish_building", instance.id)
		_restore_smoke_chain_config(chain_configs, chain_id, had_previous_config, previous_config)
		return false

	_resource_manager.call("remove_resource", ResourceData.Ids.WATER, water_before)

	var chain = _production_manager.call("create_production_chain", chain_id, instance.id)
	panel.call("_on_building_selected", instance)
	await process_frame

	var production_label := panel.get_node_or_null("%ProductionLabel") as Label
	var text := production_label.text if production_label else ""
	var production_panel_removed: bool = hud.get_node_or_null("ProductionPanel") == null
	var notification_panel: Node = hud.get_node_or_null("NotificationPanel")
	var shows_missing_inputs_in_panel: bool = (
		chain != null
		and chain.is_paused
		and text.contains("暂停")
		and text.contains("缺少：水资源还差 4")
		and text.contains("+15 粮食/8秒")
	)
	var shows_paused_notification: bool = (
		notification_panel != null
		and _node_tree_contains_text(notification_panel, "生产暂停")
		and _node_tree_contains_text(notification_panel, "缺少：水资源还差 4")
	)
	var map_marker_visible: bool = building_node.get_node_or_null("ProductionStatusMarker") != null

	_resource_manager.call("add_resource", ResourceData.Ids.WATER, 4)
	await process_frame
	await process_frame

	var recovered: bool = chain != null and not chain.is_paused and chain.is_active
	var shows_recovered_notification: bool = (
		notification_panel != null
		and _node_tree_contains_text(notification_panel, "生产已恢复")
	)
	var map_marker_removed: bool = building_node.get_node_or_null("ProductionStatusMarker") == null

	_building_manager.call("demolish_building", instance.id)
	_restore_smoke_chain_config(chain_configs, chain_id, had_previous_config, previous_config)
	var water_after: int = _resource_manager.call("get_resource_amount", ResourceData.Ids.WATER)
	if water_after < water_before:
		_resource_manager.call("add_resource", ResourceData.Ids.WATER, water_before - water_after)
	elif water_after > water_before:
		_resource_manager.call("remove_resource", ResourceData.Ids.WATER, water_after - water_before)
	panel.hide()

	return (
		shows_missing_inputs_in_panel
		and production_panel_removed
		and map_marker_visible
		and recovered
		and map_marker_removed
	)


func _restore_smoke_chain_config(
	chain_configs: Dictionary,
	chain_id: String,
	had_previous_config: bool,
	previous_config
) -> void:
	if had_previous_config:
		chain_configs[chain_id] = previous_config
	else:
		chain_configs.erase(chain_id)


func _completed_building_gets_map_highlight(game_scene: Node) -> bool:
	if not game_scene or not _building_manager or not _event_system:
		return false

	var placer := game_scene.get_node_or_null("BuildingPlacer")
	if not placer:
		return false

	var instance = _building_manager.call("start_building", "stone_cottage", Vector2i(49, 46))
	await process_frame
	if not instance:
		return false

	placer.call("_spawn_building_object", instance)
	await process_frame

	var building_node := placer.get_node_or_null("Building_%s" % instance.id)
	if not building_node:
		_building_manager.call("demolish_building", instance.id)
		return false

	_event_system.call("publish", GameEvents.BUILDING_COMPLETED, instance)
	await process_frame

	var highlighted := building_node.get_node_or_null("CompletionHighlight") != null
	var has_visible_tile := building_node.get_node_or_null("CompletionHighlight/HighlightTile") != null

	_building_manager.call("demolish_building", instance.id)
	return highlighted and has_visible_tile


func _hud_save_slots_panel_can_save(hud: Node) -> bool:
	if not hud:
		return false

	var save_slots_panel := hud.get_node_or_null("SaveSlotsPanel")
	if not save_slots_panel:
		return false

	_save_system.call("delete_save", "slot_1")
	save_slots_panel.call("open_for_save")
	await process_frame
	var slot_list := save_slots_panel.get_node_or_null("%SlotList")
	if not slot_list or slot_list.get_child_count() != 7:
		return false

	save_slots_panel.call("_on_slot_pressed", "slot_1", "手动槽 1")
	await process_frame
	save_slots_panel.call("_on_action_pressed")
	await process_frame
	var saved := bool(_save_system.call("save_exists", "slot_1"))
	var refreshed := _slot_list_mentions(slot_list, "手动槽 1 | 新城市")
	var stayed_open: bool = save_slots_panel.visible

	save_slots_panel.call("_on_slot_pressed", "slot_1", "手动槽 1")
	await process_frame
	save_slots_panel.call("_on_action_pressed")
	await process_frame
	var overwrite_dialog := save_slots_panel.get_node_or_null("%OverwriteConfirmModal")
	var asked_for_overwrite: bool = overwrite_dialog != null and overwrite_dialog.visible
	if overwrite_dialog:
		overwrite_dialog.emit_signal("confirmed")
		await process_frame
	var still_saved := bool(_save_system.call("save_exists", "slot_1"))

	_save_system.call("delete_save", "slot_1")
	return saved and refreshed and stayed_open and asked_for_overwrite and still_saved


func _hud_placement_feedback_updates_hint(hud: Node) -> bool:
	if not hud:
		return false

	var placement_hint: Node = hud.get_node_or_null("%PlacementHintLabel")
	if not placement_hint:
		return false

	_event_system.call("publish", GameEvents.BUILDING_PLACEMENT_FEEDBACK, {
		"is_placing": true,
		"building_name": "石砌小屋",
		"grid_position": Vector2i(50, 50),
		"can_place": false,
		"reason": "已有建筑占用",
	})

	var showed_reason := (
		placement_hint.visible
		and str(placement_hint.get("text")).contains("石砌小屋")
		and str(placement_hint.get("text")).contains("已有建筑占用")
	)

	_event_system.call("publish", GameEvents.BUILDING_PLACEMENT_FEEDBACK, {"is_placing": false})
	var hid_after_stop := placement_hint.visible == false

	return showed_reason and hid_after_stop


func _hud_objectives_show_stage_and_reward(hud: Node) -> bool:
	if not hud or not _event_system or not _building_manager:
		return false

	var stage_label := hud.get_node_or_null("%ObjectiveStageLabel") as Label
	var reward_label := hud.get_node_or_null("%ObjectiveRewardLabel") as Label
	var notification_panel := hud.get_node_or_null("NotificationPanel")
	if not stage_label or not reward_label or not notification_panel:
		return false

	var initial_guidance := (
		stage_label.text == "阶段 1：安顿居民"
		and reward_label.text == "奖励：解锁基础生产目标"
	)

	var instance = _building_manager.call("start_building", "stone_cottage", Vector2i(46, 46))
	if not instance:
		return false

	_event_system.call("publish", GameEvents.BUILDING_COMPLETED, instance)
	await process_frame

	var notification_mentions_reward := false
	for child in notification_panel.get_children():
		if child is Label and child.text.contains("奖励：解锁基础生产目标"):
			notification_mentions_reward = true
			break

	var advanced_stage := stage_label.text == "阶段 2：建立木材循环"
	_building_manager.call("demolish_building", instance.id)

	return initial_guidance and notification_mentions_reward and advanced_stage


func _building_info_demolish_requires_confirmation(game_scene: Node) -> bool:
	if not game_scene or not _building_manager:
		return false

	var panel := game_scene.get_node_or_null("BuildingInfoPanel")
	if not panel:
		return false

	var instance = _building_manager.call("start_building", "stone_cottage", Vector2i(46, 46))
	if not instance:
		return false

	panel.call("_on_building_selected", instance)
	await process_frame

	var demolish_button := panel.get_node_or_null("%DemolishButton") as Button
	var hud := game_scene.get_node_or_null("HUD")
	var confirm_modal := hud.get_node_or_null("DemolishConfirmModal") as UIConfirmModal if hud else null
	if not demolish_button or not confirm_modal:
		return false

	var building_count_before: int = _building_manager.call("get_building_count")
	demolish_button.pressed.emit()
	await process_frame

	var asked_for_confirmation: bool = confirm_modal.visible
	var still_exists_before_confirm: bool = _building_manager.call("get_building", instance.id) != null
	var count_unchanged: bool = int(_building_manager.call("get_building_count")) == building_count_before

	confirm_modal.emit_signal("confirmed")
	await process_frame

	var removed_after_confirm: bool = _building_manager.call("get_building", instance.id) == null
	var panel_hidden: bool = panel.visible == false

	return (
		asked_for_confirmation
		and still_exists_before_confirm
		and count_unchanged
		and removed_after_confirm
		and panel_hidden
	)


func _slot_list_mentions(slot_list: Node, text: String) -> bool:
	for child in slot_list.get_children():
		if child is Button and child.text.contains(text):
			return true
	return false


func _hud_system_menu_can_pause_and_resume(hud: Node) -> bool:
	if not hud or not hud.has_method("open_system_menu"):
		return false

	hud.call("open_system_menu")
	await process_frame

	var system_menu := hud.get_node_or_null("SystemMenuPanel")
	if not system_menu or not system_menu.visible:
		return false
	if int(_game_manager.get("current_state")) != Constants.GameState.PAUSED:
		return false

	var resume_button := system_menu.get_node_or_null("%ResumeButton") as Button
	if not resume_button:
		return false
	resume_button.pressed.emit()
	await process_frame

	return (
		int(_game_manager.get("current_state")) == Constants.GameState.PLAYING
		and system_menu.visible == false
	)


func _hud_return_main_menu_requires_confirmation(hud: Node) -> bool:
	if not is_instance_valid(hud) or not hud.has_method("open_system_menu"):
		return false

	hud.call("open_system_menu")
	await process_frame
	if not is_instance_valid(hud):
		return false

	var game_scene := hud.get_parent()
	var system_menu := hud.get_node_or_null("SystemMenuPanel")
	var return_button := system_menu.get_node_or_null("%ReturnMainMenuButton") as Button if system_menu else null
	var confirm_modal := system_menu.get_node_or_null("%ReturnMainMenuConfirmModal") as UIConfirmModal if system_menu else null
	if not system_menu or not return_button or not confirm_modal:
		return false

	return_button.pressed.emit()
	await process_frame

	var dialog_visible := is_instance_valid(confirm_modal) and confirm_modal.visible
	var stayed_on_game_scene := is_instance_valid(game_scene) and current_scene == game_scene

	if is_instance_valid(confirm_modal):
		confirm_modal.close_modal()
	if is_instance_valid(system_menu):
		system_menu.visible = false
	if is_instance_valid(game_scene):
		_game_manager.call("resume_game")
	await process_frame

	return dialog_visible and stayed_on_game_scene


func _hud_settings_panel_can_update_settings(hud: Node) -> bool:
	if not hud or not hud.has_method("open_settings_panel") or not _settings_manager:
		return false

	var original_settings: Dictionary = _settings_manager.call("to_dict")
	hud.call("open_settings_panel")

	var settings_panel := hud.get_node_or_null("SettingsPanel")
	if not settings_panel or not settings_panel.visible:
		return false

	var volume_slider := settings_panel.get_node_or_null("%MasterVolumeSlider") as HSlider
	var drag_slider := settings_panel.get_node_or_null("%CameraDragSlider") as HSlider
	var zoom_slider := settings_panel.get_node_or_null("%CameraZoomSlider") as HSlider
	var auto_save_toggle := settings_panel.get_node_or_null("%AutoSaveToggle") as CheckBox
	if not volume_slider or not drag_slider or not zoom_slider or not auto_save_toggle:
		return false

	volume_slider.value = 0.6
	drag_slider.value = 0.65
	zoom_slider.value = 21.0
	auto_save_toggle.button_pressed = false
	settings_panel.call("_on_setting_changed")

	var updated := (
		is_equal_approx(float(_settings_manager.get("master_volume")), 0.6)
		and is_equal_approx(float(_settings_manager.get("camera_drag_sensitivity")), 0.65)
		and is_equal_approx(float(_settings_manager.get("camera_zoom_speed")), 21.0)
		and bool(_settings_manager.get("auto_save_enabled")) == false
		and bool(_game_manager.get("auto_save_enabled")) == false
	)

	_settings_manager.call("update_settings", original_settings)
	return updated


func _reload_game_scene(current_game_scene: Node) -> Node:
	if current_scene == current_game_scene:
		current_scene = null
	root.remove_child(current_game_scene)
	current_game_scene.free()

	var loaded_scene: Node = load("res://scenes/game_scene.tscn").instantiate()
	root.add_child(loaded_scene)
	current_scene = loaded_scene
	return loaded_scene


func _hud_has_loaded_notification(hud: Node) -> bool:
	if not hud:
		return false
	var notification_panel := hud.get_node_or_null("NotificationPanel")
	if not notification_panel:
		return false
	for child in notification_panel.get_children():
		if child is Label and child.text.contains("已载入"):
			return true
	return false


func _hud_city_summary_mentions_city(hud: Node, city_name: String) -> bool:
	if not hud:
		return false
	var city_summary := hud.get_node_or_null("%CitySummaryLabel") as Label
	return city_summary != null and city_summary.text.contains(city_name)


func _node_tree_contains_text(root_node: Node, text: String) -> bool:
	if root_node is Button and root_node.text.contains(text):
		return true
	if root_node is Label and root_node.text.contains(text):
		return true
	for child in root_node.get_children():
		if _node_tree_contains_text(child, text):
			return true
	return false


func _read_save_file(save_id: String) -> Dictionary:
	var file_path := "user://save/save_%s.json" % save_id
	if not FileAccess.file_exists(file_path):
		_check(false, "临时存档文件存在")
		return {}

	var file := FileAccess.open(file_path, FileAccess.READ)
	if not file:
		_check(false, "可以读取临时存档文件")
		return {}

	var json_string := file.get_as_text()
	file.close()

	var json := JSON.new()
	if json.parse(json_string) != OK:
		_check(false, "临时存档 JSON 可解析")
		return {}

	return json.data if json.data is Dictionary else {}


func _check(condition: bool, message: String) -> void:
	if condition:
		print("[tutorial save smoke] 通过: %s" % message)
	else:
		_failed = true
		push_error("[tutorial save smoke] 失败: %s" % message)


func _finish(game_scene: Node) -> void:
	if _save_system:
		_save_system.call("delete_save", SAVE_ID)
	if game_scene and is_instance_valid(game_scene):
		if current_scene == game_scene:
			current_scene = null
		root.remove_child(game_scene)
		game_scene.free()
	if _failed:
		print("[tutorial save smoke] 结果: 未通过")
		quit(1)
	else:
		print("[tutorial save smoke] 结果: 通过")
		quit(0)
