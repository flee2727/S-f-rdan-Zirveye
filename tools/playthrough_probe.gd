extends Node
## Oynanış duman testi (soak): gerçek sahneyi yükler, hızlandırılmış zamanla (Engine.time_scale)
## iki oyun günü boyunca müşteri/gelir döngüsünü çalıştırır, ekipman alır ve yerleştirir,
## kaydedip geri yükler. Amaç: uzun süreli çalışmada çökme, kilitlenme veya durum bozulması yok.
## Kullanım: godot --headless --path . res://tools/playthrough_probe.tscn

const MAIN := preload("res://scenes/main.tscn")
const TARGET_DAYS := 2
const TIME_SCALE := 8.0
const MAX_FRAMES := 30000
const SAVE_BACKUP := "user://playthrough_backup.json"

var _main: Node
var _failures := 0
var _checks := 0
var _had_save := false

func _ready() -> void:
	await get_tree().process_frame
	_preserve_save()
	_main = MAIN.instantiate()
	add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame

	GameState.money = 4000
	var start_money := GameState.money
	var start_served: int = _main.customer_manager.served_count()
	var start_day := Clock.day
	print("PLAY | başlangıç | gün=", start_day, " para=", start_money, " hizmet=", start_served)

	var bought: bool = _main.equipment_manager.purchase("bench")
	_check(bought, "ekipman satın alındı (bench)")
	_main.player.global_position = Vector3(-2.0, 0.05, 1.0)
	_main.placement._refresh()
	var placed: bool = _main.placement.confirm()
	_check(placed, "ekipman yerleştirildi", _main.placement.last_reason)
	_main.player.global_position = Vector3(4.2, 0.05, 0.4)
	print("PLAY | yerleşim sonrası | boşta=", _main.equipment_manager.available_equipment() != null,
		" kapasite=", _main.customer_manager.max_customers(), " açık=", Clock.is_open())

	Engine.time_scale = TIME_SCALE
	var frames := 0
	while Clock.day < start_day + TARGET_DAYS and frames < MAX_FRAMES:
		await get_tree().process_frame
		frames += 1
		if frames % 500 == 0:
			print("PLAY | gün=", Clock.day, " saat=", Clock.time_string(), " para=", GameState.money,
				" hizmet=", _main.customer_manager.served_count(), " kuyruk=", _main.customer_manager.queue_length(),
				" müşteri=", _main.customer_manager.customers.size(), " kayıp=", _main.customer_manager.lost_count(),
				" durum=", _states())
	Engine.time_scale = 1.0

	_check(Clock.day >= start_day + TARGET_DAYS, "hedef gün sayısına ulaşıldı",
		"%d -> %d (%d kare)" % [start_day, Clock.day, frames])
	_check(_main.customer_manager.served_count() > start_served, "müşteriler hizmet aldı",
		"%d -> %d" % [start_served, _main.customer_manager.served_count()])
	_check(GameState.money != start_money, "para akışı gerçekleşti", "%d -> %d" % [start_money, GameState.money])
	_check(_main.equipment_manager.count() >= 2, "ekipman sayısı arttı", str(_main.equipment_manager.count()))
	_check(Quests.completed.size() >= 1, "en az bir görev tamamlandı", str(Quests.completed.size()))
	_check(_main.light_culler.active_count() > 0, "ışık ayıklama açık ışık bırakıyor",
		str(_main.light_culler.active_count()))

	var saved := SaveManager.save_game(false)
	_check(saved, "oyun kaydedildi")
	var money_before := GameState.money
	var served_before := int(GameState.stats.get("customers_served", 0))
	GameState.money = 1
	GameState.stats["customers_served"] = 0
	_check(SaveManager.load_game(), "oyun geri yüklendi")
	_check(GameState.money == money_before, "para geri yüklendi", str(GameState.money))
	_check(int(GameState.stats.get("customers_served", 0)) == served_before, "müşteri sayacı geri yüklendi",
		str(GameState.stats.get("customers_served", 0)))

	await get_tree().process_frame
	print("PLAY | düğüm=", _count_nodes(get_tree().root), " ekipman=", _main.equipment_manager.count(),
		" gün=", Clock.day, " para=", GameState.money)
	print("SUMMARY | checks=", _checks, " failures=", _failures)
	print("RESULT | ", "PLAYTHROUGH_OK" if _failures == 0 else "PLAYTHROUGH_FAILED")
	_restore_save()
	get_tree().quit(0 if _failures == 0 else 1)

func _preserve_save() -> void:
	if not FileAccess.file_exists(SaveManager.save_path):
		return
	_had_save = true
	DirAccess.copy_absolute(ProjectSettings.globalize_path(SaveManager.save_path),
		ProjectSettings.globalize_path(SAVE_BACKUP))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.save_path))

func _restore_save() -> void:
	if not _had_save:
		return
	DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_BACKUP),
		ProjectSettings.globalize_path(SaveManager.save_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BACKUP))

func _check(ok: bool, label: String, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("PASS | ", label, " | ", detail)
	else:
		_failures += 1
		print("FAIL | ", label, " | ", detail)

func _states() -> String:
	var parts: Array[String] = []
	for customer in _main.customer_manager.customers:
		if is_instance_valid(customer):
			parts.append(str(customer.state))
	return ",".join(parts)

func _count_nodes(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total
