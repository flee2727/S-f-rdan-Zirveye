extends RefCounted

const DISTRICT_ART := preload("res://assets/trade_district.png")
const AutoMarket := preload("res://scripts/mobile/auto_market.gd")
var autos: AutoMarket
var affordable_only := false
var buyer_only := false
var jump_to_listings := false
var jump_to_stock := false
const GymPage := preload("res://scripts/mobile/gym_page.gd")

var ui
var gym_page: RefCounted

func _init(dashboard: Control) -> void:
	ui = dashboard
	autos = AutoMarket.new(ui)
	gym_page = GymPage.new(dashboard)

func gym() -> void:
	gym_page.render()

func market_page() -> void:
	var bar = ui.box(ui.body, "")
	var selector = ui.row(bar)
	var titles := ["Galeri", "Şantiye", "Emlak"]
	for i in range(titles.size()):
		var button = ui.btn(selector, titles[i], func():
			ui.market = i
			ui.render())
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_override("font", ui.strong)
		if i == ui.market:
			ui.primary(button, "teal")
			var active: StyleBoxFlat = button.get_theme_stylebox("normal").duplicate()
			active.border_width_bottom = 3
			button.add_theme_stylebox_override("normal", active)
	match int(ui.market):
		0: vehicles()
		1: construction()
		2: estates()

func district_art(parent: Node, slot: int, height: int) -> void:
	var scene := AtlasTexture.new()
	scene.atlas = DISTRICT_ART
	scene.filter_clip = true
	var size := DISTRICT_ART.get_size() / 2.0
	scene.region = Rect2(Vector2(slot % 2, floori(slot / 2.0)) * size, size)
	ui.artwork(parent, scene, height)

func vehicles() -> void:
	var dealer := VehicleTrade.is_unlocked()
	var summary: VBoxContainer = ui.box(ui.body, "Oto Galerisi" if dealer else "Mahalle Oto Pazarı", "", "car")
	var edge := Color("#48858a") if Enterprise.light else Color("#47919c")
	var style: StyleBoxFlat = ui.framed(ui.panel_tone(), edge, 15)
	style.set_border_width_all(2)
	style.shadow_color = Color(0.13, 0.70, 0.76, 0.19)
	style.shadow_size = 8
	summary.get_parent().add_theme_stylebox_override("panel", style)
	var heading := summary.get_child(0) as HBoxContainer
	var rank: Label = ui.label(heading, "Açık galeri" if dealer else "Küçük pazar", 12)
	rank.autowrap_mode = TextServer.AUTOWRAP_OFF
	rank.add_theme_color_override("font_color", ui.muted())
	district_art(summary, 2, 131)
	var metrics: HBoxContainer = ui.row(summary)
	ui.tile(metrics, "Kasa", ui.price(GameState.money), Color("#915000") if Enterprise.light else Color("#ffd46e"), true)
	var used := VehicleTrade.inventory.size()
	var limit := VehicleTrade.stock_limit()
	var stock: VBoxContainer = ui.tile(metrics, "Stok", "%d / %d" % [used, limit], ui.money_tone(1))
	var progress := ProgressBar.new()
	progress.show_percentage = false
	progress.max_value = limit
	progress.value = used
	progress.custom_minimum_size.y = 7
	progress.add_theme_stylebox_override("background", ui.framed(ui.panel_tone(), ui._outline(), 5))
	progress.add_theme_stylebox_override("fill", ui.framed(Color("#23adae"), Color("#5ed3d0"), 5))
	stock.add_child(progress)
	ui.label(stock, "Net %s" % ui.price(VehicleTrade.realized_profit), 12)
	autos.history(summary)
	autos.brief(ui.body, func():
		buyer_only = true
		jump_to_listings = true
		affordable_only = true
		ui.favorites_only = false
		ui.segment = ""
		ui.render(true))
	if dealer:
		ui.cards.card(ui.body, "dealership", "manage", "Galeri yönetimi",
			"%d danışman" % VehicleTrade.sales_staff, func(detail: VBoxContainer):
				ui.action(detail, "Kapasiteyi artır  ·  " + ui.price(VehicleTrade.expand_cost()), VehicleTrade.expand)
				ui.action(detail, "Satış danışmanı al  ·  " + ui.price(3500), VehicleTrade.hire_salesperson, VehicleTrade.sales_staff < 3), "holding")
	if not VehicleTrade.inventory.is_empty():
		_vehicle_inventory(dealer)
	var results = ui.box(ui.body, "Araç ilanları", "", "car")
	if jump_to_listings:
		jump_to_listings = false
		_scroll_to_market_item.call_deferred(results.get_child(0))
	if buyer_only:
		ui.label(results, "Alıcının istediği kasa tipleri", 15)
		ui.btn(results, "Alıcı filtresini temizle", func():
			buyer_only = false
			ui.render(true))
	var quick = ui.row(results)
	for option in ["Tümü", "Bütçeme uygun"]:
		var only: bool = option == "Bütçeme uygun"
		var toggle = ui.btn(quick, option, func():
			affordable_only = only
			ui.render(true))
		toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if affordable_only == only:
			ui.primary(toggle, "teal")
	ui.cards.card(results, "dealership", "filters", "İlan filtreleri",
		("Favoriler" if ui.favorites_only else "Kasa tipi ve sıralama") + (" · " + ui.segment if ui.segment != "" else ""), _vehicle_filters, "market")
	var listings := VehicleTrade.listings.duplicate()
	if ui.sort_mode == 1:
		listings.sort_custom(func(a, b): return VehicleTrade.agreed_price(a) < VehicleTrade.agreed_price(b))
	elif ui.sort_mode == 2:
		listings.sort_custom(func(a, b): return int(a.km) < int(b.km))
	var visible := 0
	for item in listings:
		var id := int(item.id)
		var model := Balance.car_data(item.model)
		if (ui.favorites_only and not Enterprise.favorites.has(id)) or (ui.segment != "" and model.segment != ui.segment):
			continue
		var price := VehicleTrade.agreed_price(item)
		if buyer_only and not VehicleTrade.matches_request(item):
			continue
		if affordable_only and not GameState.can_afford(price):
			continue
		visible += 1
		var listing = ui.cards.card(results, "vehicle_listing", str(id), VehicleTrade.vehicle_label(item),
			"%s  ·  %d km  ·  %s" % [ui.price(price), item.km, model.segment],
			func(detail: VBoxContainer): _vehicle_listing(detail, item, model))
		autos.photo(listing, item)
	if listings.is_empty():
		ui.label(results, "Bugünkü ilanlar tükendi. Yeni araçlar bir sonraki oyun günü gelir; mevcut araca teklif gelmeye devam edebilir.", 14)
		ui.btn(results, "Gün özetine git", func():
			ui.tab = 0
			ui.render())
	elif visible == 0:
		ui.label(results, "Bu filtrelere uyan ilan yok.", 14)
		ui.btn(results, "Tüm ilanları göster", func():
			buyer_only = false
			affordable_only = false
			ui.segment = ""
			ui.favorites_only = false
			ui.render(true))
	if not dealer:
		_gallery_path()

