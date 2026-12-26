extends "res://scripts/ui/management/mg_panel_base.gd"
## İnşaat paneli: arsa alımı, proje seçimi, aşamalı inşaat, daire satışı ve kiralama.

func refresh() -> void:
	clear()
	if not Contractor.is_unlocked():
		_locked_view()
		return
	_summary_view()
	for land_id in Balance.land_ids():
		_land_view(String(land_id))

func _locked_view() -> void:
	var box := card("Müteahhitlik Ofisi", "Arsa alıp bina dikmek büyük sermaye ister; kâr da büyüktür.")
	kv(box, "Ofis açılışı", UITheme.money(Balance.CONTRACTOR_OPEN_COST))
	kv(box, "Kasa", UITheme.money(GameState.money),
			UITheme.OK if GameState.can_afford(Balance.CONTRACTOR_OPEN_COST) else UITheme.BAD)
	note("Arsa → proje → inşaat → daire satışı veya kiralama sırasıyla ilerler. Aynı anda tek şantiye yürür.")
	inline_buttons([{
		"text": "Ofisi Aç (%s)" % UITheme.money(Balance.CONTRACTOR_OPEN_COST),
		"callback": _unlock,
		"primary": true,
		"disabled": not GameState.can_afford(Balance.CONTRACTOR_OPEN_COST),
	}], box)

func _summary_view() -> void:
	var box := card("Müteahhitlik Durumu", "Tamamlanan binaların dairelerini satabilir veya kiraya verebilirsin.")
	kv(box, "Toplam yatırım", UITheme.money(Contractor.total_invested()), UITheme.TEXT_DIM)
	kv(box, "Satış geliri", UITheme.money(Contractor.total_revenue()), UITheme.OK)
	kv(box, "Elde kalan daire değeri", UITheme.money(Contractor.portfolio_value()))
	kv(box, "Günlük kira geliri", UITheme.money(Contractor.daily_rent_income()), UITheme.OK)
	kv(box, "Satılan daire", "%d · kirada %d" % [Contractor.sold_units(), Contractor.rented_units()])
	var active := Contractor.active_project()
	if not active.is_empty():
		kv(box, "Aktif şantiye", Contractor.project_title(active), UITheme.ACCENT)
		kv(box, "Aşama", "%s · %d/%d gün" % [
			Contractor.stage_label(active), int(active.get("days_done", 0)), int(active.get("days_total", 0)),
		])
		bar_in(box, Contractor.progress_ratio(active) * 100.0, UITheme.ACCENT)
	else:
		note("Şu anda yürüyen şantiye yok.")

func _land_view(land_id: String) -> void:
	var data := Balance.land_data(land_id)
	if data.is_empty():
		return
	var owned := Contractor.land_owned(land_id)
	var box := card(String(data.get("name", land_id)), "%s · %d m² · %s" % [
		String(data.get("zone", "")), int(data.get("area", 0)), String(data.get("desc", "")),
	])
	var project := Contractor.find_project(land_id)
	if not owned:
		kv(box, "Fiyat", UITheme.money(int(data.get("price", 0))))
		var projects: Array = []
		for project_id in Balance.land_projects(land_id):
			projects.append(String(Balance.project_data(String(project_id)).get("name", project_id)))
		kv(box, "Uygun projeler", ", ".join(projects), UITheme.TEXT_DIM)
		inline_buttons([{
			"text": "Arsayı Al (%s)" % UITheme.money(int(data.get("price", 0))),
			"callback": _buy_land.bind(land_id),
			"primary": true,
			"disabled": not GameState.can_afford(int(data.get("price", 0))),
		}], box)
		return
	if String(project.get("project_id", "")).is_empty():
		kv(box, "Durum", "Arsa senin. Proje seç.", UITheme.ACCENT)
		for project_id in Balance.land_projects(land_id):
			var project_data := Balance.project_data(String(project_id))
			var line := VBoxContainer.new()
			line.add_theme_constant_override("separation", 2)
			box.add_child(line)
			line.add_child(UITheme.make_label(String(project_data.get("name", project_id)), 16, UITheme.TEXT))
			kv(line, "Maliyet", UITheme.money(int(project_data.get("cost", 0))), UITheme.TEXT_DIM)
			kv(line, "Süre", "%d gün" % int(project_data.get("days", 0)))
			kv(line, "Daire", "%d × %s" % [
				int(project_data.get("units", 0)), UITheme.money(int(project_data.get("unit_value", 0))),
			])
			kv(line, "Beklenen satış", UITheme.money(int(project_data.get("units", 0)) * int(project_data.get("unit_value", 0))), UITheme.OK)
			kv(line, "Daire kirası", "%s / gün" % UITheme.money(int(project_data.get("unit_rent", 0))))
			var busy := not Contractor.active_project().is_empty()
			inline_buttons([{
				"text": "Projeyi Başlat",
				"callback": _start_project.bind(land_id, String(project_id)),
				"primary": true,
				"disabled": busy or not GameState.can_afford(int(project_data.get("cost", 0))),
			}], line)
		if not Contractor.active_project().is_empty():
			note("Başka bir şantiye yürüyor; önce onun bitmesini bekle.")
		return
	if not Contractor.is_completed(project):
		kv(box, "Proje", Contractor.project_title(project), UITheme.TEXT)
		kv(box, "Aşama", Contractor.stage_label(project), UITheme.ACCENT)
		kv(box, "Kalan gün", "%d" % (int(project.get("days_total", 0)) - int(project.get("days_done", 0))))
		bar_in(box, Contractor.progress_ratio(project) * 100.0, UITheme.ACCENT)
		return
	kv(box, "Proje", "%s · tamamlandı" % Contractor.project_title(project), UITheme.OK)
	var project_index := Contractor.projects.find(project)
	var units := Contractor.units_of(project_index)
	for unit_index in range(units.size()):
		var unit: Dictionary = units[unit_index]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var status := String(unit.get("status", "sahip"))
		var info := UITheme.make_label("Daire %d · %s · %s" % [
			int(unit.get("no", 0)), Contractor.unit_status_label(status), UITheme.money(int(unit.get("value", 0))),
		], 16, UITheme.TEXT_DIM if status != "sahip" else UITheme.TEXT)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.clip_text = true
		line.add_child(info)
		if status == "sahip":
			var sell_button := UITheme.make_button("Sat", 15, true)
			sell_button.custom_minimum_size = Vector2(80.0, 42.0)
			sell_button.pressed.connect(_sell_unit.bind(project_index, unit_index))
			line.add_child(sell_button)
			var rent_button := UITheme.make_button("Kiraya Ver", 15)
			rent_button.custom_minimum_size = Vector2(120.0, 42.0)
			rent_button.pressed.connect(_rent_unit.bind(project_index, unit_index))
			line.add_child(rent_button)
		box.add_child(line)
	var profit := int(project.get("revenue", 0)) - int(project.get("cost", 0))
	kv(box, "Proje kâr/zarar", ("+" if profit >= 0 else "") + UITheme.money(profit),
			UITheme.OK if profit >= 0 else UITheme.BAD)

func _unlock() -> void:
	Contractor.unlock()
	refresh()

func _buy_land(land_id: String) -> void:
	Contractor.buy_land(land_id)
	refresh()

func _start_project(land_id: String, project_id: String) -> void:
	Contractor.start_project(land_id, project_id)
	refresh()

func _sell_unit(project_index: int, unit_index: int) -> void:
	Contractor.sell_unit(project_index, unit_index)
	refresh()

func _rent_unit(project_index: int, unit_index: int) -> void:
	Contractor.rent_unit(project_index, unit_index)
	refresh()
