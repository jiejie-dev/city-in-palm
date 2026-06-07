@tool
extends McpTestSuite

const EVENT_SYSTEM_PATH := "res://scripts/core/event_system.gd"


class ListenerNode:
	extends Node

	var call_count := 0

	func on_event(_data = null) -> void:
		call_count += 1


func suite_name() -> String:
	return "event_system"


func test_publish_prunes_invalid_callbacks() -> void:
	var event_system: Node = _create_event_system()
	var listener := ListenerNode.new()

	event_system.call("subscribe", "demo_event", listener.on_event)
	listener.free()
	event_system.call("publish", "demo_event", {})

	var event_table: Dictionary = event_system.get("_event_table")
	var callbacks: Array = event_table.get("demo_event", [])

	assert_eq(callbacks.size(), 0, "发布事件时应移除已经失效的订阅回调")

	event_system.free()


func _create_event_system() -> Node:
	var event_system_script: Script = ResourceLoader.load(
		EVENT_SYSTEM_PATH,
		"",
		ResourceLoader.CACHE_MODE_IGNORE
	)
	return event_system_script.new()
