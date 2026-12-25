extends Node
## Otomatik test paketi. Hem saf mantığı hem de gerçek sahne üzerinde oynanışı test eder.
## Çalıştırma: godot --headless --path . res://tests/test_runner.tscn
## Çıkış kodu 0 = tüm testler geçti, 1 = hata var.

var _checks := 0
var _failures: Array = []
var _main: Node = null

func _ready() -> void:
	await get_tree().process_frame
	SaveManager.delete_save()
	_test_balance_and_loc()
	_test_placement_validator()
	_test_world_layout()
	await _test_scene_boot()
	await _test_touch_input()
	await _test_movement_and_collision()
	await _test_customer_flow()
	_test_purchase_and_placement()
	_test_customer_streak()
	_test_maintenance()
	_test_staff()
	_test_businesses()
	await _test_vehicles()
	_test_save_load()
	_test_autosave()
	_test_clock()
	_report()

func _check(condition: bool, name: String, detail: String = "") -> void:
	_checks += 1
	if condition:
		print("PASS | ", name)
	else:
		_failures.append(name if detail.is_empty() else "%s | %s" % [name, detail])
		print("FAIL | ", name, " | ", detail)

func _report() -> void:
	print("SUMMARY | checks=", _checks, " failures=", _failures.size())
	for failure in _failures:
		print("FAILED | ", failure)
	if _failures.is_empty():
		print("RESULT | ALL_TESTS_PASSED")
		get_tree().quit(0)
	else:
		print("RESULT | TESTS_FAILED")
		get_tree().quit(1)

# ---------------------------------------------------------------- birim testleri

func _test_balance_and_loc() -> void:
	for type in Balance.EQUIPMENT.keys():
		var data: Dictionary = Balance.equipment_data(String(type))
		_check(int(data.get("price", 0)) > 0, "fiyat > 0: " + String(type))
		_check(int(data.get("income", 0)) > 0, "gelir > 0: " + String(type))
		_check(Balance.equipment_size(String(type)).x > 0.0, "boyut > 0: " + String(type))
		_check(not String(data.get("name", "")).is_empty(), "ad dolu: " + String(type))
	_check(Balance.QUESTS.size() >= 4, "görev zinciri en az 4 görev")
	_check(Balance.START_MONEY > 0, "başlangıç parası > 0")
	_check(Balance.GYM_BUILD_BOUNDS.size.x > 0.0, "inşa alanı tanımlı")
	for key in _collect_loc_keys("res://scripts"):
		_check(Loc.has_key(key), "yerelleştirme anahtarı var: " + key)

func _collect_loc_keys(path: String) -> Array:
	var regex := RegEx.new()
	regex.compile("Loc\\.tf?\\(\"([a-zA-Z0-9_]+)\"")
	var keys: Array = []
	var dir := DirAccess.open(path)
	if dir == null:
		return keys
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		var full := path.path_join(entry)
		if dir.current_is_dir():
			if not entry.begins_with("."):
				for key in _collect_loc_keys(full):
					if not keys.has(key):
						keys.append(key)
		elif entry.ends_with(".gd"):
			var text := FileAccess.get_file_as_string(full)
			for found in regex.search_all(text):
				var key := found.get_string(1)
				if not keys.has(key):
					keys.append(key)
		entry = dir.get_next()
	dir.list_dir_end()
	return keys

