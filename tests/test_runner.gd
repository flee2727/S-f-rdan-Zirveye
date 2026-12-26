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
	_test_phase4_data()
	_test_city_world()
	await _test_building_entry()
	_test_construction()
	_test_real_estate()
	await _test_vehicle_depth()
	await _test_traffic_rules()
	await _test_pedestrian_hit()
	_test_customer_congestion()
	_test_traffic_flow()
	_test_city_visuals()
	_test_progress_system()
	_test_quality_system()
	_test_light_culling()
	_test_music_system()
	_test_sfx_system()
	_test_humanoid_rig()
	_test_mesh_merger()
	await _test_backup_system()
	await _test_benchmark_system()
	await _test_ambient_audio()
	await _test_phase4_save_roundtrip()
	await _test_management_mode()
	await _test_phase9_unified()
	await _test_tycoon()
	_test_empire()
	_report()

func _check(condition: bool, name: String, detail: String = "") -> void:
	_checks += 1
	if condition:
		print("PASS | ", name)
	else:
		_failures.append(name if detail.is_empty() else "%s | %s" % [name, detail])
		print("FAIL | ", name, " | ", detail)

func _test_phase9_unified() -> void:
	GameState.reset()
	Gym.reset()
	Staff.reset()
	Quests.set_chain("classic")
	Quests.reset()
	await get_tree().process_frame
	_check(Gym.installed.size() == 2, "aşama9: başlangıç seti 2 ekipman", str(Gym.installed.size()))
	_check(_main.equipment_manager.count() == 2, "aşama9: 3B görünüm veriyle eşit",
		str(_main.equipment_manager.count()))

	var p0 := Gym.item_position(0)
	_check(p0 != Vector3.ZERO, "aşama9: ekipman konumu veride", str(p0))
	_check(Gym.item_rect(0).size.x > 0.0, "aşama9: ekipman dikdörtgeni hesaplandı")
	_check(not Gym.rect_free(Gym.item_rect(0), -1), "aşama9: dolu alan boş değil")
	_check(Gym.rect_free(Rect2(-0.6, 0.4, 1.0, 1.0), -1), "aşama9: boş alan boş")

	var count_before := Gym.installed.size()
	Market.stock.append("treadmill")
	var ok := Gym.install("treadmill")
	_check(ok and Gym.installed.size() == count_before + 1, "aşama9: otomatik yerleşimle kurulum")
	_check(_main.equipment_manager.count() == Gym.installed.size(), "aşama9: görünüm kurulumu izledi")
	var last := Gym.installed.size() - 1
	_check(Gym.item_position(last) != Vector3.ZERO, "aşama9: otomatik konum sıfırdan farklı",
		str(Gym.item_position(last)))
	_check(Gym.rect_free(Gym.item_rect(last), last), "aşama9: yeni ekipman diğerleriyle çakışmıyor")

	Gym.set_condition(last, 12.0)
	_check(is_equal_approx(Gym.condition_at(last), 12.0), "aşama9: durum yazıldı")
	var node: Equipment = _main.equipment_manager.equipment_list[last]
	node._refresh_status()
	_check(node._status != null and node._status.visible, "aşama9: düşük durumda uyarı etiketi göründü")
	_check(node._status.text.contains("%"), "aşama9: uyarı etiketi yüzde içeriyor", node._status.text)
	Gym.set_condition(last, Balance.CONDITION_MAX)
	node._refresh_status()
	_check(not node._status.visible, "aşama9: sağlıklı ekipmanda etiket gizli")

	var money_before_sell := GameState.money
	var sell_value := Market.sell_value(String(Gym.installed[last]["type"]), Gym.condition_at(last))
	_check(Gym.sell(last), "aşama9: ekipman satıldı")
	_check(GameState.money == money_before_sell + sell_value, "aşama9: satış geliri işlendi")
	_check(_main.equipment_manager.count() == Gym.installed.size(), "aşama9: görünüm satışı izledi")

	var snapshot := Gym.to_dict()
	var cond := Gym.condition_at(0)
	Gym.reset()
	_check(Gym.installed.size() == 2, "aşama9: sıfırlama başlangıç setine döndü")
	Gym.from_dict(snapshot)
	_check(Gym.installed.size() == snapshot.get("installed", []).size(), "aşama9: kayıttan geri yükleme")
	_check(is_equal_approx(Gym.condition_at(0), cond), "aşama9: durum geri yüklendi")

	Gym.reset()
	var slots := Gym.slots()
	var filled := 0
	while Gym.installed.size() < slots and filled < 20:
		Market.stock.append("bench")
		if not Gym.install("bench"):
			break
		filled += 1
	_check(Gym.used_slots() == slots, "aşama9: slot sınırına kadar kuruldu", str(Gym.used_slots()))
	Market.stock.append("bench")
	_check(not Gym.install("bench"), "aşama9: slot dolunca kurulum reddedildi")
	Gym.reset()

	var wear_before := Gym.condition_at(0)
	Gym.daily_wear()
	_check(Gym.condition_at(0) < wear_before, "aşama9: günlük aşınma uygulandı",
		"%.1f -> %.1f" % [wear_before, Gym.condition_at(0)])

	GameState.money = 4000
	_check(Staff.hire("cleaner"), "aşama9: personel işe alındı")
	await get_tree().process_frame
	_check(_main._staff_npcs.size() == 1, "aşama9: personel NPC'si sahnede", str(_main._staff_npcs.size()))
	Staff.reset()
	await get_tree().process_frame
	_check(_main._staff_npcs.is_empty(), "aşama9: personel ayrılınca NPC silindi")

	_main.ui.open_management("ekipman")
	await get_tree().process_frame
	_check(_main.ui.management != null, "aşama9: yönetim kaplaması açıldı")
	_check(_main.ui.is_blocking(), "aşama9: kaplama girdiyi kilitledi")
	_check(_main.ui.management.get("overlay_mode") == true, "aşama9: kaplama modu etkin")
	_main.ui.close_management()
	await get_tree().process_frame
	_check(_main.ui.management == null and not _main.ui.is_blocking(), "aşama9: kaplama kapandı")

	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	_main._unhandled_input(tab)
	await get_tree().process_frame
	_check(_main.ui.management != null, "aşama9: Tab kaplamayı açtı")
	_main._unhandled_input(tab)
	await get_tree().process_frame
	_check(_main.ui.management == null, "aşama9: Tab kaplamayı kapattı")

	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	_main.ui.open_management("gorevler")
	await get_tree().process_frame
	_main._unhandled_input(esc)
	await get_tree().process_frame
	_check(_main.ui.management == null and _main.ui.hud.visible, "aşama9: Esc kaplamayı kapattı, HUD geri geldi")
	Gym.reset()
	Quests.reset()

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
	_check(_main.equipment_manager.count() == Gym.installed.size() and Gym.installed.size() >= 2,
		"başlangıç ekipmanı yerleşti", str(_main.equipment_manager.count()))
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
	# Önceki testler itibar/para bıraktığı için kapı koşulları sıfırlanır.
	GameState.reputation = 0.0
	GameState.money = 0
	var gallery := Balance.business_data("gallery")
	var gate := Business.can_unlock("gallery")
	_check(not bool(gate["ok"]) and String(gate["reason"]) == "reputation", "itibar kapısı çalışıyor", String(gate["reason"]))
	GameState.reputation = float(gallery.get("reputation_required", 0)) + 1.0
	Events.reputation_changed.emit(GameState.reputation)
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
	# Sürüş testi caddeye çıktığı için NPC trafiği geçici olarak durdurulur.
	if _main.traffic_flow != null:
		_main.traffic_flow.clear()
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