func _scroll_to_market_item(target: Control) -> void:
	await ui.get_tree().process_frame
	if is_instance_valid(target) and target.is_visible_in_tree():
		ui.scroller.ensure_control_visible(target)

func _vehicle_inventory(dealer: bool) -> void:
	var stock = ui.box(ui.body, "Galeri stoku" if dealer else "Aracım", "", "car")
	for index in range(VehicleTrade.inventory.size()):
		var item: Dictionary = VehicleTrade.inventory[index]
		var status := "Kondisyon %d%% · Değer %s" % [int(item.condition), ui.price(VehicleTrade.fair_value_of(item))]
		if int(item.get("buyer_offer", 0)) > 0:
			status = "İlan teklifi · " + ui.price(int(item.buyer_offer))
		var owned = ui.cards.card(stock, "vehicle_stock", str(item.id), VehicleTrade.vehicle_label(item), status,
			func(detail: VBoxContainer): _vehicle_stock(detail, index, item))
		autos.photo(owned, item)
		if jump_to_stock and ui.cards.selection.get("vehicle_stock") == str(item.id):
			_scroll_to_market_item.call_deferred(owned)
	jump_to_stock = false

func _gallery_path() -> void:
	var cash_needed := Balance.GALLERY_OPEN_COST + VehicleTrade.GALLERY_CASH_RESERVE
	var card = ui.box(ui.body, "Galeriye giden yol", "", "holding")
	ui.chip(card, "Satış geçmişi  %d / %d" % [mini(VehicleTrade.deals, VehicleTrade.GALLERY_SALES_REQUIRED),
		VehicleTrade.GALLERY_SALES_REQUIRED], "market", VehicleTrade.deals >= VehicleTrade.GALLERY_SALES_REQUIRED)
	ui.chip(card, "Kasa  %s / %s" % [ui.price(GameState.money), ui.price(cash_needed)], "cash", GameState.can_afford(cash_needed))
	ui.label(card, "%s kuruluş ücreti. Açılıştan sonra kasada %s kalmalı. Galeri üç araçla başlar." % [
		ui.price(Balance.GALLERY_OPEN_COST), ui.price(VehicleTrade.GALLERY_CASH_RESERVE)], 14)
	ui.primary(ui.action(card, "Galeri aç  ·  " + ui.price(Balance.GALLERY_OPEN_COST), VehicleTrade.unlock, VehicleTrade.can_unlock().ok))

