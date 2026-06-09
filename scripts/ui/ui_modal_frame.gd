class_name UIModalFrame
extends Control
## 统一模态框：半透明遮罩 + 居中玻璃面板 + 标题栏关闭按钮

signal modal_closed


func _ready() -> void:
	visible = false
	_wire_modal_chrome()
	_apply_modal_panel_style()


func open_modal() -> void:
	visible = true
	var panel := _get_modal_panel()
	if panel:
		preload("res://scripts/ui/ui_animations.gd").fade_in(panel, 0.2)


func close_modal() -> void:
	visible = false
	modal_closed.emit()


func set_modal_title(title: String) -> void:
	var title_label := get_node_or_null("%ModalTitle") as Label
	if title_label:
		title_label.text = title


func _wire_modal_chrome() -> void:
	var backdrop := get_node_or_null("Backdrop") as ColorRect
	if backdrop and not backdrop.gui_input.is_connected(_on_backdrop_gui_input):
		backdrop.gui_input.connect(_on_backdrop_gui_input)

	var close_button := _get_close_button()
	if close_button and not close_button.pressed.is_connected(close_modal):
		close_button.pressed.connect(close_modal)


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


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			close_modal()
