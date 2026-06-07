extends CanvasLayer
## 游戏内HUD界面

@onready var resource_bar: HBoxContainer = %ResourceBar
@onready var build_button: Button = %BuildButton
@onready var time_label: Label = %TimeLabel
@onready var speed_button: Button = %SpeedButton
@onready var notification_panel: VBoxContainer = %NotificationPanel

var current_speed_index: int = 0
var speed_options: Array[float] = [0.5, 1.0, 2.0, 3.0]


func _ready() -> void:
	build_button.pressed.connect(_on_build_pressed)
	speed_button.pressed.connect(_on_speed_pressed)

	# 订阅资源变更事件
	EventSystem.subscribe(GameEvents.RESOURCE_CHANGED, _on_resource_changed)

	# 初始化显示
	_update_resource_display()
	_update_time_display()


func _process(_delta: float) -> void:
	_update_time_display()


## 更新资源显示
func _update_resource_display() -> void:
	# 清除现有显示
	for child in resource_bar.get_children():
		child.queue_free()

	# 显示主要资源
	var main_resources := [
		ResourceManager.get_resource_amount(ResourceData.Ids.GOLD),
		ResourceManager.get_resource_amount(ResourceData.Ids.WOOD),
		ResourceManager.get_resource_amount(ResourceData.Ids.STONE),
		ResourceManager.get_resource_amount(ResourceData.Ids.FOOD),
		ResourceManager.get_resource_amount(ResourceData.Ids.ENERGY)
	]

	var resource_names := ["金币", "木材", "石材", "食物", "能量"]

	# 人口显示
	var pop_hbox := HBoxContainer.new()
	pop_hbox.add_theme_constant_override("separation", 5)
	var pop_name := Label.new()
	pop_name.text = "人口:"
	pop_name.add_theme_font_size_override("font_size", 16)
	pop_hbox.add_child(pop_name)
	var pop_value := Label.new()
	pop_value.text = "%d/%d" % [GameManager.population, GameManager.max_population]
	pop_value.add_theme_font_size_override("font_size", 16)
	pop_hbox.add_child(pop_value)
	resource_bar.add_child(pop_hbox)

	for i in range(resource_names.size()):
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 5)

		var name_label := Label.new()
		name_label.text = resource_names[i] + ":"
		name_label.add_theme_font_size_override("font_size", 16)
		hbox.add_child(name_label)

		var value_label := Label.new()
		value_label.text = str(main_resources[i])
		value_label.add_theme_font_size_override("font_size", 16)
		hbox.add_child(value_label)

		resource_bar.add_child(hbox)


## 更新时间显示
func _update_time_display() -> void:
	var game_time := GameManager.game_time
	var hours := fmod(game_time / 60.0, 24.0)
	var minutes := fmod(game_time, 60.0)
	time_label.text = "%02d:%02d" % [int(hours), int(minutes)]

	# 显示游戏速度
	speed_button.text = "x%.1f" % GameManager.time_scale


## 资源变更回调
func _on_resource_changed(_data) -> void:
	_update_resource_display()


## 打开建造面板
func _on_build_pressed() -> void:
	var build_panel := get_node_or_null("../BuildPanel")
	if build_panel:
		build_panel.visible = not build_panel.visible


## 切换游戏速度
func _on_speed_pressed() -> void:
	current_speed_index = (current_speed_index + 1) % speed_options.size()
	GameManager.set_time_scale(speed_options[current_speed_index])


## 显示通知
func show_notification(text: String, duration: float = 3.0) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	notification_panel.add_child(label)

	# 自动移除
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(label):
		label.queue_free()
