extends PanelContainer
## 建筑信息面板 - 显示建筑详情、升级、拆除

var name_label: Label = null
var level_label: Label = null
var management_summary_label: Label = null
var status_label: Label = null
var construction_remaining_label: Label = null
var progress_bar: ProgressBar = null
var progress_percent_label: Label = null
var production_label: Label = null
var upgrade_button: Button = null
var demolish_button: Button = null
var demolish_confirm_dialog: UIConfirmModal = null
var close_button: Button = null
var status_dot: ColorRect = null
var _content_scroll: ScrollContainer = null
var _content_root: VBoxContainer = null

const FIXED_PANEL_WIDTH := 320.0
const CONTENT_MARGIN_HORIZONTAL := 12.0
const MIN_PANEL_HEIGHT := 300.0
const MIN_CLAMPED_PANEL_HEIGHT := 120.0

const CONTENT_ROOT_PATH := "MarginContainer/ContentScroll/VBoxContainer"

var current_instance: BuildingInstance = null
var refresh_interval: float = 0.1
var _refresh_timer: float = 0.0


func _ready() -> void:
	_bind_nodes()
	_setup_demolish_confirm_modal()
	_apply_visual_style()
	if close_button and close_button.has_method("configure_as_close"):
		close_button.call("configure_as_close")
	set_process(true)
	hide()
	if close_button and not close_button.pressed.is_connected(_on_close):
		close_button.pressed.connect(_on_close)
	if upgrade_button and not upgrade_button.pressed.is_connected(_on_upgrade):
		upgrade_button.pressed.connect(_on_upgrade)
	if demolish_button and not demolish_button.pressed.is_connected(_on_demolish):
		demolish_button.pressed.connect(_on_demolish)
	EventSystem.subscribe(GameEvents.BUILDING_SELECTED, _on_building_selected)
	EventSystem.subscribe(GameEvents.BUILDING_COMPLETED, _on_building_completed)
	EventSystem.subscribe(GameEvents.DEVELOPMENT_XP_CHANGED, _on_development_xp_changed)
	EventSystem.subscribe(GameEvents.PRODUCTION_STATUS_CHANGED, _on_production_status_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_SIZE_CHANGED and visible and current_instance:
		call_deferred("refit_to_viewport")


func refit_to_viewport() -> void:
	if current_instance:
		_fit_panel_height_to_contents()


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.BUILDING_SELECTED, _on_building_selected)
	EventSystem.unsubscribe(GameEvents.BUILDING_COMPLETED, _on_building_completed)
	EventSystem.unsubscribe(GameEvents.DEVELOPMENT_XP_CHANGED, _on_development_xp_changed)
	EventSystem.unsubscribe(GameEvents.PRODUCTION_STATUS_CHANGED, _on_production_status_changed)


func _process(delta: float) -> void:
	if not current_instance or not visible:
		return

	_refresh_timer += delta
	if _refresh_timer >= refresh_interval:
		_refresh_timer = 0.0
		refresh_selected_building()


## 绑定场景节点，兼容唯一名称引用失效的运行时情况
func _bind_nodes() -> void:
	if not name_label:
		name_label = get_node_or_null("%s/Header/NameLabel" % CONTENT_ROOT_PATH) as Label
	if not level_label:
		level_label = get_node_or_null("%s/LevelLabel" % CONTENT_ROOT_PATH) as Label
	if not management_summary_label:
		management_summary_label = get_node_or_null("%s/ManagementSummaryLabel" % CONTENT_ROOT_PATH) as Label
	if not status_label:
		status_label = get_node_or_null("%s/StatusRow/StatusLabel" % CONTENT_ROOT_PATH) as Label
	if not status_dot:
		status_dot = get_node_or_null("%StatusDot") as ColorRect
	if not construction_remaining_label:
		construction_remaining_label = get_node_or_null("%s/ConstructionRemainingLabel" % CONTENT_ROOT_PATH) as Label
	if not progress_bar:
		progress_bar = get_node_or_null("%ProgressBar") as ProgressBar
	if not progress_percent_label:
		progress_percent_label = get_node_or_null("%ProgressPercentLabel") as Label
	if not production_label:
		production_label = get_node_or_null("%s/ProductionLabel" % CONTENT_ROOT_PATH) as Label
	if not upgrade_button:
		upgrade_button = get_node_or_null("%s/ButtonBar/UpgradeButton" % CONTENT_ROOT_PATH) as Button
	if not demolish_button:
		demolish_button = get_node_or_null("%s/ButtonBar/DemolishButton" % CONTENT_ROOT_PATH) as Button
	if not demolish_confirm_dialog:
		demolish_confirm_dialog = _find_demolish_confirm_modal()
	if not close_button:
		close_button = get_node_or_null("%s/Header/CloseButton" % CONTENT_ROOT_PATH) as Button
	if not _content_scroll:
		_content_scroll = get_node_or_null("MarginContainer/ContentScroll") as ScrollContainer
	if not _content_root:
		_content_root = get_node_or_null(CONTENT_ROOT_PATH) as VBoxContainer


