extends Control
## 主菜单界面

const UI_ANIMATIONS := preload("res://scripts/ui/ui_animations.gd")

@onready var new_game_btn: Button = %NewGameButton
@onready var continue_game_btn: Button = %ContinueGameButton
@onready var continue_summary_card: PanelContainer = %ContinueSummaryCard
@onready var summary_title_label: Label = %SummaryTitleLabel
@onready var summary_detail_label: Label = %SummaryDetailLabel
@onready var save_info_label: Label = %SaveInfoLabel
@onready var load_save_btn: Button = %LoadSaveButton
@onready var settings_btn: Button = %SettingsButton
@onready var quit_btn: Button = %QuitButton
@onready var save_slots_panel: Control = %SaveSlotsPanel
@onready var settings_panel: Control = %SettingsPanel
@onready var title_label: Label = $VBoxContainer/Title
@onready var subtitle_label: Label = $VBoxContainer/Subtitle


func _ready() -> void:
	var game_theme: Theme = load("res://resources/ui/theme/game_theme.tres")
	if game_theme:
		get_tree().root.theme = game_theme

	_apply_menu_button_styles()
	if continue_summary_card:
		UIPanelStyles.apply_panel_style(continue_summary_card)

	_wire_menu_button(new_game_btn, _on_new_game)
	_wire_menu_button(continue_game_btn, _on_continue_game)
	_wire_menu_button(load_save_btn, _on_load_save)
	_wire_menu_button(settings_btn, _on_settings)
	_wire_menu_button(quit_btn, _on_quit)
	save_slots_panel.load_requested.connect(_on_load_slot_selected)

	MusicManager.play_main_menu()
	_update_continue_game_state()
	_play_entrance_animation()


func _apply_menu_button_styles() -> void:
	UIPanelStyles.apply_button_stylebox(new_game_btn, UIPanelStyles.make_primary_button())
	for button in [load_save_btn, settings_btn, quit_btn]:
		UIPanelStyles.apply_button_stylebox(button, UIPanelStyles.make_secondary_button())
	_refresh_continue_button_style()


func _refresh_continue_button_style() -> void:
	if not continue_game_btn:
		return
	var style := UIPanelStyles.make_primary_button() if not continue_game_btn.disabled else UIPanelStyles.make_secondary_button()
	UIPanelStyles.apply_button_stylebox(continue_game_btn, style)


func _play_entrance_animation() -> void:
	if title_label:
		UI_ANIMATIONS.fade_in(title_label, 0.35)
	if subtitle_label:
		subtitle_label.modulate.a = 0.0
		var subtitle_tween := subtitle_label.create_tween()
		subtitle_tween.tween_interval(0.12)
		subtitle_tween.tween_property(subtitle_label, "modulate:a", 1.0, 0.3)

	var buttons: Array[Button] = [
		new_game_btn,
		continue_game_btn,
		load_save_btn,
		settings_btn,
		quit_btn,
	]
	for index in buttons.size():
		var button := buttons[index]
		if button == null:
			continue
		button.modulate.a = 0.0
		var tween := button.create_tween()
		tween.tween_interval(0.2 + float(index) * 0.08)
		tween.tween_property(button, "modulate:a", 1.0, 0.25)

	if continue_summary_card and continue_summary_card.visible:
		continue_summary_card.modulate.a = 0.0
		var card_tween := continue_summary_card.create_tween()
		card_tween.tween_interval(0.28)
		card_tween.tween_property(continue_summary_card, "modulate:a", 1.0, 0.25)


func _wire_menu_button(button: Button, callback: Callable) -> void:
	button.pressed.connect(func() -> void:
		SoundEffectsManager.play_ui_click()
		callback.call()
	)


func _on_new_game() -> void:
	GameManager.start_new_game("新城市")
	get_tree().change_scene_to_file("res://scenes/game_scene.tscn")


func _on_continue_game() -> void:
	var save_info := SaveSystem.get_save_info("autosave")
	if save_info.is_empty():
		_show_no_autosave_state()
		return

	_on_load_slot_selected("autosave")


func _on_load_save() -> void:
	save_slots_panel.open_for_load()


func _on_load_slot_selected(save_id: String) -> void:
	save_info_label.text = "读取中：%s" % _get_save_slot_label(save_id)
	if summary_detail_label:
		summary_detail_label.text = save_info_label.text
	await get_tree().process_frame
	if GameManager.load_game(save_id):
		get_tree().change_scene_to_file("res://scenes/game_scene.tscn")
	else:
		save_info_label.text = "读取失败：该存档不可用"
		if summary_detail_label:
			summary_detail_label.text = save_info_label.text
		save_slots_panel.open_for_load()


func _update_continue_game_state() -> void:
	var save_info := SaveSystem.get_save_info("autosave")
	var has_autosave := not save_info.is_empty()

	continue_game_btn.disabled = not has_autosave
	if has_autosave:
		continue_game_btn.text = "继续游戏"
		_update_summary_card(save_info)
	else:
		continue_game_btn.text = "继续游戏"
		_show_no_autosave_state()
	_refresh_continue_button_style()


func _update_summary_card(save_info: Dictionary) -> void:
	if not continue_summary_card:
		return
	continue_summary_card.visible = true
	if summary_title_label:
		summary_title_label.text = save_info.get("city_name", "未命名城市")
	if summary_detail_label:
		summary_detail_label.text = _format_save_detail_line(save_info)
	if save_info_label:
		save_info_label.visible = false


func _show_no_autosave_state() -> void:
	if continue_summary_card:
		continue_summary_card.visible = false
	if save_info_label:
		save_info_label.visible = true
		save_info_label.text = "暂无可继续的存档"


func _format_save_detail_line(save_info: Dictionary) -> String:
	var summary := SaveSystem.format_save_summary(save_info)
	var city_name: String = save_info.get("city_name", "未命名城市")
	if summary.begins_with(city_name):
		return summary.substr(city_name.length()).strip_edges()
	return summary


func _get_save_slot_label(save_id: String) -> String:
	for slot in SaveSystem.get_standard_save_slots():
		if slot.get("id", "") == save_id:
			return slot.get("label", save_id)
	return save_id


func _on_settings() -> void:
	if settings_panel and settings_panel.has_method("open_settings_panel"):
		settings_panel.open_settings_panel()


func _on_quit() -> void:
	get_tree().quit()
