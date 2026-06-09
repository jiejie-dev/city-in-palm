extends Node
## 科技配置数据库

var _technologies: Dictionary = {}  # id -> TechnologyData


func _ready() -> void:
	_load_technologies()


func _load_technologies() -> void:
	var dir_path := "res://resources/technologies/"
	if not DirAccess.dir_exists_absolute(dir_path):
		push_warning("[TechDatabase] Technologies directory not found: %s" % dir_path)
		return

	var dir := DirAccess.open(dir_path)
	if not dir:
		return

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.ends_with(".tres") or file_name.ends_with(".res"):
			var resource = load(dir_path + file_name)
			if resource is TechnologyData:
				var tech: TechnologyData = resource
				if tech.id != "":
					_technologies[tech.id] = tech
		file_name = dir.get_next()
	dir.list_dir_end()

	print("[TechDatabase] Loaded %d technologies" % _technologies.size())


static func get_technology(id: String) -> TechnologyData:
	var instance := _get_instance()
	if instance and instance._technologies.has(id):
		return instance._technologies[id]
	return null


static func get_all_technologies() -> Array:
	var instance := _get_instance()
	if not instance:
		return []
	return instance._technologies.values()


static func get_technologies_by_category(category: TechnologyData.TechCategory) -> Array:
	var result: Array = []
	for tech in get_all_technologies():
		if tech.category == category:
			result.append(tech)
	result.sort_custom(func(a: TechnologyData, b: TechnologyData) -> bool:
		return a.research_cost < b.research_cost
	)
	return result


static func _get_instance() -> Node:
	if Engine.get_main_loop() and Engine.get_main_loop().root.has_node("TechDatabase"):
		return Engine.get_main_loop().root.get_node("TechDatabase")
	return null
