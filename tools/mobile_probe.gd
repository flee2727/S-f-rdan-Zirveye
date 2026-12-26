extends Node

var failures := 0
var checks := 0

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS" if ok else "FAIL", " | ", title)

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	SaveManager.save_path = "user://mobile-probe.json"
	SaveManager.backup_path = "user://mobile-probe.bak.json"
	SaveManager.delete_save()
	var dashboard = load("res://scenes/mobile.tscn").instantiate()
	add_child(dashboard)
	await get_tree().process_frame
	await get_tree().process_frame
	_press(dashboard, "Yeni oyun başlat")
	check(not dashboard.initialized and dashboard.status.visible, "boş giriş formu uyarı veriyor")
	var map = dashboard.find_child("SetupMap", true, false)
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.position = map.pin_position("izmir")
	tap.pressed = true
	map._gui_input(tap)
	tap.pressed = false
	map._gui_input(tap)
	check(dashboard.city == "izmir" and dashboard.city_picker.get_item_text(dashboard.city_picker.selected) == "İzmir",
		"harita pini ve şehir menüsü eşleşiyor")
	dashboard.city_picker.item_selected.emit(1)
	check(dashboard.city == "ankara" and map.selected_city == "ankara", "şehir menüsü harita seçimini güncelliyor")
	dashboard.player_field.text = "Deniz"
	dashboard.company_field.text = "Yeşil Vadi"
	dashboard.city_picker.item_selected.emit(2)
	_press(dashboard, "Yeni oyun başlat")
	await get_tree().process_frame
	check(dashboard.initialized and Enterprise.player == "Deniz" and City.selected == "izmir", "2B başlangıç formu")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "oyunun ana ses kanalı kapalı")
	check(Gym.installed.size() == 2 and GameState.money == City.start_money(), "başlangıç sermayesi ve salon")
	check(dashboard.find_children("*", "Node3D", true, false).is_empty(), "aktif sahne tamamen 2B")
	_press(dashboard, "Günü kapat ve ilerlet")
	check(Clock.day == 2 and int(Enterprise.daily_report.day) == 1, "düğme bir tam gün ilerletti")
	check(Enterprise.daily_report.net == Enterprise.daily_report.income - Enterprise.daily_report.expense, "gün raporu tutarlı")
	GameState.money = 1500000
	check(Members.set_plan_price("aylik", 700) and Members.price_for("aylik") == 700, "paket fiyatı")
	check(Gym.buy_mobile("bench") and Gym.installed.size() == 3, "2B ekipman satın alma")
	check(Balance.car_ids().size() >= 50 and VehicleTrade.unlock(), "araç kataloğu ve galeri")
	var first: Dictionary = VehicleTrade.listings[0]
	var id := int(first.id)
	check(VehicleTrade.run_expertise(id) and VehicleTrade.buy(id), "ekspertiz ve satın alma")
	check(not VehicleTrade.buy(id) and VehicleTrade.inventory.size() == 1, "çift satın alma engeli")
	VehicleTrade.set_ask(0, VehicleTrade.suggested_price(0))
	VehicleTrade.inventory[0].buyer_offer = int(VehicleTrade.inventory[0].ask)
	check(VehicleTrade.accept_buyer(0) and VehicleTrade.inventory.is_empty(), "gerçek alıcı teklifi ve maliyet")
	check(Contractor.unlock() and Contractor.buy_land("cesme") and Contractor.buy_land("sanayi"), "iki bağımsız arsa")
	check(Contractor.start_project("cesme", "villa") and Contractor.start_project("sanayi", "is_merkezi"), "eşzamanlı şantiye")
	check(RealEstate.buy("daire") and RealEstate.list_rent("daire", 220), "kiracı ilanı")
	check(Enterprise.open_branch("bursa") and Enterprise.transfer(0, 2500) and Enterprise.hire_manager(0), "şube sermayesi ve yönetici")
	for i in range(12):
		Enterprise.advance_day()
	check(RealEstate.daily_rent() == 220, "kiracı ve kira tahsilatı")
	check(int(Contractor.projects[0].days_done) > 0 and int(Contractor.projects[1].days_done) > 0, "iki proje ilerliyor")
	check(Enterprise.branches[0].members > 0, "şube günlük simülasyonu")
	for side in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(480, 800)]:
		get_window().size = side
		await get_tree().process_frame
		check(get_window().size == side, "test penceresi %dx%d" % [side.x, side.y])
		for page in range(4):
			dashboard.tab = page
			for market in (range(3) if page == 2 else [0]):
				dashboard.market = market
				dashboard.render()
				await get_tree().process_frame
				await get_tree().process_frame
				check(dashboard.body.size.x <= dashboard.scroller.size.x + 1.0, "%dx%d / sayfa %d-%d" % [side.x, side.y, page, market])
	Enterprise.light = true
	check(SaveManager.save_game(false), "v4 kayıt yazıldı")
	Enterprise.reset()
	check(SaveManager.load_game() and Enterprise.light and Enterprise.branches.size() == 1 and Members.price_for("aylik") == 700, "v4 kayıt geri geldi")
	var legacy := SaveManager.build_payload()
	legacy.version = 3
	legacy.erase("enterprise")
	legacy.world = {"legacy_marker": true}
	check(SaveManager.apply_payload(legacy) and RealEstate.count("daire") == 1 and not Enterprise.active(), "v3 kayda geriye dönük destek")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "eski kayıt sesi açmıyor")
	check(bool(SaveManager.build_payload().world.get("legacy_marker", false)), "eski dünya verisi kayıtta korundu")
	dashboard._continue_game()
	check(Enterprise.active() and GameState.money > 0 and Contractor.projects.size() == 2, "v3 kayıt 2B akışa taşındı")
	GameState.money = 0
	Enterprise._charge(100, "salon", "test")
	check(GameState.money == 0 and Enterprise.arrears == 100, "negatif bakiye yerine borç")
	check(Enterprise.new_game("Ada", "Yeni Grup", "konya") and Enterprise.branches.is_empty()
		and Contractor.projects.is_empty() and RealEstate.total_owned() == 0 and Enterprise.arrears == 0
		and VehicleTrade.inventory.is_empty() and Clock.day == 1, "yeni oyun tüm işletme verisini sıfırladı")
	SaveManager.delete_save()
	print("SUMMARY | checks=%d failures=%d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func _press(dashboard: Node, title: String) -> void:
	for button in dashboard.find_children("*", "Button", true, false):
		if button.text == title:
			button.pressed.emit()
			return
	check(false, "düğme bulunamadı: " + title)
