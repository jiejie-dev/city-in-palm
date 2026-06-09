class_name UIThemeBuilder
extends RefCounted

const Palette := preload("res://scripts/ui/ui_color_palette.gd")
const THEME_PATH := "res://resources/ui/theme/game_theme.tres"


static func build_theme() -> Theme:
	var theme := Theme.new()

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Palette.get_panel_background()
	panel_style.set_corner_radius_all(UITokens.RADIUS_PANEL)
	panel_style.set_content_margin_all(16)
	panel_style.border_width_bottom = 1
	panel_style.border_color = Color(1, 1, 1, 0.08)
	theme.set_stylebox("panel", "PanelContainer", panel_style)

	var button_normal := StyleBoxFlat.new()
	button_normal.bg_color = Color(0.15, 0.17, 0.22, 0.95)
	button_normal.set_corner_radius_all(UITokens.RADIUS_BUTTON)
	button_normal.set_content_margin(SIDE_LEFT, 14)
	button_normal.set_content_margin(SIDE_RIGHT, 14)
	button_normal.set_content_margin(SIDE_TOP, 8)
	button_normal.set_content_margin(SIDE_BOTTOM, 8)
	theme.set_stylebox("normal", "Button", button_normal)

	var button_hover := button_normal.duplicate() as StyleBoxFlat
	button_hover.bg_color = Color(0.2, 0.24, 0.32, 0.98)
	theme.set_stylebox("hover", "Button", button_hover)

	var button_pressed := button_normal.duplicate() as StyleBoxFlat
	button_pressed.bg_color = Palette.get_primary_blue().darkened(0.15)
	theme.set_stylebox("pressed", "Button", button_pressed)

	theme.set_color("font_color", "Label", Palette.get_text_primary())
	theme.set_color("font_color", "Button", Palette.get_text_primary())
	theme.set_font_size("font_size", "Label", 15)
	theme.set_font_size("font_size", "Button", 15)

	var progress_bg := StyleBoxFlat.new()
	progress_bg.bg_color = Color(0.1, 0.1, 0.12, 0.9)
	progress_bg.set_corner_radius_all(UITokens.RADIUS_PROGRESS)
	theme.set_stylebox("background", "ProgressBar", progress_bg)

	var progress_fill := StyleBoxFlat.new()
	progress_fill.bg_color = Palette.get_primary_blue()
	progress_fill.set_corner_radius_all(UITokens.RADIUS_PROGRESS)
	theme.set_stylebox("fill", "ProgressBar", progress_fill)

	return theme


static func save_theme() -> Error:
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path("res://resources/ui/theme/")
	)
	var theme := build_theme()
	return ResourceSaver.save(theme, THEME_PATH)
