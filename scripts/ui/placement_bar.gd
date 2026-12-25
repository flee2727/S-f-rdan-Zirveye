class_name PlacementBar
extends Control
## Yerleştirme modu alt çubuğu: onayla, döndür, iptal.

signal confirm_pressed
signal rotate_pressed
signal cancel_pressed

var title: Label
var hint: Label
var confirm_button: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build()

func _build() -> void:
	var wrap := VBoxContainer.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.offset_bottom = -110.0
	wrap.alignment = BoxContainer.ALIGNMENT_END
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wrap)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(center)
	var panel := UITheme.make_panel(UITheme.BG, 16)
	panel.custom_minimum_size = Vector2(660.0, 0.0)
	center.add_child(panel)
	var box := UITheme.vbox(6)
	UITheme.margin(panel, 14).add_child(box)

	title = UITheme.make_label("", 20, UITheme.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	hint = UITheme.make_label(Loc.t("placement_hint"), 15, UITheme.TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	confirm_button = UITheme.make_button(Loc.t("btn_place"), 20, true, 190.0)
	confirm_button.pressed.connect(func() -> void: confirm_pressed.emit())
	row.add_child(confirm_button)
	var rotate := UITheme.make_button(Loc.t("btn_rotate"), 18, false, 150.0)
	rotate.pressed.connect(func() -> void: rotate_pressed.emit())
	row.add_child(rotate)
	var cancel := UITheme.make_button(Loc.t("btn_cancel"), 18, false, 150.0)
	cancel.pressed.connect(func() -> void: cancel_pressed.emit())
	row.add_child(cancel)

func show_for(type: String) -> void:
	var name := String(Balance.equipment_data(type).get("name", type))
	title.text = Loc.tf("placement_title", {"name": name})
	set_valid(true)
	visible = true

func set_valid(valid: bool) -> void:
	if valid:
		hint.text = Loc.t("placement_hint")
		hint.add_theme_color_override("font_color", UITheme.OK)
	else:
		hint.text = Loc.t("placement_invalid")
		hint.add_theme_color_override("font_color", UITheme.BAD)
	if confirm_button != null:
		confirm_button.disabled = not valid

func hide_bar() -> void:
	visible = false
