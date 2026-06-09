class_name UIObjectiveRow
extends HBoxContainer


func setup(text: String, completed: bool) -> void:
	var status_label := get_node_or_null("StatusLabel") as Label
	var text_label := get_node_or_null("TextLabel") as Label
	if status_label:
		status_label.text = "✓" if completed else "○"
		status_label.add_theme_color_override(
			"font_color",
			UIColorPalette.get_primary_green() if completed else UIColorPalette.get_text_secondary()
		)
	if text_label:
		text_label.text = text
		text_label.add_theme_color_override(
			"font_color",
			UIColorPalette.get_primary_green() if completed else UIColorPalette.get_text_primary()
		)
	modulate = Color(0.88, 1.0, 0.9) if completed else Color.WHITE
