extends RefCounted
## Yerel anlaşmalar bir oyun günü ve işletmenin gerçek durumuna bağlıdır.

const FIRST_WEEK_REWARD := 950
const GOALS := [
	{"id": "members", "title": "3 aktif üyeye ulaş"},
	{"id": "deal", "title": "Bir yerel anlaşmayı tamamla"},
	{"id": "equipment", "title": "Salona bir ekipman ekle"},
]
const OFFERS := [
	{"id": "open_house", "title": "Mahalle tanışma seansı", "client": "Mahalle derneği",
		"story": "Dernek, yeni salonunu üyelerine tanıtmak için bir seans ayırmak istiyor.",
		"cost": 150, "payment": 750, "days": 1, "reputation": 1.4, "requirements": {"members": 1, "clean": 70}},
	{"id": "local_team", "title": "Kulübün antrenman günü", "client": "Amatör spor kulübü",
		"story": "Hafta sonu antrenmanı için ekipman dolu ve bakımlı bir salon arıyorlar.",
		"cost": 400, "payment": 2200, "days": 3, "reputation": 2.6, "requirements": {"members": 4, "equipment": 3, "condition": 78}},
	{"id": "workplace", "title": "Öğle arası programı", "client": "Yakındaki iş merkezi",
		"story": "Ofis çalışanlarına düzenli bir grup seansı verecek antrenör arıyorlar.",
		"cost": 440, "payment": 1800, "days": 2, "reputation": 2.2, "requirements": {"members": 3, "trainer": 1}},
	{"id": "neighbor", "title": "Esnafla ortak tanıtım", "client": "Çarşı esnafı",
		"story": "Çarşı işletmeleri, memnun üyelerin tavsiyesiyle yeni bir müşteri ağı kuruyor.",
		"cost": 260, "payment": 1160, "days": 2, "reputation": 1.8, "requirements": {"members": 3, "satisfaction": 75}},
	{"id": "studio", "title": "Küçük grup atölyesi", "client": "Spor topluluğu",
		"story": "Topluluk, temiz ve donanımlı bir alanda küçük grup buluşması planlıyor.",
		"cost": 320, "payment": 1450, "days": 2, "reputation": 1.9, "requirements": {"equipment": 3, "clean": 82}},
	{"id": "retail", "title": "Vitrin tanıtımı", "client": "Yerel spor mağazası",
		"story": "Mağaza, ekipmanını işlek ve memnun üyeleri olan bir salonda tanıtmak istiyor.",
		"cost": 390, "payment": 1900, "days": 2, "reputation": 2.0, "requirements": {"members": 6, "satisfaction": 72}},
]

const PARTNERSHIPS := [
	{"id": "sports_day", "title": "Mahalle Spor Günü", "client": "Gençlik merkezi", "sector": "arac",
		"story": "Salonu spor gününe hazırla. Malzemeleri taşımak için temiz, arızasız bir aracı teslim gününe kadar stokta tut.",
		"cost": 500, "payment": 2400, "days": 2, "reputation": 2.6,
		"requirements": {"members": 3, "clean": 75, "event_vehicle": 1}},
	{"id": "shop_opening", "title": "Çarşı Açılışı", "client": "Çarşı esnafı", "sector": "emlak",
		"story": "Kendi dükkânında salon şubesi aç. Açılış antrenmanını bir antrenörle karşıla.",
		"cost": 800, "payment": 3400, "days": 3, "reputation": 3.0,
		"requirements": {"shop_gym": 1, "trainer": 1}},
	{"id": "first_keys", "title": "İlk Anahtar Teslimi", "client": "Mahalle kooperatifi", "sector": "insaat",
		"story": "Bitirdiğin binada bir birimi kirala. Mahalledeki diğer mülklerinden birinde de kiracın olsun.",
		"cost": 1500, "payment": 6200, "days": 3, "reputation": 3.8,
		"requirements": {"construction_leases": 1, "property_leases": 1}},
]

const SALON_STEPS := [
	{"id": "welcome", "title": "İlk üyeni kaydet"},
	{"id": "equip", "title": "Salona ekipman ekle"},
	{"id": "close", "title": "İlk hesabı kapat"},
]

const GROWTH_GOALS := [
	{"id": "first_sale", "title": "İlk araç satışı", "tab": 2, "market": 0},
	{"id": "gallery", "title": "İlk galeri", "tab": 2, "market": 0},
	{"id": "first_lease", "title": "İlk kiracı", "tab": 2, "market": 2},
	{"id": "first_build", "title": "İlk bina", "tab": 2, "market": 1},
	{"id": "new_city", "title": "Başka şehirde ilk şube", "tab": 3, "market": 0},
	{"id": "partnership", "title": "İlk sektör ortaklığı", "tab": 0, "market": 0},
]

