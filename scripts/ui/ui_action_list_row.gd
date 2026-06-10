class_name UIActionListRow
extends PanelContainer
## 带操作按钮的模态列表行：市场、科技树等

signal action_pressed(action_id: String)

enum ActionVariant { PRIMARY, SECONDARY }

@onready var _title_icon: TextureRect = %TitleIcon
@onready var _title_label: Label = %TitleLabel
@onready var _detail_label: Label = %DetailLabel
@onready var _status_label: Label = %StatusLabel
@onready var _actions_hbox: HBoxContainer = %ActionsHBox


func _ready() -> void:
	UIPanelStyles.apply_list_row_style(self)
	UIIconRegistry.configure_icon_texture_rect(_title_icon)


func setup_content(
	title: String,
	detail: String = "",
	status: String = "",
	status_color: Color = UIColorPalette.get_text_secondary(),
	title_icon: Texture2D = null
) -> void:
	if _title_icon:
		_title_icon.texture = title_icon
		_title_icon.visible = title_icon != null
	if _title_label:
		_title_label.text = title
	if _detail_label:
		_detail_label.text = detail
		_detail_label.visible = detail != ""
	if _status_label:
		_status_label.text = status
		_status_label.visible = status != ""
		_status_label.add_theme_color_override("font_color", status_color)


func clear_actions() -> void:
	if not _actions_hbox:
		return
	for child in _actions_hbox.get_children():
		_actions_hbox.remove_child(child)
		child.queue_free()


func add_action(
	action_id: String,
	label: String,
	variant: ActionVariant = ActionVariant.SECONDARY,
	disabled: bool = false
) -> void:
	if not _actions_hbox:
		return
	var button := Button.new()
	button.text = label
	button.disabled = disabled
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(72, 34)
	var style := UIPanelStyles.make_primary_button() if variant == ActionVariant.PRIMARY else UIPanelStyles.make_secondary_button()
	UIPanelStyles.apply_button_stylebox(button, style)
	button.pressed.connect(_on_action_button_pressed.bind(action_id))
	_actions_hbox.add_child(button)


func _on_action_button_pressed(action_id: String) -> void:
	action_pressed.emit(action_id)
