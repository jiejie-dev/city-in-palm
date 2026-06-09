class_name UIBuildingHoverTooltip
extends PanelContainer
## 鼠标悬停建筑时显示的状态浮层，样式接近建造面板建筑按钮 tooltip。

const SCREEN_MARGIN := 12.0
const CURSOR_OFFSET := Vector2(18.0, 18.0)
const MAX_WIDTH := 320.0

var _message_label: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 40
	UIPanelStyles.apply_panel_style(self)
	_message_label = get_node_or_null("MarginContainer/MessageLabel") as Label
	if _message_label:
		_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_message_label.custom_minimum_size.x = MAX_WIDTH


func show_for_instance(instance: BuildingInstance, screen_pos: Vector2) -> void:
	var text := BuildingStatusTooltipText.format_hover(instance)
	if text.is_empty():
		hide_tooltip()
		return

	if _message_label:
		_message_label.text = text
	visible = true
	_update_position(screen_pos)


func hide_tooltip() -> void:
	visible = false


func _update_position(screen_pos: Vector2) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	reset_size()
	var tooltip_size := size
	if tooltip_size == Vector2.ZERO:
		tooltip_size = get_combined_minimum_size()

	var pos := screen_pos + CURSOR_OFFSET
	pos.x = clampf(pos.x, SCREEN_MARGIN, viewport_size.x - tooltip_size.x - SCREEN_MARGIN)
	pos.y = clampf(pos.y, SCREEN_MARGIN, viewport_size.y - tooltip_size.y - SCREEN_MARGIN)
	global_position = pos
