extends Node
## Saha performans ölçümü: belirli süre kare sürelerini toplar, ortalama/yüzdelik
## değerleri hesaplar ve `user://benchmark.json` dosyasına yazar. Gerçek cihazda
## (APK içinde) Ayarlar > "Performans testi" ile çalıştırılır.

signal finished(result: Dictionary)

const RESULTS_PATH := "user://benchmark.json"

var running := false
var last_result: Dictionary = {}

var _deltas: Array[float] = []
var _duration := 0.0
var _elapsed := 0.0

func start(duration: float = 6.0) -> void:
	_deltas.clear()
	_elapsed = 0.0
	_duration = maxf(0.5, duration)
	running = true
	set_process(true)

func _process(delta: float) -> void:
	if not running:
		return
	_elapsed += delta
	_deltas.append(delta)
	if _elapsed >= _duration:
		_stop()

func _stop() -> void:
	running = false
	set_process(false)
	var result := _summarize(_deltas)
	last_result = result
	_write(result)
	finished.emit(result)

func _summarize(deltas: Array[float]) -> Dictionary:
	if deltas.is_empty():
		return {"frames": 0, "avg_fps": 0.0, "p50_ms": 0.0, "p95_ms": 0.0, "worst_ms": 0.0}
	var sorted := deltas.duplicate()
	sorted.sort()
	var total := 0.0
	for d in deltas:
		total += d
	var avg := total / float(deltas.size())
	var p50: float = sorted[int(float(sorted.size()) * 0.5)]
	var p95: float = sorted[mini(sorted.size() - 1, int(float(sorted.size()) * 0.95))]
	var worst: float = sorted[sorted.size() - 1]
	return {
		"frames": deltas.size(),
		"avg_fps": snappedf(1.0 / maxf(avg, 0.0001), 0.1),
		"p50_ms": snappedf(p50 * 1000.0, 0.1),
		"p95_ms": snappedf(p95 * 1000.0, 0.1),
		"worst_ms": snappedf(worst * 1000.0, 0.1),
		"quality": Quality.label(),
		"renderer": String(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile", "")),
		"device": OS.get_model_name(),
		"platform": OS.get_name(),
		"sampled_at": Time.get_datetime_string_from_system(),
	}

func _write(result: Dictionary) -> void:
	var file := FileAccess.open(RESULTS_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(result, "  "))
	file.close()
