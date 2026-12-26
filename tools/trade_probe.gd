extends Node
## Aşama 12 sonda: salon işletmesi, araç ticareti, müteahhitlik ve işlem geçmişini
## gerçek sistem kodlarıyla uçtan uca doğrular. Sahne gerektirmez.
## Kullanım: godot --headless --path . res://tools/trade_probe.tscn

const SAVE_BACKUP := "user://trade_probe_backup.json"

var _checks := 0
var _failures := 0
var _had_save := false
var _backup_text := ""

func _ready() -> void:
	await get_tree().process_frame
	_preserve_save()
	SaveManager.delete_save()

	_test_salon_identity()
	_test_salon_open_close()
	_test_cleanliness()
	_test_ledger_categories()
	_test_gallery_unlock()
	_test_listing_generation()
	_test_expertise()
	_test_negotiation()
	_test_buy_and_repair()
	_test_resale()
	_test_contractor_unlock()
	_test_land_and_project()
	_test_apartments()
	_test_save_roundtrip()

	_restore_save()
	print("SUMMARY | checks=", _checks, " failures=", _failures)
	if _failures == 0:
		print("RESULT | TRADE_OK")
		get_tree().quit(0)
	else:
		print("RESULT | TRADE_FAILED")
		get_tree().quit(1)

func _check(condition: bool, name: String, detail: String = "") -> void:
	_checks += 1
	if condition:
		print("PASS | ", name)
	else:
		_failures += 1
		print("FAIL | ", name, " | ", detail)

func _reset_world(money: int = 200000) -> void:
	GameState.reset()
	Gym.reset()
	Members.reset()
	VehicleTrade.reset()
	Contractor.reset()
	Ledger.reset()
	Quests.set_chain("management")
	Quests.reset()
	GameState.money = money
	GameState.unlocked_businesses = ["gym"]

# ---------------------------------------------------------------- salon

func _test_salon_identity() -> void:
	_reset_world()
	var default_name := Gym.gym_name
	_check(default_name.length() > 2, "salon varsayılan adı", default_name)
	_check(not Gym.rename_gym("ab"), "kısa ad reddedildi")
	_check(Gym.gym_name == default_name, "kısa ad uygulanmadı", Gym.gym_name)
	_check(Gym.rename_gym("Demir Arena"), "ad değişti", Gym.gym_name)
	_check(Gym.gym_name == "Demir Arena", "yeni ad saklandı", Gym.gym_name)
	_check(Quests.completed.has("mg_salon_adi"), "isim görevi tamamlandı", str(Quests.completed))
	var data := Gym.to_dict()
	_check(String(data.get("name", "")) == "Demir Arena", "kayıt adı içeriyor", str(data.get("name", "")))

func _test_salon_open_close() -> void:
	_reset_world()
	GameState.money = 100000
	Members.monthly_fee = Balance.BASE_MONTHLY_FEE
	Members.generate_prospects()
	_check(not Members.prospects.is_empty(), "açık salonda aday geliyor", str(Members.prospects.size()))
	if not Members.prospects.is_empty():
		Members.sign_up(0)
	var member_count := Members.active_count()
	_check(member_count >= 1, "üye kaydı yapıldı", str(member_count))

	_check(Gym.set_open_state(false), "salon kapatıldı")
	_check(Quests.completed.has("mg_salon_acil") == false, "kapalıyken açılış görevi tamamlanmadı")
	var prospects_closed := Members.generate_prospects()
	_check(prospects_closed == 0, "kapalı salonda yeni aday yok", str(prospects_closed))
	var money_before := GameState.money
	Members.settle(Clock.day + 1)
	_check(GameState.money == money_before, "kapalı salonda üye geliri yok",
		"%d -> %d" % [money_before, GameState.money])
	var sat_closed := Members.satisfaction()

	_check(Gym.set_open_state(true), "salon açıldı")
	_check(Quests.completed.has("mg_salon_acil"), "açılış görevi tamamlandı")
	_check(Members.satisfaction() > sat_closed, "açık salonda memnuniyet daha yüksek",
		"%f / %f" % [sat_closed, Members.satisfaction()])
	var money_open := GameState.money
	Members.settle(Clock.day + 2)
	_check(GameState.money > money_open, "açık salonda üye geliri geliyor",
		"%d -> %d" % [money_open, GameState.money])

