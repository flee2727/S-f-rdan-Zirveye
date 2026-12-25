class_name GameHUD
extends Control
## Üst bilgi çubuğu (para, gün/saat, itibar, müşteri), görev takipçisi ve ana butonlar.
## Tüm metinler Türkçedir ve Loc üzerinden gelir.

var customer_manager: CustomerManager = null

var money_label: Label
var time_label: Label
var reputation_label: Label
var customers_label: Label
var status_label: Label
var quest_title: Label
var quest_desc: Label
var quest_progress: Label
var fps_label: Label
var shop_button: Button
var salon_button: Button
var businesses_button: Button
var vehicles_button: Button
var construction_button: Button
var real_estate_button: Button
var quests_button: Button
var settings_button: Button
var action_button: Button

var district_label: Label
var level_label: Label
var xp_bar: ProgressBar
var daily_label: Label
var daily_bar: ProgressBar
var streak_label: Label
var drive_panel: PanelContainer
var drive_speed: Label
var drive_gear: Label
var drive_fuel: Label
var drive_damage: Label
var player: PlayerController = null

var _fps_visible := false
var _update_accum := 0.0

signal action_pressed

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	_connect_events()
	refresh_quest()
	refresh_money()
	refresh_reputation()

func _build() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 18.0
	root.offset_top = 16.0
	root.offset_right = -18.0
	root.offset_bottom = -16.0
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 12)
	root.add_child(top_row)

	# --- sol: para / zaman / itibar
	var stats_panel := UITheme.make_panel(UITheme.BG, 16)
	stats_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_row.add_child(stats_panel)
	var stats_box := UITheme.vbox(2)
	UITheme.margin(stats_panel, 12).add_child(stats_box)
	money_label = UITheme.make_label("₺0", 30, UITheme.TEXT)
	stats_box.add_child(money_label)
	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 14)
	stats_box.add_child(sub_row)
	time_label = UITheme.make_label("Gün 1 • 08:00", 17, UITheme.TEXT_DIM)
	sub_row.add_child(time_label)
	reputation_label = UITheme.make_label("İtibar 0", 17, UITheme.ACCENT_SOFT)
	sub_row.add_child(reputation_label)
	customers_label = UITheme.make_label("Müşteri 0/3", 17, UITheme.TEXT_DIM)
	sub_row.add_child(customers_label)
	district_label = UITheme.make_label("", 17, UITheme.ACCENT_SOFT)
	stats_box.add_child(district_label)
	var level_row := HBoxContainer.new()
	level_row.add_theme_constant_override("separation", 8)
	stats_box.add_child(level_row)
	level_label = UITheme.make_label("Sv 1", 17, UITheme.TEXT)
	level_label.custom_minimum_size = Vector2(48.0, 0.0)
	level_row.add_child(level_label)
	xp_bar = _make_bar(UITheme.ACCENT, 148.0, 8.0)
	level_row.add_child(xp_bar)
	streak_label = UITheme.make_label("", 16, UITheme.OK)
	level_row.add_child(streak_label)

	var daily_row := HBoxContainer.new()
	daily_row.add_theme_constant_override("separation", 8)
	stats_box.add_child(daily_row)
	daily_label = UITheme.make_label("", 16, UITheme.TEXT_DIM)
	daily_label.custom_minimum_size = Vector2(210.0, 0.0)
	daily_row.add_child(daily_label)
	daily_bar = _make_bar(UITheme.OK, 88.0, 8.0)
	daily_row.add_child(daily_bar)
	status_label = UITheme.make_label("", 16, UITheme.BAD)
	stats_box.add_child(status_label)

	top_row.add_child(UITheme.spacer())

	# --- sağ: görev takipçisi
	var quest_panel := UITheme.make_panel(UITheme.BG, 16)
	quest_panel.custom_minimum_size = Vector2(340.0, 0.0)
	quest_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_row.add_child(quest_panel)
	var quest_box := UITheme.vbox(2)
	UITheme.margin(quest_panel, 12).add_child(quest_box)
	var quest_header := UITheme.make_label("GÖREV", 14, UITheme.TEXT_DIM)
	quest_box.add_child(quest_header)
	quest_title = UITheme.make_label("", 22, UITheme.TEXT)
	quest_box.add_child(quest_title)
	quest_desc = UITheme.make_label("", 15, UITheme.TEXT_DIM)
	quest_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_desc.custom_minimum_size = Vector2(300.0, 0.0)
	quest_box.add_child(quest_desc)
	quest_progress = UITheme.make_label("", 16, UITheme.OK)
	quest_box.add_child(quest_progress)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(spacer)

	# --- alt sağ: butonlar
	var bottom_row := HBoxContainer.new()
	bottom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_row.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(bottom_row)
	var buttons := UITheme.vbox(10)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_row.add_child(buttons)
	shop_button = UITheme.make_button(Loc.t("btn_shop"), 22, true, 420.0)
	salon_button = UITheme.make_button(Loc.t("btn_salon"), 19, false, 200.0)
	businesses_button = UITheme.make_button(Loc.t("btn_businesses"), 19, false, 200.0)
	vehicles_button = UITheme.make_button(Loc.t("btn_vehicles"), 19, false, 200.0)
	construction_button = UITheme.make_button(Loc.t("btn_construction"), 19, false, 200.0)
	real_estate_button = UITheme.make_button(Loc.t("btn_real_estate"), 19, false, 200.0)
	quests_button = UITheme.make_button(Loc.t("btn_quests"), 19, false, 200.0)
	settings_button = UITheme.make_button(Loc.t("btn_settings"), 19, false, 200.0)
	buttons.add_child(shop_button)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.add_child(grid)
	grid.add_child(salon_button)
	grid.add_child(businesses_button)
	grid.add_child(vehicles_button)
	grid.add_child(construction_button)
	grid.add_child(real_estate_button)
	grid.add_child(quests_button)
	grid.add_child(settings_button)

	fps_label = UITheme.make_label("", 16, UITheme.OK)
	fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fps_label.offset_left = -190.0
	fps_label.offset_top = 132.0
	fps_label.offset_right = -20.0
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.visible = false
	add_child(fps_label)

	shop_button.pressed.connect(func() -> void: Events.shop_requested.emit())
	salon_button.pressed.connect(func() -> void: Events.salon_requested.emit())
	businesses_button.pressed.connect(func() -> void: Events.businesses_requested.emit())
	vehicles_button.pressed.connect(func() -> void: Events.vehicles_requested.emit())
	construction_button.pressed.connect(func() -> void: Events.construction_requested.emit())
	real_estate_button.pressed.connect(func() -> void: Events.real_estate_requested.emit())
	quests_button.pressed.connect(func() -> void: Events.quests_requested.emit())
	settings_button.pressed.connect(func() -> void: Events.settings_requested.emit())

	_build_drive_panel()

	action_button = UITheme.make_button(Loc.t("action_enter_vehicle"), 22, true, 240.0)
	action_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	action_button.offset_left = -120.0
	action_button.offset_right = 120.0
	action_button.offset_top = -104.0
	action_button.offset_bottom = -44.0
	action_button.visible = false
	action_button.pressed.connect(func() -> void: action_pressed.emit())
	add_child(action_button)

