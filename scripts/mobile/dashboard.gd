extends Control

const CityDesk = preload("res://scripts/mobile/city_desk.gd")
const Pages = preload("res://scripts/mobile/sector_pages.gd")
const Visual = preload("res://scripts/mobile/visual.gd")
const DisclosureCards = preload("res://scripts/mobile/disclosure_cards.gd")
const TouchScroll = preload("res://scripts/mobile/touch_scroll.gd")
const WebTextInput = preload("res://scripts/mobile/web_text_input.gd")
const PressFeedback = preload("res://scripts/mobile/press_feedback.gd")
const Glyph = preload("res://scripts/mobile/dashboard_glyph.gd")
const ACCENT := Color("#57d9cf")
const GOLD := Color("#ffb54f")
const SetupScreen = preload("res://scripts/mobile/setup_screen.gd")
const TABS := ["Özet", "Salon", "Piyasa", "Holding"]

var tab := 0
var market := 0
var city := "ankara"
var city_picker: OptionButton
var player_field: LineEdit
var company_field: LineEdit
var shell: VBoxContainer
var body: VBoxContainer
var status: Label
var scroller: ScrollContainer
var initialized := false
var favorites_only := false
var sort_mode := 0
var segment := ""
var pages: RefCounted
var city_desk: RefCounted
var transition: Tween
var setup := SetupScreen.new()
var cards := DisclosureCards.new(self)
var activity: Array[String] = []
var activity_unread := false
var bell: Button
var strong := FontVariation.new()
var theme_cache: Dictionary = {}
var toast_timer := Timer.new()
var arrival_timer := Timer.new()
var toast_frame: PanelContainer
var toast_queue: Array[String] = []
var pending_applications := 0
var pending_buyers := 0
var pending_market_refresh := false

func _ready() -> void:
	strong.base_font = ThemeDB.fallback_font
	strong.variation_embolden = 0.55
	for timer in [toast_timer, arrival_timer]:
		timer.one_shot = true
		add_child(timer)
	toast_timer.timeout.connect(_advance_toast)
	arrival_timer.timeout.connect(_flush_arrivals)
	Clock.running = false
	SaveManager.autosave_enabled = false
	pages = Pages.new(self)
	city_desk = CityDesk.new(self)
	Events.toast.connect(_toast)
	render()

func _process(delta: float) -> void:
	if not initialized:
		return
	var elapsed := minf(delta, 0.25)
	var car_changed := VehicleTrade.advance_customer_time(elapsed)
	var gym_changed := Members.advance_prospect_time(elapsed)
	if car_changed or gym_changed:
		_batch_arrivals(gym_changed, car_changed)
		var market_visible := tab == 2 and market == 0
		var stock_on_overview := tab == 0 and not VehicleTrade.inventory.is_empty()
		pending_market_refresh = pending_market_refresh or (car_changed and (market_visible or stock_on_overview)) or (gym_changed and tab in [0, 1])
		if not SaveManager.save_game(false):
			_toast("Kayıt başarısız: " + SaveManager.last_error)
	if pending_market_refresh and _can_refresh():
		render(true)
	elif tab == 2 and market == 0:
		pages.autos.update_countdown()

func _can_refresh() -> bool:
	if scroller.has_pending_touch() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return false
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return false
	for child in get_children():
		if child is Window and child.visible:
			return false
	return true

func _batch_arrivals(application: bool, buyer: bool) -> void:
	pending_applications += int(application)
	pending_buyers += int(buyer)
	if arrival_timer.is_stopped():
		arrival_timer.start(12.0)

func _flush_arrivals() -> void:
	var items := PackedStringArray()
	if pending_applications > 0:
		items.append("%d yeni salon başvurusu" % pending_applications)
	if pending_buyers > 0:
		items.append("%d alıcı değişimi" % pending_buyers)
	pending_applications = 0
	pending_buyers = 0
	arrival_timer.stop()
	if not items.is_empty():
		_record_activity(" · ".join(items), false)

