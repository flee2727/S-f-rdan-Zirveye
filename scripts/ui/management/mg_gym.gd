extends "res://scripts/ui/management/mg_panel_base.gd"
## Ekipman paneli: kurulu ekipmanların bakımı, sökümü, satışı ve depo kurulumu.

func refresh() -> void:
	clear()
	var condition := Gym.average_condition()
	var quality := Gym.quality_score()

	var summary := card("Donanım Durumu", "Bakımsız ekipman memnuniyeti düşürür; satış değeri de yıprandıkça azalır.")
	kv(summary, "Dolu slot", "%d / %d" % [Gym.used_slots(), Gym.slots()])
	bar_in(summary, float(Gym.used_slots()) / float(maxi(Gym.slots(), 1)) * 100.0, UITheme.ACCENT_SOFT)
	kv(summary, "Ortalama bakım", "%d%%" % int(round(condition)),
		UITheme.OK if condition >= 60.0 else (UITheme.ACCENT if condition >= 35.0 else UITheme.BAD))
	kv(summary, "Donanım kalitesi", "%d / 100" % int(round(quality * 100.0)))
	kv(summary, "Müşteri kapasitesi", "%d kişi" % Members.capacity())

	var list_card := card("Kurulu Ekipmanlar (%d)" % Gym.installed.size())
	if Gym.installed.is_empty():
		list_card.add_child(UITheme.make_label("Salonda ekipman yok. Piyasa sekmesinden al, depodan kur.", 15, UITheme.TEXT_DIM))
	for i in range(Gym.installed.size()):
		var item: Dictionary = Gym.installed[i]
		var type := String(item["type"])
		var cond := float(item["condition"])
		var name := String(Balance.equipment_data(type).get("name", type))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var info := UITheme.make_label("%s · %d%%" % [name, int(round(cond))], 16,
			UITheme.OK if cond >= 60.0 else (UITheme.ACCENT if cond >= 35.0 else UITheme.BAD))
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.clip_text = true
		line.add_child(info)
		var cost := Gym.repair_cost(i)
		var repair := UITheme.make_button("Onar" if cost <= 0 else "Onar %d₺" % cost, 15)
		repair.custom_minimum_size = Vector2(104.0, 42.0)
		repair.disabled = cost <= 0 or not GameState.can_afford(cost)
		repair.pressed.connect(_repair.bind(i))
		line.add_child(repair)
		var sell := UITheme.make_button("Sat %d₺" % Market.sell_value(type, cond), 15)
		sell.custom_minimum_size = Vector2(104.0, 42.0)
		sell.pressed.connect(_sell.bind(i))
		line.add_child(sell)
		var remove := UITheme.make_button("Sök", 15)
		remove.custom_minimum_size = Vector2(70.0, 42.0)
		remove.pressed.connect(_uninstall.bind(i))
		line.add_child(remove)
		list_card.add_child(line)

	var stock_card := card("Depo (%d)" % Market.stock.size(), "Satın alınan ekipman önce depoya gelir; burada kurulur.")
	if Market.stock.is_empty():
		stock_card.add_child(UITheme.make_label("Depo boş.", 15, UITheme.TEXT_DIM))
	var stock_index := 0
	for type in Market.stock:
		var key := String(type)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var info := UITheme.make_label(String(Balance.equipment_data(key).get("name", key)), 16, UITheme.TEXT)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(info)
		var install := UITheme.make_button("Kur", 15, true)
		install.custom_minimum_size = Vector2(84.0, 42.0)
		install.disabled = Gym.free_slots() <= 0
		install.pressed.connect(_install.bind(key))
		line.add_child(install)
		var sell := UITheme.make_button("Sat %d₺" % Market.sell_value(key, 100.0), 15)
		sell.custom_minimum_size = Vector2(104.0, 42.0)
		sell.pressed.connect(_sell_stock.bind(stock_index))
		line.add_child(sell)
		stock_card.add_child(line)
		stock_index += 1

func _repair(index: int) -> void:
	Gym.repair(index)
	refresh()

func _sell(index: int) -> void:
	Gym.sell(index)
	refresh()

func _uninstall(index: int) -> void:
	Gym.uninstall(index)
	refresh()

func _install(type: String) -> void:
	Gym.install(type)
	refresh()

func _sell_stock(index: int) -> void:
	Market.sell_from_stock(index)
	refresh()
