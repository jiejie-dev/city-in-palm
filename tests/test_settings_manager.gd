@tool
extends McpTestSuite

const SETTINGS_MANAGER_PATH := "res://scripts/core/settings_manager.gd"


func suite_name() -> String:
	return "settings_manager"


func test_settings_manager_defaults_and_dictionary_roundtrip() -> void:
	assert_true(ResourceLoader.exists(SETTINGS_MANAGER_PATH), "需要本地设置管理器")
	if not ResourceLoader.exists(SETTINGS_MANAGER_PATH):
		return

	var settings_script: Script = ResourceLoader.load(
		SETTINGS_MANAGER_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var settings: Node = settings_script.new()

	assert_eq(settings.get("master_volume"), 1.0)
	assert_eq(settings.get("camera_drag_sensitivity"), 0.25)
	assert_eq(settings.get("camera_zoom_speed"), 15.0)
	assert_eq(settings.get("auto_save_enabled"), true)

	settings.call("load_from_dict", {
		"audio": {"master_volume": 0.4},
		"camera": {"drag_sensitivity": 0.7, "zoom_speed": 22.0},
		"gameplay": {"auto_save_enabled": false},
	})

	assert_eq(settings.get("master_volume"), 0.4)
	assert_eq(settings.get("camera_drag_sensitivity"), 0.7)
	assert_eq(settings.get("camera_zoom_speed"), 22.0)
	assert_eq(settings.get("auto_save_enabled"), false)

	var data: Dictionary = settings.call("to_dict")
	assert_eq(data.get("audio", {}).get("master_volume", -1.0), 0.4)
	assert_eq(data.get("camera", {}).get("drag_sensitivity", -1.0), 0.7)
	assert_eq(data.get("camera", {}).get("zoom_speed", -1.0), 22.0)
	assert_eq(data.get("gameplay", {}).get("auto_save_enabled", true), false)

	settings.free()