func _notification(what: int) -> void:
	if initialized and what == NOTIFICATION_APPLICATION_PAUSED:
		SaveManager.save_game(false)

func _record_activity(message: String, deduplicate := true) -> void:
	if deduplicate and not activity.is_empty() and activity.back() == message:
		return
	activity.append(message)
	if activity.size() > 8:
		activity.pop_front()
	activity_unread = true
	if is_instance_valid(bell):
		bell.get_child(0).ink = ACCENT
		bell.get_child(0).queue_redraw()

func _toast(message: String) -> void:
	if not is_instance_valid(status):
		return
	if not initialized:
		status.text = message
		status.visible = not message.is_empty()
		return
	if message.is_empty():
		return
	_record_activity(message)
	_show_toast(message)

func _show_toast(message: String) -> void:
	status.text = message
	toast_frame.show()
	toast_frame.modulate.a = 0.65
	toast_frame.create_tween().tween_property(toast_frame, "modulate:a", 1.0, 0.12)
	toast_timer.start(2.2)

func _advance_toast() -> void:
	if not is_instance_valid(toast_frame):
		return
	if toast_queue.is_empty():
		status.text = ""
		toast_frame.hide()
	else:
		_show_toast(toast_queue.pop_front())

func _track_milestones() -> void:
	var titles := Enterprise.plan.track_salon_steps()
	titles.append_array(Enterprise.plan.track_growth())
	for title in titles:
		var message := "Hedef tamamlandı · " + title
		_record_activity(message)
		if toast_timer.is_stopped():
			_show_toast(message)
		elif toast_queue.size() < 3:
			toast_queue.append(message)

func _style(color: Color, radius: int = 12) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box

func muted() -> Color:
	return Color("#455b63") if Enterprise.light else Color("#aec3ce")

func panel_tone() -> Color:
	return Color("#fbfdf7") if Enterprise.light else Color("#192a36")

func surface_tone() -> Color:
	return Color("#e8efe9") if Enterprise.light else Color("#223948")

func _outline() -> Color:
	return Color("#b2c7bf") if Enterprise.light else Color("#385463")

func framed(fill: Color, outline: Color, radius := 12) -> StyleBoxFlat:
	var style := _style(fill, radius)
	style.set_border_width_all(1)
	style.border_color = outline
	return style

func _colors() -> void:
	if theme_cache.has(Enterprise.light):
		theme = theme_cache[Enterprise.light]
		return
	var ink := Color("#142535") if Enterprise.light else Color("#eef6ff")
	var surface := surface_tone()
	var style := Theme.new()
	style.default_font = ThemeDB.fallback_font
	style.default_font_size = 16
	for kind in ["Label", "Button", "OptionButton", "LineEdit", "PopupMenu"]:
		style.set_color("font_color", kind, ink)
		style.set_color("font_hover_color", kind, ink)
		style.set_color("font_focus_color", kind, ink)
		style.set_color("font_pressed_color", kind, ink)
		style.set_color("font_disabled_color", kind, muted())
	style.set_color("font_placeholder_color", "LineEdit", muted())
	style.set_color("caret_color", "LineEdit", Color("#146f69") if Enterprise.light else ACCENT)
	style.set_stylebox("panel", "PopupMenu", framed(panel_tone(), _outline()))
	style.set_font_size("font_size", "PopupMenu", 17)
	style.set_constant("v_separation", "PopupMenu", 9)
	for kind in ["Button", "OptionButton", "LineEdit"]:
		style.set_stylebox("normal", kind, framed(surface, _outline(), 9))
		style.set_stylebox("hover", kind, framed(surface.lerp(ACCENT, 0.09), _outline(), 9))
		style.set_stylebox("pressed", kind, framed(surface.lerp(ACCENT, 0.22), ACCENT, 9))
		style.set_stylebox("disabled", kind, framed(panel_tone(), _outline(), 9))
		var focus := framed(Color.TRANSPARENT, Color("#287c76") if Enterprise.light else ACCENT, 9)
		focus.set_border_width_all(2)
		style.set_stylebox("focus", kind, focus)
	theme_cache[Enterprise.light] = style
	theme = style

