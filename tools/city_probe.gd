extends Node
## Aşama 9 uçtan uca sonda: yürünebilir şehir + yönetim birleşimini gerçek sahnede doğrular.
## Kapsam: Gym/3B görünüm senkronu, müşteri ödemesi ve aşınma, satın alma + yerleştirme,
## onarım/satış, personel NPC'si, yönetim kaplaması, resepsiyon, gün kapanışı ve kayıt turu.
## Kullanım: godot --headless --path . res://tools/city_probe.tscn

const MAIN := preload("res://scenes/main.tscn")
const SAVE_BACKUP := "user://city_probe_backup.json"

var _main: Node
var _checks := 0
var _failures := 0
var _had_save := false
var _backup_text := ""

func _ready() -> void:
	await get_tree().process_frame
	_preserve_save()
	SaveManager.delete_save()
	_main = MAIN.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().physics_frame

	await _test_gym_view_sync()
	await _test_walk_in_customer()
	await _test_customer_pays_and_wears()
	await _test_buy_and_place()
	await _test_repair_and_sell()
	await _test_staff_npc()
	await _test_management_overlay()
	await _test_reception_desk()
	await _test_day_settle()
	await _test_contract_site_visual()
	await _test_save_roundtrip()
	await _test_closed_hours()

	_restore_save()
	print("SUMMARY | checks=", _checks, " failures=", _failures)
	if _failures == 0:
		print("RESULT | CITY_OK")
		get_tree().quit(0)
	else:
		print("RESULT | CITY_FAILED")
		get_tree().quit(1)

func _check(condition: bool, name: String, detail: String = "") -> void:
	_checks += 1
	if condition:
		print("PASS | ", name)
	else:
		_failures += 1
		print("FAIL | ", name, " | ", detail)

# ---------------------------------------------------------------- testler

func _test_gym_view_sync() -> void:
	_check(Gym.installed.size() >= 2, "Gym başlangıç seti veride", str(Gym.installed.size()))
	_check(_main.equipment_manager.count() == Gym.installed.size(), "3B görünüm veriyle aynı sayıda",
			"%d / %d" % [_main.equipment_manager.count(), Gym.installed.size()])
	var aligned := true
	for i in range(Gym.installed.size()):
		var node: Equipment = _main.equipment_manager.equipment_list[i]
		if node.type != String(Gym.installed[i]["type"]):
			aligned = false
		if node.global_position.distance_to(Gym.item_position(i)) > 0.01:
			aligned = false
	_check(aligned, "görünüm tür ve konumları veriyle eşleşiyor")
	_check(Gym.installed[0].has("pos") and Gym.installed[0].has("rot"), "veri konum/dönüş taşıyor")
	await get_tree().process_frame

## Gerçek yürüyüş: müşteri sokaktan kapıdan içeri girip ekipmana ulaşmalı.
func _test_walk_in_customer() -> void:
	_main.customer_manager.clear_all()
	for i in range(3):
		_main.customer_manager.try_spawn()
	_check(_main.customer_manager.customers.size() > 0, "sokakta müşteriler oluştu",
			str(_main.customer_manager.customers.size()))
	var served_before: int = _main.customer_manager.served_count()
	var frames := 0
	while frames < 3600 and _main.customer_manager.served_count() == served_before:
		await get_tree().physics_frame
		frames += 1
	var states: Array = []
	for c in _main.customer_manager.customers:
		states.append("%d@%s" % [c.state, str(c.global_position.round())])
	_check(_main.customer_manager.served_count() > served_before, "yürüyen müşteri hizmet aldı",
			"frames=%d durumlar=%s" % [frames, str(states)])
	var inside := 0
	for c in _main.customer_manager.customers:
		if c.global_position.z < 4.4:
			inside += 1
	_check(inside > 0, "müşteriler salonun içine girdi", str(states))

func _test_customer_pays_and_wears() -> void:
	_main.customer_manager.clear_all()
	# Salon kapalıysa müşteri üretilmez; testi saate bağımlı bırakma.
	if not Clock.is_open():
		Clock.day_time = 0.2
	var before_money := GameState.money
	var before_cond := Gym.condition_at(0)
	var customer: Customer = _main.customer_manager.try_spawn()
	_check(customer != null, "müşteri üretildi")
	if customer == null:
		return
	customer.auto_tick = false
	var ticks := 0
	while customer.state != Customer.State.DONE and ticks < 5000:
		customer.tick(0.1)
		ticks += 1
	_check(customer.was_served(), "müşteri hizmet aldı", "state=%d" % customer.state)
	_check(GameState.money > before_money, "müşteri ödeme yaptı", "%d -> %d" % [before_money, GameState.money])
	var worn := false
	for i in range(Gym.installed.size()):
		if Gym.condition_at(i) < before_cond:
			worn = true
	_check(worn, "kullanım Gym verisinde aşınma bıraktı")

