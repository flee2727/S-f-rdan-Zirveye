extends Node
## Yedekleme: yerel sürüm yedekleri (çevrimdışı, her zaman çalışır) ve isteğe bağlı
## HTTP uç noktasına bulut yükleme/indirme. Uç nokta tanımlı değilse yalnızca yerel
## yedekler kullanılır; hiçbir gizli anahtar gerekmez.

const BACKUP_DIR := "user://backups"
const MAX_LOCAL_BACKUPS := 5
const SETTING_URL := "sifirdan/cloud_backup_url"

var endpoint := ""

func _ready() -> void:
	endpoint = String(ProjectSettings.get_setting(SETTING_URL, ""))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BACKUP_DIR))

func set_endpoint(url: String) -> void:
	endpoint = url.strip_edges()

func cloud_enabled() -> bool:
	return not endpoint.is_empty()

## Geçerli oyun durumunun JSON kopyasını döndürür.
func snapshot_json() -> String:
	return JSON.stringify(SaveManager.build_payload())

## Yerel yedek dosyası oluşturur, eski yedekleri temizler. Dosya yolunu döndürür.
func save_local() -> String:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var path := "%s/save_%s.json" % [BACKUP_DIR, stamp]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(snapshot_json())
	file.close()
	_prune_local()
	return path

func list_local() -> Array:
	var result: Array = []
	var dir := DirAccess.open(BACKUP_DIR)
	if dir == null:
		return result
	for name in dir.get_files():
		if not name.ends_with(".json"):
			continue
		var path := "%s/%s" % [BACKUP_DIR, name]
		var info := {"name": name, "path": path, "size": 0, "modified": 0}
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null:
			info["size"] = file.get_length()
			file.close()
		info["modified"] = FileAccess.get_modified_time(path)
		result.append(info)
	result.sort_custom(func(a, b): return int(a["modified"]) > int(b["modified"]))
	return result

func restore_local(path: String) -> bool:
	return SaveManager.load_from(path)

## Yedeği HTTP uç noktasına gönderir. Dönen sözlük: ok, code, error.
func upload(url: String = "") -> Dictionary:
	var target := url if not url.is_empty() else endpoint
	if target.is_empty():
		return {"ok": false, "code": 0, "error": "uç nokta tanımlı değil"}
	var http := HTTPRequest.new()
	http.timeout = 10.0
	add_child(http)
	var headers := ["Content-Type: application/json"]
	var err := http.request(target, headers, HTTPClient.METHOD_POST, snapshot_json())
	if err != OK:
		http.queue_free()
		return {"ok": false, "code": 0, "error": "istek başlatılamadı (%d)" % err}
	var response: Array = await http.request_completed
	http.queue_free()
	var result := int(response[1])
	return {
		"ok": result >= 200 and result < 300,
		"code": result,
		"error": "" if result >= 200 and result < 300 else "HTTP %d" % result,
	}

## Yedeği HTTP uç noktasından indirir ve oyuna uygular. Dönen sözlük: ok, code, error.
func download(url: String = "") -> Dictionary:
	var target := url if not url.is_empty() else endpoint
	if target.is_empty():
		return {"ok": false, "code": 0, "error": "uç nokta tanımlı değil"}
	var http := HTTPRequest.new()
	http.timeout = 10.0
	add_child(http)
	var err := http.request(target, [], HTTPClient.METHOD_GET)
	if err != OK:
		http.queue_free()
		return {"ok": false, "code": 0, "error": "istek başlatılamadı (%d)" % err}
	var response: Array = await http.request_completed
	http.queue_free()
	var code := int(response[1])
	var body: PackedByteArray = response[3]
	if code < 200 or code >= 300:
		return {"ok": false, "code": code, "error": "HTTP %d" % code}
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "code": code, "error": "geçersiz yedek verisi"}
	return {"ok": SaveManager.apply_payload(parsed), "code": code, "error": ""}

func _prune_local() -> void:
	var files := list_local()
	for i in range(MAX_LOCAL_BACKUPS, files.size()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(String(files[i]["path"])))
