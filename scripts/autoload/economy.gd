extends Node
## Sıfırdan Zirveye 2.0 — Dinamik ekonomi katmanı.
## Enflasyon, mevsimsel talep, sektörel çarpanlar, vergi birikimi ve Türkçe ekonomi haberleri.

signal changed()

const MAX_NEWS := 12
const TAX_PERIOD_DAYS := 7

const NEWS_POOL := [
	{"title": "Konut talebi arttı", "impact": "İnşaat ve daire satışları hızlanıyor.", "sector": "insaat", "build": 0.08, "auto": 0.0, "gym": 0.0, "inf": 0.008},
	{"title": "Beton ve demir maliyetinde artış", "impact": "Yeni şantiye maliyetleri +%6 yükseldi.", "sector": "insaat", "build": 0.06, "auto": 0.0, "gym": 0.0, "inf": 0.012},
	{"title": "İkinci el araç piyasasında hareketlilik", "impact": "Temiz araçlara talep yüksek seyrediyor.", "sector": "arac", "build": 0.0, "auto": 0.07, "gym": 0.0, "inf": 0.006},
	{"title": "Elektrikli araç teşviki konuşuluyor", "impact": "Hibrit ve elektrikli modellere ilgi arttı.", "sector": "arac", "build": 0.0, "auto": 0.05, "gym": 0.0, "inf": -0.004},
	{"title": "Spor ve sağlıklı yaşam trendi", "impact": "Salon üyelik başvurularında artış bekleniyor.", "sector": "salon", "build": 0.0, "auto": 0.0, "gym": 0.09, "inf": 0.0},
	{"title": "Enerji giderlerinde güncelleme", "impact": "Sabit işletme giderlerinde hafif baskı var.", "sector": "genel", "build": 0.02, "auto": -0.02, "gym": -0.03, "inf": 0.014},
	{"title": "Faizlerde dengelenme sinyali", "impact": "Kredi ve yatırım iştahı toparlanıyor.", "sector": "genel", "build": 0.05, "auto": 0.04, "gym": 0.03, "inf": -0.010},
	{"title": "Tüketici güven endeksi geriledi", "impact": "Yüksek fiyatlı araçların satışı yavaşlayabilir.", "sector": "arac", "build": -0.03, "auto": -0.06, "gym": -0.02, "inf": 0.009},
	{"title": "Yeni konut projelerine ilgi yükseldi", "impact": "Tamamlanan dairelerde kiralama talebi canlı.", "sector": "insaat", "build": 0.07, "auto": 0.0, "gym": 0.0, "inf": 0.005},
	{"title": "Üniversite dönemi başladı", "impact": "Şehir merkezindeki spor salonları doluyor.", "sector": "salon", "build": 0.0, "auto": 0.0, "gym": 0.11, "inf": 0.0},
]

var inflation_rate := 0.18
var price_index := 1.0
var tax_rate := 0.15
var pending_tax := 0
var total_tax_paid := 0
var tax_days := 0
var auto_demand_mult := 1.0
var construction_cost_mult := 1.0
var gym_demand_mult := 1.0
var news: Array = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	Events.day_changed.connect(_on_day_changed)
	Sim.day_settled.connect(_on_day_settled)
	if news.is_empty():
		_push_news(Clock.day, NEWS_POOL[0])

func reset() -> void:
	inflation_rate = 0.18
	price_index = 1.0
	tax_rate = 0.15
	pending_tax = 0
	total_tax_paid = 0
	tax_days = 0
	auto_demand_mult = 1.0
	construction_cost_mult = 1.0
	gym_demand_mult = 1.0
	news.clear()
	_push_news(1, NEWS_POOL[0])
	changed.emit()

func season_name() -> String:
	var idx := int(((Clock.day - 1) / 30) % 4)
	match idx:
		0:
			return "İlkbahar"
		1:
			return "Yaz"
		2:
			return "Sonbahar"
		_:
			return "Kış"