func _test_cleanliness() -> void:
	_reset_world()
	var full_sat := Members.satisfaction()
	_check(Gym.cleanliness == 100.0, "temizlik %100 başlıyor", str(Gym.cleanliness))
	Gym.daily_dirty(10)
	_check(Gym.cleanliness < 100.0, "gün geçince temizlik düşüyor", str(Gym.cleanliness))
	_check(Members.satisfaction() < full_sat, "kirlilik memnuniyeti düşürüyor",
		"%f -> %f" % [full_sat, Members.satisfaction()])
	var cost := Gym.clean_cost()
	_check(cost > 0, "temizlik maliyeti hesaplandı", str(cost))
	_check(Gym.clean(), "temizlik yapıldı")
	_check(_ledger_amount("Temizlik") == -cost, "temizlik ücreti kasadan düştü",
		"%d (cost %d)" % [_ledger_amount("Temizlik"), cost])
	_check(Gym.cleanliness > 90.0, "temizlik yükseldi", str(Gym.cleanliness))
	_check(not Gym.clean(), "zaten temizken tekrar temizlenmiyor")

func _test_ledger_categories() -> void:
	_reset_world()
	Ledger.reset()
	GameState.spend(1000, "arac", "Test alımı")
	GameState.earn(1500, true, "arac", "Test satışı")
	GameState.earn(500, true, "salon", "Test aidatı")
	var totals := Ledger.totals(30)
	_check(totals.has("arac"), "işlem geçmişinde araç kategorisi", str(totals.keys()))
	_check(int((totals.get("arac", {}) as Dictionary).get("net", 0)) == 500,
		"araç kategorisi net hesaplandı", str(totals.get("arac", {})))
	_check(int((totals.get("salon", {}) as Dictionary).get("net", 0)) == 500,
		"salon kategorisi net hesaplandı", str(totals.get("salon", {})))
	var recent := Ledger.recent(5)
	_check(recent.size() >= 3, "işlem geçmişi son kayıtları veriyor", str(recent.size()))
	_check(int((recent[0] as Dictionary).get("amount", 0)) == 500, "en son kayıt doğru sırada",
		str(recent[0]))

# ---------------------------------------------------------------- araç ticareti

func _test_gallery_unlock() -> void:
	_reset_world(10000)
	_check(not VehicleTrade.is_unlocked(), "galeri başlangıçta kapalı")
	_check(not VehicleTrade.can_unlock()["ok"], "para yoksa açılamaz")
	_check(not VehicleTrade.unlock(), "parasız açılış reddedildi")
	GameState.money = Balance.GALLERY_OPEN_COST + 50000
	_check(VehicleTrade.unlock(), "galeri açıldı")
	_check(_ledger_amount("İşletme açılışı") == -Balance.GALLERY_OPEN_COST, "açılış ücreti düştü",
		str(_ledger_amount("İşletme açılışı")))
	_check(Business.is_unlocked("oto_galeri"), "işletme kilidi açıldı")
	_check(VehicleTrade.is_unlocked(), "galeri açık")
	_check(not VehicleTrade.listings.is_empty(), "ilanlar üretildi", str(VehicleTrade.listings.size()))
	_check(Quests.completed.has("mg_oto_galeri"), "oto galeri görevi tamamlandı", str(Quests.completed))

