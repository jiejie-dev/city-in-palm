@tool
extends McpTestSuite

const ICON_BUTTON_SCENE := "res://resources/ui/components/ui_icon_button.tscn"
const TOOL_BUTTON_SCENE := "res://resources/ui/components/ui_tool_button.tscn"


func suite_name() -> String:
	return "ui_icon_button"


func test_ui_tokens_define_unified_radii() -> void:
	assert_eq(UITokens.RADIUS_BUTTON, 8, "按钮圆角应为 8px")
	assert_eq(UITokens.RADIUS_PANEL, 12, "面板圆角应为 12px")
	assert_eq(UITokens.RADIUS_PILL, 20, "胶囊圆角应为 20px")
	assert_eq(UITokens.ICON_BUTTON_SIZE, 44, "图标按钮应为 44px 正方形")


func test_icon_button_is_square_with_button_radius() -> void:
	var scene: PackedScene = load(ICON_BUTTON_SCENE)
	assert_true(scene != null, "图标按钮场景应存在")
	var button = scene.instantiate()
	assert_true(button != null, "图标按钮应可实例化")
	assert_true(button.has_method("configure"), "应为 UIIconButton")
	button.call("configure", "🛒", "本地市场")
	var normal: StyleBoxFlat = button.get_theme_stylebox("normal") as StyleBoxFlat
	assert_true(normal != null, "图标按钮应有 normal 样式")
	assert_eq(normal.corner_radius_top_left, UITokens.RADIUS_BUTTON, "图标按钮圆角应统一为 8px")
	assert_eq(button.custom_minimum_size.x, button.custom_minimum_size.y, "图标按钮应为正方形")
	assert_eq(button.custom_minimum_size.x, UITokens.ICON_BUTTON_SIZE, "默认尺寸应为 44px")
	button.queue_free()


func test_close_button_uses_danger_variant() -> void:
	var scene: PackedScene = load(ICON_BUTTON_SCENE)
	assert_true(scene != null, "图标按钮场景应存在")
	var button = scene.instantiate()
	assert_true(button.has_method("configure_as_close"), "应支持 configure_as_close")
	button.call("configure_as_close")
	assert_eq(button.text, "✕", "关闭按钮应显示 ✕")
	assert_eq(button.get("button_variant"), 1, "关闭按钮应为 danger 变体")
	var normal: StyleBoxFlat = button.get_theme_stylebox("normal") as StyleBoxFlat
	assert_true(normal != null, "关闭按钮应有样式")
	assert_true(normal.bg_color.r > 0.8, "关闭按钮应为红色底")
	button.queue_free()


func test_tool_button_uses_category_icon_and_tooltip() -> void:
	var scene: PackedScene = load(TOOL_BUTTON_SCENE)
	assert_true(scene != null, "分类按钮场景应存在")
	var button = scene.instantiate()
	assert_true(button.has_method("setup"), "应为 UIToolButton")
	button.call("setup", null, "住宅", Constants.BuildingCategory.RESIDENTIAL)
	assert_eq(button.text, "🏠", "分类按钮应显示分类图标")
	assert_eq(button.tooltip_text, "住宅", "分类按钮应用 tooltip 替代文字标签")
	button.call("set_selected", true)
	assert_eq(button.get("button_variant"), 2, "选中态应使用 selected 变体")
	button.queue_free()


func test_hud_uses_icon_buttons_for_toolbar_and_actions() -> void:
	var hud_scene: PackedScene = load("res://scenes/ui/hud.tscn")
	var hud := hud_scene.instantiate()
	for node_name in ["MarketButton", "TechButton", "MilestoneButton", "BulldozerToolButton", "MenuButton"]:
		var button := hud.get_node_or_null("TopBar/MarginContainer/HBoxContainer/%s" % node_name)
		if button == null:
			button = hud.get_node_or_null("BottomBar/%s" % node_name)
		assert_true(button != null, "%s 应存在" % node_name)
		assert_true(button.has_method("configure"), "%s 应为 UIIconButton" % node_name)
	hud.free()
