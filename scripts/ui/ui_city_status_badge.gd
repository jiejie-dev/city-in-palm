class_name UICityStatusBadge
extends Control
## HUD 左上角城市状态：圆环等级进度 + 里程碑名称，悬停显示详情浮层

const TOOLTIP_SCENE := preload("res://resources/ui/components/ui_city_status_tooltip.tscn")

@onready var _content_row: HBoxContainer = %ContentRow
@onready var _level_ring: UICityLevelRing = %LevelRing
@onready var _level_name_label: Label = %LevelNameLabel

var _tooltip: UICityStatusTooltip = null
var _last_refresh_key: String = ""


func _ready() -> void:
	custom_minimum_size = Vector2(132, 40)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _content_row:
		_content_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _level_ring:
		_level_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _level_name_label:
		_level_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_level_name_label.add_theme_color_override("font_color", UIColorPalette.get_text_primary())
		_level_name_label.add_theme_font_size_override("font_size", 15)
	_setup_tooltip()
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	refresh()


func refresh() -> void:
	var level := GameManager.city_level
	var refresh_key := "%d|%d|%d|%d|%s" % [
		level,
		GameManager.population,
		GameManager.max_population,
		CityLevelManager.development_xp,
		CityLevelManager.get_milestone_name(level),
	]
	if refresh_key == _last_refresh_key:
		return
	_last_refresh_key = refresh_key

	if _level_ring:
		_level_ring.level_number = level
		_level_ring.progress_ratio = CityLevelManager.get_next_level_progress_ratio(level)
	if _level_name_label:
		_level_name_label.text = CityLevelManager.get_milestone_name(level)


func _setup_tooltip() -> void:
	if _tooltip:
		return
	_tooltip = TOOLTIP_SCENE.instantiate() as UICityStatusTooltip
	if not _tooltip:
		return
	add_child(_tooltip)
	_tooltip.set_as_top_level(true)
	_tooltip.hide_tooltip()


func _on_mouse_entered() -> void:
	if not _tooltip:
		_setup_tooltip()
	if not _tooltip:
		return
	_tooltip.show_for_badge(self, CityLevelManager.format_hud_status_tooltip(GameManager.city_level))


func _on_mouse_exited() -> void:
	if _tooltip:
		_tooltip.hide_tooltip()
