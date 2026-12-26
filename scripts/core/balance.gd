class_name Balance
extends RefCounted
## Oyun dengesi (ekonomi, ekipman kataloğu, görevler) için tek kaynak.
## Tüm sayısal ayarlar burada tutulur; Aşama 2+ modülleri de burayı genişletir.

const START_MONEY := 10000
const START_REPUTATION := 5.0
const GRID_STEP := 0.5
const DAY_LENGTH := 240.0
const OPEN_HOUR := 8
const CLOSE_HOUR := 20
const AUTOSAVE_INTERVAL := 20.0

const PLAYER_WALK_SPEED := 4.0
const PLAYER_SPRINT_SPEED := 6.2
const CUSTOMER_SPEED := 1.5
const CUSTOMER_PATIENCE := 25.0

## Ekipman yerleştirme sınırları (x/z düzlemi, metre).
const GYM_BUILD_BOUNDS := Rect2(-5.0, -4.2, 10.0, 8.0)
## Kapı koridoru ve resepsiyon: buralara ekipman konulamaz.
const NO_BUILD_ZONES := [
	Rect2(-1.8, 2.0, 3.6, 2.6),
	Rect2(-5.2, 1.6, 2.6, 2.6),
]

const EQUIPMENT := {
	"treadmill": {
		"name": "Koşu Bandı",
		"desc": "Kardiyo için temel ekipman. Müşteri akışını hızlandırır.",
		"price": 800,
		"income": 55,
		"use_time": 8.0,
		"size": Vector2(1.0, 2.0),
		"capacity": 1,
		"reputation": 0.5,
		"color": Color(0.16, 0.17, 0.2),
		"accent": Color(0.95, 0.35, 0.25),
	},
	"bench": {
		"name": "Bench Press",
		"desc": "Göğüs ve kol çalışması. Ucuz ve verimli bir başlangıç.",
		"price": 500,
		"income": 40,
		"use_time": 6.0,
		"size": Vector2(1.3, 2.0),
		"capacity": 1,
		"reputation": 0.35,
		"color": Color(0.22, 0.24, 0.28),
		"accent": Color(0.85, 0.86, 0.9),
	},
	"dumbbell_rack": {
		"name": "Dambıl Rafı",
		"desc": "Aynı anda iki müşteri çalışabilir. Salonun temel taşı.",
		"price": 350,
		"income": 28,
		"use_time": 5.0,
		"size": Vector2(1.2, 0.7),
		"capacity": 2,
		"reputation": 0.25,
		"color": Color(0.3, 0.31, 0.34),
		"accent": Color(0.2, 0.45, 0.7),
	},
	"bike": {
		"name": "Kondisyon Bisikleti",
		"desc": "Düşük bakım, istikrarlı gelir.",
		"price": 650,
		"income": 45,
		"use_time": 7.0,
		"size": Vector2(0.8, 1.5),
		"capacity": 1,
		"reputation": 0.4,
		"color": Color(0.18, 0.2, 0.24),
		"accent": Color(0.95, 0.72, 0.2),
	},
	"cable": {
		"name": "Kablo Makinesi",
		"desc": "Profesyonel görünüm, yüksek itibar katkısı.",
		"price": 1100,
		"income": 72,
		"use_time": 9.0,
		"size": Vector2(1.2, 1.4),
		"capacity": 1,
		"reputation": 0.7,
		"color": Color(0.2, 0.22, 0.26),
		"accent": Color(0.35, 0.75, 0.55),
	},
	"smith": {
		"name": "Smith Makinesi",
		"desc": "Salonun vitrin ekipmanı. En yüksek gelir, en yüksek fiyat.",
		"price": 1500,
		"income": 95,
		"use_time": 10.0,
		"size": Vector2(1.8, 2.2),
		"capacity": 1,
		"reputation": 0.9,
		"color": Color(0.14, 0.15, 0.18),
		"accent": Color(0.9, 0.3, 0.35),
	},
}

## Aşama 1 görev zinciri. `event` alanı Events sinyalleriyle eşleşir.
const QUESTS := [
	{
		"id": "ilk_adim",
		"title": "İlk Adım",
		"desc": "Salona gir ve resepsiyonun önüne yürü.",
		"event": "enter_gym",
		"target": 1,
		"reward": 200,
	},
	{
		"id": "ilk_musteri",
		"title": "İlk Müşteri",
		"desc": "Bir müşterinin antrenmanını tamamlamasını sağla.",
		"event": "customer_served",
		"target": 1,
		"reward": 300,
	},
	{
		"id": "buyume",
		"title": "Büyüme",
		"desc": "Mağazadan yeni bir ekipman satın al ve salona yerleştir.",
		"event": "equipment_placed",
		"target": 1,
		"reward": 500,
	},
	{
		"id": "kalici_basari",
		"title": "Kalıcı Başarı",
		"desc": "Bu görevden sonra 3 müşteriye daha hizmet ver.",
		"event": "customer_served",
		"target": 3,
		"reward": 750,
	},
	{
		"id": "bakim_zamani",
		"title": "Bakım Zamanı",
		"desc": "Salon panelinden yıpranmış bir ekipmanı onar.",
		"event": "equipment_repaired",
		"target": 1,
		"reward": 300,
	},
	{
		"id": "ilk_personel",
		"title": "İlk Personel",
		"desc": "Salon panelinden bir çalışan işe al.",
		"event": "staff_hired",
		"target": 1,
		"reward": 600,
	},
	{
		"id": "sehire_acil",
		"title": "Şehre Açıl",
		"desc": "İşletmeler panelinden şehirde yeni bir işletme aç.",
		"event": "business_unlocked",
		"target": 1,
		"reward": 1200,
	},
]

static func equipment_data(type: String) -> Dictionary:
	return EQUIPMENT.get(type, {})

static func equipment_size(type: String) -> Vector2:
	var data: Dictionary = EQUIPMENT.get(type, {})
	return data.get("size", Vector2(1.0, 1.0))

static func equipment_price(type: String) -> int:
	var data: Dictionary = EQUIPMENT.get(type, {})
	return int(data.get("price", 0))

static func equipment_income(type: String) -> int:
	var data: Dictionary = EQUIPMENT.get(type, {})
	return int(data.get("income", 0))

static func is_valid_equipment(type: String) -> bool:
	return EQUIPMENT.has(type)

static func quest_by_id(id: String) -> Dictionary:
	for q in QUESTS:
		if q["id"] == id:
			return q
	return {}

