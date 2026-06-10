extends UIModalFrame
## 设置面板 - 调整本地偏好并立即持久化

@onready var master_volume_slider: HSlider = %MasterVolumeSlider
@onready var camera_drag_slider: HSlider = %CameraDragSlider
@onready var camera_zoom_slider: HSlider = %CameraZoomSlider
@onready var auto_save_toggle: CheckBox = %AutoSaveToggle
@onready var close_button: Button = %CloseButton

var _syncing := false


func _ready() -> void:
	super._ready()
	_apply_settings_control_styles()
	master_volume_slider.value_changed.connect(_on_setting_changed.unbind(1))
	camera_drag_slider.value_changed.connect(_on_setting_changed.unbind(1))
	camera_zoom_slider.value_changed.connect(_on_setting_changed.unbind(1))
	auto_save_toggle.toggled.connect(_on_setting_changed.unbind(1))
	set_modal_title("设置")
	sync_from_settings()


func _apply_settings_control_styles() -> void:
	for slider in [master_volume_slider, camera_drag_slider, camera_zoom_slider]:
		UIPanelStyles.apply_slider_style(slider)
	UIPanelStyles.apply_checkbox_style(auto_save_toggle)
	for label in _get_setting_labels():
		UIPanelStyles.apply_setting_label_style(label)


func _get_setting_labels() -> Array[Label]:
	var labels: Array[Label] = []
	for label_name in ["VolumeLabel", "CameraDragLabel", "CameraZoomLabel"]:
		var label := get_node_or_null("ModalPanel/MarginContainer/VBoxContainer/%s" % label_name) as Label
		if label:
			labels.append(label)
	return labels


func open_settings_panel() -> void:
	sync_from_settings()
	open_modal()


func close_settings_panel() -> void:
	close_modal()


func sync_from_settings() -> void:
	var settings_manager := _get_settings_manager()
	if not settings_manager:
		return

	_syncing = true
	master_volume_slider.value = settings_manager.get("master_volume")
	camera_drag_slider.value = settings_manager.get("camera_drag_sensitivity")
	camera_zoom_slider.value = settings_manager.get("camera_zoom_speed")
	auto_save_toggle.button_pressed = settings_manager.get("auto_save_enabled")
	_syncing = false


func _on_setting_changed() -> void:
	if _syncing:
		return

	var settings_manager := _get_settings_manager()
	if not settings_manager:
		return

	settings_manager.call("update_settings", {
		"audio": {
			"master_volume": master_volume_slider.value,
		},
		"camera": {
			"drag_sensitivity": camera_drag_slider.value,
			"zoom_speed": camera_zoom_slider.value,
		},
		"gameplay": {
			"auto_save_enabled": auto_save_toggle.button_pressed,
		},
	})


func _get_settings_manager() -> Node:
	return get_tree().root.get_node_or_null("SettingsManager")
