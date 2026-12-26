extends RefCounted

const GYM_FRONT := preload("res://assets/district.webp")

var ui

func _init(dashboard: Control) -> void:
	ui = dashboard

func render() -> void:
	_summary()
	_memberships()
	ui.cards.card(ui.body, "gym_sections", "staff", "Personel",
		"%d çalışan  ·  %s günlük maaş" % [Staff.hired.size(), ui.price(Staff.daily_wages())], _staff, "overview")
	ui.cards.card(ui.body, "gym_sections", "equipment", "Ekipman",
		"%d / %d alan kullanılıyor" % [Gym.used_slots(), Gym.slots()], _equipment, "tools")
	var queue := Members.prospects.size()
	ui.cards.card(ui.body, "gym_sections", "applications", "Üyelik başvuruları",
		"%d başvuru bekliyor" % queue if queue > 0 else "Açık salona dakikada bir başvuru", _applications, "holding")
	ui.cards.card(ui.body, "gym_sections", "care", "Salon bakımı",
		"Temizlik %%%d  ·  Kapasite ve bakım" % Gym.cleanliness, _care, "gym")
	ui.cards.card(ui.body, "gym_sections", "campaigns", "Reklam kampanyaları",
		"%d aktif kampanya" % Campaign.active.size(), _campaigns, "market")

func _summary() -> void:
	var card = ui.box(ui.body, Gym.gym_name, "", "gym")
	ui.artwork(card, GYM_FRONT, 110)
	var stats = ui.row(card)
	ui.chip(stats, "%d / %d üye" % [Members.active_count(), Members.capacity()], "", true)
	ui.chip(stats, "Memnuniyet %%%d" % Members.satisfaction(), "", false)
	var finances = ui.row(card)
	ui.chip(finances, "Günlük hasılat %s" % ui.price(Members.projected_daily_income()), "cash")
	ui.chip(finances, "İtibar %d" % GameState.reputation, "")

func _memberships() -> void:
	var plans = ui.box(ui.body, "Üyelik paketleri", "", "cash")
	var choices = ui.row(plans)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 8)
	details.hide()
	for id in Balance.plan_ids():
		ui.cards.choice(choices, details, "gym_plans", id, Members.plan_label(id), ui.price(Members.price_for(id)),
			func(body: VBoxContainer): _edit_plan(body, id))
	plans.add_child(details)

func _edit_plan(parent: Node, id: String) -> void:
	var editor = ui.box(parent, Members.plan_label(id), "%d günlük paket" % int(Balance.plan_data(id).days))
	var price = ui.amount(editor, "Paket fiyatı", Members.price_for(id))
	ui.primary(ui.action(editor, "Fiyatı kaydet", func():
		if not price.text.is_valid_int() or price.text.to_int() <= 0 or price.text.to_int() > Members.max_plan_price(id):
			Events.toast.emit("Paket fiyatı 1 ile %s arasında olmalı." % ui.price(Members.max_plan_price(id)))
			return false
		return Members.set_plan_price(id, price.text.to_int())), "teal")
	if Members.plan_prices.has(id):
		var default_price := Balance.plan_fee(id, Members.monthly_fee)
		ui.action(editor, "Varsayılan fiyata dön  ·  " + ui.price(default_price), func(): return Members.set_plan_price(id, 0))

func _care(parent: VBoxContainer) -> void:
	if Gym.clean_cost() > 0:
		ui.action(parent, "Temizlik yap  ·  " + ui.price(Gym.clean_cost()), Gym.clean)
	else:
		ui.label(parent, "Salon temiz. Şu an temizlik gerekmiyor.", 14)
	ui.action(parent, "Ekipman alanını artır  ·  " + ui.price(3000), func():
		if not GameState.spend(3000, "salon", "Kapasite yatırımı"):
			return false
		Gym.add_slot(2)
		return true)
	ui.cards.card(parent, "gym_care", "base_fee", "Temel aidat", ui.price(Members.monthly_fee),
		func(detail: VBoxContainer):
			ui.label(detail, "Özel fiyatı olmayan paketlerin tutarı temel aidattan hesaplanır.", 14)
			var amount = ui.amount(detail, "Temel aidat", Members.monthly_fee)
			ui.action(detail, "Temel aidatı güncelle", func():
				if not amount.text.is_valid_int() or amount.text.to_int() < Balance.FEE_MIN or amount.text.to_int() > Balance.FEE_MAX:
					Events.toast.emit("Aidat %s ile %s arasında olmalı." % [ui.price(Balance.FEE_MIN), ui.price(Balance.FEE_MAX)])
					return false
				Members.set_fee(amount.text.to_int())
				return true), "cash")

