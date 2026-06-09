class_name UIToolButton
extends UIIconButton
## 底栏建造分类圆角正方形图标按钮

@export var category_id: int = -1
@export var caption_text: String = ""

const CATEGORY_ICONS: Dictionary = {
	Constants.BuildingCategory.ROAD: "🛣️",
	Constants.BuildingCategory.TRANSPORTATION: "🚇",
	Constants.BuildingCategory.RESIDENTIAL: "🏠",
	Constants.BuildingCategory.COMMERCIAL: "🏪",
	Constants.BuildingCategory.INDUSTRIAL: "🏭",
	Constants.BuildingCategory.AGRICULTURE: "🌾",
	Constants.BuildingCategory.HEALTHCARE: "🏥",
	Constants.BuildingCategory.EDUCATION: "📚",
	Constants.BuildingCategory.CIVIC: "🏛️",
	Constants.BuildingCategory.WATER: "💧",
	Constants.BuildingCategory.POWER: "⚡",
	Constants.BuildingCategory.LOGISTICS: "📦",
	Constants.BuildingCategory.PARKS: "🌳",
	Constants.BuildingCategory.SPECIAL: "⭐",
}


func _ready() -> void:
	super._ready()
	if caption_text != "":
		tooltip_text = caption_text
		_apply_category_icon()


func setup(_icon: Texture2D, caption: String, category: int) -> void:
	caption_text = caption
	category_id = category
	tooltip_text = caption
	_apply_category_icon()


func set_selected(selected: bool) -> void:
	set_button_variant(ButtonVariant.SELECTED if selected else ButtonVariant.DEFAULT)


func set_compact_mode(enabled: bool) -> void:
	super.set_compact_mode(enabled)


func _apply_category_icon() -> void:
	var icon_text: String = CATEGORY_ICONS.get(category_id, "🏗️")
	configure(icon_text, caption_text)