func _test_placement_validator() -> void:
	var snapped := PlacementValidator.snap_position(Vector3(1.24, 0.0, -0.7))
	_check(is_equal_approx(snapped.x, 1.0) and is_equal_approx(snapped.z, -0.5), "ızgara hizalama", str(snapped))
	var rect := PlacementValidator.rect_for(Vector3.ZERO, Vector2(1.0, 2.0), 90.0)
	_check(is_equal_approx(rect.size.x, 2.0) and is_equal_approx(rect.size.y, 1.0), "90° dönüşte boyut takası")
	var door := PlacementValidator.validate(Vector3(0.0, 0.0, 3.0), Vector2(1.0, 1.0), 0.0, [])
	_check(not bool(door["valid"]), "kapı koridoru yasak")
	_check(String(door["reason"]) == "blocked_zone", "kapı reddi nedeni", String(door["reason"]))
	var outside := PlacementValidator.validate(Vector3(6.5, 0.0, 0.0), Vector2(1.0, 1.0), 0.0, [])
	_check(not bool(outside["valid"]), "duvar dışı yasak")
	_check(String(outside["reason"]) == "out_of_bounds", "sınır reddi nedeni", String(outside["reason"]))
	var existing := [Rect2(-1.0, -1.0, 2.0, 2.0)]
	var occupied := PlacementValidator.validate(Vector3(0.0, 0.0, 0.0), Vector2(1.0, 1.0), 0.0, existing)
	_check(not bool(occupied["valid"]), "dolu alan reddedilir")
	_check(String(occupied["reason"]) == "occupied", "dolu alan nedeni", String(occupied["reason"]))
	var free := PlacementValidator.validate(Vector3(2.5, 0.0, -2.5), Vector2(1.0, 1.0), 0.0, existing)
	_check(bool(free["valid"]), "boş alan geçerli", String(free["reason"]))

func _test_world_layout() -> void:
	var route_in := WorldLayout.customer_route_in(0.0)
	_check(route_in.size() >= 4, "müşteri giriş yolu yeterli nokta")
	_check(route_in[0].z >= WorldLayout.SIDEWALK_Z, "yol sokakta başlıyor")
	_check(route_in[route_in.size() - 1].is_equal_approx(WorldLayout.LOBBY), "yol lobide bitiyor")
	var route_out := WorldLayout.customer_route_out(Vector3(2.0, 0.0, -2.0))
	_check(route_out[0].is_equal_approx(WorldLayout.DOOR_INSIDE), "çıkış yolu kapıdan başlıyor")
	_check(route_out[route_out.size() - 1].z >= WorldLayout.SIDEWALK_Z, "çıkış yolu sokağa ulaşıyor")
	_check(WorldLayout.GYM_SIZE.x > 8.0 and WorldLayout.GYM_SIZE.y > 6.0, "salon ölçüleri makul")
	_check(WorldLayout.PLAYER_SPAWN.z > WorldLayout.GYM_SIZE.y * 0.5, "oyuncu salon dışında doğuyor")

# ---------------------------------------------------------------- sahne testleri

func _test_scene_boot() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	_check(packed != null, "ana sahne yüklenebiliyor")
	_main = packed.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().physics_frame
	_check(_main.player != null, "oyuncu oluştu")
	_check(_main.camera_rig != null and _main.camera_rig.camera != null, "kamera oluştu")
	_check(_main.ui != null and _main.ui.joystick != null, "arayüz ve joystick oluştu")
	_check(_main.equipment_manager.count() == 1, "başlangıç ekipmanı yerleşti", str(_main.equipment_manager.count()))
	_check(GameState.money == Balance.START_MONEY, "başlangıç parası doğru", str(GameState.money))
	_check(Quests.current_index == 0, "ilk görev aktif", str(Quests.current_index))
	_check(Quests.current().get("id", "") == "ilk_adim", "ilk görev kimliği")
	_main.customer_manager.spawn_enabled = false