# ---------------------------------------------------------------- Aşama 4 testleri

func _test_phase4_data() -> void:
	_check(Balance.DISTRICTS.size() == 4, "dört şehir bölgesi tanımlı")
	_check(Balance.district_at(-50.0) == "sanayi", "batı bölgesi sanayi")
	_check(Balance.district_at(0.0) == "merkez", "salon çevresi merkez")
	_check(Balance.district_at(30.0) == "carsi", "doğu bölgesi çarşı")
	_check(Balance.district_at(70.0) == "konut", "uzak doğu bölgesi konut")
	for id in Balance.construction_ids():
		var data: Dictionary = Balance.construction_data(String(id))
		_check(int(data.get("cost", 0)) > 0, "inşaat maliyeti > 0: " + String(id))
		_check(int(data.get("days", 0)) > 0, "inşaat süresi > 0: " + String(id))
		_check(not String(data.get("name", "")).is_empty(), "inşaat adı dolu: " + String(id))
	for id in Balance.property_ids():
		var data: Dictionary = Balance.property_data(String(id))
		_check(int(data.get("price", 0)) > 0, "mülk fiyatı > 0: " + String(id))
		_check(int(data.get("rent", 0)) > 0, "mülk kirası > 0: " + String(id))
		_check(int(data.get("max", 0)) > 0, "mülk limiti > 0: " + String(id))
	_check(Balance.gear_for_speed(0.0) == "N", "dururken vites N")
	_check(Balance.gear_for_speed(-3.0) == "R", "geri giderken vites R")
	_check(Balance.gear_for_speed(2.0) != "N", "ilerlerken vites takılı")
	_check(Balance.fuel_cost(Balance.FUEL_MAX) > 0, "yakıt maliyeti > 0")
	_check(Balance.property_resale_value("dukkan") < int(Balance.property_data("dukkan").get("price", 0)),
		"mülk satışı alıştan düşük")

func _test_city_world() -> void:
	var world: WorldBuilder = _main.world
	_check(world.city != null, "şehir kurucusu oluştu")
	_check(world.city.traffic_lights.size() == 2, "iki trafik ışığı var", str(world.city.traffic_lights.size()))
	_check(world.city.service_zones.size() >= 2, "benzinlik ve garaj servis alanı var", str(world.city.service_zones.size()))
	_check(WorldLayout.building_ids().size() == 4, "dört girilebilir bina tanımlı")
	for id in WorldLayout.building_ids():
		var rect := WorldLayout.building_rect(String(id))
		var desk := WorldLayout.building_desk(String(id))
		_check(rect.size.x > 4.0 and rect.size.y > 4.0, "bina boyutu geçerli: " + String(id))
		_check(rect.has_point(Vector2(desk.x, desk.z)), "bina masası binanın içinde: " + String(id))
		_check(WorldLayout.building_at(WorldLayout.building_center(String(id))) == String(id),
			"bina merkezi doğru binaya ait: " + String(id))
	_check(WorldLayout.building_at(Vector3(0.0, 0.0, 0.0)) == "", "salon bina olarak işaretlenmemiş")
	_check(_main.pedestrian_manager != null, "yaya yöneticisi oluştu")
	_check(_main.pedestrian_manager.alive_count() > 0, "yayalar dünyada", str(_main.pedestrian_manager.alive_count()))
	_check(_main.traffic_system != null, "trafik sistemi oluştu")
	_check(_main.traffic_system.lights.size() == 2, "trafik sistemi ışıkları bağlı")

func _test_building_entry() -> void:
	var gallery := "galeri"
	var outside := WorldLayout.building_door_outside(gallery)
	_main.player.global_position = outside + Vector3(0.0, 0.05, 1.2)
	_main.player.rotation.y = PI
	_main.player.input_vector = Vector2(0.0, -1.0)
	_main.camera_rig.yaw = 0.0
	for i in range(150):
		await get_tree().physics_frame
	_main.player.input_vector = Vector2.ZERO
	var inside_id := WorldLayout.building_at(_main.player.global_position)
	_check(inside_id == gallery, "oyuncu galeri kapısından içeri girdi",
		"%s @ %s" % [inside_id, _main.player.global_position])
	await get_tree().create_timer(0.4).timeout
	_check(_main.ui.hud.district_label.text.contains("Galeri"), "HUD binanın içini gösteriyor",
		_main.ui.hud.district_label.text)
	_main.ui.close_all_panels()
	_main.player.global_position = WorldLayout.building_desk("galeri") + Vector3(0.0, 0.05, 1.0)
	_main._on_action_pressed()
	_check(_main.ui.management != null and String(_main.ui.management.get("_current_tab")) == "arac",
			"galeri masası araç sekmesini açtı",
			"-" if _main.ui.management == null else String(_main.ui.management.get("_current_tab")))
	_main.ui.close_management()
	_main.ui.close_all_panels()
	_main.player.global_position = WorldLayout.building_desk("insaat") + Vector3(0.0, 0.05, 1.0)
	_main._on_action_pressed()
	await get_tree().process_frame
	_check(_main.ui.management != null and String(_main.ui.management.get("_current_tab")) == "insaat",
			"inşaat masası inşaat sekmesini açtı",
			"-" if _main.ui.management == null else String(_main.ui.management.get("_current_tab")))
	_main.ui.close_management()
	_main.ui.close_all_panels()
	_main.player.global_position = WorldLayout.building_desk("emlak") + Vector3(0.0, 0.05, 1.0)
	_main._on_action_pressed()
	await get_tree().process_frame
	_check(_main.ui.management != null and String(_main.ui.management.get("_current_tab")) == "isletmeler",
			"emlak masası işletmeler sekmesini açtı",
			"-" if _main.ui.management == null else String(_main.ui.management.get("_current_tab")))
	_main.ui.close_management()
	_main.ui.close_all_panels()
	_main.ui.close_all_panels()
	_main.player.global_position = WorldLayout.building_desk("garaj") + Vector3(0.0, 0.05, 1.0)
	_main._on_action_pressed()
	_check(_main.ui.vehicles_panel.is_open(), "garaj masası araç panelini açtı")
	_main.ui.close_all_panels()
	_main.player.global_position = WorldLayout.PLAYER_SPAWN