func _setup_demolish_confirm_modal() -> void:
	var hud := get_node_or_null("../HUD")
	if hud == null:
		return

	demolish_confirm_dialog = hud.get_node_or_null("DemolishConfirmModal") as UIConfirmModal
	if demolish_confirm_dialog == null:
		demolish_confirm_dialog = UIConfirmDialog.create(hud, "DemolishConfirmModal")

	if demolish_confirm_dialog and not demolish_confirm_dialog.confirmed.is_connected(_confirm_demolish):
		demolish_confirm_dialog.confirmed.connect(_confirm_demolish)


func _find_demolish_confirm_modal() -> UIConfirmModal:
	var hud := get_node_or_null("../HUD")
	if hud:
		return hud.get_node_or_null("DemolishConfirmModal") as UIConfirmModal
	return null


## 建筑被选中
func _on_building_selected(instance) -> void:
	if instance is BuildingInstance:
		current_instance = instance
		_set_panel_presentation_visible(false)
		_update_display()
		call_deferred("_show_after_layout_fit")


func _show_after_layout_fit() -> void:
	if not current_instance:
		return
	_set_panel_presentation_visible(false)
	_sync_panel_layout_pass()
	show()
	call_deferred("_finalize_show_after_layout_fit")


func _finalize_show_after_layout_fit() -> void:
	if not current_instance or not is_visible_in_tree():
		return
	_sync_panel_layout_pass()
	call_deferred("_reveal_panel_after_layout")


func _reveal_panel_after_layout() -> void:
	if not current_instance or not is_visible_in_tree():
		return
	_sync_panel_layout_pass()
	_set_panel_presentation_visible(true)


func _set_panel_presentation_visible(is_presented: bool) -> void:
	modulate.a = 1.0 if is_presented else 0.0
	mouse_filter = Control.MOUSE_FILTER_STOP if is_presented else Control.MOUSE_FILTER_IGNORE


func _sync_panel_layout_pass() -> void:
	_apply_content_layout_width()
	_remeasure_wrapping_labels()
	if _content_root:
		_content_root.queue_sort()
	reset_size()
	_fit_panel_height_to_contents()


func _remeasure_wrapping_labels() -> void:
	for label in [
		name_label,
		level_label,
		management_summary_label,
		construction_remaining_label,
		production_label,
	]:
		if label:
			label.reset_size()


func _on_building_completed(instance) -> void:
	if not current_instance or not instance is BuildingInstance:
		return
	if instance.id != current_instance.id:
		return
	current_instance = instance
	refresh_selected_building()


func _on_development_xp_changed(_data = null) -> void:
	if not visible or not current_instance:
		return
	refresh_selected_building()


func _on_production_status_changed(data) -> void:
	if not current_instance or not data is Dictionary:
		return
	if data.get("building_id", "") != current_instance.id:
		return
	refresh_selected_building()


## 刷新当前选中建筑
func refresh_selected_building() -> void:
	_update_display()


## 更新显示
func _update_display() -> void:
	_bind_nodes()
	if not current_instance:
		return
	if status_label:
		status_label.text = _format_building_status(current_instance)
	_update_construction_remaining_label(current_instance)
	_update_progress_bar(current_instance, null)

	var config := _get_building_config(current_instance.config_id)
	if not config:
		return
	if not name_label or not level_label or not status_label or not production_label:
		return

	name_label.text = config.building_name
	level_label.text = "等级: %d / %d" % [current_instance.level, config.max_level]
	if management_summary_label:
		management_summary_label.text = _format_management_summary(current_instance)

	# 状态
	status_label.text = _format_building_status(current_instance)
	var chains := _get_active_chains_for_building(current_instance.id)
	_update_status_dot(current_instance, chains)
	_update_construction_remaining_label(current_instance)
	if chains.size() > 0:
		var chain: ProductionChainInstance = chains[0]
		_update_progress_bar(current_instance, chain)
	else:
		_update_progress_bar(current_instance, null)

	# 生产信息
	production_label.text = BuildingStatusTooltipText.format_production_summary(current_instance, config)

	# 升级按钮
	if upgrade_button:
		upgrade_button.disabled = current_instance.level >= config.max_level
		upgrade_button.text = "升级 (Lv.%d)" % (current_instance.level + 1)
	if visible:
		_apply_content_layout_width()
		_fit_panel_height_to_contents()


