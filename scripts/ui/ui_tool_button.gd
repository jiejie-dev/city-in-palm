class_name UIToolButton
extends Button

@export var category_id: int = -1
@export var caption_text: String = ""

var _selected: bool = false
var _caption_label: Label = null
var _icon_rect: TextureRect = null


func _ready() -> void:
	_caption_label = get_node_or_null("VBoxContainer/Caption") as Label
	_icon_rect = get_node_or_null("VBoxContainer/Icon") as TextureRect
	if caption_text != "" and _caption_label:
		_caption_label.text = caption_text


func setup(icon: Texture2D, caption: String, category: int) -> void:
	caption_text = caption
	category_id = category
	text = caption
	if _caption_label == null:
		_caption_label = get_node_or_null("VBoxContainer/Caption") as Label
	if _icon_rect == null:
		_icon_rect = get_node_or_null("VBoxContainer/Icon") as TextureRect
	if _caption_label:
		_caption_label.text = caption
	if icon and _icon_rect:
		_icon_rect.texture = icon


func set_compact_mode(enabled: bool) -> void:
	if _caption_label == null:
		_caption_label = get_node_or_null("VBoxContainer/Caption") as Label
	if _caption_label:
		_caption_label.visible = not enabled
	custom_minimum_size = Vector2(56, 48) if enabled else Vector2(82, 56)


func set_selected(selected: bool) -> void:
	_selected = selected
	if _caption_label == null:
		_caption_label = get_node_or_null("VBoxContainer/Caption") as Label
	if selected:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.22, 0.24, 0.32, 0.98)
		style.set_corner_radius_all(8)
		style.border_width_bottom = 3
		style.border_color = UIColorPalette.get_accent_gold()
		add_theme_stylebox_override("normal", style)
		add_theme_color_override("font_color", UIColorPalette.get_accent_gold())
		if _caption_label:
			_caption_label.add_theme_color_override("font_color", UIColorPalette.get_accent_gold())
	else:
		remove_theme_stylebox_override("normal")
		remove_theme_color_override("font_color")
		if _caption_label:
			_caption_label.remove_theme_color_override("font_color")
