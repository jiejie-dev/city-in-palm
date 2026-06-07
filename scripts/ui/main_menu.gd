extends Control
## 主菜单界面

@onready var new_game_btn: Button = %NewGameButton
@onready var load_game_btn: Button = %LoadGameButton
@onready var settings_btn: Button = %SettingsButton
@onready var quit_btn: Button = %QuitButton


func _ready() -> void:
	new_game_btn.pressed.connect(_on_new_game)
	load_game_btn.pressed.connect(_on_load_game)
	settings_btn.pressed.connect(_on_settings)
	quit_btn.pressed.connect(_on_quit)

	# 检查是否有存档
	load_game_btn.disabled = not SaveSystem.save_exists("autosave")


func _on_new_game() -> void:
	GameManager.start_new_game("新城市")
	get_tree().change_scene_to_file("res://scenes/game_scene.tscn")


func _on_load_game() -> void:
	if GameManager.load_game("autosave"):
		get_tree().change_scene_to_file("res://scenes/game_scene.tscn")


func _on_settings() -> void:
	# TODO: 打开设置面板
	pass


func _on_quit() -> void:
	get_tree().quit()
