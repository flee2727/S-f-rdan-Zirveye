extends Node
## İşlem geçmişi. Her para hareketi kategori ve etiketiyle buraya yazılır;
## Finans ekranı kategori bazlı kâr/zarar tablosunu buradan üretir.

const MAX_ENTRIES := 240

const CATEGORY_LABELS := {
	"salon": "Spor Salonu",
	"arac": "Araç Ticareti",
	"insaat": "İnşaat",
	"emlak": "Emlak",
	"isletme": "İşletmeler",
	"gorev": "Görev Ödülü",
	"genel": "Diğer",
}

var entries: Array = []

func _ready() -> void:
	Events.transaction.connect(_on_transaction)

func reset() -> void:
	entries.clear()

func _on_transaction(amount: int, category: String, label: String, day: int) -> void:
	record(amount, category, label, day)

func record(amount: int, category: String = "genel", label: String = "", day: int = -1) -> void:
	if amount == 0:
		return
	entries.append({
		"day": day if day > 0 else Clock.day,
		"category": category,
		"label": label,
		"amount": amount,
	})
	while entries.size() > MAX_ENTRIES:
		entries.pop_front()

func category_label(id: String) -> String:
	return String(CATEGORY_LABELS.get(id, id))

## Kategori bazlı toplamlar: {"salon": {"income": 0, "expense": 0, "net": 0}, ...}
func totals(days: int = 30) -> Dictionary:
	var out: Dictionary = {}
	var first_day := Clock.day - days + 1
	for entry in entries:
		if int(entry.get("day", 0)) < first_day:
			continue
		var key := String(entry.get("category", "genel"))
		if not out.has(key):
			out[key] = {"income": 0, "expense": 0, "net": 0}
		var amount := int(entry.get("amount", 0))
		var bucket: Dictionary = out[key]
		if amount >= 0:
			bucket["income"] = int(bucket["income"]) + amount
		else:
			bucket["expense"] = int(bucket["expense"]) + (-amount)
	for key in out.keys():
		var bucket: Dictionary = out[key]
		bucket["net"] = int(bucket["income"]) - int(bucket["expense"])
	return out

func recent(count: int = 12) -> Array:
	var start := maxi(0, entries.size() - count)
	var out: Array = []
	for i in range(entries.size() - 1, start - 1, -1):
		out.append(entries[i])
	return out

func to_dict() -> Dictionary:
	return {"entries": entries.duplicate(true)}

func from_dict(data: Dictionary) -> void:
	entries.clear()
	for entry in data.get("entries", []):
		if entry is Dictionary:
			entries.append((entry as Dictionary).duplicate(true))
	while entries.size() > MAX_ENTRIES:
		entries.pop_front()