func _vehicle_filters(filters: VBoxContainer) -> void:
	var segment_picker := OptionButton.new()
	segment_picker.custom_minimum_size.y = 42
	var segments := ["", "Hatchback", "Sedan", "SUV", "Ticari", "Coupé"]
	for value in segments:
		segment_picker.add_item("Tüm kasalar" if value.is_empty() else value)
	filters.add_child(segment_picker)
	segment_picker.select(maxi(0, segments.find(ui.segment)))
	segment_picker.item_selected.connect(func(i: int):
		ui.segment = segments[i]
		ui.render(true))
	var sorting := OptionButton.new()
	sorting.custom_minimum_size.y = 42
	for value in ["Yeni ilanlar", "En düşük fiyat", "En düşük kilometre"]:
		sorting.add_item(value)
	filters.add_child(sorting)
	sorting.select(ui.sort_mode)
	sorting.item_selected.connect(func(i: int):
		ui.sort_mode = i
		ui.render(true))
	ui.btn(filters, "Tüm ilanları göster" if ui.favorites_only else "Yalnız favorileri göster", func():
		ui.favorites_only = not ui.favorites_only
		ui.render(true))

func _vehicle_listing(card: VBoxContainer, item: Dictionary, model: Dictionary) -> void:
	var id := int(item.id)
	ui.label(card, "%s · %s\nKondisyon %d%% · %s\nPiyasa %s · Satıcı %s\nHasar: %s\nSon bakım: %d km" % [
		model.get("fuel", "Benzin"), model.get("gear", "Manuel"), item.condition, item.seller,
		ui.price(VehicleTrade.fair_value(item)), ui.price(VehicleTrade.agreed_price(item)),
		VehicleTrade.fault_names(item, bool(item.revealed)), int(item.get("service_km", 0))], 14)
	var left := GameState.money - VehicleTrade.agreed_price(item)
	ui.label(card, ("Alımdan sonra kasa  " if left >= 0 else "Eksik nakit  ") + ui.price(absi(left)), 15).add_theme_color_override("font_color", ui.money_tone(left))
	if left >= 0:
		var reserve := left - Enterprise.routine_cost_total()
		var note: String = ("Rutin kapanış giderlerinden sonra " if reserve >= 0 else "Rutin kapanış için eksik ") + ui.price(absi(reserve))
		ui.label(card, note, 13).add_theme_color_override("font_color", ui.money_tone(reserve))
	if not VehicleTrade.customer_served and VehicleTrade.matches_request(item):
		ui.label(card, "Kasa tipi aktif talebe uygun.", 14)
	ui.action(card, "Favoriden çıkar" if Enterprise.favorites.has(id) else "Favoriye ekle", func():
		if Enterprise.favorites.has(id):
			Enterprise.favorites.erase(id)
		else:
			Enterprise.favorites.append(id))
	ui.action(card, "Ekspertiz  ·  " + ui.price(VehicleTrade.expertise_price(item)), func(): return VehicleTrade.run_expertise(id), not item.revealed)
	var bid = ui.amount(card, "Teklif", int(item.ask))
	ui.action(card, "Satıcıya teklif gönder", func(): return VehicleTrade.offer(id, bid.text.to_int()).kind != "reject")
	if int(item.counter) > 0:
		ui.action(card, "Karşı teklifi kabul et · " + ui.price(item.counter), func(): return VehicleTrade.accept_counter(id))
	ui.primary(ui.action(card, "Satın al  ·  " + ui.price(VehicleTrade.agreed_price(item)), func():
		if not VehicleTrade.buy(id):
			return false
		ui.cards.selection["vehicle_stock"] = str(id)
		ui.cards.selection.erase("vehicle_listing")
		ui.scroller.scroll_vertical = 0
		return true,
		VehicleTrade.free_slots() > 0 and GameState.can_afford(VehicleTrade.agreed_price(item))))

