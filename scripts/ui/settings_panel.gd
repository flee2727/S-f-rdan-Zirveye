class_name SettingsPanel
extends Control
## Ayarlar: kayıt, gölge/FPS seçenekleri, yardım metni ve ilerlemeyi sıfırlama.

signal save_pressed
signal reset_pressed
signal shadows_toggled(enabled: bool)
signal quality_pressed
signal music_toggled(enabled: bool)
signal sfx_toggled(enabled: bool)
signal ambient_toggled(enabled: bool)
signal backup_pressed
signal cloud_backup_pressed
signal benchmark_pressed
signal fps_toggled(enabled: bool)

var confirm_row: HBoxContainer
var reset_button: Button
var quality_button: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()

## Kalite düğmesinin metnini (Düşük/Orta/Yüksek) günceller.
func set_quality_label(text: String) -> void:
	if quality_button != null:
		quality_button.text = text

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := UITheme.make_panel(UITheme.BG, 18)
	panel.custom_minimum_size = Vector2(760.0, 0.0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	center.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760.0, 662.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UITheme.margin(panel, 14).add_child(scroll)
	var box := UITheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(UITheme.make_title(Loc.t("settings_title"), 30))
	header.add_child(UITheme.spacer())
	var close_button := UITheme.make_button(Loc.t("btn_close"), 18, false, 110.0)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	var shadows := CheckButton.new()
	shadows.text = Loc.t("settings_shadows")
	shadows.button_pressed = true
	shadows.add_theme_font_size_override("font_size", 19)
	shadows.toggled.connect(func(v: bool) -> void: shadows_toggled.emit(v))
	box.add_child(shadows)

	var fps := CheckButton.new()
	fps.text = Loc.t("settings_fps")
	fps.button_pressed = false
	fps.add_theme_font_size_override("font_size", 19)
	fps.toggled.connect(func(v: bool) -> void: fps_toggled.emit(v))
	box.add_child(fps)

	var music := CheckButton.new()
	music.text = Loc.t("settings_music")
	music.button_pressed = Music.enabled
	music.add_theme_font_size_override("font_size", 19)
	music.toggled.connect(func(v: bool) -> void: music_toggled.emit(v))
	box.add_child(music)

	var sfx := CheckButton.new()
	sfx.text = Loc.t("settings_sfx")
	sfx.button_pressed = Sfx.enabled
	sfx.add_theme_font_size_override("font_size", 19)
	sfx.toggled.connect(func(v: bool) -> void: sfx_toggled.emit(v))
	box.add_child(sfx)

	var ambient := CheckButton.new()
	ambient.text = Loc.t("settings_ambient")
	ambient.button_pressed = Ambient.enabled
	ambient.add_theme_font_size_override("font_size", 19)
	ambient.toggled.connect(func(v: bool) -> void: ambient_toggled.emit(v))
	box.add_child(ambient)

	var bench_button := UITheme.make_button(Loc.t("settings_benchmark"), 17, false, 240.0)
	bench_button.pressed.connect(func() -> void: benchmark_pressed.emit())
	box.add_child(bench_button)

	var quality_row := HBoxContainer.new()
	quality_row.add_theme_constant_override("separation", 12)
	box.add_child(quality_row)
	quality_row.add_child(UITheme.make_label(Loc.t("settings_quality"), 19, UITheme.TEXT))
	quality_button = UITheme.make_button(Quality.label(), 18, false, 200.0)
	quality_button.pressed.connect(func() -> void: quality_pressed.emit())
	quality_row.add_child(quality_button)
	box.add_child(UITheme.make_label(Loc.t("settings_language"), 17, UITheme.TEXT_DIM))

	var help_title := UITheme.make_label(Loc.t("help_title"), 22, UITheme.TEXT)
	box.add_child(help_title)
	var help := UITheme.make_label(Loc.t("help_body"), 15, UITheme.TEXT_DIM)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(help)

	box.add_child(UITheme.spacer())

	var backup_row := HBoxContainer.new()
	backup_row.add_theme_constant_override("separation", 10)
	box.add_child(backup_row)
	var backup_button := UITheme.make_button(Loc.t("settings_backup"), 17, false, 200.0)
	backup_button.pressed.connect(func() -> void: backup_pressed.emit())
	backup_row.add_child(backup_button)
	var cloud_button := UITheme.make_button(Loc.t("settings_cloud"), 17, false, 200.0)
	cloud_button.disabled = not Backup.cloud_enabled()
	cloud_button.pressed.connect(func() -> void: cloud_backup_pressed.emit())
	backup_row.add_child(cloud_button)

	var save_button := UITheme.make_button(Loc.t("btn_save"), 19, true, 220.0)
	save_button.pressed.connect(func() -> void: save_pressed.emit())
	box.add_child(save_button)

	reset_button = UITheme.make_button(Loc.t("btn_reset"), 18, false, 220.0)
	reset_button.pressed.connect(_ask_reset)
	box.add_child(reset_button)

	confirm_row = HBoxContainer.new()
	confirm_row.add_theme_constant_override("separation", 10)
	confirm_row.visible = false
	box.add_child(confirm_row)
	confirm_row.add_child(UITheme.make_label(Loc.t("settings_reset_confirm"), 16, UITheme.BAD))
	confirm_row.add_child(UITheme.spacer())
	var yes := UITheme.make_button(Loc.t("settings_reset_yes"), 17, true, 150.0)
	yes.pressed.connect(func() -> void:
		confirm_row.visible = false
		reset_pressed.emit()
	)
	confirm_row.add_child(yes)
	var no := UITheme.make_button(Loc.t("settings_reset_no"), 17, false, 120.0)
	no.pressed.connect(func() -> void: confirm_row.visible = false)
	confirm_row.add_child(no)

func _ask_reset() -> void:
	confirm_row.visible = not confirm_row.visible

func open() -> void:
	confirm_row.visible = false
	visible = true

func close() -> void:
	visible = false

func is_open() -> bool:
	return visible
