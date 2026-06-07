extends PanelContainer
## 轻量存档槽面板 - 复用在主菜单读取和 HUD 保存

signal slot_selected(save_id: String)

@onready var title_label: Label = %TitleLabel
@onready var slot_list: VBoxContainer = %SlotList
@onready var close_button: Button = %CloseButton
@onready var overwrite_confirm_dialog: ConfirmationDialog = %OverwriteConfirmDialog

var _mode: String = "load"
var _pending_overwrite_save_id: String = ""


func _ready() -> void:
	close_button.pressed.connect(close)
	overwrite_confirm_dialog.confirmed.connect(_on_overwrite_confirmed)
	visible = false


func open_for_load() -> void:
	_mode = "load"
	visible = true
	_refresh_slots()


func open_for_save() -> void:
	_mode = "save"
	visible = true
	_refresh_slots()


func close() -> void:
	visible = false
	_pending_overwrite_save_id = ""


func refresh_slot_summaries() -> void:
	if visible:
		_refresh_slots()


func _refresh_slots() -> void:
	title_label.text = "读取存档" if _mode == "load" else "保存游戏"

	for child in slot_list.get_children():
		slot_list.remove_child(child)
		child.queue_free()

	var save_system := _get_save_system()
	var slots: Array = save_system.call("get_standard_save_slots")
	for slot in slots:
		_add_slot_row(slot)


func _add_slot_row(slot: Dictionary) -> void:
	var save_id: String = slot.get("id", "")
	var save_info: Dictionary = _get_save_system().call("get_save_info", save_id)
	var has_save := not save_info.is_empty()

	var row := Button.new()
	row.custom_minimum_size = Vector2(520, 54)
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.text = _format_slot_text(slot, save_info)
	row.disabled = _mode == "load" and not has_save
	row.pressed.connect(_on_slot_pressed.bind(save_id))
	slot_list.add_child(row)


func _format_slot_text(slot: Dictionary, save_info: Dictionary) -> String:
	var label: String = slot.get("label", "存档槽")
	if save_info.is_empty():
		return "%s | 空槽" % label
	return "%s | %s" % [label, _get_save_system().call("format_save_summary", save_info)]


func _on_slot_pressed(save_id: String) -> void:
	if _mode == "save" and bool(_get_save_system().call("save_exists", save_id)):
		_show_overwrite_confirm(save_id)
		return

	_select_slot(save_id)


func _show_overwrite_confirm(save_id: String) -> void:
	_pending_overwrite_save_id = save_id
	overwrite_confirm_dialog.dialog_text = "该槽位已有存档，是否覆盖？"
	overwrite_confirm_dialog.popup_centered()


func _on_overwrite_confirmed() -> void:
	if _pending_overwrite_save_id == "":
		return
	var save_id := _pending_overwrite_save_id
	_pending_overwrite_save_id = ""
	_select_slot(save_id)


func _select_slot(save_id: String) -> void:
	slot_selected.emit(save_id)
	if _mode == "load":
		close()
	else:
		refresh_slot_summaries()


func _get_save_system() -> Node:
	return get_tree().root.get_node("SaveSystem")
