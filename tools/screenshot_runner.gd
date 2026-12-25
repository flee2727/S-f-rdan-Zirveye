extends Node
## Geliştirme aracı: oyunu başlatıp belirli bir görünümden PNG ekran görüntüsü alır.
## Kullanım:
##   xvfb-run -a godot --path . res://tools/screenshot_runner.tscn -- --out=/tmp/shot.png --view=spawn

var _main: Node = null

func _ready() -> void:
	var args := _parse_args()
	var packed: PackedScene = load("res://scenes/main.tscn")
	_main = packed.instantiate()
	add_child(_main)
	var view := String(args.get("view", "spawn"))
	for i in range(45):
		await get_tree().process_frame
	_apply_view(view)
	for i in range(25):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := String(args.get("out", "/tmp/shot.png"))
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(out)
	print("SCREENSHOT ", out, " err=", err, " size=", image.get_size(), " view=", view)
	get_tree().quit()

func _apply_view(view: String) -> void:
	match view:
		"interior":
			_main.player.global_position = Vector3(0.0, 0.05, 2.2)
			_main.camera_rig.yaw = PI
			_main.camera_rig.pitch = -0.12
		"shop":
			Events.shop_requested.emit()
		"salon":
			_main.equipment_manager.equipment_list[0].condition = 48.0
			Events.salon_requested.emit()
		"businesses":
			Events.businesses_requested.emit()
		"vehicles":
			GameState.earn(10000)
			Events.vehicles_requested.emit()
		"driving":
			GameState.earn(12000)
			_main.vehicle_manager.purchase("hatch")
			var car: Vehicle = _main.vehicle_manager.vehicles[0]
			car.global_position = Vector3(-2.0, 0.0, 13.2)
			car.rotation.y = -PI * 0.5
			car.enter(_main.player)
			_main.camera_rig.set_target(car, 1.4, 8.0)
			_main.camera_rig.yaw = -PI * 0.5
		"quests":
			Events.quests_requested.emit()
		"settings":
			Events.settings_requested.emit()
		"placement":
			_main.player.global_position = Vector3(-1.0, 0.05, 1.0)
			_main.player.rotation.y = PI
			_main.camera_rig.yaw = 0.0
			_main.equipment_manager.purchase("bench")
			print("PLACEMENT active=", _main.placement.active,
				" valid=", _main.placement.valid,
				" ghost_pos=", _main.placement.ghost.position if _main.placement.ghost != null else "null",
				" reason=", _main.placement.last_reason)
		"placement_clear":
			_main.player.global_position = Vector3(-1.0, 0.05, 1.0)
			_main.player.rotation.y = PI
			_main.camera_rig.yaw = 0.0
			_main.camera_rig.pitch = -0.55
			_main.camera_rig.distance = 6.0
			_main.equipment_manager.purchase("bench")
			_main.ui.visible = false
			print("PLACEMENT active=", _main.placement.active,
				" valid=", _main.placement.valid,
				" ghost_pos=", _main.placement.ghost.position if _main.placement.ghost != null else "null",
				" reason=", _main.placement.last_reason)
		"street":
			_main.player.global_position = Vector3(-4.0, 0.05, 10.0)
			_main.camera_rig.yaw = PI * 0.85
			_main.camera_rig.pitch = -0.05
		_:
			pass

func _parse_args() -> Dictionary:
	var out := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts := arg.substr(2).split("=", true, 1)
			out[parts[0]] = parts[1]
	return out