## --- Aşama 2: ekipman bakımı, personel ve işletmeler ---

const CONDITION_MAX := 100.0
const WEAR_PER_USE := 1.6
const REPAIR_COST_PER_POINT := 2.0
const REPAIR_MIN_COST := 40
const LOW_CONDITION := 35.0
const BROKEN_CONDITION := 5.0
const LOW_CONDITION_INCOME_MULT := 0.7

const STAFF := {
	"trainer": {
		"name": "Antrenör",
		"desc": "Müşteri gelirini %15 artırır, ekipman yıpranmasını yarıya indirir.",
		"hire_cost": 900,
		"daily_wage": 70,
		"income_bonus": 0.15,
		"wear_multiplier": 0.5,
		"reputation_bonus": 0.0,
		"auto_repair": 0.0,
	},
	"cleaner": {
		"name": "Temizlik Görevlisi",
		"desc": "Her gün ekipmanları 8 puan onarır, müşteri başına itibarı artırır.",
		"hire_cost": 600,
		"daily_wage": 45,
		"income_bonus": 0.0,
		"wear_multiplier": 1.0,
		"reputation_bonus": 0.2,
		"auto_repair": 8.0,
	},
}

const BUSINESSES := {
	"gym": {
		"name": "Spor Salonu",
		"desc": "Başlangıç işletmen. Müşteriler burada antrenman yapar.",
		"cost": 0,
		"daily_income": 0,
		"reputation_required": 0.0,
	},
	"gallery": {
		"name": "Galeri",
		"desc": "Sanat satışı ve sergiler. İlk büyüme adımı.",
		"cost": 60000,
		"daily_income": 1800,
		"reputation_required": 14.0,
	},
	"construction": {
		"name": "İnşaat Firması",
		"desc": "Şehirdeki inşaat projeleri. Ağır sermaye, yüksek günlük gelir.",
		"cost": 150000,
		"daily_income": 4200,
		"reputation_required": 22.0,
	},
	"gym_branch": {
		"name": "İkinci Salon Şubesi",
		"desc": "Aynı markayla ikinci salon. Zincirin ilk halkası.",
		"cost": 250000,
		"daily_income": 6000,
		"reputation_required": 30.0,
	},
	"oto_galeri": {
		"name": "Oto Galeri",
		"desc": "İkinci el araç alım satımı. İlan, ekspertiz ve pazarlık burada yapılır.",
		"cost": 25000,
		"daily_income": 0,
		"reputation_required": 0.0,
	},
	"muteahhitlik": {
		"name": "Müteahhitlik Ofisi",
		"desc": "Arsa alımı, bina projeleri ve daire satışı. Yüksek sermaye ister.",
		"cost": 40000,
		"daily_income": 0,
		"reputation_required": 0.0,
	},
	"real_estate": {
		"name": "Emlak Ofisi",
		"desc": "Kiralama ve satış gelirleri. En büyük yatırım.",
		"cost": 500000,
		"daily_income": 12000,
		"reputation_required": 40.0,
	},
}

static func staff_data(id: String) -> Dictionary:
	return STAFF.get(id, {})

static func staff_ids() -> Array:
	return STAFF.keys()

static func business_data(id: String) -> Dictionary:
	return BUSINESSES.get(id, {})

static func business_ids() -> Array:
	return BUSINESSES.keys()

## --- Aşama 3: araçlar ve sürüş ---

const VEHICLE_PARK_OFFSETS := [
	Vector3(-7.0, 0.0, 11.6),
	Vector3(-7.0, 0.0, 14.4),
	Vector3(-7.0, 0.0, 17.2),
]

const VEHICLES := {
	"hatch": {
		"name": "Şehir Hatchback",
		"desc": "Ucuz ve çevik başlangıç aracı. Şehir içi için ideal.",
		"price": 4500,
		"resale": 0.6,
		"max_speed": 13.0,
		"accel": 7.5,
		"reverse_speed": 4.5,
		"turn_rate": 1.9,
		"color": Color(0.82, 0.29, 0.24),
		"size": Vector3(1.8, 1.25, 4.0),
	},
	"van": {
		"name": "Teslimat Vanı",
		"desc": "Yavaş ama sağlam. İleride inşaat ve emlak taşımacılığı için.",
		"price": 9000,
		"resale": 0.65,
		"max_speed": 10.5,
		"accel": 5.0,
		"reverse_speed": 3.5,
		"turn_rate": 1.3,
		"color": Color(0.28, 0.42, 0.58),
		"size": Vector3(2.05, 2.0, 4.8),
	},
	"sport": {
		"name": "Spor Coupe",
		"desc": "Yüksek hız ve yüksek fiyat. Başarının görünür işareti.",
		"price": 22000,
		"resale": 0.7,
		"max_speed": 19.0,
		"accel": 11.5,
		"reverse_speed": 5.0,
		"turn_rate": 2.1,
		"color": Color(0.95, 0.72, 0.2),
		"size": Vector3(1.9, 1.1, 4.2),
	},
}

static func vehicle_data(id: String) -> Dictionary:
	return VEHICLES.get(id, {})

static func vehicle_ids() -> Array:
	return VEHICLES.keys()

static func vehicle_resale_value(id: String) -> int:
	var data := vehicle_data(id)
	return int(round(float(data.get("price", 0)) * float(data.get("resale", 0.5))))

## --- Aşama 4: şehir bölgeleri, inşaat, emlak, trafik ve yayalar ---

## Ana cadde x ekseninde uzanır; bölgeler bu aralıklara göre ayrılır.
const DISTRICTS := {
	"sanayi": {
		"name": "Sanayi",
		"x_min": -100.0,
		"x_max": -22.0,
		"desc": "İnşaat firması, garaj ve benzin istasyonu.",
	},
	"merkez": {
		"name": "Merkez",
		"x_min": -22.0,
		"x_max": 22.0,
		"desc": "Spor salonunun bulunduğu ana cadde.",
	},
	"carsi": {
		"name": "Çarşı",
		"x_min": 22.0,
		"x_max": 58.0,
		"desc": "Galeri ve dükkânların bulunduğu ticaret bölgesi.",
	},
	"konut": {
		"name": "Konut",
		"x_min": 58.0,
		"x_max": 100.0,
		"desc": "Emlak ofisi ve apartmanlar.",
	},
}