func _vehicle_stock(card: VBoxContainer, index: int, item: Dictionary) -> void:
	autos.delivery(card, item)
	ui.label(card, "Piyasa %s · %d gündür stokta" % [ui.price(VehicleTrade.fair_value_of(item)), item.days_held], 14)
	ui.action(card, "Onarım ve bakım · " + ui.price(VehicleTrade.repair_cost(index)), func(): return VehicleTrade.repair(index), VehicleTrade.repair_cost(index) > 0)
	ui.action(card, "Temizle  ·  " + ui.price(300), func(): return VehicleTrade.detail(index), not bool(item.get("detailed", false)))
	ui.cards.card(card, "stock_pricing", str(item.id), "Satış fiyatını belirle",
		"İlanda · " + ui.price(int(item.ask)) if int(item.ask) > 0 else "Hazır fiyat seç veya kendi fiyatını yaz",
		func(detail: VBoxContainer): _stock_price(detail, index, item), "cash")
	var offer := int(item.get("buyer_offer", 0))
	if offer > 0:
		autos.margin(card, offer, int(item.expenses))
		if Enterprise.plan.needs_this_vehicle(item):
			ui.label(card, "Satarsan Mahalle Spor Günü için uygun aracın kalmaz.", 13).add_theme_color_override("font_color", ui.money_tone(-1))
		ui.action(card, "Alıcı teklifini kabul et  ·  " + ui.price(offer), func(): return VehicleTrade.accept_buyer(index))
		var counter = ui.amount(card, "Karşı teklif", int(item.ask))
		ui.action(card, "Alıcıya karşı teklif ver", func(): return VehicleTrade.counter_buyer(index, counter.text.to_int()))

func _stock_price(card: VBoxContainer, index: int, item: Dictionary) -> void:
	var fair := VehicleTrade.suggested_price(index)
	var current := int(item.ask)
	var ask: LineEdit = ui.amount(card, "Satış fiyatı", current if current > 0 else fair)
	var presets: HBoxContainer = ui.row(card)
	var preview: Label = ui.label(card, "", 14)
	var update := func():
		var amount := ask.text.to_int() if ask.text.is_valid_int() else 0
		var spread := VehicleTrade.listing_outlook(item, amount)
		if spread.is_empty():
			preview.text = "Pozitif bir satış fiyatı yaz."
			return
		var offer: String = ui.price(spread.low)
		if int(spread.high) != int(spread.low):
			offer += " – " + ui.price(spread.high)
		preview.text = "Teklif gelme ihtimali: %%%d / piyasa turu\nOlası teklif: %s\nMasraflar sonrası: %s – %s" % [
			roundi(float(spread.chance) * 100.0), offer, ui.price(spread.net_low), ui.price(spread.net_high)]
		preview.add_theme_color_override("font_color", ui.money_tone(int(spread.net_low)))
	for preset in [{"title": "Çabuk sat", "ratio": 0.93}, {"title": "Yüksek fiyat", "ratio": 1.04}]:
		var price := maxi(1, roundi(fair * float(preset.ratio)))
		var button: Button = ui.btn(presets, preset.title, func():
			ask.text = str(price)
			update.call())
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ask.text_changed.connect(func(_text): update.call())
	update.call()
	ui.primary(ui.action(card, "Satış ilanını yayınla", func():
		if not ask.text.is_valid_int() or ask.text.to_int() <= 0 or ask.text.to_int() > 999999999:
			return false
		VehicleTrade.set_ask(index, ask.text.to_int())
		return true), "teal")
	if int(item.get("buyer_offer", 0)) > 0:
		ui.label(card, "Fiyatı değiştirirsen bekleyen teklif kapanır.", 13)

func construction() -> void:
	var unlocked := Contractor.is_unlocked()
	var summary = ui.box(ui.body, "Mahalle şantiyesi", "", "build")
	district_art(summary, 1, 135)
	if not unlocked:
		var missing := maxi(0, Balance.CONTRACTOR_OPEN_COST - GameState.money)
		if missing > 0:
			ui.label(summary, "Ofisi açmak için %s daha biriktir." % ui.price(missing), 14)
		ui.primary(ui.action(summary, "Ofis aç  ·  " + ui.price(Balance.CONTRACTOR_OPEN_COST), Contractor.unlock, missing == 0))
		ui.label(ui.body, "İlk şantiyeni planla", 18)
	for id in Balance.land_ids():
		var data := Balance.land_data(id)
		var project := Contractor.find_project(id)
		var state := "Satılık" if project.is_empty() else Contractor.stage_label(project)
		var details: String = state if unlocked else ui.price(data.price)
		ui.cards.card(ui.body, "construction", id, data.name, "%s · %d m² · %s" % [data.zone, data.area, details],
			func(detail: VBoxContainer): _land_detail(detail, id, data), "build")

