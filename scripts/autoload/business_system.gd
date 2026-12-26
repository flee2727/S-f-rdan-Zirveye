extends Node
## İşletme sistemi (Aşama 2). Şehirde yeni işletme açma ve günlük pasif gelir.
## Açılan işletmeler GameState.unlocked_businesses içinde tutulur (kayıtla uyumlu).

func _ready() -> void:
	Events.day_changed.connect(_on_day_changed)

func is_unlocked(id: String) -> bool:
	return GameState.unlocked_businesses.has(id)

func can_unlock(id: String) -> Dictionary:
	if not Balance.BUSINESSES.has(id):
		return {"ok": false, "reason": "unknown"}
	if is_unlocked(id):
		return {"ok": false, "reason": "already"}
	if id == "oto_galeri":
		var gate := VehicleTrade.gallery_requirement()
		if not gate.is_empty():
			return {"ok": false, "reason": gate}
	var data := Balance.business_data(id)
	if GameState.reputation < float(data.get("reputation_required", 0.0)):
		return {"ok": false, "reason": "reputation"}
	if not GameState.can_afford(int(data.get("cost", 0))):
		return {"ok": false, "reason": "money"}
	return {"ok": true, "reason": ""}

func unlock(id: String) -> bool:
	var check := can_unlock(id)
	if not bool(check["ok"]):
		match String(check["reason"]):
			"sales":
				Events.toast.emit("Galeri için en az %d araç satmalısın." % VehicleTrade.GALLERY_SALES_REQUIRED)
			"reserve":
				Events.toast.emit("Kuruluş ücretinin yanında işletme rezervi gerekli.")
			"money":
				Events.toast.emit(Loc.t("toast_no_money"))
			"reputation":
				Events.toast.emit(Loc.tf("toast_rep_required", {
					"value": int(Balance.business_data(id).get("reputation_required", 0.0)),
				}))
		return false
	var data := Balance.business_data(id)
	if not GameState.spend(int(data.get("cost", 0)), "isletme", "İşletme açılışı"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	GameState.unlocked_businesses.append(id)
	Events.business_unlocked.emit(id)
	Events.toast.emit(Loc.tf("toast_business_unlocked", {"name": data.get("name", id)}))
	return true

func daily_income() -> int:
	var total := 0
	for id in GameState.unlocked_businesses:
		total += int(Balance.business_data(String(id)).get("daily_income", 0))
	return total

func unlocked_count() -> int:
	return GameState.unlocked_businesses.size()

func _on_day_changed(_day: int) -> void:
	var income := daily_income()
	if income > 0:
		GameState.earn(income, true, "isletme", "İşletme günlük geliri")
		Events.toast.emit(Loc.tf("toast_passive_income", {"amount": income}))