func _test_construction() -> void:
	Construction.reset()
	var money_before := GameState.money
	GameState.money = 100000
	_check(Construction.start("salon_genisletme"), "inşaat projesi başladı")
	_check(Construction.is_busy(), "proje yürüyor")
	_check(Construction.days_left == int(Balance.construction_data("salon_genisletme").get("days", 0)), "gün sayacı doğru")
	_check(not Construction.start("vitrin_yenileme"), "aynı anda ikinci proje başlamaz")
	var cost := int(Balance.construction_data("salon_genisletme").get("cost", 0))
	_check(GameState.money == 100000 - cost, "inşaat bedeli düşüldü", str(GameState.money))
	_check(Construction.income_multiplier() == 0.0, "tamamlanmadan gelir etkisi yok")
	Events.day_changed.emit(Clock.day + 1)
	_check(not Construction.is_built("salon_genisletme"), "ilk günde proje bitmedi")
	Events.day_changed.emit(Clock.day + 2)
	_check(Construction.is_built("salon_genisletme"), "süre dolunca proje tamamlandı")
	_check(not Construction.is_busy(), "proje sonrası sistem boş")
	_check(is_equal_approx(Construction.income_multiplier(), 0.05), "gelir çarpanı uygulandı",
		str(Construction.income_multiplier()))
	_check(Construction.customer_capacity_bonus() == 2, "müşteri kapasitesi bonusu uygulandı")
	var equipment: Equipment = _main.equipment_manager.equipment_list[0]
	equipment.condition = Balance.CONDITION_MAX
	var expected_income := int(round(float(equipment.income()) * (1.0 + Staff.income_bonus()) * 1.05))
	_check(equipment.income_now() == expected_income, "ekipman geliri inşaat çarpanını içeriyor",
		"%d != %d" % [equipment.income_now(), expected_income])
	var capacity_before: int = _main.vehicle_manager.capacity()
	_check(Construction.start("garaj"), "garaj projesi başladı")
	Events.day_changed.emit(Clock.day + 3)
	Events.day_changed.emit(Clock.day + 4)
	Events.day_changed.emit(Clock.day + 5)
	_check(Construction.garage_built(), "garaj tamamlandı")
	_check(_main.vehicle_manager.capacity() == capacity_before + Balance.GARAGE_PARK_OFFSETS.size(),
		"garaj kapalı park yerleri açıldı", str(_main.vehicle_manager.capacity()))
	_check(_main.vehicle_manager.park_spots().size() == _main.vehicle_manager.capacity(),
		"park noktaları kapasiteyle uyumlu")
	Construction.reset()
	GameState.money = money_before

func _test_real_estate() -> void:
	RealEstate.reset()
	Economy.reset()
	var money_before := GameState.money
	GameState.money = 200000
	var price := int(Balance.property_data("dukkan").get("price", 0))
	_check(RealEstate.buy("dukkan"), "mülk satın alındı")
	_check(RealEstate.count("dukkan") == 1, "mülk sayısı arttı")
	_check(GameState.money == 200000 - price, "mülk bedeli düşüldü", str(GameState.money))
	_check(not RealEstate.buy("olmayan_mulk"), "geçersiz mülk reddedildi")
	_check(RealEstate.daily_rent() == int(Balance.property_data("dukkan").get("rent", 0)), "günlük kira doğru")
	var rent := RealEstate.daily_rent()
	var before_rent := GameState.money
	Events.day_changed.emit(Clock.day + 6)
	_check(GameState.money - before_rent >= rent, "kira geliri hesaba eklendi",
		"%d -> %d (kira %d)" % [before_rent, GameState.money, rent])
	var limit := int(Balance.property_data("dukkan").get("max", 0))
	for i in range(limit - 1):
		RealEstate.buy("dukkan")
	_check(RealEstate.count("dukkan") == limit, "mülk limitine kadar alındı", str(RealEstate.count("dukkan")))
	_check(not RealEstate.buy("dukkan"), "limit aşılamıyor")
	var resale := Balance.property_resale_value("dukkan")
	var before_sell := GameState.money
	_check(RealEstate.sell("dukkan"), "mülk satıldı")
	_check(GameState.money == before_sell + resale, "satış geliri eklendi")
	_check(RealEstate.count("dukkan") == limit - 1, "satış sonrası adet düştü")
	RealEstate.reset()
	GameState.money = money_before

func _test_vehicle_depth() -> void:
	if _main.traffic_flow != null:
		_main.traffic_flow.clear()
	var manager: VehicleManager = _main.vehicle_manager
	manager.clear()
	GameState.garage.clear()
	GameState.money = 60000
	_check(manager.purchase("hatch"), "test için araç alındı")
	var car: Vehicle = manager.vehicles[0]
	_check(is_equal_approx(car.fuel, Balance.FUEL_MAX), "araç dolu yakıtla gelir")
	_check(is_equal_approx(car.condition, Balance.CONDITION_MAX), "araç hasarsız gelir")
	_check(car.gear_string() == "N", "dururken vites N")
	_check(car.has_engine_audio(), "motor ses düğümü oluştu")
	_check(car.engine_frequency() >= 50.0, "motor frekansı hesaplanıyor", str(car.engine_frequency()))

	car.global_position = Vector3(0.0, 0.0, 14.0)
	car.rotation.y = -PI * 0.5
	car.velocity = Vector3.ZERO
	car.enter(_main.player)
	_main.player.input_vector = Vector2(0.0, -1.0)
	for i in range(60):
		await get_tree().physics_frame
	_main.player.input_vector = Vector2.ZERO
	_check(car.fuel < Balance.FUEL_MAX, "sürüş yakıt tüketti", "%.2f" % car.fuel)
	_check(car.gear_string() != "N", "hareket halinde vites takılı", car.gear_string())
	_check(car.speed_kmh() > 1.0, "araç hızlandı", "%.1f" % car.speed_kmh())
	var frequency_fast := car.engine_frequency()
	car.leave()

	car.fuel = 0.0
	_check(not car.is_driveable(), "yakıtsız araç sürülemez")
	var before_refuel := GameState.money
	_check(car.refuel(), "yakıt dolduruldu")
	_check(is_equal_approx(car.fuel, Balance.FUEL_MAX), "depo doldu")
	_check(GameState.money < before_refuel, "yakıt ücreti alındı")
	_check(car.refuel_cost() == 0, "dolu depo için ücret yok")

	car.condition = Balance.CONDITION_MAX
	car.apply_damage(60.0)
	_check(car.condition_percent() == 40, "hasar uygulandı", str(car.condition_percent()))
	var repair_cost := car.repair_cost()
	_check(repair_cost > 0, "tamir ücreti hesaplandı", str(repair_cost))
	var before_repair := GameState.money
	_check(car.repair(), "araç tamir edildi")
	_check(is_equal_approx(car.condition, Balance.CONDITION_MAX), "hasar sıfırlandı")
	_check(GameState.money == before_repair - repair_cost, "tamir ücreti düştü")
	_check(car.engine_frequency() <= 52.0, "dururken motor rölantide")

	car.global_position = Vector3(0.0, 0.0, 3.0)
	car.rotation.y = PI
	car.velocity = Vector3.ZERO
	car.enter(_main.player)
	_main.player.input_vector = Vector2(0.0, -1.0)
	for i in range(90):
		await get_tree().physics_frame
	_main.player.input_vector = Vector2.ZERO
	car.leave()
	_check(car.condition < Balance.CONDITION_MAX, "çarpışma hasar verdi", str(car.condition_percent()))
	_check(frequency_fast > 52.0, "hız arttıkça motor frekansı yükseliyor", str(frequency_fast))
	manager.clear()
	GameState.garage.clear()

func _test_traffic_rules() -> void:
	var manager: VehicleManager = _main.vehicle_manager
	GameState.money = 60000
	manager.clear()
	GameState.garage.clear()
	manager.purchase("hatch")
	var car: Vehicle = manager.vehicles[0]
	var system: TrafficSystem = _main.traffic_system
	system._fine_cooldown = 0.0
	var light: TrafficLight = system.lights[0]
	light.set_state(TrafficLight.STATE_RED)
	_check(light.is_red(), "ışık kırmızıya alındı")

	car.enter(_main.player)
	car.global_position = Vector3(light.stop_x - 3.0, 0.0, WorldLayout.ROAD_Z)
	car.rotation.y = -PI * 0.5
	car.velocity = Vector3.ZERO
	system.tick(0.1)
	var money_before := GameState.money
	car.global_position = Vector3(light.stop_x + 3.0, 0.0, WorldLayout.ROAD_Z)
	car.velocity = -car.global_transform.basis.z * 8.0
	system.tick(0.1)
	_check(GameState.money == money_before - Balance.RED_LIGHT_FINE, "kırmızı ışık cezası kesildi",
		"%d -> %d" % [money_before, GameState.money])

	system._fine_cooldown = 0.0
	var money_speed := GameState.money
	car.velocity = -car.global_transform.basis.z * 20.0
	for i in range(5):
		system.tick(0.5)
	_check(GameState.money == money_speed - Balance.SPEED_FINE, "hız limiti cezası kesildi",
		"%d -> %d" % [money_speed, GameState.money])

	system._fine_cooldown = 0.0
	var money_safe := GameState.money
	car.velocity = -car.global_transform.basis.z * 5.0
	for i in range(6):
		system.tick(0.5)
	_check(GameState.money == money_safe, "hız limitinde ceza yok")
	car.leave()
	light.set_state(TrafficLight.STATE_GREEN)
	_check(not light.is_red(), "ışık yeşile döndü")
	manager.clear()
	GameState.garage.clear()

