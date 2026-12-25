class_name VehiclePanel
extends Control
## Araç galerisi: satın alma, sahip olunanları satma.

var manager: VehicleManager = null
var list_box: VBoxContainer
var money_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()
	Events.money_changed.connect(func(_m: int, _d: int) -> void:
		if visible:
			call_deferred("_rebuild")
	)
	Events.vehicle_purchased.connect(func(_t: String) -> void:
		if visible:
			call_deferred("_rebuild")
	)
	Events.vehicle_sold.connect(func(_t: String) -> void:
		if visible:
			call_deferred("_rebuild")
	)

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := UITheme.make_panel(UITheme.BG, 18)
	panel.custom_minimum_size = Vector2(940.0, 620.0)
	center.add_child(panel)
	var box := UITheme.vbox(12)
	UITheme.margin(panel, 22).add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	box.add_child(header)
	header.add_child(UITheme.make_title(Loc.t("vehicles_title"), 30))
	header.add_child(UITheme.spacer())
	money_label = UITheme.make_label("", 22, UITheme.ACCENT_SOFT)
	header.add_child(money_label)
	var close_button := UITheme.make_button(Loc.t("btn_close"), 18, false, 110.0)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	box.add_child(UITheme.make_label(Loc.t("vehicles_hint"), 16, UITheme.TEXT_DIM))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	list_box = UITheme.vbox(10)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list_box)

func open() -> void:
	_rebuild()
	visible = true

func close() -> void:
	visible = false

func is_open() -> bool:
	return visible

func _rebuild() -> void:
	if list_box == null:
		return
	for child in list_box.get_children():
		list_box.remove_child(child)
		child.queue_free()
	money_label.text = Loc.tf("label_money", {"money": UITheme.money(GameState.money)})
	for id in Balance.vehicle_ids():
		_add_card(String(id))

func _add_card(id: String) -> void:
	var data := Balance.vehicle_data(id)
	var owned := GameState.garage.has(id)
	var card := UITheme.make_panel(UITheme.BG_CARD if owned else UITheme.BG_SOFT, 12)
	list_box.add_child(card)
	var row := UITheme.hbox(16)
	UITheme.margin(card, 14).add_child(row)

	var info := UITheme.vbox(3)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	info.add_child(title_row)
	title_row.add_child(UITheme.make_label(String(data.get("name", id)), 22))
	if owned:
		title_row.add_child(UITheme.make_label(Loc.t("vehicle_owned"), 16, UITheme.OK))
	var desc := UITheme.make_label(String(data.get("desc", "")), 16, UITheme.TEXT_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc)
	info.add_child(UITheme.make_label(Loc.tf("vehicle_speed", {
		"speed": int(round(float(data.get("max_speed", 0.0)) * 3.6)),
	}), 16, UITheme.ACCENT_SOFT))
	info.add_child(UITheme.make_label(Loc.tf("vehicle_resale", {
		"value": UITheme.money(Balance.vehicle_resale_value(id)),
	}), 16, UITheme.TEXT_DIM))

	if owned:
		var vehicle := manager.owned_vehicle_of_type(id) if manager != null else null
		var actions := UITheme.vbox(8)
		row.add_child(actions)
		if vehicle != null:
			actions.add_child(UITheme.make_label(Loc.tf("hud_fuel", {"value": vehicle.fuel_percent()}), 16, UITheme.TEXT_DIM))
			actions.add_child(UITheme.make_label(Loc.tf("hud_damage", {"value": vehicle.condition_percent()}), 16, UITheme.TEXT_DIM))
			var refuel := UITheme.make_button(Loc.tf("vehicle_refuel", {
				"cost": UITheme.money(vehicle.refuel_cost()),
			}), 16, false, 210.0)
			refuel.disabled = vehicle.fuel >= Balance.FUEL_MAX - 0.5 or not GameState.can_afford(vehicle.refuel_cost())
			refuel.pressed.connect(func() -> void: vehicle.refuel())
			actions.add_child(refuel)
			var repair := UITheme.make_button(Loc.tf("vehicle_repair", {
				"cost": UITheme.money(vehicle.repair_cost()),
			}), 16, false, 210.0)
			repair.disabled = vehicle.repair_cost() <= 0 or not GameState.can_afford(vehicle.repair_cost())
			repair.pressed.connect(func() -> void: vehicle.repair())
			actions.add_child(repair)
		var sell := UITheme.make_button(Loc.tf("vehicle_sell", {
			"value": UITheme.money(Balance.vehicle_resale_value(id)),
		}), 18, false, 210.0)
		sell.pressed.connect(func() -> void:
			if vehicle != null:
				manager.sell(vehicle)
		)
		actions.add_child(sell)
		return
	var cost := int(data.get("price", 0))
	var buy := UITheme.make_button(Loc.tf("vehicle_buy", {"cost": UITheme.money(cost)}), 18, true, 210.0)
	buy.disabled = not GameState.can_afford(cost) or (manager != null and GameState.garage.size() >= manager.capacity())
	buy.pressed.connect(func() -> void:
		if manager != null:
			manager.purchase(id)
	)
	row.add_child(buy)