func _header() -> void:
	if tab == 2:
		_market_header()
		return
	var header_panel := PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel", framed(panel_tone(), _outline(), 14))
	shell.add_child(header_panel)
	var header := row(header_panel)
	var brand_area := row(header)
	brand_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var brand := label(brand_area, "Sıfırdan Zirveye", 22)
	brand.autowrap_mode = TextServer.AUTOWRAP_OFF
	brand.add_theme_font_override("font", strong)
	glyph(brand_area, "market", Color("#9a530a") if Enterprise.light else GOLD, 21)
	_icon_button(header, "settings", "Ayarlar", _show_settings)
	bell = _icon_button(header, "bell", "Bildirimler", _show_activity)

func _market_header() -> void:
	var header := row(shell)
	var wordmark := VBoxContainer.new()
	wordmark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wordmark.add_theme_constant_override("separation", 0)
	header.add_child(wordmark)
	var first := label(wordmark, "SIFIRDAN", 15)
	var brand_line := row(wordmark)
	var second := label(brand_line, "ZİRVEYE", 23)
	glyph(brand_line, "market", Color("#915000") if Enterprise.light else GOLD, 18)
	for line in [first, second]:
		line.autowrap_mode = TextServer.AUTOWRAP_OFF
		line.add_theme_font_override("font", strong)
	second.add_theme_color_override("font_color", Color("#915000") if Enterprise.light else Color("#ffd46e"))
	var cash_pill := PanelContainer.new()
	cash_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gold := framed(Color("#f6e4b3") if Enterprise.light else Color("#57401d"), Color("#cba659"), 10)
	gold.content_margin_left = 8
	gold.content_margin_right = 8
	gold.content_margin_top = 6
	gold.content_margin_bottom = 6
	gold.shadow_color = Color(0.96, 0.65, 0.20, 0.22)
	gold.shadow_size = 6
	cash_pill.add_theme_stylebox_override("panel", gold)
	header.add_child(cash_pill)
	var cash := label(cash_pill, price(GameState.money), 14)
	cash.autowrap_mode = TextServer.AUTOWRAP_OFF
	cash.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cash_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cash.tooltip_text = price(GameState.money)
	cash.add_theme_color_override("font_color", Color("#67420d") if Enterprise.light else Color("#ffdc7b"))
	cash.add_theme_font_override("font", strong)
	var settings := _icon_button(header, "settings", "Ayarlar", _show_settings)
	bell = _icon_button(header, "bell", "Bildirimler", _show_activity)
	for button in [settings, bell]:
		button.flat = false
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _market_background() -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("#2e214e"), Color("#171e37"), Color("#0d1729")])
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.98, 0.10)
	texture.fill_to = Vector2(0.08, 0.80)
	var background := TextureRect.new()
	background.texture = texture
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _icon_button(parent: Node, icon: String, title: String, callback: Callable) -> Button:
	var item := Button.new()
	item.text = title
	item.tooltip_text = title
	item.custom_minimum_size = Vector2(38, 38)
	item.flat = true
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		item.add_theme_color_override(state, Color.TRANSPARENT)
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item.pressed.connect(callback)
	parent.add_child(item)
	var graphic := glyph(item, icon, ACCENT if icon == "bell" and activity_unread else muted())
	graphic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return item

func _show_settings() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Ayarlar"
	dialog.dialog_text = "Oyun sessiz. Görünümü değiştirmek için temayı seç."
	dialog.ok_button_text = "Koyu tema" if Enterprise.light else "Açık tema"
	dialog.cancel_button_text = "Kapat"
	add_child(dialog)
	dialog.confirmed.connect(func():
		Enterprise.light = not Enterprise.light
		save_and_render(true))
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(315, 155))

