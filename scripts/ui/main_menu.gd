extends Control
## 主菜单界面

@onready var new_game_btn: Button = %NewGameButton
@onready var load_game_btn: Button = %LoadGameButton
@onready var save_info_label: Label = %SaveInfoLabel
@onready var settings_btn: Button = %SettingsButton
@onready var quit_btn: Button = %QuitButton
@onready var save_slots_panel: Control = %SaveSlotsPanel
@onready var settings_panel: Control = %SettingsPanel


func _ready() -> void:
	var game_theme: Theme = load("res://resources/ui/theme/game_theme.tres")
	if game_theme:
		get_tree().root.theme = game_theme

	new_game_btn.pressed.connect(_on_new_game)
	load_game_btn.pressed.connect(_on_load_game)
	settings_btn.pressed.connect(_on_settings)
	quit_btn.pressed.connect(_on_quit)
	save_slots_panel.slot_selected.connect(_on_load_slot_selected)

	_update_continue_game_state()


func _on_new_game() -> void:
	GameManager.start_new_game("新城市")
	get_tree().change_scene_to_file("res://scenes/game_scene.tscn")


func _on_load_game() -> void:
	save_slots_panel.open_for_load()


func _on_load_slot_selected(save_id: String) -> void:
	save_info_label.text = "读取中：%s" % _get_save_slot_label(save_id)
	await get_tree().process_frame
	if GameManager.load_game(save_id):
		get_tree().change_scene_to_file("res://scenes/game_scene.tscn")
	else:
		save_info_label.text = "读取失败：该存档不可用"
		save_slots_panel.open_for_load()


func _update_continue_game_state() -> void:
	var save_info := SaveSystem.get_save_info("autosave")
	var has_autosave := not save_info.is_empty()

	load_game_btn.disabled = not has_autosave
	if has_autosave:
		load_game_btn.text = "继续：%s" % save_info.get("city_name", "未命名城市")
		save_info_label.text = SaveSystem.format_save_summary(save_info)
	else:
		load_game_btn.text = "继续游戏"
		save_info_label.text = "暂无可继续的存档"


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