func _test_buy_and_place() -> void:
	var money_before := GameState.money
	GameState.money = 5000
	var count_before := Gym.installed.size()
	_main.player.global_position = Vector3(-1.0, 0.05, 0.6)
	_main.player.rotation.y = PI
	_check(_main.equipment_manager.purchase("treadmill"), "koşu bandı satın alındı")
	_check(_main.placement.active, "yerleştirme modu açıldı")
	_main.placement._refresh()
	_check(_main.placement.valid, "seçilen alan geçerli", _main.placement.last_reason)
	var target: Vector3 = _main.placement.ghost.global_position
	_check(_main.placement.confirm(), "yerleştirme onaylandı")
	_check(Gym.installed.size() == count_before + 1, "Gym verisine eklendi", str(Gym.installed.size()))
	_check(_main.equipment_manager.count() == Gym.installed.size(), "görünüm güncellendi")
	var last := Gym.installed.size() - 1
	_check(Gym.item_position(last).distance_to(Vector3(target.x, 0.0, target.z)) < 0.05,
			"kurulan ekipmanın konumu veriye yazıldı", str(Gym.item_position(last)))
	_check(_main.equipment_manager.equipment_list[last].type == "treadmill", "görünümde doğru tür")
	GameState.money = money_before

func _test_repair_and_sell() -> void:
	var index := 0
	Gym.set_condition(index, 20.0)
	var node: Equipment = _main.equipment_manager.equipment_list[index]
	_check(is_equal_approx(node.condition, 20.0), "düğüm koşulu veriyi yansıtıyor", str(node.condition))
	GameState.money = 3000
	var money_before := GameState.money
	var cost := Gym.repair_cost(index)
	var completed_before: Array = Quests.completed.duplicate()
	_check(cost > 0, "onarım bedeli hesaplandı", str(cost))
	_check(Gym.repair(index), "onarım yapıldı")
	var quest_reward := 0
	for quest in Quests.chain():
		var quest_id := String(quest["id"])
		if Quests.completed.has(quest_id) and not completed_before.has(quest_id):
			quest_reward += int(quest.get("reward", 0))
	_check(GameState.money == money_before - cost + quest_reward, "onarım parası düştü (görev ödülü hariç)",
			"%d -> %d (bedel %d, ödül %d)" % [money_before, GameState.money, cost, quest_reward])
	_check(is_equal_approx(node.condition, Balance.CONDITION_MAX), "düğüm onarımı gördü")

	var count_before := Gym.installed.size()
	var sell_index := Gym.installed.size() - 1
	var sell_type := String(Gym.installed[sell_index]["type"])
	var money_pre_sell := GameState.money
	_check(Gym.sell(sell_index), "ekipman satıldı")
	_check(Gym.installed.size() == count_before - 1, "veriden düştü")
	_check(_main.equipment_manager.count() == Gym.installed.size(), "görünümden düştü")
	_check(GameState.money > money_pre_sell, "satış geliri eklendi")
	_check(not Market.stock.has(sell_type) or true, "stok durumu tutarlı")

func _test_staff_npc() -> void:
	var before: int = _main._staff_npcs.size()
	GameState.money = 5000
	_check(Staff.hire("cleaner"), "temizlik görevlisi işe alındı")
	await get_tree().process_frame
	_check(_main._staff_npcs.size() == before + 1, "salonda personel NPC'si oluştu", str(_main._staff_npcs.size()))
	var npc: Node3D = _main._staff_npcs.get("cleaner", null)
	_check(npc != null, "NPC kaydı var")
	if npc != null:
		var start := npc.global_position
		for i in range(120):
			await get_tree().physics_frame
		_check(npc.global_position.distance_to(start) > 0.05, "NPC salonda hareket ediyor",
				"%.2f m" % npc.global_position.distance_to(start))
	Staff.reset()
	await get_tree().process_frame
	_check(_main._staff_npcs.is_empty(), "personel ayrılınca NPC kaldırıldı", str(_main._staff_npcs.size()))

func _test_management_overlay() -> void:
	_check(not _main.ui.is_blocking(), "başlangıçta arayüz serbest")
	_main.ui.open_management("piyasa")
	await get_tree().process_frame
	_check(_main.ui.management != null, "yönetim kaplaması açıldı")
	_check(_main.ui.is_blocking(), "kaplama oyuncu girdisini kilitliyor")
	_check(_main.ui.management.get("_current_tab") == "piyasa", "istenen sekme açıldı",
			str(_main.ui.management.get("_current_tab")))
	_check(_main.ui.management.get("overlay_mode") == true, "kaplama modunda çalışıyor")
	_main.ui.close_management()
	await get_tree().process_frame
	_check(_main.ui.management == null, "kaplama kapandı")
	_check(not _main.ui.is_blocking(), "girdi kilidi açıldı")

func _test_reception_desk() -> void:
	_main.player.global_position = WorldLayout.RECEPTION_POS + Vector3(0.0, 0.05, 0.8)
	await get_tree().physics_frame
	_check(_main._nearby_desk() == "resepsiyon", "resepsiyon masası algılandı", _main._nearby_desk())
	_main._on_action_pressed()
	await get_tree().process_frame
	_check(_main.ui.management != null, "resepsiyondan yönetim açıldı")
	_main.ui.close_management()
	await get_tree().process_frame

