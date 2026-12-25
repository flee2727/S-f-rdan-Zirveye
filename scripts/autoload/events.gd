extends Node
## Oyun geneli olay veriyolu. UI, dünya ve modüller birbirini doğrudan tanımadan haberleşir.

signal money_changed(money: int, delta: int)
signal reputation_changed(value: float)
signal toast(message: String)

signal equipment_purchased(type: String)
signal equipment_placed(type: String, equipment: Node)
signal equipment_sold(type: String)
signal equipment_repaired(type: String)

signal staff_hired(id: String)
signal staff_left(id: String)
signal business_unlocked(id: String)

signal vehicle_purchased(type: String)
signal vehicle_sold(type: String)
signal vehicle_entered(vehicle: Node)
signal vehicle_exited(vehicle: Node)

signal customer_spawned(customer: Node)
signal customer_served(income: int)
signal customer_left(customer: Node)
signal enter_gym()

signal quest_progressed(id: String, value: int, target: int)
signal quest_completed(id: String, reward: int)
signal day_changed(day: int)
signal time_changed(day: int, hour: float)

signal game_loaded()
signal game_saved(path: String)
signal save_failed(message: String)

signal shop_requested()
signal quests_requested()
signal settings_requested()
signal salon_requested()
signal businesses_requested()
signal vehicles_requested()
signal placement_started(type: String)
signal placement_ended(success: bool)