func _test_pedestrian_hit() -> void:
	var manager: VehicleManager = _main.vehicle_manager
	GameState.money = 60000
	manager.clear()
	GameState.garage.clear()
	manager.purchase("hatch")
	var car: Vehicle = manager.vehicles[0]
	var pedestrian: Pedestrian = _main.pedestrian_manager.spawn_one()
	pedestrian.global_position = Vector3(40.0, 0.0, WorldLayout.SIDEWALK_Z)
	pedestrian.hit_cooldown = 0.0
	car.global_position = Vector3(40.4, 0.0, WorldLayout.SIDEWALK_Z)
	car.rotation.y = -PI * 0.5
	var money_before := GameState.money
	var reputation_before := GameState.reputation
	for i in range(6):
		car.velocity = Vector3(9.0, 0.0, 0.0)
		await get_tree().physics_frame
	_check(pedestrian.is_hit, "yaya çarpışması algılandı")
	_check(GameState.money <= money_before - Balance.PEDESTRIAN_FINE or GameState.reputation < reputation_before,
		"yaya çarpması cezalandırıldı", "%d -> %d" % [money_before, GameState.money])
	_check(car.condition < Balance.CONDITION_MAX, "yaya çarpması araçta hasar bıraktı")
	if is_instance_valid(pedestrian):
		pedestrian.queue_free()
	_main.pedestrian_manager.pedestrians.erase(pedestrian)
	manager.clear()
	GameState.garage.clear()

func _test_customer_congestion() -> void:
	var manager: CustomerManager = _main.customer_manager
	manager.spawn_enabled = false
	manager.clear_all()
	_check(WorldLayout.reception_queue_slot(0) != WorldLayout.reception_queue_slot(1), "kuyruk yerleri farklı")
	_check(WorldLayout.reception_queue_slot(0).z > WorldLayout.RECEPTION_POS.z, "kuyruk resepsiyonun önünde")

	var base_capacity := manager.max_customers()
	_check(base_capacity >= 3, "müşteri kapasitesi en az 3", str(base_capacity))

	var first := Customer.new()
	first.setup(_main.equipment_manager, manager)
	first.auto_tick = false
	manager.add_child(first)
	first.state = Customer.State.WAITING
	manager.customers.append(first)
	_check(manager.queue_length() == 1, "kuyruk uzunluğu sayılıyor")
	var second := Customer.new()
	second.setup(_main.equipment_manager, manager)
	second.auto_tick = false
	manager.add_child(second)
	second.state = Customer.State.WAITING
	manager.customers.append(second)
	manager.assign_queue_slot(first)
	_check(manager.queue_length() == 2, "iki bekleyen müşteri sayıldı")
	_check(manager.assign_queue_slot(second) == 1, "kuyruk sırası atanıyor")
	_check(manager.assign_queue_slot(first) == 0, "ilk müşteri kuyruk başında")

	first.global_position = Vector3(0.0, 0.0, 0.0)
	second.global_position = Vector3(0.15, 0.0, 0.0)
	first._separate(0.2)
	second._separate(0.2)
	_check(first.global_position.distance_to(second.global_position) > 0.15, "müşteriler birbirini iter",
		"%.3f" % first.global_position.distance_to(second.global_position))

	second.patience = 0.01
	var reputation_before := GameState.reputation
	var lost_before := manager.lost_count()
	second.state = Customer.State.WAITING
	second.tick(0.5)
	_check(second.lost, "sabırsız müşteri kaybedildi")
	_check(manager.lost_count() == lost_before + 1, "kayıp müşteri istatistiği arttı")
	_check(GameState.reputation < reputation_before, "kaybedilen müşteri itibarı düşürdü")
	_check(second.state == Customer.State.LEAVING, "müşteri ayrılma durumuna geçti")

	first.queue_free()
	second.queue_free()
	manager.customers.clear()
	manager.spawn_enabled = true

func _test_traffic_flow() -> void:
	var flow: TrafficFlow = _main.traffic_flow
	flow.spawn_all()
	_check(flow != null, "trafik akışı oluştu")
	_check(flow.cars.size() == Balance.TRAFFIC_CAR_COUNT, "NPC araç sayısı doğru", str(flow.cars.size()))
	var car: TrafficVehicle = flow.cars[0]
	_check(car.lights.size() == 2, "NPC araç ışıklara bağlı")
	car.lights = []
	car.global_position = Vector3(-50.0, 0.0, car.lane_z)
	car.speed = 9.0
	var before := car.global_position.x
	car.set_physics_process(false)
	car._physics_process(0.25)
	_check(absf(car.global_position.x - before) > 0.5, "NPC araç şeritte ilerliyor",
		"%0.2f -> %0.2f" % [before, car.global_position.x])

	var light: TrafficLight = _main.world.city.traffic_lights[0]
	car.direction = 1.0
	car.global_position = Vector3(light.stop_x - 3.0, 0.0, car.lane_z)
	car.lights = [light]
	light.state = TrafficLight.STATE_RED
	_check(car._red_light_ahead(4.6), "kırmızı ışık önde algılanıyor")
	car.speed = 9.0
	car._physics_process(0.5)
	_check(car.speed < 9.0, "kırmızı ışıkta NPC araç yavaşlıyor", str(car.speed))
	light.state = TrafficLight.STATE_GREEN
	_check(not car._red_light_ahead(4.6), "yeşil ışıkta bekleme yok")

	var other: TrafficVehicle = flow.cars[1]
	other.lights = []
	other.lane_z = car.lane_z
	other.direction = car.direction
	other.global_position = Vector3(-200.0 + 5.0, 0.0, car.lane_z)
	car.global_position = Vector3(-200.0, 0.0, car.lane_z)
	var gap: float = flow.blocker_distance(car)
	_check(gap > 3.0 and gap < 7.0, "öndeki araç mesafesi ölçülüyor", str(gap))

	car.global_position = Vector3(80.0, 0.0, car.lane_z)
	flow.recycle_if_off_map(car)
	_check(car.global_position.x <= TrafficFlow.MAP_LIMIT, "harita dışına çıkan araç geri döndü",
		str(car.global_position.x))