func _show_activity() -> void:
	_flush_arrivals()
	var dialog := AcceptDialog.new()
	dialog.title = "Bildirimler"
	dialog.dialog_text = "Henüz bildirim yok." if activity.is_empty() else "

".join(activity)
	dialog.ok_button_text = "Kapat"
	activity_unread = false
	if is_instance_valid(bell):
		bell.get_child(0).ink = muted()
		bell.get_child(0).queue_redraw()
	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(340, 150))

func glyph(parent: Node, kind: String, ink: Color, icon_size := 20.0) -> Control:
	var icon := Glyph.new()
	icon.kind = kind
	icon.ink = ink
	icon.icon_size = icon_size
	parent.add_child(icon)
	return icon

func _navigation() -> void:
	var frame := PanelContainer.new()
	var bg := framed(panel_tone(), _outline(), 15)
	bg.content_margin_left = 2
	bg.content_margin_right = 2
	bg.content_margin_top = 2
	bg.content_margin_bottom = 2
	frame.add_theme_stylebox_override("panel", bg)
	shell.add_child(frame)
	var nav := row(frame)
	nav.add_theme_constant_override("separation", 0)
	var icons := ["overview", "gym", "market", "holding"]
	for i in range(TABS.size()):
		var item := Button.new()
		item.text = TABS[i]
		item.tooltip_text = TABS[i]
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.custom_minimum_size.y = 56
		item.add_theme_font_size_override("font_size", 13)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			item.add_theme_color_override(state, Color.TRANSPARENT)
		var style := framed(surface_tone() if tab == i else Color.TRANSPARENT, Color.TRANSPARENT, 9)
		if tab == i:
			style.border_color = Color("#229187") if Enterprise.light else ACCENT
			if tab == 2:
				style.bg_color = Color("#153d50") if not Enterprise.light else surface_tone()
				style.border_width_bottom = 2
			else:
				style.border_width_top = 2
		item.add_theme_stylebox_override("normal", style)
		item.add_theme_stylebox_override("focus", framed(Color.TRANSPARENT, _outline(), 9))
		nav.add_child(item)
		var center := CenterContainer.new()
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(center)
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var stack := VBoxContainer.new()
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_theme_constant_override("separation", 2)
		center.add_child(stack)
		var color := (Color("#006b61") if Enterprise.light else ACCENT) if tab == i else muted()
		glyph(stack, icons[i], color, 22)
		var caption := label(stack, TABS[i], 13)
		caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_color_override("font_color", color)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.pressed.connect(func():
			tab = i
			status.text = ""
			render())

func render(keep_scroll := false) -> void:
	if transition and transition.is_valid():
		transition.kill()
	var offset := scroller.scroll_vertical if keep_scroll and is_instance_valid(scroller) else 0
	var message := status.text if is_instance_valid(status) else ""
	pending_market_refresh = false
	for child in get_children():
		if child is Timer:
			continue
		# A tap callback may be running inside the viewport's GUI dispatch.
		if child is CanvasItem or child is Window:
			child.hide()
		child.queue_free()
	cards.begin_render()
	_colors()
	if initialized and tab == 2 and not Enterprise.light:
		_market_background()
	elif initialized:
		var bg := ColorRect.new()
		bg.color = Color("#edf3ed") if Enterprise.light else Color("#111e2b")
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		setup.background(self)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	shell = VBoxContainer.new()
	shell.add_theme_constant_override("separation", 9)
	margin.add_child(shell)
	if initialized:
		_header()
	else:
		setup.heading(shell, _continue_game, SaveManager.has_save() or SaveManager.has_save(SaveManager.backup_path))
	scroller = TouchScroll.new()
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(scroller)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroller.add_child(body)
	if not initialized:
		status = label(shell, message, 13)
		status.max_lines_visible = 2
		status.visible = not message.is_empty()
		setup.build(self)
	else:
		_build_toast(message)
		_navigation()
		match tab:
			0: _overview()
			1: pages.gym()
			2: pages.market_page()
			3: pages.holding()
		scroller.set_deferred("scroll_vertical", offset)
	if not keep_scroll:
		body.modulate.a = 0.85
		transition = create_tween()
		transition.tween_property(body, "modulate:a", 1.0, 0.15)

