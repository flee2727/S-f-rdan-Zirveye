extends Control

const Pages = preload("res://scripts/mobile/sector_pages.gd")
const Visual = preload("res://scripts/mobile/visual.gd")
const CityMap = preload("res://scripts/ui/city_select.gd")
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
var transition: Tween

func _ready() -> void:
	Clock.running = false
	SaveManager.autosave_enabled = false
	pages = Pages.new(self)
	Events.toast.connect(_toast)
	render()

func _toast(message: String) -> void:
	if is_instance_valid(status):
		status.text = message

func _style(color: Color, radius: int = 12) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box

func _colors() -> void:
	var light := Enterprise.light
	var ink := Color("#152724") if light else Color("#f4faf7")
	var surface := Color("#ffffff") if light else Color("#212929")
	var style := Theme.new()
	style.default_font_size = 16
	style.set_color("font_color", "Label", ink)
	style.set_color("font_color", "Button", ink)
	style.set_color("font_hover_color", "Button", ink)
	style.set_color("font_pressed_color", "Button", ink)
	style.set_color("font_disabled_color", "Button", ink.darkened(0.25) if light else ink.darkened(0.45))
	style.set_color("font_color", "LineEdit", ink)
	style.set_color("font_placeholder_color", "LineEdit", Color("#758981"))
	for kind in ["Button", "OptionButton", "LineEdit"]:
		style.set_stylebox("normal", kind, _style(surface))
		style.set_stylebox("hover", kind, _style(surface.lerp(Color("#11b984"), 0.2)))
		style.set_stylebox("pressed", kind, _style(surface.lerp(Color("#11b984"), 0.35)))
		style.set_stylebox("disabled", kind, _style(surface))
	var focus := _style(Color.TRANSPARENT)
	focus.set_border_width_all(2)
	focus.border_color = Color("#16b986")
	style.set_stylebox("focus", "Button", focus)
	theme = style

func render(keep_scroll := false) -> void:
	if transition and transition.is_valid():
		transition.kill()
	var offset := scroller.scroll_vertical if keep_scroll and is_instance_valid(scroller) else 0
	var message := status.text if is_instance_valid(status) else ""
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_colors()
	var bg := ColorRect.new()
	bg.color = Color("#eaf1ee") if Enterprise.light else Color("#141a1a")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	shell = VBoxContainer.new()
	shell.add_theme_constant_override("separation", 9)
	margin.add_child(shell)
	var header := row(shell)
	var brand := label(header, "Sıfırdan Zirveye", 23)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if initialized:
		btn(header, "☀" if not Enterprise.light else "☾", func():
			Enterprise.light = not Enterprise.light
			save_and_render(true))
	scroller = ScrollContainer.new()
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(scroller)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroller.add_child(body)
	status = label(shell, message, 13)
	status.max_lines_visible = 2
	if not initialized:
		_onboarding()
	else:
		var nav := row(shell)
		for i in range(TABS.size()):
			var button := btn(nav, TABS[i], func():
				tab = i
				status.text = ""
				render())
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.add_theme_font_size_override("font_size", 14)
			if tab == i:
				primary(button)
		match tab:
			0: _overview()
			1: pages.gym()
			2: pages.market_page()
			3: pages.holding()
		scroller.set_deferred("scroll_vertical", offset)
	body.modulate.a = 0.65
	transition = create_tween()
	transition.tween_property(body, "modulate:a", 1.0, 0.15)

func label(parent: Node, txt: String, font_size := 16) -> Label:
	var item := Label.new()
	item.text = txt
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size", font_size)
	parent.add_child(item)
	return item

func row(parent: Node) -> HBoxContainer:
	var item := HBoxContainer.new()
	item.add_theme_constant_override("separation", 6)
	parent.add_child(item)
	return item

func box(parent: Node, title: String, text := "") -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color("#ffffff") if Enterprise.light else Color("#212929")))
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	panel.add_child(column)
	label(column, title, 19)
	if not text.is_empty():
		label(column, text, 15)
	return column

