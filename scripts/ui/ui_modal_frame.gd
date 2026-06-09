class_name UIModalFrame
extends Control
## 统一模态框：毛玻璃模糊遮罩 + 居中玻璃面板 + 淡入淡出

signal modal_closed

const UI_ANIMATIONS := preload("res://scripts/ui/ui_animations.gd")
const BLUR_SHADER := preload("res://assets/shaders/modal_backdrop_blur.gdshader")

var _is_closing: bool = false

const OVERLAY_Z_INDEX := 50


func _ready() -> void:
	visible = false
	_ensure_blur_backdrop()
	_wire_modal_chrome()
	_apply_modal_panel_style()
	_reset_modal_alpha()


func open_modal() -> void:
	if visible and not _is_closing:
		return
	_is_closing = false
	_raise_overlay_layer()
	visible = true
	_reset_modal_alpha()

	var backdrop := _get_backdrop()
	var panel := _get_modal_panel()
	if backdrop:
		UI_ANIMATIONS.fade_in(backdrop, 0.22)
	if panel:
		UI_ANIMATIONS.fade_in(panel, 0.22)


func close_modal() -> void:
	if not visible or _is_closing:
		return
	_is_closing = true

	var backdrop := _get_backdrop()
	var panel := _get_modal_panel()
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_parallel(true)
	if backdrop:
		tween.tween_property(backdrop, "modulate:a", 0.0, 0.22)
	if panel:
		tween.tween_property(panel, "modulate:a", 0.0, 0.22)
	tween.chain().tween_callback(_finish_close)


func set_modal_title(title: String) -> void:
	var title_label := get_node_or_null("%ModalTitle") as Label
	if title_label:
		title_label.text = title


func _finish_close() -> void:
	visible = false
	_is_closing = false
	z_index = 0
	_reset_modal_alpha()
	modal_closed.emit()


func _raise_overlay_layer() -> void:
	z_index = OVERLAY_Z_INDEX
	var parent := get_parent()
	if parent:
		parent.move_child(self, -1)


func _reset_modal_alpha() -> void:
	var backdrop := _get_backdrop()
	var panel := _get_modal_panel()
	if backdrop:
		backdrop.modulate.a = 1.0
	if panel:
		panel.modulate.a = 1.0


func _wire_modal_chrome() -> void:
	var backdrop := _get_backdrop()
	if backdrop and not backdrop.gui_input.is_connected(_on_backdrop_gui_input):
		backdrop.gui_input.connect(_on_backdrop_gui_input)

	var close_button := _get_close_button()
	if close_button:
		_style_close_button(close_button)
		if not close_button.pressed.is_connected(close_modal):
			close_button.pressed.connect(close_modal)


func _get_backdrop() -> Control:
	return get_node_or_null("Backdrop") as Control


func _style_close_button(close_button: Button) -> void:
	if close_button.has_method("configure_as_close"):
		close_button.call("configure_as_close")


func _get_close_button() -> Button:
	var named := get_node_or_null("%CloseButton") as Button
	if named:
		return named
	return get_node_or_null("ModalPanel/MarginContainer/VBoxContainer/Header/CloseButton") as Button


func _get_modal_panel() -> PanelContainer:
	return get_node_or_null("ModalPanel") as PanelContainer


func _apply_modal_panel_style() -> void:
	var panel := _get_modal_panel()
	if panel:
		UIPanelStyles.apply_panel_style(panel)


func _ensure_blur_backdrop() -> void:
	var backdrop := _get_backdrop()
	if backdrop == null:
		return

	if backdrop is ColorRect:
		_migrate_colorrect_backdrop(backdrop as ColorRect)
		backdrop = _get_backdrop()

	var blur_rect := backdrop.get_node_or_null("BlurRect") as ColorRect
	if blur_rect == null:
		return

	if blur_rect.material == null and BLUR_SHADER:
		var material := ShaderMaterial.new()
		material.shader = BLUR_SHADER
		material.set_shader_parameter("lod", 2.5)
		material.set_shader_parameter("tint_color", Color(0.02, 0.03, 0.05, 0.45))
		blur_rect.material = material


func _migrate_colorrect_backdrop(old_backdrop: ColorRect) -> void:
	var parent := old_backdrop.get_parent()
	if parent == null:
		return

	var index := old_backdrop.get_index()
	var mouse_filter := old_backdrop.mouse_filter

	var new_backdrop := Control.new()
	new_backdrop.name = "Backdrop"
	new_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	new_backdrop.anchor_right = 1.0
	new_backdrop.anchor_bottom = 1.0
	new_backdrop.grow_horizontal = Control.GROW_DIRECTION_BOTH
	new_backdrop.grow_vertical = Control.GROW_DIRECTION_BOTH
	new_backdrop.mouse_filter = mouse_filter

	var back_buffer := BackBufferCopy.new()
	back_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT

	var blur_rect := ColorRect.new()
	blur_rect.name = "BlurRect"
	blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	blur_rect.anchor_right = 1.0
	blur_rect.anchor_bottom = 1.0
	blur_rect.grow_horizontal = Control.GROW_DIRECTION_BOTH
	blur_rect.grow_vertical = Control.GROW_DIRECTION_BOTH
	blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blur_rect.color = Color.WHITE

	new_backdrop.add_child(back_buffer)
	new_backdrop.add_child(blur_rect)

	parent.remove_child(old_backdrop)
	parent.add_child(new_backdrop)
	parent.move_child(new_backdrop, index)
	old_backdrop.queue_free()


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			close_modal()
