extends "res://scripts/ui/management/mg_panel_base.gd"
## Oto galeri paneli: ilan inceleme, ekspertiz, pazarlık, satın alma, bakım ve satış.

var _offers: Dictionary = {}
var _responses: Dictionary = {}

func refresh() -> void:
	clear()
	if not VehicleTrade.is_unlocked():
		_locked_view()
		return
	if VehicleTrade.listings.is_empty():
		VehicleTrade.refresh_listings()
	_garage_view()
	_fleet_view()
	_listings_view()

func _locked_view() -> void:
	var card_box := card("Oto Galeri", "İkinci el araç alıp satarak kâr edebilirsin. Önce galeriyi açmalısın.")
	kv(card_box, "Açılış maliyeti", UITheme.money(Balance.GALLERY_OPEN_COST))
	kv(card_box, "Kasa", UITheme.money(GameState.money), UITheme.OK if GameState.can_afford(Balance.GALLERY_OPEN_COST) else UITheme.BAD)
	note("Açılıştan sonra ilanlar her gün yenilenir. Ekspertiz ücretlidir, pazarlık gerçek fiyata yansır.")
	inline_buttons([{
		"text": "Galeriyi Aç (%s)" % UITheme.money(Balance.GALLERY_OPEN_COST),
		"callback": _unlock,
		"primary": true,
		"disabled": not GameState.can_afford(Balance.GALLERY_OPEN_COST),
	}], card_box)

func _garage_view() -> void:
	var box := card("Galeri Durumu", "Araçlar galeride beklerken her gün alıcı aranır.")
	kv(box, "Kapasite", "%d / %d" % [VehicleTrade.inventory.size(), VehicleTrade.slots])
	kv(box, "Envanter değeri", UITheme.money(VehicleTrade.inventory_value()))
	kv(box, "Alış maliyeti", UITheme.money(VehicleTrade.inventory_cost()), UITheme.TEXT_DIM)
	kv(box, "Tamamlanan satış", "%d · kâr %s" % [VehicleTrade.deals, UITheme.money(VehicleTrade.realized_profit)],
			UITheme.OK if VehicleTrade.realized_profit >= 0 else UITheme.BAD)
	inline_buttons([{
		"text": "Galeriyi Büyüt (%s)" % UITheme.money(VehicleTrade.expand_cost()),
		"callback": _expand,
		"disabled": not GameState.can_afford(VehicleTrade.expand_cost()),
	}], box)

func _fleet_view() -> void:
	var box := card("Filo (%d)" % VehicleTrade.inventory.size(), "Fiyatı piyasa değerinin üstüne çıkarırsan alıcı bulmak zorlaşır.")
	if VehicleTrade.inventory.is_empty():
		box.add_child(UITheme.make_label("Galeride araç yok. Aşağıdaki ilanlardan birini incele.", 15, UITheme.TEXT_DIM))
		return
	for i in range(VehicleTrade.inventory.size()):
		var item: Dictionary = VehicleTrade.inventory[i]
		var line := VBoxContainer.new()
		line.add_theme_constant_override("separation", 4)
		box.add_child(line)
		var title := UITheme.make_label("%s · %d km · durum %d%%" % [
			VehicleTrade.vehicle_label(item), int(item.get("km", 0)), int(round(float(item.get("condition", 0.0)))),
		], 16, UITheme.TEXT)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(title)
		var faults := VehicleTrade.fault_names(item)
		kv(line, "Arıza", faults if not faults.is_empty() else "Yok",
				UITheme.BAD if not faults.is_empty() else UITheme.OK)
		kv(line, "Maliyet (alış + masraf)", UITheme.money(int(item.get("expenses", 0))), UITheme.TEXT_DIM)
		kv(line, "Piyasa değeri", UITheme.money(VehicleTrade.suggested_price(i)))
		var ask := int(item.get("ask", 0))
		var chance := int(round(VehicleTrade.buyer_chance(i) * 100.0))
		kv(line, "Satış fiyatı", UITheme.money(ask) if ask > 0 else "Belirlenmedi",
				UITheme.OK if ask > 0 else UITheme.TEXT_DIM)
		kv(line, "Alıcı olasılığı", "%%%d" % chance, UITheme.OK if chance >= 60 else UITheme.ACCENT)
		var profit := VehicleTrade.profit_of(i)
		kv(line, "Beklenen kâr", ("+" if profit >= 0 else "") + UITheme.money(profit),
				UITheme.OK if profit >= 0 else UITheme.BAD)
		var buttons := [
			{"text": "-2.000", "callback": _adjust_price.bind(i, -2000)},
			{"text": "+2.000", "callback": _adjust_price.bind(i, 2000)},
			{"text": "Öneri", "callback": _suggest_price.bind(i)},
		]
		if VehicleTrade.repair_cost(i) > 0:
			buttons.append({"text": "Bakım %s" % UITheme.money(VehicleTrade.repair_cost(i)),
				"callback": _repair.bind(i),
				"disabled": not GameState.can_afford(VehicleTrade.repair_cost(i))})
		buttons.append({"text": "Satmayı Dene", "callback": _try_sell.bind(i), "primary": true, "disabled": ask <= 0})
		inline_buttons(buttons, line)
		divider()

