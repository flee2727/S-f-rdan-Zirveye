extends RefCounted

const DISTRICT := preload("res://assets/district.webp")

var ui: Control

func _init(dashboard: Control) -> void:
	ui = dashboard

func render() -> void:
	_headquarters()
	_next_action()
	_reports()
	_deals()
	_week()
	_budget()

func _headquarters() -> void:
	var card: VBoxContainer = ui.box(ui.body, "")
	var frame: StyleBoxFlat = ui.framed(ui.panel_tone(), ui.money_tone(1).lerp(ui._outline(), 0.60), 16)
	frame.shadow_size = 6
	frame.shadow_color = Color(0.04, 0.28, 0.25, 0.22)
	card.get_parent().add_theme_stylebox_override("panel", frame)
	var eyebrow = ui.label(card, "%s  ·  %s  ·  %d. gün" % [City.city_name(), Enterprise.season(), Clock.day], 12)
	eyebrow.add_theme_color_override("font_color", ui.money_tone(1))
	eyebrow.add_theme_font_override("font", ui.strong)
	var title = ui.label(card, Enterprise.company, 26)
	title.add_theme_font_override("font", ui.strong)
	ui.artwork(card, DISTRICT, 100)
	var essentials = ui.row(card)
	ui.tile(essentials, "Kasa", ui.price(GameState.money), ui.money_tone(GameState.money))
	ui.tile(essentials, "Şirket değeri", ui.price(Enterprise.net_worth()), Color.TRANSPARENT)

func _next_action() -> void:
	var blocked := Enterprise.arrears > 0 and Enterprise.net_worth() <= 0
	var card = ui.box(ui.body, "Bugün ne yapalım?", "", "market")
	var plan = Enterprise.plan
	var running: Dictionary = plan.agreement
	if not running.is_empty() and int(running.due) <= Clock.day:
		var pending: bool = plan.requirements(running).any(func(row): return not row.met)
		var status = ui.label(card, "Bugün teslim · %s" % running.title, 15)
		status.add_theme_color_override("font_color", ui.money_tone(-1 if pending else 1))
		if pending:
			ui.btn(card, "Eksik koşulları gör", func():
				ui.cards.selection["overview_jobs"] = "deals"
				ui.render(true)
				_focus_deals.call_deferred())
		else:
			ui.label(card, "%s tahsilata hazır." % ui.price(int(running.payment)), 13)
	if not Members.prospects.is_empty() and Members.free_capacity() > 0:
		var candidate: Dictionary = Members.prospects[0]
		var offer_price := Members.price_for(String(candidate.plan))
		ui.label(card, "%s · %s üyelik" % [candidate.name, Members.plan_label(String(candidate.plan))], 15)
		ui.primary(ui.action(card, "Üye kaydet  ·  +" + ui.price(offer_price), func(): return Members.sign_up(0)), "teal")
	elif plan.salon_steps.size() < plan.SALON_STEPS.size() and not plan.salon_steps.has("equip"):
		ui.label(card, "İlk ekipman yatırımını yaparak salonunu geliştir.", 14)
		ui.primary(ui.btn(card, "Salon hedeflerine git", func():
			ui.tab = 1
			ui.render()), "teal")
	var owns_car := not VehicleTrade.inventory.is_empty()
	if owns_car or (VehicleTrade.deals == 0 and not VehicleTrade.listings.is_empty()):
		var label := "Araç stokuna git" if owns_car else "İlk aracını bul"
		if owns_car and VehicleTrade.inventory.any(func(item): return int(item.get("buyer_offer", 0)) > 0):
			label = "Gelen araç teklifine bak"
		ui.btn(card, label, func():
			if owns_car:
				var target: Dictionary = VehicleTrade.inventory[0]
				for item in VehicleTrade.inventory:
					if int(item.get("buyer_offer", 0)) > 0:
						target = item
						break
				ui.cards.selection["vehicle_stock"] = str(target.id)
				ui.pages.jump_to_stock = true
			ui.tab = 2
			ui.market = 0
			ui.render())
	ui.action(card, "İflas · Gün ilerletilemiyor" if blocked else "Günü kapat ve ilerlet", Enterprise.advance_day, not blocked)

