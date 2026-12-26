extends Node
## Üyeler (Aşama 8): kayıt, aidat planları, memnuniyet, yenileme ve kayıp.
## Panelden yönetilir; günlük gelir aktif üyelerden gelir.

signal changed()

var list: Array = []
var prospects: Array = []
const PROSPECT_INTERVAL := 60.0
const EXPRESS_PROSPECT_COST := 250
var prospect_remaining := PROSPECT_INTERVAL
var monthly_fee := Balance.BASE_MONTHLY_FEE
var plan_prices: Dictionary = {}
var marketing := 0
var total_revenue := 0
var total_churned := 0
var _next_id := 1
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 424242

func reset() -> void:
	plan_prices.clear()
	list.clear()
	prospects.clear()
	prospect_remaining = PROSPECT_INTERVAL
	monthly_fee = Balance.BASE_MONTHLY_FEE
	marketing = 0
	total_revenue = 0
	total_churned = 0
	_next_id = 1
	changed.emit()

func active_count() -> int:
	return list.size()

func capacity() -> int:
	return Balance.MEMBERS_BASE_CAPACITY + Gym.capacity_total() + Construction.customer_capacity_bonus()

func free_capacity() -> int:
	return maxi(0, capacity() - active_count())

func occupancy() -> float:
	var cap := capacity()
	if cap <= 0:
		return 0.0
	return clampf(float(active_count()) / float(cap), 0.0, 1.0)

## Üye başına günlük harcama (PT, kafe, dolap). Kalite ve personel etkisi dahil.
func daily_spend_per_member() -> float:
	var base := float(monthly_fee) / 30.0 * Balance.MEMBER_DAILY_SPEND_RATIO
	var quality := 0.75 + Gym.quality_score() * 0.5
	var staff_bonus := 1.0 + Staff.income_bonus()
	return base * quality * staff_bonus * Campaign.spend_multiplier()

func projected_daily_income() -> int:
	return int(round(daily_spend_per_member() * float(active_count())))

func projected_daily_cost() -> int:
	return daily_rent() + Staff.daily_wages()

func daily_rent() -> int:
	var base := float(Balance.DAILY_RENT + Gym.used_slots() * Balance.RENT_PER_SLOT)
	return int(round(base * City.rent_mult()))

func satisfaction() -> float:
	var score := Balance.MEMBER_SATISFACTION_START
	if Enterprise.active() and not list.is_empty():
		var premium := 0.0
		for member in list:
			var id := String(member.plan)
			var base_price := maxi(1, Balance.plan_fee(id, monthly_fee))
			premium += clampf(float(price_for(id)) / base_price - 1.0, -0.4, 2.0)
		score -= premium * 12.0 / list.size()
	score += Gym.quality_score() * 18.0
	score += float(Staff.hired.size()) * 4.0
	score -= clampf(float(monthly_fee - Balance.BASE_MONTHLY_FEE) / float(Balance.BASE_MONTHLY_FEE), -1.0, 1.5) * 14.0
	score -= maxf(0.0, occupancy() - 0.8) * 45.0
	score += float(marketing) * 0.8
	score -= Gym.cleanliness_penalty()
	if not Gym.is_open:
		score -= 30.0
	return clampf(score, 0.0, 100.0)

func plan_label(plan_id: String) -> String:
	return String(Balance.plan_data(plan_id).get("name", plan_id))

func price_for(id: String) -> int:
	return int(plan_prices.get(id, Balance.plan_fee(id, monthly_fee)))

func max_plan_price(id: String) -> int:
	return maxi(10000, Balance.plan_fee(id, Balance.FEE_MAX))

func set_plan_price(id: String, value: int) -> bool:
	if not Balance.plan_ids().has(id) or value < 0 or value > max_plan_price(id):
		return false
	if value == 0:
		plan_prices.erase(id)
	else:
		plan_prices[id] = value
	return true

func set_fee(value: int) -> void:
	monthly_fee = clampi(value, Balance.FEE_MIN, Balance.FEE_MAX)
	changed.emit()

