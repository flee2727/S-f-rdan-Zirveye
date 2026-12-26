extends RefCounted

var ui

func _init(dashboard: Control) -> void:
	ui = dashboard

func gym() -> void:
	var summary = ui.box(ui.body, Gym.gym_name, "%d / %d üye · Memnuniyet %d%% · İtibar %d\nTemizlik %d%% · Günlük tahmini hasılat %s" % [
		Members.active_count(), Members.capacity(), Members.satisfaction(), GameState.reputation,
		Gym.cleanliness, ui.money(Members.projected_daily_income())])
	ui.art(summary, "gym")
	ui.action(summary, "Temizlik  ·  " + ui.money(Gym.clean_cost()), Gym.clean, Gym.clean_cost() > 0)
	ui.action(summary, "Ekipman alanını artır  ·  ₺3.000", func():
		if not GameState.spend(3000, "salon", "Kapasite yatırımı"):
			return false
		Gym.add_slot(2)
		return true)
	var plans = ui.box(ui.body, "Üyelik paketleri")
	for id in Balance.plan_ids():
		ui.label(plans, "%s  ·  %s" % [Members.plan_label(id), ui.money(Members.price_for(id))])
	var fee = ui.amount(plans, "Aylık ücret", Members.monthly_fee)
	ui.action(plans, "Temel aidatı güncelle", func(): Members.set_fee(fee.text.to_int()))
	var per_plan := OptionButton.new()
	for id in Balance.plan_ids():
		per_plan.add_item(Members.plan_label(id))
	plans.add_child(per_plan)
	var price = ui.amount(plans, "Paket ücreti", 0)
	ui.action(plans, "Paket fiyatını uygula (0 = varsayılan)", func():
		return Members.set_plan_price(Balance.plan_ids()[per_plan.selected], price.text.to_int()))
	var leads = ui.box(ui.body, "Üyelik başvuruları", "Yeni adaylar gün sonunda gelir.")
	for index in range(Members.prospects.size()):
		var lead: Dictionary = Members.prospects[index]
		ui.action(leads, "%s · %s · Kaydet" % [lead.name, Members.plan_label(lead.plan)], func():
			return Members.sign_up(index), Members.free_capacity() > 0)
	var equipment = ui.box(ui.body, "Ekipman", "%d / %d alan kullanılıyor" % [Gym.used_slots(), Gym.slots()])
	for i in range(Gym.installed.size()):
		var item: Dictionary = Gym.installed[i]
		ui.label(equipment, "%s · Kondisyon %d%%" % [Balance.equipment_data(item.type).name, item.condition])
		ui.action(equipment, "Bakım · " + ui.money(Gym.repair_cost(i)), func(): return Gym.repair(i), Gym.repair_cost(i) > 0)
		ui.action(equipment, "Ekipmanı sat", func(): return Gym.sell(i))
	var picker := OptionButton.new()
	var types := Balance.EQUIPMENT.keys()
	for type in types:
		picker.add_item("%s · %s" % [Balance.equipment_data(type).name, ui.money(Market.price_of(type))])
	equipment.add_child(picker)
	ui.action(equipment, "Satın al ve kur", func(): return Gym.buy_mobile(types[picker.selected]))
	for i in range(Market.stock.size()):
		var item_name := String(Balance.equipment_data(Market.stock[i]).name)
		ui.action(equipment, "Depodan sat · " + item_name, func(): return Market.sell_from_stock(i))
	var staff = ui.box(ui.body, "Personel", "Günlük maaş toplamı " + ui.money(Staff.daily_wages()))
	for id in Balance.staff_ids():
		var data := Balance.staff_data(id)
		ui.label(staff, "%s  ·  %d çalışan" % [data.name, Staff.size_of_role(id)])
		ui.action(staff, "İşe al", func(): return Staff.hire(id))
		if Staff.is_hired(id):
			ui.label(staff, "Taban ve prim: %s/gün (şehir katsayısı hariç)" % ui.money(Staff.wage_of(id)))
			var bonus = ui.amount(staff, "Günlük prim", int(Staff.bonuses.get(id, 0)))
			ui.action(staff, "Primi güncelle", func(): return Staff.set_bonus(id, bonus.text.to_int()))
			ui.action(staff, "İşten çıkar", func(): return Staff.dismiss(id))
	var ads = ui.box(ui.body, "Reklam kampanyaları")
	for id in Balance.campaign_ids():
		ui.action(ads, "%s · %s" % [Campaign.label(id), ("%d gün kaldı" % Campaign.days_left(id)) if Campaign.is_active(id) else ui.money(Campaign.cost_of(id))],
			func(): return Campaign.start(id), not Campaign.is_active(id))

