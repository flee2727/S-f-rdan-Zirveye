extends Node3D
## Oyun giriş noktası: dünyayı, oyuncuyu, sistemleri ve arayüzü kurar; kaydı bağlar.

const STAFF_NPC := preload("res://scripts/gameplay/staff_npc.gd")

var world: WorldBuilder
var player: PlayerController
var camera_rig: CameraRig
var equipment_manager: EquipmentManager
var customer_manager: CustomerManager
var vehicle_manager: VehicleManager
var pedestrian_manager: PedestrianManager
var traffic_system: TrafficSystem
var traffic_flow: TrafficFlow
var construction_visuals: ConstructionVisuals
var light_culler: LightCuller
var placement: PlacementController
var ui: UIRoot

var _entered_gym := false
var _staff_npcs: Dictionary = {}

func _ready() -> void:
	get_tree().auto_accept_quit = false
	_build_world()
	_build_player()
	_build_gameplay()
	_build_ui()
	_wire_save()
	_start_session()

# ---------------------------------------------------------------- kurulum

func _build_world() -> void:
	world = WorldBuilder.new()
	world.name = "World"
	add_child(world)
	world.build()
	world.gym_area.body_entered.connect(_on_gym_entered)

	construction_visuals = ConstructionVisuals.new()
	construction_visuals.name = "ConstructionVisuals"
	add_child(construction_visuals)
	construction_visuals.setup(world.city, world)

func _build_player() -> void:
	player = PlayerController.new()
	player.name = "Player"
	player.position = WorldLayout.PLAYER_SPAWN
	player.rotation.y = PI
	add_child(player)
	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.target = player
	camera_rig.global_position = player.global_position + Vector3(0.0, 1.5, 0.0)

func _build_gameplay() -> void:
	equipment_manager = EquipmentManager.new()
	equipment_manager.name = "EquipmentManager"
	add_child(equipment_manager)

	customer_manager = CustomerManager.new()
	customer_manager.name = "CustomerManager"
	customer_manager.equipment_manager = equipment_manager
	add_child(customer_manager)

	vehicle_manager = VehicleManager.new()
	vehicle_manager.name = "VehicleManager"
	add_child(vehicle_manager)

	pedestrian_manager = PedestrianManager.new()
	pedestrian_manager.name = "PedestrianManager"
	add_child(pedestrian_manager)

	traffic_system = TrafficSystem.new()
	traffic_system.name = "TrafficSystem"
	add_child(traffic_system)
	traffic_system.setup(player, world.city.traffic_lights)

	traffic_flow = TrafficFlow.new()
	traffic_flow.name = "TrafficFlow"
	add_child(traffic_flow)
	traffic_flow.setup(world.city.traffic_lights, player)

	placement = PlacementController.new()
	placement.name = "PlacementController"
	placement.player = player
	placement.manager = equipment_manager
	add_child(placement)
	Events.placement_started.connect(placement.start)
	Events.placement_ended.connect(func(ok: bool) -> void:
		if ok:
			SaveManager.save_game(false)
	)

func _build_ui() -> void:
	ui = UIRoot.new()
	ui.name = "UI"
	ui.equipment_manager = equipment_manager
	ui.customer_manager = customer_manager
	ui.vehicle_manager = vehicle_manager
	ui.player = player
	ui.sun = world.sun
	add_child(ui)
	Quality.bind(world.sun, world.environment_node.environment)
	ui.set_quality_label(Quality.label())
	light_culler = LightCuller.new()
	light_culler.name = "LightCuller"
	add_child(light_culler)
	light_culler.player = player
	light_culler.collect(self)
	ui.joystick.value_changed.connect(func(v: Vector2) -> void: player.input_vector = v)
	ui.placement_confirm_pressed.connect(func() -> void: placement.confirm())
	ui.placement_rotate_pressed.connect(func() -> void: placement.rotate_ghost())
	ui.placement_cancel_pressed.connect(func() -> void: placement.cancel())
	ui.action_pressed.connect(_on_action_pressed)
	ui.save_requested.connect(func() -> void: SaveManager.save_game(true))
	ui.reset_requested.connect(_reset_game)

