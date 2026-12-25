extends Node
## Denge sonda testi (Aşama 8): 60 oyun gününü basit bir "makul oyuncu" politikasıyla simüle eder.
## Amaç: küçük salonun iflas etmeden büyüyebildiğini ve sayıların patlamadığını sayısal olarak görmek.
## Çalıştırma: godot --headless --path . res://tools/balance_probe.tscn

const DAYS := 60

var _failures := 0
var _checks := 0

func _ready() -> void:
	await _run()
	print("SUMMARY | checks=", _checks, " failures=", _failures)
	print("RESULT | ", "BALANCE_OK" if _failures == 0 else "BALANCE_FAIL")
	get_tree().quit(0 if _failures == 0 else 1)

func _check(ok: bool, name: String, detail: String = "") -> void:
	_checks += 1
	print("CHECK | ", name, " | ", "PASS" if ok else "FAIL", " | ", detail)
	if not ok:
		_failures += 1

func _run() -> void:
	GameState.reset()
	Gym.reset()
	Members.reset()
	Market.reset()
	Sim.reset()
	Quests.set_chain("management")
	Quests.reset()
	Sim.start()

	var min_cash := GameState.money
	for _i in range(DAYS):
		_play_day()
		min_cash = mini(min_cash, GameState.money)
		Sim.end_day()
		await get_tree().process_frame

	var cash := GameState.money
	var members := Members.active_count()
	var ledger_net := 0
	for entry in Sim.ledger:
		ledger_net += int(entry.get("net", 0))

	print("BALANCE | cash=", cash, " members=", members, " installed=", Gym.installed.size(),
		" slots=", Gym.slots(), " min_cash=", min_cash,
		" ledger_days=", Sim.ledger.size(), " ledger_net=", ledger_net,
		" satisfaction=", snappedf(Members.satisfaction(), 0.1))

	_check(cash > Balance.START_MONEY, "60 gün sonunda kasa başlangıcın üstünde", str(cash))
	_check(min_cash > -5000, "kasa hiç derin eksiye düşmedi", str(min_cash))
	_check(members >= 8, "üye sayısı büyüdü", str(members))
	_check(Gym.installed.size() >= 6, "ekipman sayısı arttı", str(Gym.installed.size()))
	_check(Sim.ledger.size() == DAYS, "her gün için defter kaydı var", str(Sim.ledger.size()))
	_check(ledger_net > 0, "toplam net pozitif", str(ledger_net))
	_check(Quests.completed.size() >= 4, "görev zinciri ilerledi", str(Quests.completed.size()))

	Sim.stop()
	Quests.set_chain("classic")
	Quests.reset()

func _play_day() -> void:
	var guard := 0
	while guard < 12 and Members.free_capacity() > 0 and not Members.prospects.is_empty():
		guard += 1
		if not Members.sign_up(0):
			break

	if Gym.free_slots() <= 0 and Gym.installed.size() < 10:
		Gym.add_slot(1)

	var cheapest := _cheapest_equipment()
	if cheapest != "" and Gym.free_slots() > 0:
		if GameState.money > Market.price_of(cheapest) + 900 and Market.buy(cheapest):
			Gym.install(cheapest)

	for i in range(Gym.installed.size()):
		var condition := float(Gym.installed[i].get("condition", 100.0))
		if condition < 45.0 and GameState.money > Gym.repair_cost(i) + 400:
			Gym.repair(i)

func _cheapest_equipment() -> String:
	var best := ""
	var best_price := 1 << 30
	for type in Balance.EQUIPMENT.keys():
		var price := Market.price_of(String(type))
		if price < best_price:
			best_price = price
			best = String(type)
	return best
