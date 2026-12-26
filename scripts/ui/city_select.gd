extends Control
## Şehir seçimi (Aşama 10). Türkiye haritası çizilir; şehir seçilince o şehrin kirası,
## talebi, personel maaşı ve başlangıç sermayesi gösterilir. Onaylanınca yönetim paneli açılır.

const TURKEY_OUTLINE := [
	Vector2(0.030, 0.320), Vector2(0.040, 0.300), Vector2(0.055, 0.278),
	Vector2(0.100, 0.220), Vector2(0.140, 0.186), Vector2(0.176, 0.172),
	Vector2(0.240, 0.170), Vector2(0.300, 0.148), Vector2(0.375, 0.066),
	Vector2(0.430, 0.060), Vector2(0.478, 0.070), Vector2(0.520, 0.120),
	Vector2(0.575, 0.186), Vector2(0.640, 0.206), Vector2(0.700, 0.193),
	Vector2(0.762, 0.150), Vector2(0.812, 0.146), Vector2(0.875, 0.186),
	Vector2(0.925, 0.260), Vector2(0.952, 0.360), Vector2(0.945, 0.546),
	Vector2(0.935, 0.693), Vector2(0.880, 0.712), Vector2(0.850, 0.706),
	Vector2(0.775, 0.720), Vector2(0.725, 0.746), Vector2(0.625, 0.773),
	Vector2(0.560, 0.786), Vector2(0.535, 0.840), Vector2(0.500, 0.786),
	Vector2(0.425, 0.826), Vector2(0.350, 0.853), Vector2(0.300, 0.830),
	Vector2(0.260, 0.786), Vector2(0.200, 0.826), Vector2(0.150, 0.780),
	Vector2(0.100, 0.733), Vector2(0.075, 0.626), Vector2(0.045, 0.560),
	Vector2(0.035, 0.466), Vector2(0.035, 0.386),
]

const CITY_ORDER := ["istanbul", "bursa", "izmir", "ankara", "konya", "antalya", "adana", "gaziantep", "samsun", "trabzon"]

var selected_city := ""
var _map: Control
var _detail_box: VBoxContainer
var _start_button: Button
var _continue_button: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	City.changed.connect(_refresh_details)
	_build()
	if City.is_selected():
		selected_city = City.selected
	elif not CITY_ORDER.is_empty():
		selected_city = String(CITY_ORDER[0])
	_refresh_details()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.065, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 20.0
	root.offset_top = 16.0
	root.offset_right = -20.0
	root.offset_bottom = -16.0
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	var header := VBoxContainer.new()
	header.add_theme_constant_override("separation", 2)
	header.add_child(UITheme.make_title(Loc.t("city_select_title"), 30))
	var hint := UITheme.make_label(Loc.t("city_select_hint"), 16, UITheme.TEXT_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(hint)
	root.add_child(header)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root.add_child(body)

	body.add_child(_build_map())
	body.add_child(_build_side())

func _build_map() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_SOFT, 18, 1))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.35
	var holder := VBoxContainer.new()
	panel.add_child(holder)
	var map := TurkeyMap.new()
	map.name = "Harita"
	map.city_picked.connect(_on_city_picked)
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.custom_minimum_size = Vector2(520.0, 340.0)
	holder.add_child(map)
	_map = map
	var legend := UITheme.make_label("Haritada bir şehre dokun veya sağdaki listeden seç.", 14, UITheme.TEXT_DIM)
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(legend)
	return panel

func _build_side() -> Control:
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(430.0, 0.0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	side.add_child(UITheme.make_label("ŞEHİRLER", 14, UITheme.TEXT_DIM))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	side.add_child(grid)
	for id in CITY_ORDER:
		var data := Balance.city_data(String(id))
		var button := UITheme.make_button(String(data.get("name", id)), 16)
		button.custom_minimum_size = Vector2(0.0, 44.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_city_picked.bind(String(id)))
		grid.add_child(button)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	_detail_box = VBoxContainer.new()
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_detail_box)

	_start_button = UITheme.make_button(Loc.t("city_open_gym"), 18, true)
	_start_button.custom_minimum_size = Vector2(0.0, 56.0)
	_start_button.pressed.connect(_start_game)
	side.add_child(_start_button)

	_continue_button = UITheme.make_button(Loc.t("btn_continue"), 17)
	_continue_button.custom_minimum_size = Vector2(0.0, 48.0)
	_continue_button.visible = SaveManager.has_save()
	_continue_button.pressed.connect(_continue_game)
	side.add_child(_continue_button)
	return side

func _on_city_picked(id: String) -> void:
	if not Balance.CITIES.has(id):
		return
	selected_city = id
	City.select(id)
	_refresh_details()

