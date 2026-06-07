extends Node
## 本地设置管理器 - 保存玩家偏好，不进入游戏存档

const CONFIG_PATH := "user://settings.cfg"

var master_volume: float = 1.0
var camera_drag_sensitivity: float = 0.25
var camera_zoom_speed: float = 15.0
var auto_save_enabled: bool = true


func _ready() -> void:
	load_settings()
	apply_settings()


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return

	load_from_dict({
		"audio": {
			"master_volume": config.get_value("audio", "master_volume", master_volume),
		},
		"camera": {
			"drag_sensitivity": config.get_value("camera", "drag_sensitivity", camera_drag_sensitivity),
			"zoom_speed": config.get_value("camera", "zoom_speed", camera_zoom_speed),
		},
		"gameplay": {
			"auto_save_enabled": config.get_value("gameplay", "auto_save_enabled", auto_save_enabled),
		},
	})


func save_settings() -> bool:
	var config := ConfigFile.new()
	var data := to_dict()
	config.set_value("audio", "master_volume", data["audio"]["master_volume"])
	config.set_value("camera", "drag_sensitivity", data["camera"]["drag_sensitivity"])
	config.set_value("camera", "zoom_speed", data["camera"]["zoom_speed"])
	config.set_value("gameplay", "auto_save_enabled", data["gameplay"]["auto_save_enabled"])
	return config.save(CONFIG_PATH) == OK


func to_dict() -> Dictionary:
	return {
		"audio": {
			"master_volume": master_volume,
		},
		"camera": {
			"drag_sensitivity": camera_drag_sensitivity,
			"zoom_speed": camera_zoom_speed,
		},
		"gameplay": {
			"auto_save_enabled": auto_save_enabled,
		},
	}


func load_from_dict(data: Dictionary) -> void:
	var audio: Dictionary = data.get("audio", {})
	var camera: Dictionary = data.get("camera", {})
	var gameplay: Dictionary = data.get("gameplay", {})

	master_volume = clampf(float(audio.get("master_volume", master_volume)), 0.0, 1.0)
	camera_drag_sensitivity = clampf(float(camera.get("drag_sensitivity", camera_drag_sensitivity)), 0.05, 2.0)
	camera_zoom_speed = clampf(float(camera.get("zoom_speed", camera_zoom_speed)), 2.0, 60.0)
	auto_save_enabled = bool(gameplay.get("auto_save_enabled", auto_save_enabled))


func apply_settings() -> void:
	_apply_audio_settings()
	var game_manager := get_tree().root.get_node_or_null("GameManager")
	if game_manager:
		game_manager.set("auto_save_enabled", auto_save_enabled)


func update_settings(data: Dictionary) -> bool:
	load_from_dict(data)
	apply_settings()
	return save_settings()


func get_camera_drag_sensitivity() -> float:
	return camera_drag_sensitivity


func get_camera_zoom_speed() -> float:
	return camera_zoom_speed


func _apply_audio_settings() -> void:
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index < 0:
		return
	var db := linear_to_db(maxf(master_volume, 0.0001))
	AudioServer.set_bus_volume_db(bus_index, db)
	AudioServer.set_bus_mute(bus_index, master_volume <= 0.0)
