@tool
extends McpTestSuite

const FACTORY_PATH := "res://scripts/visual/building_visual_factory.gd"
const DETACHED_VILLA_CONFIG_PATH := "res://resources/buildings/detached_villa.tres"


func suite_name() -> String:
	return "building_visual_factory"


func test_fit_model_uses_maxf_for_sub_unit_bounds() -> void:
	var factory_script := FileAccess.get_file_as_string(FACTORY_PATH)
	assert_false(
		factory_script.contains("maxi(bounds.size"),
		"GLB 边界小于 1 米时必须使用 maxf，否则 maxi 会截断为 0 导致缩放爆炸"
	)
	assert_true(
		factory_script.contains("maxf(bounds.size"),
		"建筑缩放应使用 maxf 比较浮点边界尺寸"
	)


func test_detached_villa_glb_scale_stays_within_reasonable_bounds() -> void:
	var config: BuildingData = load(DETACHED_VILLA_CONFIG_PATH)
	assert_true(config != null, "应能加载 detached_villa 建筑配置")

	var node: Node3D = BuildingVisualFactory.create_building_node(config, Vector2i(50, 50))
	assert_true(node != null, "应能从 GLB 创建独栋别墅预览节点")

	var base_scale: Vector3 = node.get_meta("visual_base_scale", Vector3.ONE)
	assert_true(base_scale.x < 100.0, "水平缩放不应超过 100，当前为 %s" % base_scale.x)
	assert_true(base_scale.y < 100.0, "垂直缩放不应超过 100，当前为 %s" % base_scale.y)
	assert_true(base_scale.x > 0.5, "水平缩放不应过小，当前为 %s" % base_scale.x)

	node.free()