func _get_content_width() -> float:
	return FIXED_PANEL_WIDTH - CONTENT_MARGIN_HORIZONTAL * 2.0


func _apply_content_layout_width() -> void:
	_bind_nodes()
	var content_width := _get_content_width()
	if _content_scroll:
		_content_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_content_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_content_scroll.custom_minimum_size.x = content_width
	if _content_root:
		_content_root.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_content_root.custom_minimum_size.x = content_width

	var header := get_node_or_null("%s/Header" % CONTENT_ROOT_PATH) as HBoxContainer
	if header:
		header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.custom_minimum_size.x = 0
	if name_label and close_button:
		var close_width := close_button.custom_minimum_size.x
		if close_width <= 0.0:
			close_width = close_button.size.x
		name_label.custom_minimum_size.x = maxf(0.0, content_width - close_width - 8.0)

	for row_path in ["StatusRow", "ProgressRow", "ButtonBar"]:
		var row := get_node_or_null("%s/%s" % [CONTENT_ROOT_PATH, row_path]) as HBoxContainer
		if row:
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.custom_minimum_size.x = 0

	if status_label:
		status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		status_label.custom_minimum_size.x = 0
		status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	if progress_bar:
		progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		progress_bar.custom_minimum_size = Vector2(0, progress_bar.custom_minimum_size.y)
	if progress_percent_label:
		progress_percent_label.size_flags_horizontal = Control.SIZE_SHRINK_END
		progress_percent_label.custom_minimum_size.x = 56.0

	for label in [
		level_label,
		management_summary_label,
		construction_remaining_label,
		production_label,
	]:
		if label:
			label.custom_minimum_size.x = content_width


func _fit_panel_height_to_contents() -> void:
	_bind_nodes()
	_apply_content_layout_width()
	custom_minimum_size.x = FIXED_PANEL_WIDTH
	reset_size()

	var margin_container := get_node_or_null("MarginContainer") as MarginContainer
	var margin_height := CONTENT_MARGIN_HORIZONTAL * 2.0
	if margin_container:
		margin_height = (
			margin_container.get_theme_constant("margin_top")
			+ margin_container.get_theme_constant("margin_bottom")
		)

	var natural_height := MIN_CLAMPED_PANEL_HEIGHT
	if _content_root:
		natural_height = _content_root.get_combined_minimum_size().y + margin_height

	var max_height := _get_max_panel_height()
	var panel_height := clampf(natural_height, MIN_CLAMPED_PANEL_HEIGHT, max_height)
	if max_height >= MIN_PANEL_HEIGHT:
		panel_height = maxf(panel_height, minf(MIN_PANEL_HEIGHT, max_height))

	custom_minimum_size.y = panel_height
	offset_bottom = offset_top + panel_height

	if _content_scroll:
		_content_scroll.vertical_scroll_mode = (
			ScrollContainer.SCROLL_MODE_AUTO
			if natural_height > panel_height + 0.5
			else ScrollContainer.SCROLL_MODE_DISABLED
		)


func _get_max_panel_height() -> float:
	if not is_inside_tree():
		return MIN_PANEL_HEIGHT

	var viewport_size := get_viewport().get_visible_rect().size
	var padding := UIAdapter.get_safe_area_padding()
	var layout_tier := UIAdapter.detect_breakpoint(viewport_size)
	return UIAdapter.get_building_info_panel_max_height(offset_top, viewport_size, padding, layout_tier)


func _update_progress_bar(instance: BuildingInstance, chain: ProductionChainInstance = null) -> void:
	if not progress_bar:
		return

	progress_bar.max_value = 100.0
	progress_bar.show_percentage = false

	if instance.is_under_construction:
		progress_bar.visible = true
		_update_progress_percent_label(clampf(instance.construction_progress, 0.0, 1.0) * 100.0, true)
		return

	if chain:
		progress_bar.visible = true
		_update_progress_percent_label(clampf(chain.progress, 0.0, 1.0) * 100.0, true)
		return

	progress_bar.visible = false
	progress_bar.value = 0.0
	_update_progress_percent_label(0.0, false)


func _update_progress_percent_label(value: float, is_visible: bool) -> void:
	if progress_bar:
		progress_bar.value = value
	if not progress_percent_label:
		return
	progress_percent_label.visible = is_visible
	progress_percent_label.text = "%3d%%" % roundi(clampf(value, 0.0, 100.0))


func _update_construction_remaining_label(instance: BuildingInstance) -> void:
	if not construction_remaining_label:
		return

	var config := _get_building_config(instance.config_id)
	var remaining_text := BuildingStatusTooltipText.format_construction_remaining_time(instance, config)
	construction_remaining_label.text = remaining_text
	construction_remaining_label.visible = remaining_text != ""