func _on_day_changed(day: int) -> void:
	# Günlük hafif enflasyon ve fiyat endeksi kayması
	var drift := _rng.randf_range(-0.008, 0.011)
	inflation_rate = clampf(inflation_rate + drift, 0.05, 0.65)
	price_index = clampf(price_index * (1.0 + inflation_rate / 365.0), 0.90, 4.0)

	# Mevsimsel etki
	var season := season_name()
	if season == "Yaz":
		gym_demand_mult = clampf(gym_demand_mult, 0.90, 1.35)
		auto_demand_mult = clampf(auto_demand_mult, 0.92, 1.35)
	elif season == "Kış":
		construction_cost_mult = clampf(construction_cost_mult, 0.95, 1.40)

	# Her 2 günde bir yeni ekonomi haberi
	if day == 1 or day % 2 == 0 or news.is_empty():
		var item: Dictionary = NEWS_POOL[_rng.randi_range(0, NEWS_POOL.size() - 1)]
		_push_news(day, item)

	changed.emit()

func _on_day_settled(summary: Dictionary) -> void:
	var net := int(summary.get("net", 0))
	if net > 0:
		var tax_add := int(round(float(net) * tax_rate))
		pending_tax += tax_add
	tax_days += 1
	if tax_days >= TAX_PERIOD_DAYS and pending_tax > 0:
		tax_days = 0
		pay_tax(true)
	changed.emit()

func _push_news(day: int, item: Dictionary) -> void:
	inflation_rate = clampf(inflation_rate + float(item.get("inf", 0.0)), 0.05, 0.65)
	auto_demand_mult = clampf(auto_demand_mult + float(item.get("auto", 0.0)), 0.78, 1.35)
	construction_cost_mult = clampf(construction_cost_mult + float(item.get("build", 0.0)), 0.85, 1.45)
	gym_demand_mult = clampf(gym_demand_mult + float(item.get("gym", 0.0)), 0.80, 1.35)
	news.push_front({
		"day": day,
		"title": String(item.get("title", "")),
		"impact": String(item.get("impact", "")),
		"sector": String(item.get("sector", "genel")),
	})
	while news.size() > MAX_NEWS:
		news.pop_back()

func latest_news(count: int = 3) -> Array:
	var out: Array = []
	for i in range(mini(count, news.size())):
		out.append(news[i])
	return out

func pay_tax(automatic: bool = false) -> bool:
	if pending_tax <= 0:
		return false
	var due := pending_tax
	if GameState.spend(due, "isletme", "Dönem vergisi" if automatic else "Vergi ödemesi"):
		pending_tax = 0
		total_tax_paid += due
		if automatic:
			Events.toast.emit("Haftalık vergi ödendi: %s" % UITheme.tl(due))
		else:
			Events.toast.emit("Vergi ödendi: %s" % UITheme.tl(due))
		changed.emit()
		return true
	if automatic:
		Events.toast.emit("Vergi ödemesi ertelendi (%s birikti)" % UITheme.tl(pending_tax))
	return false

func to_dict() -> Dictionary:
	return {
		"inflation_rate": inflation_rate,
		"price_index": price_index,
		"tax_rate": tax_rate,
		"pending_tax": pending_tax,
		"total_tax_paid": total_tax_paid,
		"tax_days": tax_days,
		"auto_demand_mult": auto_demand_mult,
		"construction_cost_mult": construction_cost_mult,
		"gym_demand_mult": gym_demand_mult,
		"news": news.duplicate(true),
	}

func from_dict(data: Dictionary) -> void:
	inflation_rate = clampf(float(data.get("inflation_rate", 0.18)), 0.05, 0.65)
	price_index = clampf(float(data.get("price_index", 1.0)), 0.90, 4.0)
	tax_rate = clampf(float(data.get("tax_rate", 0.15)), 0.0, 0.5)
	pending_tax = maxi(0, int(data.get("pending_tax", 0)))
	total_tax_paid = maxi(0, int(data.get("total_tax_paid", 0)))
	tax_days = clampi(int(data.get("tax_days", 0)), 0, TAX_PERIOD_DAYS)
	auto_demand_mult = clampf(float(data.get("auto_demand_mult", 1.0)), 0.78, 1.35)
	construction_cost_mult = clampf(float(data.get("construction_cost_mult", 1.0)), 0.85, 1.45)
	gym_demand_mult = clampf(float(data.get("gym_demand_mult", 1.0)), 0.80, 1.35)
	news = []
	for item in data.get("news", []):
		if typeof(item) == TYPE_DICTIONARY:
			news.append((item as Dictionary).duplicate(true))
	if news.is_empty():
		_push_news(Clock.day, NEWS_POOL[0])
	changed.emit()
