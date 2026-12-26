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
	args_tab = String(args.get("tab", "uyeler"))
	var settle := int(args.get("frames", "25"))
	for i in range(45):
		await get_tree().process_frame
	_apply_view(view)
	for i in range(settle):
		await get_tree().process_frame
	var states: Array = []
	if _main != null and _main.customer_manager != null:
		for c in _main.customer_manager.customers:
			states.append("%d" % c.state)
	print("STATE customers=", states, " served=", _main.customer_manager.served_count() if _main != null else -1)
	await RenderingServer.frame_post_draw
	var out := String(args.get("out", "/tmp/shot.png"))
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(out)
	print("SCREENSHOT ", out, " err=", err, " size=", image.get_size(), " view=", view)
	get_tree().quit()

var args_tab := "uyeler"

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
		"site":
			GameState.earn(300000)
			Business.unlock("muteahhitlik")
			Contractor.buy_land("sanayi")
			Contractor.start_project("sanayi", "apartman_kucuk")
			for i in range(2):
				Sim.end_day()
			var site: Rect2 = WorldLayout.CONSTRUCTION_SITE
			var center := Vector3(site.position.x + site.size.x * 0.5, 0.05, site.position.y + site.size.y * 0.5)
			_main.player.global_position = center + Vector3(0.0, 0.05, 7.5)
			var cam := Camera3D.new()
			cam.name = "SiteCamera"
			_main.add_child(cam)
			cam.global_position = center + Vector3(6.0, 6.0, 12.0)
			cam.look_at(center + Vector3(0.0, 3.0, 0.0))
			cam.make_current()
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
					" reason=", _main.placement.last_reason)
		"placement_clear":
			_main.player.global_position = Vector3(-1.0, 0.05, 1.0)
			_main.player.rotation.y = PI
			_main.camera_rig.yaw = 0.0
			_main.camera_rig.pitch = -0.55
			_main.camera_rig.distance = 6.0
			_main.equipment_manager.purchase("bench")
			_main.ui.visible = false
		"gym":
			_main.player.global_position = Vector3(0.4, 0.05, 2.8)
			_main.player.rotation.y = PI
			_main.camera_rig.yaw = 0.0
			_main.camera_rig.pitch = -0.1
		"gym_inside":
			_main.player.global_position = Vector3(0.0, 0.05, -1.2)
			_main.player.rotation.y = PI
			_main.camera_rig.yaw = 0.0
			_main.camera_rig.pitch = -0.22
			_main.camera_rig.distance = 6.5
			for node in _main.equipment_manager.equipment_list:
				print("EQ ", node.type, " @ ", node.global_position)
		"gym_busy":
			GameState.earn(5000)
			Staff.hire("trainer")
			Staff.hire("cleaner")
			for i in range(3):
				_main.customer_manager.try_spawn()
			_main.player.global_position = Vector3(0.4, 0.05, 2.8)
			_main.player.rotation.y = PI
			_main.camera_rig.yaw = 0.0
			_main.camera_rig.pitch = -0.1
		"management":
			_main.ui.open_management(String(args_tab))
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
