extends "res://scripts/ui/management/mg_panel_base.gd"
## İşletmeler paneli: salon genişletme, şehir işletmeleri, inşaat projeleri ve emlak.

func refresh() -> void:
	clear()
	var expand_cost := _expand_cost()
	var expand := card("Salon Genişletme", "Her ek alan bir ekipman slotu ve 2 kişilik üye kapasitesi açar.")
	kv(expand, "Slot", "%d / %d dolu" % [Gym.used_slots(), Gym.slots()])
	kv(expand, "Maliyet", UITheme.money(expand_cost))
	inline_buttons([{
		"text": "Alan Aç (%s)" % UITheme.money(expand_cost),
		"primary": true,
		"callback": _expand,
		"disabled": not GameState.can_afford(expand_cost),
	}])

	for id in Balance.business_ids():
		var key := String(id)
		if key == "gym":
			continue
		var data := Balance.business_data(key)
		var box := card(String(data.get("name", key)), String(data.get("desc", "")))
		kv(box, "Günlük gelir", "+" + UITheme.money(int(data.get("daily_income", 0))), UITheme.OK)
		kv(box, "Açılış maliyeti", UITheme.money(int(data.get("cost", 0))))
		kv(box, "Gereken itibar", "%.0f" % float(data.get("reputation_required", 0.0)))
		if Business.is_unlocked(key):
			kv(box, "Durum", "Açık", UITheme.OK)
		else:
			inline_buttons([{
				"text": "İşletmeyi Aç",
				"primary": true,
				"callback": _open_business.bind(key),
				"disabled": not bool(Business.can_unlock(key).get("ok", false)),
			}])

	var build := card("İnşaat Projeleri", "İnşaat günler sürer; tamamlanınca kalıcı bonus verir.")
	if Construction.is_busy():
		kv(build, "Sürmekte", Construction.active_name())
		kv(build, "Kalan gün", "%d" % Construction.days_left)
		bar_in(build, Construction.progress_ratio() * 100.0, UITheme.ACCENT_SOFT)
	for id in Balance.construction_ids():
		var key := String(id)
		var data := Balance.construction_data(key)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var status := "Tamam" if Construction.is_built(key) else ("Sürüyor" if Construction.is_active(key) else UITheme.money(int(data.get("cost", 0))))
		var label := UITheme.make_label("%s · %s" % [data.get("name", key), status], 16,
			UITheme.OK if Construction.is_built(key) else UITheme.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		line.add_child(label)
		var button := UITheme.make_button("Başlat", 15)
		button.custom_minimum_size = Vector2(96.0, 42.0)
		button.disabled = Construction.is_built(key) or Construction.is_busy()
		button.pressed.connect(_start_construction.bind(key))
		line.add_child(button)
		build.add_child(line)

	var estate := card("Emlak", "Mülk al, kiraya ver. Günlük kira kasaya girer.")
	kv(estate, "Sahip olunan", "%d mülk" % RealEstate.total_owned())
	kv(estate, "Günlük kira", "+" + UITheme.money(RealEstate.daily_rent()), UITheme.OK)
	kv(estate, "Portföy değeri", UITheme.money(RealEstate.portfolio_value()))
	for id in Balance.PROPERTIES.keys():
		var key := String(id)
		var data := Balance.property_data(key)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var label := UITheme.make_label("%s · %d/%d · %s" % [
			data.get("name", key), RealEstate.count(key), int(data.get("max", 0)), UITheme.money(int(data.get("price", 0))),
		], 16, UITheme.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		line.add_child(label)
		var buy := UITheme.make_button("Al", 15)
		buy.custom_minimum_size = Vector2(76.0, 42.0)
		buy.disabled = not bool(RealEstate.can_buy(key).get("ok", false))
		buy.pressed.connect(_buy_property.bind(key))
		line.add_child(buy)
		estate.add_child(line)

func _expand_cost() -> int:
	return 2500 + Gym.slots_extra * 2500

func _expand() -> void:
	var cost := _expand_cost()
	if not GameState.spend(cost):
		Events.toast.emit(Loc.t("toast_no_money"))
		return
	Gym.add_slot(1)
	Events.toast.emit("Salon büyüdü: yeni ekipman slotu açıldı.")
	refresh()

func _open_business(id: String) -> void:
	Business.unlock(id)
	refresh()

func _start_construction(id: String) -> void:
	Construction.start(id)
	refresh()

func _buy_property(id: String) -> void:
	RealEstate.buy(id)
	refresh()
