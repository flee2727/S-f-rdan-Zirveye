extends Node
## Performans ölçüm aracı: sahneyi yükler, düğüm/çizim yükünü ve kare süresini raporlar.
## Kullanım: xvfb-run -a godot --path . res://tools/perf_probe.tscn
## Yazılım tabanlı OpenGL ile çalıştığı için FPS değerleri gerçek cihazdan düşüktür;
## amaç göreli yük ve sahne karmaşıklığını ölçmektir.

const SAMPLE_FRAMES := 240

var _frames := 0
var _accum := 0.0
var _main: Node

func _ready() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	_main = scene.instantiate()
	add_child(_main)

func _process(delta: float) -> void:
	_frames += 1
	if _frames < 30:
		return
	_accum += delta
	if _frames < 30 + SAMPLE_FRAMES:
		return
	_report()
	set_process(false)

func _report() -> void:
	var avg_ms := (_accum / float(SAMPLE_FRAMES)) * 1000.0
	var mesh_count := 0
	var light_count := 0
	var total := 0
	var stack: Array[Node] = [_main]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		total += 1
		if node is MeshInstance3D:
			mesh_count += 1
		elif node is Light3D:
			light_count += 1
		for child in node.get_children():
			stack.append(child)
	print("PERF | nodes=%d meshes=%d lights=%d | avg_frame_ms=%.2f | fps=%.1f" % [
		total, mesh_count, light_count, avg_ms, 1000.0 / maxf(avg_ms, 0.01),
	])
	var active_lights := 0
	for n in _main.find_children("*", "Light3D", true, false):
		if n.visible:
			active_lights += 1
	print("PERF | active_lights=%d" % active_lights)
	print("PERF | quality=%s | renderer=%s" % [Quality.label(), ProjectSettings.get_setting("rendering/renderer/rendering_method")])
	get_tree().quit()