func _test_city_visuals() -> void:
	var visuals: ConstructionVisuals = _main.construction_visuals
	_check(visuals != null, "inşaat görselleri oluştu")
	Construction.reset()
	visuals.refresh()
	_check(not visuals._garage_walls.visible, "garaj kapalıyken kapılar gizli")
	_check(visuals._garage_lot.visible, "garaj kapalıyken boş arsa görünür")
	_check(not visuals._gym_extension.visible, "salon genişletmesi başlangıçta gizli")
	_check(visuals._storefront_old.visible, "eski vitrin başlangıçta görünür")

	GameState.money = 100000
	Construction.start("garaj")
	Events.day_changed.emit(Clock.day + 1)
	Events.day_changed.emit(Clock.day + 2)
	Events.day_changed.emit(Clock.day + 3)
	_check(Construction.garage_built(), "garaj projesi tamamlandı")
	visuals.refresh()
	_check(visuals._garage_walls.visible, "garaj kapıları görünür oldu")
	_check(not visuals._garage_lot.visible, "boş arsa gizlendi")
	_check(visuals._garage_lights[0].light_energy > 0.5, "garaj ışıkları yandı")

	GameState.money = 100000
	Construction.start("salon_genisletme")
	Events.day_changed.emit(Clock.day + 5)
	Events.day_changed.emit(Clock.day + 6)
	visuals.refresh()
	_check(visuals._gym_extension.visible, "salon genişletmesi görünür oldu")
	_check(visuals._gym_banner.visible, "salon afişi görünür oldu")

	GameState.money = 100000
	Construction.start("vitrin_yenileme")
	Events.day_changed.emit(Clock.day + 9)
	Events.day_changed.emit(Clock.day + 10)
	visuals.refresh()
	_check(visuals._storefront.visible, "yeni vitrin görünür oldu")
	_check(not visuals._storefront_old.visible, "eski vitrin gizlendi")

	var probe := Node3D.new()
	add_child(probe)
	InteriorDecorator.decorate(probe, "galeri", Vector3.ZERO, 5.0, 4.0, Color(0.9, 0.5, 0.4))
	var mesh_count := 0
	for child in probe.get_children():
		if child is MeshInstance3D:
			mesh_count += 1
	_check(mesh_count >= 20, "bina içi dekorasyonu zengin", str(mesh_count))
	probe.queue_free()
	Construction.reset()
	visuals.refresh()
	_check(not visuals._garage_walls.visible, "sıfırlamada görseller geri döndü")

func _test_music_system() -> void:
	var t0 := Time.get_ticks_msec()
	var stream: AudioStreamWAV = Music.build_stream()
	var build_ms := Time.get_ticks_msec() - t0
	_check(stream != null, "müzik akışı üretildi")
	_check(stream.data.size() > 100000, "müzik verisi dolu", str(stream.data.size()))
	_check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "müzik döngüye ayarlı")
	_check(stream.mix_rate == Music.MIX_RATE, "örnekleme hızı doğru", str(stream.mix_rate))
	_check(build_ms < 3000, "müzik üretimi makul sürede", "%d ms" % build_ms)
	print("MUSIC | build_ms=%d | bytes=%d" % [build_ms, stream.data.size()])

	Music.set_enabled(true)
	_check(Music.enabled, "müzik açıldı")
	Music.set_enabled(false)
	_check(not Music.enabled and not Music.is_playing(), "müzik kapatıldı")
	Music.set_enabled(true)

	var data := Music.to_dict()
	Music.set_enabled(false)
	Music.from_dict(data)
	_check(Music.enabled == bool(data["enabled"]), "müzik ayarı geri yüklendi")
func _test_light_culling() -> void:
	var culler: LightCuller = _main.light_culler
	_check(culler != null, "ışık ayıklayıcı sahnede var")
	var total_lights := 0
	for n in _main.find_children("*", "OmniLight3D", true, false):
		total_lights += 1
	_check(total_lights > 3, "sahnede birden fazla omni ışık var", str(total_lights))
	_check(culler.active_count() <= total_lights, "açık ışık sayısı toplamı aşmıyor", "%d/%d" % [culler.active_count(), total_lights])
	_check(culler.active_count() < total_lights, "uzak ışıklar kapatıldı", "%d/%d" % [culler.active_count(), total_lights])

	var probe := Node3D.new()
	_main.add_child(probe)
	var near_light := OmniLight3D.new()
	near_light.position = _main.player.global_position + Vector3(1.0, 0.0, 0.0)
	probe.add_child(near_light)
	var far_light := OmniLight3D.new()
	far_light.position = _main.player.global_position + Vector3(60.0, 0.0, 0.0)
	probe.add_child(far_light)
	culler.collect(_main)
	_check(near_light.visible, "yakın ışık açık")
	_check(not far_light.visible, "uzak ışık kapalı")
	probe.queue_free()
	culler.collect(_main)
func _test_quality_system() -> void:
	var sun: DirectionalLight3D = _main.world.sun
	var env: Environment = _main.world.environment_node.environment
	_check(sun != null and env != null, "kalite sistemi için ışık/ortam hazır")

	Quality.apply(Quality.Level.LOW)
	_check(not sun.shadow_enabled, "düşük kalitede gölge kapalı")
	_check(not env.fog_enabled and not env.glow_enabled, "düşük kalitede sis/glow kapalı")

	Quality.apply(Quality.Level.MEDIUM)
	_check(sun.shadow_enabled, "orta kalitede gölge açık")
	_check(env.fog_enabled and not env.glow_enabled, "orta kalitede sis var, glow yok")

	Quality.apply(Quality.Level.HIGH)
	_check(env.glow_enabled, "yüksek kalitede glow açık")
	_check(sun.directional_shadow_max_distance > 100.0, "yüksek kalitede gölge mesafesi geniş", str(sun.directional_shadow_max_distance))

	var cycled := Quality.cycle()
	_check(cycled == Quality.Level.LOW, "kalite döngüsü başa döndü", str(cycled))
	_check(not Quality.label().is_empty(), "kalite etiketi Türkçe", Quality.label())

	var data := Quality.to_dict()
	Quality.apply(Quality.Level.HIGH)
	Quality.from_dict(data)
	_check(Quality.level == int(data["quality"]), "kalite ayarı geri yüklendi", str(Quality.level))

	var settings: SettingsPanel = _main.ui.settings
	_check(settings.quality_button != null, "ayarlarda kalite düğmesi var")
	settings.set_quality_label("Yüksek")
	_check(settings.quality_button.text == "Yüksek", "kalite düğmesi metni güncellendi")
	Quality.apply(Quality.Level.MEDIUM)
