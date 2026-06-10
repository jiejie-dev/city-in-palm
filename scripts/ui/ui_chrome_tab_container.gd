class_name UIChromeTabContainer
extends VBoxContainer
## Chrome 风格图标标签页：顶部标签栏 + 带边距的内容区

signal tab_changed(index: int)

var current_tab: int = 0:
	set(value):
		var clamped := clampi(value, 0, maxi(_tab_contents.size() - 1, 0))
		if current_tab == clamped and _tab_buttons.size() == _tab_contents.size():
			return
		current_tab = clamped
		_apply_active_tab()

var _tab_bar: HBoxContainer
var _content_panel: PanelContainer
var _content_host: MarginContainer
var _tab_buttons: Array[UIChromeTabButton] = []
var _tab_contents: Array[Control] = []
var _tab_titles: Array[String] = []
var _tab_button_group: ButtonGroup


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	_build_shell()


func clear_tabs() -> void:
	current_tab = 0
	for button in _tab_buttons:
		if is_instance_valid(button):
			button.queue_free()
	for content in _tab_contents:
		if is_instance_valid(content):
			content.queue_free()
	_tab_buttons.clear()
	_tab_contents.clear()
	_tab_titles.clear()
	if _tab_bar:
		for child in _tab_bar.get_children():
			child.queue_free()


func add_icon_tab(title: String, icon: Texture2D, content: Control) -> int:
	if _tab_bar == null:
		_build_shell()

	var index := _tab_buttons.size()
	var button := UIChromeTabButton.new()
	if _tab_button_group == null:
		_tab_button_group = ButtonGroup.new()
	button.button_group = _tab_button_group
	button.configure(index, icon, title)
	button.tab_selected.connect(_on_tab_button_selected.bind(index))
	_tab_bar.add_child(button)
	_tab_buttons.append(button)
	_tab_titles.append(title)

	content.visible = index == current_tab
	_content_host.add_child(content)
	_tab_contents.append(content)

	if index == current_tab:
		_apply_active_tab()
	return index


func get_tab_count() -> int:
	return _tab_contents.size()


func get_tab_title(index: int) -> String:
	if index < 0 or index >= _tab_titles.size():
		return ""
	return _tab_titles[index]


func _build_shell() -> void:
	if _tab_bar:
		return

	_tab_bar = HBoxContainer.new()
	_tab_bar.name = "TabBar"
	_tab_bar.add_theme_constant_override("separation", 2)
	_tab_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_tab_bar)

	_content_panel = PanelContainer.new()
	_content_panel.name = "ContentPanel"
	_content_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_panel.add_theme_stylebox_override("panel", UIPanelStyles.make_chrome_tab_content())
	add_child(_content_panel)

	_content_host = MarginContainer.new()
	_content_host.name = "ContentHost"
	_content_host.add_theme_constant_override("margin_left", 16)
	_content_host.add_theme_constant_override("margin_right", 16)
	_content_host.add_theme_constant_override("margin_top", 14)
	_content_host.add_theme_constant_override("margin_bottom", 14)
	_content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_panel.add_child(_content_host)


func _on_tab_button_selected(index: int) -> void:
	if index == current_tab:
		return
	current_tab = index
	tab_changed.emit(index)


func _apply_active_tab() -> void:
	for i in range(_tab_buttons.size()):
		var selected := i == current_tab
		_tab_buttons[i].set_tab_selected(selected)
		if i < _tab_contents.size():
			_tab_contents[i].visible = selected