func _build_toast(message: String) -> void:
	toast_frame = PanelContainer.new()
	toast_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := framed(panel_tone(), money_tone(1), 12)
	style.shadow_color = Color(0.02, 0.08, 0.11, 0.38)
	style.shadow_size = 5
	toast_frame.add_theme_stylebox_override("panel", style)
	add_child(toast_frame)
	toast_frame.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	toast_frame.offset_left = 23
	toast_frame.offset_right = -23
	toast_frame.offset_top = -86
	toast_frame.offset_bottom = -86
	toast_frame.grow_vertical = Control.GROW_DIRECTION_BEGIN
	status = label(toast_frame, message, 13)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.max_lines_visible = 2
	toast_frame.visible = not message.is_empty()

func bind_press(button: BaseButton) -> void:
	PressFeedback.bind(button)

func label(parent: Node, txt: String, font_size := 16) -> Label:
	var item := Label.new()
	item.text = txt
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var size_role := font_size
	if initialized and tab == 1:
		size_role = 22 if font_size >= 20 else (16 if font_size >= 15 else 13)
	item.add_theme_font_size_override("font_size", size_role)
	parent.add_child(item)
	return item

func row(parent: Node) -> HBoxContainer:
	var item := HBoxContainer.new()
	item.add_theme_constant_override("separation", 6)
	parent.add_child(item)
	return item

func box(parent: Node, title: String, text := "", icon := "") -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := framed(panel_tone(), _outline(), 15)
	style.shadow_color = Color(0.03, 0.08, 0.15, 0.42)
	style.shadow_offset = Vector2(0, 3)
	style.shadow_size = 5
	style.content_margin_top = 13
	style.content_margin_bottom = 13
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	panel.add_child(column)
	if not title.is_empty():
		var heading := row(column)
		if not icon.is_empty():
			glyph(heading, icon, muted())
		var name := label(heading, title, 19)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.add_theme_font_override("font", strong)
	if not text.is_empty():
		label(column, text, 14).add_theme_color_override("font_color", muted())
	return column

func tile(parent: Node, title: String, value: String, value_color := Color.TRANSPARENT, highlighted := false) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := framed(surface_tone(), Color("#a87828") if highlighted else _outline(), 10)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	label(column, title, 12).add_theme_color_override("font_color", muted())
	var metric := label(column, value, 17)
	metric.add_theme_font_override("font", strong)
	if value_color.a > 0:
		metric.add_theme_color_override("font_color", value_color)
	return column

func chip(parent: Node, text: String, icon: String, active := false) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tint := Color("#164340") if active and not Enterprise.light else surface_tone()
	var style := framed(tint, _outline(), 8)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var contents := row(panel)
	if not icon.is_empty():
		glyph(contents, icon, muted(), 15)
	var caption := label(contents, text, 12)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func artwork(parent: Node, texture: Texture2D, height: float) -> Panel:
	var panel := Panel.new()
	panel.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	panel.custom_minimum_size.y = height
	panel.add_theme_stylebox_override("panel", _style(surface_tone(), 11))
	parent.add_child(panel)
	var art_view := TextureRect.new()
	art_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_view.texture = texture
	art_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	panel.add_child(art_view)
	art_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return panel

