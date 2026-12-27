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
	get_window().size = Vector2i(420, 840)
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
	var before_cards := SaveManager.build_payload()
	dashboard.tab = 1
	dashboard.render()
	await get_tree().process_frame
	dashboard._batch_arrivals(true, true)
	dashboard._batch_arrivals(true, false)
	var before_notice: int = dashboard.activity.size()
	check(dashboard.status.text.is_empty() and dashboard.activity.size() == before_notice, "otomatik gelişler ekranı kaplamıyor")
	dashboard._flush_arrivals()
	check(dashboard.activity.size() == before_notice + 1 and String(dashboard.activity.back()).contains("2 yeni salon başvurusu"),
		"başvuru ve alıcı gelişleri tek satıra toplandı")
	_press(dashboard, "İlk üyeyi kaydet")
	await get_tree().process_frame
	check(Enterprise.plan.salon_steps == ["welcome"] and Members.active_count() == 1, "ilk hedef gerçekten üye kaydı yapar")
	_press(dashboard, "Ekipman mağazasını aç")
	await get_tree().process_frame
	_press(dashboard, "Yeni " + String(Balance.equipment_data("bench").name))
	_press(dashboard, "Satın al ve kur  ·  " + dashboard.price(Market.price_of("bench")))
	await get_tree().process_frame
	check(Enterprise.plan.salon_steps.has("equip") and Gym.installed.size() == 3, "ekipman hedefi mağazadan kurulumla tamamlanır")
	_press(dashboard, "İlk günü kapat")
	await get_tree().process_frame
	check(Enterprise.plan.salon_steps.size() == 3 and Clock.day == 2 and dashboard.tab == 0, "üçüncü hedef ilk rapora götürür")
	check(SaveManager.load_game() and Enterprise.plan.salon_steps.size() == 3, "ilk hedefler kaydedilip yüklenir")
	check(SaveManager.apply_payload(before_cards), "açılış adımlarından önceki veri geri yüklendi")
	dashboard.cards.selection.clear()
	dashboard.toast_queue.clear()
	dashboard.toast_timer.stop()
	dashboard.status.text = ""
	var gym_count := Members.prospects.size()
	var gym_cash := GameState.money
	check(not Members.advance_prospect_time(Members.PROSPECT_INTERVAL - 1.0) and Members.prospects.size() == gym_count,
		"süre dolmadan aday gelmez")
	check(Members.advance_prospect_time(1.0) and Members.prospects.size() == gym_count + 1
		and Clock.day == 1 and GameState.money == gym_cash, "salon başvurusu ücretsiz ve gün değişmeden gelir")
	SaveManager.apply_payload(before_cards)
	dashboard.tab = 1
	dashboard.render()
	await get_tree().process_frame
	await get_tree().process_frame
	_press(dashboard, "Üyelik başvuruları")
	check(_button(dashboard, "Aylık üyelik adayı çağır · " + dashboard.price(250)) == null,
		"başvurular kartında ücretli aday düğmesi yok")
	check(dashboard.body.find_children("*", "OptionButton", true, false).is_empty(), "salonda açılır menü yok")
	check(_button(dashboard, "Fiyatı kaydet") == null and _button(dashboard, "Antrenör") == null, "paket ve personel ayrıntıları kapalı başlıyor")
	_press(dashboard, "3 Aylık")
	check(dashboard.cards.selection.get("gym_plans") == "uc_aylik" and _button(dashboard, "Fiyatı kaydet") != null, "üç aylık kart kendi düzenleyicisini açıyor")
	_press(dashboard, "Yıllık")
	await get_tree().process_frame
	check(not _button(dashboard, "3 Aylık").button_pressed and _button(dashboard, "Yıllık").button_pressed, "aynı anda yalnız seçilen paket açık")
	var inputs: Array[Node] = dashboard.body.find_children("*", "LineEdit", true, false)
	check(inputs.size() == 1 and inputs[0].text == str(Members.price_for("yillik")), "yıllık editör mevcut fiyatı gösteriyor")
	if not inputs.is_empty():
		inputs[0].text = "14500"
		_press(dashboard, "Fiyatı kaydet")
	await get_tree().process_frame
	check(Members.price_for("yillik") == 14500 and Members.price_for("uc_aylik") == Balance.plan_fee("uc_aylik", Members.monthly_fee),
		"yıllık fiyat değişikliği diğer pakete dokunmuyor")
	_press(dashboard, "Personel")
	check(_button(dashboard, "Antrenör") != null and _button(dashboard, "Ekipman satın al") == null, "personel kartı yalnız kendi ayrıntısını açıyor")
	_press(dashboard, "Ekipman")
	await get_tree().process_frame
	check(_button(dashboard, "Antrenör") == null and _button(dashboard, "Ekipman satın al") != null, "başka bölüme geçince personel ayrıntıları kapanıyor")
	check(SaveManager.apply_payload(before_cards), "kart testleri sonrası başlangıç kaydı geri yükleniyor")
	dashboard.cards.selection.clear()
	dashboard.tab = 0
	dashboard.render()
	await get_tree().process_frame
	dashboard.tab = 2
	dashboard.render()
	await get_tree().process_frame
	var sample: Dictionary = VehicleTrade.listings[0]
	_press(dashboard, VehicleTrade.vehicle_label(sample))
	check(dashboard.cards.selection.get("vehicle_listing") == str(sample.id), "fotoğraflı araç kartı açıldı")
	check(VehicleTrade.buy(sample.id), "teslimat için araç alındı")
	var car: Dictionary = VehicleTrade.inventory[0]
	dashboard.render()
	await get_tree().process_frame
	check(VehicleTrade.delivery_price(car) == 0 and _button(dashboard, "Temizle · " + dashboard.price(300)) != null,
		"alıcı kartı eksik temizliği gösteriyor")
	_press(dashboard, "Temizle · " + dashboard.price(300))
	await get_tree().process_frame
	check(bool(car.detailed), "alıcı kartından araç hazırlanabiliyor")
	var forecast := VehicleTrade.preparation_outlook(car, VehicleTrade.current_request())
	check(int(forecast.prep) == 0 and int(forecast.quote) == VehicleTrade.delivery_price(car),
		"hazırlık tahmini gerçek alıcı fiyatıyla eşleşir")
	check(VehicleTrade.upcoming_request().client != VehicleTrade.current_request().client,
		"sıradaki alıcı ayrı ve önceden belirli")
	var quote := VehicleTrade.delivery_price(car)
	check(quote > 0 and not VehicleTrade.deliver(car.id, 0, quote) and not VehicleTrade.deliver(car.id, VehicleTrade.customer_id, quote + 1), "eski veya değiştirilmiş fiyat geçersiz")
	var prior := Ledger.entries.size()
	dashboard.render()
	await get_tree().process_frame
	_press(dashboard, "Alıcıya sat · " + dashboard.price(quote))
	await get_tree().process_frame
	var receipts := Ledger.entries.slice(prior).filter(func(row): return row.label == "Araç satışı")
	check(receipts.size() == 1 and receipts[0].amount == quote and VehicleTrade.realized_profit == quote - car.cost - 300, "teslimat tutarı ve temizlik dahil net kâr")
	check(not VehicleTrade.deliver(car.id, VehicleTrade.customer_id, quote) and not VehicleTrade.accept_buyer(0), "ikinci tahsilat engellendi")
	check(SaveManager.apply_payload(SaveManager.build_payload()) and VehicleTrade.delivery_price(car) == 0 and VehicleTrade.recent_sales.size() == 1, "gün sınırı ve makbuz kayıtta korunuyor")
	var customer := VehicleTrade.customer_id
	var cash := GameState.money
	check(VehicleTrade.call_next_customer(customer) and GameState.money == cash - VehicleTrade.CUSTOMER_EXPRESS_COST, "hızlandırma yalnızca oyun kasasından çekilir")
	check(not VehicleTrade.call_next_customer(customer), "eski alıcı düğmesi tekrar ücret alamaz")
	var next_customer := VehicleTrade.customer_id
	GameState.money = 0
	check(not VehicleTrade.call_next_customer(next_customer) and VehicleTrade.customer_id == next_customer and GameState.money == 0,
		"yetersiz bakiyede alıcı değişmez")
	check(SaveManager.apply_payload(before_cards) and VehicleTrade.recent_sales.is_empty(), "önceki kayıt satış defterini geri alıyor")
	dashboard.cards.selection.clear()
	dashboard.tab = 0
	dashboard.render()
	await get_tree().process_frame
	var entry: Dictionary = VehicleTrade.listings[0]
	var second_id := int(VehicleTrade.listings[1].id)
	check(not VehicleTrade.is_unlocked() and VehicleTrade.free_slots() == 1 and VehicleTrade.buy(int(entry.id)),
		"ilk gün başlangıç kasasıyla galerisiz araç alınır")
	check(not VehicleTrade.buy(second_id) and not VehicleTrade.expand(), "galerisiz stok bir araçla sınırlı")
	VehicleTrade.set_ask(0, roundi(VehicleTrade.suggested_price(0) * 0.90))
	var listed_car: Dictionary = VehicleTrade.inventory[0]
	var fair := VehicleTrade.suggested_price(0)
	var quick_price := roundi(fair * 0.93)
	var high_price := roundi(fair * 1.04)
	var quickly := VehicleTrade.listing_outlook(listed_car, quick_price)
	var high := VehicleTrade.listing_outlook(listed_car, high_price)
	check(quickly.chance > high.chance and quickly.high < high.high and int(high.net_high) == int(high.high) - int(listed_car.expenses),
		"fiyat seçimi teklif aralığını ve gelme ihtimalini değiştirir")
	check(VehicleTrade.listing_outlook(listed_car, 0).is_empty(), "geçersiz fiyatın önizlemesi yok")
	dashboard.tab = 2
	dashboard.render()
	await get_tree().process_frame
	_press(dashboard, VehicleTrade.vehicle_label(listed_car))
	_press(dashboard, "Satış fiyatını belirle")
	_press(dashboard, "Çabuk sat")
	_press(dashboard, "Satış ilanını yayınla")
	await get_tree().process_frame
	check(int(listed_car.ask) == quick_price and not listed_car.has("buyer_offer"), "hızlı fiyat gerçekten satış ilanını açar")
	listed_car.buyer_offer = int(quickly.low)
	VehicleTrade.set_ask(0, quick_price)
	check(int(listed_car.buyer_offer) == int(quickly.low), "değişmeyen fiyat bekleyen teklifi korur")
	listed_car.erase("buyer_offer")
	dashboard.tab = 0
	dashboard.render()
	await get_tree().process_frame
	var plan = Enterprise.plan
	var deal: Dictionary = plan.offers()[0]
	var before := GameState.money
	check(not plan.sign(deal.id, Clock.day - 1), "eskimiş teklif imzalanamaz")
	check(plan.sign(deal.id, Clock.day) and GameState.money == before - int(deal.cost), "imza maliyeti bir kez düşülür")
	check(not plan.sign(deal.id, Clock.day), "ikinci anlaşma aynı gün açılamaz")
	check(Members.sign_up(0), "yerel anlaşma için ilk üyelik")
	var payload := SaveManager.build_payload()
	check(SaveManager.apply_payload(payload) and Enterprise.plan.agreement.id == deal.id, "aktif anlaşma kayıtta korunuyor")
	dashboard.render()
	await get_tree().process_frame
	await get_tree().process_frame
	var scroller: ScrollContainer = dashboard.scroller
	var close_button: Button = _button(dashboard, "Günü kapat ve ilerlet")
	var start := close_button.get_global_rect().get_center()
	_touch(start, true)
	var swipe := InputEventScreenDrag.new()
	swipe.position = start - Vector2(0, 95)
	get_viewport().push_input(swipe, true)
	_touch(swipe.position, false)
	await get_tree().process_frame
	check(scroller.scroll_vertical > 0 and Clock.day == 1, "düğme üstünde kaydırma günü kapatmadı")
	scroller.scroll_vertical = 0
	await get_tree().process_frame
	start = close_button.get_global_rect().get_center()
	_touch(start, true)
	_touch(start, false)
	await get_tree().process_frame
	check(Enterprise.plan.fulfilled == 1 and Enterprise.plan.last_result.payout == deal.payment, "dokunuş günü kapattı ve anlaşma bir kez ödendi")
	check(Clock.day == 2 and int(Enterprise.daily_report.day) == 1, "düğme bir tam gün ilerletti")
	check(not Enterprise.daily_report.is_empty() and Enterprise.daily_report.net == Enterprise.daily_report.income - Enterprise.daily_report.expense, "gün raporu tutarlı")
	check(not VehicleTrade.inventory[0].has("buyer_offer"), "gün sonu araç teklifi üretmez")
	VehicleTrade.advance_customer_time(VehicleTrade.customer_remaining - 1.0)
	check(not VehicleTrade.inventory[0].has("buyer_offer"), "süre dolmadan araç teklifi gelmez")
	check(VehicleTrade.advance_customer_time(1.0) and Clock.day == 2, "süre dolunca gün değişmeden alıcı gelir")
	check(VehicleTrade.accept_buyer(0) and VehicleTrade.deals == 1 and VehicleTrade.inventory.is_empty(),
		"galerisiz ilan süre dolunca teklif alıyor ve satış sayılıyor")
	GameState.money = 1500000
	check(not VehicleTrade.unlock() and not Business.unlock("oto_galeri"), "sermaye tek başına galeri açmaz")
	for trade in range(2):
		var budget_listing: Dictionary = VehicleTrade.listings[0]
		check(VehicleTrade.buy(int(budget_listing.id)), "bireysel ticaret devam ediyor")
		VehicleTrade.set_ask(0, roundi(VehicleTrade.suggested_price(0) * 0.90))
		VehicleTrade.advance_customer_time(VehicleTrade.CUSTOMER_INTERVAL)
		check(VehicleTrade.accept_buyer(0), "galeri öncesi ikinci ve üçüncü alıcı işlemi")
	var cash_available := GameState.money
	GameState.money = Balance.GALLERY_OPEN_COST
	check(not VehicleTrade.unlock(), "açılış bedeli işletme rezervinin yerine geçmez")
	GameState.money = cash_available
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
	var project := Contractor.find_project("cesme")
	var cash_before_shift := GameState.money
	check(Contractor.run_extra_shift("cesme") and int(project.days_done) == 2 and
		GameState.money == cash_before_shift - Contractor.EXTRA_SHIFT_COST, "ek vardiya projeyi ilerletir ve bütçeye işler")
	check(not Contractor.run_extra_shift("cesme"), "aynı şantiyede ikinci vardiya alınamaz")
	check(RealEstate.buy("daire") and RealEstate.list_rent("daire", 220), "kiracı ilanı")
	var first_due := RealEstate.next_review_day("daire")
	var reference := RealEstate.rent_reference("daire")
	var fast_days := RealEstate.listing_wait_days("daire", roundi(reference * 0.9))
	var high_days := RealEstate.listing_wait_days("daire", roundi(reference * 1.2))
	check(first_due > Clock.day and high_days > fast_days and RealEstate.list_rent("daire", 220)
		and RealEstate.next_review_day("daire") == first_due, "kira stratejisi süreyi değiştirir, aynı fiyat tarihi korur")
	check(SaveManager.apply_payload(SaveManager.build_payload()) and RealEstate.next_review_day("daire") == first_due,
		"kiracı görüşme günü kayıtta korunuyor")
	var rental_listing := SaveManager.build_payload()
	check(RealEstate.cancel_rent_listing("daire") and RealEstate.next_review_day("daire") == 0
		and RealEstate.vacant_count("daire") == 1 and not RealEstate.cancel_rent_listing("daire"),
		"ilanda vazgeçmek mülkü veya kirayı değiştirmez")
	check(SaveManager.apply_payload(rental_listing), "kaldırma testinden önceki ilan geri geldi")
	var villa_quote := Contractor.project_outlook("cesme", "villa")
	check(int(villa_quote.units) == 2 and int(villa_quote.gross_sales) == 156000
		and int(villa_quote.land_and_build) > int(villa_quote.build), "proje karşılaştırması arsa ve brüt satışları hesaba katar")
	var city_quote := Enterprise.branch_city_outlook("bursa")
	check(city_quote.available and int(city_quote.opening) == Enterprise.branch_open_cost("bursa")
		and int(city_quote.daily) > 0 and int(city_quote.demand) > 0, "şehir rehberi gerçek açılış tutarını gösterir")
	var before_viewing := SaveManager.build_payload()
	var basic_quote := RealEstate.viewing_rent("daire", false)
	var premium_quote := RealEstate.viewing_rent("daire", true)
	var cash_before_lease := GameState.money
	check(premium_quote > basic_quote and not RealEstate.sign_viewing_lease("daire", true, premium_quote),
		"yüksek teklif tadilat olmadan açılamaz")
	check(RealEstate.sign_viewing_lease("daire", false, basic_quote) and RealEstate.daily_rent() == basic_quote
		and GameState.money == cash_before_lease, "anahtar tesliminde günlük kira kaydedilir, kasaya avans girmez")
	check(not RealEstate.sign_viewing_lease("daire", false, basic_quote), "dolu mülk tekrar kiralanamaz")
	check(SaveManager.apply_payload(before_viewing), "kiracı ziyareti testinden önceki kayıt dönüyor")
	check(Enterprise.open_branch("bursa") and Enterprise.transfer(0, 2500) and Enterprise.hire_manager(0), "şube sermayesi ve yönetici")
	for i in range(12):
		Enterprise.advance_day()
	check(RealEstate.daily_rent() == 220, "kiracı ve kira tahsilatı")
	check(int(Contractor.projects[0].days_done) > 0 and int(Contractor.projects[1].days_done) > 0, "iki proje ilerliyor")
	check(Enterprise.branches[0].members > 0, "şube günlük simülasyonu")
	var before_partnerships := SaveManager.build_payload()
	var budget := Enterprise.routine_costs()
	check(int(budget.rent) == Members.daily_rent() and int(budget.staff) == Staff.daily_wages()
		and int(budget.branches) > 0 and Enterprise.routine_cost_total() > Members.projected_daily_cost(),
		"kapanış bütçesi salon ve faaliyet giderlerini içeriyor")
	var sport_offer: Dictionary = Enterprise.plan.offers().filter(func(offer): return offer.id == "sports_day").front()
	check(not Enterprise.plan.sign(sport_offer.id, Clock.day - 1), "eski ortaklık teklifi imzalanamaz")
	dashboard.tab = 0
	dashboard.render()
	await get_tree().process_frame
	_press(dashboard, "Mahalle anlaşmaları")
	_press(dashboard, sport_offer.title)
	_press(dashboard, "Anlaşmayı imzala")
	await get_tree().process_frame
	check(Enterprise.plan.agreement.get("id") == "sports_day", "sektörler arası ortaklık ekrandan imzalanıyor")
	check(SaveManager.apply_payload(SaveManager.build_payload()) and Enterprise.plan.agreement.get("id") == "sports_day",
		"aktif ortaklık vadesiyle birlikte yükleniyor")
	Enterprise.plan.settle(int(sport_offer.due) - 1)
	check(not Enterprise.plan.agreement.is_empty(), "ortaklık vadesinden önce kapanmaz")
	Enterprise.plan.settle(int(sport_offer.due))
	check(not Enterprise.plan.last_result.success and String(Enterprise.plan.last_result.missing).contains("araç"),
		"gerekli araç elde yoksa hakediş çıkmaz")
	dashboard.cards.selection.clear()
	check(SaveManager.apply_payload(before_partnerships), "ortaklık örneği geri alındı")
	check(RealEstate.buy("dukkan") and RealEstate.open_gym(), "Çarşı Açılışı için kendi dükkânında şube")
	check(Staff.hire("trainer"), "ortaklık için antrenör tutuldu")
	var shop_matches := Enterprise.plan.offers().filter(func(offer): return offer.id == "shop_opening")
	check(shop_matches.size() == 1 and Enterprise.plan.sign("shop_opening", Clock.day), "Çarşı Açılışı imzalandı")
	var shop_due := int(Enterprise.plan.agreement.get("due", Clock.day))
	Enterprise.plan.settle(shop_due)
	check(Enterprise.plan.last_result.success and Enterprise.plan.completed_partnerships == ["shop_opening"],
		"emlak ve salon ortaklığı tamamlandı")
	var shop_cash := GameState.money
	Enterprise.plan.settle(shop_due)
	check(GameState.money == shop_cash and SaveManager.apply_payload(SaveManager.build_payload())
		and not Enterprise.plan.offers().any(func(offer): return offer.id == "shop_opening"),
		"yükleme sonrası tamamlanan ortaklık tekrar satılamaz")
	for i in range(6):
		Enterprise.advance_day()
		if Contractor.is_completed(Contractor.find_project("cesme")):
			break
	var villa_index := Contractor.projects.find(Contractor.find_project("cesme"))
	check(Contractor.rent_unit(villa_index, 0), "İlk Anahtar Teslimi için ilk birim kiralandı")
	check(Enterprise.plan.sign("first_keys", Clock.day), "emlak ve inşaat ortaklığı imzalandı")
	Enterprise.plan.settle(int(Enterprise.plan.agreement.get("due", Clock.day)))
	check(Enterprise.plan.last_result.success and Enterprise.plan.completed_partnerships.has("first_keys"),
		"kiralanan mülk ve daire ortaklığı kapatır")
	Enterprise.plan.track_growth()
	check(Enterprise.plan.growth_goals.has("first_build") and Enterprise.plan.growth_goals.has("first_lease")
		and Enterprise.plan.growth_goals.has("new_city") and Enterprise.plan.growth_goals.has("partnership"),
		"büyüme defteri gerçek işletme olaylarına göre tamamlanır")
	check(SaveManager.apply_payload(SaveManager.build_payload()) and Enterprise.plan.growth_goals.has("first_build")
		and Enterprise.plan.track_growth().is_empty(), "dönüm noktaları yüklenir ve tekrar bildirim üretmez")
	var fee := Contractor.lease_exit_cost(villa_index, 0)
	var exit_cash := GameState.money
	check(fee > 0 and Contractor.end_unit_lease(villa_index, 0)
		and GameState.money == exit_cash - fee and not Contractor.end_unit_lease(villa_index, 0),
		"kira feshi bir kez ücret alır ve birimi boşaltır")
	check(Contractor.sell_unit(villa_index, 0), "kira feshi sonrası daire yeniden satılabilir")
	check(SaveManager.apply_payload(before_partnerships), "önceki ekonomiye dönüldü")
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
	var fail_offer: Dictionary = Enterprise.plan.offers()[0]
	check(Enterprise.plan.week_until == 7 and Enterprise.plan.fulfilled == 0, "yeni kayıt haftayı ve anlaşmaları temizliyor")
	check(Enterprise.plan.sign(fail_offer.id, Clock.day), "başarısızlık senaryosu imzalandı")
	var cash_before_failure := GameState.money
	Enterprise.plan.settle(Clock.day)
	check(not Enterprise.plan.last_result.success and GameState.money == cash_before_failure, "eksik koşulda hakediş yok")
	check(not Enterprise.plan.sign(fail_offer.id, Clock.day), "teslimden sonra aynı günde yeniden imzalanamaz")
	Enterprise.plan.completed_goals = ["members", "deal", "equipment"]
	var cash_before_reward := GameState.money
	check(Enterprise.plan.claim() and not Enterprise.plan.claim()
		and GameState.money == cash_before_reward + Enterprise.plan.FIRST_WEEK_REWARD, "ilk hafta desteği bir kez alınıyor")
	SaveManager.delete_save()
	print("SUMMARY | checks=%d failures=%d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func _touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = pressed
	event.position = at
	get_viewport().push_input(event, true)

func _button(dashboard: Node, title: String) -> Button:
	for button in dashboard.find_children("*", "Button", true, false):
		if button.text == title:
			return button
	return null

func _press(dashboard: Node, title: String) -> void:
	var button := _button(dashboard, title)
	if button:
		button.pressed.emit()
	else:
		check(false, "düğme bulunamadı: " + title)