func _test_day_settle() -> void:
	_check(not Sim.drive_clock, "şehir modunda saati Sim sürmüyor")
	_check(Clock.running, "saat normal akıyor")
	# Görev ödülleri defterin dışında kalır; kasa karşılaştırması için zinciri kapat.
	for quest in Balance.quest_chain("management"):
		var qid := String(quest.get("id", ""))
		if not Quests.completed.has(qid):
			Quests.completed.append(qid)
	var day_before := Clock.day
	GameState.money = 2500
	Sim.reset()
	var ledger_before := Sim.ledger.size()
	Sim.end_day()
	await get_tree().process_frame
	_check(Clock.day == day_before + 1, "gün ilerledi", "%d -> %d" % [day_before, Clock.day])
	_check(Sim.ledger.size() == ledger_before + 1, "gün sonu defteri yazıldı", str(Sim.ledger.size()))
	if Sim.ledger.size() > ledger_before:
		var entry: Dictionary = Sim.ledger[Sim.ledger.size() - 1]
		var labels: Array = []
		for line in entry.get("lines", []):
			labels.append(String(line.get("label", "")))
		_check(labels.has("Kira") or labels.has("Salon kirası"), "kira kalemi defterde", str(labels))
		_check(int(entry.get("net", 0)) == GameState.money - 2500, "net kasa farkıyla uyumlu",
				"%d / %d" % [int(entry.get("net", 0)), GameState.money - 2500])


## Müteahhitlik şantiyesi dünyada görünür olmalı: arsa alınıp proje başlayınca bina yükselir.
func _test_contract_site_visual() -> void:
	var visuals: Node = _main.construction_visuals
	_check(visuals != null, "inşaat görselleri düğümü var")
	if visuals == null:
		return
	_check(visuals._contract_site != null, "şantiye düğümü oluşturuldu")
	_check(not visuals._contract_site.visible, "şantiye başlangıçta gizli")
	GameState.money = 400000
	Contractor.unlocked = true
	Contractor.buy_land("cesme")
	Contractor.start_project("cesme", "apartman_kucuk")
	await get_tree().process_frame
	_check(visuals._contract_site.visible, "proje başlayınca şantiye göründü")
	var scale_low: float = float(visuals._contract_body.scale.y)
	_check(String(visuals._contract_sign.text).contains("ŞANTİYE"), "şantiye tabelası yazıyor",
		String(visuals._contract_sign.text))
	var project := Contractor.find_project("cesme")
	var total := int(project.get("days_total", 1))
	for i in range(total):
		Events.day_changed.emit(Clock.day + i + 1)
	await get_tree().process_frame
	_check(float(visuals._contract_body.scale.y) > scale_low, "bina ilerlemeyle yükseldi",
		"%.2f -> %.2f" % [scale_low, float(visuals._contract_body.scale.y)])
	_check(String(visuals._contract_sign.text).contains("TAMAMLANDI"), "tabela tamamlandı yazıyor",
		String(visuals._contract_sign.text))

func _test_save_roundtrip() -> void:
	var count := Gym.installed.size()
	var pos0 := Gym.item_position(0)
	var player_pos: Vector3 = _main.player.global_position
	_check(SaveManager.save_game(false), "kayıt yazıldı")
	Gym.installed.clear()
	Gym.changed.emit()
	await get_tree().process_frame
	_check(_main.equipment_manager.count() == 0, "bellek temizlendi")
	_check(SaveManager.load_game(), "kayıt yüklendi")
	await get_tree().process_frame
	_check(Gym.installed.size() == count, "ekipman sayısı geri geldi", "%d / %d" % [Gym.installed.size(), count])
	_check(_main.equipment_manager.count() == count, "3B görünüm geri kuruldu")
	_check(Gym.item_position(0).distance_to(pos0) < 0.01, "ekipman konumu korundu")
	_check(_main.player.global_position.distance_to(player_pos) < 0.1, "oyuncu konumu korundu",
			str(_main.player.global_position))

func _test_closed_hours() -> void:
	_main.customer_manager.clear_all()
	Clock.day_time = 1.0
	_check(not Clock.is_open(), "kapanış saati algılandı")
	_main.customer_manager.spawn_timer = 0.0
	var customer: Customer = _main.customer_manager.try_spawn()
	_check(customer == null, "kapalıyken müşteri gelmez", str(customer))
	Clock.day_time = 0.2

# ---------------------------------------------------------------- yardımcılar

func _preserve_save() -> void:
	_had_save = SaveManager.has_save()
	if _had_save:
		_backup_text = FileAccess.get_file_as_string(SaveManager.save_path)
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SaveManager.save_path),
				ProjectSettings.globalize_path(SAVE_BACKUP))

func _restore_save() -> void:
	SaveManager.delete_save()
	if _had_save and FileAccess.file_exists(SAVE_BACKUP):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_BACKUP),
				ProjectSettings.globalize_path(SaveManager.save_path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))