func _test_touch_input() -> void:
	var joystick: VirtualJoystick = _main.ui.joystick
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.pressed = true
	press.position = Vector2(160.0, 560.0)
	joystick._gui_input(press)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(160.0, 490.0)
	joystick._gui_input(drag)
	_check(joystick.value.y < -0.5, "joystick yukarı değeri üretiyor", str(joystick.value))
	_check(_main.player.input_vector.y < -0.5, "joystick oyuncuya bağlı", str(_main.player.input_vector))
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.pressed = false
	joystick._gui_input(release)
	_check(_main.player.input_vector.length() < 0.01, "joystick bırakılınca sıfırlanıyor", str(_main.player.input_vector))

	var yaw_before: float = _main.camera_rig.yaw
	var cam_press := InputEventScreenTouch.new()
	cam_press.index = 1
	cam_press.pressed = true
	cam_press.position = Vector2(900.0, 300.0)
	_main.camera_rig._unhandled_input(cam_press)
	var cam_drag := InputEventScreenDrag.new()
	cam_drag.index = 1
	cam_drag.position = Vector2(1010.0, 300.0)
	_main.camera_rig._unhandled_input(cam_drag)
	_check(_main.camera_rig.yaw < yaw_before, "sağ yarıda dokunarak kamera dönüyor", "%.3f -> %.3f" % [yaw_before, _main.camera_rig.yaw])
	_main.camera_rig._unhandled_input(release.duplicate())
	var cam_release := InputEventScreenTouch.new()
	cam_release.index = 1
	cam_release.pressed = false
	cam_release.position = Vector2(1010.0, 300.0)
	_main.camera_rig._unhandled_input(cam_release)

	var yaw_locked: float = _main.camera_rig.yaw
	var left_press := InputEventScreenTouch.new()
	left_press.index = 2
	left_press.pressed = true
	left_press.position = Vector2(120.0, 300.0)
	_main.camera_rig._unhandled_input(left_press)
	var left_drag := InputEventScreenDrag.new()
	left_drag.index = 2
	left_drag.position = Vector2(220.0, 300.0)
	_main.camera_rig._unhandled_input(left_drag)
	_check(is_equal_approx(_main.camera_rig.yaw, yaw_locked), "sol yarıda kamera dönmüyor", str(_main.camera_rig.yaw))
	_main.camera_rig.yaw = 0.0

func _test_movement_and_collision() -> void:
	_main.player.global_position = WorldLayout.PLAYER_SPAWN
	_main.player.rotation.y = PI
	_main.player.input_vector = Vector2(0.0, -1.0)
	for i in range(75):
		await get_tree().physics_frame
	_main.player.input_vector = Vector2.ZERO
	var moved_z: float = _main.player.global_position.z
	_check(moved_z < WorldLayout.PLAYER_SPAWN.z - 1.0, "joystick girdisi oyuncuyu hareket ettiriyor", "z=%.2f" % moved_z)
	_check(Quests.completed.has("ilk_adim"), "salona giriş görevi tamamlandı")

	_main.player.global_position = Vector3(0.0, 0.05, 0.0)
	_main.player.input_vector = Vector2(1.0, 0.0)
	for i in range(120):
		await get_tree().physics_frame
	_main.player.input_vector = Vector2.ZERO
	var wall_x: float = _main.player.global_position.x
	_check(wall_x < 5.8, "duvar oyuncuyu durduruyor", "x=%.2f" % wall_x)

	_main.player.global_position = Vector3(3.5, 0.05, 3.5)
	_main.player.input_vector = Vector2(0.0, 1.0)
	for i in range(90):
		await get_tree().physics_frame
	_main.player.input_vector = Vector2.ZERO
	var front_z: float = _main.player.global_position.z
	_check(front_z < 4.9, "ön cephe oyuncuyu durduruyor", "z=%.2f" % front_z)

func _test_customer_flow() -> void:
	_main.customer_manager.clear_all()
	for equipment in _main.equipment_manager.equipment_list:
		equipment.users.clear()
	var money_before := GameState.money
	var customer: Customer = _main.customer_manager.try_spawn()
	_check(customer != null, "müşteri üretildi")
	if customer == null:
		return
	customer.auto_tick = false
	var ticks := 0
	while customer.state != Customer.State.DONE and ticks < 5000:
		customer.tick(0.1)
		ticks += 1
	_check(customer.served, "müşteri antrenmanı tamamladı", "state=%d ticks=%d" % [customer.state, ticks])
	_check(GameState.money > money_before, "müşteri gelir bıraktı", "%d -> %d" % [money_before, GameState.money])
	_check(GameState.stats.get("customers_served", 0) >= 1, "hizmet sayacı arttı")
	_check(Quests.completed.has("ilk_musteri"), "ilk müşteri görevi tamamlandı")
	_check(Quests.current().get("id", "") == "buyume", "sıradaki görev büyüme", String(Quests.current().get("id", "")))

