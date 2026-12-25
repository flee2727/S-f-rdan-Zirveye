extends "res://scripts/ui/management/mg_panel_base.gd"
## Personel paneli: işe alma, maaş yükü ve etkileri.

func refresh() -> void:
	clear()
	var summary := card("Personel", "Maaşlar her gün otomatik düşer. Ödeyemezsen ekip dağılır.")
	kv(summary, "Çalışan", "%d kişi" % Staff.hired.size())
	kv(summary, "Günlük maaş", "-" + UITheme.money(Staff.daily_wages()), UITheme.BAD)
	kv(summary, "Gelir bonusu", "+%d%%" % int(round(Staff.income_bonus() * 100.0)), UITheme.OK)
	kv(summary, "İtibar bonusu", "+%.1f" % Staff.reputation_bonus())

	for id in Balance.staff_ids():
		var key := String(id)
		var data := Balance.staff_data(key)
		var box := card(String(data.get("name", key)), String(data.get("desc", "")))
		kv(box, "Maaş", UITheme.money(int(data.get("daily_wage", 0))) + " / gün")
		kv(box, "İşe alım", UITheme.money(int(data.get("hire_cost", 0))))
		if Staff.is_hired(key):
			kv(box, "Durum", "Çalışıyor", UITheme.OK)
			inline_buttons([{"text": "İşten Çıkar", "callback": _fire.bind(key)}])
		else:
			inline_buttons([{
				"text": "İşe Al (%s)" % UITheme.money(int(data.get("hire_cost", 0))),
				"primary": true,
				"callback": _hire.bind(key),
				"disabled": not GameState.can_afford(int(data.get("hire_cost", 0))),
			}])

func _hire(id: String) -> void:
	Staff.hire(id)
	refresh()

func _fire(id: String) -> void:
	Staff.hired.erase(id)
	Events.staff_left.emit(id)
	Events.toast.emit("Personel ayrıldı.")
	refresh()
