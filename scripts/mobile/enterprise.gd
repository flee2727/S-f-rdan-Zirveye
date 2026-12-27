extends Node
## Dikey oyunun ek verileri. Eski kayıtlar varsayılan değerlerle açılır.

const BusinessPlan = preload("res://scripts/mobile/business_plan.gd")

var plan := BusinessPlan.new()
var player := ""
var company := ""
var light := false
var branches: Array = []
var favorites: Array = []
var daily_report: Dictionary = {}
var history: Array = []
var arrears := 0
var tax_base := 0
var advancing := false
var pending_income := 0
var pending_expense := 0

func _ready() -> void:
	Events.transaction.connect(_on_transaction)
	Members.changed.connect(plan.track_first_week)
	Gym.changed.connect(plan.track_first_week)

func _on_transaction(amount: int, category: String, _label: String, _day: int) -> void:
	if active() and category != "sermaye":
		pending_income += maxi(0, amount)
		pending_expense += maxi(0, -amount)

func active() -> bool:
	return not company.is_empty()

func reset() -> void:
	from_dict({})

func new_game(player_name: String, company_name: String, city: String) -> bool:
	if player_name.strip_edges().is_empty() or company_name.strip_edges().is_empty():
		return false
	if not City.select(city):
		return false
	var use_light := light
	reset()
	light = use_light
	SaveManager.preserved_world.clear()
	Clock.reset()
	GameState.reset()
	for system in [Gym, Members, Staff, Market, Sim, Construction, RealEstate, Campaign,
			Empire, Ledger, VehicleTrade, Contractor, Progress, Quests]:
		system.reset()
	Quests.set_chain("management")
	player = player_name.strip_edges().left(32)
	company = company_name.strip_edges().left(32)
	Gym.gym_name = company
	Gym.starter_set()
	plan.start_first_week()
	VehicleTrade.ensure_market()
	Members.generate_prospects()
	return true

func inflation() -> float:
	return minf(1.8, 1.0 + float(maxi(0, Clock.day - 1)) * 0.002)

func car_index() -> float:
	return inflation() * (1.0 + sin(Clock.day * 0.31) * 0.14) * (0.8 + City.demand_mult() * 0.2)

func materials() -> float:
	return inflation() * (1.0 + sin(Clock.day * 0.23) * 0.12)

func demand_cycle() -> float:
	var seasonal: float = {"İlkbahar": 1.05, "Yaz": 1.12, "Sonbahar": 1.0, "Kış": 0.9}[season()]
	var competition := 1.0 - maxf(0.0, sin(Clock.day * 0.19 + City.demand_mult())) * 0.16
	return seasonal * competition

func season() -> String:
	return ["İlkbahar", "Yaz", "Sonbahar", "Kış"][int((Clock.day - 1) / 30) % 4]

func net_worth() -> int:
	var total := Empire.net_worth() - arrears
	for branch in branches:
		total += int(branch.cost) * 7 / 10 + int(branch.capital)
	return total

func branch_open_cost(city: String) -> int:
	if not Balance.CITIES.has(city):
		return 0
	return roundi(14000 * float(Balance.city_data(city).rent_mult) * inflation())

func branch_city_outlook(city: String) -> Dictionary:
	var data := Balance.city_data(city)
	if data.is_empty():
		return {}
	var available := city != City.selected and not branches.any(func(branch):
		return branch.city == city and branch.sector == "Spor salonu")
	return {"available": available, "opening": branch_open_cost(city),
		"daily": _branch_cost({"city": city, "manager": false}),
		"demand": roundi(float(data.demand_mult) * 100.0)}

func open_branch(city: String) -> bool:
	var outlook := branch_city_outlook(city)
	if outlook.is_empty() or not outlook.available:
		return false
	var title := String(Balance.city_data(city).name) + " Şubesi"
	return open_company("Spor salonu", city, int(outlook.opening), title)

func open_company(sector: String, city: String, cost: int, title: String) -> bool:
	if not Balance.CITIES.has(city) or cost < 1000 or title.strip_edges().is_empty():
		return false
	for branch in branches:
		if branch.city == city and String(branch.title).nocasecmp_to(title.strip_edges()) == 0:
			return false
	if not GameState.spend(cost, "isletme", "Şirket yatırımı"):
		return false
	branches.append({"city": city, "sector": sector, "title": title.strip_edges(), "capital": 0,
		"manager": false, "cost": cost, "net": 0, "total": 0, "members": 0})
	return true

func transfer(index: int, amount: int) -> bool:
	var branch: Dictionary = branches[index]
	if amount > 0:
		if not GameState.spend(amount, "sermaye", "Sermaye aktarımı"):
			return false
	elif amount == 0 or int(branch.capital) < -amount:
		return false
	else:
		GameState.earn(-amount, false, "sermaye", "Sermaye iadesi")
	branch.capital = int(branch.capital) + amount
	return true