func btn(parent: Node, txt: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = txt
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item.custom_minimum_size.y = 46
	item.pressed.connect(action)
	parent.add_child(item)
	bind_press(item)
	return item

func primary(item: Button, accent := "amber") -> Button:
	var gold := accent == "amber"
	var base := Color("#e9a437") if gold else (Color("#087d75") if Enterprise.light else Color("#168477"))
	var text_color := Color("#22190d") if gold else Color.WHITE
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var fill := base
		match state:
			"hover": fill = base.lightened(0.12)
			"pressed": fill = base.darkened(0.16)
			"focus": fill = Color.TRANSPARENT
			"disabled": fill = panel_tone()
		var edge := (Color("#ffc064") if gold else Color("#53c6ba")) if state != "disabled" else _outline()
		var style := framed(fill, edge, 11)
		if state == "normal":
			style.shadow_color = Color(0.89, 0.58, 0.12, 0.23) if gold else Color(0.03, 0.71, 0.65, 0.22)
			style.shadow_size = 7
		if state == "focus":
			style.set_border_width_all(2)
		item.add_theme_stylebox_override(state, style)
	item.add_theme_font_override("font", strong)
	for role in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		item.add_theme_color_override(role, text_color)
	return item

func action(parent: Node, txt: String, callback: Callable, enabled := true) -> Button:
	var button := btn(parent, txt, func():
		status.text = ""
		var result: Variant = callback.call()
		if status.text.is_empty():
			_toast("İşlem tamamlandı." if result != false else "İşlem yapılamadı. Koşulları kontrol et.")
		save_and_render(true))
	button.disabled = not enabled
	return button

func field(parent: Node, hint: String, value := "", limit := 32, numeric := false) -> LineEdit:
	var entry := LineEdit.new()
	entry.placeholder_text = hint
	entry.text = value
	entry.max_length = limit
	entry.custom_minimum_size.y = 46
	if numeric:
		entry.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	parent.add_child(entry)
	WebTextInput.bind(entry, hint, numeric)
	return entry

func amount(parent: Node, hint: String, value: int) -> LineEdit:
	return field(parent, hint, str(value), 9, true)

func art(parent: Node, kind: String, stage := 1.0, variant := "") -> void:
	var graphic := Visual.new()
	graphic.kind = kind
	graphic.stage = stage
	graphic.variant = variant
	parent.add_child(graphic)

func money(value: int) -> String:
	return UITheme.money(value)

func price(value: int) -> String:
	return "%s %s" % [money(value), "TL" if OS.has_feature("web") else "₺"]

func money_tone(value: int) -> Color:
	return (Color("#a72f34") if Enterprise.light else Color("#ff8690")) if value < 0 else (Color("#006b61") if Enterprise.light else ACCENT)

func save_and_render(keep_scroll := false) -> void:
	if initialized:
		_track_milestones()
	if not SaveManager.save_game(false):
		_toast("Kayıt başarısız: " + SaveManager.last_error)
	render(keep_scroll)

func _request_new_game() -> void:
	if not SaveManager.has_save() and not SaveManager.has_save(SaveManager.backup_path):
		_start_game()
		return
	var dialog := ConfirmationDialog.new()
	dialog.dialog_text = "Yeni oyun mevcut kaydın yerine geçecek."
	dialog.ok_button_text = "Yeni oyun başlat"
	dialog.cancel_button_text = "Vazgeç"
	add_child(dialog)
	dialog.confirmed.connect(_start_game)
	dialog.popup_centered(Vector2i(300, 130))

func _start_game() -> void:
	if not Enterprise.new_game(player_field.text, company_field.text, city):
		_toast("Oyuncu ve şirket adını yaz.")
		return
	_launch()

func _continue_game() -> void:
	if not SaveManager.load_game():
		_toast("Kayıt yüklenemedi: " + SaveManager.last_error)
		return
	if not City.is_selected():
		City.select(city)
	if not Enterprise.active():
		Enterprise.player = "Girişimci"
		Enterprise.company = Gym.gym_name
	_launch()

func _launch() -> void:
	status.text = ""
	activity.clear()
	activity_unread = false
	toast_queue.clear()
	toast_timer.stop()
	arrival_timer.stop()
	pending_applications = 0
	pending_buyers = 0
	Enterprise.plan.track_salon_steps()
	Enterprise.plan.track_growth()
	Clock.running = false
	Sim.start()
	Sim.paused = true
	initialized = true
	VehicleTrade.ensure_market()
	cards.selection.clear()
	tab = 0
	save_and_render()

func _overview() -> void:
	city_desk.render()