const SPEED_LIMIT_KMH := 40.0
const SPEEDING_TOLERANCE_KMH := 8.0
const SPEED_FINE := 250
const RED_LIGHT_FINE := 400
const PEDESTRIAN_FINE := 600
const PEDESTRIAN_REP_PENALTY := 3.0
const TRAFFIC_GREEN_TIME := 8.0
const TRAFFIC_YELLOW_TIME := 2.0
const TRAFFIC_RED_TIME := 6.0

const PEDESTRIAN_COUNT := 8
const PEDESTRIAN_SPEED := 1.2
const PEDESTRIAN_HIT_RADIUS := 1.7
const PEDESTRIAN_HIT_SPEED := 2.5

## Cadde trafiği (NPC araçlar). Mobil için düşük tutulur.
const TRAFFIC_CAR_COUNT := 5

## İnşaat projeleri: tek seferde bir proje yürür, her gün bir adım ilerler.
const CONSTRUCTION_PROJECTS := {
	"salon_genisletme": {
		"name": "Salon Genişletme",
		"desc": "Müşteri kapasitesi +2, tüm gelirler +%5.",
		"cost": 6000,
		"days": 2,
		"customer_capacity": 2,
		"income_mult": 0.05,
		"reputation": 0.0,
		"garage": false,
	},
	"garaj": {
		"name": "Garaj ve Atölye",
		"desc": "6 araçlık kapalı garaj açar; araç tamiri ve yakıt ikmali yapılır.",
		"cost": 15000,
		"days": 3,
		"customer_capacity": 0,
		"income_mult": 0.0,
		"reputation": 0.0,
		"garage": true,
	},
	"vitrin_yenileme": {
		"name": "Vitrin Yenileme",
		"desc": "İtibar +8, tüm gelirler +%8.",
		"cost": 12000,
		"days": 2,
		"customer_capacity": 0,
		"income_mult": 0.08,
		"reputation": 8.0,
		"garage": false,
	},
	"ikinci_kat": {
		"name": "İkinci Kat Stüdyo",
		"desc": "Müşteri kapasitesi +3, gelirler +%15, itibar +5.",
		"cost": 22000,
		"days": 4,
		"customer_capacity": 3,
		"income_mult": 0.15,
		"reputation": 5.0,
		"garage": false,
	},
}

## Garaj inşa edilince açılan kapalı park noktaları.
const GARAGE_PARK_OFFSETS := [
	Vector3(-67.5, 0.0, -2.0),
	Vector3(-64.3, 0.0, -2.0),
	Vector3(-61.1, 0.0, -2.0),
	Vector3(-67.5, 0.0, 2.2),
	Vector3(-64.3, 0.0, 2.2),
	Vector3(-61.1, 0.0, 2.2),
]

## Emlak: mülk tipleri satın alınabilir, günlük kira getirir.
const PROPERTIES := {
	"dukkan": {
		"name": "Çarşı Dükkânı",
		"desc": "Kiraya verilebilir küçük dükkân.",
		"price": 8000,
		"rent": 130,
		"max": 4,
	},
	"daire": {
		"name": "Konut Dairesi",
		"desc": "Şehir merkezinde kiralık daire.",
		"price": 15000,
		"rent": 240,
		"max": 4,
	},
	"ofis": {
		"name": "Ofis Katı",
		"desc": "Kurumsal kiracılar, yüksek kira.",
		"price": 26000,
		"rent": 460,
		"max": 3,
	},
	"depo": {
		"name": "Sanayi Deposu",
		"desc": "Lojistik deposu; en yüksek kira getirisi.",
		"price": 42000,
		"rent": 780,
		"max": 2,
	},
}

const PROPERTY_RESALE := 0.8

## Araç derinliği: yakıt, hasar, vites.
const FUEL_MAX := 100.0
const FUEL_PRICE_PER_UNIT := 0.4
const FUEL_PER_METER := 0.004
const VEHICLE_DAMAGE_SPEED := 5.0
const VEHICLE_DAMAGE_PER_HIT := 5.0
const VEHICLE_REPAIR_COST_PER_POINT := 3.0
const VEHICLE_REPAIR_MIN_COST := 120
const GEAR_THRESHOLDS := [0.5, 3.0, 6.0, 9.0, 12.0]

static func district_at(x: float) -> String:
	for id in DISTRICTS.keys():
		var data: Dictionary = DISTRICTS[id]
		if x >= float(data.get("x_min", 0.0)) and x < float(data.get("x_max", 0.0)):
			return String(id)
	return "merkez"

static func district_name(id: String) -> String:
	var data: Dictionary = DISTRICTS.get(id, {})
	return String(data.get("name", id))

static func construction_data(id: String) -> Dictionary:
	return CONSTRUCTION_PROJECTS.get(id, {})

static func construction_ids() -> Array:
	return CONSTRUCTION_PROJECTS.keys()

static func property_data(id: String) -> Dictionary:
	return PROPERTIES.get(id, {})

static func property_ids() -> Array:
	return PROPERTIES.keys()

static func property_resale_value(id: String) -> int:
	var data := property_data(id)
	return int(round(float(data.get("price", 0)) * PROPERTY_RESALE))

static func fuel_cost(missing: float) -> int:
	return int(ceil(maxf(0.0, missing) * FUEL_PRICE_PER_UNIT))

static func gear_for_speed(speed: float) -> String:
	if speed < -0.4:
		return "R"
	if absf(speed) < 0.4:
		return "N"
	var index := 1
	for threshold in GEAR_THRESHOLDS:
		if absf(speed) >= float(threshold):
			index += 1
	return str(clampi(index, 1, 5))