func market_page() -> void:
	var selector = ui.row(ui.body)
	var titles := ["Oto galerisi", "İnşaat", "Emlak"]
	for i in range(titles.size()):
		var button = ui.btn(selector, titles[i], func():
			ui.market = i
			ui.render())
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == ui.market:
			ui.primary(button)
	match int(ui.market):
		0: vehicles()
		1: construction()
		2: estates()

func vehicles() -> void:
	var summary = ui.box(ui.body, "Araç pazarı", "%d kurgusal model · Endeks %.1f" % [Balance.car_ids().size(), Enterprise.car_index() * 100])
	ui.art(summary, "car")
	if not VehicleTrade.is_unlocked():
		ui.action(summary, "Galeri aç  ·  " + ui.money(Balance.GALLERY_OPEN_COST), VehicleTrade.unlock)
		return
	ui.label(summary, "Stok %d / %d  ·  Gerçekleşen kâr %s" % [VehicleTrade.inventory.size(), VehicleTrade.slots, ui.money(VehicleTrade.realized_profit)])
	ui.action(summary, "Kapasiteyi artır  ·  " + ui.money(VehicleTrade.expand_cost()), VehicleTrade.expand)
	ui.action(summary, "Satış danışmanı  ·  ₺3.500 (%d)" % VehicleTrade.sales_staff, VehicleTrade.hire_salesperson, VehicleTrade.sales_staff < 3)
	var filters = ui.box(ui.body, "İlan filtreleri")
	var segment_picker := OptionButton.new()
	var segments := ["", "Hatchback", "Sedan", "SUV", "Ticari", "Coupé"]
	for value in segments:
		segment_picker.add_item("Tüm kasalar" if value.is_empty() else value)
	filters.add_child(segment_picker)
	segment_picker.select(maxi(0, segments.find(ui.segment)))
	segment_picker.item_selected.connect(func(i: int):
		ui.segment = segments[i]
		ui.render(true))
	var sorting := OptionButton.new()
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
		visible += 1
		var card = ui.box(ui.body, VehicleTrade.vehicle_label(item), "%d km · %s · %s\nKondisyon %d%% · %s\nPiyasa %s · Satıcı %s\nHasar: %s\nSon bakım: %d km" % [
			item.km, model.get("fuel", "Benzin"), model.get("gear", "Manuel"), item.condition, item.seller,
			ui.money(VehicleTrade.fair_value(item)), ui.money(VehicleTrade.agreed_price(item)),
			VehicleTrade.fault_names(item, bool(item.revealed)), int(item.get("service_km", 0))])
		ui.art(card, "car", 1.0, model.segment)
		ui.action(card, "Favoriden çıkar" if Enterprise.favorites.has(id) else "Favoriye ekle", func():
			if Enterprise.favorites.has(id):
				Enterprise.favorites.erase(id)
			else:
				Enterprise.favorites.append(id))
		ui.action(card, "Ekspertiz  ·  " + ui.money(VehicleTrade.expertise_price()), func(): return VehicleTrade.run_expertise(id), not item.revealed)
		var bid = ui.amount(card, "Teklif", int(item.ask))
		ui.action(card, "Satıcıya teklif gönder", func(): return VehicleTrade.offer(id, bid.text.to_int()).kind != "reject")
		if int(item.counter) > 0:
			ui.action(card, "Karşı teklifi kabul et · " + ui.money(item.counter), func(): return VehicleTrade.accept_counter(id))
		ui.action(card, "Satın al  ·  " + ui.money(VehicleTrade.agreed_price(item)), func(): return VehicleTrade.buy(id), VehicleTrade.free_slots() > 0)
	if visible == 0:
		ui.label(ui.body, "Bu filtrelere uyan ilan yok.")
	for i in range(VehicleTrade.inventory.size()):
		var item: Dictionary = VehicleTrade.inventory[i]
		var card = ui.box(ui.body, VehicleTrade.vehicle_label(item), "Stok · Maliyet %s · Piyasa %s\n%d gündür galeride" % [
			ui.money(item.expenses), ui.money(VehicleTrade.fair_value_of(item)), item.days_held])
		ui.action(card, "Onarım ve bakım · " + ui.money(VehicleTrade.repair_cost(i)), func(): return VehicleTrade.repair(i), VehicleTrade.repair_cost(i) > 0)
		ui.action(card, "Temizle  ·  ₺300", func(): return VehicleTrade.detail(i), not bool(item.get("detailed", false)))
		var ask = ui.amount(card, "Satış fiyatı", int(item.ask) if int(item.ask) > 0 else VehicleTrade.suggested_price(i))
		ui.action(card, "Satış ilanı yayınla / güncelle", func():
			if ask.text.to_int() <= 0:
				return false
			VehicleTrade.set_ask(i, ask.text.to_int())
			return true)
		if int(item.ask) > 0:
			ui.label(card, "İlan fiyatı %s  ·  Hedef kâr %s" % [ui.money(item.ask), ui.money(VehicleTrade.profit_of(i))])
		var offer := int(item.get("buyer_offer", 0))
		if offer > 0:
			ui.action(card, "Alıcı teklifini kabul et  ·  " + ui.money(offer), func(): return VehicleTrade.accept_buyer(i))
			var counter = ui.amount(card, "Karşı teklif", int(item.ask))
			ui.action(card, "Alıcıya karşı teklif ver", func(): return VehicleTrade.counter_buyer(i, counter.text.to_int()))

