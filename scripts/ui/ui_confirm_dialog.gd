class_name UIConfirmDialog
extends RefCounted
## 确认对话框入口：统一使用 UIConfirmModal（与系统菜单同类毛玻璃模态）

const MODAL_SCENE := preload("res://resources/ui/components/ui_confirm_modal.tscn")


static func create(parent: Node, node_name: String = "ConfirmModal") -> UIConfirmModal:
	var modal: UIConfirmModal = MODAL_SCENE.instantiate()
	modal.name = node_name
	parent.add_child(modal)
	return modal