func _refresh_details() -> void:
	if _detail_box == null:
		return
	if _map != null:
		_map.set("selected_city", selected_city)
		_map.queue_redraw()
	for child in _detail_box.get_children():
		child.queue_free()
	if selected_city == "" or not Balance.CITIES.has(selected_city):
		return
	var data := Balance.city_data(selected_city)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_CARD, 14, 1))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(UITheme.make_title(String(data.get("name", selected_city)), 24))
	var desc := UITheme.make_label(String(data.get("desc", "")), 15, UITheme.TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(desc)
	box.add_child(_row(Loc.t("city_start_money"), UITheme.money(int(data.get("start_money", 0))), UITheme.OK))
	box.add_child(_row(Loc.t("city_rent"), "×%.2f" % float(data.get("rent_mult", 1.0)), UITheme.TEXT))
	box.add_child(_row(Loc.t("city_demand"), "×%.2f · %s" % [
		float(data.get("demand_mult", 1.0)), _demand_label(float(data.get("demand_mult", 1.0))),
	], UITheme.TEXT))
	box.add_child(_row(Loc.t("city_wage"), "×%.2f" % float(data.get("wage_mult", 1.0)), UITheme.TEXT))
	box.add_child(UITheme.make_label(
		"Günlük kira: %s · Üye aidatı %s ile başlar." % [
			UITheme.money(int(round(float(Balance.DAILY_RENT) * float(data.get("rent_mult", 1.0))))),
			UITheme.money(Balance.BASE_MONTHLY_FEE),
		], 14, UITheme.TEXT_DIM))
	_detail_box.add_child(card)
	if _start_button != null:
		_start_button.text = "%s · %s" % [
			Loc.t("city_open_gym"), UITheme.money(int(data.get("start_money", 0))),
		]

func _row(label_text: String, value_text: String, color: Color) -> Control:
	var row := HBoxContainer.new()
	var left := UITheme.make_label(label_text, 15, UITheme.TEXT_DIM)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	row.add_child(UITheme.make_label(value_text, 16, color))
	return row

func _demand_label(value: float) -> String:
	if value >= 1.25:
		return "çok yüksek"
	if value >= 1.05:
		return "yüksek"
	if value >= 0.9:
		return "orta"
	return "düşük"

## Yeni oyun: seçili şehirde temiz bir kayıtla yönetim paneline geçilir.
func _start_game() -> void:
	if not City.select(selected_city):
		return
	SaveManager.delete_save()
	GameState.reset()
	Gym.reset()
	Members.reset()
	Market.reset()
	Sim.reset()
	Staff.reset()
	Construction.reset()
	RealEstate.reset()
	Campaign.reset()
	Clock.reset()
	Quests.set_chain("management")
	Quests.reset()
	SaveManager.save_game(false)
	Events.city_selected.emit(City.selected)
	get_tree().change_scene_to_file("res://scenes/management.tscn")

func _continue_game() -> void:
	if not SaveManager.load_game():
		Events.toast.emit("Kayıt yüklenemedi.")
		return
	if not City.is_selected():
		City.select(selected_city)
		GameState.reset()
	get_tree().change_scene_to_file("res://scenes/management.tscn")

## Türkiye haritası: dış hat + şehir işaretleri çizilir, dokunmatik seçim yapılır.
class TurkeyMap extends Control:
	signal city_picked(id: String)

	var selected_city := ""

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func project(point: Vector2) -> Vector2:
		var area := _map_rect()
		return area.position + Vector2(point.x * area.size.x, point.y * area.size.y)

	func _map_rect() -> Rect2:
		var pad := 16.0
		var avail := size - Vector2(pad * 2.0, pad * 2.0)
		var ratio := avail.x / maxf(avail.y, 1.0)
		var target_ratio := 1.55
		var w := avail.x
		var h := w / target_ratio
		if h > avail.y:
			h = avail.y
			w = h * target_ratio
		return Rect2(Vector2((size.x - w) * 0.5, (size.y - h) * 0.5), Vector2(w, h))

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.12, 0.18, 1.0), true)
		var area := _map_rect()
		draw_rect(area.grow(10.0), Color(0.07, 0.13, 0.22, 1.0), true)
		var outline := PackedVector2Array()
		for point in TURKEY_OUTLINE:
			outline.append(project(point))
		draw_colored_polygon(outline, Color(0.20, 0.30, 0.24, 1.0))
		var closed := outline.duplicate()
		closed.append(outline[0])
		draw_polyline(closed, Color(0.45, 0.62, 0.50, 1.0), 2.0, true)
		for id in CITY_ORDER:
			var data := Balance.city_data(String(id))
			var pos := project(Vector2(data.get("map", Vector2(0.5, 0.5))))
			var chosen := String(id) == selected_city
			if chosen:
				draw_circle(pos, 12.0, Color(0.95, 0.36, 0.26, 0.5))
			draw_circle(pos, 7.0, Color(0.95, 0.36, 0.26, 1.0) if chosen else Color(0.95, 0.96, 0.98, 0.9))
			var label := String(data.get("name", id))
			draw_string(ThemeDB.fallback_font, pos + Vector2(12.0, 5.0), label,
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13,
				Color(1.0, 0.55, 0.45, 1.0) if chosen else Color(0.95, 0.96, 0.98, 0.95))

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_pick(event.position)
			accept_event()
		elif event is InputEventScreenTouch and event.pressed:
			_pick(event.position)
			accept_event()

	func _pick(at: Vector2) -> void:
		var best := ""
		var best_dist := 34.0
		for id in CITY_ORDER:
			var data := Balance.city_data(String(id))
			var pos := project(Vector2(data.get("map", Vector2(0.5, 0.5))))
			var dist := at.distance_to(pos)
			if dist < best_dist:
				best_dist = dist
				best = String(id)
		if best != "":
			city_picked.emit(best)
