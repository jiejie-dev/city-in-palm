class_name UIChromeTabButton
extends Button
## Chrome 风格标签页按钮：顶部圆角、图标居中

signal tab_selected

var tab_index: int = -1
var _icon_texture: Texture2D = null


func _ready() -> void:
	focus_mode = FOCUS_NONE
	flat = false
	text = ""
	toggle_mode = true
	button_group = null
	custom_minimum_size = Vector2(52, 36)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pressed.connect(_on_pressed)
	_apply_styles()
	_ensure_icon_texture()
	_sync_icon()


func configure(index: int, icon: Texture2D, tooltip: String) -> void:
	tab_index = index
	_icon_texture = icon
	tooltip_text = tooltip
	_ensure_icon_texture()
	_sync_icon()


func set_tab_selected(selected: bool) -> void:
	set_pressed_no_signal(selected)
	_apply_styles()


func _on_pressed() -> void:
	tab_selected.emit()


func _ensure_icon_texture() -> void:
	if has_node("IconTexture"):
		return
	var texture_rect := TextureRect.new()
	texture_rect.name = "IconTexture"
	texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_rect.anchor_right = 1.0
	texture_rect.anchor_bottom = 1.0
	texture_rect.offset_left = 10
	texture_rect.offset_top = 6
	texture_rect.offset_right = -10
	texture_rect.offset_bottom = -6
	UIIconRegistry.configure_icon_texture_rect(texture_rect)
	add_child(texture_rect)


func _sync_icon() -> void:
	var texture_rect := get_node_or_null("IconTexture") as TextureRect
	if texture_rect == null:
		return
	texture_rect.texture = _icon_texture
	texture_rect.visible = _icon_texture != null


func _apply_styles() -> void:
	var selected := button_pressed
	add_theme_stylebox_override("normal", UIPanelStyles.make_chrome_tab(selected))
	add_theme_stylebox_override("hover", UIPanelStyles.make_chrome_tab(selected, true))
	add_theme_stylebox_override("pressed", UIPanelStyles.make_chrome_tab(true))
	add_theme_stylebox_override("focus", UIPanelStyles.make_chrome_tab(selected))
	add_theme_stylebox_override("disabled", UIPanelStyles.make_chrome_tab(false))