func _wire_save() -> void:
	SaveManager.world_snapshot = _snapshot_world
	SaveManager.world_restore = _restore_world

func _start_session() -> void:
	var loaded := SaveManager.has_save() and SaveManager.load_game()
	if not loaded:
		GameState.reset()
		Quests.reset()
		Clock.reset()
		Staff.reset()
		Construction.reset()
		RealEstate.reset()
		Gym.reset()
		Members.reset()
		Market.reset()
		Sim.reset()
		Campaign.reset()
		player.global_position = WorldLayout.PLAYER_SPAWN
		player.rotation.y = PI
		camera_rig.yaw = 0.0
		camera_rig.global_position = player.global_position + Vector3(0.0, 1.5, 0.0)
	Sim.start_passive()
	Staff.changed.connect(_sync_staff_npcs)
	_sync_staff_npcs()
	if construction_visuals != null:
		construction_visuals.refresh()
	if Gym.installed.is_empty():
		equipment_manager.setup_starter_equipment()
	Events.toast.emit(Loc.t("toast_loaded" if loaded else "toast_new_game"))
	SaveManager.autosave_enabled = true

## İşe alınan her personel için salonda gerçek bir NPC tutar.
func _sync_staff_npcs() -> void:
	for id in _staff_npcs.keys():
		if not Staff.is_hired(String(id)):
			var old: Node = _staff_npcs[id]
			_staff_npcs.erase(id)
			if is_instance_valid(old):
				old.queue_free()
	for id in Staff.hired:
		var key := String(id)
		if _staff_npcs.has(key):
			continue
		var npc := STAFF_NPC.new()
		npc.name = "Staff_%s" % key
		add_child(npc)
		npc.position = Vector3(randf_range(-3.2, 3.2), 0.0, randf_range(-3.4, -1.0))
		npc.setup(key)
		_staff_npcs[key] = npc

# ---------------------------------------------------------------- kayıt

func _snapshot_world() -> Dictionary:
	return {
		"equipment": equipment_manager.serialize(),
		"vehicles": vehicle_manager.snapshot(),
		"player": {
			"pos": [player.global_position.x, player.global_position.y, player.global_position.z],
			"rot": player.rotation.y,
			"camera_yaw": camera_rig.yaw,
		},
	}

func _restore_world(data: Dictionary) -> void:
	if Gym.installed.is_empty() and data.has("equipment"):
		equipment_manager.restore(data.get("equipment", []))
	vehicle_manager.restore(data.get("vehicles", []))
	var player_data: Dictionary = data.get("player", {})
	if player_data.has("pos"):
		var arr: Array = player_data["pos"]
		if arr.size() >= 3:
			player.global_position = Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	player.rotation.y = float(player_data.get("rot", 0.0))
	camera_rig.yaw = float(player_data.get("camera_yaw", 0.0))
	if vehicle_manager.nearest_vehicle(player.global_position, 1.6) != null:
		player.global_position += Vector3(2.4, 0.1, 0.0)
	camera_rig.global_position = player.global_position + Vector3(0.0, 1.5, 0.0)

# ---------------------------------------------------------------- akış

func _process(delta: float) -> void:
	player.camera_yaw = camera_rig.yaw
	var blocking := ui.is_blocking()
	player.can_move = not blocking
	camera_rig.set_input_enabled(not blocking)
	if blocking:
		player.input_vector = Vector2.ZERO
	if placement.active:
		ui.set_placement_valid(placement.valid)
	_update_action_button(delta)

