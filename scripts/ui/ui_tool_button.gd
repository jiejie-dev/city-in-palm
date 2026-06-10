class_name UIToolButton
extends UIIconButton
## 底栏建造分类圆角正方形图标按钮

@export var category_id: int = -1
@export var caption_text: String = ""


func _ready() -> void:
	super._ready()
	if caption_text != "":
		tooltip_text = caption_text
		_apply_category_icon()


func setup(icon: Texture2D, caption: String, category: int) -> void:
	caption_text = caption
	category_id = category
	tooltip_text = caption
	var display := UIIconRegistry.get_category_display(category)
	var texture := icon if icon else display.get("icon")
	var glyph: String = display.get("glyph", "")
	configure(glyph, caption, texture)


func set_selected(selected: bool) -> void:
	set_button_variant(ButtonVariant.SELECTED if selected else ButtonVariant.DEFAULT)


func set_compact_mode(enabled: bool) -> void:
	super.set_compact_mode(enabled)


func _apply_category_icon() -> void:
	var display := UIIconRegistry.get_category_display(category_id)
	configure(display.get("glyph", ""), caption_text, display.get("icon"))