var growth_goals: Array = []
var completed_partnerships: Array = []
var salon_steps: Array = []
var agreement: Dictionary = {}
var last_result: Dictionary = {}
var fulfilled := 0
var last_signed_day := 0
var week_until := 0
var completed_goals: Array = []
var week_claimed := false

func start_first_week() -> void:
	week_until = Clock.day + 6

func offers() -> Array[Dictionary]:
	var first := posmod(Clock.day - 1, OFFERS.size())
	var available: Array[Dictionary] = []
	for offset in range(2):
		available.append(_date_offer(OFFERS[(first + offset) % OFFERS.size()]))
	for partnership in PARTNERSHIPS:
		if not completed_partnerships.has(partnership.id) and _partnership_available(partnership.id):
			available.append(_date_offer(partnership))
	return available

func _date_offer(template: Dictionary) -> Dictionary:
	var offer := template.duplicate(true)
	offer.day = Clock.day
	offer.due = Clock.day + int(offer.days) - 1
	return offer

func _partnership_available(id: String) -> bool:
	match id:
		"sports_day":
			return VehicleTrade.deals > 0
		"shop_opening":
			return RealEstate.count("dukkan") > 0
		"first_keys":
			return Contractor.projects.any(func(project): return Contractor.is_completed(project))
	return false

func _is_event_vehicle(item: Dictionary) -> bool:
	return bool(item.get("detailed", false)) and (item.get("faults", []) as Array).is_empty()

func needs_this_vehicle(item: Dictionary) -> bool:
	if agreement.get("id") != "sports_day" or not _is_event_vehicle(item):
		return false
	return not VehicleTrade.inventory.any(func(car):
		return int(car.id) != int(item.id) and _is_event_vehicle(car))

func requirements(offer: Dictionary) -> Array[Dictionary]:
	var current := {
		"members": Members.active_count(), "clean": int(Gym.cleanliness),
		"equipment": Gym.installed.size(), "trainer": Staff.size_of_role("trainer"),
		"event_vehicle": int(VehicleTrade.inventory.any(_is_event_vehicle)),
		"shop_gym": int(RealEstate.occupied.get("dukkan", 0)),
		"construction_leases": Contractor.rented_units(),
		"property_leases": int(RealEstate.daily_rent() > 0),
		"condition": int(Gym.average_condition()), "satisfaction": int(Members.satisfaction()),
	}
	var labels := {"members": "Aktif üye", "clean": "Temizlik", "equipment": "Ekipman",
		"trainer": "Antrenör", "condition": "Ekipman kondisyonu", "satisfaction": "Memnuniyet",
		"event_vehicle": "Stokta temiz ve arızasız araç", "shop_gym": "Kendi dükkânında salon",
		"construction_leases": "Projende kiralanan birim", "property_leases": "Portföyde kiracılı mülk"}
	var rows: Array[Dictionary] = []
	if String(offer.get("sector", "salon")) in ["salon", "arac", "emlak"]:
		rows.append({"title": "Salon açık", "detail": "", "met": Gym.is_open})
	for key in offer.requirements:
		var target := int(offer.requirements[key])
		var actual := int(current[key])
		var percent := "%" if key in ["clean", "condition", "satisfaction"] else ""
		rows.append({"title": labels[key], "detail": "%s%d / %s%d" % [percent, actual, percent, target], "met": actual >= target})
	return rows

func sign(id: String, offer_day: int) -> bool:
	if not Enterprise.active() or not agreement.is_empty() or last_signed_day == Clock.day or offer_day != Clock.day:
		return false
	for offer in offers():
		if offer.id != id:
			continue
		if not GameState.spend(int(offer.cost), String(offer.get("sector", "salon")), String(offer.title) + " hazırlığı"):
			return false
		agreement = offer
		last_signed_day = Clock.day
		return true
	return false

