extends Node
## Oyun geneli olay veriyolu. UI, dünya ve modüller birbirini doğrudan tanımadan haberleşir.

signal money_changed(money: int, delta: int)
signal transaction(amount: int, category: String, label: String, day: int)

## Aşama 12: salon kimliği, araç ticareti ve müteahhitlik
signal gym_named(name: String)
signal gym_opened(open_state: bool)
signal vehicle_listed(id: String)
signal land_bought(id: String)
signal contract_started(land_id: String, project_id: String)
signal contract_completed(project_id: String)
signal apartment_sold(project_id: String)
signal apartment_rented(project_id: String)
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
signal vehicle_refueled(vehicle: Node)
signal vehicle_repaired(vehicle: Node)

## Aşama 4: şehir, inşaat, emlak, trafik
signal district_changed(id: String)
signal construction_started(id: String)
signal construction_progress(id: String, days_left: int)
signal construction_completed(id: String)
signal property_bought(id: String)
signal property_sold(id: String)
signal traffic_fine(amount: int, reason: String)
signal pedestrian_hit(vehicle: Node)

signal customer_spawned(customer: Node)
signal customer_served(income: int)
signal customer_left(customer: Node)
signal enter_gym()

signal quest_progressed(id: String, value: int, target: int)
signal quest_completed(id: String, reward: int)
signal day_changed(day: int)
signal time_changed(day: int, hour: float)

## Aşama 8: yönetim modu olayları
signal member_signed(member_name: String)
signal member_churned(member_name: String)
signal management_day(day: int, summary: Dictionary)
signal management_started()

## Aşama 10: şehir seçimi ve kampanyalar
signal city_selected(id: String)
signal campaign_started(id: String)
signal campaign_ended(id: String)
signal walk_mode_requested()

signal quality_changed(level: int)

signal xp_gained(amount: int)
signal level_up(level: int)
signal daily_goal_completed(reward: int)

signal game_loaded()
signal game_saved(path: String)
signal save_failed(message: String)

signal shop_requested()
signal quests_requested()
signal settings_requested()
signal salon_requested()
signal businesses_requested()
signal vehicles_requested()
signal construction_requested()
signal real_estate_requested()
signal placement_started(type: String)
signal placement_ended(success: bool)