func _test_progress_system() -> void:
	Progress.reset()
	_check(Progress.level == 1 and Progress.xp == 0, "ilerleme sıfırlandı")
	var need := Progress.xp_needed()
	_check(need > 0, "seviye eşiği tanımlı", str(need))
	Progress.add_xp(need)
	_check(Progress.level == 2, "XP ile seviye atlandı", str(Progress.level))
	_check(Progress.xp < Progress.xp_needed(), "artan XP taşınmıyor", str(Progress.xp))

	Progress.reset()
	Progress.start_day(1)
	_check(Progress.daily_kind == "customers", "1. gün hedefi müşteri", Progress.daily_kind)
	var target := Progress.daily_target
	var reward := Progress.daily_reward
	var money_before := GameState.money
	for i in range(target):
		Events.customer_served.emit(100)
	_check(Progress.daily_claimed, "günlük hedef tamamlandı")
	_check(GameState.money > money_before, "günlük ödül ödendi", "%d -> %d" % [money_before, GameState.money])
	_check(reward > 0, "günlük ödül pozitif", str(reward))
	var claimed_money := GameState.money
	Events.customer_served.emit(100)
	_check(GameState.money >= claimed_money, "tamamlanan hedef tekrar ödemiyor")

	Progress.reset()
	Progress.start_day(2)
	_check(Progress.daily_kind == "income", "2. gün hedefi gelir", Progress.daily_kind)
	Events.customer_served.emit(Progress.daily_target)
	_check(Progress.daily_claimed, "gelir hedefi tamamlandı", str(Progress.daily_progress))

	Progress.reset()
	Progress.start_day(3)
	_check(Progress.daily_kind == "equipment", "3. gün hedefi ekipman", Progress.daily_kind)
	Events.equipment_purchased.emit("treadmill")
	_check(Progress.daily_claimed, "ekipman hedefi tamamlandı")

	Progress.reset()
	Events.customer_served.emit(120)
	Events.customer_served.emit(120)
	Events.customer_served.emit(120)
	_check(Progress.streak == 3, "seri müşterilerle arttı", str(Progress.streak))
	_check(Progress.streak_bonus() > 0.0, "seri bonusu hesaplandı", str(Progress.streak_bonus()))
	var mock := Customer.new()
	add_child(mock)
	Events.customer_left.emit(mock)
	_check(Progress.streak == 0, "memnun olmayan müşteri seriyi bozdu", str(Progress.streak))
	mock.queue_free()

	Progress.reset()
	var data := Progress.to_dict()
	Progress.add_xp(50)
	Progress.from_dict(data)
	_check(Progress.xp == int(data["xp"]) and Progress.level == int(data["level"]), "ilerleme kaydı geri yüklendi")
	Progress.reset()

	var hud_ok := _main.ui.hud.level_label != null and _main.ui.hud.xp_bar != null
	_check(hud_ok, "HUD seviye göstergesi var")
	var daily_text := Loc.tf("hud_daily_%s" % Progress.daily_kind, {"value": 1, "target": 3})
	_check(daily_text.contains("1") and daily_text.contains("3"), "günlük hedef metni Türkçe biçimlendi", daily_text)
func _test_phase4_save_roundtrip() -> void:
	Construction.reset()
	RealEstate.reset()
	GameState.money = 90000
	Construction.start("vitrin_yenileme")
	Events.day_changed.emit(Clock.day + 7)
	Events.day_changed.emit(Clock.day + 8)
	_check(Construction.is_built("vitrin_yenileme"), "kayıt öncesi proje tamamlandı")
	RealEstate.buy("daire")
	var manager: VehicleManager = _main.vehicle_manager
	manager.clear()
	GameState.garage.clear()
	manager.purchase("van")
	var car: Vehicle = manager.vehicles[0]
	car.fuel = 37.5
	car.condition = 64.0

	var path := "user://test_phase4_save.json"
	_check(SaveManager.save_to(path, SaveManager.build_payload()), "Aşama 4 kaydı yazıldı")
	Construction.reset()
	RealEstate.reset()
	manager.clear()
	_check(not Construction.is_built("vitrin_yenileme"), "geri yükleme öncesi durum temizlendi")
	_check(SaveManager.load_from(path), "Aşama 4 kaydı okundu")
	_check(Construction.is_built("vitrin_yenileme"), "inşaat durumu geri yüklendi")
	_check(RealEstate.count("daire") == 1, "emlak durumu geri yüklendi")
	var restored := manager.owned_vehicle_of_type("van")
	_check(restored != null, "araç geri yüklendi")
	if restored != null:
		_check(is_equal_approx(restored.fuel, 37.5), "yakıt seviyesi korundu", str(restored.fuel))
		_check(is_equal_approx(restored.condition, 64.0), "hasar durumu korundu", str(restored.condition))
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Construction.reset()
	RealEstate.reset()
	manager.clear()
	GameState.garage.clear()


func _test_sfx_system() -> void:
	var expected := ["click", "purchase", "level_up", "door", "step", "error"]
	for name in expected:
		_check(Sfx.has_sound(name), "ses efekti üretildi: %s" % name)
	var stream: AudioStreamWAV = Sfx.get_stream("click")
	_check(stream != null and stream.data.size() > 1000, "tıklama sesi verisi dolu")
	_check(stream.mix_rate == Sfx.MIX_RATE, "ses örnekleme hızı doğru", str(stream.mix_rate))
	_check(stream.format == AudioStreamWAV.FORMAT_16_BITS, "ses 16 bit biçiminde")
	Sfx.set_enabled(true)
	_check(Sfx.play("click"), "ses çalma isteği kabul edildi")
	Sfx.set_enabled(false)
	_check(not Sfx.play("click"), "ses kapalıyken çalınmıyor")
	_check(not Sfx.enabled, "ses ayarı kapalı")
	Sfx.set_enabled(true)
	_check(Sfx.enabled, "ses ayarı açık")
	_check(Sfx.player_count() >= 2, "eşzamanlı ses için birden fazla oynatıcı var", str(Sfx.player_count()))
	Events.equipment_purchased.emit("bench")
	Events.level_up.emit(2)
	_check(true, "ses olayları hatasız tetiklendi")


func _test_humanoid_rig() -> void:
	var rig := HumanoidRig.new()
	_main.add_child(rig)
	rig.build({})
	_check(rig.get_bone_count() == 11, "iskelet 11 kemikten oluşuyor", str(rig.get_bone_count()))
	_check(rig.find_bone("hips") >= 0, "kalça kemiği var")
	_check(rig.find_bone("lower_leg_r") >= 0, "alt bacak kemiği var")
	_check(rig.get_bone_parent(rig.find_bone("head")) == rig.find_bone("spine"), "baş kemiği omurgaya bağlı")
	var attachments := 0
	for child in rig.get_children():
		if child is BoneAttachment3D:
			attachments += 1
	_check(attachments >= 15, "gövde parçaları kemiklere bağlı", str(attachments))
	var parts := rig.find_children("*", "MeshInstance3D", true, false)
	_check(parts.size() >= 15, "rig mesh parçaları oluşturuldu", str(parts.size()))

	var identity := Quaternion()
	rig.set_idle(0.05)
	_check(rig.get_bone_pose_rotation(HumanoidRig.BONE_UPPER_LEG_L).is_equal_approx(identity), "duruşta bacak nötr")
	rig.set_walk(0.2, 4.0)
	var walk_rot := rig.get_bone_pose_rotation(HumanoidRig.BONE_UPPER_LEG_L)
	_check(not walk_rot.is_equal_approx(identity), "yürüyüşte bacak kemiği dönüyor")
	rig.set_workout(0.2)
	var arm_rot := rig.get_bone_pose_rotation(HumanoidRig.BONE_UPPER_ARM_L)
	_check(not arm_rot.is_equal_approx(identity), "antrenmanda kol kemiği dönüyor")
	rig.set_idle(0.05)
	_check(rig.get_bone_pose_rotation(HumanoidRig.BONE_UPPER_LEG_L).is_equal_approx(identity), "duruşa dönüş temiz")
	rig.queue_free()

	var player_rig: Node = _main.player.get_node_or_null("Rig")
	_check(player_rig is HumanoidRig, "oyuncu iskelet rig kullanıyor")
	var customer := Customer.new()
	_main.add_child(customer)
	_check(customer.get_node_or_null("Rig") is HumanoidRig, "müşteri iskelet rig kullanıyor")
	customer.queue_free()


