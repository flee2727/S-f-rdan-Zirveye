extends Node
## Aşama 10 sondası: şehir seçimi (Türkiye haritası), kampanyalar, büyük para eşikli
## işletmeler ve bu verilerin kayda yazılıp geri yüklenmesi. Headless çalışır.

const SAVE_PATH := "user://tycoon_probe_save.json"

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
	print("RESULT | %s" % ("TYCOON_OK" if failures == 0 else "TYCOON_FAIL"))
	get_tree().quit(0 if failures == 0 else 1)

func _run() -> void:
	_reset_all()
	_test_city_data()
	_test_city_selection()
	_test_campaigns()
	_test_campaign_expiry()
	_test_big_business()
	_test_save_load()
	await _test_city_scene()
	await _test_management_ui()
	await _test_trade_panels()
	await _test_world_boot()

func _reset_all() -> void:
	City.reset()
	Campaign.reset()
	GameState.reset()
	Gym.reset()
	Members.reset()
	Market.reset()
	Sim.reset()
	Staff.reset()
	Construction.reset()
	RealEstate.reset()
	Clock.reset()
	Quests.set_chain("management")
	Quests.reset()

func _test_city_data() -> void:
	_check("sehir_sayisi", Balance.city_ids().size() >= 8, "%d" % Balance.city_ids().size())
	var keys := ["name", "desc", "start_money", "rent_mult", "demand_mult", "wage_mult", "map"]
	var complete := true
	for id in Balance.city_ids():
		var data := Balance.city_data(String(id))
		for key in keys:
			if not data.has(key):
				complete = false
	_check("sehir_verisi_tam", complete)
	_check("sehir_secili_degil", not City.is_selected())
	_check("varsayilan_sermaye", City.start_money() == Balance.START_MONEY, "%d" % City.start_money())

func _test_city_selection() -> void:
	_check("gecersiz_sehir", not City.select("atlantis"))
	_check("istanbul_sec", City.select("istanbul") and City.selected == "istanbul")
	var data := Balance.city_data("istanbul")
	_check("istanbul_kira_carpani", absf(City.rent_mult() - float(data.get("rent_mult", 1.0))) < 0.001,
		"%.2f" % City.rent_mult())
	GameState.reset()
	_check("sehir_sermayesi_kasada", GameState.money == int(data.get("start_money", 0)), "%d" % GameState.money)

	var istanbul_rent := Members.daily_rent()
	City.select("trabzon")
	var trabzon_rent := Members.daily_rent()
	_check("kira_sehre_gore", istanbul_rent > trabzon_rent, "%d > %d" % [istanbul_rent, trabzon_rent])

	City.select("istanbul")
	Gym.reset()
	Members.reset()
	var riched := Members.generate_prospects()
	City.select("trabzon")
	Members.reset()
	var poor := Members.generate_prospects()
	_check("talep_sehre_gore", riched > poor, "%d > %d" % [riched, poor])

	City.select("izmir")
	var wage_base := Staff.daily_wages()
	Staff.hired = ["trainer"]
	var istanbul_wage := 0
	City.select("istanbul")
	istanbul_wage = Staff.daily_wages()
	City.select("trabzon")
	var trabzon_wage := Staff.daily_wages()
	_check("maas_sehre_gore", istanbul_wage > trabzon_wage, "%d > %d" % [istanbul_wage, trabzon_wage])
	Staff.hired = []
	_check("maas_bos", wage_base == 0)