## --- Aşama 10: şehir seçimi (Türkiye haritası) ---
## `map` alanı Türkiye haritası üzerindeki 0..1 normalize konumdur.
const CITIES := {
	"istanbul": {
		"name": "İstanbul",
		"desc": "Dev pazar, yüksek kira. Müşteri de gider de bol.",
		"start_money": 12000,
		"rent_mult": 1.55,
		"demand_mult": 1.35,
		"wage_mult": 1.25,
		"map": Vector2(0.174, 0.198),
	},
	"ankara": {
		"name": "Ankara",
		"desc": "Memur ve öğrenci şehri. Dengeli talep, orta kira.",
		"start_money": 11000,
		"rent_mult": 1.15,
		"demand_mult": 1.1,
		"wage_mult": 1.05,
		"map": Vector2(0.368, 0.343),
	},
	"izmir": {
		"name": "İzmir",
		"desc": "Spor kültürü güçlü sahil şehri. Yüksek talep.",
		"start_money": 11000,
		"rent_mult": 1.2,
		"demand_mult": 1.2,
		"wage_mult": 1.0,
		"map": Vector2(0.082, 0.544),
	},
	"bursa": {
		"name": "Bursa",
		"desc": "Sanayi şehri. Uygun kira, istikrarlı akış.",
		"start_money": 10000,
		"rent_mult": 1.0,
		"demand_mult": 1.05,
		"wage_mult": 0.95,
		"map": Vector2(0.178, 0.308),
	},
	"antalya": {
		"name": "Antalya",
		"desc": "Turizm şehri. Yaz aylarında talep yüksek, kira pahalı.",
		"start_money": 10500,
		"rent_mult": 1.1,
		"demand_mult": 1.15,
		"wage_mult": 1.0,
		"map": Vector2(0.26, 0.749),
	},
	"konya": {
		"name": "Konya",
		"desc": "Geniş ova, ucuz kira. Talep biraz düşük.",
		"start_money": 9500,
		"rent_mult": 0.85,
		"demand_mult": 0.95,
		"wage_mult": 0.85,
		"map": Vector2(0.349, 0.617),
	},
	"adana": {
		"name": "Adana",
		"desc": "Sıcak iklim, sadık müşteri. Orta seviye pazar.",
		"start_money": 9500,
		"rent_mult": 0.85,
		"demand_mult": 1.0,
		"wage_mult": 0.85,
		"map": Vector2(0.491, 0.733),
	},
	"gaziantep": {
		"name": "Gaziantep",
		"desc": "Hızlı büyüyen şehir. Ucuz kira, mütevazı talep.",
		"start_money": 9000,
		"rent_mult": 0.8,
		"demand_mult": 0.95,
		"wage_mult": 0.8,
		"map": Vector2(0.594, 0.725),
	},
	"samsun": {
		"name": "Samsun",
		"desc": "Karadeniz'in kapısı. Düşük gider, sakin pazar.",
		"start_money": 9000,
		"rent_mult": 0.8,
		"demand_mult": 0.9,
		"wage_mult": 0.8,
		"map": Vector2(0.542, 0.161),
	},
	"trabzon": {
		"name": "Trabzon",
		"desc": "En düşük başlangıç maliyeti, en küçük pazar.",
		"start_money": 8500,
		"rent_mult": 0.75,
		"demand_mult": 0.85,
		"wage_mult": 0.75,
		"map": Vector2(0.711, 0.2),
	},
}

## --- Aşama 12: araç ticareti (ilan, ekspertiz, pazarlık, galeri) ---

const CALENDAR_YEAR := 2026
const GALLERY_OPEN_COST := 25000
const GALLERY_BASE_SLOTS := 3
const GALLERY_EXPAND_COST := 18000
const EXPERTISE_COST := 1200
const MAX_OFFER_ATTEMPTS := 3