func _land_detail(card: VBoxContainer, id: String, data: Dictionary) -> void:
	ui.label(card, "%s · %s" % [City.city_name(), data.desc], 14)
	if not Contractor.land_owned(id):
		if Contractor.is_unlocked():
			ui.action(card, "Arsayı al  ·  " + ui.price(data.price), func(): return Contractor.buy_land(id))
		_compare_projects(card, id, false)
		return
	var project := Contractor.find_project(id)
	if String(project.project_id).is_empty():
		_compare_projects(card, id, true)
		return
	var idx := Contractor.projects.find(project)
	district_art(card, 3 if Contractor.is_completed(project) else 1, 120)
	_project_stages(card, project)
	ui.label(card, "%s · %s" % [Contractor.project_title(project), Contractor.stage_label(project)])
	var finances = ui.row(card)
	ui.tile(finances, "Bugüne kadarki maliyet", ui.price(project.cost))
	ui.tile(finances, "Tahsilat", ui.price(project.revenue))
	if project.has("initial_budget"):
		var variance := int(project.cost) - int(project.initial_budget)
		ui.label(card, "Başlangıç bütçesi %s · Ek maliyet %s" % [ui.price(project.initial_budget), ui.price(variance)], 14)
	if Contractor.is_completed(project):
		autos.margin(card, int(project.revenue), int(project.cost))
	if not Contractor.is_completed(project):
		var crews := maxi(1, int(project.get("crews", 1)))
		var eta := ceili(float(int(project.days_total) - int(project.days_done)) / crews)
		ui.label(card, "%d ekip · Gecikme olmazsa %d kapanış kaldı" % [crews, eta], 14)
		ui.action(card, "Ek ekip tut · " + ui.price(2500), func(): return Contractor.add_crew(idx), int(project.get("crews", 1)) < 3)
		var steps := mini(2, int(project.days_total) - int(project.days_done))
		if not project.get("extra_shift", false):
			ui.label(card, "Her projede bir ek vardiya hakkın var.", 13)
			ui.action(card, "Ek vardiya: +%d adım · %s" % [steps, ui.price(Contractor.EXTRA_SHIFT_COST)],
				func(): return Contractor.run_extra_shift(id), GameState.can_afford(Contractor.EXTRA_SHIFT_COST))
	var units := Contractor.units_of(idx)
	for i in range(units.size()):
		var unit: Dictionary = units[i]
		ui.cards.card(card, "construction_units", "%s_%d" % [id, i], "Birim %d" % int(unit.no),
			Contractor.unit_status_label(unit.status), func(detail: VBoxContainer): _unit_actions(detail, idx, i, unit), "holding")

func _compare_projects(card: VBoxContainer, land_id: String, owned: bool) -> void:
	for project_id in Balance.land_projects(land_id):
		var spec := Balance.project_data(project_id)
		var forecast := Contractor.project_outlook(land_id, project_id)
		ui.cards.card(card, "build_compare", project_id, spec.name, "%d birim · %d oyun günü" % [forecast.units, forecast.days],
			func(detail: VBoxContainer):
				var totals: HBoxContainer = ui.row(detail)
				ui.tile(totals, "Arsa ve inşaat", ui.price(forecast.land_and_build))
				ui.tile(totals, "Hepsi satılırsa", ui.price(forecast.gross_sales))
				ui.label(detail, "Hepsi kiralanırsa %s/gün" % ui.price(forecast.daily_rent), 14)
				ui.label(detail, "Satış tutarı brüt. Ek ekip, gecikme ve vardiya maliyetleri hesaba dahil değil.", 13)
				if owned:
					ui.primary(ui.action(detail, "Projeyi başlat · " + ui.price(forecast.build),
						func(): return Contractor.start_project(land_id, project_id), GameState.can_afford(int(forecast.build))), "teal"),
			"build")

