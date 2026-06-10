@tool
extends McpTestSuite

const HIGHLIGHTER_PATH := "res://scripts/visual/building_footprint_pad_highlighter.gd"
const PLACER_PATH := "res://scripts/building/building_placer.gd"
const PANEL_PATH := "res://scripts/ui/building_info_panel.gd"


func suite_name() -> String:
	return "building_footprint_pad_highlighter"


func test_highlighter_targets_footprint_pad() -> void:
	var script_text := FileAccess.get_file_as_string(HIGHLIGHTER_PATH)
	assert_true(script_text.contains("FootprintPad"))
	assert_true(script_text.contains("set_selected"))
	assert_true(script_text.contains("footprint_pad_base_color"))


func test_placer_subscribes_to_selection_events() -> void:
	var placer_script := FileAccess.get_file_as_string(PLACER_PATH)
	assert_true(placer_script.contains("BUILDING_SELECTED"))
	assert_true(placer_script.contains("BUILDING_SELECTION_CLEARED"))
	assert_true(placer_script.contains("BuildingFootprintPadHighlighter"))


func test_clear_selection_publishes_cleared_event() -> void:
	var panel_script := FileAccess.get_file_as_string(PANEL_PATH)
	assert_true(panel_script.contains("BUILDING_SELECTION_CLEARED"))
