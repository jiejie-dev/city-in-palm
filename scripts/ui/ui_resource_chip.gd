class_name UIResourceChip
extends HBoxContainer

@onready var _icon: TextureRect = $Icon
@onready var _icon_glyph: Label = $IconGlyph
@onready var _name_label: Label = $NameLabel
@onready var _value_label: Label = $ValueLabel


func _ready() -> void:
	var icon_rect := _icon if _icon else get_node_or_null("Icon") as TextureRect
	UIIconRegistry.configure_icon_texture_rect(icon_rect)


func setup(
	display_name: String,
	amount: int,
	icon: Texture2D = null,
	warning: bool = false,
	icon_glyph: String = ""
) -> void:
	var name_label := _name_label if _name_label else $NameLabel
	var value_label := _value_label if _value_label else $ValueLabel
	var icon_rect := _icon if _icon else $Icon
	var glyph_label := _icon_glyph if _icon_glyph else get_node_or_null("IconGlyph") as Label
	name_label.text = display_name
	value_label.text = str(amount)
	_apply_icon(icon, icon_glyph, icon_rect, glyph_label)
	set_warning(warning)


func _apply_icon(icon: Texture2D, icon_glyph: String, icon_rect: TextureRect, glyph_label: Label) -> void:
	if icon and icon_rect:
		icon_rect.texture = icon
		icon_rect.visible = true
		if glyph_label:
			glyph_label.visible = false
	elif icon_glyph != "" and glyph_label:
		glyph_label.text = icon_glyph
		glyph_label.visible = true
		if icon_rect:
			icon_rect.visible = false
	else:
		if icon_rect:
			icon_rect.visible = false
		if glyph_label:
			glyph_label.visible = false


func set_warning(enabled: bool) -> void:
	modulate = Color(1.0, 0.75, 0.75) if enabled else Color.WHITE