var deals_button: Button

func _focus_deals() -> void:
	await ui.get_tree().process_frame
	if is_instance_valid(deals_button) and deals_button.is_visible_in_tree():
		ui.scroller.ensure_control_visible(deals_button)

func _deals() -> void:
	var plan = Enterprise.plan
	var active: Dictionary = plan.agreement
	var offers: Array[Dictionary] = plan.offers()
	var partners := offers.filter(func(offer): return offer.has("sector")).size()
	var subtitle := "%d teklif" % offers.size()
	if partners > 0:
		subtitle += " · %d ortaklık" % partners
	if not active.is_empty():
		subtitle = "%s · %d. gün teslim" % [active.title, active.due]
	elif plan.last_signed_day == Clock.day:
		subtitle = "Yeni teklifler yarın"
	deals_button = ui.cards.card(ui.body, "overview_jobs", "deals", "Mahalle anlaşmaları", subtitle, _deal_details, "holding")

func _deal_details(parent: Node) -> void:
	var plan = Enterprise.plan
	var current: Dictionary = plan.agreement
	var result: Dictionary = plan.last_result
	if not result.is_empty():
		var outcome = ui.box(parent, "Son anlaşma", "%s · %d. gün" % [result.title, result.day], "cash")
		var success := bool(result.success)
		var outcome_text := (
			"Tahsilat %s · Hazırlık %s" % [ui.price(int(result.payout)), ui.price(int(result.cost))]
			if success else
			"Ödeme alınamadı · Hazırlık %s\nEksik: %s" % [ui.price(int(result.cost)), result.missing]
		)
		ui.label(outcome, outcome_text, 14).add_theme_color_override("font_color", ui.money_tone(1 if success else -1))
	if not current.is_empty():
		var delivery = ui.box(parent, current.title, "%s · Son gün %d" % [current.client, current.due], "cash")
		_conditions(delivery, current)
		ui.label(delivery, "Teslimde %s tahsil edilir." % ui.price(int(current.payment)), 13)
		return
	var market = ui.box(parent, "Yerel anlaşmalar", "Günde bir anlaşma imzala. Süre dolduğunda koşullar tamamlanmışsa ödeme alırsın.", "holding")
	if plan.last_signed_day == Clock.day:
		ui.label(market, "Yeni tekliflere yarın dönebilirsin.", 14)
		return
	var has_partnerships := false
	for offer in plan.offers():
		if offer.has("sector") and not has_partnerships:
			ui.label(market, "Sektörler arası ortaklıklar", 18)
			has_partnerships = true
		var subtitle := "%s · %d. gün teslim" % [offer.client, offer.due]
		ui.cards.card(market, "overview_contracts", offer.id, offer.title, subtitle,
			func(detail: VBoxContainer): _offer_detail(detail, offer), "cash" if offer.has("sector") else "holding")
	if not has_partnerships:
		ui.label(market, "Araç satınca, dükkân alınca veya ilk binanı bitirince ortaklık teklifleri açılır.", 13)

func _offer_detail(parent: VBoxContainer, offer: Dictionary) -> void:
	ui.label(parent, offer.story, 14)
	var quote = ui.row(parent)
	ui.chip(quote, "Hazırlık " + ui.price(int(offer.cost)), "", false)
	ui.chip(quote, "Teslimde " + ui.price(int(offer.payment)), "", true)
	ui.label(parent, "Son gün %d · İtibar +%.1f" % [offer.due, offer.reputation], 13)
	_conditions(parent, offer)
	if offer.has("sector"):
		ui.label(parent, "Bu ortaklığın ödemesi bir kez alınabilir.", 13)
	ui.action(parent, "Anlaşmayı imzala", func(): return Enterprise.plan.sign(offer.id, offer.day),
		GameState.can_afford(int(offer.cost)))

func _conditions(parent: Node, offer: Dictionary) -> void:
	for condition in Enterprise.plan.requirements(offer):
		var prefix := "Hazır" if condition.met else "Eksik"
		var suffix := "" if String(condition.detail).is_empty() else "  ·  " + String(condition.detail)
		var item = ui.label(parent, "%s  /  %s%s" % [prefix, condition.title, suffix], 13)
		item.add_theme_color_override("font_color", ui.money_tone(1) if condition.met else ui.muted())

