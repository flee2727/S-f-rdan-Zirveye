extends Node
## Çevrimdışı kayıt/geri yükleme. JSON dosyası + yedek kopya, otomatik kayıt zamanlayıcısı.
## Dünya verisi (ekipmanlar, oyuncu, işletmeler) main.gd tarafından Callable ile bağlanır.

const SAVE_VERSION := 4
const DEFAULT_PATH := "user://savegame.json"
const BACKUP_PATH := "user://savegame.bak.json"

var save_path := DEFAULT_PATH
var backup_path := BACKUP_PATH
var autosave_enabled := true
var world_snapshot: Callable = Callable()
var world_restore: Callable = Callable()
var preserved_world: Dictionary = {}
var last_error := ""
var last_save_unix := 0

var _autosave_timer := 0.0

func _process(delta: float) -> void:
	if not autosave_enabled:
		return
	_autosave_timer += delta
	if _autosave_timer >= Balance.AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		save_game(false)

func build_payload() -> Dictionary:
	var world := preserved_world.duplicate(true)
	if world_snapshot.is_valid():
		world = world_snapshot.call()
	return {
		"version": SAVE_VERSION,
		"saved_at": Time.get_unix_time_from_system(),
		"game": GameState.to_dict(),
		"quests": Quests.to_dict(),
		"clock": Clock.to_dict(),
		"staff": Staff.to_dict(),
		"construction": Construction.to_dict(),
		"real_estate": RealEstate.to_dict(),
		"progress": Progress.to_dict(),
		"quality": Quality.to_dict(),
		"music": Music.to_dict(),
		"sfx": {"enabled": Sfx.enabled},
		"ambient": {"enabled": Ambient.enabled},
		"gym": Gym.to_dict(),
		"members": Members.to_dict(),
		"market": Market.to_dict(),
		"sim": Sim.to_dict(),
		"city": City.to_dict(),
		"campaigns": Campaign.to_dict(),
		"empire": Empire.to_dict(),
		"ledger": Ledger.to_dict(),
		"vehicle_trade": VehicleTrade.to_dict(),
		"contractor": Contractor.to_dict(),
		"world": world,
		"enterprise": Enterprise.to_dict(),
	}

func has_save(path: String = "") -> bool:
	var target := path if not path.is_empty() else save_path
	return FileAccess.file_exists(target)

func save_game(notify: bool = true) -> bool:
	var ok := save_to(save_path, build_payload())
	if ok:
		_copy_to_backup()
		last_save_unix = int(Time.get_unix_time_from_system())
		Events.game_saved.emit(save_path)
		if notify:
			Events.toast.emit(Loc.t("toast_saved"))
	else:
		Events.save_failed.emit(last_error)
		if notify:
			Events.toast.emit(Loc.tf("toast_save_failed", {"reason": last_error}))
	return ok

func save_to(path: String, payload: Dictionary) -> bool:
	last_error = ""
	var tmp_path := path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		last_error = "dosya açılamadı (%s)" % error_string(FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_target := ProjectSettings.globalize_path(path)
	var rename_err := DirAccess.rename_absolute(abs_tmp, abs_target)
	if rename_err != OK:
		last_error = "kayıt taşınamadı (%s)" % error_string(rename_err)
		return false
	return true

func load_game() -> bool:
	if load_from(save_path):
		return true
	if FileAccess.file_exists(backup_path) and load_from(backup_path):
		Events.toast.emit(Loc.t("toast_loaded"))
		return true
	return false

func load_from(path: String) -> bool:
	last_error = ""
	if not FileAccess.file_exists(path):
		last_error = "kayıt bulunamadı"
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		last_error = "dosya açılamadı"
		return false
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		last_error = "kayıt bozuk (JSON)"
		return false
	return apply_payload(parsed)

func apply_payload(payload: Dictionary) -> bool:
	var version := int(payload.get("version", 0))
	if version > SAVE_VERSION:
		last_error = "kayıt sürümü desteklenmiyor (v%d)" % version
		return false
	if not payload.has("game"):
		last_error = "kayıt eksik (game)"
		return false
	GameState.from_dict(payload.get("game", {}))
	Quests.from_dict(payload.get("quests", {}))
	Clock.from_dict(payload.get("clock", {}))
	Staff.from_dict(payload.get("staff", {}))
	Construction.from_dict(payload.get("construction", {}))
	RealEstate.from_dict(payload.get("real_estate", {}))
	Progress.from_dict(payload.get("progress", {}))
	Quality.from_dict(payload.get("quality", {}))
	Music.from_dict(payload.get("music", {}))
	Sfx.set_enabled(bool(payload.get("sfx", {}).get("enabled", true)))
	Ambient.set_enabled(bool(payload.get("ambient", {}).get("enabled", true)))
	Gym.from_dict(payload.get("gym", {}))
	Members.from_dict(payload.get("members", {}))
	Market.from_dict(payload.get("market", {}))
	Sim.from_dict(payload.get("sim", {}))
	City.from_dict(payload.get("city", {}))
	Campaign.from_dict(payload.get("campaigns", {}))
	Empire.from_dict(payload.get("empire", {}))
	Ledger.from_dict(payload.get("ledger", {}))
	VehicleTrade.from_dict(payload.get("vehicle_trade", {}))
	Contractor.from_dict(payload.get("contractor", {}))
	Enterprise.from_dict(payload.get("enterprise", {}))
	preserved_world = payload.get("world", {}).duplicate(true)
	if world_restore.is_valid():
		world_restore.call(preserved_world.duplicate(true))
	Events.game_loaded.emit()
	return true

func delete_save() -> void:
	for path in [save_path, backup_path, save_path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _copy_to_backup() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var src := FileAccess.open(save_path, FileAccess.READ)
	if src == null:
		return
	var text := src.get_as_text()
	src.close()
	var dst := FileAccess.open(backup_path, FileAccess.WRITE)
	if dst == null:
		return
	dst.store_string(text)
	dst.close()
