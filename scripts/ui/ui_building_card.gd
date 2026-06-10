class_name UIBuildingCard
extends PanelContainer

signal card_pressed

const CARD_SIZE := 64
const ICON_SIZE := 44
const LOCK_BADGE_SIZE := 16
const LOCK_ICON_SIZE := 11

var _locked := false
var _recommended := false
var _hovered := false
var _icon_texture: Texture2D = null
var _detail_tooltip := ""
var _building_id := ""

@onready var _body: Control = $CardBody
@onready var _icon_rect: TextureRect = $CardBody/IconRect
@onready var _lock_badge: PanelContainer = $CardBody/LockBadge
@onready var _lock_icon: TextureRect = $CardBody/LockBadge/LockIcon
@onready var _recommended_badge: Label = $CardBody/RecommendedBadge
@onready var _click_button: Button = $CardBody/ClickButton


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _click_button and not _click_button.pressed.is_connected(_on_click_button_pressed):
		_click_button.pressed.connect(_on_click_button_pressed)
	if _icon_rect:
		UIIconRegistry.configure_icon_texture_rect(_icon_rect)
	if _lock_icon:
		UIIconRegistry.configure_icon_texture_rect(_lock_icon)
	if _click_button:
		if not _click_button.mouse_entered.is_connected(_on_card_mouse_entered):
			_click_button.mouse_entered.connect(_on_card_mouse_entered)
		if not _click_button.mouse_exited.is_connected(_on_card_mouse_exited):
			_click_button.mouse_exited.connect(_on_card_mouse_exited)
	_apply_card_style()
	_sync_visuals()
	_apply_detail_tooltip()


func set_detail_tooltip(text: String) -> void:
	_detail_tooltip = text
	_apply_detail_tooltip()


func _apply_detail_tooltip() -> void:
	tooltip_text = _detail_tooltip
	var button := _click_button if _click_button else get_node_or_null("CardBody/ClickButton") as Button
	if button:
		button.tooltip_text = _detail_tooltip


func setup_from_building_data(building: BuildingData, unlocked: bool, recommended: bool) -> void:
	_building_id = building.id if building else ""
	var icon := UIIconRegistry.get_building_icon(building.id)
	if icon == null and building.icon:
		icon = building.icon
	setup_with_icon(icon, unlocked, recommended)


func get_building_id() -> String:
	return _building_id


func setup_with_icon(icon: Texture2D, unlocked: bool, recommended: bool) -> void:
	_icon_texture = icon
	_locked = not unlocked
	_recommended = recommended and unlocked
	_sync_visuals()


func setup_locked(_name: String, _requirement: String) -> void:
	_locked = true
	_recommended = false
	_sync_visuals()


func setup_available(_name: String, _size_text: String, recommended: bool) -> void:
	_locked = false
	_recommended = recommended
	_sync_visuals()


func is_locked() -> bool:
	return _locked


func is_recommended() -> bool:
	return _recommended


func _on_click_button_pressed() -> void:
	if _locked:
		return
	card_pressed.emit()


func _on_card_mouse_entered() -> void:
	_hovered = true
	_apply_card_style()


func _on_card_mouse_exited() -> void:
	call_deferred("_update_hover_from_pointer")


func _update_hover_from_pointer() -> void:
	var hovered := _is_pointer_over_card()
	if _hovered == hovered:
		return
	_hovered = hovered
	_apply_card_style()


func _is_pointer_over_card() -> bool:
	var target: Control = _click_button if _click_button else self
	if target == null:
		return false
	return target.get_global_rect().has_point(target.get_global_mouse_position())


func _sync_visuals() -> void:
	var icon_rect := _icon_rect if _icon_rect else get_node_or_null("CardBody/IconRect") as TextureRect
	if icon_rect:
		icon_rect.texture = _icon_texture
		icon_rect.visible = _icon_texture != null
		icon_rect.modulate = Color.BLACK if _locked else Color.WHITE

	var lock_badge := _lock_badge if _lock_badge else get_node_or_null("CardBody/LockBadge") as PanelContainer
	if lock_badge:
		lock_badge.visible = _locked
		_apply_lock_badge_style(lock_badge)

	var lock_icon := _lock_icon if _lock_icon else get_node_or_null("CardBody/LockBadge/LockIcon") as TextureRect
	if lock_icon:
		if _locked and lock_icon.texture == null:
			lock_icon.texture = UIIconRegistry.get_lock_icon()

	var badge := _recommended_badge if _recommended_badge else get_node_or_null(
		"CardBody/RecommendedBadge"
	) as Label
	if badge:
		badge.visible = _recommended
	_apply_card_style()


func _apply_lock_badge_style(badge: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.08, 0.92)
	style.set_corner_radius_all(4)
	style.border_width_bottom = 1
	style.border_color = Color(1, 1, 1, 0.18)
	style.set_content_margin_all(2)
	badge.add_theme_stylebox_override("panel", style)


func _apply_card_style() -> void:
	custom_minimum_size = Vector2(CARD_SIZE, CARD_SIZE)
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(UITokens.RADIUS_BUTTON)
	style.set_content_margin_all(0)

	if _locked:
		style.bg_color = Color(0.1, 0.11, 0.14, 0.98)
		style.border_color = Color(1, 1, 1, 0.06)
	elif _hovered:
		style.bg_color = Color(0.2, 0.23, 0.3, 0.98)
		style.border_color = Color(0.9, 0.75, 0.25, 0.55)
	else:
		style.bg_color = Color(0.15, 0.17, 0.22, 0.95)
		style.border_color = Color(1, 1, 1, 0.08)

	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	if _hovered and not _locked:
		style.border_width_bottom = 2
		style.border_width_top = 2
		style.border_width_left = 2
		style.border_width_right = 2

	add_theme_stylebox_override("panel", style)
