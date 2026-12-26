extends Node
## Yönetim modu (Aşama 8) uçtan uca doğrulama sondası. Ekran görüntüsü gerekmez;
## headless çalışır ve her kontrolü "CHECK | ad | OK/FAIL" biçiminde basar.

const SAVE_PATH := "user://mg_probe_save.json"

var checks := 0
var failures := 0
var root: Node

func _ready() -> void:
	await get_tree().process_frame
	await _run()
	_finish()

func _check(name: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok:
		failures += 1
	print("CHECK | %s | %s%s" % [name, "OK" if ok else "FAIL", "" if detail.is_empty() else " | " + detail])

func _finish() -> void:
	print("SUMMARY | checks=%d failures=%d" % [checks, failures])
	print("RESULT | %s" % ("MANAGEMENT_OK" if failures == 0 else "MANAGEMENT_FAIL"))
	get_tree().quit(0 if failures == 0 else 1)

func _run() -> void:
	GameState.reset()
	Gym.reset()
	Members.reset()
	Market.reset()
	Sim.reset()
	Quests.set_chain("management")
	Quests.reset()

	var scene := load("res://scenes/management.tscn") as PackedScene
	root = scene.instantiate()
	add_child(root)
	await get_tree().process_frame
	await get_tree().process_frame

	_test_initial()
	_test_signup()
	await _test_day()
	_test_market()
	_test_staff()
	_test_slots()
	await _test_panels()
	_test_save_load()

func _test_initial() -> void:
	_check("baslangic_ekipman", Gym.installed.size() == 2, "kurulu=%d" % Gym.installed.size())
	_check("baslangic_slot", Gym.slots() == Balance.GYM_BASE_SLOTS, "slot=%d" % Gym.slots())
	_check("baslangic_kasa", GameState.money == Balance.START_MONEY, "kasa=%d" % GameState.money)
	_check("baslangic_uye", Members.active_count() == 0)
	_check("baslangic_aday", not Members.prospects.is_empty(), "aday=%d" % Members.prospects.size())
	_check("gorev_zinciri", Quests.chain_id == "management", Quests.chain_id)
	var quest := Quests.current()
	_check("ilk_gorev", String(quest.get("id", "")) == "mg_salon_adi", String(quest.get("id", "")))
	_check("salon_kapali_baslamaz", Gym.cleanliness > 90.0, "temizlik=%.1f" % Gym.cleanliness)
	_check("salon_isim_gorevi", Gym.rename_gym("Probe Arena") and Quests.completed.has("mg_salon_adi"),
		Gym.gym_name)
	_check("salon_kapatma", Gym.set_open_state(false) and not Gym.is_open)
	_check("salon_acma", Gym.set_open_state(true) and Gym.is_open and Quests.completed.has("mg_salon_acil"))
	_check("sim_aktif", Sim.active)

func _test_signup() -> void:
	var prospect: Dictionary = Members.prospects[0]
	var plan_id := String(prospect.get("plan", "aylik"))
	var fee := Balance.plan_fee(plan_id, Members.monthly_fee)
	var before := GameState.money
	var ok := Members.sign_up(0)
	_check("uye_kaydi", ok and Members.active_count() == 1, "uye=%d" % Members.active_count())
	_check("aidat_kasaya", GameState.money == before + fee + 300, "kasa=%d beklenen=%d" % [GameState.money, before + fee + 300])
	_check("uye_gorevi_tamam", Quests.completed.has("mg_ilk_uye"))
	var next_quest := Quests.current()
	_check("gorev_ilerledi", String(next_quest.get("id", "")) == "mg_ilk_gun", String(next_quest.get("id", "")))
	_check("salon_gorevleri_once", Quests.completed.has("mg_salon_adi") and Quests.completed.has("mg_salon_acil"),
		str(Quests.completed))
	_check("gunluk_gelir_var", Members.projected_daily_income() > 0, "%d" % Members.projected_daily_income())

func _test_day() -> void:
	var day_before := Clock.day
	var money_before := GameState.money
	Sim.end_day()
	await get_tree().process_frame
	_check("gun_ilerledi", Clock.day == day_before + 1, "gun=%d" % Clock.day)
	_check("defter_kaydi", Sim.ledger.size() >= 1, "kayit=%d" % Sim.ledger.size())
	var entry := Sim.last_summary()
	_check("gun_ozeti", not entry.is_empty() and int(entry.get("day", 0)) == Clock.day)
	var income := 0
	for line in entry.get("lines", []):
		if String(line.get("label", "")) in ["Üye geliri", "Üye günlük harcaması"]:
			income = int(line.get("amount", 0))
	_check("uye_harcamasi", income > 0, "gelir=%d" % income)
	_check("kasa_degisti", GameState.money != money_before)
	_check("gun_gorevi_tamam", Quests.completed.has("mg_ilk_gun"))
	var quest := Quests.current()
	_check("ekipman_gorevi_sirada", String(quest.get("id", "")) == "mg_ekipman", String(quest.get("id", "")))

func _test_market() -> void:
	var price := Market.price_of("bench")
	var before := GameState.money
	var bought := Market.buy("bench")
	_check("piyasa_alim", bought and Market.stock_count("bench") == 1, "stok=%d" % Market.stock_count("bench"))
	_check("piyasa_odeme", GameState.money == before - price, "kasa=%d beklenen=%d" % [GameState.money, before - price])
	var installed_before := Gym.installed.size()
	var placed := Gym.install("bench")
	_check("ekipman_kurulum", placed and Gym.installed.size() == installed_before + 1,
		"kurulu=%d" % Gym.installed.size())
	_check("ekipman_gorevi_tamam", Quests.completed.has("mg_ekipman"))
	var quest := Quests.current()
	_check("personel_gorevi_sirada", String(quest.get("id", "")) == "mg_personel", String(quest.get("id", "")))
	var idx := Market.index_of("bench")
	var changed_price := false
	for i in range(5):
		Market.update_prices()
		if absf(Market.index_of("bench") - idx) > 0.0001:
			changed_price = true
	_check("fiyat_dalgalanmasi", changed_price, "endeks=%.3f" % Market.index_of("bench"))
	_check("fiyat_siniri", Market.index_of("bench") >= Balance.MARKET_MIN and Market.index_of("bench") <= Balance.MARKET_MAX)

func _test_staff() -> void:
	var hired := Staff.hire("trainer")
	_check("personel_alimi", hired and Staff.hired.has("trainer"))
	_check("maas_yuku", Staff.daily_wages() > 0, "%d" % Staff.daily_wages())
	_check("personel_gorevi_tamam", Quests.completed.has("mg_personel"))
	var quest := Quests.current()
	_check("para_gorevi_sirada", String(quest.get("id", "")) == "mg_para", String(quest.get("id", "")))

func _test_slots() -> void:
	var guard := 0
	while Gym.free_slots() > 0 and guard < 20:
		if not Market.buy("dumbbell_rack"):
			break
		Gym.install("dumbbell_rack")
		guard += 1
	_check("slot_doldu", Gym.free_slots() == 0, "bos=%d dolu=%d" % [Gym.free_slots(), Gym.used_slots()])
	var blocked := Gym.install("bench")
	_check("slot_limiti", not blocked)
	Gym.add_slot(1)
	_check("alan_acildi", Gym.slots() == Balance.GYM_BASE_SLOTS + 1, "slot=%d" % Gym.slots())
	var total_cap := Members.capacity()
	_check("kapasite_hesabi", total_cap >= Balance.MEMBERS_BASE_CAPACITY, "kapasite=%d" % total_cap)

func _test_panels() -> void:
	for spec in root.TAB_LABELS:
		var id := String(spec["id"])
		root._select_tab(id)
		await get_tree().process_frame
		var panel: Node = root._panel
		_check("panel_%s" % id, panel != null and panel.get_child_count() > 0,
			"cocuk=%d" % (0 if panel == null else panel.get_child_count()))

func _test_save_load() -> void:
	SaveManager.save_to(SAVE_PATH, SaveManager.build_payload())
	var money_saved := GameState.money
	var members_saved := Members.active_count()
	var installed_saved := Gym.installed.size()
	var day_saved := Clock.day
	var quest_index := Quests.current_index
	GameState.earn(5000)
	Members.sign_up(0)
	Gym.add_slot(2)
	Quests.current_index = 0
	var loaded := SaveManager.load_from(SAVE_PATH)
	_check("kayit_yukleme", loaded, SaveManager.last_error)
	_check("kasa_geri", GameState.money == money_saved, "kasa=%d beklenen=%d" % [GameState.money, money_saved])
	_check("uye_geri", Members.active_count() == members_saved, "uye=%d" % Members.active_count())
	_check("ekipman_geri", Gym.installed.size() == installed_saved, "kurulu=%d" % Gym.installed.size())
	_check("gun_geri", Clock.day == day_saved, "gun=%d" % Clock.day)
	_check("gorev_geri", Quests.current_index == quest_index, "index=%d" % Quests.current_index)
	_check("zincir_geri", Quests.chain_id == "management", Quests.chain_id)
	await get_tree().process_frame
	root._refresh_all()
	_check("arayuz_yenilendi", root._panel != null)
