extends Node
## Salon (Aşama 8–9): ekipmanların tek doğruluk kaynağı. Hem yönetim panelleri hem de
## 3B dünya bu veriyi kullanır; EquipmentManager yalnızca bu verinin görünümüdür.

signal changed()

## Başlangıç yerleşimi: kapı koridoru ve resepsiyon dışında, sığdırılmış iki ekipman.
const STARTER := [
	{"type": "bench", "pos": [-3.8, -1.4], "rot": 0.0},
	{"type": "dumbbell_rack", "pos": [2.4, -2.4], "rot": 0.0},
]

var installed: Array = []
var slots_extra := 0

## Salon kimliği ve işletme durumu (Aşama 12): isim, açık/kapalı, temizlik.
signal identity_changed()
const DEFAULT_NAME := "Yıldız Spor Salonu"

var gym_name := DEFAULT_NAME
var is_open := true
var cleanliness := 100.0

func reset() -> void:
	installed.clear()
	slots_extra = 0
	gym_name = DEFAULT_NAME
	is_open = true
	cleanliness = 100.0
	starter_set()
	changed.emit()
	identity_changed.emit()

## --- Salon işletme durumu ---

func rename_gym(value: String) -> bool:
	var trimmed := value.strip_edges()
	if trimmed.length() < 3 or trimmed.length() > 28:
		Events.toast.emit("Salon adı 3–28 karakter olmalı.")
		return false
	if trimmed == gym_name:
		return false
	gym_name = trimmed
	identity_changed.emit()
	Events.gym_named.emit(gym_name)
	Events.toast.emit("Salonun yeni adı: %s" % gym_name)
	return true

func set_open_state(value: bool) -> bool:
	if value == is_open:
		return false
	is_open = value
	identity_changed.emit()
	Events.gym_opened.emit(is_open)
	Events.toast.emit("Salon açıldı. Müşteriler gelebilir." if is_open else "Salon kapatıldı. Üye girişi ve yeni kayıt yok.")
	return true

func clean_cost() -> int:
	if cleanliness >= 99.0:
		return 0
	return int(round(Balance.CLEAN_BASE_COST + (100.0 - cleanliness) * Balance.CLEAN_COST_PER_POINT))