func _test_purchase_and_placement() -> void:
	var money_before := GameState.money
	var count_before: int = _main.equipment_manager.count()

	# Yetersiz bakiye
	var saved_money := GameState.money
	GameState.money = 0
	_check(not _main.equipment_manager.purchase("smith"), "parasız satın alma reddedilir")
	_check(GameState.pending_equipment.is_empty(), "parasız satın alma bekleyen bırakmaz")
	GameState.money = saved_money

	# Geçerli satın alma + yasak bölgeye yerleştirme denemesi
	_main.player.global_position = Vector3(0.0, 0.05, 6.8)
	_main.player.rotation.y = PI
	_check(_main.equipment_manager.purchase("bench"), "bench satın alındı")
	_check(GameState.money == money_before - Balance.equipment_price("bench"), "para düştü", str(GameState.money))
	_check(GameState.pending_equipment == "bench", "bekleyen ekipman kaydedildi")
	_check(_main.placement.active, "yerleştirme modu açıldı")
	_main.placement._refresh()
	_check(not _main.placement.valid, "kapı koridorunda geçersiz", _main.placement.last_reason)
	_check(not _main.placement.confirm(), "geçersiz yerleştirme onaylanmaz")
	_check(_main.equipment_manager.count() == count_before, "geçersizde ekipman eklenmez")

	# Geçerli yerleştirme
	_main.player.global_position = Vector3(-2.0, 0.05, 1.0)
	_main.placement._refresh()
	_check(_main.placement.valid, "boş alanda geçerli", _main.placement.last_reason)
	_check(_main.placement.confirm(), "geçerli yerleştirme onaylandı")
	_check(_main.equipment_manager.count() == count_before + 1, "ekipman sayısı arttı")
	_check(GameState.pending_equipment.is_empty(), "bekleyen ekipman temizlendi")
	_check(Quests.completed.has("buyume"), "büyüme görevi tamamlandı")

	# Aynı noktaya ikinci ekipman konulamaz
	_main.player.global_position = Vector3(-2.0, 0.05, 1.0)
	_main.equipment_manager.purchase("dumbbell_rack")
	_main.placement._refresh()
	_check(not _main.placement.valid, "dolu alana yerleştirme reddedilir", _main.placement.last_reason)

	# İptal iade eder
	var money_before_cancel := GameState.money
	var count_before_cancel: int = _main.equipment_manager.count()
	_main.placement.cancel()
	_check(not _main.placement.active, "iptal yerleştirmeyi kapatır")
	_check(GameState.money == money_before_cancel + Balance.equipment_price("dumbbell_rack"), "iptal ücreti iade etti", str(GameState.money))
	_check(_main.equipment_manager.count() == count_before_cancel, "iptalde ekipman eklenmedi")
	_check(GameState.pending_equipment.is_empty(), "iptalde bekleyen temizlendi")

func _serve_customer() -> bool:
	_main.customer_manager.clear_all()
	for equipment in _main.equipment_manager.equipment_list:
		equipment.users.clear()
	var customer: Customer = _main.customer_manager.try_spawn()
	if customer == null:
		return false
	customer.auto_tick = false
	var ticks := 0
	while customer.state != Customer.State.DONE and ticks < 5000:
		customer.tick(0.1)
		ticks += 1
	return customer.served

func _test_customer_streak() -> void:
	for i in range(3):
		_check(_serve_customer(), "müşteri %d hizmet aldı" % (i + 2))
	_check(Quests.completed.has("kalici_basari"), "kalıcı başarı görevi tamamlandı")
	_check(Quests.current().get("id", "") == "bakim_zamani", "sıradaki görev bakım", String(Quests.current().get("id", "")))

func _test_maintenance() -> void:
	var treadmill: Equipment = _main.equipment_manager.equipment_list[0]
	var full_income := treadmill.income()
	treadmill.condition = 60.0
	_check(treadmill.income_now() == full_income, "normal durumda tam gelir", str(treadmill.income_now()))
	treadmill.condition = Balance.LOW_CONDITION - 5.0
	_check(treadmill.income_now() < full_income, "düşük durumda gelir azalır", str(treadmill.income_now()))
	treadmill.condition = 0.0
	_check(treadmill.is_broken(), "ekipman arızalı sayılıyor")
	_check(not treadmill.is_available(), "arızalı ekipman müşteri almıyor")
	_check(treadmill.income_now() == 0, "arızalı ekipman gelir üretmiyor")
	var cost := treadmill.repair_cost()
	var reward := int(Quests.current().get("reward", 0))
	var money_before := GameState.money
	_check(cost > 0, "onarım ücreti hesaplandı", str(cost))
	_check(treadmill.repair(), "onarım yapıldı")
	_check(GameState.money == money_before - cost + reward, "onarım ücreti düştü", "%d -> %d" % [money_before, GameState.money])
	_check(is_equal_approx(treadmill.condition, Balance.CONDITION_MAX), "durum yenilendi")
	_check(Quests.completed.has("bakim_zamani"), "bakım görevi tamamlandı")
	_check(Quests.current().get("id", "") == "ilk_personel", "sıradaki görev personel", String(Quests.current().get("id", "")))