## Sürüş bilgisi: vites, hız, yakıt ve hasar.
func _build_drive_panel() -> void:
	drive_panel = PanelContainer.new()
	drive_panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG, 14))
	drive_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	drive_panel.offset_left = -230.0
	drive_panel.offset_right = 230.0
	drive_panel.offset_top = 16.0
	drive_panel.offset_bottom = 104.0
	drive_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drive_panel.visible = false
	add_child(drive_panel)
	var box := UITheme.vbox(2)
	UITheme.margin(drive_panel, 10).add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	drive_gear = UITheme.make_label("N", 24, UITheme.ACCENT_SOFT)
	drive_speed = UITheme.make_label("0 km/s", 24, UITheme.TEXT)
	row.add_child(drive_gear)
	row.add_child(drive_speed)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 16)
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row2)
	drive_fuel = UITheme.make_label("", 16, UITheme.TEXT_DIM)
	drive_damage = UITheme.make_label("", 16, UITheme.TEXT_DIM)
	row2.add_child(drive_fuel)
	row2.add_child(drive_damage)

func _make_bar(color: Color, width: float, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.value = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(width, height)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1.0, 1.0, 1.0, 0.12)
	bg.set_corner_radius_all(int(height * 0.5))
	bar.add_theme_stylebox_override("background", bg)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(int(height * 0.5))
	bar.add_theme_stylebox_override("fill", fill)
	return bar
func _connect_events() -> void:
	Events.money_changed.connect(_on_money_changed)
	Events.reputation_changed.connect(_on_reputation_changed)
	Events.quest_progressed.connect(func(_id: String, _v: int, _t: int) -> void: refresh_quest())
	Events.quest_completed.connect(func(_id: String, _r: int) -> void: refresh_quest())
	Events.game_loaded.connect(refresh_quest)
	Events.game_loaded.connect(refresh_progress)
	Events.xp_gained.connect(func(_a: int) -> void: refresh_progress())
	Events.level_up.connect(func(_l: int) -> void: refresh_progress())
	Events.daily_goal_completed.connect(func(_r: int) -> void: refresh_progress())
	Events.customer_served.connect(func(_i: int) -> void: refresh_progress())
	Events.day_changed.connect(func(_d: int) -> void: refresh_progress())
	Events.placement_started.connect(func(_t: String) -> void: set_buttons_enabled(false))
	Events.placement_ended.connect(func(_ok: bool) -> void: set_buttons_enabled(true))

