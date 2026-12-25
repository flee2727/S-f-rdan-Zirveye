extends "res://scripts/ui/management/mg_panel_base.gd"
## Piyasa paneli: ekipman fiyatları günlük dalgalanır; düşükken al, yüksekken sat.

func refresh() -> void:
	clear()
	var intro := card("Ekipman Piyasası", "Fiyatlar her gün %8'e kadar oynar. Ucuzken alıp pahalıyken satarak kâr edebilirsin.")
	kv(intro, "Kasada", UITheme.money(GameState.money), UITheme.OK)
	kv(intro, "Depo değeri", UITheme.money(Market.portfolio_value()))

	for type in Balance.EQUIPMENT.keys():
		var key := String(type)
		var data := Balance.equipment_data(key)
		var price := Market.price_of(key)
		var trend := Market.trend_of(key)
		var color := UITheme.TEXT
		var arrow := "="
		if trend > 0.015:
			arrow = "▲"
			color = UITheme.BAD
		elif trend < -0.015:
			arrow = "▼"
			color = UITheme.OK
		var box := card(String(data.get("name", key)), String(data.get("desc", "")))
		kv(box, "Fiyat", UITheme.money(price), color)
		kv(box, "Endeks", "%d%% %s" % [int(round(Market.index_of(key) * 100.0)), arrow], color)
		kv(box, "Gelir / bakım", "%d ₺ · %d kişi" % [
			int(data.get("income", 0)), int(data.get("capacity", 1)),
		])
		kv(box, "Depoda", "%d adet" % Market.stock_count(key))
		var buttons := [
			{"text": "Al (%s)" % UITheme.money(price), "primary": true, "callback": _buy.bind(key),
				"disabled": not GameState.can_afford(price)},
			{"text": "Sat (%s)" % UITheme.money(Market.sell_value(key, 100.0)), "callback": _sell.bind(key),
				"disabled": Market.stock_count(key) <= 0},
		]
		inline_buttons(buttons)

func _buy(type: String) -> void:
	Market.buy(type)
	refresh()

func _sell(type: String) -> void:
	var at := Market.stock.find(type)
	if at >= 0:
		Market.sell_from_stock(at)
	refresh()
