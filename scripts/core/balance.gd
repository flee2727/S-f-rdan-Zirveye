class_name Balance
extends RefCounted
## Oyun dengesi (ekonomi, ekipman kataloğu, görevler) için tek kaynak.
## Tüm sayısal ayarlar burada tutulur; Aşama 2+ modülleri de burayı genişletir.

const START_MONEY := 2500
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
		"desc": "Sanat satışı ve sergiler. Günlük pasif gelir sağlar.",
		"cost": 4000,
		"daily_income": 260,
		"reputation_required": 8.0,
	},
	"construction": {
		"name": "İnşaat Firması",
		"desc": "Şehirdeki inşaat projeleri. Yüksek günlük gelir.",
		"cost": 12000,
		"daily_income": 720,
		"reputation_required": 20.0,
	},
	"real_estate": {
		"name": "Emlak Ofisi",
		"desc": "Kiralama ve satış gelirleri. En yüksek pasif gelir.",
		"cost": 25000,
		"daily_income": 1500,
		"reputation_required": 35.0,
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