## Özgün marka/model adları (gerçek markalarla ilişkisi yoktur). 52 kurgusal model.
const CAR_MODELS := {
	# Orijinal 8 model (kayıt uyumluluğu için korunur)
	"ruzgar": {
		"brand": "Anadolu", "name": "Anadolu Rüzgar 1.4", "segment": "Hatchback", "fuel": "Benzin", "gear": "Manuel",
		"base": 62000, "first_year": 2008, "last_year": 2021, "km_year": 16000,
	},
	"meltem": {
		"brand": "Ege", "name": "Ege Meltem 1.5 Dizel", "segment": "Sedan", "fuel": "Dizel", "gear": "Otomatik",
		"base": 78000, "first_year": 2010, "last_year": 2022, "km_year": 18000,
	},
	"poyraz": {
		"brand": "Boğaziçi", "name": "Boğaziçi Poyraz 1.6", "segment": "Sedan", "fuel": "Benzin", "gear": "Otomatik",
		"base": 96000, "first_year": 2012, "last_year": 2023, "km_year": 15000,
	},
	"zeytin": {
		"brand": "Ege", "name": "Ege Zeytin 1.3", "segment": "Hatchback", "fuel": "Benzin", "gear": "Manuel",
		"base": 48000, "first_year": 2006, "last_year": 2018, "km_year": 14000,
	},
	"kervan": {
		"brand": "Toros", "name": "Toros Kervan 2.0 Panelvan", "segment": "Ticari", "fuel": "Dizel", "gear": "Manuel",
		"base": 88000, "first_year": 2011, "last_year": 2022, "km_year": 26000,
	},
	"yamac": {
		"brand": "Toros", "name": "Toros Yamaç 4x4", "segment": "SUV", "fuel": "Dizel", "gear": "Otomatik",
		"base": 132000, "first_year": 2013, "last_year": 2023, "km_year": 19000,
	},
	"kirac": {
		"brand": "Karadeniz", "name": "Karadeniz Kıraç 1.6", "segment": "Sedan", "fuel": "LPG", "gear": "Manuel",
		"base": 71000, "first_year": 2009, "last_year": 2020, "km_year": 17000,
	},
	"derya": {
		"brand": "Marmara", "name": "Marmara Derya 1.5", "segment": "Hatchback", "fuel": "Hibrit", "gear": "Otomatik",
		"base": 84000, "first_year": 2014, "last_year": 2024, "km_year": 13000,
	},
	# 2.0 — Yeni 44 kurgusal model
	"kora_city": {"brand": "Kora", "name": "Kora City 1.2", "segment": "Hatchback", "fuel": "Benzin", "gear": "Manuel", "base": 54000, "first_year": 2014, "last_year": 2024, "km_year": 14000},
	"kora_pulse": {"brand": "Kora", "name": "Kora Pulse 1.4 Turbo", "segment": "Hatchback", "fuel": "Benzin", "gear": "Otomatik", "base": 79000, "first_year": 2016, "last_year": 2025, "km_year": 13000},
	"kora_sline": {"brand": "Kora", "name": "Kora S-Line 2.0", "segment": "Sedan", "fuel": "Hibrit", "gear": "Otomatik", "base": 168000, "first_year": 2018, "last_year": 2026, "km_year": 15000},
	"kora_gt": {"brand": "Kora", "name": "Kora GT Coupe", "segment": "Coupe", "fuel": "Benzin", "gear": "Otomatik", "base": 245000, "first_year": 2019, "last_year": 2026, "km_year": 11000},
	"vega_m3": {"brand": "Vega", "name": "Vega M3 1.5", "segment": "Hatchback", "fuel": "Benzin", "gear": "Otomatik", "base": 72000, "first_year": 2015, "last_year": 2024, "km_year": 15000},
	"vega_s5": {"brand": "Vega", "name": "Vega S5 Prestige", "segment": "Sedan", "fuel": "Hibrit", "gear": "Otomatik", "base": 152000, "first_year": 2018, "last_year": 2026, "km_year": 14000},
	"vega_x5": {"brand": "Vega", "name": "Vega X5 Crossover", "segment": "SUV", "fuel": "Benzin", "gear": "Otomatik", "base": 138000, "first_year": 2017, "last_year": 2025, "km_year": 16000},
	"vega_x7": {"brand": "Vega", "name": "Vega X7 SUV", "segment": "SUV", "fuel": "Hibrit", "gear": "Otomatik", "base": 218000, "first_year": 2019, "last_year": 2026, "km_year": 14000},
	"atlas_e1": {"brand": "Atlas", "name": "Atlas E1 Kompakt", "segment": "Elektrikli", "fuel": "Elektrik", "gear": "Otomatik", "base": 124000, "first_year": 2020, "last_year": 2026, "km_year": 12000},
	"atlas_e3": {"brand": "Atlas", "name": "Atlas E3 Long Range", "segment": "Elektrikli", "fuel": "Elektrik", "gear": "Otomatik", "base": 189000, "first_year": 2021, "last_year": 2026, "km_year": 13000},
	"atlas_suv": {"brand": "Atlas", "name": "Atlas Volt SUV", "segment": "Elektrikli", "fuel": "Elektrik", "gear": "Otomatik", "base": 236000, "first_year": 2022, "last_year": 2026, "km_year": 12000},
	"atlas_van": {"brand": "Atlas", "name": "Atlas E-Cargo", "segment": "Ticari", "fuel": "Elektrik", "gear": "Otomatik", "base": 142000, "first_year": 2021, "last_year": 2026, "km_year": 22000},
	"anadolu_sahin": {"brand": "Anadolu", "name": "Anadolu Şahin 1.6", "segment": "Sedan", "fuel": "LPG", "gear": "Manuel", "base": 58000, "first_year": 2007, "last_year": 2019, "km_year": 18000},
	"anadolu_dogan": {"brand": "Anadolu", "name": "Anadolu Doğan 1.8", "segment": "Sedan", "fuel": "Benzin", "gear": "Manuel", "base": 66000, "first_year": 2009, "last_year": 2021, "km_year": 16000},
	"anadolu_kartal": {"brand": "Anadolu", "name": "Anadolu Kartal SW", "segment": "SUV", "fuel": "Dizel", "gear": "Manuel", "base": 92000, "first_year": 2012, "last_year": 2023, "km_year": 19000},
	"anadolu_bozkir": {"brand": "Anadolu", "name": "Anadolu Bozkır Pickup", "segment": "Ticari", "fuel": "Dizel", "gear": "Manuel", "base": 148000, "first_year": 2015, "last_year": 2025, "km_year": 23000},
	"ege_lodos": {"brand": "Ege", "name": "Ege Lodos 1.6 Turbo", "segment": "Sedan", "fuel": "Benzin", "gear": "Otomatik", "base": 108000, "first_year": 2015, "last_year": 2024, "km_year": 15000},
	"ege_yelken": {"brand": "Ege", "name": "Ege Yelken Cabrio", "segment": "Coupe", "fuel": "Benzin", "gear": "Otomatik", "base": 212000, "first_year": 2016, "last_year": 2025, "km_year": 10000},
	"ege_liman": {"brand": "Ege", "name": "Ege Liman Van", "segment": "Ticari", "fuel": "Dizel", "gear": "Manuel", "base": 96000, "first_year": 2014, "last_year": 2024, "km_year": 25000},
	"ege_bodrum": {"brand": "Ege", "name": "Ege Bodrum SUV", "segment": "SUV", "fuel": "Hibrit", "gear": "Otomatik", "base": 162000, "first_year": 2018, "last_year": 2026, "km_year": 14000},
	"bogaz_yalik": {"brand": "Boğaziçi", "name": "Boğaziçi Yalık 1.5", "segment": "Hatchback", "fuel": "Hibrit", "gear": "Otomatik", "base": 98000, "first_year": 2017, "last_year": 2026, "km_year": 12000},
	"bogaz_kule": {"brand": "Boğaziçi", "name": "Boğaziçi Kule Executive", "segment": "Sedan", "fuel": "Hibrit", "gear": "Otomatik", "base": 225000, "first_year": 2019, "last_year": 2026, "km_year": 14000},
	"bogaz_moda": {"brand": "Boğaziçi", "name": "Boğaziçi Moda Coupe", "segment": "Coupe", "fuel": "Benzin", "gear": "Otomatik", "base": 268000, "first_year": 2020, "last_year": 2026, "km_year": 10000},
	"bogaz_hisar": {"brand": "Boğaziçi", "name": "Boğaziçi Hisar 4x4", "segment": "SUV", "fuel": "Dizel", "gear": "Otomatik", "base": 254000, "first_year": 2018, "last_year": 2026, "km_year": 15000},
	"toros_zirve": {"brand": "Toros", "name": "Toros Zirve AWD", "segment": "SUV", "fuel": "Dizel", "gear": "Otomatik", "base": 182000, "first_year": 2017, "last_year": 2025, "km_year": 18000},
	"toros_kaya": {"brand": "Toros", "name": "Toros Kaya Pickup", "segment": "Ticari", "fuel": "Dizel", "gear": "Otomatik", "base": 176000, "first_year": 2016, "last_year": 2025, "km_year": 21000},
	"toros_yayla": {"brand": "Toros", "name": "Toros Yayla 1.6", "segment": "SUV", "fuel": "Benzin", "gear": "Manuel", "base": 118000, "first_year": 2014, "last_year": 2024, "km_year": 17000},
	"toros_kamyonet": {"brand": "Toros", "name": "Toros Kamyonet 2.2", "segment": "Ticari", "fuel": "Dizel", "gear": "Manuel", "base": 134000, "first_year": 2013, "last_year": 2024, "km_year": 28000},
	"karadeniz_firtina": {"brand": "Karadeniz", "name": "Karadeniz Fırtına GT", "segment": "Hatchback", "fuel": "Benzin", "gear": "Manuel", "base": 114000, "first_year": 2016, "last_year": 2025, "km_year": 14000},
	"karadeniz_sis": {"brand": "Karadeniz", "name": "Karadeniz Sis 1.5", "segment": "Sedan", "fuel": "Dizel", "gear": "Manuel", "base": 83000, "first_year": 2012, "last_year": 2023, "km_year": 18000},
	"karadeniz_dalga": {"brand": "Karadeniz", "name": "Karadeniz Dalga Cross", "segment": "SUV", "fuel": "Benzin", "gear": "Otomatik", "base": 129000, "first_year": 2016, "last_year": 2025, "km_year": 15000},
	"karadeniz_rihtim": {"brand": "Karadeniz", "name": "Karadeniz Rıhtım Van", "segment": "Ticari", "fuel": "Dizel", "gear": "Manuel", "base": 102000, "first_year": 2015, "last_year": 2024, "km_year": 26000},
	"marmara_kuzey": {"brand": "Marmara", "name": "Marmara Kuzey 1.4", "segment": "Hatchback", "fuel": "LPG", "gear": "Manuel", "base": 64000, "first_year": 2011, "last_year": 2022, "km_year": 16000},
	"marmara_ufuk": {"brand": "Marmara", "name": "Marmara Ufuk 1.8", "segment": "Sedan", "fuel": "Hibrit", "gear": "Otomatik", "base": 136000, "first_year": 2018, "last_year": 2026, "km_year": 14000},
	"marmara_ada": {"brand": "Marmara", "name": "Marmara Ada EV", "segment": "Elektrikli", "fuel": "Elektrik", "gear": "Otomatik", "base": 158000, "first_year": 2021, "last_year": 2026, "km_year": 11000},
	"marmara_sehir": {"brand": "Marmara", "name": "Marmara Şehir SUV", "segment": "SUV", "fuel": "Benzin", "gear": "Otomatik", "base": 144000, "first_year": 2017, "last_year": 2025, "km_year": 15000},
	"nord_s40": {"brand": "Nord", "name": "Nord S40 Tourer", "segment": "Sedan", "fuel": "Hibrit", "gear": "Otomatik", "base": 174000, "first_year": 2018, "last_year": 2026, "km_year": 14000},
	"nord_xc": {"brand": "Nord", "name": "Nord XC Aile SUV", "segment": "SUV", "fuel": "Hibrit", "gear": "Otomatik", "base": 228000, "first_year": 2019, "last_year": 2026, "km_year": 13000},
	"nord_ev": {"brand": "Nord", "name": "Nord EV Polar", "segment": "Elektrikli", "fuel": "Elektrik", "gear": "Otomatik", "base": 262000, "first_year": 2022, "last_year": 2026, "km_year": 11000},
	"solis_r": {"brand": "Solis", "name": "Solis R Sport", "segment": "Coupe", "fuel": "Benzin", "gear": "Otomatik", "base": 288000, "first_year": 2020, "last_year": 2026, "km_year": 9000},
	"solis_gt4": {"brand": "Solis", "name": "Solis GT4 Hibrit", "segment": "Coupe", "fuel": "Hibrit", "gear": "Otomatik", "base": 335000, "first_year": 2021, "last_year": 2026, "km_year": 8000},
	"solis_air": {"brand": "Solis", "name": "Solis Air EV", "segment": "Elektrikli", "fuel": "Elektrik", "gear": "Otomatik", "base": 215000, "first_year": 2022, "last_year": 2026, "km_year": 10000},
	"solis_mini": {"brand": "Solis", "name": "Solis Mini 1.0", "segment": "Hatchback", "fuel": "Benzin", "gear": "Manuel", "base": 52000, "first_year": 2015, "last_year": 2024, "km_year": 12000},
	"pamir_x": {"brand": "Pamir", "name": "Pamir X Touring", "segment": "Sedan", "fuel": "Dizel", "gear": "Otomatik", "base": 122000, "first_year": 2015, "last_year": 2024, "km_year": 17000},
	"pamir_4x4": {"brand": "Pamir", "name": "Pamir Expedition 4x4", "segment": "SUV", "fuel": "Dizel", "gear": "Otomatik", "base": 204000, "first_year": 2017, "last_year": 2025, "km_year": 18000},
}