func _listings_view() -> void:
	var box := card("İlanlar (%d)" % VehicleTrade.listings.size(), "Satıcılar her gün yenilenir. Ekspertiz gizli arızaları ortaya çıkarır ve pazarlık gücü verir.")
	if VehicleTrade.listings.is_empty():
		box.add_child(UITheme.make_label("Bugün ilan yok. Günü bitirince yeni ilanlar gelir.", 15, UITheme.TEXT_DIM))
		return
	for listing in VehicleTrade.listings:
		var id := int(listing["id"])
		var line := VBoxContainer.new()
		line.add_theme_constant_override("separation", 4)
		box.add_child(line)
		var title := UITheme.make_label("%s · %d km · %s" % [
			VehicleTrade.vehicle_label(listing), int(listing.get("km", 0)), String(listing.get("seller", "")),
		], 16, UITheme.TEXT)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(title)
		kv(line, "İstenen fiyat", UITheme.money(int(listing.get("ask", 0))))
		kv(line, "Durum", "%d%%" % int(round(float(listing.get("condition", 0.0)))))
		var visible := VehicleTrade.visible_faults(listing)
		var visible_text := "Görünen sorun yok"
		if not visible.is_empty():
			visible_text = VehicleTrade.fault_names({"faults": visible})
		kv(line, "Gözle görülen", visible_text, UITheme.TEXT_DIM if visible.is_empty() else UITheme.ACCENT)
		if bool(listing.get("revealed", false)):
			var hidden := VehicleTrade.hidden_faults(listing)
			var hidden_text := "Gizli arıza yok"
			if not hidden.is_empty():
				hidden_text = VehicleTrade.fault_names({"faults": hidden})
			kv(line, "Ekspertiz (gizli)", hidden_text, UITheme.TEXT_DIM if hidden.is_empty() else UITheme.BAD)
			kv(line, "Tahmini tamir", UITheme.money(VehicleTrade.repair_cost_of(listing)), UITheme.BAD)
			kv(line, "Adil değer", UITheme.money(VehicleTrade.fair_value(listing)), UITheme.OK)
		else:
			kv(line, "Ekspertiz", "Yapılmadı (%s)" % UITheme.money(Balance.EXPERTISE_COST), UITheme.TEXT_DIM)
		var agreed := int(listing.get("agreed", 0))
		if agreed > 0:
			kv(line, "Anlaşılan fiyat", UITheme.money(agreed), UITheme.OK)
			inline_buttons([{
				"text": "Satın Al (%s)" % UITheme.money(agreed),
				"callback": _buy.bind(id),
				"primary": true,
				"disabled": not GameState.can_afford(agreed) or VehicleTrade.free_slots() <= 0,
			}], line)
			divider()
			continue
		var counter := int(listing.get("counter", 0))
		if counter > 0:
			kv(line, "Satıcının karşı teklifi", UITheme.money(counter), UITheme.ACCENT)
			inline_buttons([
				{"text": "Karşı Teklifi Kabul Et", "callback": _accept_counter.bind(id), "primary": true},
				{"text": "Vazgeç", "callback": _reset_offer.bind(id)},
			], line)
		else:
			var amount := _offer_amount(listing)
			kv(line, "Teklifin", UITheme.money(amount), UITheme.TEXT)
			var buttons := [
				{"text": "-1.500", "callback": _adjust_offer.bind(id, -1500)},
				{"text": "+1.500", "callback": _adjust_offer.bind(id, 1500)},
				{"text": "Teklif Ver", "callback": _offer.bind(id), "primary": true},
			]
			if not bool(listing.get("revealed", false)):
				buttons.append({"text": "Ekspertiz %s" % UITheme.money(Balance.EXPERTISE_COST),
					"callback": _expertise.bind(id),
					"disabled": not GameState.can_afford(Balance.EXPERTISE_COST)})
			inline_buttons(buttons, line)
		var response: Dictionary = _responses.get(id, {})
		if not response.is_empty():
			var color := UITheme.OK
			if String(response.get("kind", "")) == "reject" or String(response.get("kind", "")) == "silent":
				color = UITheme.BAD
			elif String(response.get("kind", "")) == "counter":
				color = UITheme.ACCENT
			var label := UITheme.make_label(String(response.get("message", "")), 15, color)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.add_child(label)
		divider()