func _unit_actions(card: VBoxContainer, project: int, index: int, unit: Dictionary) -> void:
	match unit.status:
		"sahip":
			ui.action(card, "Sat · " + ui.price(unit.value), func(): return Contractor.sell_unit(project, index))
			ui.action(card, "Kiraya ver · " + ui.price(unit.rent) + "/gün", func(): return Contractor.rent_unit(project, index))
		"kiralik":
			ui.label(card, "Günlük kira " + ui.price(unit.rent), 14)
			var fee := Contractor.lease_exit_cost(project, index)
			ui.action(card, "Kirayı sonlandır · " + ui.price(fee),
				func(): return Contractor.end_unit_lease(project, index), GameState.can_afford(fee))
		_:
			ui.label(card, "Satış tutarı " + ui.price(unit.value), 14)

func _project_stages(parent: Node, project: Dictionary) -> void:
	var stage := Contractor.stage_index(project)
	var done := Contractor.is_completed(project)
	var steps = ui.row(parent)
	var stages: Array = Balance.project_data(project.project_id).get("stages", ["Hazırlık", "Temel", "Yapı", "Bitiş"])
	for i in range(stages.size()):
		ui.tile(steps, String(stages[i]), "✓" if done or i < stage else str(i + 1),
			ui.money_tone(1) if done or i <= stage else ui.muted(), not done and i == stage)

func estates() -> void:
	var summary = ui.box(ui.body, "Mahalle emlakçısı", "%s  ·  %d mülk  ·  Değer %s" % [City.city_name(), RealEstate.total_owned(), ui.money(RealEstate.portfolio_value())])
	var stats = ui.row(summary)
	ui.tile(stats, "Günlük kira", ui.price(RealEstate.daily_rent()))
	var vacant := 0
	for id in Balance.property_ids():
		vacant += RealEstate.vacant_count(id)
	ui.tile(stats, "Boş mülk", str(vacant))
	district_art(summary, 0, 135)
	for id in Balance.property_ids():
		var spec := Balance.property_data(id)
		ui.cards.card(ui.body, "estates", id, spec.name, "%d mülk · %s" % [RealEstate.count(id), ui.price(RealEstate.price_of(id))],
			func(detail: VBoxContainer): _estate_detail(detail, id, spec), "holding")

func _estate_detail(card: VBoxContainer, id: String, spec: Dictionary) -> void:
	ui.label(card, "%s\nTavsiye edilen kira %s/gün" % [spec.desc, ui.price(spec.rent)], 14)
	ui.action(card, "Satın al  ·  " + ui.money(RealEstate.price_of(id)), func(): return RealEstate.buy(id))
	if RealEstate.count(id) > 0:
		ui.label(card, RealEstate.lease_status(id))
		if RealEstate.vacant_count(id) > 0:
			_viewing(card, id)
			var due := RealEstate.next_review_day(id)
			var caption := "%s/gün · %d. gün görüşme" % [ui.price(RealEstate.ask_rent(id)), due] if due > 0 else "Fiyatı seç, kiracı aramaya başla"
			ui.cards.card(card, "rental_pricing", id, "Kira ilanı", caption,
				func(detail: VBoxContainer): _rent_pricing(detail, id), "cash")
		var can_renovate := int(RealEstate.improvements.get(id, 0)) < 3
		ui.action(card, "Tadilat · " + ui.price(RealEstate.renovation_cost(id)),
			func(): return RealEstate.renovate(id), can_renovate and GameState.can_afford(RealEstate.renovation_cost(id)))
		if id == "dukkan":
			ui.action(card, "Kendi dükkânında salon aç  ·  " + ui.price(6000), RealEstate.open_gym)
		ui.action(card, "Bir mülk sat  ·  " + ui.money(RealEstate.resale_of(id)), func(): return RealEstate.sell(id))

func _rent_pricing(card: VBoxContainer, id: String) -> void:
	var reference := RealEstate.rent_reference(id)
	var rent: LineEdit = ui.amount(card, "Günlük kira", RealEstate.ask_rent(id))
	var presets: HBoxContainer = ui.row(card)
	var status: Label = ui.label(card, "", 14)
	var refresh := func():
		var amount := rent.text.to_int()
		if not rent.text.is_valid_int() or amount <= 0 or amount > 100000:
			status.text = "1 ile 100.000 arasında bir kira yaz."
			return
		var existing := RealEstate.next_review_day(id) if amount == RealEstate.ask_rent(id) else 0
		var day := existing if existing > 0 else Clock.day + RealEstate.listing_wait_days(id, amount)
		status.text = "Görüşme günü %d · Günlük kira %s" % [day, ui.price(amount)]
	for option in [{"name": "Hızlı dolsun", "factor": 0.90}, {"name": "Yüksek kira", "factor": 1.20}]:
		var price := maxi(1, roundi(reference * float(option.factor)))
		var button: Button = ui.btn(presets, option.name, func():
			rent.text = str(price)
			refresh.call())
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rent.text_changed.connect(func(_text): refresh.call())
	refresh.call()
	ui.primary(ui.action(card, "Kira ilanını yayınla", func():
		return rent.text.is_valid_int() and RealEstate.list_rent(id, rent.text.to_int())), "teal")
	if RealEstate.asking.has(id):
		ui.action(card, "Kira ilanını kaldır", func(): return RealEstate.cancel_rent_listing(id))

