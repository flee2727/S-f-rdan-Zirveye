extends Node
## Müteahhitlik (Aşama 12): arsa alımı, bina projesi, aşamalı inşaat, daire satışı/kiralaması.
## Bağımsız şantiyeler kendi bütçe ve ekipleriyle ilerler; tamamlanan binaların daireleri ayrı yönetilir.

signal changed()

const STAGES := 4
const EXTRA_SHIFT_COST := 1800

var unlocked := false
## Her kayıt: {id, land_id, project_id, days_done, days_total, units, revenue, cost, completed_day}
var projects: Array = []
var _next_id := 1

func _ready() -> void:
	Events.day_changed.connect(_on_day_changed)

func reset() -> void:
	unlocked = false
	projects.clear()
	_next_id = 1
	changed.emit()

func _on_day_changed(_day: int) -> void:
	if projects.is_empty():
		return
	var changed_any := false
	for project in projects:
		if int(project.get("days_done", 0)) >= int(project.get("days_total", 1)):
			continue
		if Enterprise.active() and (_day + int(project.id) * 3) % 9 == 0:
			var overrun := maxi(1, roundi(0.005 * int(project.cost) * Enterprise.materials()))
			if GameState.spend(overrun, "insaat", "Şantiye ek maliyeti"):
				project.cost = int(project.cost) + overrun
			continue
		_advance_project(project, int(project.get("crews", 1)))
		changed_any = true
	if changed_any:
		changed.emit()
	if Enterprise.active():
		for project in projects:
			if not is_completed(project):
				continue
			for unit in project.get("units", []):
				if unit.status == "kiralik":
					project.revenue = int(project.revenue) + int(unit.rent)
	var rent := daily_rent_income()
	if rent > 0:
		GameState.earn(rent, true, "insaat", "Daire kirası")

func _advance_project(project: Dictionary, steps: int) -> void:
	project.days_done = mini(int(project.days_total), int(project.days_done) + steps)
	if is_completed(project):
		project.completed_day = Clock.day
		Events.contract_completed.emit(String(project.project_id))
		Events.toast.emit("%s tamamlandı. Daireleri satabilir veya kiraya verebilirsin." % project_title(project))

func run_extra_shift(land_id: String) -> bool:
	var project := find_project(land_id)
	if not Enterprise.active() or project.is_empty() or String(project.project_id).is_empty():
		return false
	if is_completed(project) or project.get("extra_shift", false):
		return false
	if not GameState.spend(EXTRA_SHIFT_COST, "insaat", "Tek seferlik şantiye mesaisi"):
		return false
	project.extra_shift = true
	project.cost = int(project.cost) + EXTRA_SHIFT_COST
	_advance_project(project, 2)
	changed.emit()
	return true

## --- Ofis açılışı ---

func can_unlock() -> Dictionary:
	if unlocked or Business.is_unlocked("muteahhitlik"):
		return {"ok": false, "reason": "already"}
	if not GameState.can_afford(Balance.CONTRACTOR_OPEN_COST):
		return {"ok": false, "reason": "money"}
	return {"ok": true, "reason": ""}

func unlock() -> bool:
	if unlocked or Business.is_unlocked("muteahhitlik"):
		unlocked = true
		Events.toast.emit("Müteahhitlik ofisi zaten açık.")
		return false
	if not Business.unlock("muteahhitlik"):
		return false
	unlocked = true
	Events.toast.emit("Müteahhitlik ofisi açıldı. Arsa alıp proje başlatabilirsin.")
	changed.emit()
	return true

func is_unlocked() -> bool:
	return unlocked or Business.is_unlocked("muteahhitlik")

## --- Arsa ---

func land_owned(land_id: String) -> bool:
	for project in projects:
		if String(project.get("land_id", "")) == land_id:
			return true
	return false

func can_buy_land(land_id: String) -> Dictionary:
	if not Balance.LANDS.has(land_id):
		return {"ok": false, "reason": "unknown"}
	if land_owned(land_id):
		return {"ok": false, "reason": "owned"}
	if not GameState.can_afford(int(Balance.land_data(land_id).get("price", 0))):
		return {"ok": false, "reason": "money"}
	return {"ok": true, "reason": ""}

