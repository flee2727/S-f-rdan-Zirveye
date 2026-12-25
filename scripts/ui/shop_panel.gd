class_name ShopPanel
extends Control
## Ekipman mağazası. Satın alma anında para düşer, yerleştirme modu başlar.

var manager: EquipmentManager = null

var list_box: VBoxContainer
var money_label: Label
var buy_buttons: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()
	Events.money_changed.connect(func(_m: int, _d: int) -> void: _refresh_affordability())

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
	panel.custom_minimum_size = Vector2(1000.0, 620.0)
	center.add_child(panel)
	var box := UITheme.vbox(12)
	UITheme.margin(panel, 22).add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	box.add_child(header)
	header.add_child(UITheme.make_title(Loc.t("shop_title"), 30))
	header.add_child(UITheme.spacer())
	money_label = UITheme.make_label("", 22, UITheme.ACCENT_SOFT)
	header.add_child(money_label)
	var close_button := UITheme.make_button(Loc.t("btn_close"), 18, false, 110.0)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	box.add_child(UITheme.make_label(Loc.t("shop_hint"), 16, UITheme.TEXT_DIM))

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
	for child in list_box.get_children():
		child.queue_free()
	buy_buttons.clear()
	money_label.text = Loc.tf("label_money", {"money": UITheme.money(GameState.money)})
	for type in Balance.EQUIPMENT.keys():
		_add_card(String(type))
	_refresh_affordability()

func _add_card(type: String) -> void:
	var data := Balance.equipment_data(type)
	var price := int(data.get("price", 0))
	var card := UITheme.make_panel(UITheme.BG_CARD, 12)
	list_box.add_child(card)
	var row := UITheme.hbox(16)
	UITheme.margin(card, 14).add_child(row)

	var info := UITheme.vbox(3)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UITheme.make_label(String(data.get("name", type)), 24))
	var desc := UITheme.make_label(String(data.get("desc", "")), 16, UITheme.TEXT_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc)
	var meta := "%s  •  %s  •  %s" % [
		Loc.tf("shop_income", {"income": int(data.get("income", 0))}),
		Loc.tf("shop_capacity", {"capacity": int(data.get("capacity", 1))}),
		Loc.tf("shop_owned", {"count": _owned_count(type)}),
	]
	info.add_child(UITheme.make_label(meta, 15, UITheme.ACCENT_SOFT))

	var price_label := UITheme.make_label("₺%s" % UITheme.money(price), 22, UITheme.TEXT)
	row.add_child(price_label)

	var buy := UITheme.make_button(Loc.t("btn_buy"), 19, true, 150.0)
	buy.pressed.connect(func() -> void: _buy(type))
	row.add_child(buy)
	buy_buttons[type] = buy

func _buy(type: String) -> void:
	if manager == null:
		return
	if manager.purchase(type):
		close()

func _refresh_affordability() -> void:
	if not visible:
		return
	money_label.text = Loc.tf("label_money", {"money": UITheme.money(GameState.money)})
	for type in buy_buttons.keys():
		var button: Button = buy_buttons[type]
		var price := Balance.equipment_price(String(type))
		button.disabled = not GameState.can_afford(price) or not GameState.pending_equipment.is_empty()
		button.text = Loc.t("btn_buy") if GameState.can_afford(price) else Loc.t("shop_not_enough")

func _owned_count(type: String) -> int:
	if manager == null:
		return 0
	var count := 0
	for e in manager.equipment_list:
		if e.type == type:
			count += 1
	return count

