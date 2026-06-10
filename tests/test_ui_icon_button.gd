@tool
extends McpTestSuite

const ICON_BUTTON_SCENE := "res://resources/ui/components/ui_icon_button.tscn"
const CLOSE_BUTTON_SCENE := "res://resources/ui/components/ui_close_button.tscn"
const TOOL_BUTTON_SCENE := "res://resources/ui/components/ui_tool_button.tscn"


func suite_name() -> String:
	return "ui_icon_button"


func test_ui_tokens_define_unified_radii() -> void:
	assert_eq(UITokens.RADIUS_BUTTON, 8, "按钮圆角应为 8px")
	assert_eq(UITokens.RADIUS_PANEL, 12, "面板圆角应为 12px")
	assert_eq(UITokens.RADIUS_PILL, 20, "胶囊圆角应为 20px")
	assert_eq(UITokens.ICON_BUTTON_SIZE, 44, "图标按钮应为 44px 正方形")
	assert_eq(UITokens.CLOSE_BUTTON_HIT_SIZE, 40, "关闭按钮点击区应为 40px")


func test_icon_button_uses_circular_hover_highlight() -> void:
	var scene: PackedScene = load(ICON_BUTTON_SCENE)
	assert_true(scene != null, "图标按钮场景应存在")
	var button = scene.instantiate()
	assert_true(button != null, "图标按钮应可实例化")
	button.call("configure", "🛒", "本地市场")

	var icon_script := FileAccess.get_file_as_string("res://scripts/ui/ui_icon_button.gd")
	var normal: StyleBox = button.get_theme_stylebox("normal")
	var hover: StyleBox = button.get_theme_stylebox("hover")

	assert_true(icon_script.contains("render_disc_on"), "悬停高亮应绘制正圆而非圆角矩形")
	assert_true(icon_script.contains("HIGHLIGHT_HOVER"), "悬停高亮应使用浅色半透明圆形")
	assert_true(normal is StyleBoxEmpty, "背景高亮应由 draw_circle 绘制，不应使用 StyleBox 底色")
	assert_true(hover is StyleBoxEmpty, "悬停态不应再叠 StyleBox 底色")
	assert_eq(button.custom_minimum_size.x, button.custom_minimum_size.y, "图标按钮应为正方形")
	assert_eq(button.custom_minimum_size.x, UITokens.ICON_BUTTON_SIZE, "默认尺寸应为 44px")
	assert_eq(button.alignment, HORIZONTAL_ALIGNMENT_CENTER, "图标应水平居中")
	var glyph := button.get_node_or_null("IconGlyph") as Label
	assert_true(glyph != null, "图标应通过 IconGlyph 子节点渲染")
	assert_eq(glyph.text, "🛒", "IconGlyph 应显示配置图标")
	assert_true(icon_script.contains("IconTexture"), "图标按钮应支持矢量纹理子节点")
	button.queue_free()


func test_icon_button_renders_texture_when_configured() -> void:
	assert_true(
		FileAccess.file_exists("res://assets/ui/icons/tools/market.svg"),
		"市场图标资产应存在"
	)
	var scene: PackedScene = load(ICON_BUTTON_SCENE)
	var button = scene.instantiate()
	var texture: Texture2D = UIIconRegistry.get_hud_action_icon("market")
	assert_true(texture != null, "市场图标应可被 Godot 导入为纹理")
	button.call("configure_texture", texture, "本地市场")
	var texture_rect := button.get_node_or_null("IconTexture") as TextureRect
	assert_true(texture_rect != null, "应创建 IconTexture 节点")
	assert_true(texture_rect.visible, "配置纹理后应显示 IconTexture")
	button.queue_free()