func _test_listing_generation() -> void:
	_reset_world()
	VehicleTrade.unlocked = true
	VehicleTrade.refresh_listings()
	var valid := true
	for listing in VehicleTrade.listings:
		var model := Balance.car_data(String(listing.get("model", "")))
		if model.is_empty():
			valid = false
		if int(listing.get("year", 0)) < int(model.get("first_year", 0)):
			valid = false
		if int(listing.get("ask", 0)) <= 0:
			valid = false
		var fair := VehicleTrade.fair_value(listing)
		if fair <= 0:
			valid = false
	_check(valid, "ilanlar geçerli model/yıl/fiyat içeriyor", str(VehicleTrade.listings.size()))
	_check(VehicleTrade.listings.size() >= 3, "en az 3 ilan", str(VehicleTrade.listings.size()))
	var first: Dictionary = VehicleTrade.listings[0]
	_check(VehicleTrade.visible_faults(first).size() + VehicleTrade.hidden_faults(first).size()
		== (first["faults"] as Array).size(), "arıza sınıflandırması tutarlı")

func _test_expertise() -> void:
	_reset_world()
	VehicleTrade.unlocked = true
	VehicleTrade.refresh_listings()
	var listing: Dictionary = VehicleTrade.listings[0]
	var id := int(listing["id"])
	_check(not bool(listing.get("revealed", false)), "ekspertiz öncesi gizli")
	_check(VehicleTrade.run_expertise(id), "ekspertiz yapıldı")
	_check(_ledger_amount("Ekspertiz ücreti") == -Balance.EXPERTISE_COST, "ekspertiz ücreti düştü",
		str(_ledger_amount("Ekspertiz ücreti")))
	_check(bool(VehicleTrade.find_listing(id).get("revealed", false)), "ekspertiz sonrası açık")
	_check(not VehicleTrade.run_expertise(id), "ikinci ekspertiz ücret almıyor")
	_check(_ledger_count("Ekspertiz ücreti") == 1, "ikinci ekspertiz ücretsiz",
		str(_ledger_count("Ekspertiz ücreti")))

func _test_negotiation() -> void:
	_reset_world()
	VehicleTrade.unlocked = true
	VehicleTrade.refresh_listings()
	var listing: Dictionary = VehicleTrade.listings[0]
	var id := int(listing["id"])
	var ask := int(listing["ask"])

	var low := VehicleTrade.offer(id, 1000)
	_check(String(low.get("kind", "")) == "reject", "çok düşük teklif reddedildi", str(low))
	_check(int(VehicleTrade.find_listing(id).get("attempts", 0)) == 1, "teklif hakkı tüketildi")

	var money_before := GameState.money
	var full := VehicleTrade.offer(id, ask)
	_check(String(full.get("kind", "")) == "accept", "istenen fiyat kabul edildi", str(full))
	_check(VehicleTrade.agreed_price(VehicleTrade.find_listing(id)) == ask, "anlaşılan fiyat kaydedildi")
	_check(GameState.money == money_before, "pazarlık para hareketi yaratmadı")
	_check(VehicleTrade.buy(id), "anlaşma sonrası araç alındı")
	_check(_ledger_amount("Araç alımı") == -ask, "araç bedeli kasadan düştü",
		"%d / -%d" % [_ledger_amount("Araç alımı"), ask])
	_check(VehicleTrade.inventory.size() == 1, "araç galeriye girdi")
	_check(VehicleTrade.find_listing(id).is_empty(), "ilan listeden kalktı")
	_check(Quests.completed.has("mg_ilk_arac"), "ilk araç görevi tamamlandı", str(Quests.completed))

	# Karşı teklif akışı: adil değerin hemen altında bir teklif.
	VehicleTrade.refresh_listings()
	var second: Dictionary = VehicleTrade.listings[0]
	var second_id := int(second["id"])
	var fair := VehicleTrade.fair_value(second)
	var anchor := VehicleTrade._accept_anchor(second)
	var probe_amount := int(round(float(anchor) * 0.93))
	var result := VehicleTrade.offer(second_id, probe_amount)
	_check(String(result.get("kind", "")) in ["counter", "accept"], "yakın teklif karşı teklif veya kabul aldı", str(result))
	if String(result.get("kind", "")) == "counter":
		var counter := int(result.get("amount", 0))
		_check(counter > probe_amount and counter < int(second["ask"]), "karşı teklif ara fiyatta", str(counter))
		_check(VehicleTrade.accept_counter(second_id), "karşı teklif kabul edildi")
		_check(VehicleTrade.agreed_price(VehicleTrade.find_listing(second_id)) == counter, "karşı teklif fiyatı sabitlendi")
	_check(fair > 0, "adil değer pozitif", str(fair))