func btn(parent: Node, txt: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = txt
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item.custom_minimum_size.y = 46
	item.pressed.connect(action)
	parent.add_child(item)
	return item

func primary(item: Button) -> Button:
	for state in ["normal", "hover", "pressed", "focus"]:
		item.add_theme_stylebox_override(state, _style(Color("#087c59") if state == "normal" else Color("#0c9369")))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		item.add_theme_color_override(state, Color.WHITE)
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

func field(parent: Node, hint: String, value := "", limit := 32) -> LineEdit:
	var entry := LineEdit.new()
	entry.placeholder_text = hint
	entry.text = value
	entry.max_length = limit
	entry.custom_minimum_size.y = 46
	parent.add_child(entry)
	return entry

func amount(parent: Node, hint: String, value: int) -> LineEdit:
	var entry := field(parent, hint, str(value), 9)
	entry.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	return entry

func art(parent: Node, kind: String, stage := 1.0, variant := "") -> void:
	var graphic := Visual.new()
	graphic.kind = kind
	graphic.stage = stage
	graphic.variant = variant
	parent.add_child(graphic)

func money(value: int) -> String:
	return UITheme.money(value)

func save_and_render(keep_scroll := false) -> void:
	if not SaveManager.save_game(false):
		_toast("Kayıt başarısız: " + SaveManager.last_error)
	render(keep_scroll)

func _onboarding() -> void:
	var intro := box(body, "Şirketini kur", "Türkiye'de küçük bir spor salonuyla başla.")
	player_field = field(intro, "Oyuncu adı")
	company_field = field(intro, "Şirket adı")
	var location := box(body, "Başlangıç şehri")
	var map := CityMap.TurkeyMap.new()
	map.custom_minimum_size.y = 225
	map.selected_city = city
	location.add_child(map)
	city_picker = OptionButton.new()
	city_picker.custom_minimum_size.y = 46
	location.add_child(city_picker)
	var ids := Balance.city_ids()
	for id in ids:
		city_picker.add_item(String(Balance.city_data(id).name))
	city_picker.select(ids.find(city))
	var details := label(location, "")
	var update := func(id: String):
		city = id
		var data := Balance.city_data(id)
		details.text = "%s\nSermaye %s\nKira ×%.2f  ·  Maaş ×%.2f  ·  Talep ×%.2f" % [
			data.desc, money(data.start_money), data.rent_mult, data.wage_mult, data.demand_mult]
		map.selected_city = city
		map.queue_redraw()
		city_picker.select(ids.find(city))
	update.call(city)
	map.city_picked.connect(update)
	city_picker.item_selected.connect(func(index: int): update.call(ids[index]))
	var existing := SaveManager.has_save() or SaveManager.has_save(SaveManager.backup_path)
	if existing:
		primary(btn(body, "Kaldığın yerden devam et", _continue_game))
	btn(body, "Yeni oyun başlat", func():
		if not existing:
			_start_game()
			return
		var dialog := ConfirmationDialog.new()
		dialog.dialog_text = "Yeni oyun mevcut kaydın yerine geçecek."
		dialog.ok_button_text = "Yeni oyun başlat"
		dialog.cancel_button_text = "Vazgeç"
		add_child(dialog)
		dialog.confirmed.connect(_start_game)
		dialog.popup_centered(Vector2i(300, 130)))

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
	Clock.running = false
	Sim.start()
	Sim.paused = true
	initialized = true
	tab = 0
	save_and_render()

func _overview() -> void:
	var hero := box(body, Enterprise.company, "%s  ·  %s  ·  %d. gün" % [City.city_name(), Enterprise.season(), Clock.day])
	label(hero, "TOPLAM NAKİT", 13)
	label(hero, money(GameState.money), 37)
	label(hero, "Şirket değeri  %s" % money(Enterprise.net_worth()))
	var blocked := Enterprise.arrears > 0 and Enterprise.net_worth() <= 0
	primary(action(hero, "İflas · Gün ilerletilemiyor" if blocked else "Günü kapat ve ilerlet", Enterprise.advance_day, not blocked))
	var report := Enterprise.daily_report
	var financial := box(body, "Gün sonu raporu")
	if report.is_empty():
		label(financial, "İlk rapor gün kapanışında hazırlanır.")
	else:
		label(financial, "%d. gün  ·  Net nakit %s" % [report.day, money(report.net)], 19)
		label(financial, "Gelir %s  ·  Gider %s" % [money(report.income), money(report.expense)])
		var graph := Visual.new()
		graph.kind = "chart"
		graph.values = Enterprise.history
		financial.add_child(graph)
	var projects := 0
	for project in Contractor.projects:
		if not String(project.project_id).is_empty() and not Contractor.is_completed(project):
			projects += 1
	box(body, "Portföy", "Varlıklar %s\n%d aktif işletme  ·  %d devam eden proje\n%d üyelik başvurusu  ·  %d satılık araç\nVadesi geçmiş borç %s" % [
		money(Enterprise.net_worth() - GameState.money + Enterprise.arrears),
		Business.unlocked_count() + Enterprise.branches.size(), projects, Members.prospects.size(),
		VehicleTrade.inventory.filter(func(item): return int(item.get("ask", 0)) > 0).size(), money(Enterprise.arrears)])
	box(body, "Piyasa bülteni", "Birikimli enflasyon %+.1f%%\nAraç endeksi %.1f  ·  Malzeme endeksi %.1f" % [
		(Enterprise.inflation() - 1.0) * 100, Enterprise.car_index() * 100, Enterprise.materials() * 100])
