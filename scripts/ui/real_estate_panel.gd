class_name RealEstatePanel
extends Control
## Emlak paneli (Aşama 4). Mülk satın alma, satma ve günlük kira özeti.

var list_box: VBoxContainer
var money_label: Label
var summary_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()
	Events.money_changed.connect(func(_m: int, _d: int) -> void:
		if visible:
			call_deferred("_rebuild")
	)
	Events.property_bought.connect(func(_id: String) -> void:
		if visible:
			call_deferred("_rebuild")
	)
	Events.property_sold.connect(func(_id: String) -> void:
		if visible:
			call_deferred("_rebuild")
	)
	Events.game_loaded.connect(func() -> void:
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
	header.add_child(UITheme.make_title(Loc.t("real_estate_title"), 30))
	header.add_child(UITheme.spacer())
	money_label = UITheme.make_label("", 22, UITheme.ACCENT_SOFT)
	header.add_child(money_label)
	var close_button := UITheme.make_button(Loc.t("btn_close"), 18, false, 110.0)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	box.add_child(UITheme.make_label(Loc.t("real_estate_hint"), 16, UITheme.TEXT_DIM))
	summary_label = UITheme.make_label("", 17, UITheme.OK)
	box.add_child(summary_label)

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
	summary_label.text = Loc.tf("property_summary", {
		"count": RealEstate.total_owned(),
		"rent": UITheme.money(RealEstate.daily_rent()),
		"value": UITheme.money(RealEstate.portfolio_value()),
	})
	for id in Balance.property_ids():
		_add_card(String(id))

func _add_card(id: String) -> void:
	var data := Balance.property_data(id)
	var owned := RealEstate.count(id)
	var card := UITheme.make_panel(UITheme.BG_CARD if owned > 0 else UITheme.BG_SOFT, 12)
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
	if owned > 0:
		title_row.add_child(UITheme.make_label(Loc.tf("property_owned", {
			"count": owned,
			"max": int(data.get("max", 0)),
		}), 16, UITheme.OK))
	var desc := UITheme.make_label(String(data.get("desc", "")), 16, UITheme.TEXT_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc)
	info.add_child(UITheme.make_label(Loc.tf("property_rent", {
		"rent": UITheme.money(int(data.get("rent", 0))),
	}), 16, UITheme.ACCENT_SOFT))

	var actions := UITheme.vbox(8)
	row.add_child(actions)
	var buy := UITheme.make_button(Loc.tf("property_buy", {
		"cost": UITheme.money(int(data.get("price", 0))),
	}), 18, true, 210.0)
	buy.disabled = owned >= int(data.get("max", 0)) or not GameState.can_afford(int(data.get("price", 0)))
	buy.pressed.connect(func() -> void: RealEstate.buy(id))
	actions.add_child(buy)
	if owned > 0:
		var sell := UITheme.make_button(Loc.tf("property_sell", {
			"value": UITheme.money(Balance.property_resale_value(id)),
		}), 18, false, 210.0)
		sell.pressed.connect(func() -> void: RealEstate.sell(id))
		actions.add_child(sell)
