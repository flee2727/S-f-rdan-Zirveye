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
var quests_button: Button
var settings_button: Button
var action_button: Button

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
	shop_button = UITheme.make_button(Loc.t("btn_shop"), 22, true, 200.0)
	salon_button = UITheme.make_button(Loc.t("btn_salon"), 20, false, 200.0)
	businesses_button = UITheme.make_button(Loc.t("btn_businesses"), 20, false, 200.0)
	vehicles_button = UITheme.make_button(Loc.t("btn_vehicles"), 20, false, 200.0)
	quests_button = UITheme.make_button(Loc.t("btn_quests"), 20, false, 200.0)
	settings_button = UITheme.make_button(Loc.t("btn_settings"), 20, false, 200.0)
	buttons.add_child(shop_button)
	buttons.add_child(salon_button)
	buttons.add_child(businesses_button)
	buttons.add_child(vehicles_button)
	buttons.add_child(quests_button)
	buttons.add_child(settings_button)

	fps_label = UITheme.make_label("", 16, UITheme.OK)
	fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fps_label.offset_left = -120.0
	fps_label.offset_top = 132.0
	fps_label.offset_right = -20.0
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.visible = false
	add_child(fps_label)

	shop_button.pressed.connect(func() -> void: Events.shop_requested.emit())
	salon_button.pressed.connect(func() -> void: Events.salon_requested.emit())
	businesses_button.pressed.connect(func() -> void: Events.businesses_requested.emit())
	vehicles_button.pressed.connect(func() -> void: Events.vehicles_requested.emit())
	quests_button.pressed.connect(func() -> void: Events.quests_requested.emit())
	settings_button.pressed.connect(func() -> void: Events.settings_requested.emit())

	action_button = UITheme.make_button(Loc.t("action_enter_vehicle"), 22, true, 240.0)
	action_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	action_button.offset_left = -120.0
	action_button.offset_right = 120.0
	action_button.offset_top = -104.0
	action_button.offset_bottom = -44.0
	action_button.visible = false
	action_button.pressed.connect(func() -> void: action_pressed.emit())
	add_child(action_button)

func _connect_events() -> void:
	Events.money_changed.connect(_on_money_changed)
	Events.reputation_changed.connect(_on_reputation_changed)
	Events.quest_progressed.connect(func(_id: String, _v: int, _t: int) -> void: refresh_quest())
	Events.quest_completed.connect(func(_id: String, _r: int) -> void: refresh_quest())
	Events.game_loaded.connect(refresh_quest)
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
		customers_label.text = Loc.tf("hud_customers", {
			"count": customer_manager.customers.size(),
			"max": customer_manager.max_customers(),
		})
	if _fps_visible:
		fps_label.text = "%d FPS" % int(Engine.get_frames_per_second())

func _on_money_changed(money: int, _delta: int) -> void:
	money_label.text = Loc.tf("label_money", {"money": UITheme.money(money)})

func _on_reputation_changed(value: float) -> void:
	reputation_label.text = Loc.tf("label_reputation_short", {"value": int(round(value))})

func refresh_money() -> void:
	_on_money_changed(GameState.money, 0)

func refresh_reputation() -> void:
	_on_reputation_changed(GameState.reputation)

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

