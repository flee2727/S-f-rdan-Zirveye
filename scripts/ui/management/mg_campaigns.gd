extends "res://scripts/ui/management/mg_panel_base.gd"
## Kampanya paneli (Aşama 10): süreli pazarlama kampanyaları, etkileri ve aktif kampanyalar.

func refresh() -> void:
	clear()

	var summary := card("Kampanya Durumu",
		"Kampanya parayla başlatılır, günler geçtikçe etkisi azalır. Aday akışı ve üye harcaması birlikte değişir.")
	kv(summary, "Aktif kampanya", "%d" % Campaign.active.size())
	kv(summary, "Aday akış bonusu", "+%d%%" % int(round(Campaign.demand_bonus() * 100.0)),
		UITheme.OK if Campaign.demand_bonus() > 0.0 else UITheme.TEXT_DIM)
	kv(summary, "Üye harcama çarpanı", "×%.2f" % Campaign.spend_multiplier(),
		UITheme.OK if Campaign.spend_multiplier() >= 1.0 else UITheme.ACCENT)
	kv(summary, "Kampanyalara harcanan", UITheme.money(Campaign.total_spent))
	if Campaign.active.is_empty():
		summary.add_child(UITheme.make_label("Şu anda kampanya yok. Aşağıdan bir kampanya başlat.",
			15, UITheme.TEXT_DIM))

	if not Campaign.active.is_empty():
		var running := card("Süren Kampanyalar", "Bitmesini istersen durdurabilirsin; ödenen ücret geri gelmez.")
		for entry in Campaign.active:
			var id := String(entry.get("id", ""))
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 8)
			var info := UITheme.make_label("%s · %d gün kaldı" % [Campaign.label(id), int(entry.get("days_left", 0))],
				17, UITheme.TEXT)
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.clip_text = true
			line.add_child(info)
			var stop_button := UITheme.make_button("Durdur", 15)
			stop_button.custom_minimum_size = Vector2(96.0, 42.0)
			stop_button.pressed.connect(_stop.bind(id))
			line.add_child(stop_button)
			running.add_child(line)

	var list := card("Kampanya Listesi", "Her kampanyanın bir bedeli, süresi ve etkisi var.")
	for id in Balance.campaign_ids():
		var key := String(id)
		var data := Balance.campaign_data(key)
		var box := card(String(data.get("name", key)), String(data.get("desc", "")))
		kv(box, "Bedel", UITheme.money(int(data.get("cost", 0))))
		kv(box, "Süre", "%d gün" % int(data.get("days", 0)))
		kv(box, "Aday akışı", "+%d%%" % int(round(float(data.get("demand", 0.0)) * 100.0)), UITheme.OK)
		kv(box, "Üye harcaması", "×%.2f" % float(data.get("spend", 1.0)),
			UITheme.OK if float(data.get("spend", 1.0)) >= 1.0 else UITheme.ACCENT)
		if float(data.get("reputation", 0.0)) > 0.0:
			kv(box, "İtibar", "+%.1f" % float(data.get("reputation", 0.0)), UITheme.OK)
		if Campaign.is_active(key):
			kv(box, "Durum", "Sürüyor (%d gün)" % Campaign.days_left(key), UITheme.OK)
		else:
			var check := Campaign.can_start(key)
			var reason := ""
			if not bool(check["ok"]):
				reason = "Yetersiz kasa" if String(check["reason"]) == "money" else "Uygun değil"
			inline_buttons([{
				"text": "Başlat (%s)" % UITheme.money(int(data.get("cost", 0))),
				"primary": true,
				"callback": _start.bind(key),
				"disabled": not bool(check["ok"]),
			}], box)
			if reason != "":
				box.add_child(UITheme.make_label(reason, 14, UITheme.BAD))

func _start(id: String) -> void:
	if Campaign.start(id):
		refresh()

func _stop(id: String) -> void:
	Campaign.stop(id)
	refresh()