func _test_campaigns() -> void:
	City.select("ankara")
	GameState.money = 50000
	Campaign.reset()
	var cost := Campaign.cost_of("sosyal_medya")
	_check("kampanya_maliyeti", cost > 0, "%d" % cost)
	var before := GameState.money
	_check("kampanya_basladi", Campaign.start("sosyal_medya") and Campaign.is_active("sosyal_medya"))
	_check("kampanya_ucreti_dustu", GameState.money == before - cost, "%d -> %d" % [before, GameState.money])
	_check("kampanya_talep_bonusu", absf(Campaign.demand_bonus() - 0.5) < 0.001, "%.2f" % Campaign.demand_bonus())
	_check("kampanya_harcama_carpani", absf(Campaign.spend_multiplier() - 0.97) < 0.001, "%.2f" % Campaign.spend_multiplier())
	var again := Campaign.can_start("sosyal_medya")
	_check("ayni_kampanya_engeli", not bool(again["ok"]) and String(again["reason"]) == "active", String(again["reason"]))

	GameState.money = 0
	var broke := Campaign.can_start("ucretsiz_deneme")
	_check("kampanya_para_engeli", not bool(broke["ok"]) and String(broke["reason"]) == "money", String(broke["reason"]))

	GameState.money = 50000
	Members.reset()
	var with_campaign := Members.generate_prospects()
	Campaign.stop("sosyal_medya")
	Members.reset()
	var without := Members.generate_prospects()
	_check("kampanya_aday_artirir", with_campaign >= without, "%d >= %d" % [with_campaign, without])
	var spend_with := 0.0
	Campaign.start("indirim_haftasi")
	spend_with = Members.daily_spend_per_member()
	Campaign.stop("indirim_haftasi")
	var spend_plain := Members.daily_spend_per_member()
	_check("kampanya_harcamayi_dusurur", spend_with < spend_plain, "%.1f < %.1f" % [spend_with, spend_plain])

func _test_campaign_expiry() -> void:
	Campaign.reset()
	GameState.money = 50000
	Campaign.start("indirim_haftasi")
	var days := int(Balance.campaign_data("indirim_haftasi").get("days", 1))
	_check("kampanya_gun_sayisi", Campaign.days_left("indirim_haftasi") == days, "%d" % Campaign.days_left("indirim_haftasi"))
	for i in range(days):
		Campaign._on_day_changed(Clock.day + i + 1)
	_check("kampanya_bitti", not Campaign.is_active("indirim_haftasi"))
	_check("bonus_sifirlandi", absf(Campaign.demand_bonus()) < 0.0001, "%.2f" % Campaign.demand_bonus())

	GameState.money = 50000
	Campaign.start("sosyal_medya")
	var budget := GameState.money
	Campaign._on_day_changed(Clock.day + 1)
	_check("kampanya_gun_azaldi", Campaign.days_left("sosyal_medya") == 6, "%d" % Campaign.days_left("sosyal_medya"))
	_check("gun_gecisi_para_almaz", GameState.money == budget, "%d" % GameState.money)
	Campaign.stop("sosyal_medya")

func _test_big_business() -> void:
	var estate := Balance.business_data("real_estate")
	_check("emlak_buyuk_para", int(estate.get("cost", 0)) >= 500000, "%d" % int(estate.get("cost", 0)))
	_check("sube_isletmesi_var", Balance.BUSINESSES.has("gym_branch"))
	_check("isletme_sayisi", Balance.business_ids().size() >= 5, "%d" % Balance.business_ids().size())

	GameState.unlocked_businesses = ["gym"]
	GameState.money = 1000
	GameState.reputation = 100.0
	var poor := Business.can_unlock("real_estate")
	_check("pahali_isletme_para_ister", not bool(poor["ok"]) and String(poor["reason"]) == "money", String(poor["reason"]))

	GameState.money = 600000
	GameState.reputation = 10.0
	var low_rep := Business.can_unlock("real_estate")
	_check("itibar_kapisi", not bool(low_rep["ok"]) and String(low_rep["reason"]) == "reputation", String(low_rep["reason"]))

	GameState.reputation = 60.0
	var before := GameState.money
	_check("emlak_acildi", Business.unlock("real_estate"))
	var paid := before - GameState.money
	var cost := int(estate.get("cost", 0))
	var ledger_paid := 0
	for entry in Ledger.entries:
		if String(entry.get("label", "")) == "İşletme açılışı":
			ledger_paid += -int(entry.get("amount", 0))
	_check("emlak_bedeli", ledger_paid >= cost and paid >= cost - 6000,
		"net ödenen=%d defter=%d bedel=%d" % [paid, ledger_paid, cost])
	_check("emlak_pasif_gelir", Business.daily_income() >= 12000, "%d" % Business.daily_income())
	GameState.unlocked_businesses = ["gym"]