func _viewing(parent: Node, id: String) -> void:
	var viewing = ui.box(parent, "Anahtar kimde kalacak?", "", "holding")
	var names := {
		"daire": ["İki öğrenci", "Yeni taşınan aile"],
		"dukkan": ["Sahaf", "Mahalle fırını"],
		"ofis": ["Tasarımcı", "Yazılım ekibi"],
		"depo": ["Nakliyeci", "Pazar kooperatifi"],
	}
	var bidders: Array = names.get(id, ["Komşu", "Yerel işletme"])
	for i in range(bidders.size()):
		var renovated := i == 1
		var quote := RealEstate.viewing_rent(id, renovated)
		var ready := not renovated or int(RealEstate.improvements.get(id, 0)) > 0
		var title := "%s · %s/gün" % [bidders[i], ui.price(quote)]
		var condition := "Tadilat istiyor" if not ready else "Anahtarı bugün alabilir"
		ui.label(viewing, title + "\n" + condition, 14)
		ui.action(viewing, "%s ile anlaş" % bidders[i],
			func(): return RealEstate.sign_viewing_lease(id, renovated, quote), ready)

func holding() -> void:
	var overview = ui.box(ui.body, Enterprise.company, "%s  ·  %s" % [Enterprise.player, Empire.rank_title()], "holding")
	var values = ui.row(overview)
	var net_worth := Enterprise.net_worth()
	var weekly := 0
	for cash in Enterprise.history.slice(-7):
		weekly += int(cash)
	ui.tile(values, "Net servet", ui.price(net_worth), ui.money_tone(net_worth))
	ui.tile(values, "7 günlük nakit sonucu", ui.price(weekly), ui.money_tone(weekly))
	var rank_title = ui.row(overview)
	ui.glyph(rank_title, "trophy", ui.GOLD)
	var rank_label: Label = ui.label(rank_title, "Şirket sıralaması", 15)
	rank_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank_label.add_theme_font_override("font", ui.strong)
	var ranks := [{"name": Enterprise.company, "value": Enterprise.net_worth()}]
	for i in range(5):
		ranks.append({"name": ["Yalın Grup", "Yeşilova Yatırım", "Meridyen İşletmeleri", "Günce Holding", "Kıyı Ticaret"][i],
			"value": roundi(pow(2.8, i) * (14500 + 53 * Clock.day))})
	ranks.sort_custom(func(a, b): return int(a.value) > int(b.value))
	for i in range(ranks.size()):
		_rank_line(overview, i + 1, ranks[i].name, int(ranks[i].value))
	ui.cards.card(ui.body, "holding", "expand", "Yeni pazarlara açıl", "Şube aç, şirket kur veya devral", _expansion, "globe")
	var progress: int = Enterprise.plan.growth_goals.size()
	ui.cards.card(ui.body, "holding", "growth", "Büyüme defteri",
		"%d / %d dönüm noktası" % [progress, Enterprise.plan.GROWTH_GOALS.size()], _growth, "trophy")
	for i in range(Enterprise.branches.size()):
		var branch: Dictionary = Enterprise.branches[i]
		ui.cards.card(ui.body, "holding", "branch_%d" % i, String(branch.title),
			"%s · Günlük net %s" % [Balance.city_data(branch.city).name, ui.price(branch.net)],
			func(detail: VBoxContainer): _branch_detail(detail, i, branch), "holding")

func _growth(card: VBoxContainer) -> void:
	for goal in Enterprise.plan.GROWTH_GOALS:
		if Enterprise.plan.growth_goals.has(goal.id):
			var line: HBoxContainer = ui.row(card)
			ui.glyph(line, "done", ui.money_tone(1), 17)
			var title: Label = ui.label(line, goal.title, 14)
			title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			ui.btn(card, goal.title, func():
				ui.tab = int(goal.tab)
				ui.market = int(goal.market)
				if goal.id == "partnership":
					ui.cards.selection["overview_jobs"] = "deals"
				elif goal.id == "new_city":
					ui.cards.selection["holding"] = "expand"
				ui.render())

