class_name UIPanelStyles
extends RefCounted

const Palette := preload("res://scripts/ui/ui_color_palette.gd")


static func make_glass_panel(content_margin: float = 0.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.get_panel_background()
	style.set_corner_radius_all(UITokens.RADIUS_PANEL)
	style.border_width_bottom = 1
	style.border_color = Color(1, 1, 1, 0.08)
	style.shadow_color = Color(0, 0, 0, 0.28)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 2)
	if content_margin > 0.0:
		style.set_content_margin_all(content_margin)
	return style


static func make_dialog_panel() -> StyleBoxFlat:
	return make_glass_panel(UITokens.DIALOG_CONTENT_MARGIN)


static func make_hud_pill() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.get_hud_background()
	style.set_corner_radius_all(UITokens.RADIUS_PILL)
	style.border_width_bottom = 1
	style.border_color = Color(1, 1, 1, 0.06)
	return style


static func make_hud_bar() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.get_hud_background()
	style.corner_radius_top_left = UITokens.RADIUS_PANEL
	style.corner_radius_top_right = UITokens.RADIUS_PANEL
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


static func make_secondary_button() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.22, 0.28, 0.95)
	style.set_corner_radius_all(UITokens.RADIUS_BUTTON)
	style.set_content_margin_all(8)
	return style


static func apply_button_stylebox(button: Button, style: StyleBoxFlat) -> void:
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = hover.bg_color.lightened(0.08)
	var pressed := style.duplicate() as StyleBoxFlat
	pressed.bg_color = pressed.bg_color.darkened(0.08)
	var focus := style.duplicate() as StyleBoxFlat
	focus.border_width_bottom = 1
	focus.border_color = Color(1, 1, 1, 0.18)

	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("disabled", style)
	button.add_theme_color_override("font_color", Palette.get_text_primary())
	button.add_theme_color_override("font_hover_color", Palette.get_text_primary())
	button.add_theme_color_override("font_pressed_color", Palette.get_text_primary())
	button.add_theme_color_override("font_disabled_color", Palette.get_text_secondary())


static func apply_panel_action_button(button: Button, base_style: StyleBoxFlat) -> void:
	apply_button_stylebox(button, base_style)


static func make_list_row_panel() -> StyleBoxFlat:
	var style := make_glass_panel(10.0)
	style.bg_color = Palette.get_panel_background().darkened(0.04)
	style.shadow_size = 2
	style.shadow_offset = Vector2(0, 1)
	return style


static func apply_panel_style(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", make_glass_panel())


static func apply_list_row_style(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", make_list_row_panel())


static var _slider_grabber_texture: ImageTexture


static func apply_slider_style(slider: Slider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.1, 0.1, 0.12, 0.92)
	track.set_corner_radius_all(UITokens.RADIUS_PROGRESS)
	track.set_content_margin(SIDE_TOP, 6)
	track.set_content_margin(SIDE_BOTTOM, 6)

	var fill := StyleBoxFlat.new()
	fill.bg_color = Palette.get_primary_blue().darkened(0.08)
	fill.set_corner_radius_all(UITokens.RADIUS_PROGRESS)

	var fill_highlight := fill.duplicate() as StyleBoxFlat
	fill_highlight.bg_color = Palette.get_primary_blue().lightened(0.06)

	var grabber := _get_slider_grabber_texture()
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_highlight)
	slider.add_theme_icon_override("grabber", grabber)
	slider.add_theme_icon_override("grabber_highlight", grabber)
	slider.custom_minimum_size.y = 28


static func apply_checkbox_style(checkbox: CheckBox) -> void:
	checkbox.add_theme_color_override("font_color", Palette.get_text_primary())
	checkbox.add_theme_color_override("font_hover_color", Palette.get_text_primary())
	checkbox.add_theme_color_override("font_pressed_color", Palette.get_text_primary())
	checkbox.add_theme_font_size_override("font_size", 15)


static func apply_setting_label_style(label: Label) -> void:
	label.add_theme_color_override("font_color", Palette.get_text_primary())
	label.add_theme_font_size_override("font_size", 15)


static func _get_slider_grabber_texture() -> ImageTexture:
	if _slider_grabber_texture:
		return _slider_grabber_texture

	var size := 16
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var center := Vector2(float(size) / 2.0, float(size) / 2.0)
	var radius := float(size) / 2.0 - 1.5
	var grabber_color := Color(0.94, 0.96, 1.0)
	for y in range(size):
		for x in range(size):
			if Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(center) <= radius:
				image.set_pixel(x, y, grabber_color)

	_slider_grabber_texture = ImageTexture.create_from_image(image)
	return _slider_grabber_texture


static func apply_tab_container_style(tabs: TabContainer) -> void:
	var unselected := make_secondary_button()
	unselected.set_content_margin_all(6)
	var selected := make_primary_button()
	selected.set_content_margin_all(6)
	var hovered := unselected.duplicate() as StyleBoxFlat
	hovered.bg_color = hovered.bg_color.lightened(0.06)
	tabs.add_theme_stylebox_override("tab_unselected", unselected)
	tabs.add_theme_stylebox_override("tab_selected", selected)
	tabs.add_theme_stylebox_override("tab_hovered", hovered)
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_font_size_override("font_size", 14)