func test_close_button_uses_close_variant_without_red_disc() -> void:
	var scene: PackedScene = load(CLOSE_BUTTON_SCENE)
	assert_true(scene != null, "关闭按钮场景应存在")
	var button = scene.instantiate()
	button.call("configure_as_close")
	assert_eq(button.text, "✕", "关闭按钮应显示 ✕")
	assert_eq(button.get("button_variant"), 3, "关闭按钮应为 CLOSE 变体")
	assert_eq(
		button.custom_minimum_size.x,
		UITokens.CLOSE_BUTTON_HIT_SIZE,
		"关闭按钮应使用统一 40px 点击区"
	)
	var glyph := button.get_node_or_null("IconGlyph") as Label
	assert_true(glyph != null, "关闭按钮应通过 IconGlyph 渲染图标")
	assert_eq(glyph.text, "✕", "IconGlyph 应显示 ✕")
	assert_eq(
		glyph.get_theme_font_size("font_size"),
		UITokens.CLOSE_BUTTON_ICON_SIZE,
		"关闭图标字号应统一"
	)

	var icon_script := FileAccess.get_file_as_string("res://scripts/ui/ui_icon_button.gd")
	assert_true(icon_script.contains("ButtonVariant.CLOSE"), "关闭按钮应使用 CLOSE 变体")
	assert_false(
		icon_script.contains("ButtonVariant.CLOSE:\n\t\t\tif is_pressed():\n\t\t\t\treturn UIColorPalette.get_danger_red"),
		"关闭按钮不应使用红色圆形底"
	)
	button.queue_free()


func test_ui_close_button_scene_is_shared_component() -> void:
	var building_info_scene: PackedScene = load("res://scenes/ui/building_info_panel.tscn")
	var tech_tree_scene: PackedScene = load("res://scenes/ui/tech_tree_panel.tscn")
	var building_info := building_info_scene.instantiate()
	var tech_tree := tech_tree_scene.instantiate()
	var building_close := building_info.get_node_or_null(
		"MarginContainer/VBoxContainer/Header/CloseButton"
	)
	var tech_close := tech_tree.get_node_or_null(
		"ModalPanel/MarginContainer/VBoxContainer/Header/CloseButton"
	)

	assert_true(building_close != null, "建筑详情面板应有关闭按钮")
	assert_true(tech_close != null, "科技树面板应有关闭按钮")
	assert_true(building_close.has_method("configure_as_close"), "关闭按钮应复用 UICloseButton")
	assert_eq(
		building_close.custom_minimum_size,
		tech_close.custom_minimum_size,
		"各面板关闭按钮尺寸应一致"
	)

	building_info.free()
	tech_tree.free()


func test_tool_button_uses_category_icon_and_tooltip() -> void:
	var scene: PackedScene = load(TOOL_BUTTON_SCENE)
	assert_true(scene != null, "分类按钮场景应存在")
	var button = scene.instantiate()
	assert_true(button.has_method("setup"), "应为 UIToolButton")
	button.call("setup", null, "住宅", Constants.BuildingCategory.RESIDENTIAL)
	assert_true(UIIconRegistry.has_category_icon(Constants.BuildingCategory.RESIDENTIAL), "住宅分类应有矢量图标")
	var texture_rect := button.get_node_or_null("IconTexture") as TextureRect
	assert_true(texture_rect != null and texture_rect.visible, "分类按钮应显示矢量图标")
	assert_eq(button.tooltip_text, "住宅", "分类按钮应用 tooltip 替代文字标签")
	button.call("set_selected", true)
	assert_eq(button.get("button_variant"), 2, "选中态应使用 selected 变体")
	button.queue_free()


func test_hud_uses_icon_buttons_for_toolbar_and_actions() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	assert_true(hud_script.contains("_setup_action_icon_buttons"), "HUD 应集中配置顶栏与工具图标")
	var hud_scene: PackedScene = load("res://scenes/ui/hud.tscn")
	var hud := hud_scene.instantiate()
	var button_paths := {
		"MarketButton": "TopBar/MarginContainer/HBoxContainer/MarketButton",
		"TechButton": "TopBar/MarginContainer/HBoxContainer/TechButton",
		"MilestoneButton": "TopBar/MarginContainer/HBoxContainer/MilestoneButton",
		"BulldozerToolButton": "BottomBar/ToolbarGlass/MarginContainer/ToolbarRow/BulldozerToolButton",
		"MenuButton": "BottomBar/ToolbarGlass/MarginContainer/ToolbarRow/MenuButton",
	}
	for node_name in button_paths:
		var button := hud.get_node_or_null(button_paths[node_name])
		assert_true(button != null, "%s 应存在" % node_name)
		assert_true(button.has_method("configure"), "%s 应为 UIIconButton" % node_name)
	hud.free()
