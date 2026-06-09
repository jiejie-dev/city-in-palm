class_name UIBuildingCard
extends PanelContainer

signal card_pressed

var _locked := false
var _recommended := false

@onready var _name_label: Label = $MarginContainer/VBoxContainer/NameLabel
@onready var _size_label: Label = $MarginContainer/VBoxContainer/SizeLabel
@onready var _icon_placeholder: ColorRect = $MarginContainer/VBoxContainer/IconPlaceholder
@onready var _lock_overlay: Control = $LockOverlay
@onready var _requirement_label: Label = $LockOverlay/VBoxContainer/RequirementLabel
@onready var _recommended_badge: Label = $RecommendedBadge
@onready var _click_button: Button = $ClickButton


func _ready() -> void:
	if _click_button and not _click_button.pressed.is_connected(_on_click_button_pressed):
		_click_button.pressed.connect(_on_click_button_pressed)
	_apply_card_style()


func setup_from_building_data(building: BuildingData, unlocked: bool, recommended: bool) -> void:
	if unlocked:
		setup_available(building.building_name, _format_size(building.size), recommended)
	else:
		setup_locked(building.building_name, _format_requirement(building))


func setup_locked(name: String, requirement: String) -> void:
	_locked = true
	_recommended = false
	_set_name(name)
	_update_size_label("")
	_set_lock_overlay(true, requirement)
	_set_recommended_badge(false)


func setup_available(name: String, size_text: String, recommended: bool) -> void:
	_locked = false
	_recommended = recommended
	_set_name(name)
	_update_size_label(size_text)
	_set_lock_overlay(false, "")
	_set_recommended_badge(recommended)


func is_locked() -> bool:
	return _locked


func is_recommended() -> bool:
	return _recommended


func _on_click_button_pressed() -> void:
	if _locked:
		return
	card_pressed.emit()


func _set_name(name: String) -> void:
	var label := _name_label if _name_label else get_node_or_null(
		"MarginContainer/VBoxContainer/NameLabel"
	) as Label
	if label:
		label.text = name


func _update_size_label(size_text: String) -> void:
	var label := _size_label if _size_label else get_node_or_null(
		"MarginContainer/VBoxContainer/SizeLabel"
	) as Label
	if label:
		label.text = size_text
		label.visible = size_text != ""


func _set_lock_overlay(visible_state: bool, requirement: String) -> void:
	var overlay := _lock_overlay if _lock_overlay else get_node_or_null("LockOverlay") as Control
	if overlay:
		overlay.visible = visible_state
	var req_label := _requirement_label if _requirement_label else get_node_or_null(
		"LockOverlay/VBoxContainer/RequirementLabel"
	) as Label
	if req_label:
		req_label.text = requirement


func _set_recommended_badge(visible_state: bool) -> void:
	var badge := _recommended_badge if _recommended_badge else get_node_or_null(
		"RecommendedBadge"
	) as Label
	if badge:
		badge.visible = visible_state


func _format_size(size: Constants.BuildingSize) -> String:
	match size:
		Constants.BuildingSize.SMALL:
			return "1×1"
		Constants.BuildingSize.MEDIUM:
			return "2×2"
		Constants.BuildingSize.LARGE:
			return "3×3"
		Constants.BuildingSize.HUGE:
			return "4×4"
		_:
			return "1×1"


func _format_requirement(building: BuildingData) -> String:
	var requirements: Array[String] = []
	var city_level := GameManager.city_level if GameManager else 1
	var researched_techs: Array = []
	if Engine.get_main_loop() and Engine.get_main_loop().root.has_node("ResearchManager"):
		researched_techs = ResearchManager.researched_techs

	if building.required_city_level > city_level:
		requirements.append("城市等级%d" % building.required_city_level)
	for tech_id in building.required_technologies:
		if not researched_techs.has(tech_id):
			var tech := TechDatabase.get_technology(tech_id)
			requirements.append(tech.display_name if tech else tech_id)
	if requirements.is_empty():
		return "未解锁"
	return "需要%s" % " + ".join(requirements)


func _apply_card_style() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.17, 0.22, 0.95)
	style.set_corner_radius_all(UITokens.RADIUS_BUTTON)
	style.border_width_bottom = 1
	style.border_color = Color(1, 1, 1, 0.08)
	style.set_content_margin_all(6)
	add_theme_stylebox_override("panel", style)
