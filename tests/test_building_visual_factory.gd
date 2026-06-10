@tool
extends McpTestSuite

const FACTORY_PATH := "res://scripts/visual/building_visual_factory.gd"
const ART_SPEC_PATH := "res://scripts/visual/building_art_spec.gd"
const STONE_COTTAGE_CONFIG_PATH := "res://resources/buildings/stone_cottage.tres"
const COAL_MINE_CONFIG_PATH := "res://resources/buildings/coal_mine.tres"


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


func test_factory_creates_footprint_pad() -> void:
	var factory_script := FileAccess.get_file_as_string(FACTORY_PATH)
	assert_true(
		factory_script.contains("FootprintPad"),
		"应创建程序化 footprint 地台节点 FootprintPad"
	)
	assert_true(
		factory_script.contains("_fit_model_body_to_footprint"),
		"主体缩放应与地台分离"
	)


func test_art_spec_exposes_pad_and_body_footprint() -> void:
	var art_spec_script := FileAccess.get_file_as_string(ART_SPEC_PATH)
	assert_true(art_spec_script.contains("get_full_footprint_extent"))
	assert_true(art_spec_script.contains("FOOTPRINT_PAD_HEIGHT"))
	assert_eq(BuildingArtSpec.FOOTPRINT_PAD_HEIGHT, UrbanWalkwaySpec.PLATFORM_THICKNESS)

	var coal_mine: BuildingData = load(COAL_MINE_CONFIG_PATH)
	assert_true(coal_mine != null, "应能加载 coal_mine 配置")

	var full_extent: float = BuildingArtSpec.get_full_footprint_extent(coal_mine)
	var body_extent: float = BuildingArtSpec.get_footprint_extent(coal_mine)
	assert_eq(full_extent, 20.0, "2×2 地台应为 20m")
	assert_true(body_extent < full_extent, "主体填充应小于完整地台")
	assert_eq(body_extent, 15.2, "2×2 主体目标边长应为 15.2m")


func test_stone_cottage_glb_scale_stays_within_reasonable_bounds() -> void:
	var config: BuildingData = load(STONE_COTTAGE_CONFIG_PATH)
	assert_true(config != null, "应能加载 stone_cottage 建筑配置")

	var model_path := "res://assets/models/generated/hy3d/stone_cottage_1456269919448195072/stone_cottage_02.glb"
	if not ResourceLoader.exists(model_path):
		skip("stone_cottage GLB 尚未导入，跳过运行时缩放测试")
		return

	var pivot: Node3D = BuildingVisualFactory.create_building_node(config, Vector2i(50, 50))
	if pivot == null:
		skip("编辑器 @tool 测试环境无法实例化 GLB，跳过运行时缩放测试")
		return

	var pad := pivot.get_node_or_null("FootprintPad")
	assert_true(pad is MeshInstance3D, "应包含 FootprintPad 地台")

	var pad_mesh := (pad as MeshInstance3D).mesh as BoxMesh
	assert_true(pad_mesh != null, "地台应为 BoxMesh")
	assert_eq(pad_mesh.size.x, 10.0, "1×1 地台宽度应为 10m")
	assert_eq(pad_mesh.size.y, UrbanWalkwaySpec.PLATFORM_THICKNESS, "地台厚度应与道路一致")

	var body: Node = null
	for child in pivot.get_children():
		if child is MeshInstance3D and child.name != "FootprintPad":
			body = child
			break
	assert_true(body is Node3D, "地台之外应有主体 GLB 节点")

	var base_scale: Vector3 = (body as Node3D).get_meta("visual_base_scale", Vector3.ONE)
	assert_true(base_scale.x < 100.0, "水平缩放不应超过 100，当前为 %s" % base_scale.x)
	assert_true(base_scale.y < 100.0, "垂直缩放不应超过 100，当前为 %s" % base_scale.y)
	assert_true(base_scale.x > 0.5, "水平缩放不应过小，当前为 %s" % base_scale.x)

	pivot.free()
