@tool
extends McpTestSuite

const BUILDING_OBJECT_PATH := "res://scripts/building/building_object.gd"
const BuildingInstanceScript = preload("res://scripts/building/building_instance.gd")


func suite_name() -> String:
	return "building_object_visuals"


func test_paused_production_with_missing_inputs_creates_status_marker() -> void:
	var building_object_script: Script = ResourceLoader.load(
		BUILDING_OBJECT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var root := Node3D.new()
	var building_object = building_object_script.new()
	root.add_child(building_object)

	var instance: BuildingInstance = BuildingInstanceScript.create("house", Vector2i.ZERO)
	building_object.instance = instance

	assert_true(
		building_object.has_method("_on_production_status_changed"),
		"建筑对象需要响应生产状态变化事件"
	)
	if not building_object.has_method("_on_production_status_changed"):
		root.free()
		return

	building_object.call(
		"_on_production_status_changed",
		{
			"building_id": instance.id,
			"status": "paused",
			"missing_inputs": {"water": {"missing": 4}}
		}
	)

	assert_true(
		root.get_node_or_null("ProductionStatusMarker") != null,
		"生产暂停且缺少投入时建筑根节点应出现状态标记"
	)

	root.free()


func test_construction_completion_restores_opaque_material() -> void:
	var building_object_script: Script = ResourceLoader.load(
		BUILDING_OBJECT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.8, 0.7, 0.5, 0.5)
	mesh.material_override = material
	root.add_child(mesh)

	var building_object = building_object_script.new()
	root.add_child(building_object)

	var instance: BuildingInstance = BuildingInstanceScript.create("house", Vector2i.ZERO)
	building_object.instance = instance
	building_object.is_under_construction = true

	building_object.call("_on_building_completed", instance)

	assert_false(building_object.is_under_construction, "建造完成后组件应退出施工状态")
	assert_eq(material.albedo_color.a, 1.0, "建造完成后建筑材质应恢复不透明")
	assert_eq(
		material.transparency,
		BaseMaterial3D.TRANSPARENCY_DISABLED,
		"建造完成后材质应关闭 alpha 透明"
	)

	root.free()


func test_construction_completion_creates_temporary_highlight() -> void:
	var building_object_script: Script = ResourceLoader.load(
		BUILDING_OBJECT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.8, 0.7, 0.5, 0.5)
	mesh.material_override = material
	root.add_child(mesh)

	var building_object = building_object_script.new()
	root.add_child(building_object)

	var instance: BuildingInstance = BuildingInstanceScript.create("house", Vector2i.ZERO)
	building_object.instance = instance
	building_object.is_under_construction = true

	assert_true(building_object.has_method("_show_completion_highlight"), "建筑完成时需要可测试的高亮入口")
	if not building_object.has_method("_show_completion_highlight"):
		root.free()
		return

	building_object.call("_on_building_completed", instance)

	var highlight := root.get_node_or_null("CompletionHighlight")
	assert_true(highlight != null, "建造完成后建筑根节点应出现完成高亮")
	if highlight:
		assert_true(highlight.get_node_or_null("HighlightTile") != null, "完成高亮需要玩家可见的高亮块")
		var cleanup_timer := highlight.get_node_or_null("CleanupTimer") as Timer
		assert_true(cleanup_timer != null, "完成高亮应自动清理")
		if cleanup_timer:
			cleanup_timer.timeout.emit()
			assert_true(root.get_node_or_null("CompletionHighlight") == null, "计时结束后应移除完成高亮")

	root.free()


func test_construction_progress_updates_scale_and_alpha() -> void:
	var building_object_script: Script = ResourceLoader.load(
		BUILDING_OBJECT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.8, 0.7, 0.5, 0.35)
	mesh.material_override = material
	root.add_child(mesh)

	var building_object = building_object_script.new()
	root.add_child(building_object)

	var instance: BuildingInstance = BuildingInstanceScript.create("house", Vector2i.ZERO)
	instance.construction_progress = 0.5
	building_object.instance = instance
	building_object.is_under_construction = true

	assert_true(
		building_object.has_method("apply_construction_visual_progress"),
		"建筑对象需要可测试的施工进度视觉入口"
	)
	if not building_object.has_method("apply_construction_visual_progress"):
		root.free()
		return

	building_object.apply_construction_visual_progress()

	assert_eq(root.scale.y, 0.625, "50% 建造进度时建筑高度应处于 25%-100% 的中间")
	assert_true(
		is_equal_approx(material.albedo_color.a, 0.675),
		"50% 建造进度时透明度应处于 35%-100% 的中间"
	)
	assert_eq(material.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA, "施工中仍应使用 alpha 透明")

	root.free()


func test_construction_visual_syncs_from_instance_progress() -> void:
	var building_object_script: Script = ResourceLoader.load(
		BUILDING_OBJECT_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.8, 0.7, 0.5, 0.35)
	mesh.material_override = material
	root.add_child(mesh)

	var building_object = building_object_script.new()
	root.add_child(building_object)

	var instance: BuildingInstance = BuildingInstanceScript.create("house", Vector2i.ZERO)
	instance.is_under_construction = true
	instance.construction_progress = 0.25
	building_object.instance = instance
	building_object.is_under_construction = true

	assert_true(
		building_object.has_method("sync_construction_visual_from_instance"),
		"建筑对象需要从实例同步施工视觉的入口"
	)
	if not building_object.has_method("sync_construction_visual_from_instance"):
		root.free()
		return

	instance.construction_progress = 0.8
	building_object.call("sync_construction_visual_from_instance")

	assert_true(is_equal_approx(building_object.construction_progress, 0.8), "组件应记录最新实例进度")
	assert_true(is_equal_approx(root.scale.y, 0.85), "80% 进度时建筑高度应同步到视觉层")
	assert_true(is_equal_approx(material.albedo_color.a, 0.87), "80% 进度时透明度应同步到视觉层")

	root.free()
