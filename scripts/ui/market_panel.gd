extends UIModalFrame
## 本地市场面板

const ACTION_LIST_ROW_SCENE := preload("res://resources/ui/components/ui_action_list_row.tscn")

var close_button: Button = null
var market_list: VBoxContainer = null
var auto_trade_toggle: CheckButton = null
var summary_label: Label = null


func _ready() -> void:
	super._ready()
	_bind_nodes()
	set_modal_title("本地市场")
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
	open_modal()
	_refresh_display()


const _MODAL_CONTENT_ROOT := "ModalPanel/MarginContainer/VBoxContainer"


func _bind_nodes() -> void:
	if not close_button:
		close_button = get_node_or_null("%CloseButton") as Button
	if not market_list:
		market_list = get_node_or_null(
			"%s/Content/MarketScroll/MarketList" % _MODAL_CONTENT_ROOT
		) as VBoxContainer
	if not auto_trade_toggle:
		auto_trade_toggle = get_node_or_null("%s/Controls/AutoTradeToggle" % _MODAL_CONTENT_ROOT) as CheckButton
	if not summary_label:
		summary_label = get_node_or_null("%s/Controls/SummaryLabel" % _MODAL_CONTENT_ROOT) as Label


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
	var resource_id := str(item.get("resource_id", ""))
	var row: UIActionListRow = ACTION_LIST_ROW_SCENE.instantiate()
	row.setup_content(
		"%s · 现价 %.1f（基准 %.1f）" % [
			item.get("display_name", ""),
			float(item.get("price", 0.0)),
			float(item.get("base_price", 0.0)),
		],
		"库存 %d/%d | 需求 %.1f | 供给 %.1f" % [
			int(item.get("stock", 0)),
			int(item.get("max_stock", 0)),
			float(item.get("demand", 0.0)),
			float(item.get("supply", 0.0)),
		],
		"",
		UIColorPalette.get_text_secondary(),
		UIIconRegistry.get_resource_icon(resource_id)
	)
	row.add_action("buy", "买10", UIActionListRow.ActionVariant.SECONDARY)
	row.add_action("sell", "卖10", UIActionListRow.ActionVariant.SECONDARY)
	row.action_pressed.connect(_on_market_row_action.bind(resource_id))
	return row


func _on_market_row_action(resource_id: String, action_id: String) -> void:
	match action_id:
		"buy":
			MarketManager.buy_from_market(resource_id, 10)
		"sell":
			MarketManager.sell_to_market(resource_id, 10)
	_refresh_display()


func _on_auto_trade_toggled(enabled: bool) -> void:
	MarketManager.auto_trade_enabled = enabled


func _on_market_updated(_data = null) -> void:
	if visible:
		_refresh_display()


func _on_close_pressed() -> void:
	close_modal()
