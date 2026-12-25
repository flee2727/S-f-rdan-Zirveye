class_name SalonPanel
extends Control
## Salon yönetimi: ekipman bakımı ve personel işe alma.

var equipment_manager: EquipmentManager = null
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
	Events.equipment_repaired.connect(func(_t: String) -> void:
		if visible:
			call_deferred("_rebuild")
	)
	Events.staff_hired.connect(func(_id: String) -> void:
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
	panel.custom_minimum_size = Vector2(960.0, 640.0)
	center.add_child(panel)
	var box := UITheme.vbox(12)
	UITheme.margin(panel, 22).add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	box.add_child(header)
	header.add_child(UITheme.make_title(Loc.t("salon_title"), 30))
	header.add_child(UITheme.spacer())
	money_label = UITheme.make_label("", 22, UITheme.ACCENT_SOFT)
	header.add_child(money_label)
	var close_button := UITheme.make_button(Loc.t("btn_close"), 18, false, 110.0)
	close_button.pressed.connect(close)
	header.add_child(close_button)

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
	_build_equipment_section()
	_build_staff_section()

func _section(title: String) -> void:
	var label := UITheme.make_label(title, 22, UITheme.TEXT)
	list_box.add_child(label)

func _build_equipment_section() -> void:
	_section(Loc.t("salon_equipment"))
	var items: Array = equipment_manager.equipment_list if equipment_manager != null else []
	if items.is_empty():
		list_box.add_child(UITheme.make_label(Loc.t("salon_no_equipment"), 16, UITheme.TEXT_DIM))
		return
	for equipment in items:
		var card := UITheme.make_panel(UITheme.BG_CARD, 12)
		list_box.add_child(card)
		var row := UITheme.hbox(14)
		UITheme.margin(card, 12).add_child(row)

		var info := UITheme.vbox(4)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 10)
		info.add_child(title_row)
		title_row.add_child(UITheme.make_label(equipment.equipment_name(), 21))
		var condition_color := UITheme.OK
		if equipment.is_broken():
			condition_color = UITheme.BAD
		elif equipment.condition < Balance.LOW_CONDITION:
			condition_color = Color(0.95, 0.72, 0.2)
		var condition_text := Loc.tf("salon_condition", {"value": equipment.condition_percent()})
		if equipment.is_broken():
			condition_text = Loc.t("salon_broken")
		title_row.add_child(UITheme.make_label(condition_text, 17, condition_color))

		var bar := ProgressBar.new()
		bar.max_value = Balance.CONDITION_MAX
		bar.value = equipment.condition
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0.0, 14.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(bar)

		var cost: int = equipment.repair_cost()
		var repair := UITheme.make_button(
			Loc.tf("salon_repair", {"cost": UITheme.money(cost)}) if cost > 0 else Loc.t("salon_repair_full"),
			18, true, 190.0
		)
		repair.disabled = cost <= 0 or not GameState.can_afford(cost)
		repair.pressed.connect(func() -> void: equipment.repair())
		row.add_child(repair)

func _build_staff_section() -> void:
	_section(Loc.t("salon_staff"))
	for id in Balance.staff_ids():
		var staff_id := String(id)
		var data := Balance.staff_data(staff_id)
		var hired := Staff.is_hired(staff_id)
		var card := UITheme.make_panel(UITheme.BG_CARD if not hired else UITheme.BG_SOFT, 12)
		list_box.add_child(card)
		var row := UITheme.hbox(14)
		UITheme.margin(card, 12).add_child(row)
		var info := UITheme.vbox(3)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(UITheme.make_label(String(data.get("name", staff_id)), 21))
		var desc := UITheme.make_label(String(data.get("desc", "")), 16, UITheme.TEXT_DIM)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(desc)
		info.add_child(UITheme.make_label(
			Loc.tf("staff_wage", {"wage": int(data.get("daily_wage", 0))}), 16, UITheme.ACCENT_SOFT))

		var hire := UITheme.make_button(
			Loc.t("staff_hired_label") if hired else Loc.tf("staff_hire", {"cost": UITheme.money(int(data.get("hire_cost", 0)))}),
			18, not hired, 200.0
		)
		hire.disabled = hired or not GameState.can_afford(int(data.get("hire_cost", 0)))
		hire.pressed.connect(func() -> void: Staff.hire(staff_id))
		row.add_child(hire)
