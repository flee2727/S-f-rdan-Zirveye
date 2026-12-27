extends RefCounted
## Ayrıntılar yalnızca kart açıldığında hazırlanır. Her grup bir açık kart tutar.

var ui: Control
var selection: Dictionary = {}
var _open: Dictionary = {}

func _init(dashboard: Control) -> void:
	ui = dashboard

func begin_render() -> void:
	_open.clear()

func card(parent: Node, group: String, id: String, title: String, summary: String,
		build: Callable, icon := "") -> Button:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	parent.add_child(stack)
	var frame := PanelContainer.new()
	var style: StyleBoxFlat = ui.framed(ui.panel_tone(), ui._outline(), 11)
	frame.add_theme_stylebox_override("panel", style)
	frame.hide()
	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation", 8)
	frame.add_child(detail)
	var button := _register(stack, frame, detail, group, id, title, summary, build, icon, false)
	stack.add_child(frame)
	return button

func choice(parent: Node, details: VBoxContainer, group: String, id: String, title: String,
		summary: String, build: Callable) -> Button:
	return _register(parent, details, details, group, id, title, summary, build, "", true)

func _register(parent: Node, frame: Control, detail: VBoxContainer, group: String, id: String,
		title: String, summary: String, build: Callable, icon: String, compact: bool) -> Button:
	var button := Button.new()
	button.text = title
	button.tooltip_text = title
	button.toggle_mode = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.custom_minimum_size.y = 69 if compact else 61
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for color_name in ["font_color", "font_focus_color", "font_pressed_color", "font_hover_color"]:
		button.add_theme_color_override(color_name, Color.TRANSPARENT)
	parent.add_child(button)
	ui.bind_press(button)
	var inset := MarginContainer.new()
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inset.add_theme_constant_override("margin_left", 9 if compact else 13)
	inset.add_theme_constant_override("margin_right", 7 if compact else 12)
	button.add_child(inset)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 7)
	inset.add_child(line)
	if not icon.is_empty():
		ui.glyph(line, icon, ui.muted(), 17)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_theme_constant_override("separation", 1)
	line.add_child(copy)
	var heading: Label = ui.label(copy, title, 13 if compact else 16)
	var note: Label = ui.label(copy, summary, 16 if compact else 13)
	for item in [heading, note]:
		item.autowrap_mode = TextServer.AUTOWRAP_OFF
		item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if compact:
		heading.add_theme_color_override("font_color", ui.muted())
		note.add_theme_font_override("font", ui.strong)
	else:
		heading.add_theme_font_override("font", ui.strong)
		note.add_theme_color_override("font_color", ui.muted())
	note.visible = not summary.is_empty()
	var arrow: Control
	if not compact:
		arrow = ui.glyph(line, "down", ui.muted(), 16)
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var entry := {"id": id, "button": button, "detail": detail, "frame": frame, "build": build, "arrow": arrow}
	_style(entry, false)
	button.pressed.connect(func(): _toggle(group, entry))
	if selection.get(group, "") == id:
		_show(group, entry)
	return button

func _style(entry: Dictionary, opened: bool) -> void:
	var button: Button = entry.button
	button.set_pressed_no_signal(opened)
	var edge: Color = ui.money_tone(1) if opened else ui._outline()
	var fill: Color = ui.surface_tone()
	if opened:
		fill = fill.lerp(edge, 0.11)
	button.add_theme_stylebox_override("normal", ui.framed(fill, edge, 11))
	button.add_theme_stylebox_override("pressed", ui.framed(fill, edge, 11))
	button.add_theme_stylebox_override("hover", ui.framed(fill.lerp(edge, 0.13), edge, 11))
	var arrow = entry.arrow
	if is_instance_valid(arrow):
		arrow.kind = "up" if opened else "down"
		arrow.ink = edge if opened else ui.muted()
		arrow.queue_redraw()

func _hide(entry: Dictionary) -> void:
	_style(entry, false)
	entry.frame.hide()
	for child in entry.detail.get_children():
		child.hide()
		child.queue_free()

func _show(group: String, entry: Dictionary) -> void:
	selection[group] = entry.id
	_open[group] = entry
	_style(entry, true)
	entry.build.call(entry.detail)
	entry.frame.show()

func _toggle(group: String, entry: Dictionary) -> void:
	var previous: Dictionary = _open.get(group, {})
	var closing: bool = previous.get("button") == entry.button
	if not previous.is_empty():
		_hide(previous)
	_open.erase(group)
	selection.erase(group)
	if not closing:
		_show(group, entry)
	# The previous details may have been above this header in the scroll area.
	ui.scroller.ensure_control_visible.call_deferred(entry.button)
