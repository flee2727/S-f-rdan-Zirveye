class_name UIRoot
extends CanvasLayer
## Tüm arayüzü kurar ve olaylara bağlar. Paneller, joystick ve bildirimler burada.

signal placement_confirm_pressed
signal placement_rotate_pressed
signal placement_cancel_pressed
signal save_requested
signal reset_requested
signal action_pressed

var hud: GameHUD
var joystick: VirtualJoystick
var shop: ShopPanel
var salon: SalonPanel
var businesses: BusinessPanel
var vehicles_panel: VehiclePanel
var construction: ConstructionPanel
var real_estate: RealEstatePanel
var quest_panel: QuestPanel
var settings: SettingsPanel
var placement_bar: PlacementBar
var management: Control = null
var toast_box: VBoxContainer

var equipment_manager: EquipmentManager = null
var customer_manager: CustomerManager = null
var vehicle_manager: VehicleManager = null
var player: PlayerController = null
var sun: DirectionalLight3D = null

var _root: Control

func _ready() -> void:
	_build()
	_connect_events()

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	hud = GameHUD.new()
	hud.customer_manager = customer_manager
	_root.add_child(hud)

	joystick = VirtualJoystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 26.0
	joystick.offset_top = -306.0
	joystick.offset_right = 306.0
	joystick.offset_bottom = -26.0
	_root.add_child(joystick)

	toast_box = VBoxContainer.new()
	toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_box.offset_left = -320.0
	toast_box.offset_right = 320.0
	toast_box.offset_top = 124.0
	toast_box.offset_bottom = 124.0
	toast_box.alignment = BoxContainer.ALIGNMENT_CENTER
	toast_box.add_theme_constant_override("separation", 6)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(toast_box)

	shop = ShopPanel.new()
	shop.manager = equipment_manager
	_root.add_child(shop)

	salon = SalonPanel.new()
	salon.equipment_manager = equipment_manager
	_root.add_child(salon)

	businesses = BusinessPanel.new()
	_root.add_child(businesses)

	vehicles_panel = VehiclePanel.new()
	vehicles_panel.manager = vehicle_manager
	_root.add_child(vehicles_panel)

	construction = ConstructionPanel.new()
	_root.add_child(construction)

	real_estate = RealEstatePanel.new()
	_root.add_child(real_estate)

	quest_panel = QuestPanel.new()
	_root.add_child(quest_panel)

	settings = SettingsPanel.new()
	_root.add_child(settings)

	placement_bar = PlacementBar.new()
	_root.add_child(placement_bar)

func _connect_events() -> void:
	Events.toast.connect(show_toast)
	Events.shop_requested.connect(func() -> void: open_management("uyeler"))
	Events.salon_requested.connect(func() -> void: open_management("ekipman"))
	Events.businesses_requested.connect(func() -> void: open_management("isletmeler"))
	Events.vehicles_requested.connect(func() -> void: vehicles_panel.open())
	Events.construction_requested.connect(func() -> void: open_management("insaat"))
	Events.real_estate_requested.connect(func() -> void: open_management("isletmeler"))
	Events.quests_requested.connect(func() -> void: open_management("gorevler"))
	Events.settings_requested.connect(func() -> void: settings.open())
	Events.placement_started.connect(func(type: String) -> void:
		close_all_panels()
		placement_bar.show_for(type)
	)
	Events.placement_ended.connect(func(_ok: bool) -> void: placement_bar.hide_bar())
	Events.game_loaded.connect(func() -> void:
		if shop.is_open():
			shop.open()
	)

	placement_bar.confirm_pressed.connect(func() -> void: placement_confirm_pressed.emit())
	placement_bar.rotate_pressed.connect(func() -> void: placement_rotate_pressed.emit())
	placement_bar.cancel_pressed.connect(func() -> void: placement_cancel_pressed.emit())
	hud.action_pressed.connect(func() -> void: action_pressed.emit())

	settings.save_pressed.connect(func() -> void: save_requested.emit())
	settings.reset_pressed.connect(func() -> void: reset_requested.emit())
	settings.shadows_toggled.connect(func(enabled: bool) -> void:
		if sun != null:
			sun.shadow_enabled = enabled
	)
	settings.fps_toggled.connect(func(enabled: bool) -> void: hud.set_fps_visible(enabled))
	settings.sfx_toggled.connect(func(enabled: bool) -> void: Sfx.set_enabled(enabled))
	settings.ambient_toggled.connect(func(enabled: bool) -> void: Ambient.set_enabled(enabled))
	settings.backup_pressed.connect(_on_backup_pressed)
	settings.cloud_backup_pressed.connect(_on_cloud_backup_pressed)
	settings.benchmark_pressed.connect(_on_benchmark_pressed)
	Benchmark.finished.connect(_on_benchmark_finished)

