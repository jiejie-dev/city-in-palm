class_name DebugHeatmapLegendPanel
extends PanelContainer
## 资源热力图图例面板（左上角）

const GridVisualizerScript = preload("res://scripts/grid/grid_visualizer.gd")

const RESOURCE_LEVELS := [
	{"label": "几乎没有", "value": 0.0},
	{"label": "储量较少", "value": 0.33},
	{"label": "储量中等", "value": 0.66},
	{"label": "储量丰富", "value": 1.0},
]

const RESOURCE_MODE_INFO := {
	"forest": {
		"title": "森林资源",
		"summary": "地图颜色 = 这片区域树木多少",
		"building": "伐木场",
	},
	"stone": {
		"title": "石材资源",
		"summary": "地图颜色 = 这片区域石材多少",
		"building": "采石场",
	},
	"groundwater": {
		"title": "地下水资源",
		"summary": "地图颜色 = 这片区域地下水多少",
		"building": "水井",
	},
	"iron_ore": {
		"title": "铁矿资源",
		"summary": "地图颜色 = 这片区域铁矿多少",
		"building": "铁矿场",
	},
}

@onready var _title_label: Label = $MarginContainer/VBoxContainer/LegendTitleLabel
@onready var _summary_label: Label = $MarginContainer/VBoxContainer/LegendSummaryLabel
@onready var _entries_container: VBoxContainer = $MarginContainer/VBoxContainer/LegendEntriesContainer
@onready var _building_label: Label = $MarginContainer/VBoxContainer/LegendBuildingLabel
@onready var _hint_label: Label = $MarginContainer/VBoxContainer/LegendHintLabel

var _visualizer_helper: Node3D


func _ready() -> void:
	_visualizer_helper = GridVisualizerScript.new()
	_ensure_top_left_position()
	apply_mode("none")


func _exit_tree() -> void:
	if _visualizer_helper:
		_visualizer_helper.queue_free()
		_visualizer_helper = null


static func build_notification_text(mode: String) -> String:
	match mode:
		"none":
			return "资源热力图已关闭"
		"terrain":
			return "资源热力图：地形\n请看屏幕左上角金色边框图例面板"
		"rivers":
			return "资源热力图：河流\n请看左上角图例\n亮蓝=河道，渐亮=临河范围（1格可建排放口/水电站）"
		"forest", "stone", "groundwater", "iron_ore":
			var info: Dictionary = RESOURCE_MODE_INFO.get(mode, {})
			return "资源热力图：%s\n请看左上角金色边框图例\n颜色越亮 = 储量越多，适合：%s" % [
				info.get("title", mode),
				info.get("building", "采集建筑"),
			]
		_:
			return "资源热力图：%s" % mode


func apply_mode(mode: String) -> void:
	if not is_node_ready():
		call_deferred("apply_mode", mode)
		return

	_clear_entries()
	visible = mode != "none"
	show_behind_parent = false
	if mode == "none":
		hide()
		return

	show()
	if mode == "terrain":
		_apply_terrain_mode()
	elif mode == "rivers":
		_apply_rivers_mode()
	elif RESOURCE_MODE_INFO.has(mode):
		_apply_resource_mode(mode)
	else:
		_title_label.text = "资源热力图"
		_summary_label.text = "未知图层：%s" % mode
		_building_label.visible = false

	_hint_label.text = "再按 H 切换到下一图层"
	_resize_to_content()
	_ensure_top_left_position()


func _ensure_top_left_position() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(24.0, 88.0)
	offset_left = 24.0
	offset_top = 88.0


func _apply_rivers_mode() -> void:
	_title_label.text = "河流图层"
	_summary_label.text = "地图颜色 = 河道与临河距离（不是资源储量）"
	_building_label.visible = true
	_building_label.text = "临河 1 格可建：污水排放口、小型水电站"
	var entries: Array[Dictionary] = [
		{"label": "河道", "value": 1.0},
		{"label": "临河 1 格", "value": 0.72},
		{"label": "临河 2 格", "value": 0.44},
		{"label": "临河 3 格", "value": 0.16},
		{"label": "远离河流", "value": 0.0},
	]
	for entry in entries:
		var color: Color = _visualizer_helper.call(
			"get_debug_tile_color",
			"rivers",
			float(entry.get("value", 0.0))
		)
		_entries_container.add_child(_create_color_row(color, entry.get("label", "")))


func _apply_terrain_mode() -> void:
	_title_label.text = "地形图层"
	_summary_label.text = "地图颜色 = 地表类型（不是资源储量）"
	_building_label.visible = false
	_add_terrain_legend()


func _apply_resource_mode(mode: String) -> void:
	var info: Dictionary = RESOURCE_MODE_INFO[mode]
	_title_label.text = info.get("title", "资源图层")
	_summary_label.text = info.get("summary", "颜色越亮表示储量越多")
	_building_label.visible = true
	_building_label.text = "适合建造：%s（建在亮色区域更高效）" % info.get("building", "采集建筑")
	_add_resource_level_legend(mode)


func _clear_entries() -> void:
	for child in _entries_container.get_children():
		_entries_container.remove_child(child)
		child.queue_free()


func _add_resource_level_legend(mode: String) -> void:
	for level in RESOURCE_LEVELS:
		var value := float(level.get("value", 0.0))
		var color: Color = _visualizer_helper.call("get_debug_tile_color", mode, value)
		_entries_container.add_child(_create_color_row(color, level.get("label", "")))


func _add_terrain_legend() -> void:
	var entries: Array[Dictionary] = [
		{"label": "平原", "color": _get_terrain_color(Constants.TileType.PLAIN)},
		{"label": "森林", "color": _get_terrain_color(Constants.TileType.FOREST)},
		{"label": "山地", "color": _get_terrain_color(Constants.TileType.MOUNTAIN)},
		{"label": "水域", "color": _get_terrain_color(Constants.TileType.WATER)},
		{"label": "农田", "color": _get_terrain_color(Constants.TileType.FARMLAND)},
		{"label": "河流", "color": Color(0.1, 0.55, 0.95, 1.0)},
	]
	for entry in entries:
		_entries_container.add_child(_create_color_row(entry.get("color", Color.WHITE), entry.get("label", "")))


func _create_color_row(color: Color, label_text: String) -> HBoxContainer:
	var row := _make_container(HBoxContainer.new())
	row.add_theme_constant_override("separation", 10)

	var swatch := _make_container(ColorRect.new())
	swatch.custom_minimum_size = Vector2(28, 20)
	swatch.color = color
	row.add_child(swatch)

	var label := _make_container(Label.new())
	label.text = label_text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(0.95, 0.97, 1, 1))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)

	return row


func _resize_to_content() -> void:
	var panel_height := maxf(_entries_container.get_combined_minimum_size().y + 132.0, 160.0)
	custom_minimum_size = Vector2(320.0, panel_height)


func _make_container(control: Control) -> Control:
	control.layout_mode = 2
	return control


func _get_terrain_color(tile_type: Constants.TileType) -> Color:
	return _visualizer_helper.terrain_colors.get(tile_type, Color.WHITE)