func clean() -> bool:
	var cost := clean_cost()
	if cost <= 0:
		Events.toast.emit("Salon zaten temiz.")
		return false
	if not GameState.spend(cost, "salon", "Temizlik"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	var gained := 55.0 + float(Staff.size_of_role("cleaner")) * 20.0
	cleanliness = clampf(cleanliness + gained, 0.0, 100.0)
	changed.emit()
	identity_changed.emit()
	Events.toast.emit("Salon temizlendi (%d%%)." % int(round(cleanliness)))
	return true

func daily_dirty(members: int = 0) -> void:
	var rate := Balance.DIRTY_BASE + float(members) * Balance.DIRTY_PER_MEMBER
	rate *= maxf(0.35, 1.0 - float(Staff.size_of_role("cleaner")) * 0.35)
	var before := cleanliness
	cleanliness = clampf(cleanliness - rate, 0.0, 100.0)
	if before >= 30.0 and cleanliness < 30.0:
		Events.toast.emit("Salon çok kirli. Temizlemezsen üyeler ayrılacak.")
	changed.emit()
	identity_changed.emit()

## Temizlik memnuniyete doğrudan etki eder: %100 temizlik tam puan, %0 temizlik -22 puan.
func cleanliness_penalty() -> float:
	return (100.0 - cleanliness) / 100.0 * 22.0

func starter_set() -> void:
	if not installed.is_empty():
		return
	for entry in STARTER:
		installed.append({
			"type": String(entry["type"]),
			"condition": 90.0 if String(entry["type"]) == "bench" else 88.0,
			"pos": [float(entry["pos"][0]), float(entry["pos"][1])],
			"rot": float(entry["rot"]),
		})
	changed.emit()

func slots() -> int:
	return Balance.GYM_BASE_SLOTS + slots_extra

func used_slots() -> int:
	return installed.size()

func free_slots() -> int:
	return maxi(0, slots() - used_slots())

func add_slot(count: int = 1) -> void:
	slots_extra += count
	changed.emit()

## Ekipman kur. Konum verilmezse (Vector3.INF) uygun boş yer otomatik bulunur.
func install(type: String, pos: Vector3 = Vector3.INF, rot: float = 0.0) -> bool:
	if not Balance.is_valid_equipment(type):
		return false
	if free_slots() <= 0:
		Events.toast.emit("Salonda boş yer yok. Yeni alan açmalısın.")
		return false
	if not Market.take_stock(type):
		return false
	var spot := Vector2(pos.x, pos.z) if pos != Vector3.INF else auto_position(type)
	if spot == Vector2.INF:
		Market.stock.append(type)
		Events.toast.emit("Salonda fiziksel yer kalmadı. Önce yer aç.")
		return false
	installed.append({
		"type": type,
		"condition": Balance.CONDITION_MAX,
		"pos": [spot.x, spot.y],
		"rot": rot,
	})
	Events.equipment_placed.emit(type, null)
	Events.toast.emit("Kuruldu: %s" % Balance.equipment_data(type).get("name", type))
	changed.emit()
	return true

func uninstall(at: int) -> bool:
	if at < 0 or at >= installed.size():
		return false
	var type := String(installed[at]["type"])
	installed.remove_at(at)
	Market.stock.append(type)
	changed.emit()
	return true

func repair(at: int) -> bool:
	if at < 0 or at >= installed.size():
		return false
	var item: Dictionary = installed[at]
	var condition := float(item["condition"])
	if condition >= Balance.CONDITION_MAX:
		return false
	var missing := Balance.CONDITION_MAX - condition
	var cost := maxi(Balance.REPAIR_MIN_COST, int(round(missing * Balance.REPAIR_COST_PER_POINT)))
	if not GameState.spend(cost, "salon", "Ekipman onarımı"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	item["condition"] = Balance.CONDITION_MAX
	Events.equipment_repaired.emit(String(item["type"]))
	Events.toast.emit("Onarıldı: %s (-%d ₺)" % [Balance.equipment_data(item["type"]).get("name", ""), cost])
	changed.emit()
	return true

func repair_cost(at: int) -> int:
	if at < 0 or at >= installed.size():
		return 0
	var missing := Balance.CONDITION_MAX - float(installed[at]["condition"])
	if missing <= 0.0:
		return 0
	return maxi(Balance.REPAIR_MIN_COST, int(round(missing * Balance.REPAIR_COST_PER_POINT)))

func sell(at: int) -> bool:
	if at < 0 or at >= installed.size():
		return false
	var item: Dictionary = installed[at]
	var type := String(item["type"])
	var value := Market.sell_value(type, float(item["condition"]))
	installed.remove_at(at)
	GameState.earn(value, true, "salon", "Ekipman satışı")
	Events.equipment_sold.emit(type)
	Events.toast.emit("Satıldı: %s (+%d ₺)" % [Balance.equipment_data(type).get("name", type), value])
	changed.emit()
	return true

func count_of(type: String) -> int:
	var total := 0
	for item in installed:
		if String(item["type"]) == type:
			total += 1
	return total

func average_condition() -> float:
	if installed.is_empty():
		return 0.0
	var total := 0.0
	for item in installed:
		total += float(item["condition"])
	return total / float(installed.size())

## 0..1 arası donanım kalitesi: adet, çeşitlilik ve bakım durumu.
func quality_score() -> float:
	if installed.is_empty():
		return 0.0
	var variety := {}
	var capacity := 0
	for item in installed:
		variety[String(item["type"])] = true
		capacity += int(Balance.equipment_data(item["type"]).get("capacity", 1))
	var condition := average_condition() / Balance.CONDITION_MAX
	var variety_score := clampf(float(variety.size()) / 5.0, 0.0, 1.0)
	var capacity_score := clampf(float(capacity) / 10.0, 0.0, 1.0)
	return clampf(condition * 0.5 + variety_score * 0.3 + capacity_score * 0.2, 0.0, 1.0)

func capacity_total() -> int:
	var total := 0
	for item in installed:
		total += int(Balance.equipment_data(item["type"]).get("capacity", 1))
	return total

func daily_wear() -> void:
	var mult := float(Staff.wear_multiplier())
	for item in installed:
		item["condition"] = maxf(0.0, float(item["condition"]) - 2.2 * mult)
	changed.emit()

func add_wear(at: int, amount: float) -> void:
	if at < 0 or at >= installed.size():
		return
	installed[at]["condition"] = maxf(0.0, float(installed[at]["condition"]) - maxf(amount, 0.0))
	changed.emit()

func set_condition(at: int, value: float) -> void:
	if at < 0 or at >= installed.size():
		return
	installed[at]["condition"] = clampf(value, 0.0, Balance.CONDITION_MAX)
	changed.emit()

func condition_at(at: int) -> float:
	if at < 0 or at >= installed.size():
		return 0.0
	return float(installed[at]["condition"])

func broken_count() -> int:
	var total := 0
	for item in installed:
		if float(item["condition"]) <= Balance.BROKEN_CONDITION:
			total += 1
	return total

## Ekipmanın dünya konumu (y = 0 zemin).
func item_position(at: int) -> Vector3:
	if at < 0 or at >= installed.size():
		return Vector3.ZERO
	var p: Array = installed[at].get("pos", [0.0, 0.0])
	return Vector3(float(p[0]), 0.0, float(p[1]))

func item_rotation(at: int) -> float:
	if at < 0 or at >= installed.size():
		return 0.0
	return float(installed[at].get("rot", 0.0))

func set_transform(at: int, pos: Vector3, rot: float) -> void:
	if at < 0 or at >= installed.size():
		return
	installed[at]["pos"] = [pos.x, pos.z]
	installed[at]["rot"] = rot
	changed.emit()

## x/z düzleminde kapladığı alan (90° katları için doğru).
func item_rect(at: int) -> Rect2:
	if at < 0 or at >= installed.size():
		return Rect2()
	var size := Balance.equipment_size(String(installed[at]["type"]))
	if int(round(item_rotation(at))) % 180 == 90:
		size = Vector2(size.y, size.x)
	var p := item_position(at)
	return Rect2(p.x - size.x * 0.5, p.z - size.y * 0.5, size.x, size.y)

## Yeni ekipman için çakışmayan ilk ızgara noktası.
func auto_position(type: String) -> Vector2:
	var size := Balance.equipment_size(type)
	var bounds := Balance.GYM_BUILD_BOUNDS
	var z := bounds.position.y + size.y * 0.5 + 0.4
	while z < bounds.position.y + bounds.size.y - size.y * 0.5:
		var x := bounds.position.x + size.x * 0.5 + 0.4
		while x < bounds.position.x + bounds.size.x - size.x * 0.5:
			var rect := Rect2(x - size.x * 0.5, z - size.y * 0.5, size.x, size.y)
			if rect_free(rect, -1):
				return Vector2(x, z)
			x += 1.0
		z += 1.0
	return Vector2.INF

func rect_free(rect: Rect2, ignore_index: int) -> bool:
	for zone in Balance.NO_BUILD_ZONES:
		if rect.intersects(zone):
			return false
	for i in range(installed.size()):
		if i == ignore_index:
			continue
		if rect.intersects(item_rect(i)):
			return false
	return true

func to_dict() -> Dictionary:
	return {
		"installed": installed.duplicate(true),
		"slots_extra": slots_extra,
		"name": gym_name,
		"open": is_open,
		"cleanliness": cleanliness,
	}

func from_dict(data: Dictionary) -> void:
	installed.clear()
	slots_extra = 0
	for item in data.get("installed", []):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var type := String(item.get("type", ""))
		if not Balance.is_valid_equipment(type):
			continue
		var pos: Array = item.get("pos", [])
		if pos.size() < 2:
			var auto := auto_position(type)
			pos = [auto.x, auto.y] if auto != Vector2.INF else [0.0, -3.2]
		installed.append({
			"type": type,
			"condition": clampf(float(item.get("condition", Balance.CONDITION_MAX)), 0.0, Balance.CONDITION_MAX),
			"pos": [float(pos[0]), float(pos[1])],
			"rot": float(item.get("rot", 0.0)),
		})
	slots_extra = int(data.get("slots_extra", 0))
	var saved_name := String(data.get("name", DEFAULT_NAME)).strip_edges()
	gym_name = saved_name if saved_name.length() >= 3 else DEFAULT_NAME
	is_open = bool(data.get("open", true))
	cleanliness = clampf(float(data.get("cleanliness", 100.0)), 0.0, 100.0)
	changed.emit()
	identity_changed.emit()

## 2B salonda yerleşim hesabı yapılmaz; ekipman kapasiteyi kullanır.
func buy_mobile(type: String) -> bool:
	if not Balance.is_valid_equipment(type) or free_slots() <= 0:
		return false
	if not GameState.spend(Market.price_of(type), "salon", "Ekipman alımı"):
		return false
	installed.append({"type": type, "condition": Balance.CONDITION_MAX, "pos": [0.0, 0.0], "rot": 0.0})
	GameState.register_equipment_bought()
	GameState.register_equipment_placed()
	changed.emit()
	return true