func _staff(parent: VBoxContainer) -> void:
	for id in Balance.staff_ids():
		var data := Balance.staff_data(id)
		var hired := Staff.is_hired(id)
		var status: String = "Çalışıyor · %s/gün" % ui.price(Staff.wage_of(id)) if hired else "%s işe alım" % ui.price(int(data.hire_cost))
		ui.cards.card(parent, "staff_roles", id, String(data.name), status, func(detail: VBoxContainer):
			ui.label(detail, "Günlük taban ücret: %s" % ui.price(int(data.daily_wage)), 14)
			if not Staff.is_hired(id):
				ui.primary(ui.action(detail, "İşe al  ·  " + ui.price(int(data.hire_cost)), func(): return Staff.hire(id)), "teal")
				return
			var bonus = ui.amount(detail, "Günlük prim", int(Staff.bonuses.get(id, 0)))
			ui.action(detail, "Primi güncelle", func():
				return Staff.set_bonus(id, bonus.text.to_int()) if bonus.text.is_valid_int() else false)
			ui.action(detail, "İşten çıkar", func(): return Staff.dismiss(id)), "overview")

func _equipment(parent: VBoxContainer) -> void:
	for index in range(Gym.installed.size()):
		var item: Dictionary = Gym.installed[index]
		ui.cards.card(parent, "gym_equipment", "installed_%d" % index, String(Balance.equipment_data(item.type).name),
			"Kondisyon %%%d" % item.condition, func(detail: VBoxContainer):
				var cost := Gym.repair_cost(index)
				ui.action(detail, "Bakım  ·  " + ui.price(cost), func(): return Gym.repair(index), cost > 0)
				ui.action(detail, "Ekipmanı sat", func():
					ui.cards.selection.erase("gym_equipment")
					return Gym.sell(index)), "tools")
	ui.cards.card(parent, "gym_equipment", "buy", "Ekipman satın al",
		"%d boş ekipman alanı" % Gym.free_slots(), _shop, "cash")
	if not Market.stock.is_empty():
		ui.cards.card(parent, "gym_equipment", "stock", "Depo", "%d ürün" % Market.stock.size(), func(detail: VBoxContainer):
			for index in range(Market.stock.size()):
				var stock_name := String(Balance.equipment_data(Market.stock[index]).name)
				ui.action(detail, "Sat  ·  " + stock_name, func(): return Market.sell_from_stock(index)), "holding")

func _shop(parent: VBoxContainer) -> void:
	for type in Balance.EQUIPMENT:
		var equipment := Balance.equipment_data(type)
		ui.cards.card(parent, "gym_shop", type, String(equipment.name), ui.price(Market.price_of(type)), func(detail: VBoxContainer):
			ui.action(detail, "Satın al ve kur  ·  " + ui.price(Market.price_of(type)),
				func(): return Gym.buy_mobile(type)), "tools")

func _applications(parent: VBoxContainer) -> void:
	ui.action(parent, "Aylık üyelik adayı çağır · " + ui.price(Members.EXPRESS_PROSPECT_COST),
		Members.invite_prospect, Members.can_add_prospect() and GameState.can_afford(Members.EXPRESS_PROSPECT_COST))
	if Members.prospects.is_empty():
		ui.label(parent, "Bekleyen başvuru yok.", 14)
		return
	for index in range(Members.prospects.size()):
		var lead: Dictionary = Members.prospects[index]
		ui.cards.card(parent, "gym_prospects", str(lead.id), lead.name, Members.plan_label(lead.plan), func(detail: VBoxContainer):
			ui.action(detail, "Üyeyi kaydet  ·  +" + ui.price(Members.price_for(lead.plan)),
				func(): return Members.sign_up(index), Members.free_capacity() > 0), "holding")

func _campaigns(parent: VBoxContainer) -> void:
	for id in Balance.campaign_ids():
		var active := Campaign.is_active(id)
		var summary: String = "%d gün kaldı" % Campaign.days_left(id) if active else ui.price(Campaign.cost_of(id))
		ui.cards.card(parent, "gym_campaigns", id, Campaign.label(id), summary, func(detail: VBoxContainer):
			if Campaign.is_active(id):
				ui.label(detail, "Kampanya çalışıyor.", 14)
			else:
				ui.action(detail, "Kampanyayı başlat  ·  " + ui.price(Campaign.cost_of(id)),
					func(): return Campaign.start(id)), "market")