func _test_save_load() -> void:
	City.select("bursa")
	Campaign.reset()
	GameState.money = 45000
	Campaign.start("sosyal_medya")
	SaveManager.save_to(SAVE_PATH, SaveManager.build_payload())
	var campaign_days := Campaign.days_left("sosyal_medya")
	City.select("trabzon")
	Campaign.stop("sosyal_medya")
	GameState.money = 1
	_check("tycoon_kayit_yukle", SaveManager.load_from(SAVE_PATH), SaveManager.last_error)
	_check("sehir_kayitta", City.selected == "bursa", City.selected)
	_check("kampanya_kayitta", Campaign.is_active("sosyal_medya") and Campaign.days_left("sosyal_medya") == campaign_days,
		"%d" % Campaign.days_left("sosyal_medya"))
	_check("kasa_kayitta", GameState.money == 42000, "%d" % GameState.money)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func _test_city_scene() -> void:
	var scene := load("res://scenes/city_select.tscn") as PackedScene
	_check("harita_sahnesi", scene != null)
	var ui: Control = scene.instantiate()
	add_child(ui)
	await get_tree().process_frame
	await get_tree().process_frame
	var map: Node = ui.find_child("Harita", true, false)
	_check("harita_dugumu", map != null)
	_check("harita_cizimi", map != null and map.has_method("project"))
	if map != null:
		var istanbul_pos: Vector2 = map.call("project", Vector2(Balance.city_data("istanbul").get("map", Vector2.ZERO)))
		var inside: bool = Rect2(Vector2.ZERO, map.size).has_point(istanbul_pos)
		_check("sehir_konumu_haritada", inside, str(istanbul_pos))
	ui.call("_on_city_picked", "izmir")
	await get_tree().process_frame
	_check("harita_secimi", City.selected == "izmir" and String(ui.get("selected_city")) == "izmir", City.selected)
	var start_button: Button = null
	for child in ui.find_children("*", "Button", true, false):
		if String(child.text).begins_with("Bu Şehirde Salon Aç"):
			start_button = child
	_check("baslat_dugmesi", start_button != null and String(start_button.text).contains(UITheme.money(
		int(Balance.city_data("izmir").get("start_money", 0)))), "" if start_button == null else String(start_button.text))
	var continue_button: Button = null
	for child in ui.find_children("*", "Button", true, false):
		if String(child.text) == Loc.t("btn_continue"):
			continue_button = child
	_check("devam_dugmesi_var", continue_button != null)
	ui.queue_free()
	await get_tree().process_frame

func _test_management_ui() -> void:
	City.select("istanbul")
	GameState.reset()
	Sim.reset()
	Quests.set_chain("management")
	Quests.reset()
	var scene := load("res://scenes/management.tscn") as PackedScene
	root = scene.instantiate()
	add_child(root)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("yeni_sekme_kayitli", root.PANEL_SCRIPTS.has("kampanya"))
	var labels: Array = []
	for spec in root.TAB_LABELS:
		labels.append(String(spec["label"]))
	_check("kampanya_sekmesi", labels.has("Kampanya"), str(labels))
	root.call("_select_tab", "kampanya")
	await get_tree().process_frame
	var panel: Node = root.get("_panel")
	_check("kampanya_paneli", panel != null and panel.get_child_count() > 0,
		"cocuk=%d" % (0 if panel == null else panel.get_child_count()))
	var city_label: Label = root.get("_city_label")
	_check("sehir_etiketi", city_label != null and String(city_label.text) == "İstanbul",
		"" if city_label == null else String(city_label.text))

	# İmparatorluk sıralaması: başlıkta unvan, Finans panelinde kariyer kartı.
	var rank_label: Label = root.get("_rank_label")
	_check("unvan_etiketi", rank_label != null and String(rank_label.text) == Empire.rank_title(),
		"" if rank_label == null else String(rank_label.text))
	root.call("_select_tab", "finans")
	await get_tree().process_frame
	var finance_text := _all_text(root.get("_panel"))
	_check("kariyer_karti", finance_text.contains("Kariyer ve Unvan"), finance_text.substr(0, 80))
	_check("net_deger_satiri", finance_text.contains("Net değer"), "")
	_check("sonraki_unvan_satiri", finance_text.contains("Sonraki unvan") or Empire.next_rank().is_empty(), "")
	root.call("_select_tab", "kampanya")
	await get_tree().process_frame

	# Paneldeki gerçek "Başlat" düğmesine bas: kampanya başlamalı, kasa düşmeli.
	GameState.money = 30000
	Campaign.reset()
	root.call("_select_tab", "kampanya")
	await get_tree().process_frame
	panel = root.get("_panel")
	var start_button := _find_button(panel, "Başlat")
	_check("baslat_dugmesi_bulundu", start_button != null)
	if start_button != null:
		var money_before := GameState.money
		start_button.emit_signal("pressed")
		await get_tree().process_frame
		_check("dugmeden_kampanya_basladi", Campaign.active.size() == 1, "aktif=%d" % Campaign.active.size())
		_check("dugme_parayi_dusurdu", GameState.money < money_before,
			"%d -> %d" % [money_before, GameState.money])
		var stop_button := _find_button(root.get("_panel"), "Durdur")
		_check("durdur_dugmesi_var", stop_button != null)
		if stop_button != null:
			stop_button.emit_signal("pressed")
			await get_tree().process_frame
			_check("dugmeden_kampanya_durdu", Campaign.active.is_empty())
	Campaign.reset()
	root.queue_free()
	await get_tree().process_frame

