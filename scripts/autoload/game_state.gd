extends Node
## Ekonomi, itibar ve istatistikler. Kayıt/geri yükleme için sözlüğe çevrilebilir.

var money: int = Balance.START_MONEY
var reputation: float = Balance.START_REPUTATION
var pending_equipment: String = ""
var stats: Dictionary = {}
var unlocked_businesses: Array = ["gym"]
var garage: Array = []

func _ready() -> void:
	reset_stats()

func reset() -> void:
	money = City.start_money()
	reputation = Balance.START_REPUTATION
	pending_equipment = ""
	unlocked_businesses = ["gym"]
	garage = []
	reset_stats()
	Events.money_changed.emit(money, 0)
	Events.reputation_changed.emit(reputation)

func reset_stats() -> void:
	stats = {
		"customers_served": 0,
		"total_income": 0,
		"equipment_bought": 0,
		"equipment_placed": 0,
		"days_played": 1,
	}

func can_afford(amount: int) -> bool:
	return amount >= 0 and money >= amount

func earn(amount: int, count_income: bool = true, category: String = "genel", label: String = "") -> void:
	if amount <= 0:
		return
	money += amount
	if count_income and amount > 0:
		stats["total_income"] = int(stats.get("total_income", 0)) + amount
	Events.money_changed.emit(money, amount)
	Events.transaction.emit(amount, category, label, Clock.day)

func spend(amount: int, category: String = "genel", label: String = "") -> bool:
	if amount < 0 or money < amount:
		return false
	money -= amount
	Events.money_changed.emit(money, -amount)
	Events.transaction.emit(-amount, category, label, Clock.day)
	return true

func add_reputation(amount: float) -> void:
	reputation = clampf(reputation + amount, 0.0, 100.0)
	Events.reputation_changed.emit(reputation)

func register_customer_served(income: int) -> void:
	stats["customers_served"] = int(stats.get("customers_served", 0)) + 1
	earn(income)
	Events.customer_served.emit(income)

func register_equipment_bought() -> void:
	stats["equipment_bought"] = int(stats.get("equipment_bought", 0)) + 1

func register_equipment_placed() -> void:
	stats["equipment_placed"] = int(stats.get("equipment_placed", 0)) + 1

func reputation_level() -> int:
	return int(reputation / 20.0)

func to_dict() -> Dictionary:
	return {
		"money": money,
		"reputation": reputation,
		"pending_equipment": pending_equipment,
		"stats": stats.duplicate(true),
		"unlocked_businesses": unlocked_businesses.duplicate(),
		"garage": garage.duplicate(),
	}

func from_dict(data: Dictionary) -> void:
	money = maxi(0, int(data.get("money", City.start_money())))
	reputation = float(data.get("reputation", Balance.START_REPUTATION))
	pending_equipment = String(data.get("pending_equipment", ""))
	var loaded_stats: Dictionary = data.get("stats", {})
	reset_stats()
	for key in loaded_stats.keys():
		stats[key] = loaded_stats[key]
	var loaded_businesses: Array = data.get("unlocked_businesses", ["gym"])
	unlocked_businesses = []
	for b in loaded_businesses:
		unlocked_businesses.append(String(b))
	if unlocked_businesses.is_empty():
		unlocked_businesses = ["gym"]
	garage = []
	for v in data.get("garage", []):
		var key := String(v)
		if Balance.VEHICLES.has(key):
			garage.append(key)
	Events.money_changed.emit(money, 0)
	Events.reputation_changed.emit(reputation)
