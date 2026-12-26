extends "res://scripts/ui/management/mg_panel_base.gd"
## Finans paneli: günlük mali defter, gelir/gider kalemleri ve 14 günlük grafik.

const CHART_DAYS := 14

func refresh() -> void:
	clear()
	_add_career_card()
	_add_sector_card()

	var totals := _totals(CHART_DAYS)
	var summary := card("Finans Özeti", "Son %d günün toplamı." % CHART_DAYS)
	kv(summary, "Kasa", UITheme.money(GameState.money), UITheme.OK)
	kv(summary, "Toplam gelir", signed_money(int(totals["income"])), UITheme.OK)
	kv(summary, "Toplam gider", "-" + UITheme.money(int(totals["expense"])),
		UITheme.BAD if int(totals["expense"]) > 0 else UITheme.TEXT_DIM)
	kv(summary, "Net", signed_money(int(totals["net"])), UITheme.OK if int(totals["net"]) >= 0 else UITheme.BAD)

	var chart := card("Günlük Net", "Yeşil kâr, kırmızı zarar.")
	chart.add_child(_build_chart())

	var last := Sim.last_summary()
	if not last.is_empty():
		var detail := card("Son Gün (%d)" % int(last.get("day", 0)))
		for line in last.get("lines", []):
			var amount := int(line.get("amount", 0))
			kv(detail, String(line.get("label", "")), signed_money(amount),
				UITheme.OK if amount >= 0 else UITheme.BAD)
		kv(detail, "Net", signed_money(int(last.get("net", 0))),
			UITheme.OK if int(last.get("net", 0)) >= 0 else UITheme.BAD)
		kv(detail, "Üye", "%d · Ayrılan %d · Yenilenen %d" % [
			int(last.get("members", 0)), int(last.get("churned", 0)), int(last.get("renewals", 0)),
		])

	_add_history_card()

	var history := card("Geçmiş")
	if Sim.ledger.is_empty():
		history.add_child(UITheme.make_label("Henüz gün tamamlanmadı.", 15, UITheme.TEXT_DIM))
	var start := maxi(0, Sim.ledger.size() - 10)
	for i in range(start, Sim.ledger.size()):
		var entry: Dictionary = Sim.ledger[i]
		var net := int(entry.get("net", 0))
		kv(history, "Gün %d" % int(entry.get("day", 0)), signed_money(net),
			UITheme.OK if net >= 0 else UITheme.BAD)

func _add_career_card() -> void:
	var career := card("Kariyer ve Unvan", "Net değer: kasa + mülk + işletme + ekipman + inşaat + araç.")
	var values := Empire.breakdown()
	kv(career, "Unvan", Empire.rank_title(), UITheme.ACCENT_SOFT)
	kv(career, "Net değer", UITheme.money(Empire.net_worth()), UITheme.OK)
	for line in [["Kasa", "kasa"], ["Mülk", "mulk"], ["İşletme", "isletme"],
			["Ekipman", "ekipman"], ["İnşaat", "insaat"], ["Araç", "arac"]]:
		kv(career, String(line[0]), UITheme.money(int(values.get(String(line[1]), 0))), UITheme.TEXT_DIM)
	var nxt := Empire.next_rank()
	if nxt.is_empty():
		career.add_child(UITheme.make_label("En üst unvana ulaştın: Zirve.", 15, UITheme.OK))
		return
	kv(career, "Sonraki unvan", String(nxt.get("title", "")), UITheme.TEXT)
	kv(career, "Kalan net değer", UITheme.money(Empire.to_next()), UITheme.TEXT_DIM)
	bar_in(career, Empire.progress() * 100.0, UITheme.ACCENT_SOFT)
	career.add_child(UITheme.make_label(String(nxt.get("desc", "")), 14, UITheme.TEXT_DIM))

## Sektör bazlı kâr/zarar: işlem geçmişindeki kategorilerden üretilir.
func _add_sector_card() -> void:
	var box := card("Sektör Kâr / Zarar", "Son 30 günün işlem geçmişi. Her alım satım buraya yazılır.")
	var totals := Ledger.totals(30)
	if totals.is_empty():
		box.add_child(UITheme.make_label("Henüz işlem yok. Bir gün bitir ya da alım yap.", 15, UITheme.TEXT_DIM))
		return
	for key in ["salon", "arac", "insaat", "emlak", "isletme", "gorev", "genel"]:
		if not totals.has(key):
			continue
		var bucket: Dictionary = totals[key]
		var net := int(bucket.get("net", 0))
		kv(box, Ledger.category_label(key), ("+" if net >= 0 else "") + UITheme.money(net),
				UITheme.OK if net >= 0 else UITheme.BAD)

func _add_history_card() -> void:
	var box := card("İşlem Geçmişi", "En son para hareketleri (kasa ve varlık alımları dahil).")
	var entries := Ledger.recent(14)
	if entries.is_empty():
		box.add_child(UITheme.make_label("Kayıt yok.", 15, UITheme.TEXT_DIM))
		return
	for entry in entries:
		var amount := int(entry.get("amount", 0))
		var label := String(entry.get("label", ""))
		if label.is_empty():
			label = Ledger.category_label(String(entry.get("category", "genel")))
		kv(box, "Gün %d · %s" % [int(entry.get("day", 0)), label],
				("+" if amount >= 0 else "") + UITheme.money(amount),
				UITheme.OK if amount >= 0 else UITheme.BAD)

func _totals(days: int) -> Dictionary:
	var income := 0
	var expense := 0
	var net := 0
	var start := maxi(0, Sim.ledger.size() - days)
	for i in range(start, Sim.ledger.size()):
		var entry: Dictionary = Sim.ledger[i]
		net += int(entry.get("net", 0))
		for line in entry.get("lines", []):
			var amount := int(line.get("amount", 0))
			if amount >= 0:
				income += amount
			else:
				expense += -amount
	return {"income": income, "expense": expense, "net": net}

func _build_chart() -> Control:
	var holder := HBoxContainer.new()
	holder.add_theme_constant_override("separation", 6)
	holder.custom_minimum_size = Vector2(0.0, 120.0)
	var entries: Array = []
	var start := maxi(0, Sim.ledger.size() - CHART_DAYS)
	for i in range(start, Sim.ledger.size()):
		entries.append(int(Sim.ledger[i].get("net", 0)))
	var peak := 1
	for value in entries:
		peak = maxi(peak, absi(value))
	for value in entries:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.alignment = BoxContainer.ALIGNMENT_END
		var height := clampf(absf(float(value)) / float(peak) * 92.0, 4.0, 92.0)
		var bar_rect := ColorRect.new()
		bar_rect.color = UITheme.OK if value >= 0 else UITheme.BAD
		bar_rect.custom_minimum_size = Vector2(0.0, height)
		column.add_child(bar_rect)
		holder.add_child(column)
	if entries.is_empty():
		holder.add_child(UITheme.make_label("Veri yok", 15, UITheme.TEXT_DIM))
	return holder
