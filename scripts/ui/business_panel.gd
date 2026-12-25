class_name BusinessPanel
extends Control
## Şehirdeki işletmeler: kilitli işletmeleri açar, günlük pasif geliri gösterir.

var list_box: VBoxContainer
var money_label: Label
var reputation_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()
	Events.money_changed.connect(func(_m: int, _d: int) -> void:
		if visible:
			call_deferred("_rebuild")
	)
	Events.reputation_changed.connect(func(_v: float) -> void:
		if visible:
			call_deferred("_rebuild")
	)
	Events.business_unlocked.connect(func(_id: String) -> void:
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
	panel.custom_minimum_size = Vector2(940.0, 600.0)
	center.add_child(panel)
	var box := UITheme.vbox(12)
	UITheme.margin(panel, 22).add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	box.add_child(header)
	header.add_child(UITheme.make_title(Loc.t("businesses_title"), 30))
	header.add_child(UITheme.spacer())
	money_label = UITheme.make_label("", 22, UITheme.ACCENT_SOFT)
	header.add_child(money_label)
	reputation_label = UITheme.make_label("", 20, UITheme.TEXT_DIM)
	header.add_child(reputation_label)
	var close_button := UITheme.make_button(Loc.t("btn_close"), 18, false, 110.0)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	box.add_child(UITheme.make_label(Loc.t("businesses_hint"), 16, UITheme.TEXT_DIM))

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
	reputation_label.text = Loc.tf("label_reputation_short", {"value": int(round(GameState.reputation))})
	for id in Balance.business_ids():
		_add_card(String(id))

func _add_card(id: String) -> void:
	var data := Balance.business_data(id)
	var unlocked := Business.is_unlocked(id)
	var card := UITheme.make_panel(UITheme.BG_CARD if unlocked else UITheme.BG_SOFT, 12)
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
	title_row.add_child(UITheme.make_label(
		Loc.t("business_open") if unlocked else Loc.t("business_locked"),
		16, UITheme.OK if unlocked else UITheme.TEXT_DIM))
	var desc := UITheme.make_label(String(data.get("desc", "")), 16, UITheme.TEXT_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc)
	var daily := int(data.get("daily_income", 0))
	if daily > 0:
		info.add_child(UITheme.make_label(
			Loc.tf("business_daily", {"income": UITheme.money(daily)}), 16, UITheme.ACCENT_SOFT))
	var required := float(data.get("reputation_required", 0.0))
	if not unlocked and required > 0.0:
		info.add_child(UITheme.make_label(
			Loc.tf("business_rep", {"value": int(required)}), 16, UITheme.TEXT_DIM))

	if unlocked:
		var owned := UITheme.make_label(Loc.t("business_open"), 18, UITheme.OK)
		row.add_child(owned)
		return
	var cost := int(data.get("cost", 0))
	var unlock_button := UITheme.make_button(
		Loc.tf("business_unlock", {"cost": UITheme.money(cost)}), 18, true, 200.0)
	unlock_button.disabled = not bool(Business.can_unlock(id)["ok"])
	unlock_button.pressed.connect(func() -> void: Business.unlock(id))
	row.add_child(unlock_button)
