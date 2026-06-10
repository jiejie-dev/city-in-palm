class_name UIPlacementHint
extends PanelContainer

enum HintState { OK, WARNING, ERROR }


func _ready() -> void:
	UIPanelStyles.apply_panel_style(self)


func set_hint(text: String, state: HintState) -> void:
	var message_label := _get_message_label()
	if message_label:
		message_label.text = text
	var accent := _get_accent()
	if accent:
		accent.color = _color_for_state(state)


var text: String:
	get:
		return get_text()
	set(value):
		set_text(value)


func get_text() -> String:
	var message_label := _get_message_label()
	return message_label.text if message_label else ""


func set_text(value: String) -> void:
	var message_label := _get_message_label()
	if message_label:
		message_label.text = value


func _get_message_label() -> Label:
	return get_node_or_null("MarginContainer/HBoxContainer/MessageLabel") as Label


func _get_accent() -> ColorRect:
	return get_node_or_null("MarginContainer/HBoxContainer/AccentBar") as ColorRect


func _color_for_state(state: HintState) -> Color:
	match state:
		HintState.OK:
			return UIColorPalette.get_primary_green()
		HintState.WARNING:
			return UIColorPalette.get_warning_orange()
		HintState.ERROR:
			return UIColorPalette.get_danger_red()
		_:
			return UIColorPalette.get_primary_blue()