func _apply_visual_style() -> void:
	UIPanelStyles.apply_panel_style(self)
	if name_label:
		name_label.add_theme_font_size_override("font_size", 22)
		name_label.add_theme_color_override("font_color", UIColorPalette.get_text_primary())
	if upgrade_button:
		UIPanelStyles.apply_panel_action_button(upgrade_button, UIPanelStyles.make_primary_button())
	if demolish_button:
		UIPanelStyles.apply_panel_action_button(demolish_button, UIPanelStyles.make_danger_button())


func _update_status_dot(instance: BuildingInstance, chains: Array) -> void:
	if not status_dot:
		return
	if instance.is_under_construction:
		status_dot.color = UIColorPalette.get_warning_orange()
		return
	for chain in chains:
		if chain is ProductionChainInstance and chain.is_paused:
			status_dot.color = UIColorPalette.get_danger_red()
			return
	status_dot.color = UIColorPalette.get_primary_green()


func _format_building_status(instance: BuildingInstance) -> String:
	if instance.is_under_construction:
		return "建造中: %d%%" % int(instance.construction_progress * 100)
	return "运行中"


func _format_management_summary(instance: BuildingInstance) -> String:
	var config := _get_building_config(instance.config_id)
	if config and (config.id == "city_hall" or config.effect_type == "administration"):
		return CityLevelManager.format_progress_text(
			CityLevelManager.get_progress_report(GameManager.city_level)
		)

	var max_workers := config.max_workers if config else _get_configured_max_workers(instance.config_id)
	var worker_text := "无" if max_workers <= 0 else "%d/%d" % [instance.current_workers, max_workers]
	return "工人: %s | 效率: %d%%" % [
		worker_text,
		roundi(instance.efficiency * 100.0),
	]


func _get_active_chains_for_building(building_id: String) -> Array:
	if Engine.is_editor_hint():
		return []
	return ProductionManager.get_active_chains_for_building(building_id)


func _get_building_config(config_id: String) -> BuildingData:
	if not Engine.is_editor_hint():
		var config := BuildingDatabase.get_building_config(config_id)
		if config:
			return config

	var resource_path := "res://resources/buildings/%s.tres" % config_id
	if ResourceLoader.exists(resource_path):
		var resource = load(resource_path)
		if resource is BuildingData:
			return resource
	return null


func _get_configured_max_workers(config_id: String) -> int:
	var resource_path := "res://resources/buildings/%s.tres" % config_id
	if not FileAccess.file_exists(resource_path):
		return 0

	var file_text := FileAccess.get_file_as_string(resource_path)
	for line in file_text.split("\n"):
		var stripped := line.strip_edges()
		if stripped.begins_with("max_workers = "):
			return stripped.trim_prefix("max_workers = ").to_int()
	return 0


func _get_configured_build_time(config_id: String) -> float:
	var resource_path := "res://resources/buildings/%s.tres" % config_id
	var file_path := resource_path
	if not FileAccess.file_exists(file_path):
		file_path = ProjectSettings.globalize_path(resource_path)
	if not FileAccess.file_exists(file_path):
		return 0.0

	var file_text := FileAccess.get_file_as_string(file_path)
	for line in file_text.split("\n"):
		var stripped := line.strip_edges()
		if stripped.begins_with("build_time = "):
			return stripped.trim_prefix("build_time = ").to_float()
	return 0.0


## 关闭
func _on_close() -> void:
	clear_selection()


func clear_selection() -> void:
	current_instance = null
	_set_panel_presentation_visible(true)
	hide()
	EventSystem.publish(GameEvents.BUILDING_SELECTION_CLEARED)


## 升级
func _on_upgrade() -> void:
	if current_instance:
		BuildingManager.upgrade_building(current_instance.id)
		refresh_selected_building()


## 拆除
func _on_demolish() -> void:
	_show_demolish_confirmation()


func _show_demolish_confirmation() -> void:
	if current_instance:
		_bind_nodes()
		if demolish_confirm_dialog:
			var config := _get_building_config(current_instance.config_id)
			var building_name := config.building_name if config else current_instance.config_id
			demolish_confirm_dialog.open_confirm(
				"确认拆除",
				"拆除 %s 将返还部分建造资源，是否继续？" % building_name,
				"拆除",
				"取消",
				true
			)
		else:
			_confirm_demolish()


func _confirm_demolish() -> void:
	if not current_instance:
		return

	if demolish_confirm_dialog:
		demolish_confirm_dialog.close_modal()

	BuildingManager.demolish_building(current_instance.id)
	clear_selection()