func construction() -> void:
	var summary = ui.box(ui.body, "Müteahhitlik", "Beton, demir, işçilik ve ruhsat proje bütçesine dahildir.")
	ui.art(summary, "building", 0.8)
	if not Contractor.is_unlocked():
		ui.action(summary, "Ofis aç  ·  " + ui.money(Balance.CONTRACTOR_OPEN_COST), Contractor.unlock)
		return
	for id in Balance.land_ids():
		var data := Balance.land_data(id)
		var card = ui.box(ui.body, data.name, "%s · %s · %d m²\n%s" % [City.city_name(), data.zone, data.area, data.desc])
		if not Contractor.land_owned(id):
			ui.art(card, "land")
			ui.action(card, "Arsayı al  ·  " + ui.money(data.price), func(): return Contractor.buy_land(id))
			continue
		var project := Contractor.find_project(id)
		if String(project.project_id).is_empty():
			for project_id in Balance.land_projects(id):
				var spec := Balance.project_data(project_id)
				ui.action(card, "%s · %s" % [spec.name, ui.money(Contractor.project_price(project_id))],
					func(): return Contractor.start_project(id, project_id))
			continue
		var idx := Contractor.projects.find(project)
		ui.art(card, "building", Contractor.progress_ratio(project))
		ui.label(card, "%s · %s\nBütçe %s · Gerçekleşen sonuç %s" % [Contractor.project_title(project),
			Contractor.stage_label(project), ui.money(project.cost), ui.money(int(project.revenue) - int(project.cost))])
		if not Contractor.is_completed(project):
			ui.label(card, "%d / %d gün · %d ekip" % [project.days_done, project.days_total, int(project.get("crews", 1))])
			ui.action(card, "Ek ekip tut · ₺2.500", func(): return Contractor.add_crew(idx), int(project.get("crews", 1)) < 3)
		var units := Contractor.units_of(idx)
		for i in range(units.size()):
			var unit: Dictionary = units[i]
			ui.label(card, "Birim %d · %s" % [unit.no, Contractor.unit_status_label(unit.status)])
			if unit.status == "sahip":
				ui.action(card, "Sat  ·  " + ui.money(unit.value), func(): return Contractor.sell_unit(idx, i))
				ui.action(card, "Kirala  ·  " + ui.money(unit.rent) + "/gün", func(): return Contractor.rent_unit(idx, i))

