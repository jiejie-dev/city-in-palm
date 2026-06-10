@tool
extends McpTestSuite

const RESOURCE_ICON_IDS := [
	"gold",
	"wood",
	"stone",
	"iron_ore",
	"food",
	"water",
	"energy",
	"coal",
	"population",
]

const TOOL_ICON_IDS := [
	"road",
	"transportation",
	"residential",
	"commercial",
	"industrial",
	"agriculture",
	"healthcare",
	"education",
	"civic",
	"water",
	"power",
	"logistics",
	"parks",
	"special",
	"market",
	"tech",
	"milestone",
	"bulldozer",
	"menu",
]


func suite_name() -> String:
	return "ui_icon_registry"


func test_resource_svg_icons_exist() -> void:
	for icon_id in RESOURCE_ICON_IDS:
		var path := "res://assets/ui/icons/resources/%s.svg" % icon_id
		assert_true(FileAccess.file_exists(path), "缺少资源图标：%s" % icon_id)


func test_tool_svg_icons_exist() -> void:
	for icon_id in TOOL_ICON_IDS:
		var path := "res://assets/ui/icons/tools/%s.svg" % icon_id
		assert_true(FileAccess.file_exists(path), "缺少工具图标：%s" % icon_id)


func test_icon_registry_exposes_texture_lookup() -> void:
	var registry_script := FileAccess.get_file_as_string("res://scripts/ui/ui_icon_registry.gd")
	assert_true(registry_script.contains("get_resource_icon"), "UIIconRegistry 应提供纹理查询")
	assert_true(registry_script.contains("get_resource_display"), "UIIconRegistry 应提供纹理+emoji 回退")


func test_hud_prefers_resource_icons() -> void:
	var hud_script := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	assert_true(hud_script.contains("get_resource_display"), "HUD 应优先使用资源矢量图标")
	assert_true(hud_script.contains("get_population_display"), "HUD 人口 Chip 应优先使用矢量图标")


func test_market_row_uses_resource_icon() -> void:
	var market_script := FileAccess.get_file_as_string("res://scripts/ui/market_panel.gd")
	assert_true(market_script.contains("get_resource_icon"), "市场列表行应显示资源图标")
	assert_false(market_script.contains("get_resource_glyph"), "市场列表行不应再内联 emoji 前缀")


func test_hud_action_and_category_icons_are_registered() -> void:
	var registry_script := FileAccess.get_file_as_string("res://scripts/ui/ui_icon_registry.gd")
	assert_true(registry_script.contains("get_hud_action_icon"), "应提供 HUD 顶栏图标查询")
	assert_true(registry_script.contains("get_category_icon"), "应提供建造分类图标查询")
	assert_true(UIIconRegistry.has_hud_action_icon("market"), "市场按钮图标应存在")
	assert_true(UIIconRegistry.has_category_icon(Constants.BuildingCategory.RESIDENTIAL), "住宅分类图标应存在")
