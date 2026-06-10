class_name UIInfoListRow
extends PanelContainer
## 纯信息列表行：里程碑等纵向卡片

enum RowState { PENDING, CURRENT, COMPLETED }

@onready var _title_label: Label = %TitleLabel
@onready var _detail_label: Label = %DetailLabel
@onready var _footer_label: Label = %FooterLabel


func _ready() -> void:
	UIPanelStyles.apply_list_row_style(self)


func setup(
	title: String,
	detail: String,
	footer: String = "",
	state: RowState = RowState.PENDING
) -> void:
	var prefix := _prefix_for_state(state)
	if _title_label:
		_title_label.text = "%s %s" % [prefix, title]
		_title_label.add_theme_color_override("font_color", _title_color_for_state(state))
	if _detail_label:
		_detail_label.text = detail
		_detail_label.visible = detail != ""
	if _footer_label:
		_footer_label.text = footer
		_footer_label.visible = footer != ""


func _prefix_for_state(state: RowState) -> String:
	match state:
		RowState.COMPLETED:
			return "✓"
		RowState.CURRENT:
			return "●"
		_:
			return "○"


func _title_color_for_state(state: RowState) -> Color:
	match state:
		RowState.COMPLETED:
			return UIColorPalette.get_primary_green()
		RowState.CURRENT:
			return UIColorPalette.get_primary_blue()
		_:
			return UIColorPalette.get_text_primary()
