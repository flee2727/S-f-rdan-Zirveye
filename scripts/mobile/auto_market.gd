extends RefCounted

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
	var card = ui.box(parent, "Teslim edildi" if done else "Pazardaki alıcı", "", "market")
	countdown = ui.label(card, "", 14)
	update_countdown()
	if not done:
		var client = ui.label(card, request.client, 17)
		client.add_theme_font_override("font", ui.strong)
		client.add_theme_color_override("font_color", ui.money_tone(1))
		var lines := {
			"Duru Fotoğraf": "Çekimlere giderken arabamın içi pırıl pırıl olsun.",
			"Ada Çiçek": "Dar sokaklarda rahat dönen, arızasız bir hatchback arıyorum.",
			"Kıyı Transfer": "Misafirlerimi temiz, arızasız bir sedanla karşılayacağım.",
			"Kent Servis": "Yarın yola çıkacağım. Arızası olmasın, kasası fark etmez.",
		}
		ui.label(card, "“%s”" % lines.get(request.client, ""), 15)
		var needs := ["Her kasa" if request.segment == "" else request.segment]
		if request.clean:
			needs.append("temizlenmiş")
		if request.repair:
			needs.append("arızasız")
		ui.label(card, " · ".join(needs), 15)
		ui.label(card, "Teslimatta piyasanın %%%d üstünde ödeme." % request.bonus, 14)
		if VehicleTrade.inventory.is_empty():
			ui.primary(ui.btn(card, "Bütçeme uyan aracı bul", find_match), "teal")
	var customer := VehicleTrade.customer_id
	ui.action(card, "Sıradaki alıcıya geç · " + ui.price(VehicleTrade.CUSTOMER_EXPRESS_COST),
		func(): return VehicleTrade.call_next_customer(customer),
		GameState.can_afford(VehicleTrade.CUSTOMER_EXPRESS_COST))

func update_countdown() -> void:
	if not is_instance_valid(countdown):
		return
	var seconds := ceili(VehicleTrade.customer_remaining)
	var text := "Sıradaki alıcı  %d:%02d" % [seconds / 60, seconds % 60]
	if countdown.text != text:
		countdown.text = text

func margin(parent: Node, amount: int, cost: int) -> void:
	var net := amount - cost
	var result = ui.label(parent, ("Net kâr  " if net >= 0 else "Net zarar  ") + ui.price(absi(net)), 16)
	result.add_theme_color_override("font_color", ui.money_tone(net))
	result.add_theme_font_override("font", ui.strong)

func delivery(parent: Node, item: Dictionary) -> void:
	var customer := VehicleTrade.customer_id
	if VehicleTrade.customer_served or not VehicleTrade.matches_request(item):
		return
	var request := VehicleTrade.current_request()
	var quote := VehicleTrade.delivery_price(item)
	var ticks := ["✓ Kasa uygun"]
	if request.clean:
		ticks.append("✓ Temiz" if item.get("detailed", false) else "○ Temizle")
	if request.repair:
		ticks.append("✓ Arızasız" if item.faults.is_empty() else "○ Onar")
	ui.label(parent, "   ".join(ticks), 14)
	if quote > 0:
		ui.label(parent, request.client + " · Hemen teslim", 14)
		margin(parent, quote, int(item.expenses))
		ui.primary(ui.action(parent, "Teslim et  ·  " + ui.price(quote),
			func(): return VehicleTrade.deliver(item.id, customer, quote)), "teal")
	else:
		var missing := []
		if request.clean and not item.get("detailed", false):
			missing.append("temizlik")
		if request.repair and not item.faults.is_empty():
			missing.append("onarım")
		ui.label(parent, request.client + " için gerekenler → " + " ve ".join(missing), 14)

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