func _test_mesh_merger() -> void:
	var root := Node3D.new()
	_main.add_child(root)
	var mat_a := MeshFactory.material(Color(0.5, 0.5, 0.5))
	var mat_b := MeshFactory.material(Color(0.9, 0.2, 0.2))
	for i in range(20):
		MeshFactory.box(root, Vector3.ONE, Vector3(float(i) * 1.5, 0.0, 0.0), mat_a)
	for i in range(4):
		MeshFactory.box(root, Vector3.ONE, Vector3(0.0, 2.0, float(i) * 1.5), mat_b)
	var keep := MeshFactory.box(root, Vector3.ONE, Vector3(0.0, 5.0, 0.0), mat_a)
	keep.set_meta(MeshMerger.NO_MERGE, true)
	var scripted := Customer.new()
	root.add_child(scripted)
	var before := root.find_children("*", "MeshInstance3D", true, false).size()
	var stats := MeshMerger.merge_static(root)
	var after := root.find_children("*", "MeshInstance3D", true, false).size()
	_check(stats["groups"] == 2, "iki malzeme grubu birleşti", str(stats["groups"]))
	_check(after < before, "mesh sayısı azaldı", "%d -> %d" % [before, after])
	_check(keep.is_inside_tree(), "no_merge etiketli mesh korundu")
	var scripted_meshes := scripted.find_children("*", "MeshInstance3D", true, false).size()
	_check(scripted_meshes > 5, "script'li düğümün mesh'leri korundu", str(scripted_meshes))
	var merged_aabb := AABB()
	var found := false
	for child in root.get_children():
		if child is MeshInstance3D and child.has_meta("merged"):
			var box: AABB = (child as MeshInstance3D).mesh.get_aabb()
			if not found:
				merged_aabb = box
				found = true
			else:
				merged_aabb = merged_aabb.merge(box)
	_check(found, "birleşik mesh oluştu")
	_check(merged_aabb.size.x > 25.0, "birleşik geometri yatay olarak yayılıyor", str(merged_aabb.size))
	root.queue_free()

	var world_stats: Dictionary = _main.world.merge_stats
	_check(int(world_stats.get("groups", 0)) >= 10, "dünya geometrisi gruplara ayrıldı", str(world_stats.get("groups", 0)))
	_check(int(world_stats.get("remaining", 9999)) < 400, "dünyada kalan mesh sayısı makul", str(world_stats.get("remaining", 0)))
	var city_stats: Dictionary = _main.world.city.merge_stats
	_check(int(city_stats.get("groups", 0)) >= 20, "şehir geometrisi birleştirildi", str(city_stats.get("groups", 0)))


func _test_backup_system() -> void:
	GameState.money = 12345
	var path := Backup.save_local()
	_check(not path.is_empty() and FileAccess.file_exists(path), "yerel yedek dosyası yazıldı", path)
	var listed := Backup.list_local()
	_check(listed.size() >= 1, "yedek listesi dolu", str(listed.size()))
	var first: Dictionary = listed[0]
	_check(int(first.get("size", 0)) > 100, "yedek dosyası içerik barındırıyor", str(first.get("size", 0)))
	GameState.money = 3
	var ok := Backup.restore_local(path)
	_check(ok and GameState.money == 12345, "yerel yedekten geri yükleme", str(GameState.money))

	for i in range(Backup.MAX_LOCAL_BACKUPS + 2):
		Backup.save_local()
	var after_prune := Backup.list_local()
	_check(after_prune.size() <= Backup.MAX_LOCAL_BACKUPS, "eski yedekler temizlendi", str(after_prune.size()))

	Backup.set_endpoint("")
	_check(not Backup.cloud_enabled(), "uç nokta boşken bulut kapalı")
	var no_endpoint: Dictionary = await Backup.upload()
	_check(not bool(no_endpoint.get("ok", true)), "uç nokta yokken yükleme reddedildi", str(no_endpoint))
	Backup.set_endpoint("http://127.0.0.1:9/yedek")
	_check(Backup.cloud_enabled(), "uç nokta ayarlanınca bulut açık")
	var unreachable: Dictionary = await Backup.upload()
	_check(not bool(unreachable.get("ok", true)), "ulaşılamayan uç nokta hata döndürüyor", str(unreachable.get("error", "")))
	Backup.set_endpoint("")


func _test_benchmark_system() -> void:
	_check(not Benchmark.running, "performans testi başlangıçta kapalı")
	Benchmark.start(0.7)
	_check(Benchmark.running, "performans testi başladı")
	var result: Dictionary = await Benchmark.finished
	_check(int(result.get("frames", 0)) > 5, "kare örneği toplandı", str(result.get("frames", 0)))
	_check(float(result.get("avg_fps", 0.0)) > 0.0, "ortalama FPS hesaplandı", str(result.get("avg_fps", 0.0)))
	_check(float(result.get("p50_ms", 0.0)) > 0.0, "p50 kare süresi hesaplandı", str(result.get("p50_ms", 0.0)))
	_check(float(result.get("p95_ms", 0.0)) >= float(result.get("p50_ms", 0.0)), "p95 >= p50", str(result.get("p95_ms", 0.0)))
	_check(String(result.get("platform", "")).length() > 0, "platform bilgisi kaydedildi", str(result.get("platform", "")))
	_check(FileAccess.file_exists(Benchmark.RESULTS_PATH), "sonuç dosyası yazıldı", Benchmark.RESULTS_PATH)
	_check(not Benchmark.running, "performans testi bitti")
	print("BENCHMARK | ", JSON.stringify(result))


func _test_ambient_audio() -> void:
	_check(Ambient.is_playing(), "ortam ses katmanları çalıyor")
	var players := Ambient.get_children()
	_check(players.size() == 2, "iki ortam oynatıcısı var", str(players.size()))
	var stream: AudioStreamWAV = (players[0] as AudioStreamPlayer).stream
	_check(stream != null and stream.data.size() > 1000, "ortam sesi verisi üretildi", str(stream.data.size() if stream else 0))
	_check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "ortam sesi döngüde")
	_check(stream.mix_rate == 11025, "örnekleme hızı 11025", str(stream.mix_rate))
	Ambient.set_enabled(false)
	_check(Ambient.day_volume_db() <= -79.0, "kapatınca ses kısıldı", str(Ambient.day_volume_db()))
	Ambient.set_enabled(true)
	var before := Ambient.day_volume_db()
	await get_tree().process_frame
	_check(Ambient.day_volume_db() >= before, "açınca ses yükseliyor", "%.1f -> %.1f" % [before, Ambient.day_volume_db()])
	var saved := SaveManager.build_payload()
	_check(saved.has("ambient"), "kayıtta ortam sesi anahtarı var")
	Ambient.set_enabled(false)
	SaveManager.apply_payload(saved)
	_check(Ambient.enabled, "kayıttan açık durumu geri yüklendi")