func _test_buy_and_repair() -> void:
	_reset_world()
	VehicleTrade.unlocked = true
	VehicleTrade.refresh_listings()
	var listing: Dictionary = VehicleTrade.listings[0]
	var id := int(listing["id"])
	VehicleTrade.buy(id)
	_check(VehicleTrade.inventory.size() == 1, "araç envanterde")
	var item: Dictionary = VehicleTrade.inventory[0]
	var faults_before := (item["faults"] as Array).size()
	item["faults"] = [_severity_fault("motor", 1.0)]
	var cost := VehicleTrade.repair_cost(0)
	_check(cost > 0, "onarım maliyeti hesaplandı", str(cost))
	_check(VehicleTrade.repair(0), "bakım yapıldı")
	_check(_ledger_amount("Araç bakımı") == -cost, "bakım ücreti düştü",
		"%d / -%d" % [_ledger_amount("Araç bakımı"), cost])
	_check((VehicleTrade.inventory[0]["faults"] as Array).is_empty(), "arıza kaydı temizlendi")
	_check(int(VehicleTrade.inventory[0]["expenses"]) == int(VehicleTrade.inventory[0]["cost"]) + cost,
		"masraf defteri güncellendi", str(VehicleTrade.inventory[0]["expenses"]))
	_check(not VehicleTrade.repair(0), "arızasız araçta bakım gereksiz")
	var clean_value := VehicleTrade.suggested_price(0)
	_check(clean_value > 0, "bakım sonrası piyasa değeri pozitif", str(clean_value))
	_check(faults_before >= 0, "arıza sayısı okunabilir")

func _test_resale() -> void:
	_reset_world()
	VehicleTrade.unlocked = true
	VehicleTrade.refresh_listings()
	var listing: Dictionary = VehicleTrade.listings[0]
	VehicleTrade.buy(int(listing["id"]))
	var buy_cost := int(VehicleTrade.inventory[0]["expenses"])
	VehicleTrade.set_ask(0, int(round(float(VehicleTrade.suggested_price(0)) * 0.55)))
	var chance := VehicleTrade.buyer_chance(0)
	_check(chance > 0.5, "düşük fiyatta alıcı olasılığı yüksek", str(chance))
	var sold := false
	for attempt in range(40):
		if VehicleTrade.inventory.is_empty():
			sold = true
			break
		VehicleTrade.try_sell(0)
	_check(sold or VehicleTrade.inventory.is_empty(), "araç satıldı", str(VehicleTrade.inventory.size()))
	_check(VehicleTrade.deals == 1, "satış sayacı arttı", str(VehicleTrade.deals))
	_check(VehicleTrade.realized_profit != 0, "gerçekleşen kâr kaydedildi", str(VehicleTrade.realized_profit))
	_check(buy_cost > 0, "alış maliyeti pozitif")
	VehicleTrade.refresh_listings()
	var second: Dictionary = VehicleTrade.listings[0]
	VehicleTrade.buy(int(second["id"]))
	var held_value := VehicleTrade.inventory_value()
	_check(held_value > 0, "envanter değeri hesaplandı", str(held_value))
	_check(Empire.trade_vehicle_value() == held_value, "imparatorluk net değeri envanteri sayıyor",
		"%d / %d" % [Empire.trade_vehicle_value(), held_value])

## İşlem geçmişinde belirli etiketin toplam tutarı (görev ödüllerinden bağımsız doğrulama).
func _ledger_amount(label: String) -> int:
	var total := 0
	for entry in Ledger.entries:
		if String(entry.get("label", "")) == label:
			total += int(entry.get("amount", 0))
	return total

func _ledger_count(label: String) -> int:
	var count := 0
	for entry in Ledger.entries:
		if String(entry.get("label", "")) == label:
			count += 1
	return count

