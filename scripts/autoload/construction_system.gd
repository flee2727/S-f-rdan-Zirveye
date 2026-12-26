extends Node
## İnşaat sistemi (Aşama 4). Proje başlatılır, her oyun günü bir adım ilerler,
## tamamlanınca kalıcı etkisi devreye girer (kapasite, gelir çarpanı, garaj).

var built: Array = []
var active_id: String = ""
var days_left: int = 0

func _ready() -> void:
	Events.day_changed.connect(_on_day_changed)

func reset() -> void:
	built = []
	active_id = ""
	days_left = 0

func is_built(id: String) -> bool:
	return built.has(id)

func is_active(id: String) -> bool:
	return active_id == id

func is_busy() -> bool:
	return not active_id.is_empty()

func can_start(id: String) -> Dictionary:
	if not Balance.CONSTRUCTION_PROJECTS.has(id):
		return {"ok": false, "reason": "unknown"}
	if is_built(id):
		return {"ok": false, "reason": "built"}
	if is_active(id):
		return {"ok": false, "reason": "active"}
	if is_busy():
		return {"ok": false, "reason": "busy"}
	var data := Balance.construction_data(id)
	if not GameState.can_afford(int(data.get("cost", 0))):
		return {"ok": false, "reason": "money"}
	return {"ok": true, "reason": ""}

func start(id: String) -> bool:
	var check := can_start(id)
	if not bool(check["ok"]):
		_toast_reason(String(check["reason"]))
		return false
	var data := Balance.construction_data(id)
	if not GameState.spend(int(data.get("cost", 0)), "insaat", "İnşaat projesi"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	active_id = id
	days_left = maxi(1, int(data.get("days", 1)))
	Events.construction_started.emit(id)
	Events.toast.emit(Loc.tf("toast_construction_started", {
		"name": String(data.get("name", id)),
		"days": days_left,
	}))
	return true

func cancel() -> bool:
	if active_id.is_empty():
		return false
	var data := Balance.construction_data(active_id)
	GameState.earn(int(round(float(data.get("cost", 0)) * 0.5)), false, "insaat", "İnşaat iptal iadesi")
	active_id = ""
	days_left = 0
	Events.toast.emit(Loc.t("toast_construction_cancelled"))
	return true

func _on_day_changed(_day: int) -> void:
	if active_id.is_empty():
		return
	days_left -= 1
	Events.construction_progress.emit(active_id, days_left)
	if days_left <= 0:
		_complete()

func _complete() -> void:
	var id := active_id
	var data := Balance.construction_data(id)
	built.append(id)
	active_id = ""
	days_left = 0
	var reputation := float(data.get("reputation", 0.0))
	if reputation > 0.0:
		GameState.add_reputation(reputation)
	Events.construction_completed.emit(id)
	Events.toast.emit(Loc.tf("toast_construction_done", {"name": String(data.get("name", id))}))

func income_multiplier() -> float:
	var total := 0.0
	for id in built:
		total += float(Balance.construction_data(String(id)).get("income_mult", 0.0))
	return total

func customer_capacity_bonus() -> int:
	var total := 0
	for id in built:
		total += int(Balance.construction_data(String(id)).get("customer_capacity", 0))
	return total

func garage_built() -> bool:
	for id in built:
		if bool(Balance.construction_data(String(id)).get("garage", false)):
			return true
	return false

func progress_ratio() -> float:
	if active_id.is_empty():
		return 0.0
	var total := maxi(1, int(Balance.construction_data(active_id).get("days", 1)))
	return clampf(1.0 - float(days_left) / float(total), 0.0, 1.0)

func active_name() -> String:
	if active_id.is_empty():
		return ""
	return String(Balance.construction_data(active_id).get("name", active_id))

func to_dict() -> Dictionary:
	return {
		"built": built.duplicate(),
		"active": active_id,
		"days_left": days_left,
	}

func from_dict(data: Dictionary) -> void:
	built = []
	for id in data.get("built", []):
		var key := String(id)
		if Balance.CONSTRUCTION_PROJECTS.has(key) and not built.has(key):
			built.append(key)
	var active := String(data.get("active", ""))
	active_id = active if Balance.CONSTRUCTION_PROJECTS.has(active) else ""
	days_left = int(data.get("days_left", 0)) if not active_id.is_empty() else 0

func _toast_reason(reason: String) -> void:
	match reason:
		"money":
			Events.toast.emit(Loc.t("toast_no_money"))
		"built":
			Events.toast.emit(Loc.t("toast_construction_built"))
		"active":
			Events.toast.emit(Loc.t("toast_construction_active"))
		"busy":
			Events.toast.emit(Loc.t("toast_construction_busy"))
		_:
			Events.toast.emit(Loc.t("toast_construction_unknown"))
