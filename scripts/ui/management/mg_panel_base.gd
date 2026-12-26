extends VBoxContainer
## Yönetim panelleri için ortak yardımcılar (kart, satır, düğme, ayırıcı).

func _init() -> void:
	add_theme_constant_override("separation", 10)

func clear() -> void:
	for child in get_children():
		child.queue_free()

func card(title: String, subtitle: String = "") -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_CARD, 14, 1))
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	if not title.is_empty():
		box.add_child(UITheme.make_label(title, 21, UITheme.TEXT))
	if not subtitle.is_empty():
		var sub := UITheme.make_label(subtitle, 15, UITheme.TEXT_DIM)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(sub)
	return box

func row(label: String, value: String, color: Color = UITheme.TEXT) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	var left := UITheme.make_label(label, 17, UITheme.TEXT_DIM)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(left)
	var right := UITheme.make_label(value, 17, color)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(right)
	add_child(line)
	return line

func note(text: String, color: Color = UITheme.TEXT_DIM) -> Label:
	var label := UITheme.make_label(text, 15, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label

func divider() -> void:
	var line := ColorRect.new()
	line.color = Color(1.0, 1.0, 1.0, 0.08)
	line.custom_minimum_size = Vector2(0.0, 2.0)
	add_child(line)

func signed_money(value: int) -> String:
	return ("+" if value > 0 else "") + UITheme.money(value)

func kv(parent: Container, label: String, value: String, color: Color = UITheme.TEXT) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	var left := UITheme.make_label(label, 17, UITheme.TEXT_DIM)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(left)
	var right := UITheme.make_label(value, 17, color)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(right)
	parent.add_child(line)

func bar_in(parent: Container, value: float, color: Color = UITheme.ACCENT, height: float = 10.0) -> ProgressBar:
	var progress := ProgressBar.new()
	progress.custom_minimum_size = Vector2(0.0, height)
	progress.max_value = 100.0
	progress.value = clampf(value, 0.0, 100.0)
	progress.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1.0, 1.0, 1.0, 0.09)
	bg.corner_radius_top_left = 6
	bg.corner_radius_top_right = 6
	bg.corner_radius_bottom_left = 6
	bg.corner_radius_bottom_right = 6
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.corner_radius_top_left = 6
	fill.corner_radius_top_right = 6
	fill.corner_radius_bottom_left = 6
	fill.corner_radius_bottom_right = 6
	progress.add_theme_stylebox_override("background", bg)
	progress.add_theme_stylebox_override("fill", fill)
	parent.add_child(progress)
	return progress

func action(text: String, callback: Callable, primary: bool = false, min_width: float = 0.0) -> Button:
	var button := UITheme.make_button(text, 18, primary, min_width)
	button.pressed.connect(callback)
	add_child(button)
	return button

func inline_buttons(specs: Array, parent: Control = null) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	if parent != null:
		parent.add_child(box)
	else:
		add_child(box)
	for spec in specs:
		var button := UITheme.make_button(String(spec.get("text", "?")), 17, bool(spec.get("primary", false)))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if spec.has("callback"):
			button.pressed.connect(spec["callback"])
		if spec.has("disabled") and bool(spec["disabled"]):
			button.disabled = true
		box.add_child(button)
	return box

func bar(value: float, color: Color = UITheme.ACCENT, height: float = 10.0) -> ProgressBar:
	var progress := ProgressBar.new()
	progress.custom_minimum_size = Vector2(0.0, height)
	progress.max_value = 100.0
	progress.value = clampf(value, 0.0, 100.0)
	progress.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1.0, 1.0, 1.0, 0.09)
	bg.corner_radius_top_left = 6
	bg.corner_radius_top_right = 6
	bg.corner_radius_bottom_left = 6
	bg.corner_radius_bottom_right = 6
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.corner_radius_top_left = 6
	fill.corner_radius_top_right = 6
	fill.corner_radius_bottom_left = 6
	fill.corner_radius_bottom_right = 6
	progress.add_theme_stylebox_override("background", bg)
	progress.add_theme_stylebox_override("fill", fill)
	add_child(progress)
	return progress
