class_name UIBanner
extends PanelContainer
## 顶栏下横幅警告（生产停产等持久提示）

enum BannerLevel { INFO, WARNING, DANGER }

@onready var _accent: ColorRect = $MarginContainer/HBoxContainer/AccentBar
@onready var _icon_label: Label = $MarginContainer/HBoxContainer/IconLabel
@onready var _message_label: Label = $MarginContainer/HBoxContainer/MessageLabel
@onready var _dismiss_button: Button = $MarginContainer/HBoxContainer/DismissButton

var _dismissed_message: String = ""


func _ready() -> void:
	visible = false
	if _dismiss_button and not _dismiss_button.pressed.is_connected(_on_dismiss_pressed):
		_dismiss_button.pressed.connect(_on_dismiss_pressed)
	UIPanelStyles.apply_panel_style(self)


func show_banner(text: String, level: BannerLevel = BannerLevel.WARNING) -> void:
	if text.is_empty():
		hide_banner()
		return
	if text == _dismissed_message:
		visible = false
		return

	_dismissed_message = ""
	if _message_label:
		_message_label.text = text
	if _accent:
		_accent.color = _color_for_level(level)
	if _icon_label:
		_icon_label.text = _icon_for_level(level)
	visible = true
	modulate.a = 1.0


func hide_banner() -> void:
	visible = false


func clear_dismissed() -> void:
	_dismissed_message = ""


func _on_dismiss_pressed() -> void:
	if _message_label:
		_dismissed_message = _message_label.text
	SoundEffectsManager.play_ui_click()
	hide_banner()


func _color_for_level(level: BannerLevel) -> Color:
	match level:
		BannerLevel.DANGER:
			return UIColorPalette.get_danger_red()
		BannerLevel.INFO:
			return UIColorPalette.get_primary_blue()
		_:
			return UIColorPalette.get_warning_orange()


func _icon_for_level(level: BannerLevel) -> String:
	match level:
		BannerLevel.DANGER:
			return "⛔"
		BannerLevel.INFO:
			return "ℹ️"
		_:
			return "⚠️"