func _week() -> void:
	var plan = Enterprise.plan
	if plan.week_until == 0 or (Clock.day > plan.week_until and not plan.can_claim()):
		return
	ui.cards.card(ui.body, "overview_jobs", "week", "Açılış haftası",
		"%d / %d hedef · Son gün %d" % [plan.completed_goals.size(), plan.GOALS.size(), plan.week_until],
		_week_details, "trophy")

func _week_details(card: VBoxContainer) -> void:
	var plan = Enterprise.plan
	var completed: int = plan.completed_goals.size()
	var progress := ProgressBar.new()
	progress.custom_minimum_size.y = 7
	progress.show_percentage = false
	progress.max_value = plan.GOALS.size()
	progress.value = completed
	progress.add_theme_stylebox_override("background", ui.framed(ui.surface_tone(), ui._outline(), 5))
	progress.add_theme_stylebox_override("fill", ui.framed(ui.ACCENT, ui.ACCENT, 5))
	card.add_child(progress)
	for goal in plan.GOALS:
		var met: bool = plan.completed_goals.has(goal.id)
		var item = ui.label(card, ("Tamamlandı · " if met else "") + String(goal.title), 14)
		item.add_theme_color_override("font_color", ui.money_tone(1) if met else ui.muted())
	var reward: String = ui.price(plan.FIRST_WEEK_REWARD)
	if plan.week_claimed:
		ui.label(card, "Açılış desteği alındı · " + reward, 13)
	elif plan.can_claim():
		ui.primary(ui.action(card, "Açılış desteğini al  ·  " + reward, plan.claim))
	else:
		ui.label(card, "Üç hedef tamamlanınca açılış desteği  ·  " + reward, 13)

func _reports() -> void:
	var report := Enterprise.daily_report
	if report.is_empty() and Enterprise.arrears == 0:
		return
	var card = ui.box(ui.body, "Son kapanış", "", "cash")
	if Enterprise.arrears > 0:
		ui.label(card, "Vadesi geçmiş borç: %s" % ui.price(Enterprise.arrears), 14).add_theme_color_override("font_color", ui.money_tone(-1))
	if report.is_empty():
		ui.label(card, "İlk kapanışta gelir ve gider dökümü burada görünecek.", 13)
		return
	var stats = ui.row(card)
	ui.tile(stats, "%d. gün gelir" % report.day, ui.price(report.income))
	ui.tile(stats, "Gider", ui.price(report.expense))
	ui.tile(stats, "Net nakit", ui.price(report.net), ui.money_tone(int(report.net)))
	if Enterprise.history.size() > 1:
		var chart := preload("res://scripts/mobile/visual.gd").new()
		chart.kind = "chart"
		chart.values = Enterprise.history
		card.add_child(chart)

func _budget() -> void:
	var total := Enterprise.routine_cost_total()
	ui.cards.card(ui.body, "overview_jobs", "budget", "Kapanış bütçesi",
		"Rutin gider tahmini · " + ui.price(total), _budget_detail, "cash")

func _budget_detail(parent: VBoxContainer) -> void:
	var costs := Enterprise.routine_costs()
	var labels := {"rent": "Salon kirası", "staff": "Salon maaşları", "utilities": "Elektrik, su ve bakım",
		"gallery": "Galeri maaşları", "branches": "Şube giderleri"}
	for key in labels:
		if int(costs[key]) > 0:
			ui.label(parent, "%s · %s" % [labels[key], ui.price(costs[key])], 14)
	var left := GameState.money - Enterprise.routine_cost_total()
	var text: String = ("Giderleri ayırınca kalan " if left >= 0 else "Giderler için eksik ") + ui.price(absi(left))
	ui.label(parent, text, 16).add_theme_color_override("font_color", ui.money_tone(left))
	ui.label(parent, "Gelirler, vergi, borç ve beklenmedik masraflar bu hesabın dışında.", 13)
