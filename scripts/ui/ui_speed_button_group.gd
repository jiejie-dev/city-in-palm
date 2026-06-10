class_name UISpeedButtonGroup
extends HBoxContainer
## 游戏倍速分段按钮：0.5 / 1 / 2 / 3

signal speed_selected(index: int)

const SPEED_OPTIONS: Array[float] = [0.5, 1.0, 2.0, 3.0]
const SPEED_LABELS: Array[String] = ["0.5", "1", "2", "3"]

var _buttons: Array[Button] = []
var _selected_index: int = 1


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	for index in SPEED_OPTIONS.size():
		var button := Button.new()
		button.text = SPEED_LABELS[index]
		button.custom_minimum_size = Vector2(36, 30)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_on_button_pressed.bind(index))
		add_child(button)
		_buttons.append(button)
	_refresh_selection()


func set_selected_index(index: int) -> void:
	_selected_index = clampi(index, 0, SPEED_OPTIONS.size() - 1)
	_refresh_selection()


func get_speed_value(index: int = -1) -> float:
	var resolved := index if index >= 0 else _selected_index
	return SPEED_OPTIONS[resolved]


func _on_button_pressed(index: int) -> void:
	if index == _selected_index:
		return
	_selected_index = index
	_refresh_selection()
	speed_selected.emit(index)


func _refresh_selection() -> void:
	for index in _buttons.size():
		var button := _buttons[index]
		var style := UIPanelStyles.make_primary_button() if index == _selected_index else UIPanelStyles.make_secondary_button()
		UIPanelStyles.apply_button_stylebox(button, style)