func _process(delta: float) -> void:
	_update_accum += delta
	if _update_accum < 0.25:
		return
	_update_accum = 0.0
	time_label.text = "%s • %s" % [Clock.day_label(), Clock.time_string()]
	status_label.text = "" if Clock.is_open() else Loc.t("hud_closed")
	if customer_manager != null:
		var text := Loc.tf("hud_customers", {
			"count": customer_manager.customers.size(),
			"max": customer_manager.max_customers(),
		})
		var queue := customer_manager.queue_length()
		if queue > 0:
			text += "  " + Loc.tf("hud_queue", {"count": queue})
		customers_label.text = text
	_update_district()
	_update_drive()
	refresh_progress()
	if _fps_visible:
		var fps := int(Engine.get_frames_per_second())
		var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var objs := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		fps_label.text = "%d FPS\n%d çizim\n%d nesne" % [fps, draws, objs]

func _update_district() -> void:
	if district_label == null or player == null:
		return
	var pos := player.global_position
	if player.vehicle != null:
		pos = player.vehicle.global_position
	else:
		var inside := WorldLayout.building_at(pos)
		if not inside.is_empty():
			district_label.text = Loc.tf("hud_inside_building", {
				"name": String(WorldLayout.building_data(inside).get("name", inside)),
			})
			return
	var district := Balance.district_at(pos.x)
	district_label.text = Loc.tf("hud_district", {"name": Balance.district_name(district)})

func _update_drive() -> void:
	if drive_panel == null:
		return
	var vehicle: Vehicle = player.vehicle if player != null else null
	if vehicle == null:
		drive_panel.visible = false
		return
	drive_panel.visible = true
	drive_gear.text = Loc.tf("hud_gear", {"gear": vehicle.gear_string()})
	drive_speed.text = Loc.tf("hud_speed", {"speed": int(round(vehicle.speed_kmh()))})
	drive_fuel.text = Loc.tf("hud_fuel", {"value": vehicle.fuel_percent()})
	drive_damage.text = Loc.tf("hud_damage", {"value": vehicle.condition_percent()})

func _on_money_changed(money: int, _delta: int) -> void:
	money_label.text = Loc.tf("label_money", {"money": UITheme.money(money)})

func _on_reputation_changed(value: float) -> void:
	reputation_label.text = Loc.tf("label_reputation_short", {"value": int(round(value))})

func refresh_money() -> void:
	_on_money_changed(GameState.money, 0)

func refresh_reputation() -> void:
	_on_reputation_changed(GameState.reputation)

func refresh_progress() -> void:
	if level_label == null:
		return
	level_label.text = Loc.tf("hud_level", {"level": Progress.level})
	xp_bar.value = Progress.level_ratio()
	streak_label.text = "" if Progress.streak < 2 else Loc.tf("hud_streak", {"count": Progress.streak})
	daily_label.text = Loc.tf("hud_daily_%s" % Progress.daily_kind, {
		"value": Progress.daily_progress,
		"target": Progress.daily_target,
	})
	daily_bar.value = Progress.daily_ratio()
	daily_label.modulate = Color(1.0, 1.0, 1.0, 0.5) if Progress.daily_claimed else Color(1, 1, 1, 1)
func refresh_quest() -> void:
	var quest := Quests.current()
	if quest.is_empty():
		quest_title.text = Loc.t("quests_title")
		quest_desc.text = Loc.t("quests_all_done")
		quest_progress.text = ""
		return
	var id: String = quest["id"]
	quest_title.text = String(quest.get("title", ""))
	quest_desc.text = String(quest.get("desc", ""))
	var target := int(quest.get("target", 1))
	var value := mini(Quests.progress_of(id), target)
	quest_progress.text = "%s  •  %s" % [
		Loc.tf("quest_progress", {"value": value, "target": target}),
		Loc.tf("quest_reward", {"reward": int(quest.get("reward", 0))}),
	]

func set_buttons_enabled(enabled: bool) -> void:
	shop_button.disabled = not enabled
	salon_button.disabled = not enabled
	businesses_button.disabled = not enabled
	vehicles_button.disabled = not enabled
	construction_button.disabled = not enabled
	real_estate_button.disabled = not enabled
	quests_button.disabled = not enabled
	settings_button.disabled = not enabled

func show_action(text: String) -> void:
	action_button.text = text
	action_button.visible = true

func hide_action() -> void:
	action_button.visible = false

func set_fps_visible(value: bool) -> void:
	_fps_visible = value
	fps_label.visible = value

