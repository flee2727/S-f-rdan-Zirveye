extends Node
## İmparatorluk sıralaması (Aşama 11). Net değer (kasa + mülk + işletme + ekipman + inşaat +
## araç) hesaplanır ve `Balance.RANKS` eşiklerine göre unvan verilir. Net değer türetilmiş
## bir değerdir, kayıtta yalnızca ulaşılan en iyi unvan saklanır.

signal rank_changed(index: int, title: String)

var best_rank := 0

func _ready() -> void:
	Events.day_changed.connect(func(_day: int) -> void: check_rank())
	Events.money_changed.connect(func(_money: int, _delta: int) -> void: check_rank())
	Events.property_bought.connect(func(_id: String) -> void: check_rank())
	Events.business_unlocked.connect(func(_id: String) -> void: check_rank())
	Events.construction_completed.connect(func(_id: String) -> void: check_rank())
	Events.vehicle_purchased.connect(func(_type: String) -> void: check_rank())
	Events.vehicle_sold.connect(func(_type: String) -> void: check_rank())
	Events.land_bought.connect(func(_id: String) -> void: check_rank())
	Events.contract_completed.connect(func(_id: String) -> void: check_rank())

func reset() -> void:
	best_rank = 0

## Kasa dışındaki varlıkların alış değeri (satış değil, portföy büyüklüğü).
func assets_value() -> int:
	return (property_value() + business_value() + equipment_value() + construction_value()
		+ vehicle_value() + trade_vehicle_value() + contractor_value())

func net_worth() -> int:
	return GameState.money + assets_value()

func property_value() -> int:
	return RealEstate.portfolio_value()

func business_value() -> int:
	var total := 0
	for id in GameState.unlocked_businesses:
		total += int(Balance.business_data(String(id)).get("cost", 0))
	return total

func equipment_value() -> int:
	var total := 0
	for entry in Gym.installed:
		total += int(Balance.equipment_data(String(entry.get("type", ""))).get("price", 0))
	if GameState.pending_equipment != "":
		total += int(Balance.equipment_data(GameState.pending_equipment).get("price", 0))
	return total

func construction_value() -> int:
	var total := 0
	for id in Balance.CONSTRUCTION_PROJECTS.keys():
		if Construction.is_built(String(id)):
			total += int(Balance.construction_data(String(id)).get("cost", 0))
	return total

func vehicle_value() -> int:
	var total := 0
	for id in GameState.garage:
		total += int(Balance.vehicle_data(String(id)).get("price", 0))
	return total

## Oto galerideki araçların adil piyasa değeri.
func trade_vehicle_value() -> int:
	return VehicleTrade.inventory_value()

## Tamamlanmış binalarda elde kalan dairelerin değeri.
func contractor_value() -> int:
	return Contractor.portfolio_value()

func breakdown() -> Dictionary:
	return {
		"kasa": GameState.money,
		"mulk": property_value(),
		"isletme": business_value(),
		"ekipman": equipment_value(),
		"insaat": construction_value(),
		"arac": vehicle_value() + trade_vehicle_value(),
		"bina": contractor_value(),
	}

func rank_index() -> int:
	return Balance.rank_index_for(net_worth())

func rank_title() -> String:
	return String(Balance.rank_data(rank_index()).get("title", ""))

func next_rank() -> Dictionary:
	var idx := rank_index() + 1
	if idx >= Balance.RANKS.size():
		return {}
	return Balance.rank_data(idx)

## Bir sonraki unvana ilerleme oranı; son unvanda 1.0 döner.
func progress() -> float:
	if rank_index() >= Balance.RANKS.size() - 1:
		return 1.0
	var current := float(Balance.rank_data(rank_index()).get("min", 0))
	var target := float(Balance.rank_data(rank_index() + 1).get("min", 1))
	var span := maxf(target - current, 1.0)
	return clampf((float(net_worth()) - current) / span, 0.0, 1.0)

func to_next() -> int:
	var target := next_rank()
	if target.is_empty():
		return 0
	return maxi(int(target.get("min", 0)) - net_worth(), 0)

func check_rank() -> void:
	var idx := rank_index()
	if idx <= best_rank:
		return
	best_rank = idx
	var title := rank_title()
	Events.toast.emit(Loc.tf("toast_rank_up", {"title": title}))
	rank_changed.emit(idx, title)

func to_dict() -> Dictionary:
	return {"best_rank": best_rank}

func from_dict(data: Dictionary) -> void:
	best_rank = clampi(int(data.get("best_rank", 0)), 0, maxi(Balance.RANKS.size() - 1, 0))