func buy_land(land_id: String) -> bool:
	if not is_unlocked():
		Events.toast.emit("Önce müteahhitlik ofisini aç.")
		return false
	var check := can_buy_land(land_id)
	if not bool(check["ok"]):
		match String(check["reason"]):
			"money":
				Events.toast.emit(Loc.t("toast_no_money"))
			"owned":
				Events.toast.emit("Bu arsa zaten sende.")
		return false
	var data := Balance.land_data(land_id)
	var price := int(data.get("price", 0))
	if not GameState.spend(price, "insaat", "Arsa alımı"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	projects.append({
		"id": _next_id,
		"land_id": land_id,
		"project_id": "",
		"days_done": 0,
		"days_total": 0,
		"units": [],
		"revenue": 0,
		"cost": price,
		"completed_day": 0,
	})
	_next_id += 1
	Events.land_bought.emit(land_id)
	Events.toast.emit("%s satın alındı. Şimdi proje seç." % String(data.get("name", land_id)))
	changed.emit()
	return true

## --- Proje ---

func active_project() -> Dictionary:
	for project in projects:
		var total := int(project.get("days_total", 0))
		var done := int(project.get("days_done", 0))
		if total > 0 and done < total:
			return project
	return {}

func find_project(land_id: String) -> Dictionary:
	for project in projects:
		if String(project.get("land_id", "")) == land_id:
			return project
	return {}

func project_of(index: int) -> Dictionary:
	if index < 0 or index >= projects.size():
		return {}
	return projects[index]

func start_project(land_id: String, project_id: String) -> bool:
	var project := find_project(land_id)
	if project.is_empty():
		Events.toast.emit("Önce arsayı satın al.")
		return false
	if not String(project.get("project_id", "")).is_empty():
		Events.toast.emit("Bu arsada proje zaten var.")
		return false
	if not Balance.land_projects(land_id).has(project_id):
		Events.toast.emit("Bu proje bu arsaya uygun değil.")
		return false
	if not Enterprise.active() and not active_project().is_empty():
		Events.toast.emit("Aynı anda tek şantiye yürütebilirsin.")
		return false
	var data := Balance.project_data(project_id)
	var cost := project_price(project_id)
	if not GameState.spend(cost, "insaat", "İnşaat maliyeti"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	project["project_id"] = project_id
	project["days_total"] = int(data.get("days", 10))
	project["days_done"] = 0
	project["cost"] = int(project.get("cost", 0)) + cost
	project["initial_budget"] = project["cost"]
	Events.contract_started.emit(land_id, project_id)
	Events.toast.emit("%s inşaatı başladı (%d gün)." % [String(data.get("name", project_id)), int(data.get("days", 10))])
	changed.emit()
	return true

func project_title(project: Dictionary) -> String:
	var data := Balance.project_data(String(project.get("project_id", "")))
	if data.is_empty():
		return String(Balance.land_data(String(project.get("land_id", ""))).get("name", "Arsa"))
	return String(data.get("name", "Proje"))

func stage_index(project: Dictionary) -> int:
	var total := int(project.get("days_total", 0))
	if total <= 0:
		return 0
	var ratio := float(project.get("days_done", 0)) / float(total)
	return clampi(int(ratio * float(STAGES)), 0, STAGES - 1)

func stage_label(project: Dictionary) -> String:
	var data := Balance.project_data(String(project.get("project_id", "")))
	var stages: Array = data.get("stages", [])
	if stages.is_empty():
		stages = ["Hazırlık", "Temel", "Yapı", "Tamamlama"]
	if is_completed(project):
		return "Tamamlandı"
	return String(stages[stage_index(project)])

func progress_ratio(project: Dictionary) -> float:
	var total := int(project.get("days_total", 0))
	if total <= 0:
		return 0.0
	return clampf(float(project.get("days_done", 0)) / float(total), 0.0, 1.0)

func is_completed(project: Dictionary) -> bool:
	var total := int(project.get("days_total", 0))
	return total > 0 and int(project.get("days_done", 0)) >= total

## --- Daireler ---

func _ensure_units(project: Dictionary) -> void:
	if not (project.get("units", []) as Array).is_empty():
		return
	var data := Balance.project_data(String(project.get("project_id", "")))
	var count := int(data.get("units", 0))
	var value := int(data.get("unit_value", 0))
	var rent := int(data.get("unit_rent", 0))
	var units: Array = []
	for i in range(count):
		units.append({
			"no": i + 1,
			"value": value,
			"rent": rent,
			"status": "sahip",   # sahip / satildi / kiralik
		})
	project["units"] = units

func units_of(index: int) -> Array:
	var project := project_of(index)
	if project.is_empty() or not is_completed(project):
		return []
	_ensure_units(project)
	return project.get("units", [])

func unit_status_label(status: String) -> String:
	match status:
		"satildi":
			return "Satıldı"
		"kiralik":
			return "Kirada"
		_:
			return "Senin"

func sell_unit(index: int, unit_index: int) -> bool:
	var project := project_of(index)
	if project.is_empty():
		return false
	var units: Array = units_of(index)
	if unit_index < 0 or unit_index >= units.size():
		return false
	var unit: Dictionary = units[unit_index]
	if String(unit.get("status", "")) != "sahip":
		Events.toast.emit("Bu daire zaten satıldı veya kirada.")
		return false
	var value := int(unit.get("value", 0))
	GameState.earn(value, true, "insaat", "Daire satışı")
	unit["status"] = "satildi"
	project["revenue"] = int(project.get("revenue", 0)) + value
	Events.apartment_sold.emit(String(project.get("project_id", "")))
	Events.toast.emit("Daire %d satıldı: %s" % [int(unit.get("no", 0)), UITheme.money(value)])
	changed.emit()
	return true

func rent_unit(index: int, unit_index: int) -> bool:
	var project := project_of(index)
	if project.is_empty():
		return false
	var units: Array = units_of(index)
	if unit_index < 0 or unit_index >= units.size():
		return false
	var unit: Dictionary = units[unit_index]
	if String(unit.get("status", "")) != "sahip":
		Events.toast.emit("Bu daire zaten satıldı veya kirada.")
		return false
	unit["status"] = "kiralik"
	Events.apartment_rented.emit(String(project.get("project_id", "")))
	Events.toast.emit("Daire %d kiraya verildi: günlük %s" % [
		int(unit.get("no", 0)), UITheme.money(int(unit.get("rent", 0))),
	])
	changed.emit()
	return true

func lease_exit_cost(index: int, unit_index: int) -> int:
	var units := units_of(index)
	if unit_index < 0 or unit_index >= units.size():
		return 0
	var unit: Dictionary = units[unit_index]
	return 3 * int(unit.rent) if unit.status == "kiralik" else 0

func end_unit_lease(index: int, unit_index: int) -> bool:
	var cost := lease_exit_cost(index, unit_index)
	if cost <= 0 or not GameState.spend(cost, "insaat", "Erken kira feshi"):
		return false
	var project := project_of(index)
	project.units[unit_index].status = "sahip"
	project.cost = int(project.cost) + cost
	Events.toast.emit("Birim boşaldı. Satabilir veya yeniden kiralayabilirsin.")
	changed.emit()
	return true

func project_outlook(land_id: String, project_id: String) -> Dictionary:
	if not Balance.land_projects(land_id).has(project_id):
		return {}
	var spec := Balance.project_data(project_id)
	var land := Balance.land_data(land_id)
	var project := find_project(land_id)
	var land_cost := int(land.price) if project.is_empty() else int(project.cost)
	var cost := project_price(project_id)
	return {"build": cost, "land_and_build": land_cost + cost, "days": int(spec.days),
		"units": int(spec.units), "gross_sales": int(spec.units) * int(spec.unit_value),
		"daily_rent": int(spec.units) * int(spec.unit_rent)}

func daily_rent_income() -> int:
	var total := 0
	for project in projects:
		for unit in project.get("units", []):
			if String(unit.get("status", "")) == "kiralik":
				total += int(unit.get("rent", 0))
	return total

func total_invested() -> int:
	var total := 0
	for project in projects:
		total += int(project.get("cost", 0))
	return total

func total_revenue() -> int:
	var total := 0
	for project in projects:
		total += int(project.get("revenue", 0))
	return total

func portfolio_value() -> int:
	var total := 0
	for index in range(projects.size()):
		for unit in units_of(index):
			if String(unit.get("status", "")) == "sahip":
				total += int(unit.get("value", 0))
	return total

func sold_units() -> int:
	var total := 0
	for project in projects:
		for unit in project.get("units", []):
			if String(unit.get("status", "")) == "satildi":
				total += 1
	return total

func rented_units() -> int:
	var total := 0
	for project in projects:
		for unit in project.get("units", []):
			if String(unit.get("status", "")) == "kiralik":
				total += 1
	return total

## --- Kayıt ---

func to_dict() -> Dictionary:
	return {
		"unlocked": is_unlocked(),
		"projects": projects.duplicate(true),
		"next_id": _next_id,
	}

func from_dict(data: Dictionary) -> void:
	unlocked = bool(data.get("unlocked", false)) or GameState.unlocked_businesses.has("muteahhitlik")
	projects.clear()
	for entry in data.get("projects", []):
		if not (entry is Dictionary):
			continue
		if not Balance.LANDS.has(String((entry as Dictionary).get("land_id", ""))):
			continue
		projects.append((entry as Dictionary).duplicate(true))
	_next_id = int(data.get("next_id", projects.size() + 1))
	changed.emit()

func project_price(id: String) -> int:
	var base := int(Balance.project_data(id).get("cost", 0))
	return roundi(base * (0.35 + 0.65 * Enterprise.materials())) if Enterprise.active() else base

func add_crew(index: int) -> bool:
	var project := project_of(index)
	if project.is_empty() or String(project.project_id).is_empty() or is_completed(project):
		return false
	var crews := int(project.get("crews", 1))
	if crews >= 3 or not GameState.spend(2500, "insaat", "Şantiye ekibi"):
		return false
	project.crews = crews + 1
	project.cost = int(project.cost) + 2500
	return true