func estates() -> void:
	var summary = ui.box(ui.body, "Emlak portföyü", "%s  ·  %d mülk  ·  Değer %s" % [City.city_name(), RealEstate.total_owned(), ui.money(RealEstate.portfolio_value())])
	ui.art(summary, "building")
	for id in Balance.property_ids():
		var spec := Balance.property_data(id)
		var card = ui.box(ui.body, spec.name, "%s\n%d mülk · Tavsiye edilen kira %s/gün" % [spec.desc, RealEstate.count(id), ui.money(spec.rent)])
		ui.action(card, "Satın al  ·  " + ui.money(RealEstate.price_of(id)), func(): return RealEstate.buy(id))
		if RealEstate.count(id) > 0:
			ui.label(card, RealEstate.lease_status(id))
			var rent = ui.amount(card, "Günlük kira", RealEstate.ask_rent(id))
			ui.action(card, "Kira ilanı ver", func(): return RealEstate.list_rent(id, rent.text.to_int()))
			ui.action(card, "Tadilat  ·  " + ui.money(RealEstate.renovation_cost(id)), func(): return RealEstate.renovate(id))
			if id == "dukkan":
				ui.action(card, "Kendi dükkânında salon aç  ·  ₺6.000", RealEstate.open_gym)
			ui.action(card, "Bir mülk sat  ·  " + ui.money(RealEstate.resale_of(id)), func(): return RealEstate.sell(id))

func holding() -> void:
	var overview = ui.box(ui.body, Enterprise.company, "%s · %s\nNet servet %s\n7 günlük nakit sonucu %s" % [
		Enterprise.player, Empire.rank_title(), ui.money(Enterprise.net_worth()),
		ui.money(Enterprise.history.slice(-7).reduce(func(total, value): return total + int(value), 0))])
	var ranks := [{"name": Enterprise.company, "value": Enterprise.net_worth()}]
	for i in range(5):
		ranks.append({"name": ["Yalın Grup", "Yeşilova Yatırım", "Meridyen İşletmeleri", "Günce Holding", "Kıyı Ticaret"][i],
			"value": roundi(pow(2.8, i) * (14500 + 53 * Clock.day))})
	ranks.sort_custom(func(a, b): return int(a.value) > int(b.value))
	for i in range(ranks.size()):
		ui.label(overview, "%d. %s  ·  %s" % [i + 1, ranks[i].name, ui.money(ranks[i].value)], 15)
	var expansion = ui.box(ui.body, "Yeni pazarlara açıl")
	var cities := OptionButton.new()
	var ids := Balance.city_ids()
	for id in ids:
		cities.add_item(String(Balance.city_data(id).name))
	expansion.add_child(cities)
	ui.action(expansion, "Salon şubesi aç", func(): return Enterprise.open_branch(ids[cities.selected]))
	var name = ui.field(expansion, "Şirket adı")
	ui.action(expansion, "Hizmet şirketi kur · ₺22.000", func():
		return Enterprise.open_company("Hizmet", ids[cities.selected], 22000, name.text))
	ui.action(expansion, "Kurgusal şirketi devral · ₺32.000", func():
		return Enterprise.open_company("Ticaret", ids[cities.selected], 32000, "Mavi Hat Ticaret"))
	for i in range(Enterprise.branches.size()):
		var branch: Dictionary = Enterprise.branches[i]
		var card = ui.box(ui.body, branch.title, "%s · %s\nSermaye %s · Günlük net %s\nBirikimli sonuç %s" % [
			Balance.city_data(branch.city).name, branch.sector, ui.money(branch.capital),
			ui.money(branch.net), ui.money(branch.total)])
		if branch.sector == "Spor salonu":
			ui.label(card, "%d aktif üye" % branch.members)
		ui.action(card, "Yönetici işe al · ₺2.400", func(): return Enterprise.hire_manager(i), not branch.manager)
		var funding = ui.amount(card, "Aktarım tutarı", 1000)
		ui.action(card, "Şirkete sermaye aktar", func(): return Enterprise.transfer(i, funding.text.to_int()))
		ui.action(card, "Ana kasaya sermaye çek", func(): return Enterprise.transfer(i, -funding.text.to_int()))
		ui.action(card, "Şirketi sat", func(): return Enterprise.sell_company(i))