func _test_staff() -> void:
	var treadmill: Equipment = _main.equipment_manager.equipment_list[0]
	var base_income := treadmill.income()
	var hire_reward := int(Quests.current().get("reward", 0))
	var money_before := GameState.money
	_check(Staff.hire("trainer"), "antrenör işe alındı")
	_check(GameState.money == money_before - int(Balance.staff_data("trainer").get("hire_cost", 0)) + hire_reward, "işe alma bedeli düştü", "%d -> %d" % [money_before, GameState.money])
	_check(not Staff.hire("trainer"), "aynı personel ikinci kez alınamaz")
	_check(Quests.completed.has("ilk_personel"), "ilk personel görevi tamamlandı")
	_check(is_equal_approx(Staff.income_bonus(), 0.15), "gelir bonusu uygulandı")
	_check(treadmill.income_now() > base_income, "antrenör geliri artırdı", "%d -> %d" % [base_income, treadmill.income_now()])
	treadmill.condition = Balance.CONDITION_MAX
	treadmill.apply_wear()
	_check(is_equal_approx(treadmill.condition, Balance.CONDITION_MAX - Balance.WEAR_PER_USE * 0.5), "antrenör yıpranmayı yarıya indirdi", str(treadmill.condition))

	var wages := Staff.daily_wages()
	var money_before_wages := GameState.money
	Staff._on_day_changed(Clock.day + 1)
	_check(GameState.money == money_before_wages - wages, "günlük maaş düşüldü", str(GameState.money))

	GameState.money = 0
	Staff._on_day_changed(Clock.day + 2)
	_check(Staff.hired.is_empty(), "maaş ödenemeyince personel ayrıldı")

	GameState.money = 3000
	_check(Staff.hire("cleaner"), "temizlik görevlisi işe alındı")
	treadmill.condition = 50.0
	Staff._on_day_changed(Clock.day + 3)
	_check(treadmill.condition > 50.0, "temizlikçi ekipmanı onardı", str(treadmill.condition))
	treadmill.condition = Balance.CONDITION_MAX

func _test_businesses() -> void:
	var gallery := Balance.business_data("gallery")
	var gate := Business.can_unlock("gallery")
	_check(not bool(gate["ok"]) and String(gate["reason"]) == "reputation", "itibar kapısı çalışıyor", String(gate["reason"]))
	GameState.add_reputation(5.0)
	var cost := int(gallery.get("cost", 0))
	GameState.earn(cost + 500)
	gate = Business.can_unlock("gallery")
	_check(bool(gate["ok"]), "itibar sonrası galeri açılabilir", String(gate["reason"]))
	var unlock_reward := int(Quests.current().get("reward", 0))
	var money_before := GameState.money
	_check(Business.unlock("gallery"), "galeri açıldı")
	_check(GameState.money == money_before - cost + unlock_reward, "işletme bedeli düştü", "%d -> %d" % [money_before, GameState.money])
	_check(Business.is_unlocked("gallery"), "galeri kayıtlı")
	_check(not Business.unlock("gallery"), "aynı işletme ikinci kez açılamaz")
	_check(Business.daily_income() == int(gallery.get("daily_income", 0)), "günlük gelir hesaplandı")
	var money_before_day := GameState.money
	Business._on_day_changed(Clock.day + 1)
	_check(GameState.money == money_before_day + Business.daily_income(), "günlük pasif gelir eklendi", str(GameState.money))
	_check(Quests.completed.has("sehire_acil"), "şehre açıl görevi tamamlandı")
	_check(Quests.is_all_done(), "tüm görevler tamamlandı")