func _severity_fault(id: String, severity: float) -> Dictionary:
	return {"id": id, "severity": severity}

# ---------------------------------------------------------------- müteahhitlik

func _test_contractor_unlock() -> void:
	_reset_world(10000)
	_check(not Contractor.is_unlocked(), "müteahhitlik başlangıçta kapalı")
	_check(not Contractor.unlock(), "parasız ofis açılmıyor")
	GameState.money = Balance.CONTRACTOR_OPEN_COST + 400000
	_check(Contractor.unlock(), "ofis açıldı")
	_check(Business.is_unlocked("muteahhitlik"), "ofis kilidi açıldı", str(GameState.unlocked_businesses))
	_check(_ledger_amount("İşletme açılışı") == -Balance.CONTRACTOR_OPEN_COST, "ofis ücreti düştü",
		str(_ledger_amount("İşletme açılışı")))
	_check(Quests.completed.has("mg_muteahhit"), "müteahhitlik görevi tamamlandı", str(Quests.completed))

func _test_land_and_project() -> void:
	_reset_world()
	Contractor.unlocked = true
	var land_id := "cesme"
	var price := int(Balance.land_data(land_id)["price"])
	_check(Contractor.buy_land(land_id), "arsa alındı")
	_check(_ledger_amount("Arsa alımı") == -price, "arsa bedeli düştü",
		"%d / -%d" % [_ledger_amount("Arsa alımı"), price])
	_check(Contractor.land_owned(land_id), "arsa sahipliği kaydedildi")
	_check(not Contractor.buy_land(land_id), "aynı arsa ikinci kez alınamaz")
	_check(Quests.completed.has("mg_arsa"), "arsa görevi tamamlandı", str(Quests.completed))

	var project_id := "apartman_kucuk"
	var cost := int(Balance.project_data(project_id)["cost"])
	_check(Contractor.start_project(land_id, project_id), "proje başladı")
	_check(_ledger_amount("İnşaat maliyeti") == -cost, "inşaat maliyeti düştü",
		str(_ledger_amount("İnşaat maliyeti")))
	_check(not Contractor.active_project().is_empty(), "aktif şantiye var")
	_check(not Contractor.start_project("sanayi", project_id), "ikinci arsa alınmadan proje başlamaz")

	var project := Contractor.find_project(land_id)
	var total := int(project["days_total"])
	_check(total == int(Balance.project_data(project_id)["days"]), "süre veriden geldi", str(total))
	var start_stage := Contractor.stage_label(project)
	for i in range(total):
		Events.day_changed.emit(Clock.day + i + 1)
	_check(Contractor.is_completed(Contractor.find_project(land_id)), "inşaat tamamlandı",
		str(Contractor.find_project(land_id)))
	_check(not Contractor.find_project(land_id).get("project_id", "").is_empty(), "proje kimliği kalıcı")
	_check(start_stage != Contractor.stage_label(Contractor.find_project(land_id)),
		"aşama ilerledi", "%s -> %s" % [start_stage, Contractor.stage_label(Contractor.find_project(land_id))])
	_check(Quests.completed.has("mg_ilk_bina"), "ilk bina görevi tamamlandı", str(Quests.completed))
	_check(Contractor.progress_ratio(Contractor.find_project(land_id)) == 1.0, "ilerleme %100")

