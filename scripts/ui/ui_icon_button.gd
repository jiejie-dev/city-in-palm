class_name UIIconButton
extends Button
## 圆角正方形图标按钮：HUD 工具、顶栏入口、关闭等统一样式

enum ButtonVariant { DEFAULT, DANGER, SELECTED }

@export var button_variant: ButtonVariant = ButtonVariant.DEFAULT
@export var compact: bool = false

const CLOSE_ICON := "✕"
const CLOSE_TOOLTIP := "关闭"


func _ready() -> void:
	flat = true
	focus_mode = FOCUS_NONE
	_apply_size()
	_apply_styles()


func configure(icon_text: String, tooltip: String = "") -> void:
	text = icon_text
	if tooltip != "":
		tooltip_text = tooltip
	_apply_size()
	_apply_styles()


func configure_as_close(tooltip: String = CLOSE_TOOLTIP) -> void:
	button_variant = ButtonVariant.DANGER
	configure(CLOSE_ICON, tooltip)


func set_compact_mode(enabled: bool) -> void:
	compact = enabled
	_apply_size()
	_apply_styles()


func set_button_variant(variant: ButtonVariant) -> void:
	button_variant = variant
	_apply_styles()


func _apply_size() -> void:
	var size := UITokens.ICON_BUTTON_SIZE_COMPACT if compact else UITokens.ICON_BUTTON_SIZE
	custom_minimum_size = Vector2(size, size)


func _apply_styles() -> void:
	var radius := UITokens.RADIUS_BUTTON
	var normal := StyleBoxFlat.new()
	var hover := StyleBoxFlat.new()
	var pressed := StyleBoxFlat.new()

	match button_variant:
		ButtonVariant.DANGER:
			normal.bg_color = UIColorPalette.get_danger_red().darkened(0.12)
			hover.bg_color = UIColorPalette.get_danger_red()
			pressed.bg_color = UIColorPalette.get_danger_red().darkened(0.25)
			add_theme_color_override("font_color", Color.WHITE)
			add_theme_color_override("font_hover_color", Color.WHITE)
			add_theme_color_override("font_pressed_color", Color(1, 1, 1, 0.85))
		ButtonVariant.SELECTED:
			normal.bg_color = Color(0.22, 0.24, 0.32, 0.98)
			normal.border_width_bottom = 3
			normal.border_color = UIColorPalette.get_accent_gold()
			hover.bg_color = Color(0.26, 0.28, 0.36, 0.98)
			hover.border_width_bottom = 3
			hover.border_color = UIColorPalette.get_accent_gold()
			pressed.bg_color = Color(0.18, 0.2, 0.28, 0.98)
			pressed.border_width_bottom = 3
			pressed.border_color = UIColorPalette.get_accent_gold()
			add_theme_color_override("font_color", UIColorPalette.get_accent_gold())
			add_theme_color_override("font_hover_color", UIColorPalette.get_accent_gold())
			add_theme_color_override("font_pressed_color", UIColorPalette.get_accent_gold())
		_:
			normal.bg_color = Color(0.15, 0.17, 0.22, 0.95)
			hover.bg_color = Color(0.2, 0.24, 0.32, 0.98)
			pressed.bg_color = UIColorPalette.get_primary_blue().darkened(0.15)
			remove_theme_color_override("font_color")
			remove_theme_color_override("font_hover_color")
			remove_theme_color_override("font_pressed_color")

	for style in [normal, hover, pressed]:
		style.set_corner_radius_all(radius)
		style.set_content_margin_all(0)

	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", pressed)
	add_theme_font_size_override("font_size", UITokens.ICON_FONT_SIZE)
