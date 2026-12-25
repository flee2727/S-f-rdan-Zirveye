class_name ConstructionPanel
extends Control
## İnşaat paneli (Aşama 4). Proje başlatma, süre takibi ve tamamlanan yatırımlar.

var list_box: VBoxContainer
var header_label: Label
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
	Events.construction_started.connect(func(_id: String) -> void: call_deferred("_rebuild"))
	Events.construction_progress.connect(func(_id: String, _d: int) -> void:
		if visible:
			call_deferred("_rebuild")
	)
	Events.construction_completed.connect(func(_id: String) -> void: call_deferred("_rebuild"))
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
	header.add_child(UITheme.make_title(Loc.t("construction_title"), 30))
	header.add_child(UITheme.spacer())
	money_label = UITheme.make_label("", 22, UITheme.ACCENT_SOFT)
	header.add_child(money_label)
	var close_button := UITheme.make_button(Loc.t("btn_close"), 18, false, 110.0)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	box.add_child(UITheme.make_label(Loc.t("construction_hint"), 16, UITheme.TEXT_DIM))
	header_label = UITheme.make_label("", 17, UITheme.OK)
	box.add_child(header_label)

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
	if Construction.is_busy():
		header_label.text = Loc.tf("construction_active_title", {
			"name": Construction.active_name(),
			"days": Construction.days_left,
		})
	else:
		header_label.text = Loc.t("construction_idle")
	for id in Balance.construction_ids():
		_add_card(String(id))

func _add_card(id: String) -> void:
	var data := Balance.construction_data(id)
	var built := Construction.is_built(id)
	var active := Construction.is_active(id)
	var card := UITheme.make_panel(UITheme.BG_CARD if (built or active) else UITheme.BG_SOFT, 12)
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
	if built:
		title_row.add_child(UITheme.make_label(Loc.t("construction_done_label"), 16, UITheme.OK))
	elif active:
		title_row.add_child(UITheme.make_label(Loc.tf("construction_days_left", {"days": Construction.days_left}), 16, UITheme.ACCENT_SOFT))
	var desc := UITheme.make_label(String(data.get("desc", "")), 16, UITheme.TEXT_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc)
	info.add_child(UITheme.make_label(Loc.tf("construction_meta", {
		"cost": UITheme.money(int(data.get("cost", 0))),
		"days": int(data.get("days", 0)),
	}), 16, UITheme.ACCENT_SOFT))

	if built:
		return
	var button := UITheme.make_button(Loc.tf("construction_start", {
		"cost": UITheme.money(int(data.get("cost", 0))),
	}), 18, true, 220.0)
	button.disabled = Construction.is_busy() or not GameState.can_afford(int(data.get("cost", 0)))
	button.pressed.connect(func() -> void: Construction.start(id))
	row.add_child(button)
