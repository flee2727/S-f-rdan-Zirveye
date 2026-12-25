class_name QuestPanel
extends Control
## Görev listesi: tüm zinciri, ilerlemeyi ve ödülleri gösterir.

var list_box: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()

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
	panel.custom_minimum_size = Vector2(820.0, 520.0)
	center.add_child(panel)
	var box := UITheme.vbox(12)
	UITheme.margin(panel, 22).add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(UITheme.make_title(Loc.t("quests_title"), 30))
	header.add_child(UITheme.spacer())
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
	for child in list_box.get_children():
		child.queue_free()
	for i in range(Balance.QUESTS.size()):
		var quest: Dictionary = Balance.QUESTS[i]
		var id: String = quest["id"]
		var done := Quests.completed.has(id)
		var active := i == Quests.current_index and not done
		var card := UITheme.make_panel(UITheme.BG_CARD if active else UITheme.BG_SOFT, 12)
		list_box.add_child(card)
		var box := UITheme.vbox(3)
		UITheme.margin(card, 14).add_child(box)
		var title_row := HBoxContainer.new()
		box.add_child(title_row)
		var color := UITheme.OK if done else (UITheme.TEXT if active else UITheme.TEXT_DIM)
		title_row.add_child(UITheme.make_label(String(quest.get("title", "")), 22, color))
		title_row.add_child(UITheme.spacer())
		if done:
			title_row.add_child(UITheme.make_label(Loc.t("quest_done"), 17, UITheme.OK))
		else:
			var target := int(quest.get("target", 1))
			var value := mini(Quests.progress_of(id), target)
			title_row.add_child(UITheme.make_label(Loc.tf("quest_progress", {"value": value, "target": target}), 17, UITheme.TEXT_DIM))
		var desc := UITheme.make_label(String(quest.get("desc", "")), 16, UITheme.TEXT_DIM)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(desc)
		box.add_child(UITheme.make_label(Loc.tf("quest_reward", {"reward": int(quest.get("reward", 0))}), 16, UITheme.ACCENT_SOFT))
