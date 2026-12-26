extends RefCounted
## Yeni girişim formunun görsel düzeni. Oyun ve kayıt işlemleri Dashboard'da kalır.

const WebTextInput = preload("res://scripts/mobile/web_text_input.gd")
const Map = preload("res://scripts/mobile/setup_map.gd")
const TEXT := Color("#e3edf5")
const MUTED := Color("#a7bed0")
const GOLD := Color("#f7d06b")
const START := "Yeni oyun başlat"

var bold := FontVariation.new()

func _init() -> void:
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.65

func background(parent: Control) -> void:
	var surface := TextureRect.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("#1b2d43"), Color("#101b2c"), Color("#0b1423")])
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0.35, 1.0)
	surface.texture = texture
	surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func heading(shell: VBoxContainer, back: Callable, can_continue: bool) -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 0)
	shell.add_child(header)
	var back_button := Button.new()
	back_button.text = "‹"
	back_button.custom_minimum_size = Vector2(32, 42)
	back_button.add_theme_font_size_override("font_size", 31)
	back_button.flat = true
	back_button.visible = can_continue
	back_button.tooltip_text = "Kaldığın yerden devam et"
	back_button.pressed.connect(back)
	header.add_child(back_button)
	var lockup := VBoxContainer.new()
	lockup.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lockup.add_theme_constant_override("separation", 1)
	header.add_child(lockup)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 7)
	lockup.add_child(title_row)
	var title := _label(title_row, "SIFIRDAN ZİRVEYE", 24, GOLD, true)
	var insignia := Mark.new()
	insignia.mode = "crown"
	insignia.custom_minimum_size = Vector2(29, 28)
	insignia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(insignia)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_shadow_color", Color("#090c12"))
	title.add_theme_constant_override("shadow_offset_y", 2)
	var subtitle := _label(lockup, "Yeni Girişim Kurulumu", 16, MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_OFF
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if can_continue:
		var spacer := Control.new()
		spacer.custom_minimum_size.x = 32
		header.add_child(spacer)
	var rule := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = Color("#42627c")
	line.thickness = 1
	rule.add_theme_stylebox_override("separator", line)
	shell.add_child(rule)

func build(ui) -> void:
	var intro := _card(ui.body)
	_label(intro, "ŞİRKETİNİ KUR", 19, TEXT, true)
	_label(intro, "Türkiye'de küçük bir spor salonuyla başla.", 15, MUTED)
	ui.player_field = _field(intro, "Oyuncu Adı", "Girişimci adını gir…", true)
	ui.company_field = _field(intro, "Şirket Adı", "Şirket adını gir…", false)
	_label(ui.body, "BAŞLANGIÇ ŞEHRİ", 19, TEXT, true)
	var map := Map.new()
	map.selected_city = ui.city
	ui.body.add_child(map)
	var details := _card(ui.body)
	var picker := OptionButton.new()
	picker.custom_minimum_size.y = 40
	picker.add_theme_font_override("font", bold)
	picker.add_theme_font_size_override("font_size", 19)
	picker.add_theme_color_override("font_color", TEXT)
	picker.add_theme_color_override("font_hover_color", Color.WHITE)
	picker.add_theme_stylebox_override("normal", _panel(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0))
	picker.add_theme_stylebox_override("hover", _panel(Color("#233d55"), Color.TRANSPARENT, 7, 0))
	details.add_child(picker)
	ui.city_picker = picker
	var ids := Balance.city_ids()
	for id in ids:
		picker.add_item(String(Balance.city_data(id).name))
	var description := _label(details, "", 15, MUTED)
	var cash := _chip(details, Color("#254057"))
	(cash.get_parent() as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation", 5)
	details.add_child(metrics)
	var rent := _chip(metrics, Color("#233c52"))
	var wage := _chip(metrics, Color("#163d61"))
	var demand := _chip(metrics, Color("#16424a"))
	var update := func(id: String):
		ui.city = id
		var data := Balance.city_data(id)
		description.text = data.desc
		var currency := "TL" if OS.has_feature("web") else "₺"
		cash.text = "Başlangıç sermayesi: %s %s" % [ui.money(data.start_money), currency]
		rent.text = "Kira ×%.2f" % data.rent_mult
		wage.text = "Maaş ×%.2f" % data.wage_mult
		demand.text = "Talep ×%.2f" % data.demand_mult
		map.selected_city = id
		map.queue_redraw()
		picker.select(ids.find(id))
	update.call(ui.city)
	map.city_picked.connect(update)
	picker.item_selected.connect(func(index: int): update.call(ids[index]))
	var existing := SaveManager.has_save() or SaveManager.has_save(SaveManager.backup_path)
	if existing:
		var resume: Button = ui.btn(ui.body, "Kaldığın yerden devam et", ui._continue_game)
		resume.add_theme_stylebox_override("normal", _panel(Color("#1e3348"), Color("#3c607b"), 11, 9))
	var start: Button = ui.btn(ui.shell, START, ui._request_new_game)
	start.custom_minimum_size.y = 53
	start.add_theme_font_override("font", bold)
	start.add_theme_font_size_override("font_size", 20)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := _panel(Color("#103b74"), Color("#378ac5"), 12, 8)
		style.shadow_size = 0
		start.add_theme_stylebox_override(state, style)
	var accent := _button_gradient()
	start.add_child(accent)
	var caption_row := HBoxContainer.new()
	caption_row.alignment = BoxContainer.ALIGNMENT_CENTER
	caption_row.add_theme_constant_override("separation", 9)
	caption_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent.add_child(caption_row)
	caption_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caption := _label(caption_row, "YENİ OYUN BAŞLAT", 20, Color.WHITE, true)
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var triangle := Mark.new()
	triangle.custom_minimum_size.x = 14
	triangle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_row.add_child(triangle)
	start.add_theme_color_override("font_color", Color.TRANSPARENT)
	start.add_theme_color_override("font_focus_color", Color.TRANSPARENT)
	start.add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
	start.add_theme_color_override("font_hover_color", Color.TRANSPARENT)
	start.mouse_entered.connect(func(): accent.modulate = Color(1.16, 1.16, 1.16))
	start.mouse_exited.connect(func(): accent.modulate = Color.WHITE)
	start.button_down.connect(func(): accent.modulate = Color(0.78, 0.78, 0.78))
	start.button_up.connect(func(): accent.modulate = Color.WHITE)
	accent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _button_gradient() -> TextureRect:
	var rect := TextureRect.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("#0694ac"), Color("#0874a9"), Color("#1e458d")])
	gradient.offsets = PackedFloat32Array([0.0, 0.46, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(1.0, 0.85)
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform float radius = 0.026;
void fragment() {
	vec2 p = UV;
	float vertical_radius = min(0.24, radius * 7.25);
	vec2 q = max(abs(p - 0.5) - vec2(0.5 - radius, 0.5 - vertical_radius), vec2(0.0));
	float edge = length(q / vec2(radius, vertical_radius));
	COLOR.a *= 1.0 - smoothstep(0.86, 1.0, edge);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	rect.material = material
	return rect

func _field(parent: VBoxContainer, title: String, hint: String, person: bool) -> LineEdit:
	_label(parent, title, 15, TEXT, true)
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.max_length = 32
	field.custom_minimum_size.y = 40
	field.add_theme_font_size_override("font_size", 16)
	field.add_theme_color_override("font_color", TEXT)
	field.add_theme_color_override("font_placeholder_color", Color("#98aec1"))
	field.add_theme_color_override("caret_color", Color("#71d4fd"))
	var normal := _panel(Color("#273b51"), Color("#405b73"), 9, 7)
	normal.content_margin_left = 43
	field.add_theme_stylebox_override("normal", normal)
	var focus := _panel(Color.TRANSPARENT, Color("#5cbbe6"), 9, 7)
	field.add_theme_stylebox_override("focus", focus)
	parent.add_child(field)
	WebTextInput.bind(field, title)
	var icon := FieldIcon.new()
	icon.person = person
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(icon)
	icon.position = Vector2(12, 9)
	return field

func _card(parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel(Color("#1b2c40"), Color("#3c5671"), 13, 12))
	parent.add_child(panel)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 5)
	panel.add_child(contents)
	return contents

func _panel(fill: Color, outline: Color, radius: int, pad: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = pad
	style.content_margin_right = pad
	style.content_margin_top = pad
	style.content_margin_bottom = pad
	style.shadow_color = Color(0.01, 0.03, 0.09, 0.35)
	style.shadow_size = 4 if fill.a > 0.1 else 0
	style.shadow_offset = Vector2(0, 3)
	return style

func _label(parent: Node, value: String, font_size: int, color: Color, strong := false) -> Label:
	var item := Label.new()
	item.text = value
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	if strong:
		item.add_theme_font_override("font", bold)
	parent.add_child(item)
	return item

func _chip(parent: Node, color: Color) -> Label:
	var wrap := PanelContainer.new()
	var style := _panel(color, color.lightened(0.16), 13, 6)
	style.shadow_size = 0
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	wrap.add_theme_stylebox_override("panel", style)
	parent.add_child(wrap)
	var item := _label(wrap, "", 13, Color("#c5e5f5"))
	item.autowrap_mode = TextServer.AUTOWRAP_OFF
	return item

class Mark extends Control:
	var mode := "play"

	func _draw() -> void:
		if mode == "play":
			var y := size.y / 2.0
			draw_colored_polygon(PackedVector2Array([Vector2(1, y-8),
				Vector2(14, y), Vector2(1, y+8)]), Color("#def5ff"))
			return
		var gold := Color("#f7d06b")
		draw_colored_polygon(PackedVector2Array([Vector2(3, 4), Vector2(8, 7), Vector2(12, 2),
			Vector2(16, 7), Vector2(21, 4), Vector2(18, 13), Vector2(7, 13)]), gold)
		draw_polyline(PackedVector2Array([Vector2(3, 26), Vector2(11, 19),
			Vector2(16, 22), Vector2(26, 13)]), gold, 2.4, true)
		draw_colored_polygon(PackedVector2Array([Vector2(21, 13), Vector2(28, 11),
			Vector2(27, 18)]), gold)

class FieldIcon extends Control:
	var person := false

	func _draw() -> void:
		var ink := Color("#abcde3")
		if person:
			draw_circle(Vector2(9, 6), 4.5, ink, true, -1, true)
			draw_colored_polygon(PackedVector2Array([Vector2(2, 19), Vector2(3, 14), Vector2(7, 11),
				Vector2(9, 14), Vector2(11, 11), Vector2(16, 14), Vector2(17, 19)]), ink)
			draw_line(Vector2(9, 14), Vector2(9, 18), Color("#316283"), 2.0, true)
		else:
			draw_rect(Rect2(1, 2, 11, 17), ink)
			draw_rect(Rect2(13, 10, 7, 9), ink)
			for x in [3, 7]:
				for y in [5, 9, 13]:
					draw_rect(Rect2(x, y, 2, 2), Color("#316283"))
