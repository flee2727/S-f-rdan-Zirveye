class_name UITheme
extends RefCounted
## Arayüz için ortak renkler ve stil yardımcıları (Türkçe, mobil dostu, büyük dokunma alanları).

const BG := Color(0.07, 0.09, 0.12, 0.92)
const BG_SOFT := Color(0.12, 0.15, 0.2, 0.95)
const BG_CARD := Color(0.16, 0.19, 0.24, 0.98)
const ACCENT := Color(0.95, 0.36, 0.26)
const ACCENT_SOFT := Color(0.24, 0.55, 0.86)
const TEXT := Color(0.95, 0.96, 0.98)
const TEXT_DIM := Color(0.68, 0.73, 0.79)
const OK := Color(0.35, 0.86, 0.52)
const BAD := Color(0.95, 0.42, 0.42)

static func panel(bg: Color = BG, radius: int = 16, border: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	if border > 0:
		style.border_width_left = border
		style.border_width_right = border
		style.border_width_top = border
		style.border_width_bottom = border
		style.border_color = Color(1.0, 1.0, 1.0, 0.08)
	return style

static func button_style(bg: Color, radius: int = 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style

static func make_button(text: String, font_size: int = 20, primary: bool = false, min_width: float = 0.0) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(min_width, 52.0)
	button.add_theme_font_size_override("font_size", font_size)
	var base := ACCENT if primary else BG_SOFT
	button.add_theme_stylebox_override("normal", button_style(base))
	button.add_theme_stylebox_override("hover", button_style(base.lightened(0.12)))
	button.add_theme_stylebox_override("pressed", button_style(base.darkened(0.15)))
	button.add_theme_stylebox_override("disabled", button_style(Color(0.2, 0.22, 0.26, 0.9)))
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_color_override("font_disabled_color", TEXT_DIM)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: Sfx.play("click"))
	return button

static func make_label(text: String, font_size: int = 20, color: Color = TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

static func make_title(text: String, font_size: int = 28) -> Label:
	var label := make_label(text, font_size, TEXT)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label

static func make_panel(bg: Color = BG, radius: int = 16) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", panel(bg, radius, 1))
	return panel

static func margin(container: Control, value: int = 20) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", value)
	margin.add_theme_constant_override("margin_right", value)
	margin.add_theme_constant_override("margin_top", value)
	margin.add_theme_constant_override("margin_bottom", value)
	container.add_child(margin)
	return margin

static func vbox(separation: int = 10) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box

static func hbox(separation: int = 10) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box

static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

static func money(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	var count := 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "." + out
	return ("-" if value < 0 else "") + out
