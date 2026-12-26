extends Node
## Kampanyalar (Aşama 10). Panelden para ödenip süreli pazarlama başlatılır; süre bitince
## etki kalkar. Etkiler: aday akışı (`demand_bonus`) ve üye günlük harcaması (`spend_multiplier`).

signal changed()

var active: Array = []
var total_spent := 0

func _ready() -> void:
	Events.day_changed.connect(_on_day_changed)

func reset() -> void:
	active.clear()
	total_spent = 0
	changed.emit()

func is_active(id: String) -> bool:
	for entry in active:
		if String(entry.get("id", "")) == id:
			return true
	return false

func days_left(id: String) -> int:
	for entry in active:
		if String(entry.get("id", "")) == id:
			return int(entry.get("days_left", 0))
	return 0

func label(id: String) -> String:
	return String(Balance.campaign_data(id).get("name", id))

func demand_bonus() -> float:
	var total := 0.0
	for entry in active:
		total += float(Balance.campaign_data(String(entry.get("id", ""))).get("demand", 0.0))
	return total

func spend_multiplier() -> float:
	var mult := 1.0
	for entry in active:
		mult *= float(Balance.campaign_data(String(entry.get("id", ""))).get("spend", 1.0))
	return clampf(mult, 0.4, 1.6)

func cost_of(id: String) -> int:
	return int(Balance.campaign_data(id).get("cost", 0))

func can_start(id: String) -> Dictionary:
	if not Balance.CAMPAIGNS.has(id):
		return {"ok": false, "reason": "unknown"}
	if is_active(id):
		return {"ok": false, "reason": "active"}
	if not GameState.can_afford(cost_of(id)):
		return {"ok": false, "reason": "money"}
	return {"ok": true, "reason": ""}

func start(id: String) -> bool:
	var check := can_start(id)
	if not bool(check["ok"]):
		match String(check["reason"]):
			"active":
				Events.toast.emit(Loc.tf("toast_campaign_active_c", {"name": label(id)}))
			"money":
				Events.toast.emit(Loc.t("toast_no_money"))
		return false
	var cost := cost_of(id)
	if not GameState.spend(cost, "salon", "Kampanya bütçesi"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	var data := Balance.campaign_data(id)
	active.append({"id": id, "days_left": int(data.get("days", 1))})
	var reputation := float(data.get("reputation", 0.0))
	if reputation > 0.0:
		GameState.add_reputation(reputation)
	total_spent += cost
	Events.campaign_started.emit(id)
	Events.toast.emit(Loc.tf("toast_campaign_started", {"name": label(id), "days": int(data.get("days", 1))}))
	changed.emit()
	return true

func stop(id: String) -> bool:
	for i in range(active.size()):
		if String(active[i].get("id", "")) == id:
			active.remove_at(i)
			Events.campaign_ended.emit(id)
			changed.emit()
			return true
	return false

func _on_day_changed(_day: int) -> void:
	if active.is_empty():
		return
	var kept: Array = []
	for entry in active:
		var left := int(entry.get("days_left", 0)) - 1
		if left > 0:
			entry["days_left"] = left
			kept.append(entry)
			continue
		Events.campaign_ended.emit(String(entry.get("id", "")))
		Events.toast.emit(Loc.tf("toast_campaign_ended", {"name": label(String(entry.get("id", "")))}))
	active = kept
	changed.emit()

func to_dict() -> Dictionary:
	return {"active": active.duplicate(true), "total_spent": total_spent}

func from_dict(payload: Dictionary) -> void:
	active.clear()
	for entry in payload.get("active", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var id := String(entry.get("id", ""))
		if not Balance.CAMPAIGNS.has(id):
			continue
		active.append({"id": id, "days_left": maxi(1, int(entry.get("days_left", 1)))})
	total_spent = int(payload.get("total_spent", 0))
	changed.emit()
