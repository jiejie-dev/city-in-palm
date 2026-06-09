class_name UICloseButton
extends UIIconButton
## 面板 / Banner 统一关闭按钮：仅 ✕ 图标 + 浅色圆形悬停高亮


func _ready() -> void:
	configure_as_close()
	super._ready()