## Koşullar kapanış düğmesine basıldığı andaki verilerle değerlendirilir.
func settle(closing_day: int) -> void:
	if agreement.is_empty() or closing_day < int(agreement.due):
		return
	var offer := agreement
	agreement = {}
	var missing := PackedStringArray()
	for row in requirements(offer):
		if not row.met:
			missing.append(String(row.title))
	var success := missing.is_empty()
	var payout := int(offer.payment) if success else 0
	last_result = {"title": offer.title, "day": closing_day, "success": success,
		"payout": payout, "cost": int(offer.cost), "missing": ", ".join(missing)}
	if success:
		fulfilled += 1
		var category := String(offer.get("sector", "salon"))
		if offer.has("sector"):
			completed_partnerships.append(String(offer.id))
		GameState.earn(payout, true, category, String(offer.title) + " hakedişi")
		GameState.add_reputation(float(offer.reputation))
	track_first_week()

func track_first_week() -> void:
	if week_until == 0 or Clock.day > week_until:
		return
	for item in GOALS:
		var id := String(item.id)
		if completed_goals.has(id):
			continue
		var met := false
		match id:
			"members": met = Members.active_count() >= 3
			"deal": met = fulfilled > 0
			"equipment": met = Gym.installed.size() >= 3
		if met:
			completed_goals.append(id)

func can_claim() -> bool:
	return week_until > 0 and not week_claimed and completed_goals.size() == GOALS.size()

func claim() -> bool:
	if not can_claim():
		return false
	week_claimed = true
	GameState.earn(FIRST_WEEK_REWARD, true, "salon", "İlk hafta açılış desteği")
	return true

func track_salon_steps() -> PackedStringArray:
	var done := PackedStringArray()
	var reached := {
		"welcome": Members.active_count() > 0 or Members.total_revenue > 0,
		"equip": Gym.installed.size() >= 3,
		"close": not Enterprise.daily_report.is_empty(),
	}
	for step in SALON_STEPS:
		if reached[step.id] and not salon_steps.has(step.id):
			salon_steps.append(step.id)
			done.append(step.title)
	return done

func track_growth() -> PackedStringArray:
	var newly_done := PackedStringArray()
	var reached := {
		"first_sale": VehicleTrade.deals > 0,
		"gallery": VehicleTrade.is_unlocked(),
		"first_lease": RealEstate.daily_rent() > 0 or Contractor.rented_units() > 0,
		"first_build": Contractor.projects.any(func(project): return Contractor.is_completed(project)),
		"new_city": Enterprise.branches.any(func(branch): return branch.city != City.selected and branch.sector == "Spor salonu"),
		"partnership": not completed_partnerships.is_empty(),
	}
	for goal in GROWTH_GOALS:
		if reached[goal.id] and not growth_goals.has(goal.id):
			growth_goals.append(goal.id)
			newly_done.append(goal.title)
	return newly_done

func to_dict() -> Dictionary:
	return {"growth_goals": growth_goals.duplicate(), "completed_partnerships": completed_partnerships.duplicate(), "salon_steps": salon_steps.duplicate(), "agreement": agreement.duplicate(true), "last_result": last_result.duplicate(),
		"fulfilled": fulfilled, "last_signed_day": last_signed_day, "week_until": week_until,
		"completed_goals": completed_goals.duplicate(), "week_claimed": week_claimed}

func from_dict(data: Dictionary) -> void:
	growth_goals = []
	var saved_goals: Array = data.get("growth_goals", [])
	for goal in GROWTH_GOALS:
		if saved_goals.has(goal.id):
			growth_goals.append(goal.id)
	completed_partnerships = []
	var completed: Array = data.get("completed_partnerships", [])
	for partnership in PARTNERSHIPS:
		if completed.has(partnership.id):
			completed_partnerships.append(partnership.id)
	salon_steps = []
	for step in SALON_STEPS:
		if (data.get("salon_steps", []) as Array).has(step.id):
			salon_steps.append(step.id)
	agreement = {}
	var stored: Dictionary = data.get("agreement", {})
	for offer in OFFERS + PARTNERSHIPS:
		if offer.id == stored.get("id") and not completed_partnerships.has(offer.id):
			agreement = offer.duplicate(true)
			agreement.day = int(stored.get("day", Clock.day))
			agreement.due = int(agreement.day) + int(offer.days) - 1
			break
	last_result = data.get("last_result", {}).duplicate()
	fulfilled = maxi(0, int(data.get("fulfilled", 0)))
	last_signed_day = maxi(0, int(data.get("last_signed_day", 0)))
	week_until = maxi(0, int(data.get("week_until", 0)))
	completed_goals = []
	for goal in GOALS:
		if (data.get("completed_goals", []) as Array).has(goal.id):
			completed_goals.append(goal.id)
	week_claimed = bool(data.get("week_claimed", false))