## Arıza türleri: gizli olanlar yalnız ekspertizde ortaya çıkar.
const CAR_FAULTS := {
	"motor": {"name": "Motor", "hidden": true, "cost": 0.160},
	"vites": {"name": "Şanzıman", "hidden": true, "cost": 0.130},
	"elektrik": {"name": "Elektrik", "hidden": true, "cost": 0.050},
	"kaporta": {"name": "Kaporta", "hidden": false, "cost": 0.060},
	"boya": {"name": "Boya", "hidden": false, "cost": 0.030},
	"suspansiyon": {"name": "Süspansiyon", "hidden": false, "cost": 0.045},
}

const SELLER_TYPES := ["Sahibinden", "İkinci el galeri", "Yetkili servis takası", "İhaleden"]

static func car_data(id: String) -> Dictionary:
	return CAR_MODELS.get(id, {})

static func car_ids() -> Array:
	return CAR_MODELS.keys()

static func fault_data(id: String) -> Dictionary:
	return CAR_FAULTS.get(id, {})

static func fault_ids() -> Array:
	return CAR_FAULTS.keys()

## --- Aşama 12: arsa, bina projeleri ve daireler ---

const CONTRACTOR_OPEN_COST := 40000

const LANDS := {
	"cesme": {
		"name": "Çeşme Sokak Arsası", "zone": "Merkez", "area": 320, "price": 55000,
		"projects": ["apartman_kucuk", "villa"],
		"desc": "Merkeze yürüme mesafesinde, imarlı köşe arsa.",
	},
	"sanayi": {
		"name": "Sanayi Bölgesi Arsası", "zone": "Sanayi", "area": 640, "price": 78000,
		"projects": ["apartman_kucuk", "dukkanli_apartman"],
		"desc": "Geniş cephe, ticari kullanıma uygun.",
	},
	"yamac": {
		"name": "Yamaç Manzara Arsası", "zone": "Yamaç", "area": 480, "price": 96000,
		"projects": ["villa", "apartman_kucuk"],
		"desc": "Şehir manzarası yüksek satış değeri getirir.",
	},
	"sahil": {
		"name": "Sahil Arsası", "zone": "Sahil", "area": 760, "price": 148000,
		"projects": ["dukkanli_apartman", "apartman_buyuk"],
		"desc": "Turistik bölge; daireler hızlı satılır, kirası yüksektir.",
	},
	"istasyon": {
		"name": "İstasyon Yanı Arsa", "zone": "İstasyon", "area": 520, "price": 88000,
		"projects": ["apartman_buyuk", "dukkanli_apartman"],
		"desc": "Ulaşım aksında; kiracı bulmak kolay.",
	},
}

