class_name UIToast
extends PanelContainer

enum ToastLevel { INFO, SUCCESS, WARNING, DANGER }

@onready var _label: Label = $MarginContainer/HBoxContainer/MessageLabel
@onready var _accent: ColorRect = $MarginContainer/HBoxContainer/AccentBar


func _ready() -> void:
	UIPanelStyles.apply_panel_style(self)


func show_message(text: String, duration: float = 3.0, level: ToastLevel = ToastLevel.INFO) -> void:
	if _label:
		_label.text = text
	if _accent:
		_accent.color = _color_for_level(level)
	var timer := get_tree().create_timer(duration)
	timer.timeout.connect(queue_free)


func _color_for_level(level: ToastLevel) -> Color:
	match level:
		ToastLevel.SUCCESS:
			return UIColorPalette.get_primary_green()
		ToastLevel.WARNING:
			return UIColorPalette.get_warning_orange()
		ToastLevel.DANGER:
			return UIColorPalette.get_danger_red()
		_:
			return UIColorPalette.get_primary_blue()
