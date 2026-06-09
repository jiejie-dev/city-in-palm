extends UIModalFrame
## 存档槽面板 - 统一模态样式，左侧槽位列表 + 右侧详情与操作

signal load_requested(save_id: String)
signal save_completed(save_id: String)
signal slot_selected(save_id: String)

@onready var slot_list: VBoxContainer = %SlotList
@onready var detail_label: Label = %DetailLabel
@onready var save_name_label: Label = %SaveNameLabel
@onready var save_name_edit: LineEdit = %SaveNameEdit
@onready var action_button: Button = %ActionButton
@onready var overwrite_confirm_dialog: UIConfirmModal = %OverwriteConfirmModal

var _mode: String = "load"
var _selected_save_id: String = ""
var _selected_slot_label: String = ""
var _slot_buttons: Dictionary = {}
var _pending_overwrite_save_id: String = ""


func _ready() -> void:
	super._ready()
	overwrite_confirm_dialog.confirmed.connect(_on_overwrite_confirmed)
	action_button.pressed.connect(_on_action_pressed)
	_apply_action_button_style()
	if detail_label:
		detail_label.add_theme_color_override("font_color", UIColorPalette.get_text_secondary())
	set_modal_title("读取存档")


func open_for_load() -> void:
	_mode = "load"
	_reset_selection()
	set_modal_title("读取存档")
	_refresh_slots()
	open_modal()


func open_for_save() -> void:
	_mode = "save"
	_reset_selection()
	set_modal_title("保存游戏")
	_refresh_slots()
	open_modal()


func close() -> void:
	close_modal()
	_reset_selection()


func refresh_slot_summaries() -> void:
	if visible:
		var selected := _selected_save_id
		_refresh_slots()
		if not selected.is_empty() and _slot_buttons.has(selected):
			_select_slot(selected, _selected_slot_label)


func _reset_selection() -> void:
	_selected_save_id = ""
	_selected_slot_label = ""
	_pending_overwrite_save_id = ""
	_update_action_ui()
	_update_detail_panel({})


func _refresh_slots() -> void:
	for child in slot_list.get_children():
		slot_list.remove_child(child)
		child.queue_free()
	_slot_buttons.clear()

	var save_system := _get_save_system()
	var slots: Array = save_system.call("get_standard_save_slots")
	for slot in slots:
		_add_slot_row(slot)


func _add_slot_row(slot: Dictionary) -> void:
	var save_id: String = slot.get("id", "")
	var slot_label: String = slot.get("label", "存档槽")
	var save_info: Dictionary = _get_save_system().call("get_save_info", save_id)
	var has_save := not save_info.is_empty()

	var row := Button.new()
	row.custom_minimum_size = Vector2(0, 48)
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.text = _format_slot_text(slot, save_info)
	row.disabled = _mode == "load" and not has_save
	row.pressed.connect(_on_slot_pressed.bind(save_id, slot_label))
	slot_list.add_child(row)
	_slot_buttons[save_id] = row

	if _selected_save_id == save_id:
		_apply_slot_selection_style(row, true)


func _format_slot_text(slot: Dictionary, save_info: Dictionary) -> String:
	var label: String = slot.get("label", "存档槽")
	if save_info.is_empty():
		return "%s | 空槽" % label
	return "%s | %s" % [label, _get_save_system().call("format_save_summary", save_info)]


func _on_slot_pressed(save_id: String, slot_label: String) -> void:
	_select_slot(save_id, slot_label)


func _select_slot(save_id: String, slot_label: String) -> void:
	_selected_save_id = save_id
	_selected_slot_label = slot_label
	for slot_id in _slot_buttons.keys():
		_apply_slot_selection_style(_slot_buttons[slot_id], slot_id == save_id)
	_update_detail_panel(_resolve_detail_info(save_id))
	_update_action_ui()


func _resolve_detail_info(save_id: String) -> Dictionary:
	var save_info: Dictionary = _get_save_system().call("get_save_info", save_id)
	if not save_info.is_empty():
		return save_info
	return _get_current_game_preview()


func _get_current_game_preview() -> Dictionary:
	var preview := {
		"city_name": GameManager.city_name,
		"city_level": GameManager.city_level,
		"population": GameManager.population,
		"max_population": GameManager.max_population,
		"building_count": BuildingManager.get_building_count() if BuildingManager else 0,
		"game_time": GameManager.game_time,
		"save_time": 0,
		"development_xp": CityLevelManager.development_xp if CityLevelManager else 0,
	}
	return preview


func _update_detail_panel(save_info: Dictionary) -> void:
	var lines: PackedStringArray = _get_save_system().call(
		"format_save_detail_lines",
		save_info,
		_selected_slot_label
	)
	detail_label.text = "\n".join(lines)

	if _mode == "save":
		save_name_label.visible = true
		save_name_edit.visible = true
		if _selected_save_id.is_empty():
			save_name_edit.text = GameManager.city_name
			save_name_edit.editable = false
		else:
			save_name_edit.text = save_info.get("city_name", GameManager.city_name)
			save_name_edit.editable = true
	else:
		save_name_label.visible = false
		save_name_edit.visible = false


func _update_action_ui() -> void:
	action_button.text = "保存" if _mode == "save" else "读取"
	action_button.disabled = _selected_save_id.is_empty()
	if _mode == "load":
		var save_info: Dictionary = _get_save_system().call("get_save_info", _selected_save_id)
		action_button.disabled = _selected_save_id.is_empty() or save_info.is_empty()


func _apply_action_button_style() -> void:
	action_button.custom_minimum_size = Vector2(
		UITokens.DIALOG_BUTTON_MIN_WIDTH,
		UITokens.DIALOG_BUTTON_HEIGHT
	)
	action_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	UIPanelStyles.apply_panel_action_button(
		action_button,
		UIPanelStyles.make_primary_button()
	)


func _apply_slot_selection_style(row: Button, selected: bool) -> void:
	row.add_theme_color_override(
		"font_color",
		UIColorPalette.get_primary_blue() if selected else UIColorPalette.get_text_primary()
	)


func _on_action_pressed() -> void:
	if _selected_save_id.is_empty():
		return

	if _mode == "load":
		_perform_load()
		return

	if bool(_get_save_system().call("save_exists", _selected_save_id)):
		_show_overwrite_confirm(_selected_save_id)
	else:
		_perform_save()


func _perform_load() -> void:
	var save_id := _selected_save_id
	load_requested.emit(save_id)
	slot_selected.emit(save_id)
	close()


func _perform_save() -> void:
	var save_id := _selected_save_id
	var save_name := save_name_edit.text.strip_edges()
	if save_name.is_empty():
		save_name = GameManager.city_name

	if bool(_get_save_system().call("save_game", save_id, {"city_name": save_name})):
		save_completed.emit(save_id)
		refresh_slot_summaries()
	else:
		push_warning("[SaveSlotsPanel] Failed to save to slot: %s" % save_id)


func _show_overwrite_confirm(save_id: String) -> void:
	_pending_overwrite_save_id = save_id
	overwrite_confirm_dialog.open_confirm(
		"覆盖存档",
		"该槽位已有存档，是否覆盖？",
		"覆盖",
		"取消",
		true
	)


func _on_overwrite_confirmed() -> void:
	if _pending_overwrite_save_id == "":
		return
	_pending_overwrite_save_id = ""
	_perform_save()


func _get_save_system() -> Node:
	return get_tree().root.get_node("SaveSystem")