func hire_manager(index: int) -> bool:
	var branch: Dictionary = branches[index]
	if branch.manager or not GameState.spend(2400, "isletme", "Yönetici işe alımı"):
		return false
	branch.manager = true
	return true

func sell_company(index: int) -> bool:
	if index < 0 or index >= branches.size():
		return false
	var branch: Dictionary = branches.pop_at(index)
	if branch.has("property"):
		var id := String(branch.property)
		RealEstate.occupied[id] = maxi(0, int(RealEstate.occupied.get(id, 0)) - 1)
	GameState.earn(int(branch.cost) * 7 / 10 + int(branch.capital), false, "isletme", "Şirket satışı")
	return true

func _charge(amount: int, category: String, label: String) -> void:
	var payable := mini(amount, GameState.money)
	if payable > 0:
		GameState.spend(payable, category, label)
	arrears += amount - payable

func _utilities_cost() -> int:
	return roundi((22 + Members.active_count() * 2) * inflation())

func _branch_cost(branch: Dictionary) -> int:
	var city := Balance.city_data(branch.city)
	return roundi((90 * float(city.rent_mult) + (60 if branch.manager else 0) * float(city.wage_mult)) * inflation())

func routine_costs() -> Dictionary:
	var branches_total := 0
	for branch in branches:
		branches_total += _branch_cost(branch)
	return {"rent": Members.daily_rent(), "staff": Staff.daily_wages(), "utilities": _utilities_cost(),
		"gallery": VehicleTrade.sales_staff * VehicleTrade.SALES_WAGE, "branches": branches_total}

func routine_cost_total() -> int:
	var total := 0
	for amount in routine_costs().values():
		total += int(amount)
	return total

func advance_day() -> bool:
	if advancing or not active() or (arrears > 0 and net_worth() <= 0):
		return false
	advancing = true
	var day := Clock.day
	if not Sim.active:
		Sim.start()
		Sim.paused = true
	var debt_opening := arrears
	plan.settle(day)
	Sim.end_day()
	_charge(_utilities_cost(), "salon", "Elektrik, su ve bakım")
	if Clock.day % 11 == 0:
		_charge(roundi(350 * inflation()), "salon", "Beklenmedik servis gideri")
	for branch in branches:
		var city := Balance.city_data(branch.city)
		var demand := float(city.demand_mult) * (1.12 if season() == "Yaz" else 1.0)
		branch.members = clampi(int(branch.members) + roundi(demand * (2 if branch.manager else 1)), 0, 40)
		var revenue := roundi((int(branch.members) * 12 + int(branch.capital) * 0.012) * demand)
		var cost := _branch_cost(branch)
		GameState.earn(revenue, true, "isletme", String(branch.title))
		_charge(cost, "isletme", "Şirket gideri")
		branch.net = revenue - cost
		branch.last_finances = {"day": day, "income": revenue, "expense": cost}
		var branch_history: Array = branch.get("cash_history", [])
		branch_history.append(branch.net)
		if branch_history.size() > 7:
			branch_history.pop_front()
		branch.cash_history = branch_history
		branch.total = int(branch.total) + int(branch.net)
	tax_base += pending_income - pending_expense - (arrears - debt_opening)
	if day % 7 == 0:
		_charge(maxi(0, tax_base / 10), "vergi", "Haftalık işletme vergisi")
		tax_base = 0
	if debt_opening > 0 and GameState.money > 0:
		var payment := mini(GameState.money, debt_opening)
		GameState.spend(payment, "borc", "Vadesi geçmiş borç ödemesi")
		arrears -= payment
	daily_report = {"day": day, "income": pending_income, "expense": pending_expense,
		"net": pending_income - pending_expense, "churn": Sim.last_summary().get("churned", 0)}
	pending_income = 0
	pending_expense = 0
	history.append(int(daily_report.net))
	if history.size() > 14:
		history.pop_front()
	advancing = false
	return true

func to_dict() -> Dictionary:
	return {"player": player, "company": company, "light": light,
		"branches": branches.duplicate(true), "favorites": favorites.duplicate(),
		"report": daily_report.duplicate(), "history": history.duplicate(),
		"arrears": arrears, "tax_base": tax_base,
		"pending_income": pending_income, "pending_expense": pending_expense, "business_plan": plan.to_dict()}

func from_dict(data: Dictionary) -> void:
	player = String(data.get("player", ""))
	company = String(data.get("company", ""))
	light = bool(data.get("light", false))
	branches = data.get("branches", []).duplicate(true)
	favorites = (data.get("favorites", []) as Array).map(func(id): return int(id))
	daily_report = data.get("report", {}).duplicate()
	history = data.get("history", []).duplicate()
	arrears = maxi(0, int(data.get("arrears", 0)))
	tax_base = int(data.get("tax_base", 0))
	advancing = false
	pending_income = int(data.get("pending_income", 0))
	pending_expense = int(data.get("pending_expense", 0))
	plan.from_dict(data.get("business_plan", {}))