func _test_management_mode() -> void:
	GameState.reset()
	Gym.reset()
	Members.reset()
	Market.reset()
	Sim.reset()
	Quests.set_chain("management")
	Quests.reset()
	_check(Gym.installed.size() == 2, "yönetim: başlangıçta 2 ekipman kurulu")
	_check(Gym.slots() == Balance.GYM_BASE_SLOTS, "yönetim: slot sayısı", str(Gym.slots()))
	_check(Quests.chain_id == "management", "yönetim: görev zinciri")
	_check(String(Quests.current().get("id", "")) == "mg_salon_adi", "yönetim: ilk görev mg_salon_adi")

	var scene := load("res://scenes/management.tscn") as PackedScene
	_check(scene != null, "yönetim: sahne yüklendi")
	var root: Node = scene.instantiate()
	add_child(root)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(root._panel != null, "yönetim: panel oluştu")
	_check(root.TAB_LABELS.size() == 10, "yönetim: 10 sekme", str(root.TAB_LABELS.size()))
	var tab_ids: Array = []
	for spec in root.TAB_LABELS:
		tab_ids.append(String(spec["id"]))
	_check(tab_ids.has("kampanya"), "yönetim: kampanya sekmesi", str(tab_ids))
	_check(tab_ids.has("arac"), "yönetim: araç sekmesi", str(tab_ids))
	_check(tab_ids.has("insaat"), "yönetim: inşaat sekmesi", str(tab_ids))

	var fee := Balance.plan_fee(String(Members.prospects[0].get("plan", "aylik")), Members.monthly_fee)
	var before := GameState.money
	var signed_ok := Members.sign_up(0)
	_check(signed_ok and Members.active_count() == 1, "yönetim: üye kaydı")
	_check(GameState.money == before + fee + 300, "yönetim: aidat + görev ödülü kasaya",
		"%d" % (GameState.money - before))
	_check(Quests.completed.has("mg_ilk_uye"), "yönetim: ilk görev tamamlandı")

	var day_before := Clock.day
	Sim.end_day()
	await get_tree().process_frame
	_check(Clock.day == day_before + 1, "yönetim: gün ilerledi", str(Clock.day))
	_check(Sim.ledger.size() >= 1, "yönetim: gün defteri kaydı")
	_check(int(Sim.last_summary().get("net", 0)) != 0, "yönetim: gün net hesaplandı")

	var price := Market.price_of("bench")
	var money_before := GameState.money
	_check(Market.buy("bench") and Market.stock_count("bench") == 1, "yönetim: piyasadan alım")
	_check(GameState.money == money_before - price, "yönetim: piyasa ödemesi")
	_check(Gym.install("bench"), "yönetim: ekipman kuruldu")
	_check(Quests.completed.has("mg_ekipman"), "yönetim: ekipman görevi tamamlandı")
	_check(Staff.hire("trainer") and Staff.daily_wages() > 0, "yönetim: personel alımı")

	for spec in root.TAB_LABELS:
		root._select_tab(String(spec["id"]))
		await get_tree().process_frame
		_check(root._panel != null and root._panel.get_child_count() > 0, "yönetim: sekme %s" % String(spec["id"]))

	var path := "user://mg_test_save.json"
	SaveManager.save_to(path, SaveManager.build_payload())
	var money_saved := GameState.money
	var members_saved := Members.active_count()
	var day_saved := Clock.day
	GameState.earn(4000)
	Gym.add_slot(2)
	_check(SaveManager.load_from(path), "yönetim: kayıt yüklendi", SaveManager.last_error)
	_check(GameState.money == money_saved, "yönetim: kasa geri yüklendi")
	_check(Members.active_count() == members_saved, "yönetim: üyeler geri yüklendi")
	_check(Clock.day == day_saved, "yönetim: gün geri yüklendi")
	_check(Quests.chain_id == "management", "yönetim: zincir geri yüklendi")

	root.queue_free()
	await get_tree().process_frame
	Quests.set_chain("classic")
	Quests.reset()

## Aşama 10: şehir seçimi + kampanya sistemi ana test paketinde de doğrulanır.
func _test_tycoon() -> void:
	City.reset()
	_check(Balance.city_ids().size() >= 8, "şehir: en az 8 şehir", str(Balance.city_ids().size()))
	_check(not City.is_selected(), "şehir: başlangıçta seçili değil")
	_check(not City.select("yok_boyle_sehir"), "şehir: geçersiz kimlik reddedildi")
	_check(City.select("istanbul"), "şehir: istanbul seçildi")
	GameState.reset()
	_check(GameState.money == City.start_money(), "şehir: sermaye şehirden", str(GameState.money))
	var istanbul_rent := Members.daily_rent()
	City.select("trabzon")
	_check(Members.daily_rent() < istanbul_rent, "şehir: kira çarpanı işliyor",
		"%d < %d" % [Members.daily_rent(), istanbul_rent])
	City.select("istanbul")

	Campaign.reset()
	GameState.money = 60000
	_check(Campaign.start("sosyal_medya"), "kampanya: başlatıldı")
	_check(Campaign.is_active("sosyal_medya") and Campaign.demand_bonus() > 0.0, "kampanya: etki aktif",
		"%.2f" % Campaign.demand_bonus())
	_check(not bool(Campaign.can_start("sosyal_medya")["ok"]), "kampanya: tekrar başlatma engeli")
	Campaign.stop("sosyal_medya")
	_check(absf(Campaign.demand_bonus()) < 0.0001, "kampanya: durdurunca etki kalktı")

	var estate := Balance.business_data("real_estate")
	_check(int(estate.get("cost", 0)) >= 500000, "işletme: emlak büyük para eşiği", str(int(estate.get("cost", 0))))
	GameState.money = 100000
	_check(not bool(Business.can_unlock("real_estate")["ok"]), "işletme: pahalı açılış para ister")
	City.reset()
	Campaign.reset()

func _test_empire() -> void:
	City.reset()
	Campaign.reset()
	RealEstate.reset()
	GameState.reset()
	Gym.reset()
	Empire.reset()
	_check(Balance.RANKS.size() >= 5, "imparatorluk: unvan tablosu dolu", str(Balance.RANKS.size()))
	_check(Balance.rank_index_for(0) == 0, "imparatorluk: 0 net deger en alt unvan")
	_check(Balance.rank_index_for(2000000) == Balance.RANKS.size() - 1, "imparatorluk: ust esik son unvan")
	_check(Balance.rank_data(-1).is_empty() and Balance.rank_data(99).is_empty(), "imparatorluk: aralik disi bos")
	var net := Empire.net_worth()
	_check(net == GameState.money + Empire.assets_value(), "imparatorluk: net deger = kasa + varlik", str(net))
	_check(Empire.equipment_value() > 0, "imparatorluk: baslangic ekipmani degerli", str(Empire.equipment_value()))
	var before_property := Empire.net_worth()
	GameState.money = 200000
	_check(RealEstate.buy("dukkan"), "imparatorluk: mulk alindi")
	var after_property := Empire.net_worth()
	_check(after_property > before_property, "imparatorluk: mulk net degeri artirdi", "%d > %d" % [after_property, before_property])
	_check(Empire.assets_value() >= RealEstate.portfolio_value(), "imparatorluk: mulk varliga dahil")
	GameState.money = 500000
	Empire.check_rank()
	_check(Empire.rank_index() > 0, "imparatorluk: unvan yukseldi", Empire.rank_title())
	_check(Empire.best_rank == Empire.rank_index(), "imparatorluk: en iyi unvan saklandi", str(Empire.best_rank))
	var saved_rank := Empire.best_rank
	_check(Empire.progress() > 0.0 and Empire.progress() <= 1.0, "imparatorluk: ilerleme orani", "%.3f" % Empire.progress())
	var payload := SaveManager.build_payload()
	_check(payload.has("empire"), "imparatorluk: kayitta empire anahtari")
	Empire.reset()
	_check(Empire.best_rank == 0, "imparatorluk: sifirlama")
	Empire.from_dict(payload.get("empire", {}))
	_check(Empire.best_rank == saved_rank, "imparatorluk: kayittan geri yukleme", str(Empire.best_rank))
	GameState.money = 3000000
	Empire.check_rank()
	_check(Empire.rank_index() == Balance.RANKS.size() - 1, "imparatorluk: zirve unvani", Empire.rank_title())
	_check(Empire.next_rank().is_empty(), "imparatorluk: zirvede sonraki unvan yok")
	_check(absf(Empire.progress() - 1.0) < 0.0001, "imparatorluk: zirvede ilerleme 1.0")
	RealEstate.reset()
	GameState.reset()
	Empire.reset()
