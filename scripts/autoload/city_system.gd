extends Node
## Şehir seçimi (Aşama 10). Oyuncu Türkiye haritasından bir şehir seçer; şehrin kira,
## talep ve personel maaşı çarpanları ile başlangıç sermayesi belirlenir.

signal changed()

var selected := ""

func is_selected() -> bool:
	return selected != "" and Balance.CITIES.has(selected)

func select(id: String) -> bool:
	if not Balance.CITIES.has(id):
		return false
	selected = id
	changed.emit()
	return true

func data() -> Dictionary:
	return Balance.city_data(selected)

func city_name() -> String:
	if not is_selected():
		return "Şehir seçilmedi"
	return String(data().get("name", selected))

func start_money() -> int:
	return int(data().get("start_money", Balance.START_MONEY)) if is_selected() else Balance.START_MONEY

func rent_mult() -> float:
	return float(data().get("rent_mult", 1.0)) if is_selected() else 1.0

func demand_mult() -> float:
	return float(data().get("demand_mult", 1.0)) if is_selected() else 1.0

func wage_mult() -> float:
	return float(data().get("wage_mult", 1.0)) if is_selected() else 1.0

func demand_label() -> String:
	var value := demand_mult()
	if value >= 1.25:
		return "Çok yüksek"
	if value >= 1.05:
		return "Yüksek"
	if value >= 0.9:
		return "Orta"
	return "Düşük"

func reset() -> void:
	selected = ""
	changed.emit()

func to_dict() -> Dictionary:
	return {"selected": selected}

func from_dict(payload: Dictionary) -> void:
	var id := String(payload.get("selected", ""))
	selected = id if Balance.CITIES.has(id) else ""
	changed.emit()
