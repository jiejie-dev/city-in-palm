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

const FIXED_PANEL_WIDTH := 320.0
const MIN_PANEL_HEIGHT := 300.0

var current_instance: BuildingInstance = null
var refresh_interval: float = 0.1
var _refresh_timer: float = 0.0
var _feedback_formatter := PlayerFeedbackFormatter.new()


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
		name_label = get_node_or_null("MarginContainer/VBoxContainer/Header/NameLabel") as Label
	if not level_label:
		level_label = get_node_or_null("MarginContainer/VBoxContainer/LevelLabel") as Label
	if not management_summary_label:
		management_summary_label = get_node_or_null("MarginContainer/VBoxContainer/ManagementSummaryLabel") as Label
	if not status_label:
		status_label = get_node_or_null("MarginContainer/VBoxContainer/StatusRow/StatusLabel") as Label
	if not status_dot:
		status_dot = get_node_or_null("%StatusDot") as ColorRect
	if not construction_remaining_label:
		construction_remaining_label = get_node_or_null("MarginContainer/VBoxContainer/ConstructionRemainingLabel") as Label
	if not progress_bar:
		progress_bar = get_node_or_null("%ProgressBar") as ProgressBar
	if not progress_percent_label:
		progress_percent_label = get_node_or_null("%ProgressPercentLabel") as Label
	if not production_label:
		production_label = get_node_or_null("MarginContainer/VBoxContainer/ProductionLabel") as Label
	if not upgrade_button:
		upgrade_button = get_node_or_null("MarginContainer/VBoxContainer/ButtonBar/UpgradeButton") as Button
	if not demolish_button:
		demolish_button = get_node_or_null("MarginContainer/VBoxContainer/ButtonBar/DemolishButton") as Button
	if not demolish_confirm_dialog:
		demolish_confirm_dialog = _find_demolish_confirm_modal()
	if not close_button:
		close_button = get_node_or_null("MarginContainer/VBoxContainer/Header/CloseButton") as Button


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
		visible = false
		refresh_selected_building()
		call_deferred("_show_after_layout_fit")


func _show_after_layout_fit() -> void:
	if not current_instance:
		return
	_fit_panel_height_to_contents()
	show()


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

	# 生产信息
	if chains.size() > 0:
		var chain: ProductionChainInstance = chains[0]
		var chain_config: ProductionChain = _get_production_chain_config(chain.config_id)
		if chain_config:
			var status_report := ProductionManager.build_chain_status_report(chain)
			_update_progress_bar(current_instance, chain)
			if bool(status_report.get("is_paused", chain.is_paused)):
				production_label.text = _format_paused_production_label(config.building_name, chain_config, chain, status_report)
			else:
				production_label.text = _format_active_production_label(config.building_name, chain_config, chain, status_report)
		else:
			production_label.text = ""
	elif config.output_resources.size() > 0:
		production_label.text = "等待生产..."
	else:
		production_label.text = "无生产"

	# 升级按钮
	if upgrade_button:
		upgrade_button.disabled = current_instance.level >= config.max_level
		upgrade_button.text = "升级 (Lv.%d)" % (current_instance.level + 1)
	_fit_panel_height_to_contents()


func _fit_panel_height_to_contents() -> void:
	custom_minimum_size.x = FIXED_PANEL_WIDTH
	reset_size()
	var content_height := maxf(MIN_PANEL_HEIGHT, get_combined_minimum_size().y)
	custom_minimum_size.y = content_height
	offset_bottom = offset_top + content_height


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

	var remaining_text := _format_construction_remaining_time(instance)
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


func _format_construction_remaining_time(instance: BuildingInstance) -> String:
	if not instance or not instance.is_under_construction:
		return ""

	var config := _get_building_config(instance.config_id)
	var build_time := config.build_time if config else 0.0
	if build_time <= 0.0:
		build_time = _get_configured_build_time(instance.config_id)
	if build_time <= 0.0:
		return ""

	var remaining_progress := 1.0 - clampf(instance.construction_progress, 0.0, 1.0)
	var build_speed := 1.0
	if not Engine.is_editor_hint():
		var tile := GridManager.get_tile_at(instance.position)
		if tile and tile.build_speed_bonus > 0.0:
			build_speed = tile.build_speed_bonus

	var remaining_seconds := (remaining_progress * build_time) / build_speed
	return "剩余: %s" % _format_seconds_ceiled(remaining_seconds)