func _expansion(expansion: VBoxContainer) -> void:
	var cities := OptionButton.new()
	var ids := Balance.city_ids()
	for id in ids:
		cities.add_item(String(Balance.city_data(id).name))
	expansion.add_child(cities)
	var district: Label = ui.label(expansion, "", 14)
	var open: Button = ui.primary(ui.action(expansion, "Salon şubesi aç", func(): return Enterprise.open_branch(ids[cities.selected])))
	var refresh := func():
		var info := Enterprise.branch_city_outlook(ids[cities.selected])
		district.text = "Açılış %s · Günlük gider %s\nTalep endeksi %d" % [
			ui.price(info.opening), ui.price(info.daily), info.demand]
		if not info.available:
			district.text += "\nBu şehirde zaten salonun var."
		open.disabled = not info.available or not GameState.can_afford(int(info.opening))
	cities.item_selected.connect(func(_selected): refresh.call())
	refresh.call()
	ui.label(expansion, "Şirket adı", 13).add_theme_color_override("font_color", ui.muted())
	var name = ui.field(expansion, "Şirket adını gir")
	ui.action(expansion, "Hizmet şirketi kur · " + ui.price(22000), func():
		return Enterprise.open_company("Hizmet", ids[cities.selected], 22000, name.text))
	ui.action(expansion, "Kurgusal şirketi devral · " + ui.price(32000), func():
		return Enterprise.open_company("Ticaret", ids[cities.selected], 32000, "Mavi Hat Ticaret"))

func _branch_detail(card: VBoxContainer, i: int, branch: Dictionary) -> void:
	ui.label(card, "%s · %s\nSermaye %s · Birikimli sonuç %s" % [Balance.city_data(branch.city).name,
		branch.sector, ui.price(branch.capital), ui.price(branch.total)], 14)
	var report: Dictionary = branch.get("last_finances", {})
	if not report.is_empty():
		var finances = ui.row(card)
		ui.tile(finances, "%d. gün geliri" % report.day, ui.price(report.income))
		ui.tile(finances, "Gider", ui.price(report.expense))
		var recent: Array = branch.get("cash_history", [])
		var total := 0
		for daily_net in recent:
			total += int(daily_net)
		ui.label(card, "Son %d günün neti  %s" % [recent.size(), ui.price(total)], 14).add_theme_color_override("font_color", ui.money_tone(total))
	if branch.sector == "Spor salonu":
		ui.label(card, "%d aktif üye" % branch.members)
	ui.action(card, "Yönetici işe al · " + ui.price(2400), func(): return Enterprise.hire_manager(i), not branch.manager)
	var funding = ui.amount(card, "Aktarım tutarı", 1000)
	ui.action(card, "Şirkete sermaye aktar", func(): return Enterprise.transfer(i, funding.text.to_int()))
	ui.action(card, "Ana kasaya sermaye çek", func(): return Enterprise.transfer(i, -funding.text.to_int()))
	ui.action(card, "Şirketi sat", func(): return Enterprise.sell_company(i))

func _rank_line(parent: Node, place: int, name: String, value: int) -> void:
	var mine := name == Enterprise.company
	var panel := PanelContainer.new()
	var style: StyleBoxFlat = ui.framed(ui.surface_tone() if mine else Color.TRANSPARENT, ui._outline() if mine else Color.TRANSPARENT, 7)
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	style.content_margin_left = 6
	style.content_margin_right = 6
	if not mine:
		style.border_color = ui._outline()
		style.border_width_top = 0
		style.border_width_left = 0
		style.border_width_right = 0
	parent.add_child(panel)
	var line = ui.row(panel)
	var position: Label = ui.label(line, "%d." % place, 13)
	position.autowrap_mode = TextServer.AUTOWRAP_OFF
	position.add_theme_color_override("font_color", ui.muted())
	ui.glyph(line, "trophy" if place <= 3 and not mine else "holding",
		ui.GOLD if place <= 3 and not mine else ui.muted(), 15)
	var title: Label = ui.label(line, name, 14)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var amount: Label = ui.label(line, ui.price(value), 14)
	amount.autowrap_mode = TextServer.AUTOWRAP_OFF
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if mine or place == 1:
		amount.add_theme_color_override("font_color", ui.money_tone(value))
