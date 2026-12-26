class_name UITheme
extends RefCounted
## Sıfırdan Zirveye 2.0 ortak renk paleti ve stil yardımcıları.
## Antrasit, beyaz ve zümrüt yeşili fintech tasarım dili; koyu ve açık tema desteği.

# Geriye dönük uyumluluk için sabit renkler (koyu tema antrasit + zümrüt)
const BG := Color("#111418")
const BG_SOFT := Color("#171C22")
const BG_CARD := Color("#1A1F26")
const ACCENT := Color("#10B981")
const ACCENT_SOFT := Color("#059669")
const TEXT := Color("#F4F6F8")
const TEXT_DIM := Color("#94A3B8")
const OK := Color("#10B981")
const BAD := Color("#EF4444")
const WARN := Color("#F59E0B")
const INFO := Color("#38BDF8")

# Koyu tema (Antrasit + Zümrüt Yeşili)
const DARK_BG := Color("#111418")
const DARK_SURFACE := Color("#161B22")
const DARK_CARD := Color("#1A1F26")
const DARK_CARD_ALT := Color("#222933")
const DARK_BORDER := Color(1.0, 1.0, 1.0, 0.08)
const DARK_TEXT := Color("#F8FAFC")
const DARK_TEXT_DIM := Color("#94A3B8")

# Açık tema (Beyaz + Antrasit + Zümrüt Yeşili)
const LIGHT_BG := Color("#F5F7F6")
const LIGHT_SURFACE := Color("#ECEFED")
const LIGHT_CARD := Color("#FFFFFF")
const LIGHT_CARD_ALT := Color("#F1F5F3")
const LIGHT_BORDER := Color(0.08, 0.1, 0.12, 0.10)
const LIGHT_TEXT := Color("#14181F")
const LIGHT_TEXT_DIM := Color("#5B6573")

static var is_dark: bool = true

static func toggle_theme() -> bool:
	is_dark = not is_dark
	return is_dark

static func bg() -> Color:
	return DARK_BG if is_dark else LIGHT_BG

static func surface() -> Color:
	return DARK_SURFACE if is_dark else LIGHT_SURFACE

static func card() -> Color:
	return DARK_CARD if is_dark else LIGHT_CARD

static func card_alt() -> Color:
	return DARK_CARD_ALT if is_dark else LIGHT_CARD_ALT

static func border_color() -> Color:
	return DARK_BORDER if is_dark else LIGHT_BORDER

static func text_color() -> Color:
	return DARK_TEXT if is_dark else LIGHT_TEXT

static func text_dim() -> Color:
	return DARK_TEXT_DIM if is_dark else LIGHT_TEXT_DIM

static func emerald_soft() -> Color:
	return Color(0.06, 0.73, 0.51, 0.16) if is_dark else Color(0.06, 0.73, 0.51, 0.12)

static func bad_soft() -> Color:
	return Color(0.94, 0.27, 0.27, 0.16) if is_dark else Color(0.94, 0.27, 0.27, 0.10)

static func panel(bg_color: Color = BG, radius: int = 16, border: int = 0, border_col: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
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
		style.border_color = border_color() if border_col.a == 0.0 else border_col
	return style

static func card_style(radius: int = 18, pad_x: float = 18.0, pad_y: float = 16.0) -> StyleBoxFlat:
	var style := panel(card(), radius, 1, border_color())
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	if not is_dark:
		style.shadow_color = Color(0.0, 0.0, 0.0, 0.05)
		style.shadow_size = 10
		style.shadow_offset = Vector2(0, 3)
	return style

static func pill_style(bg_color: Color, radius: int = 999) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	return style

static func button_style(bg_color: Color, radius: int = 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style

static func make_button(text: String, font_size: int = 18, primary: bool = false, min_width: float = 0.0) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(min_width, 50.0)
	button.add_theme_font_size_override("font_size", font_size)
	var base := ACCENT if primary else card_alt()
	var fg := Color("#FFFFFF") if primary else text_color()
	button.add_theme_stylebox_override("normal", button_style(base))
	button.add_theme_stylebox_override("hover", button_style(base.lightened(0.08)))
	button.add_theme_stylebox_override("pressed", button_style(base.darkened(0.12)))
	button.add_theme_stylebox_override("disabled", button_style(surface(), 14))
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", fg)
	button.add_theme_color_override("font_disabled_color", text_dim())
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: Sfx.play("click"))
	return button

static func make_label(text: String, font_size: int = 18, color: Color = Color(0, 0, 0, 0)) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", text_color() if color.a == 0.0 else color)
	return label

static func make_title(text: String, font_size: int = 26) -> Label:
	var label := make_label(text, font_size, text_color())
	return label

static func make_pill(text: String, bg_color: Color, fg_color: Color, font_size: int = 13) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", pill_style(bg_color))
	var lbl := make_label(text, font_size, fg_color)
	p.add_child(lbl)
	return p

static func make_panel(bg_color: Color = BG, radius: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel(bg_color, radius, 1))
	return p

static func make_card(radius: int = 18, pad_x: float = 18.0, pad_y: float = 16.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", card_style(radius, pad_x, pad_y))
	return p

static func margin(container: Control, value: int = 18) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", value)
	m.add_theme_constant_override("margin_right", value)
	m.add_theme_constant_override("margin_top", value)
	m.add_theme_constant_override("margin_bottom", value)
	container.add_child(m)
	return m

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

static func tl(value: int) -> String:
	return "₺" + money(value)

static func signed_tl(value: int) -> String:
	if value > 0:
		return "+₺" + money(value)
	if value < 0:
		return "-₺" + money(absi(value))
	return "₺0"
