extends PanelContainer
## 建筑信息面板 - 显示建筑详情、升级、拆除

@onready var name_label: Label = %NameLabel
@onready var level_label: Label = %LevelLabel
@onready var status_label: Label = %StatusLabel
@onready var production_label: Label = %ProductionLabel
@onready var upgrade_button: Button = %UpgradeButton
@onready var demolish_button: Button = %DemolishButton
@onready var close_button: Button = %CloseButton

var current_instance: BuildingInstance = null


func _ready() -> void:
	hide()
	close_button.pressed.connect(_on_close)
	upgrade_button.pressed.connect(_on_upgrade)
	demolish_button.pressed.connect(_on_demolish)
	EventSystem.subscribe(GameEvents.BUILDING_SELECTED, _on_building_selected)


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.BUILDING_SELECTED, _on_building_selected)


## 建筑被选中
func _on_building_selected(instance) -> void:
	if instance is BuildingInstance:
		current_instance = instance
		_update_display()
		show()


## 更新显示
func _update_display() -> void:
	if not current_instance:
		return

	var config := BuildingDatabase.get_building_config(current_instance.config_id)
	if not config:
		return

	name_label.text = config.building_name
	level_label.text = "等级: %d / %d" % [current_instance.level, config.max_level]

	# 状态
	if current_instance.is_under_construction:
		status_label.text = "建造中: %d%%" % int(current_instance.construction_progress * 100)
	else:
		status_label.text = "运行中"

	# 生产信息
	var chains := ProductionManager.get_active_chains_for_building(current_instance.id)
	if chains.size() > 0:
		var chain: ProductionChainInstance = chains[0]
		var chain_config: ProductionChain = ProductionManager.get_all_chain_configs().get(chain.config_id)
		if chain_config:
			if chain.is_paused:
				production_label.text = "生产暂停 - 资源不足"
			else:
				production_label.text = "生产中: %s (%d%%)" % [chain_config.chain_name, int(chain.progress * 100)]
		else:
			production_label.text = ""
	elif config.output_resources.size() > 0:
		production_label.text = "等待生产..."
	else:
		production_label.text = "无生产"

	# 升级按钮
	upgrade_button.disabled = current_instance.level >= config.max_level
	upgrade_button.text = "升级 (Lv.%d)" % (current_instance.level + 1)


## 关闭
func _on_close() -> void:
	current_instance = null
	hide()


## 升级
func _on_upgrade() -> void:
	if current_instance:
		BuildingManager.upgrade_building(current_instance.id)
		_update_display()


## 拆除
func _on_demolish() -> void:
	if current_instance:
		BuildingManager.demolish_building(current_instance.id)
		current_instance = null
		hide()