func _test_vehicles() -> void:
	var manager: VehicleManager = _main.vehicle_manager
	manager.clear()
	GameState.garage.clear()
	var hatch := Balance.vehicle_data("hatch")
	var price := int(hatch.get("price", 0))
	GameState.money = price - 1
	_check(not manager.purchase("hatch"), "yetersiz parayla araç alınamaz")
	_check(manager.count() == 0, "yetersiz parada araç oluşmadı")
	_check(not manager.purchase("uzay_mekigi"), "geçersiz araç türü reddedildi")
	GameState.money = price + 2000
	var money_before := GameState.money
	_check(manager.purchase("hatch"), "araç satın alındı")
	_check(GameState.money == money_before - price, "araç bedeli düştü", "%d -> %d" % [money_before, GameState.money])
	_check(GameState.garage.has("hatch"), "garaj kaydı oluştu")
	_check(manager.count() == 1, "araç park alanında oluştu")
	var car: Vehicle = manager.vehicles[0]
	_check(car.vehicle_name() == String(hatch.get("name", "")), "araç adı doğru")
	_check(not car.is_occupied(), "araç boş")

	_main.player.global_position = car.global_position + Vector3(0.0, 0.1, 2.6)
	_main._on_action_pressed()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_main.player.driving, "oyuncu araca bindi")
	_check(car.is_occupied(), "araç dolu")
	_check(_main.player.collision_layer == 0, "oyuncu çarpışması kapatıldı")
	_check(_main.camera_rig.target == car, "kamera aracı izliyor")
	_check(_main.ui.action_visible(), "inme düğmesi görünür")

	var start := car.global_position
	_main.player.input_vector = Vector2(0.0, -1.0)
	for i in range(90):
		await get_tree().physics_frame
	var driven := car.global_position.distance_to(start)
	_check(driven > 2.0, "araç ilerledi", "%.2f m" % driven)
	_check(car.speed_kmh() > 1.0, "araç hız kazandı", "%.1f km/s" % car.speed_kmh())

	_main.player.input_vector = Vector2(1.0, -1.0)
	for i in range(40):
		await get_tree().physics_frame
	_check(absf(car.rotation.y - PI) > 0.05, "direksiyon aracı döndürdü", str(car.rotation.y))

	car.global_position = Vector3(4.5, 0.0, 9.0)
	car.rotation.y = 0.0
	car.velocity = Vector3.ZERO
	_main.player.input_vector = Vector2(0.0, -1.0)
	for i in range(150):
		await get_tree().physics_frame
	_main.player.input_vector = Vector2.ZERO
	_check(car.global_position.z > 5.0, "araç salon cephesine giremedi", str(car.global_position))

	_main._on_action_pressed()
	_check(not _main.player.driving, "oyuncu araçtan indi")
	_check(not car.is_occupied(), "araç yeniden boş")
	_check(_main.player.collision_layer == 1, "oyuncu çarpışması geri açıldı")
	_check(_main.camera_rig.target == _main.player, "kamera oyuncuya döndü")
	_check(_main.player.global_position.distance_to(car.global_position) < 4.0, "oyuncu araç yanında indi")

	var refund := Balance.vehicle_resale_value("hatch")
	var money_pre_sell := GameState.money
	_check(manager.sell(car), "araç satıldı")
	_check(GameState.money == money_pre_sell + refund, "satış geliri eklendi", "%d -> %d" % [money_pre_sell, GameState.money])
	_check(not GameState.garage.has("hatch"), "araç garajdan düştü")
	_check(manager.count() == 0, "araç sahneden kaldırıldı")