func _offer_amount(listing: Dictionary) -> int:
	var id := int(listing["id"])
	if _offers.has(id):
		return int(_offers[id])
	var ask := int(listing.get("ask", 0))
	return int(round(float(ask) * 0.9))

func _adjust_offer(id: int, delta: int) -> void:
	var listing := VehicleTrade.find_listing(id)
	if listing.is_empty():
		return
	var current := _offer_amount(listing)
	_offers[id] = maxi(500, current + delta)
	refresh()

func _reset_offer(id: int) -> void:
	_offers.erase(id)
	_responses.erase(id)
	refresh()

func _offer(id: int) -> void:
	var listing := VehicleTrade.find_listing(id)
	if listing.is_empty():
		return
	var result := VehicleTrade.offer(id, _offer_amount(listing))
	_responses[id] = result
	if String(result.get("kind", "")) == "accept":
		_offers.erase(id)
	if String(result.get("kind", "")) == "counter":
		_offers.erase(id)
	refresh()

func _accept_counter(id: int) -> void:
	VehicleTrade.accept_counter(id)
	_responses[id] = {"kind": "accept", "message": "Karşı teklif kabul edildi."}
	refresh()

func _expertise(id: int) -> void:
	VehicleTrade.run_expertise(id)
	refresh()

func _buy(id: int) -> void:
	VehicleTrade.buy(id)
	_offers.erase(id)
	_responses.erase(id)
	refresh()

func _unlock() -> void:
	VehicleTrade.unlock()
	refresh()

func _expand() -> void:
	VehicleTrade.expand()
	refresh()

func _adjust_price(index: int, delta: int) -> void:
	var item: Dictionary = VehicleTrade.inventory[index]
	var base := int(item.get("ask", 0))
	if base <= 0:
		base = VehicleTrade.suggested_price(index)
	VehicleTrade.set_ask(index, maxi(1000, base + delta))
	refresh()

func _suggest_price(index: int) -> void:
	VehicleTrade.set_ask(index, VehicleTrade.suggested_price(index))
	refresh()

func _repair(index: int) -> void:
	VehicleTrade.repair(index)
	refresh()

func _try_sell(index: int) -> void:
	VehicleTrade.try_sell(index)
	refresh()
