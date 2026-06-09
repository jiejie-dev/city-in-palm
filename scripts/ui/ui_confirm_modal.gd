class_name UIConfirmModal
extends UIModalFrame
## 确认模态框：与系统菜单同类的毛玻璃 + 玻璃面板，横向布局（标题 / 正文 / 操作钮）

signal confirmed
signal canceled

var _destructive_ok: bool = false

@onready var _message_label: Label = %ConfirmMessage
@onready var _ok_button: Button = %ConfirmOkButton
@onready var _cancel_button: Button = %ConfirmCancelButton


func _ready() -> void:
	super._ready()
	_ensure_fullscreen_overlay_host()
	if _message_label:
		_message_label.add_theme_color_override("font_color", UIColorPalette.get_text_primary())
		_message_label.add_theme_font_size_override("font_size", 15)
	if _ok_button and not _ok_button.pressed.is_connected(_on_ok_pressed):
		_ok_button.pressed.connect(_on_ok_pressed)
	if _cancel_button and not _cancel_button.pressed.is_connected(_on_cancel_pressed):
		_cancel_button.pressed.connect(_on_cancel_pressed)


func open_confirm(
	title: String,
	message: String,
	ok_text: String = "确认",
	cancel_text: String = "取消",
	destructive_ok: bool = false
) -> void:
	_destructive_ok = destructive_ok
	set_modal_title(title)
	if _message_label:
		_message_label.text = message
	if _ok_button:
		_ok_button.text = ok_text
	if _cancel_button:
		_cancel_button.text = cancel_text
	_apply_action_button_styles()
	_ensure_fullscreen_overlay_host()
	open_modal()


func _ensure_fullscreen_overlay_host() -> void:
	var host := _resolve_hud_canvas()
	if host == null:
		return
	if get_parent() != host:
		host.add_child(self)
	_apply_fullscreen_layout()


func _resolve_hud_canvas() -> CanvasLayer:
	var current := get_parent()
	while current:
		if current is CanvasLayer and current.name == "HUD":
			return current as CanvasLayer
		if current is CanvasLayer:
			return current as CanvasLayer
		current = current.get_parent()

	var scene_root := get_tree().current_scene if is_inside_tree() else null
	if scene_root:
		var hud := scene_root.get_node_or_null("HUD")
		if hud is CanvasLayer:
			return hud as CanvasLayer

	return null


func _apply_fullscreen_layout() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100

	var backdrop := _get_backdrop()
	if backdrop:
		backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
		backdrop.anchor_right = 1.0
		backdrop.anchor_bottom = 1.0
		backdrop.offset_left = 0.0
		backdrop.offset_top = 0.0
		backdrop.offset_right = 0.0
		backdrop.offset_bottom = 0.0

	var panel := _get_modal_panel()
	if panel:
		panel.set_anchors_preset(Control.PRESET_CENTER)
		panel.anchor_left = 0.5
		panel.anchor_top = 0.5
		panel.anchor_right = 0.5
		panel.anchor_bottom = 0.5
		panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel.grow_vertical = Control.GROW_DIRECTION_BOTH


func _apply_action_button_styles() -> void:
	if _ok_button:
		_ok_button.custom_minimum_size = Vector2(
			UITokens.DIALOG_BUTTON_MIN_WIDTH,
			UITokens.DIALOG_BUTTON_HEIGHT
		)
		_ok_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var ok_style := (
			UIPanelStyles.make_danger_button()
			if _destructive_ok
			else UIPanelStyles.make_primary_button()
		)
		UIPanelStyles.apply_panel_action_button(_ok_button, ok_style)
	if _cancel_button:
		_cancel_button.custom_minimum_size = Vector2(
			UITokens.DIALOG_BUTTON_MIN_WIDTH,
			UITokens.DIALOG_BUTTON_HEIGHT
		)
		_cancel_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		UIPanelStyles.apply_panel_action_button(
			_cancel_button,
			UIPanelStyles.make_secondary_button()
		)


func _wire_modal_chrome() -> void:
	var backdrop := _get_backdrop()
	if backdrop and not backdrop.gui_input.is_connected(_on_backdrop_gui_input):
		backdrop.gui_input.connect(_on_backdrop_gui_input)


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_on_cancel_pressed()


func _on_ok_pressed() -> void:
	if Engine.get_main_loop() and Engine.get_main_loop().root.has_node("SoundEffectsManager"):
		var sfx: Node = Engine.get_main_loop().root.get_node("SoundEffectsManager")
		if sfx.has_method("play_ui_click"):
			sfx.call("play_ui_click")
	close_modal()
	confirmed.emit()


func _on_cancel_pressed() -> void:
	close_modal()
	canceled.emit()
