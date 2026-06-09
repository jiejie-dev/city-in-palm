extends PanelContainer
## 本地市场面板

var close_button: Button = null
var market_list: VBoxContainer = null
var auto_trade_toggle: CheckButton = null
var summary_label: Label = null


func _ready() -> void:
	_bind_nodes()
	if close_button and not close_button.pressed.is_connected(_on_close_pressed):
		close_button.pressed.connect(_on_close_pressed)
	if auto_trade_toggle and not auto_trade_toggle.toggled.is_connected(_on_auto_trade_toggled):
		auto_trade_toggle.toggled.connect(_on_auto_trade_toggled)

	EventSystem.subscribe(GameEvents.MARKET_UPDATE, _on_market_updated)
	EventSystem.subscribe(GameEvents.RESOURCE_CHANGED, _on_market_updated)
	EventSystem.subscribe(GameEvents.GAME_STARTED, _on_market_updated)
	EventSystem.subscribe(GameEvents.GAME_LOADED, _on_market_updated)
	_refresh_display()


func _exit_tree() -> void:
	EventSystem.unsubscribe(GameEvents.MARKET_UPDATE, _on_market_updated)
	EventSystem.unsubscribe(GameEvents.RESOURCE_CHANGED, _on_market_updated)
	EventSystem.unsubscribe(GameEvents.GAME_STARTED, _on_market_updated)
	EventSystem.unsubscribe(GameEvents.GAME_LOADED, _on_market_updated)


func open_panel() -> void:
	_bind_nodes()
	visible = true
	_refresh_display()


func _bind_nodes() -> void:
	if not close_button:
		close_button = get_node_or_null("MarginContainer/VBoxContainer/Header/CloseButton") as Button
	if not market_list:
		market_list = get_node_or_null("MarginContainer/VBoxContainer/Content/MarketScroll/MarketList") as VBoxContainer
	if not auto_trade_toggle:
		auto_trade_toggle = get_node_or_null("MarginContainer/VBoxContainer/Controls/AutoTradeToggle") as CheckButton
	if not summary_label:
		summary_label = get_node_or_null("MarginContainer/VBoxContainer/Controls/SummaryLabel") as Label


func _refresh_display() -> void:
	_bind_nodes()
	if not market_list:
		return

	for child in market_list.get_children():
		market_list.remove_child(child)
		child.queue_free()

	if auto_trade_toggle:
		auto_trade_toggle.button_pressed = MarketManager.auto_trade_enabled

	var snapshot := MarketManager.get_market_snapshot()
	if summary_label:
		summary_label.text = "市场情绪 %.0f%% | 金币 %d" % [
			float(snapshot.get("sentiment", 1.0)) * 100.0,
			ResourceManager.get_resource_amount(ResourceData.Ids.GOLD),
		]

	for item in snapshot.get("items", []):
		if not item is Dictionary:
			continue
		if str(item.get("display_name", "")).is_empty():
			continue
		market_list.add_child(_create_market_row(item))


func _create_market_row(item: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var title := Label.new()
	title.text = "%s · 现价 %.1f（基准 %.1f）" % [
		item.get("display_name", ""),
		float(item.get("price", 0.0)),
		float(item.get("base_price", 0.0)),
	]
	info.add_child(title)

	var detail := Label.new()
	detail.text = "库存 %d/%d | 需求 %.1f | 供给 %.1f" % [
		int(item.get("stock", 0)),
		int(item.get("max_stock", 0)),
		float(item.get("demand", 0.0)),
		float(item.get("supply", 0.0)),
	]
	detail.modulate = Color(1.0, 1.0, 1.0, 0.75)
	info.add_child(detail)
	row.add_child(info)

	var resource_id := str(item.get("resource_id", ""))
	var buy_button := Button.new()
	buy_button.text = "买10"
	buy_button.pressed.connect(_on_trade_pressed.bind(resource_id, 10, true))
	row.add_child(buy_button)

	var sell_button := Button.new()
	sell_button.text = "卖10"
	sell_button.pressed.connect(_on_trade_pressed.bind(resource_id, 10, false))
	row.add_child(sell_button)

	return row


func _on_trade_pressed(resource_id: String, amount: int, is_buy: bool) -> void:
	if is_buy:
		MarketManager.buy_from_market(resource_id, amount)
	else:
		MarketManager.sell_to_market(resource_id, amount)
	_refresh_display()


func _on_auto_trade_toggled(enabled: bool) -> void:
	MarketManager.auto_trade_enabled = enabled


func _on_market_updated(_data = null) -> void:
	if visible:
		_refresh_display()


func _on_close_pressed() -> void:
	hide()
