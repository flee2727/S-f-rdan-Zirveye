extends RefCounted

const BUYERS := preload("res://assets/market_buyers.webp")
const CARS := preload("res://assets/vehicles.png")
const SEGMENTS := ["Hatchback", "Sedan", "SUV", "Ticari", "Coupé"]
var ui
var countdown: Label

func _init(dashboard: Control) -> void:
	ui = dashboard

func photo(button: Button, item: Dictionary) -> void:
	var model := Balance.car_data(item.model)
	var slot := maxi(0, SEGMENTS.find(model.segment))
	if slot == 4 and hash(item.model) % 2 == 0:
		slot = 5
	var texture := AtlasTexture.new()
	texture.atlas = CARS
	var cell := CARS.get_size() / Vector2(2, 3)
	texture.region = Rect2(Vector2(slot % 2, floori(slot / 2.0)) * cell + Vector2(2, 2), cell - Vector2(4, 4))
	texture.filter_clip = true
	button.custom_minimum_size.y = 165
	var image := TextureRect.new()
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	button.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	image.offset_left = 6
	image.offset_right = -6
	image.offset_top = 6
	image.offset_bottom = 107
	button.get_child(0).offset_top = 105

func brief(parent: Node, find_match: Callable) -> void:
	var request := VehicleTrade.current_request()
	var done := VehicleTrade.customer_served
	var card: VBoxContainer = ui.box(parent, "Teslim edildi" if done else "Pazardaki Alıcı", "", "market")
	var heading := card.get_child(0) as HBoxContainer
	countdown = ui.label(heading, "", 12)
	countdown.autowrap_mode = TextServer.AUTOWRAP_OFF
	countdown.add_theme_color_override("font_color", ui.muted())
	update_countdown()
	if done:
		ui.label(card, "Bu alıcı aracını teslim aldı.", 14)
	else:
		_buyer_dialogue(card, request)
		var requirements = ui.row(card)
		ui.chip(requirements, "Her kasa" if request.segment == "" else request.segment, "")
		if request.clean:
			ui.chip(requirements, "Temiz", "")
		if request.repair:
			ui.chip(requirements, "Arızasız", "")
		ui.chip(requirements, "+%%%d ödeme" % request.bonus, "", true)
		_buyer_actions(card, request, find_match)
	var customer := VehicleTrade.customer_id
	var skip: Button = ui.action(card, "Sıradaki alıcıya geç · " + ui.price(VehicleTrade.CUSTOMER_EXPRESS_COST),
		func(): return VehicleTrade.call_next_customer(customer),
		GameState.can_afford(VehicleTrade.CUSTOMER_EXPRESS_COST))
	ui.primary(skip)

	var upcoming := VehicleTrade.upcoming_request()
	var facts := PackedStringArray([str(upcoming.segment) if not String(upcoming.segment).is_empty() else "Her kasa"])
	if upcoming.clean:
		facts.append("temiz")
	if upcoming.repair:
		facts.append("arızasız")
	ui.cards.card(card, "auto_upcoming", "next", "Sıradaki alıcı", "%s · %s" % [upcoming.client, " · ".join(facts)],
		func(detail: VBoxContainer): _upcoming_detail(detail, upcoming), "market")

func _upcoming_detail(card: VBoxContainer, upcoming: Dictionary) -> void:
	ui.label(card, "Piyasa değerinin %%%d üstünde ödeme." % int(upcoming.bonus), 14)
	var matches := 0
	for item in VehicleTrade.inventory:
		var outlook := VehicleTrade.preparation_outlook(item, upcoming)
		if outlook.is_empty():
			continue
		matches += 1
		ui.label(card, VehicleTrade.vehicle_label(item), 15)
		ui.label(card, "Hazırlık %s · Tahmini teklif %s" % [ui.price(outlook.prep), ui.price(outlook.quote)], 13)
		var net := int(outlook.net)
		ui.label(card, "Tahmini net %s" % ui.price(net), 13).add_theme_color_override("font_color", ui.money_tone(net))
	if matches == 0:
		ui.label(card, "Stokta bu alıcıya uygun kasa yok.", 13)