func upgrade_marketing() -> bool:
	if marketing >= Balance.MARKETING_MAX:
		Events.toast.emit("Pazarlama zirvede.")
		return false
	if not GameState.spend(Balance.MARKETING_COST, "salon", "Pazarlama"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	marketing += 1
	Events.toast.emit("Pazarlama seviyesi %d oldu." % marketing)
	changed.emit()
	return true

func marketing_cost() -> int:
	return Balance.MARKETING_COST

## Gün başında gelen potansiyel üyeler. İtibar, fiyat, kalite ve pazarlama etkili.
func generate_prospects() -> int:
	prospects.clear()
	if not Gym.is_open:
		changed.emit()
		return 0
	var free := free_capacity()
	if free <= 0:
		return 0
	var price_factor := clampf(float(Balance.BASE_MONTHLY_FEE) / float(maxi(monthly_fee, 1)), 0.35, 1.4)
	var base := 1.0 + GameState.reputation * 0.05 + float(marketing) * 0.55 + Gym.quality_score() * 2.2
	var demand := City.demand_mult() * (1.0 + Campaign.demand_bonus())
	if Enterprise.active():
		demand *= Enterprise.demand_cycle()
	var count := int(clampf(round(base * price_factor * demand), 0.0, float(mini(free, 8))))
	for i in range(count):
		prospects.append(_make_prospect())
	changed.emit()
	return count

func can_add_prospect() -> bool:
	return Gym.is_open and prospects.size() < mini(8, free_capacity())

func advance_prospect_time(seconds: float) -> bool:
	if not can_add_prospect():
		return false
	prospect_remaining = maxf(0.0, prospect_remaining - seconds)
	if prospect_remaining > 0.0:
		return false
	_add_timed_prospect()
	return true

func invite_prospect() -> bool:
	if not can_add_prospect() or not GameState.spend(EXPRESS_PROSPECT_COST, "pazarlama", "Salon üyelik daveti"):
		return false
	_add_timed_prospect("aylik")
	return true

func _add_timed_prospect(plan := "") -> void:
	var candidate := _make_prospect()
	if not plan.is_empty():
		candidate.plan = plan
	prospects.append(candidate)
	prospect_remaining = PROSPECT_INTERVAL
	changed.emit()

func _make_prospect() -> Dictionary:
	var plans := Balance.plan_ids()
	var plan_id := String(plans[_rng.randi_range(0, plans.size() - 1)])
	var id := _next_id
	_next_id += 1
	return {
		"id": id,
		"name": _random_name(),
		"plan": plan_id,
		"interest": _rng.randf_range(0.55, 1.0),
	}

func _random_name() -> String:
	var first := String(Balance.MEMBER_FIRST_NAMES[_rng.randi_range(0, Balance.MEMBER_FIRST_NAMES.size() - 1)])
	var last := String(Balance.MEMBER_LAST_NAMES[_rng.randi_range(0, Balance.MEMBER_LAST_NAMES.size() - 1)])
	return "%s %s" % [first, last]

func sign_up(at: int) -> bool:
	if at < 0 or at >= prospects.size():
		return false
	if free_capacity() <= 0:
		Events.toast.emit("Salon kapasitesi dolu.")
		return false
	var prospect: Dictionary = prospects[at]
	var plan_id := String(prospect.get("plan", "aylik"))
	var fee := price_for(plan_id)
	GameState.earn(fee, true, "salon", "Üyelik aidatı")
	var days := int(Balance.plan_data(plan_id).get("days", 30))
	var member := {
		"id": _next_id,
		"name": String(prospect.get("name", "Üye")),
		"plan": plan_id,
		"fee": fee,
		"start_day": Clock.day,
		"end_day": Clock.day + days,
		"visits": 0,
		"satisfaction": satisfaction(),
		"paid_total": fee,
	}
	_next_id += 1
	prospects.remove_at(at)
	list.append(member)
	total_revenue += fee
	GameState.register_customer_served(0)
	Events.member_signed.emit(String(member["name"]))
	Events.toast.emit("Yeni üye: %s (%s)" % [member["name"], plan_label(plan_id)])
	changed.emit()
	return true

func skip_prospect(at: int) -> void:
	if at < 0 or at >= prospects.size():
		return
	prospects.remove_at(at)
	changed.emit()

func cancel_member(id: int) -> bool:
	for i in range(list.size()):
		if int(list[i]["id"]) == id:
			var member: Dictionary = list[i]
			list.remove_at(i)
			total_churned += 1
			GameState.add_reputation(-0.6)
			Events.member_churned.emit(String(member["name"]))
			Events.toast.emit("Üyelik iptal: %s" % member["name"])
			changed.emit()
			return true
	return false

## Gün sonu: günlük harcama geliri, yenileme ve kayıp.
func settle(day: int) -> Dictionary:
	var income := 0
	var renewals := 0
	var churned := 0
	var sat := satisfaction()
	if not list.is_empty() and Gym.is_open:
		var per_member := daily_spend_per_member()
		for member in list:
			var spend := int(round(per_member * float(member.get("interest", 1.0))))
			income += spend
			member["visits"] = int(member.get("visits", 0)) + 1
			member["satisfaction"] = sat
		if income > 0:
			GameState.earn(income, true, "salon", "Üye günlük harcaması")
	# Süresi dolan üyeler: memnuniyete göre yenileme veya ayrılık
	var kept: Array = []
	for member in list:
		var end_day := int(member.get("end_day", 0))
		if end_day > day:
			kept.append(member)
			continue
		var renew_chance := clampf(sat / 100.0, 0.05, 0.98)
		if _rng.randf() <= renew_chance:
			var plan_id := String(member.get("plan", "aylik"))
			var fee := price_for(plan_id)
			var days := int(Balance.plan_data(plan_id).get("days", 30))
			GameState.earn(fee, true, "salon", "Üyelik aidatı")
			member["end_day"] = day + days
			member["fee"] = fee
			member["paid_total"] = int(member.get("paid_total", 0)) + fee
			total_revenue += fee
			renewals += 1
			kept.append(member)
			continue
		churned += 1
		total_churned += 1
		Events.member_churned.emit(String(member["name"]))
		Events.toast.emit("Üye ayrıldı: %s" % member["name"])
	list = kept
	# Düşük memnuniyette ara kayıp
	if sat < Balance.MEMBER_CHURN_THRESHOLD and not list.is_empty():
		var risk := (Balance.MEMBER_CHURN_THRESHOLD - sat) / 100.0
		if _rng.randf() < risk * 0.35:
			var victim: Dictionary = list[_rng.randi_range(0, list.size() - 1)]
			list.erase(victim)
			churned += 1
			total_churned += 1
			Events.member_churned.emit(String(victim["name"]))
			Events.toast.emit("Üye ayrıldı: %s" % victim["name"])
	changed.emit()
	return {"income": income, "renewals": renewals, "churned": churned, "satisfaction": sat}

func average_visit_count() -> float:
	if list.is_empty():
		return 0.0
	var total := 0
	for member in list:
		total += int(member.get("visits", 0))
	return float(total) / float(list.size())

func to_dict() -> Dictionary:
	return {
		"list": list.duplicate(true),
		"prospects": prospects.duplicate(true),
		"prospect_remaining": prospect_remaining,
		"monthly_fee": monthly_fee,
		"plan_prices": plan_prices.duplicate(),
		"marketing": marketing,
		"total_revenue": total_revenue,
		"total_churned": total_churned,
		"next_id": _next_id,
	}

func from_dict(data: Dictionary) -> void:
	reset()
	prospect_remaining = clampf(float(data.get("prospect_remaining", PROSPECT_INTERVAL)), 0.0, PROSPECT_INTERVAL)
	for member in data.get("list", []):
		if typeof(member) != TYPE_DICTIONARY:
			continue
		var plan_id := String(member.get("plan", "aylik"))
		if not Balance.MEMBERSHIP_PLANS.has(plan_id):
			plan_id = "aylik"
		list.append({
			"id": int(member.get("id", 0)),
			"name": String(member.get("name", "Üye")),
			"plan": plan_id,
			"fee": int(member.get("fee", 0)),
			"start_day": int(member.get("start_day", 1)),
			"end_day": int(member.get("end_day", 30)),
			"visits": int(member.get("visits", 0)),
			"satisfaction": float(member.get("satisfaction", Balance.MEMBER_SATISFACTION_START)),
			"paid_total": int(member.get("paid_total", 0)),
		})
	for prospect in data.get("prospects", []):
		if typeof(prospect) != TYPE_DICTIONARY:
			continue
		prospects.append({
			"id": int(prospect.get("id", 0)),
			"name": String(prospect.get("name", "Aday")),
			"plan": String(prospect.get("plan", "aylik")),
			"interest": float(prospect.get("interest", 1.0)),
		})
	monthly_fee = int(data.get("monthly_fee", Balance.BASE_MONTHLY_FEE))
	plan_prices = data.get("plan_prices", {}).duplicate()
	marketing = int(data.get("marketing", 0))
	total_revenue = int(data.get("total_revenue", 0))
	total_churned = int(data.get("total_churned", 0))
	_next_id = int(data.get("next_id", 1))
	changed.emit()
