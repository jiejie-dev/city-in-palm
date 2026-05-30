extends Node
## 事件系统 - 全局事件管理

# 事件表：事件名 -> 回调列表
var _event_table: Dictionary = {}


## 订阅事件
func subscribe(event_name: String, callback: Callable) -> void:
	if not _event_table.has(event_name):
		_event_table[event_name] = []

	if not _event_table[event_name].has(callback):
		_event_table[event_name].append(callback)


## 取消订阅事件
func unsubscribe(event_name: String, callback: Callable) -> void:
	if _event_table.has(event_name):
		_event_table[event_name].erase(callback)


## 发布事件
func publish(event_name: String, data = null) -> void:
	if _event_table.has(event_name):
		# 使用副本避免迭代中修改
		var handlers: Array = _event_table[event_name].duplicate()
		for callback: Callable in handlers:
			if callback.is_valid():
				if data != null:
					callback.call(data)
				else:
					callback.call()
			else:
				push_warning("EventSystem: Invalid callback for event '%s'" % event_name)


## 清除所有事件
func clear_all() -> void:
	_event_table.clear()


## 清除指定事件的所有订阅
func clear_event(event_name: String) -> void:
	_event_table.erase(event_name)
