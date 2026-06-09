extends SceneTree
## Headless CLI test runner (no editor required).
## godot --headless --path . --script res://tools/run_test_suite.gd -- --suite ui_theme

var _host: Node


func _initialize() -> void:
	_host = Node.new()
	_host.name = "TestHost"
	root.add_child(_host)
	call_deferred("_run")


func _run() -> void:
	var suite_filter := _arg_value("--suite")
	var test_filter := _arg_value("--test")
	var passed := 0
	var failed := 0
	var failures: Array[String] = []

	for suite in _discover_suites():
		if not suite_filter.is_empty() and suite.suite_name() != suite_filter:
			continue
		for method_name in _get_test_methods(suite):
			if not test_filter.is_empty() and method_name.find(test_filter) == -1:
				continue
			suite._reset()
			suite.setup()
			suite.call(method_name)
			suite.teardown()
			if suite._skipped:
				continue
			if suite._failed or suite._assertion_count == 0:
				failed += 1
				failures.append("%s.%s: %s" % [suite.suite_name(), method_name, suite._message])
			else:
				passed += 1

	var total := passed + failed
	print("TEST_SUMMARY passed=%d failed=%d total=%d" % [passed, failed, total])
	for line in failures:
		print("FAIL ", line)
	quit(1 if failed > 0 else 0)


func _arg_value(flag: String) -> String:
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		if args[i] == flag and i + 1 < args.size():
			return args[i + 1]
	return ""


func _discover_suites() -> Array:
	var suites: Array = []
	var dir := DirAccess.open("res://tests")
	if dir == null:
		return suites
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while not file_name.is_empty():
		if file_name.begins_with("test_") and file_name.ends_with(".gd"):
			var script: Script = load("res://tests/" + file_name)
			if script and script.can_instantiate():
				var instance = script.new()
				if instance is McpTestSuite:
					suites.append(instance)
		file_name = dir.get_next()
	suites.sort_custom(func(a, b) -> bool:
		return a.suite_name() < b.suite_name()
	)
	return suites


func _get_test_methods(obj: Object) -> Array[String]:
	var methods: Array[String] = []
	for m in obj.get_method_list():
		var name: String = m.get("name", "")
		if name.begins_with("test_"):
			methods.append(name)
	methods.sort()
	return methods