func _test_save_load() -> void:
	GameState.earn(12000)
	_main.vehicle_manager.purchase("van")
	_main.player.global_position = Vector3(1.5, 0.05, 2.0)
	_main.player.rotation.y = 0.5
	_main.camera_rig.yaw = 0.4
	GameState.add_reputation(4.0)
	_main.equipment_manager.equipment_list[0].condition = 42.0
	var money := GameState.money
	var reputation := GameState.reputation
	var count: int = _main.equipment_manager.count()
	var quest_index := Quests.current_index
	var day := Clock.day
	var day_time := Clock.day_time
	var saved_types: Array = []
	for equipment in _main.equipment_manager.equipment_list:
		saved_types.append(equipment.type)
	_check(Staff.is_hired("cleaner"), "personel kayıt öncesi aktif")
	_check(Business.is_unlocked("gallery"), "işletme kayıt öncesi açık")
	_check(GameState.garage.has("van"), "araç kayıt öncesi garajda")
	_check(SaveManager.save_game(false), "kayıt yazıldı")
	_check(SaveManager.has_save(), "kayıt dosyası var")

	GameState.money = 1
	GameState.reputation = 0.0
	GameState.unlocked_businesses = ["gym"]
	GameState.garage.clear()
	_main.vehicle_manager.clear()
	Staff.reset()
	_main.equipment_manager.clear()
	Quests.current_index = 0
	Quests.completed = []
	Clock.day = 99
	_main.player.global_position = Vector3.ZERO

	_check(SaveManager.load_game(), "kayıt yüklendi")
	_check(GameState.money == money, "para geri yüklendi", "%d != %d" % [GameState.money, money])
	_check(is_equal_approx(GameState.reputation, reputation), "itibar geri yüklendi")
	_check(_main.equipment_manager.count() == count, "ekipman geri yüklendi", "%d != %d" % [_main.equipment_manager.count(), count])
	var restored_types: Array = []
	for equipment in _main.equipment_manager.equipment_list:
		restored_types.append(equipment.type)
	_check(restored_types == saved_types, "ekipman türleri korundu", str(restored_types))
	_check(is_equal_approx(_main.equipment_manager.equipment_list[0].condition, 42.0), "ekipman durumu korundu", str(_main.equipment_manager.equipment_list[0].condition))
	_check(Staff.is_hired("cleaner"), "personel geri yüklendi")
	_check(Business.is_unlocked("gallery"), "işletme geri yüklendi")
	_check(GameState.garage.has("van"), "araç geri yüklendi")
	_check(_main.vehicle_manager.count() == 1, "araç sahnesi geri yüklendi", str(_main.vehicle_manager.count()))
	if _main.vehicle_manager.count() == 1:
		_check(_main.vehicle_manager.vehicles[0].type == "van", "araç türü korundu")
	_check(Quests.current_index == quest_index, "görev ilerlemesi korundu")
	_check(Clock.day == day and is_equal_approx(Clock.day_time, day_time), "zaman korundu")
	_check(_main.player.global_position.distance_to(Vector3(1.5, 0.05, 2.0)) < 0.05, "oyuncu konumu korundu", str(_main.player.global_position))
	_check(is_equal_approx(_main.player.rotation.y, 0.5), "oyuncu yönü korundu")

func _test_autosave() -> void:
	SaveManager.delete_save()
	GameState.earn(5)
	SaveManager._process(Balance.AUTOSAVE_INTERVAL + 0.1)
	_check(SaveManager.has_save(), "otomatik kayıt dosya oluşturdu")
	var text := FileAccess.get_file_as_string(SaveManager.save_path)
	var parsed: Variant = JSON.parse_string(text)
	_check(typeof(parsed) == TYPE_DICTIONARY, "kayıt JSON olarak okunuyor")
	if typeof(parsed) == TYPE_DICTIONARY:
		_check(int(parsed.get("version", 0)) == SaveManager.SAVE_VERSION, "kayıt sürümü doğru")
		_check(parsed.has("world") and parsed["world"].has("equipment"), "kayıtta dünya verisi var")

func _test_clock() -> void:
	Clock.day_time = 0.999
	var day_before := Clock.day
	Clock.advance(1.0)
	_check(Clock.day == day_before + 1, "gün ilerliyor")
	_check(is_equal_approx(Clock.day_time, 0.0) or Clock.day_time < 0.05, "gün başı sıfırlanıyor", str(Clock.day_time))
	Clock.day_time = 0.99
	_check(not Clock.is_open(), "kapanış saatinde salon kapalı")
	Clock.reset()
	_check(Clock.is_open(), "sabah salon açık")