func _all_text(node: Node) -> String:
	if node == null:
		return ""
	var out := ""
	if node is Label:
		out += String((node as Label).text) + "\n"
	elif node is Button:
		out += String((node as Button).text) + "\n"
	for child in node.get_children():
		out += _all_text(child)
	return out

func _find_button(node: Node, prefix: String) -> Button:
	if node == null:
		return null
	for child in node.get_children():
		if child is Button and String((child as Button).text).begins_with(prefix):
			return child
		var found := _find_button(child, prefix)
		if found != null:
			return found
	return null


## Aşama 12: salon yönetimi, araç ve inşaat sekmelerinin gerçek düğmelerle çalışması.
func _test_trade_panels() -> void:
	City.select("istanbul")
	GameState.reset()
	Gym.reset()
	Members.reset()
	VehicleTrade.reset()
	Contractor.reset()
	Ledger.reset()
	Quests.set_chain("management")
	Quests.reset()
	var scene := load("res://scenes/management.tscn") as PackedScene
	var root_node: Node = scene.instantiate()
	add_child(root_node)
	await get_tree().process_frame
	await get_tree().process_frame

	root_node.call("_select_tab", "uyeler")
	await get_tree().process_frame
	var salon_text := _all_text(root_node.get("_panel"))
	_check("salon_karti", salon_text.contains("Salonunu Yönet"), salon_text.substr(0, 60))
	var name_input: LineEdit = null
	for child in root_node.get("_panel").find_children("*", "LineEdit", true, false):
		name_input = child
	_check("salon_ad_alani", name_input != null)
	if name_input != null:
		name_input.text = "UI Arena"
		var save_button := _find_button(root_node.get("_panel"), "Adı Kaydet")
		_check("salon_ad_dugmesi", save_button != null)
		if save_button != null:
			save_button.emit_signal("pressed")
			await get_tree().process_frame
			_check("salon_ad_degisti", Gym.gym_name == "UI Arena", Gym.gym_name)
	var close_button := _find_button(root_node.get("_panel"), "Salon Kapat")
	_check("salon_kapat_dugmesi", close_button != null)
	if close_button != null:
		close_button.emit_signal("pressed")
		await get_tree().process_frame
		_check("salon_kapandi", not Gym.is_open)
		var open_button := _find_button(root_node.get("_panel"), "Salonu Aç")
		_check("salon_ac_dugmesi", open_button != null)
		if open_button != null:
			open_button.emit_signal("pressed")
			await get_tree().process_frame
			_check("salon_acildi", Gym.is_open)

	root_node.call("_select_tab", "arac")
	await get_tree().process_frame
	var arac_text := _all_text(root_node.get("_panel"))
	_check("arac_sekmesi_kilitli", arac_text.contains("Oto Galeri") and arac_text.contains("Galeriyi Aç"),
		arac_text.substr(0, 60))
	GameState.money = 300000
	root_node.call("_select_tab", "arac")
	await get_tree().process_frame
	var unlock_button := _find_button(root_node.get("_panel"), "Galeriyi Aç")
	_check("galeri_ac_dugmesi", unlock_button != null)
	if unlock_button != null:
		unlock_button.emit_signal("pressed")
		await get_tree().process_frame
		_check("galeri_acildi_ui", VehicleTrade.is_unlocked())
	_check("ilanlar_gorundu", _all_text(root_node.get("_panel")).contains("İlanlar"),
		_all_text(root_node.get("_panel")).substr(0, 80))
	var expertise_button := _find_button(root_node.get("_panel"), "Ekspertiz")
	_check("ekspertiz_dugmesi", expertise_button != null)
	if expertise_button != null:
		var money_before := GameState.money
		expertise_button.emit_signal("pressed")
		await get_tree().process_frame
		_check("ekspertiz_ui_para", GameState.money < money_before, "%d -> %d" % [money_before, GameState.money])
	_check("ekspertiz_raporu", _all_text(root_node.get("_panel")).contains("Adil değer"))

	root_node.call("_select_tab", "insaat")
	await get_tree().process_frame
	var insaat_text := _all_text(root_node.get("_panel"))
	_check("insaat_sekmesi_kilitli", insaat_text.contains("Müteahhitlik Ofisi"), insaat_text.substr(0, 60))
	var office_button := _find_button(root_node.get("_panel"), "Ofisi Aç")
	_check("ofis_ac_dugmesi", office_button != null)
	if office_button != null:
		office_button.emit_signal("pressed")
		await get_tree().process_frame
		_check("ofis_acildi_ui", Contractor.is_unlocked())
	GameState.money = 300000
	root_node.call("_select_tab", "insaat")
	await get_tree().process_frame
	var land_button := _find_button(root_node.get("_panel"), "Arsayı Al")
	_check("arsa_al_dugmesi", land_button != null)
	if land_button != null:
		land_button.emit_signal("pressed")
		await get_tree().process_frame
		_check("arsa_alindi_ui", Contractor.projects.size() == 1, str(Contractor.projects.size()))
	var start_project_button := _find_button(root_node.get("_panel"), "Projeyi Başlat")
	_check("proje_baslat_dugmesi", start_project_button != null)
	if start_project_button != null:
		start_project_button.emit_signal("pressed")
		await get_tree().process_frame
		var active := Contractor.active_project()
		_check("proje_basladi_ui", not active.is_empty(), str(active))
	root_node.call("_select_tab", "finans")
	await get_tree().process_frame
	var finans_text := _all_text(root_node.get("_panel"))
	_check("sektor_karti", finans_text.contains("Sektör Kâr"), finans_text.substr(0, 60))
	_check("islem_gecmisi_karti", finans_text.contains("İşlem Geçmişi"))
	VehicleTrade.reset()
	Contractor.reset()
	Ledger.reset()
	root_node.queue_free()
	await get_tree().process_frame

## Panelden dünyaya geçiş: aynı kayıt yüklenir, şehir ve kampanya korunur.
func _test_world_boot() -> void:
	City.select("ankara")
	Campaign.reset()
	GameState.money = 20000
	Campaign.start("sosyal_medya")
	var expected := GameState.money
	SaveManager.save_game(false)
	var scene := load("res://scenes/main.tscn") as PackedScene
	var main: Node = scene.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("dunya_kuruldu", main.get("world") != null and main.get("player") != null)
	_check("dunya_kasasi_kayittan", GameState.money == expected and expected < 20000, "%d" % GameState.money)
	_check("dunya_kampanyasi_suruyor", Campaign.is_active("sosyal_medya"))
	_check("dunya_sehri_kayittan", City.selected == "ankara", City.selected)
	_check("dunya_sim_pasif", not Sim.drive_clock)
	main.queue_free()
	await get_tree().process_frame
	SaveManager.autosave_enabled = false
	SaveManager.delete_save()
	City.reset()
	Campaign.reset()
