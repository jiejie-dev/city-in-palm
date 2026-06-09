class_name UIResourceChip
extends HBoxContainer

@onready var _icon: TextureRect = $Icon
@onready var _name_label: Label = $NameLabel
@onready var _value_label: Label = $ValueLabel


func setup(display_name: String, amount: int, icon: Texture2D = null, warning: bool = false) -> void:
	var name_label := _name_label if _name_label else $NameLabel
	var value_label := _value_label if _value_label else $ValueLabel
	var icon_rect := _icon if _icon else $Icon
	name_label.text = display_name
	value_label.text = str(amount)
	if icon:
		icon_rect.texture = icon
	set_warning(warning)


func set_warning(enabled: bool) -> void:
	modulate = Color(1.0, 0.75, 0.75) if enabled else Color.WHITE