func _buyer_dialogue(parent: Node, request: Dictionary) -> void:
	var lines := [
		"Çekimlere giderken arabamın içi pırıl pırıl olsun.",
		"Dar sokaklarda rahat dönen, arızasız bir hatchback arıyorum.",
		"Misafirlerimi temiz, arızasız bir sedanla karşılayacağım.",
		"Yarın yola çıkacağım. Arızası olmasın, kasası fark etmez.",
	]
	var slot := (VehicleTrade.customer_id - 1) % lines.size()
	var row: HBoxContainer = ui.row(parent)
	row.add_theme_constant_override("separation", 10)
	var portrait := AtlasTexture.new()
	portrait.atlas = BUYERS
	portrait.filter_clip = true
	var cell := BUYERS.get_size() / 2.0
	portrait.region = Rect2(Vector2(slot % 2, floori(slot / 2.0)) * cell, cell)
	var frame: Panel = ui.artwork(row, portrait, 58)
	frame.custom_minimum_size.x = 58
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(copy)
	var client: Label = ui.label(copy, request.client, 17)
	client.add_theme_font_override("font", ui.strong)
	client.add_theme_color_override("font_color", ui.money_tone(1))
	var bubble := PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", ui.framed(ui.surface_tone(), ui._outline(), 9))
	copy.add_child(bubble)
	ui.label(bubble, "“%s”" % lines[slot], 14)

func _buyer_actions(card: VBoxContainer, request: Dictionary, find_match: Callable) -> void:
	if VehicleTrade.inventory.is_empty():
		ui.label(card, "Satış için önce uygun bir araç al.", 13)
		ui.primary(ui.btn(card, "Uygun araçları bul", find_match), "teal")
		return
	var candidate := -1
	for index in range(VehicleTrade.inventory.size()):
		var item: Dictionary = VehicleTrade.inventory[index]
		if VehicleTrade.delivery_price(item) > 0:
			_sell_action(card, item)
			return
		if candidate == -1 and VehicleTrade.matches_request(item):
			candidate = index
	if candidate == -1:
		ui.label(card, "Stokta uygun kasa yok. Bu alıcı %s istiyor." % request.segment, 14)
		if VehicleTrade.free_slots() > 0:
			ui.btn(card, "Uygun araçları bul", find_match)
		else:
			ui.label(card, "Yer açmak için aracını ilana koy veya sıradaki alıcıyı bekle.", 13)
		return
	var item: Dictionary = VehicleTrade.inventory[candidate]
	ui.label(card, "%s · Teslimat hazırlığı" % VehicleTrade.vehicle_label(item), 14)
	if request.clean and not item.get("detailed", false):
		ui.action(card, "Temizle · " + ui.price(VehicleTrade.DETAIL_COST),
			func(): return VehicleTrade.detail(candidate), GameState.can_afford(VehicleTrade.DETAIL_COST))
	if request.repair and not item.faults.is_empty():
		var cost := VehicleTrade.repair_cost(candidate)
		ui.action(card, "Onar · " + ui.price(cost),
			func(): return VehicleTrade.repair(candidate), GameState.can_afford(cost))

func _sell_action(parent: Node, item: Dictionary) -> void:
	var customer := VehicleTrade.customer_id
	var quote := VehicleTrade.delivery_price(item)
	ui.label(parent, "%s · Teslime hazır" % VehicleTrade.vehicle_label(item), 14)
	margin(parent, quote, int(item.expenses))
	if Enterprise.plan.needs_this_vehicle(item):
		ui.label(parent, "Satarsan Mahalle Spor Günü için uygun aracın kalmaz.", 13).add_theme_color_override("font_color", ui.money_tone(-1))
	ui.primary(ui.action(parent, "Alıcıya sat · " + ui.price(quote),
		func(): return VehicleTrade.deliver(item.id, customer, quote)), "teal")

func update_countdown() -> void:
	if not is_instance_valid(countdown):
		return
	var seconds := ceili(VehicleTrade.customer_remaining)
	var text := "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
	if countdown.text != text:
		countdown.text = text

func margin(parent: Node, amount: int, cost: int) -> void:
	var net := amount - cost
	var result = ui.label(parent, ("Net kâr  " if net >= 0 else "Net zarar  ") + ui.price(absi(net)), 16)
	result.add_theme_color_override("font_color", ui.money_tone(net))
	result.add_theme_font_override("font", ui.strong)

func delivery(parent: Node, item: Dictionary) -> void:
	if VehicleTrade.customer_served or not VehicleTrade.matches_request(item):
		return
	if VehicleTrade.delivery_price(item) > 0:
		_sell_action(parent, item)

func history(parent: Node) -> void:
	if VehicleTrade.recent_sales.is_empty():
		return
	var last: Dictionary = VehicleTrade.recent_sales[0]
	ui.cards.card(parent, "dealership", "receipts", "Satış defteri",
		"Son satış · Net " + ui.price(last.profit), func(detail: VBoxContainer):
			for sale in VehicleTrade.recent_sales:
				ui.label(detail, "%d. gün · %s\n%s" % [sale.day, sale.client, sale.car], 14)
				ui.label(detail, "Satış %s · Maliyet %s" % [ui.price(sale.price), ui.price(sale.cost)], 14)
				margin(detail, sale.price, sale.cost), "cash")