const BUILDING_PROJECTS := {
	"apartman_kucuk": {
		"name": "Küçük Apartman", "desc": "4 daireli, 3 katlı standart apartman.",
		"cost": 62000, "days": 12, "units": 4, "unit_value": 34000, "unit_rent": 240,
		"stages": ["Hazırlık", "Temel", "Yapı", "Tamamlama"],
	},
	"dukkanli_apartman": {
		"name": "Dükkanlı Apartman", "desc": "Zemin dükkan + 5 daire. Kira getirisi yüksek.",
		"cost": 96000, "days": 16, "units": 5, "unit_value": 30000, "unit_rent": 300,
		"stages": ["Hazırlık", "Temel", "Yapı", "Tamamlama"],
	},
	"apartman_buyuk": {
		"name": "Büyük Apartman", "desc": "8 daireli, asansörlü bina. Yüksek kâr, uzun süre.",
		"cost": 158000, "days": 22, "units": 8, "unit_value": 31000, "unit_rent": 280,
		"stages": ["Hazırlık", "Temel", "Yapı", "Tamamlama"],
	},
	"villa": {
		"name": "İkiz Villa", "desc": "2 müstakil villa. Düşük adet, yüksek birim değeri.",
		"cost": 84000, "days": 14, "units": 2, "unit_value": 78000, "unit_rent": 520,
		"stages": ["Hazırlık", "Temel", "Yapı", "Tamamlama"],
	},
}

static func land_data(id: String) -> Dictionary:
	return LANDS.get(id, {})

static func land_ids() -> Array:
	return LANDS.keys()

static func project_data(id: String) -> Dictionary:
	return BUILDING_PROJECTS.get(id, {})

static func project_ids() -> Array:
	return BUILDING_PROJECTS.keys()

static func land_projects(land_id: String) -> Array:
	return land_data(land_id).get("projects", [])


## --- Aşama 11: imparatorluk sıralaması ---
## Net değer eşikleri; `Empire` autoload bu tabloyu kullanarak unvan verir.
const RANKS := [
	{"id": "mahalle", "title": "Mahalle Salonu", "min": 0,
		"desc": "Tek odalı salon, birkaç ekipman. Her şey senin el emeğin."},
	{"id": "semt", "title": "Semt Salonu", "min": 60000,
		"desc": "Düzenli üye, çalışan ve bakımı yapılan ekipman."},
	{"id": "sehir", "title": "Şehir Salonu", "min": 150000,
		"desc": "Şehirde adı bilinen, kampanyalarla büyüyen bir salon."},
	{"id": "zincir", "title": "Zincir Sahibi", "min": 400000,
		"desc": "Galeri ve inşaat işleri açıldı, portföy büyüyor."},
	{"id": "muteahhit", "title": "Müteahhit", "min": 900000,
		"desc": "Şehirde bina diken, emlak portföyünü yöneten iş insanı."},
	{"id": "zirve", "title": "Zirve", "min": 2000000,
		"desc": "Şehrin en büyük spor ve gayrimenkul imparatorluğu."},
]

static func rank_ids() -> Array:
	return RANKS.map(func(r: Dictionary) -> String: return String(r.get("id", "")))

static func rank_data(index: int) -> Dictionary:
	if index < 0 or index >= RANKS.size():
		return {}
	return RANKS[index]

## Net değere karşılık gelen unvan indeksi (0 tabanlı).
static func rank_index_for(net: int) -> int:
	var idx := 0
	for i in RANKS.size():
		if net >= int(RANKS[i].get("min", 0)):
			idx = i
	return idx

## --- Aşama 10: kampanyalar ---
## `demand` aday akışına ek oran, `spend` üye günlük harcama çarpanı.
const CAMPAIGNS := {
	"indirim_haftasi": {
		"name": "İndirim Haftası",
		"desc": "Kısa ve ucuz. Üye harcaması düşer, aday akışı artar.",
		"cost": 1500,
		"days": 3,
		"demand": 0.25,
		"spend": 0.8,
		"reputation": 0.0,
	},
	"sosyal_medya": {
		"name": "Sosyal Medya Reklamı",
		"desc": "Haftalık reklam. Aday akışı belirgin artar.",
		"cost": 3000,
		"days": 7,
		"demand": 0.5,
		"spend": 0.97,
		"reputation": 0.6,
	},
	"ucretsiz_deneme": {
		"name": "Ücretsiz Deneme Günleri",
		"desc": "Kapıyı sonuna kadar aç: çok aday, düşük günlük harcama.",
		"cost": 6000,
		"days": 5,
		"demand": 0.9,
		"spend": 0.6,
		"reputation": 0.3,
	},
	"buyuk_acilis": {
		"name": "Büyük Açılış",
		"desc": "Prestij kampanyası. Güçlü talep, harcama düşmez.",
		"cost": 25000,
		"days": 10,
		"demand": 1.6,
		"spend": 1.05,
		"reputation": 1.5,
	},
}

static func city_data(id: String) -> Dictionary:
	return CITIES.get(id, {})

static func city_ids() -> Array:
	return CITIES.keys()

static func campaign_data(id: String) -> Dictionary:
	return CAMPAIGNS.get(id, {})

static func campaign_ids() -> Array:
	return CAMPAIGNS.keys()

## --- Aşama 8: yönetim modu (panel tabanlı işletme simülasyonu) ---

const MEMBERSHIP_PLANS := {
	"aylik": {"name": "Aylık", "days": 30, "multiplier": 1.0},
	"uc_aylik": {"name": "3 Aylık", "days": 90, "multiplier": 0.9},
	"yillik": {"name": "Yıllık", "days": 365, "multiplier": 0.75},
}

const BASE_MONTHLY_FEE := 1500
const FEE_MIN := 700
const FEE_MAX := 4500
## Üyelerin günlük ek harcaması (PT, kafe, dolap): aylık ücretin bu oranı / 30.
const MEMBER_DAILY_SPEND_RATIO := 2.4
const MEMBERS_BASE_CAPACITY := 20
const GYM_BASE_SLOTS := 6
const DAILY_RENT := 350
const RENT_PER_SLOT := 30
const MARKET_VOLATILITY := 0.08
const MARKET_MIN := 0.65
const MARKET_MAX := 1.55
const MARKET_SELL_RATIO := 0.62
const MARKET_HISTORY := 14
## --- Aşama 12: salon işletmesi (isim, açık/kapalı, temizlik) ---

