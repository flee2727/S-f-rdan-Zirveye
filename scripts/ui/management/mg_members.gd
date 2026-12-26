extends "res://scripts/ui/management/mg_panel_base.gd"
## Üyeler paneli: kayıt, aidat, pazarlama, üye listesi.

func refresh() -> void:
	clear()
	var cap := Members.capacity()
	var active := Members.active_count()
	var sat := Members.satisfaction()
	var daily_in := Members.projected_daily_income()
	var daily_out := Members.projected_daily_cost()
	var net := daily_in - daily_out

	_add_salon_card()

	var summary := card("Salon Durumu", "Üyeler geldikçe günlük gelir artar; kapasite ve memnuniyet sınırı belirler.")
	kv(summary, "Aktif üye", "%d / %d" % [active, cap])
	bar_in(summary, Members.occupancy() * 100.0, UITheme.ACCENT_SOFT)
	kv(summary, "Memnuniyet", "%d / 100" % int(round(sat)),
		UITheme.OK if sat >= 60.0 else (UITheme.ACCENT if sat >= 45.0 else UITheme.BAD))
	bar_in(summary, sat, UITheme.OK if sat >= 60.0 else (UITheme.ACCENT if sat >= 45.0 else UITheme.BAD))
	kv(summary, "Günlük gelir", UITheme.money(daily_in), UITheme.OK)
	kv(summary, "Günlük gider", "-" + UITheme.money(daily_out), UITheme.BAD)
	kv(summary, "Günlük net", UITheme.money(net), UITheme.OK if net >= 0 else UITheme.BAD)

	var fee_card := card("Aidat ve Pazarlama", "Aidatı yükseltirsen gelir artar ama memnuniyet düşer.")
	kv(fee_card, "Aylık aidat", UITheme.money(Members.monthly_fee))
	var fee_row := HBoxContainer.new()
	fee_row.add_theme_constant_override("separation", 8)
	fee_card.add_child(fee_row)
	for spec in [
		{"text": "-250", "callback": _lower_fee},
		{"text": "+250", "callback": _raise_fee},
	]:
		var button := UITheme.make_button(String(spec["text"]), 17)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(spec["callback"])
		fee_row.add_child(button)
	kv(fee_card, "Pazarlama seviyesi", "%d / %d" % [Members.marketing, Balance.MARKETING_MAX])
	var ad_button := UITheme.make_button("Reklam Ver (-%s)" % UITheme.money(Members.marketing_cost()), 17, true)
	ad_button.disabled = Members.marketing >= Balance.MARKETING_MAX
	ad_button.pressed.connect(_buy_marketing)
	fee_card.add_child(ad_button)

	var prospect_card := card("Potansiyel Üyeler", "Bugün gelen adaylar. Kayıt ücreti peşin tahsil edilir.")
	if Members.prospects.is_empty():
		prospect_card.add_child(UITheme.make_label("Bugün yeni aday yok. İtibar ve reklamla akış artar.", 15, UITheme.TEXT_DIM))
	for i in range(Members.prospects.size()):
		var prospect: Dictionary = Members.prospects[i]
		var plan_id := String(prospect.get("plan", "aylik"))
		var fee := Balance.plan_fee(plan_id, Members.monthly_fee)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var label := UITheme.make_label("%s · %s · %s" % [
			String(prospect.get("name", "")), Balance.plan_data(plan_id).get("name", plan_id), UITheme.money(fee),
		], 16, UITheme.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		line.add_child(label)
		var join := UITheme.make_button("Kayıt", 16)
		join.custom_minimum_size = Vector2(92.0, 44.0)
		join.pressed.connect(_sign_up.bind(i))
		line.add_child(join)
		var skip := UITheme.make_button("Geç", 16)
		skip.custom_minimum_size = Vector2(74.0, 44.0)
		skip.pressed.connect(_skip.bind(i))
		line.add_child(skip)
		prospect_card.add_child(line)

	var list_card := card("Üyeler (%d)" % Members.active_count())
	if Members.list.is_empty():
		list_card.add_child(UITheme.make_label("Henüz üye yok. Yukarıdaki adayları kaydet.", 15, UITheme.TEXT_DIM))
	for member in Members.list:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var info := UITheme.make_label("%s · %s · %d. gün" % [
			String(member.get("name", "")),
			Balance.plan_data(String(member.get("plan", "aylik"))).get("name", "Aylık"),
			int(member.get("end_day", 0)),
		], 16, UITheme.TEXT)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.clip_text = true
		line.add_child(info)
		var cancel := UITheme.make_button("İptal", 15)
		cancel.custom_minimum_size = Vector2(86.0, 42.0)
		cancel.pressed.connect(_cancel.bind(int(member.get("id", 0))))
		line.add_child(cancel)
		list_card.add_child(line)


## Salon kimliği: isim, açık/kapalı ve temizlik. Kapalı salon gelir üretmez, kirlilik memnuniyeti düşürür.
func _add_salon_card() -> void:
	var box := card("Salonunu Yönet", "İsim ver, aç/kapat, temizle. Kirli salon üye kaybettirir.")
	kv(box, "Salon adı", Gym.gym_name)
	kv(box, "Durum", "Açık · müşteri geliyor" if Gym.is_open else "Kapalı · gelir yok",
			UITheme.OK if Gym.is_open else UITheme.BAD)
	var clean := Gym.cleanliness
	kv(box, "Temizlik", "%d / 100" % int(round(clean)),
			UITheme.OK if clean >= 60.0 else (UITheme.ACCENT if clean >= 35.0 else UITheme.BAD))
	bar_in(box, clean, UITheme.OK if clean >= 60.0 else (UITheme.ACCENT if clean >= 35.0 else UITheme.BAD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var name_input := LineEdit.new()
	name_input.text = Gym.gym_name
	name_input.max_length = 28
	name_input.placeholder_text = "Salon adı (3-28 karakter)"
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_input.custom_minimum_size = Vector2(0.0, 46.0)
	name_input.add_theme_font_size_override("font_size", 17)
	row.add_child(name_input)
	var rename_button := UITheme.make_button("Adı Kaydet", 16, true)
	rename_button.custom_minimum_size = Vector2(130.0, 46.0)
	rename_button.pressed.connect(_rename_salon.bind(name_input))
	row.add_child(rename_button)
	var cost := Gym.clean_cost()
	inline_buttons([
		{"text": "Salon Kapat" if Gym.is_open else "Salonu Aç", "callback": _toggle_open},
		{"text": "Temizle" if cost <= 0 else "Temizle (%s)" % UITheme.money(cost),
			"callback": _clean_salon, "primary": true, "disabled": cost > 0 and not GameState.can_afford(cost)},
	], box)
	if not Gym.is_open:
		note("Salon kapalıyken aidat geliri durur ama kira ve maaşlar işlemeye devam eder.", UITheme.ACCENT)

func _rename_salon(input: LineEdit) -> void:
	Gym.rename_gym(input.text)
	refresh()

func _toggle_open() -> void:
	Gym.set_open_state(not Gym.is_open)
	refresh()

func _clean_salon() -> void:
	Gym.clean()
	refresh()

func _raise_fee() -> void:
	Members.set_fee(Members.monthly_fee + 250)
	refresh()

func _lower_fee() -> void:
	Members.set_fee(Members.monthly_fee - 250)
	refresh()

func _buy_marketing() -> void:
	if Members.upgrade_marketing():
		refresh()

func _sign_up(index: int) -> void:
	Members.sign_up(index)
	refresh()

func _skip(index: int) -> void:
	Members.skip_prospect(index)
	refresh()

func _cancel(id: int) -> void:
	Members.cancel_member(id)
	refresh()
