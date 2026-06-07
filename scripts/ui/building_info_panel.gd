extends PanelContainer
## 建筑信息面板 - 显示建筑详情、升级、拆除

var name_label: Label = null
var level_label: Label = null
var status_label: Label = null
var progress_bar: ProgressBar = null
var production_label: Label = null
var upgrade_button: Button = null
var demolish_button: Button = null
var close_button: Button = null

var current_instance: BuildingInstance = null
var refresh_interval: float = 0.25
var _refresh_timer: float = 0.0
var _feedback_formatter := PlayerFeedbackFormatter.new()


func _ready() -> void:
	_bind_nodes()
	hide()
	if close_button and not close_button.pressed.is_connected(_on_close):
		close_button.pressed.connect(_on_close)
	if upgrade_button and not upgrade_button.pressed.is_connected(_on_upgrade):
		upgrade_button.pressed.connect(_on_upgrade)
	if demolish_button and not demolish_button.pressed.is_connected(_on_demolish):
		demolish_button.pressed.connect(_on_demolish)
	EventSystem.subscribe(GameEvents.BUILDING_SELECTED, _on_building_selected)


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.BUILDING_SELECTED, _on_building_selected)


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
	if not status_label:
		status_label = get_node_or_null("MarginContainer/VBoxContainer/StatusLabel") as Label
	if not progress_bar:
		progress_bar = get_node_or_null("MarginContainer/VBoxContainer/ProgressBar") as ProgressBar
	if not production_label:
		production_label = get_node_or_null("MarginContainer/VBoxContainer/ProductionLabel") as Label
	if not upgrade_button:
		upgrade_button = get_node_or_null("MarginContainer/VBoxContainer/ButtonBar/UpgradeButton") as Button
	if not demolish_button:
		demolish_button = get_node_or_null("MarginContainer/VBoxContainer/ButtonBar/DemolishButton") as Button
	if not close_button:
		close_button = get_node_or_null("MarginContainer/VBoxContainer/Header/CloseButton") as Button


## 建筑被选中
func _on_building_selected(instance) -> void:
	if instance is BuildingInstance:
		current_instance = instance
		refresh_selected_building()
		show()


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
	_update_progress_bar(current_instance, null)

	var config := BuildingDatabase.get_building_config(current_instance.config_id)
	if not config:
		return
	if not name_label or not level_label or not status_label or not production_label:
		return

	name_label.text = config.building_name
	level_label.text = "等级: %d / %d" % [current_instance.level, config.max_level]

	# 状态
	status_label.text = _format_building_status(current_instance)

	# 生产信息
	var chains := ProductionManager.get_active_chains_for_building(current_instance.id)
	if chains.size() > 0:
		var chain: ProductionChainInstance = chains[0]
		var chain_config: ProductionChain = ProductionManager.get_all_chain_configs().get(chain.config_id)
		if chain_config:
			_update_progress_bar(current_instance, chain)
			if chain.is_paused:
				production_label.text = "生产暂停 - 资源不足"
			else:
				production_label.text = _feedback_formatter.format_production_line(
					config.building_name,
					chain_config.chain_name,
					chain.progress,
					false,
					chain.get_current_step(chain_config),
					chain.efficiency,
					_get_resource_names_from_step(chain.get_current_step(chain_config))
				)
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


func _update_progress_bar(instance: BuildingInstance, chain: ProductionChainInstance = null) -> void:
	if not progress_bar:
		return

	progress_bar.max_value = 100.0
	progress_bar.show_percentage = false

	if instance.is_under_construction:
		progress_bar.visible = true
		progress_bar.value = clampf(instance.construction_progress, 0.0, 1.0) * 100.0
		return

	if chain:
		progress_bar.visible = true
		progress_bar.value = clampf(chain.progress, 0.0, 1.0) * 100.0
		return

	progress_bar.visible = false
	progress_bar.value = 0.0


func _format_building_status(instance: BuildingInstance) -> String:
	if instance.is_under_construction:
		return "建造中: %d%%" % int(instance.construction_progress * 100)
	return "运行中"


func _get_resource_names_from_step(step: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var output: Array = step.get("output", [])
	for item in output:
		var resource_id: String = item.get("resource_id", "")
		if resource_id != "":
			result[resource_id] = _get_resource_display_name(resource_id)
	return result


func _get_resource_display_name(resource_id: String) -> String:
	var resource_path := "res://resources/resources/%s.tres" % resource_id
	if FileAccess.file_exists(resource_path):
		var resource = load(resource_path)
		if resource is ResourceData:
			return (resource as ResourceData).display_name
	return resource_id


## 关闭
func _on_close() -> void:
	current_instance = null
	hide()


## 升级
func _on_upgrade() -> void:
	if current_instance:
		BuildingManager.upgrade_building(current_instance.id)
		refresh_selected_building()


## 拆除
func _on_demolish() -> void:
	if current_instance:
		BuildingManager.demolish_building(current_instance.id)
		current_instance = null
		hide()