func _format_seconds_ceiled(seconds: float) -> String:
	if seconds <= 0.0:
		return "0秒"
	return "%d秒" % ceili(seconds)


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


func _format_paused_production_label(
	building_name: String,
	chain_config: ProductionChain,
	chain: ProductionChainInstance,
	status_report: Dictionary = {}
) -> String:
	var step := chain.get_current_step(chain_config)
	var resource_names := _get_resource_names_from_step(step)
	var utility_text := _feedback_formatter.format_production_blocked_reasons(
		status_report.get("blocked_reasons", [])
	)
	var missing_text := _feedback_formatter.format_missing_production_inputs(
		step,
		_get_current_amounts_from_step(step),
		resource_names
	)
	var reason_text := utility_text if utility_text != "" else missing_text
	var status := "暂停 - 资源不足" if reason_text == "" else "暂停 - %s" % reason_text
	var output_summary := _feedback_formatter.format_step_output(step, chain.efficiency, resource_names)
	var efficiency_summary := _format_production_efficiency_summary(chain, status_report)

	if output_summary == "":
		return "%s：%s %s%s" % [building_name, chain_config.chain_name, status, efficiency_summary]

	return "%s：%s %s | %s%s" % [building_name, chain_config.chain_name, status, output_summary, efficiency_summary]


func _format_active_production_label(
	building_name: String,
	chain_config: ProductionChain,
	chain: ProductionChainInstance,
	status_report: Dictionary = {}
) -> String:
	var step := chain.get_current_step(chain_config)
	var line := _feedback_formatter.format_production_line(
		building_name,
		chain_config.chain_name,
		chain.progress,
		false,
		step,
		chain.efficiency,
		_get_resource_names_from_step(step)
	)
	return "%s%s" % [line, _format_production_efficiency_summary(chain, status_report)]


func _format_production_efficiency_summary(
	chain: ProductionChainInstance,
	status_report: Dictionary = {}
) -> String:
	var service_multiplier := float(status_report.get("service_efficiency_multiplier", 1.0))
	var parts: Array[String] = ["效率: %d%%" % roundi(chain.efficiency * 100.0)]
	if not is_equal_approx(service_multiplier, 1.0):
		parts.append("服务效率: %d%%" % roundi(service_multiplier * 100.0))
	return " | %s" % " | ".join(parts)


func _get_active_chains_for_building(building_id: String) -> Array:
	if Engine.is_editor_hint():
		return []
	return ProductionManager.get_active_chains_for_building(building_id)


func _get_production_chain_config(chain_id: String) -> ProductionChain:
	if Engine.is_editor_hint():
		return null
	return ProductionManager.get_all_chain_configs().get(chain_id)


func _get_resource_names_from_step(step: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key in ["input", "output"]:
		var items: Array = step.get(key, [])
		for item in items:
			var resource_id: String = item.get("resource_id", "")
			if resource_id != "":
				result[resource_id] = _get_resource_display_name(resource_id)
	return result


func _get_current_amounts_from_step(step: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var input: Array = step.get("input", [])
	for item in input:
		var resource_id: String = item.get("resource_id", "")
		if resource_id == "":
			continue
		result[resource_id] = 0 if Engine.is_editor_hint() else ResourceManager.get_resource_amount(resource_id)
	return result


func _get_resource_display_name(resource_id: String) -> String:
	var resource_path := "res://resources/resources/%s.tres" % resource_id
	if FileAccess.file_exists(resource_path):
		var resource = load(resource_path)
		if resource is ResourceData:
			return (resource as ResourceData).display_name
	return resource_id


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
	hide()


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
	current_instance = null
	hide()
