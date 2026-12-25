extends Node
## İlerleme ve bağlılık sistemi (Aşama 5): seviye/XP, günlük hedef, seri (streak).
## HUD bu düğümü okur; kayıt/geri yükleme SaveManager üzerinden yapılır.

var xp: int = 0
var level: int = 1
var streak: int = 0
var best_streak: int = 0

var daily_kind: String = "customers"
var daily_target: int = 3
var daily_progress: int = 0
var daily_reward: int = 300
var daily_claimed: bool = false

const DAILY_KINDS := ["customers", "income", "equipment"]

func _ready() -> void:
	Events.customer_served.connect(_on_customer_served)
	Events.customer_left.connect(_on_customer_left)
	Events.equipment_purchased.connect(_on_equipment_purchased)
	Events.day_changed.connect(_on_day_changed)

## Bir sonraki seviye için gereken toplam XP.
func xp_needed(for_level: int = -1) -> int:
	var l := level if for_level < 0 else for_level
	return 60 + (l - 1) * 45

func add_xp(amount: int, reason: String = "") -> void:
	if amount <= 0:
		return
	xp += amount
	Events.xp_gained.emit(amount)
	while xp >= xp_needed():
		xp -= xp_needed()
		_level_up(reason)

func _level_up(reason: String) -> void:
	level += 1
	var reward := 250 + level * 150
	GameState.earn(reward)
	GameState.add_reputation(2.0)
	Events.level_up.emit(level)
	Events.toast.emit(Loc.tf("toast_level_up", {"level": level, "reward": reward}))
	if reason.is_empty():
		return

## Müşteri hizmeti: XP + seri + günlük hedef ilerlemesi.
func _on_customer_served(income: int) -> void:
	streak += 1
	best_streak = maxi(best_streak, streak)
	var bonus := int(round(float(income) * streak_bonus()))
	if bonus > 0:
		GameState.earn(bonus)
		Events.toast.emit(Loc.tf("toast_streak_bonus", {"bonus": bonus, "streak": streak}))
	add_xp(8 + int(income / 25.0))
	if daily_kind == "customers":
		_advance_daily(1)
	elif daily_kind == "income":
		_advance_daily(income + bonus)

## Seri bonusu: her müşteride %2, en fazla %20.
func streak_bonus() -> float:
	return minf(0.2, float(maxi(0, streak - 1)) * 0.02)

func _on_customer_left(customer: Node) -> void:
	if customer != null and customer.has_method("was_served") and customer.was_served():
		return
	if streak > 0:
		streak = 0
		Events.toast.emit(Loc.t("toast_streak_lost"))

func _on_equipment_purchased(_type: String) -> void:
	add_xp(15)
	if daily_kind == "equipment":
		_advance_daily(1)

func _advance_daily(amount: int) -> void:
	if daily_claimed or amount <= 0:
		return
	daily_progress = mini(daily_target, daily_progress + amount)
	if daily_progress >= daily_target:
		daily_claimed = true
		GameState.earn(daily_reward)
		add_xp(30)
		Events.daily_goal_completed.emit(daily_reward)
		Events.toast.emit(Loc.tf("toast_daily_done", {"reward": daily_reward}))

func _on_day_changed(day: int) -> void:
	start_day(day)

## Günlük hedefi güne göre seçer ve ilerlemeyi sıfırlar.
func start_day(day: int) -> void:
	daily_kind = DAILY_KINDS[(day - 1) % DAILY_KINDS.size()]
	daily_progress = 0
	daily_claimed = false
	match daily_kind:
		"customers":
			daily_target = clampi(3 + int(day / 3.0), 3, 8)
			daily_reward = 300 + day * 40
		"income":
			daily_target = 600 + day * 120
			daily_reward = 400 + day * 50
		_:
			daily_target = 1
			daily_reward = 500 + day * 60

func daily_ratio() -> float:
	return clampf(float(daily_progress) / float(maxi(1, daily_target)), 0.0, 1.0)

func level_ratio() -> float:
	return clampf(float(xp) / float(maxi(1, xp_needed())), 0.0, 1.0)

func to_dict() -> Dictionary:
	return {
		"xp": xp,
		"level": level,
		"streak": streak,
		"best_streak": best_streak,
		"daily_kind": daily_kind,
		"daily_target": daily_target,
		"daily_progress": daily_progress,
		"daily_reward": daily_reward,
		"daily_claimed": daily_claimed,
	}

func from_dict(data: Dictionary) -> void:
	xp = int(data.get("xp", 0))
	level = maxi(1, int(data.get("level", 1)))
	streak = int(data.get("streak", 0))
	best_streak = int(data.get("best_streak", streak))
	daily_kind = String(data.get("daily_kind", "customers"))
	daily_target = int(data.get("daily_target", 3))
	daily_progress = int(data.get("daily_progress", 0))
	daily_reward = int(data.get("daily_reward", 300))
	daily_claimed = bool(data.get("daily_claimed", false))

func reset() -> void:
	xp = 0
	level = 1
	streak = 0
	best_streak = 0
	start_day(1)
