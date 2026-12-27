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

const SALON_STEPS := [
	{"id": "welcome", "title": "İlk üyeni kaydet"},
	{"id": "equip", "title": "Salona ekipman ekle"},
	{"id": "close", "title": "İlk hesabı kapat"},
]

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
		var offer: Dictionary = OFFERS[(first + offset) % OFFERS.size()].duplicate(true)
		offer.day = Clock.day
		offer.due = Clock.day + int(offer.days) - 1
		available.append(offer)
	return available

func requirements(offer: Dictionary) -> Array[Dictionary]:
	var current := {
		"members": Members.active_count(), "clean": int(Gym.cleanliness),
		"equipment": Gym.installed.size(), "trainer": Staff.size_of_role("trainer"),
		"condition": int(Gym.average_condition()), "satisfaction": int(Members.satisfaction()),
	}
	var labels := {"members": "Aktif üye", "clean": "Temizlik", "equipment": "Ekipman",
		"trainer": "Antrenör", "condition": "Ekipman kondisyonu", "satisfaction": "Memnuniyet"}
	var rows: Array[Dictionary] = [{"title": "Salon açık", "detail": "", "met": Gym.is_open}]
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
		if not GameState.spend(int(offer.cost), "salon", String(offer.title) + " hazırlığı"):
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
		GameState.earn(payout, true, "salon", String(offer.title) + " hakedişi")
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

func to_dict() -> Dictionary:
	return {"salon_steps": salon_steps.duplicate(), "agreement": agreement.duplicate(true), "last_result": last_result.duplicate(),
		"fulfilled": fulfilled, "last_signed_day": last_signed_day, "week_until": week_until,
		"completed_goals": completed_goals.duplicate(), "week_claimed": week_claimed}

func from_dict(data: Dictionary) -> void:
	salon_steps = []
	for step in SALON_STEPS:
		if (data.get("salon_steps", []) as Array).has(step.id):
			salon_steps.append(step.id)
	agreement = {}
	var stored: Dictionary = data.get("agreement", {})
	for offer in OFFERS:
		if offer.id == stored.get("id"):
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
