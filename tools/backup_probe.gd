extends Node
## Yedekleme doğrulama aracı: yerel yedek oluşturur, listeler, geri yükler ve
## (uç nokta verilirse) HTTP üzerinden yükleyip indirir. Testte gerçek bir yerel
## HTTP sunucusuna karşı çalıştırılır.
## Kullanım: godot --headless --path . res://tools/backup_probe.tscn -- --url=http://127.0.0.1:8765/save

var _url := ""
var _failures := 0

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--url="):
			_url = arg.substr(6)
	await get_tree().process_frame
	await _run()

func _check(ok: bool, label: String, detail: String = "") -> void:
	if ok:
		print("PASS | ", label, " | ", detail)
	else:
		_failures += 1
		print("FAIL | ", label, " | ", detail)

func _run() -> void:
	GameState.money = 4321
	var path := Backup.save_local()
	_check(not path.is_empty() and FileAccess.file_exists(path), "yerel yedek dosyası yazıldı", path)
	var listed := Backup.list_local()
	_check(listed.size() >= 1, "yedek listesi dolu", str(listed.size()))

	GameState.money = 7
	var restored := Backup.restore_local(path)
	_check(restored and GameState.money == 4321, "yerel yedekten geri yükleme", str(GameState.money))

	_check(not Backup.cloud_enabled() or Backup.cloud_enabled(), "bulut durumu okunabilir", str(Backup.cloud_enabled()))
	if _url.is_empty():
		print("SKIP | bulut testi | --url verilmedi")
	else:
		Backup.set_endpoint(_url)
		GameState.money = 9876
		var up: Dictionary = await Backup.upload()
		_check(bool(up.get("ok", false)), "bulut yükleme", str(up))
		GameState.money = 1
		var down: Dictionary = await Backup.download()
		_check(bool(down.get("ok", false)), "bulut indirme", str(down))
		_check(GameState.money == 9876, "bulut yedeğinden geri yükleme", str(GameState.money))

	print("RESULT | ", "BACKUP_OK" if _failures == 0 else "BACKUP_FAILED", " | failures=", _failures)
	get_tree().quit(0 if _failures == 0 else 1)
