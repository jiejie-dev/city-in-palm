@tool
extends McpTestSuite


func suite_name() -> String:
	return "ui_theme"


func test_color_palette_exposes_core_tokens() -> void:
	var palette_script: Script = load("res://scripts/ui/ui_color_palette.gd")
	assert_true(palette_script != null, "UIColorPalette 脚本应存在")
	var palette = palette_script.new()
	assert_true(palette.has_method("get_primary_blue"), "需要 primary_blue")
	assert_true(palette.has_method("get_hud_background"), "需要 hud_background")
	palette.free()


func test_game_theme_resource_exists() -> void:
	var theme: Theme = load("res://resources/ui/theme/game_theme.tres")
	assert_true(theme != null, "game_theme.tres 应存在")
	assert_true(theme.get_stylebox("panel", "PanelContainer") != null, "PanelContainer 需要 panel 样式")
	assert_true(theme.get_stylebox("normal", "Button") != null, "Button 需要 normal 样式")


func test_main_menu_uses_game_theme() -> void:
	var scene: PackedScene = load("res://scenes/main_menu.tscn")
	var menu := scene.instantiate()
	var theme: Theme = load("res://resources/ui/theme/game_theme.tres")
	menu.theme = theme
	var new_game := menu.get_node_or_null("%NewGameButton") as Button
	var load_save := menu.get_node_or_null("%LoadSaveButton") as Button
	var summary_card := menu.get_node_or_null("%ContinueSummaryCard") as PanelContainer
	assert_true(new_game != null, "主菜单应有新游戏按钮")
	assert_true(load_save != null, "主菜单应有载入存档按钮")
	assert_true(summary_card != null, "主菜单应有存档摘要卡片")
	assert_true(new_game.custom_minimum_size.y >= 48, "主按钮高度至少 48px")
	var main_menu_script := FileAccess.get_file_as_string("res://scripts/ui/main_menu.gd")
	assert_true(main_menu_script.contains("make_primary_button"), "主菜单应使用 Primary 按钮样式")
	assert_true(main_menu_script.contains("make_secondary_button"), "主菜单应使用 Secondary 按钮样式")
	menu.free()


func test_system_menu_applies_button_variants() -> void:
	var script_text := FileAccess.get_file_as_string("res://scripts/ui/system_menu_panel.gd")
	assert_true(script_text.contains("make_primary_button"), "系统菜单继续按钮应使用 Primary 样式")
	assert_true(script_text.contains("make_secondary_button"), "系统菜单次要入口应使用 Secondary 样式")
	assert_true(script_text.contains("make_danger_button"), "返回主菜单应使用 Danger 样式")


func test_settings_panel_applies_slider_styles() -> void:
	var script_text := FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd")
	assert_true(script_text.contains("apply_slider_style"), "设置面板应为滑块应用定制样式")
	assert_true(script_text.contains("apply_checkbox_style"), "设置面板应为复选框应用定制样式")