## Ayarlar panelindeki grafik kalitesi düğmesinin metnini günceller.
func set_quality_label(text: String) -> void:
	if settings != null:
		settings.set_quality_label(text)

func _on_quality_pressed() -> void:
	Quality.cycle()
	Events.toast.emit(Loc.tf("toast_quality", {"name": Quality.label()}))

func show_toast(message: String) -> void:
	if toast_box == null or message.is_empty():
		return
	var panel := UITheme.make_panel(UITheme.BG_SOFT, 12)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var label := UITheme.make_label(message, 18, UITheme.TEXT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	toast_box.add_child(panel)
	var tween := create_tween()
	tween.tween_interval(2.4)
	tween.tween_property(panel, "modulate:a", 0.0, 0.5)
	tween.tween_callback(panel.queue_free)

func is_blocking() -> bool:
	return management != null or shop.is_open() or salon.is_open() or businesses.is_open() \
		or vehicles_panel.is_open() or construction.is_open() or real_estate.is_open() \
		or quest_panel.is_open() or settings.is_open()

func any_panel_open() -> bool:
	return is_blocking()

func close_all_panels() -> void:
	close_management()
	shop.close()
	salon.close()
	businesses.close()
	vehicles_panel.close()
	construction.close()
	real_estate.close()
	quest_panel.close()
	settings.close()

## Aşama 9: yönetim panelini 3B dünyanın üstünde kaplama olarak açar.
func open_management(tab: String = "uyeler") -> void:
	close_all_panels()
	if hud != null:
		hud.visible = false
	if joystick != null:
		joystick.visible = false
	var scene: PackedScene = load("res://scenes/management.tscn")
	management = scene.instantiate()
	management.set("overlay_mode", true)
	management.set("start_tab", tab)
	management.connect("closed", func() -> void:
		management = null
		_restore_game_hud()
		if SaveManager.autosave_enabled:
			SaveManager.save_game(false))
	_root.add_child(management)

func close_management() -> void:
	if management != null:
		var node := management
		management = null
		node.queue_free()
	_restore_game_hud()

func _restore_game_hud() -> void:
	if hud != null:
		hud.visible = true
	if joystick != null:
		joystick.visible = true

func _process(_delta: float) -> void:
	if hud != null:
		hud.player = player

func show_action(text: String) -> void:
	hud.show_action(text)

func hide_action() -> void:
	hud.hide_action()

func action_visible() -> bool:
	return hud.action_button.visible

func set_placement_valid(valid: bool) -> void:
	placement_bar.set_valid(valid)

func toast_count() -> int:
	return toast_box.get_child_count() if toast_box != null else 0

func _on_backup_pressed() -> void:
	var path := Backup.save_local()
	if path.is_empty():
		Events.toast.emit(Loc.t("toast_backup_failed"))
	else:
		Events.toast.emit(Loc.tf("toast_backup_saved", {"name": path.get_file()}))

func _on_cloud_backup_pressed() -> void:
	if not Backup.cloud_enabled():
		Events.toast.emit(Loc.t("toast_cloud_off"))
		return
	var result: Dictionary = await Backup.upload()
	if bool(result.get("ok", false)):
		Events.toast.emit(Loc.t("toast_cloud_ok"))
	else:
		Events.toast.emit(Loc.tf("toast_cloud_fail", {"name": String(result.get("error", ""))}))

func _on_benchmark_pressed() -> void:
	if Benchmark.running:
		return
	Benchmark.start(6.0)
	Events.toast.emit(Loc.t("toast_benchmark_running"))

func _on_benchmark_finished(result: Dictionary) -> void:
	Events.toast.emit(Loc.tf("toast_benchmark_done", {"fps": str(result.get("avg_fps", 0.0)), "ms": str(result.get("p95_ms", 0.0))}))
