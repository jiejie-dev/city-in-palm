@tool
extends McpTestSuite

const BUILDING_OBJECT_PATH := "res://scripts/building/building_object.gd"
const BuildingInstanceScript = preload("res://scripts/building/building_instance.gd")


func suite_name() -> String:
	return "building_object_visuals"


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
