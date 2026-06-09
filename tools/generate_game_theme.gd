extends SceneTree

const ThemeBuilderScript := preload("res://scripts/ui/ui_theme_builder.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var err: Error = ThemeBuilderScript.save_theme()
	if err != OK:
		push_error("[generate_game_theme] Failed to save theme: %s" % error_string(err))
		quit(1)
		return
	print("[generate_game_theme] Saved ", ThemeBuilderScript.THEME_PATH)
	quit(0)
