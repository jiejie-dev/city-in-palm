class_name UICityLevelRing
extends Control
## 蓝色圆环进度指示器，中心显示城市等级数字

const RING_SIZE := 40.0
const LINE_WIDTH := 3.5
const START_ANGLE := -PI * 0.5

var progress_ratio: float = 0.0:
	set(value):
		progress_ratio = clampf(value, 0.0, 1.0)
		queue_redraw()

var level_number: int = 1:
	set(value):
		level_number = maxi(value, 1)
		if _level_label:
			_level_label.text = str(level_number)


@onready var _level_label: Label = $LevelLabel


func _ready() -> void:
	custom_minimum_size = Vector2(RING_SIZE, RING_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _level_label:
		_level_label.text = str(level_number)
		_level_label.add_theme_color_override("font_color", UIColorPalette.get_text_primary())
		_level_label.add_theme_font_size_override("font_size", 14)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - LINE_WIDTH
	var track_color := UIColorPalette.get_primary_blue().darkened(0.55)
	track_color.a = 0.35
	var progress_color := UIColorPalette.get_primary_blue().lightened(0.12)
	progress_color.a = 0.95

	draw_arc(center, radius, 0.0, TAU, 72, track_color, LINE_WIDTH, true)
	if progress_ratio > 0.0:
		var end_angle := START_ANGLE + TAU * progress_ratio
		draw_arc(center, radius, START_ANGLE, end_angle, 72, progress_color, LINE_WIDTH, true)