func _test_apartments() -> void:
	_reset_world()
	Contractor.unlocked = true
	Contractor.buy_land("cesme")
	Contractor.start_project("cesme", "apartman_kucuk")
	var project := Contractor.find_project("cesme")
	for i in range(int(project["days_total"])):
		Events.day_changed.emit(Clock.day + i + 1)
	var index := Contractor.projects.find(Contractor.find_project("cesme"))
	var units := Contractor.units_of(index)
	_check(units.size() == int(Balance.project_data("apartman_kucuk")["units"]), "daire sayısı veriden",
		str(units.size()))
	var unit_value := int((units[0] as Dictionary)["value"])
	_check(Contractor.sell_unit(index, 0), "daire satıldı")
	_check(_ledger_amount("Daire satışı") == unit_value, "daire bedeli kasaya girdi",
		"%d / %d" % [_ledger_amount("Daire satışı"), unit_value])
	_check(String(Contractor.units_of(index)[0]["status"]) == "satildi", "daire durumu satıldı")
	_check(not Contractor.sell_unit(index, 0), "satılan daire tekrar satılmaz")
	_check(Quests.completed.has("mg_ilk_daire"), "daire satış görevi tamamlandı", str(Quests.completed))

	var rent := 0
	if units.size() > 1:
		_check(Contractor.rent_unit(index, 1), "daire kiraya verildi")
		rent = Contractor.daily_rent_income()
		_check(rent > 0, "günlük kira geliri hesaplandı", str(rent))
		var rent_before := GameState.money
		Events.day_changed.emit(Clock.day + 30)
		_check(GameState.money > rent_before, "kira kasaya yattı", "%d -> %d" % [rent_before, GameState.money])
	_check(Contractor.portfolio_value() > 0, "elde kalan daireler değerli",
		str(Contractor.portfolio_value()))
	_check(Empire.contractor_value() == Contractor.portfolio_value(), "imparatorluk bina değerini sayıyor")

# ---------------------------------------------------------------- kayıt

func _test_save_roundtrip() -> void:
	_reset_world()
	Gym.rename_gym("Kayıt Salonu")
	VehicleTrade.unlocked = true
	VehicleTrade.refresh_listings()
	var listing: Dictionary = VehicleTrade.listings[0]
	VehicleTrade.buy(int(listing["id"]))
	VehicleTrade.set_ask(0, VehicleTrade.suggested_price(0))
	Contractor.unlocked = true
	Contractor.buy_land("sanayi")
	Contractor.start_project("sanayi", "dukkanli_apartman")
	var money := GameState.money
	var gym_name := Gym.gym_name
	var inventory_count := VehicleTrade.inventory.size()
	var ask := int(VehicleTrade.inventory[0]["ask"])
	var days := int(Contractor.find_project("sanayi")["days_done"])
	_check(SaveManager.save_game(false), "kayıt yazıldı")

	Gym.reset()
	Members.reset()
	VehicleTrade.reset()
	Contractor.reset()
	Ledger.reset()
	GameState.money = 0
	var loaded := SaveManager.load_game()
	await get_tree().process_frame
	_check(loaded, "kayıt geri yüklendi")
	_check(GameState.money == money, "kasa geri geldi", "%d / %d" % [GameState.money, money])
	_check(Gym.gym_name == gym_name, "salon adı geri geldi", Gym.gym_name)
	_check(VehicleTrade.is_unlocked(), "galeri kilidi geri geldi")
	_check(VehicleTrade.inventory.size() == inventory_count, "araç envanteri geri geldi",
		str(VehicleTrade.inventory.size()))
	if not VehicleTrade.inventory.is_empty():
		_check(int(VehicleTrade.inventory[0]["ask"]) == ask, "araç satış fiyatı geri geldi")
	_check(Contractor.land_owned("sanayi"), "arsa geri geldi")
	_check(int(Contractor.find_project("sanayi").get("days_done", -1)) == days, "inşaat ilerlemesi geri geldi")
	_check(not Ledger.entries.is_empty(), "işlem geçmişi geri geldi", str(Ledger.entries.size()))
	await get_tree().process_frame

# ---------------------------------------------------------------- kayıt koruma

func _preserve_save() -> void:
	if not FileAccess.file_exists(SaveManager.save_path):
		return
	var file := FileAccess.open(SaveManager.save_path, FileAccess.READ)
	if file == null:
		return
	_backup_text = file.get_as_text()
	file.close()
	_had_save = true

func _restore_save() -> void:
	if _had_save:
		var file := FileAccess.open(SaveManager.save_path, FileAccess.WRITE)
		if file != null:
			file.store_string(_backup_text)
			file.close()
	else:
		SaveManager.delete_save()