func _update_action_button(delta: float) -> void:
	if ui.is_blocking() or placement.active:
		ui.hide_action()
		return
	if player.driving and player.vehicle != null:
		ui.show_action(Loc.t("action_exit_vehicle"))
		camera_rig.yaw = lerp_angle(camera_rig.yaw, player.vehicle.rotation.y,
			clampf(delta * 2.5, 0.0, 1.0))
		return
	var desk := _nearby_desk()
	if not desk.is_empty():
		if desk == "resepsiyon":
			ui.show_action("Resepsiyon · Yönetim (E)")
		else:
			ui.show_action(Loc.tf("action_desk", {
				"name": String(WorldLayout.building_data(desk).get("name", desk)),
			}))
		return
	if vehicle_manager.nearest_vehicle(player.global_position, 3.4) != null:
		ui.show_action(Loc.t("action_enter_vehicle"))
	else:
		ui.hide_action()

## Oyuncunun etkileşebileceği bina masası (Aşama 4: bina içlerine girme).
func _nearby_desk() -> String:
	if player.driving:
		return ""
	if player.global_position.distance_to(WorldLayout.RECEPTION_POS) < 2.6:
		return "resepsiyon"
	return WorldLayout.nearest_desk(player.global_position, 2.4)

func _open_building_panel(id: String) -> void:
	if id == "resepsiyon":
		ui.open_management("uyeler")
		return
	match id:
		"insaat":
			Events.construction_requested.emit()
		"emlak":
			Events.real_estate_requested.emit()
		"galeri":
			Events.businesses_requested.emit()
		"garaj":
			Events.vehicles_requested.emit()

func _on_action_pressed() -> void:
	if player.driving:
		var current := player.vehicle
		if current != null:
			current.leave()
			camera_rig.set_target(player, 1.5, 4.6)
		return
	var desk := _nearby_desk()
	if not desk.is_empty():
		_open_building_panel(desk)
		return
	var near := vehicle_manager.nearest_vehicle(player.global_position, 3.4)
	if near != null and not near.is_occupied():
		near.enter(player)
		camera_rig.set_target(near, 1.4, 8.0)

func _on_gym_entered(body: Node3D) -> void:
	if body != player or _entered_gym:
		return
	if not world.gym_area.overlaps_body(player):
		return
	_entered_gym = true
	Events.enter_gym.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		if ui.management != null:
			ui.close_management()
		elif not ui.is_blocking() and not placement.active:
			ui.open_management("uyeler")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		if placement.active:
			placement.cancel()
		elif ui.any_panel_open():
			ui.close_all_panels()
	elif event.is_action_pressed("interact") and not ui.is_blocking() and not placement.active:
		_on_action_pressed()

func _reset_game() -> void:
	if placement.active:
		placement.cancel()
	if player.driving:
		player.vehicle.leave()
		camera_rig.set_target(player, 1.5, 4.6)
	SaveManager.delete_save()
	customer_manager.clear_all()
	equipment_manager.clear()
	vehicle_manager.clear()
	GameState.reset()
	Quests.reset()
	Clock.reset()
	Staff.reset()
	Construction.reset()
	RealEstate.reset()
	Gym.reset()
	Members.reset()
	Market.reset()
	Sim.reset()
	if construction_visuals != null:
		construction_visuals.refresh()
	_entered_gym = false
	equipment_manager.setup_starter_equipment()
	player.global_position = WorldLayout.PLAYER_SPAWN
	player.rotation.y = PI
	camera_rig.yaw = 0.0
	camera_rig.global_position = player.global_position + Vector3(0.0, 1.5, 0.0)
	SaveManager.save_game(false)
	Events.toast.emit(Loc.t("toast_new_game"))

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			_save_and_quit()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if ui != null and ui.any_panel_open():
				ui.close_all_panels()
			else:
				_save_and_quit()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if SaveManager != null and SaveManager.autosave_enabled:
				SaveManager.save_game(false)

func _save_and_quit() -> void:
	if SaveManager != null and SaveManager.autosave_enabled:
		SaveManager.save_game(false)
	get_tree().quit()
