class_name UICityStatusTooltip
extends PanelContainer
## 城市状态悬停浮层

const SCREEN_MARGIN := 12.0
const BADGE_OFFSET := Vector2(10.0, -4.0)

var _message_label: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 50
	UIPanelStyles.apply_panel_style(self)
	_message_label = get_node_or_null("MarginContainer/MessageLabel") as Label
	if _message_label:
		_message_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		_message_label.add_theme_color_override("font_color", UIColorPalette.get_text_primary())
		_message_label.add_theme_font_size_override("font_size", 14)


func show_for_badge(badge: Control, text: String) -> void:
	if text.is_empty():
		hide_tooltip()
		return
	if _message_label:
		_message_label.text = text
	visible = true
	reset_size()
	call_deferred("_update_position", badge)


func hide_tooltip() -> void:
	visible = false


func _update_position(badge: Control) -> void:
	if not badge or not badge.is_inside_tree() or not is_inside_tree():
		return
	var viewport_size := get_viewport().get_visible_rect().size
	reset_size()
	var tooltip_size := get_combined_minimum_size()
	if tooltip_size == Vector2.ZERO:
		tooltip_size = size

	var badge_rect := badge.get_global_rect()
	var pos := Vector2(
		badge_rect.position.x + badge_rect.size.x + BADGE_OFFSET.x,
		badge_rect.position.y + BADGE_OFFSET.y
	)
	pos.x = clampf(pos.x, SCREEN_MARGIN, viewport_size.x - tooltip_size.x - SCREEN_MARGIN)
	pos.y = clampf(pos.y, SCREEN_MARGIN, viewport_size.y - tooltip_size.y - SCREEN_MARGIN)
	global_position = pos