const CLEAN_BASE_COST := 250
const CLEAN_COST_PER_POINT := 6.0
const DIRTY_BASE := 2.0
const DIRTY_PER_MEMBER := 0.45

const MARKETING_COST := 3000
const MARKETING_MAX := 5
const SIM_DAY_SECONDS := 40.0
const MEMBER_SATISFACTION_START := 62.0
const MEMBER_CHURN_THRESHOLD := 45.0

const MEMBER_FIRST_NAMES := [
	"Ahmet", "Mehmet", "Ayşe", "Fatma", "Mustafa", "Zeynep", "Elif", "Emre",
	"Burak", "Deniz", "Selin", "Cem", "Hakan", "Merve", "Onur", "Seda",
	"Kerem", "Ece", "Yusuf", "Gizem", "Barış", "Derya", "Okan", "Pınar",
	"Serkan", "İrem", "Tolga", "Buse", "Murat", "Nazlı",
]

const MEMBER_LAST_NAMES := [
	"Yılmaz", "Kaya", "Demir", "Şahin", "Çelik", "Yıldız", "Yıldırım", "Öztürk",
	"Aydın", "Özdemir", "Arslan", "Doğan", "Kılıç", "Aslan", "Çetin", "Kara",
	"Koç", "Kurt", "Özkan", "Şimşek", "Polat", "Erdoğan", "Güneş", "Aksoy",
]

static func plan_data(id: String) -> Dictionary:
	return MEMBERSHIP_PLANS.get(id, {})

static func plan_ids() -> Array:
	return MEMBERSHIP_PLANS.keys()

static func plan_fee(plan_id: String, monthly_fee: int) -> int:
	var data: Dictionary = MEMBERSHIP_PLANS.get(plan_id, {})
	var days := int(data.get("days", 30))
	var mult := float(data.get("multiplier", 1.0))
	return int(round(float(monthly_fee) * float(days) / 30.0 * mult))

## Aşama 8: yönetim modu görev zinciri (panelden yönetilen salon).
const MG_QUESTS := [
	{
		"id": "mg_salon_adi",
		"title": "Salona İsim Ver",
		"desc": "Salon sekmesinden salonuna bir isim ver.",
		"event": "gym_named",
		"target": 1,
		"reward": 300,
	},
	{
		"id": "mg_salon_acil",
		"title": "Salonu Aç",
		"desc": "Salonu müşteriye aç; kapalı salon gelir üretmez.",
		"event": "gym_opened",
		"target": 1,
		"reward": 200,
	},
	{
		"id": "mg_ilk_uye",
		"title": "İlk Üye",
		"desc": "Potansiyel üyelerden birini kaydet ve aidatı kasaya al.",
		"event": "member_signed",
		"target": 1,
		"reward": 300,
	},
	{
		"id": "mg_ilk_gun",
		"title": "İlk Kazanç",
		"desc": "Bir günü tamamla; üye harcamaları günlük gelir üretsin.",
		"event": "management_day",
		"target": 1,
		"reward": 400,
	},
	{
		"id": "mg_ekipman",
		"title": "Donanımı Büyüt",
		"desc": "Piyasadan bir ekipman al ve salona kur.",
		"event": "equipment_placed",
		"target": 1,
		"reward": 600,
	},
	{
		"id": "mg_personel",
		"title": "Ekip Kur",
		"desc": "Bir antrenör veya temizlik görevlisi işe al.",
		"event": "staff_hired",
		"target": 1,
		"reward": 800,
	},
	{
		"id": "mg_para",
		"title": "İlk Sermaye",
		"desc": "Kasada 50.000 ₺ biriktir; araç ticaretine girmek için yeterli.",
		"event": "money",
		"target": 50000,
		"reward": 1200,
	},
	{
		"id": "mg_oto_galeri",
		"title": "Oto Galeriyi Aç",
		"desc": "Araç sekmesinden oto galeriyi aç.",
		"event": "business_unlocked",
		"business": "oto_galeri",
		"target": 1,
		"reward": 1500,
	},
	{
		"id": "mg_ilk_arac",
		"title": "İlk Aracı Al",
		"desc": "İlanı incele, pazarlık et ve ilk aracını satın al.",
		"event": "vehicle_purchased",
		"target": 1,
		"reward": 800,
	},
	{
		"id": "mg_ilk_satis",
		"title": "İlk Aracı Sat",
		"desc": "Bakımını yap, fiyat belirle ve aracı sat; kâr/zararı gör.",
		"event": "vehicle_sold",
		"target": 1,
		"reward": 1500,
	},
	{
		"id": "mg_muteahhit",
		"title": "Müteahhitlik Ofisi",
		"desc": "İnşaat sekmesinden müteahhitlik ofisini aç.",
		"event": "business_unlocked",
		"business": "muteahhitlik",
		"target": 1,
		"reward": 2000,
	},
	{
		"id": "mg_arsa",
		"title": "İlk Arsa",
		"desc": "Satılık arsalardan birini satın al.",
		"event": "land_bought",
		"target": 1,
		"reward": 1200,
	},
	{
		"id": "mg_ilk_bina",
		"title": "İlk Bina",
		"desc": "Arsaya proje seç, inşaatı başlat ve binayı tamamla.",
		"event": "contract_completed",
		"target": 1,
		"reward": 2500,
	},
	{
		"id": "mg_ilk_daire",
		"title": "İlk Daire Satışı",
		"desc": "Tamamlanan binadan bir daire sat.",
		"event": "apartment_sold",
		"target": 1,
		"reward": 3000,
	},
	{
		"id": "mg_on_uye",
		"title": "On Üye",
		"desc": "Toplam 10 üye kaydı yap; düzenli gelir büyüsün.",
		"event": "member_signed",
		"target": 10,
		"reward": 1500,
	},
	{
		"id": "mg_sehir",
		"title": "Şehre Açıl",
		"desc": "Emlak ofisini aç; şehirdeki üçüncü iş kolun da çalışsın.",
		"event": "business_unlocked",
		"business": "real_estate",
		"target": 1,
		"reward": 2500,
	},
]

static func quest_chain(chain_id: String) -> Array:
	if chain_id == "management":
		return MG_QUESTS
	return QUESTS
