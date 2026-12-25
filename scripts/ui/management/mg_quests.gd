extends "res://scripts/ui/management/mg_panel_base.gd"
## Görevler paneli: yönetim zincirindeki görevler ve ilerleme.

func refresh() -> void:
	clear()
	var current := Quests.current()
	var head := card("Görev Zinciri", "Sıradaki hedefi tamamla, ödülü kasaya girsin.")
	kv(head, "Tamamlanan", "%d / %d" % [Quests.completed.size(), Quests.chain_size()])
	bar_in(head, float(Quests.completed.size()) / float(maxi(Quests.chain_size(), 1)) * 100.0, UITheme.OK)

	if current.is_empty():
		var done := card("Tüm görevler tamam", "Şehir senin. Yeni işletmeler ve yatırımlarla büyümeye devam et.")
		done.add_child(UITheme.make_label("İpucu: piyasada fiyat düşükken ekipman al, yüksekken sat.", 15, UITheme.TEXT_DIM))
		return

	var box := card(String(current.get("title", "")), String(current.get("desc", "")))
	var target := int(current.get("target", 1))
	var value := mini(Quests.progress_of(String(current.get("id", ""))), target)
	kv(box, "İlerleme", "%d / %d" % [value, target])
	bar_in(box, float(value) / float(maxi(target, 1)) * 100.0, UITheme.ACCENT_SOFT)
	kv(box, "Ödül", UITheme.money(int(current.get("reward", 0))), UITheme.OK)

	var upcoming := card("Sıradaki Görevler")
	var chain: Array = Quests.chain()
	var shown := 0
	for i in range(Quests.current_index + 1, chain.size()):
		var quest: Dictionary = chain[i]
		kv(upcoming, String(quest.get("title", "")), UITheme.money(int(quest.get("reward", 0))), UITheme.TEXT_DIM)
		shown += 1
		if shown >= 4:
			break
	if shown == 0:
		upcoming.add_child(UITheme.make_label("Bu zincirin son görevindesin.", 15, UITheme.TEXT_DIM))
