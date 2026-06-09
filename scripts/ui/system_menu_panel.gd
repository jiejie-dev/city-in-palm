extends UIModalFrame
## 系统菜单 — 居中模态框（毛玻璃遮罩 + 淡入淡出）

@onready var resume_button: Button = %ResumeButton
@onready var menu_save_button: Button = %MenuSaveButton
@onready var menu_load_button: Button = %MenuLoadButton
@onready var menu_settings_button: Button = %MenuSettingsButton
@onready var return_main_menu_button: Button = %ReturnMainMenuButton
@onready var return_main_menu_confirm_dialog: ConfirmationDialog = %ReturnMainMenuConfirmDialog

var _leaving_game: bool = false


func _ready() -> void:
	super._ready()
	set_modal_title("系统菜单")

	resume_button.pressed.connect(_on_resume_pressed)
	menu_save_button.pressed.connect(_on_save_pressed)
	menu_load_button.pressed.connect(_on_load_pressed)
	menu_settings_button.pressed.connect(_on_settings_pressed)
	return_main_menu_button.pressed.connect(_on_return_main_menu_pressed)
	return_main_menu_confirm_dialog.confirmed.connect(_on_return_confirmed)
	modal_closed.connect(_on_modal_closed)


func open_panel() -> void:
	if GameManager.current_state == Constants.GameState.PLAYING:
		GameManager.pause_game()
	open_modal()


func _on_resume_pressed() -> void:
	SoundEffectsManager.play_ui_click()
	close_modal()


func _on_save_pressed() -> void:
	SoundEffectsManager.play_ui_click()
	var hud := _get_hud()
	if hud and hud.has_method("open_save_slots_from_menu"):
		hud.call("open_save_slots_from_menu", "save")


func _on_load_pressed() -> void:
	SoundEffectsManager.play_ui_click()
	var hud := _get_hud()
	if hud and hud.has_method("open_save_slots_from_menu"):
		hud.call("open_save_slots_from_menu", "load")


func _on_settings_pressed() -> void:
	SoundEffectsManager.play_ui_click()
	var hud := _get_hud()
	if hud and hud.has_method("open_settings_panel"):
		hud.call("open_settings_panel")


func _on_return_main_menu_pressed() -> void:
	SoundEffectsManager.play_ui_click()
	return_main_menu_confirm_dialog.dialog_text = "返回主菜单会离开当前城市，请确认已经保存。"
	return_main_menu_confirm_dialog.popup_centered()


func _on_return_confirmed() -> void:
	_leaving_game = true
	visible = false
	GameManager.change_state(Constants.GameState.MAIN_MENU)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_modal_closed() -> void:
	if _leaving_game:
		_leaving_game = false
		return
	if GameManager.current_state == Constants.GameState.PAUSED:
		GameManager.resume_game()


func _get_hud() -> Node:
	return get_parent()
