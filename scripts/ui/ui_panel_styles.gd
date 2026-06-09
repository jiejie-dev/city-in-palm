class_name UIPanelStyles
extends RefCounted

const Palette := preload("res://scripts/ui/ui_color_palette.gd")


static func make_glass_panel() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.get_panel_background()
	style.set_corner_radius_all(UITokens.RADIUS_PANEL)
	style.border_width_bottom = 1
	style.border_color = Color(1, 1, 1, 0.08)
	style.shadow_color = Color(0, 0, 0, 0.28)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 2)
	return style


static func make_hud_pill() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.get_hud_background()
	style.set_corner_radius_all(UITokens.RADIUS_PILL)
	style.border_width_bottom = 1
	style.border_color = Color(1, 1, 1, 0.06)
	return style


static func make_primary_button() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.get_primary_blue()
	style.set_corner_radius_all(UITokens.RADIUS_BUTTON)
	style.set_content_margin_all(8)
	return style


static func make_danger_button() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.get_danger_red().darkened(0.12)
	style.set_corner_radius_all(UITokens.RADIUS_BUTTON)
	style.set_content_margin_all(8)
	return style


static func apply_panel_style(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", make_glass_panel())
