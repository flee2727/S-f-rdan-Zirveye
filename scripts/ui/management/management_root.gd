extends Control
## Yönetim modu kökü (Aşama 8). Panel tabanlı işletme simülasyonu: üyeler, ekipman,
## piyasa, personel, işletmeler ve finans. 3B diorama yalnızca salonu gösterir; insan yoktur.

const PANEL_SCRIPTS := {
	"uyeler": preload("res://scripts/ui/management/mg_members.gd"),
	"ekipman": preload("res://scripts/ui/management/mg_gym.gd"),
	"piyasa": preload("res://scripts/ui/management/mg_market.gd"),
	"personel": preload("res://scripts/ui/management/mg_staff.gd"),
	"isletmeler": preload("res://scripts/ui/management/mg_business.gd"),
	"arac": preload("res://scripts/ui/management/mg_vehicles.gd"),
	"insaat": preload("res://scripts/ui/management/mg_construction.gd"),
	"kampanya": preload("res://scripts/ui/management/mg_campaigns.gd"),
	"finans": preload("res://scripts/ui/management/mg_finance.gd"),
	"gorevler": preload("res://scripts/ui/management/mg_quests.gd"),
}

const TAB_LABELS := [
	{"id": "uyeler", "label": "Üyeler"},
	{"id": "ekipman", "label": "Ekipman"},
	{"id": "piyasa", "label": "Piyasa"},
	{"id": "personel", "label": "Personel"},
	{"id": "isletmeler", "label": "İşletme"},
	{"id": "arac", "label": "Araç"},
	{"id": "insaat", "label": "İnşaat"},
	{"id": "kampanya", "label": "Kampanya"},
	{"id": "finans", "label": "Finans"},
	{"id": "gorevler", "label": "Görev"},
]

var _diorama_script := preload("res://scripts/gameplay/gym_diorama.gd")

## Aşama 9: yürünebilir şehirde panel kaplaması olarak açılır.
signal closed
var overlay_mode := false
var start_tab := "uyeler"

var _panel_host: VBoxContainer
var _panel: VBoxContainer
var _current_tab := "uyeler"
var _tab_buttons: Dictionary = {}
var _day_label: Label
var _money_label: Label
var _member_label: Label
var _rep_label: Label
var _city_label: Label
var _rank_label: Label
var _name_label: Label
var _time_bar: ProgressBar
var _log: RichTextLabel
var _toast: Label
var _speed_buttons: Array = []
var _diorama: Node3D
var _menu: Control
var _clock := 0.0

func _ready() -> void:
	if not overlay_mode:
		Sim.start()
		Quests.set_chain("management")
		Gym.starter_set()
	if Members.prospects.is_empty():
		Members.generate_prospects()
	_build()
	_connect_signals()
	_current_tab = start_tab
	_refresh_all()
	Events.management_started.emit()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.08, 0.94) if overlay_mode else Color(0.05, 0.06, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 12.0
	root.offset_top = 10.0
	root.offset_right = -12.0
	root.offset_bottom = -10.0
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	root.add_child(_build_top_bar())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)

	if not overlay_mode:
		body.add_child(_build_diorama())
	body.add_child(_build_right_side())
	root.add_child(_build_bottom_bar())

func _build_top_bar() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG, 16, 1))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	box.add_child(top)

	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 0)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_child(UITheme.make_label("SIFIRDAN ZİRVEYE", 22, UITheme.ACCENT))
	title_box.add_child(UITheme.make_label("Salon Yönetimi", 14, UITheme.TEXT_DIM))
	top.add_child(title_box)

	_day_label = _stat(top, "Gün", "1 · 08:00")
	_money_label = _stat(top, "Kasa", "0 ₺")
	_member_label = _stat(top, "Üye", "0 / 0")
	_rep_label = _stat(top, "İtibar", "0")
	_city_label = _stat(top, "Şehir", "-")
	_rank_label = _stat(top, "Unvan", "-")
	_name_label = _stat(top, "Salon", "-")

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	box.add_child(actions)

	var action_spacer := Control.new()
	action_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(action_spacer)

	for spec in [
		{"text": "II", "speed": 0.0},
		{"text": "1×", "speed": 1.0},
		{"text": "2×", "speed": 2.0},
		{"text": "4×", "speed": 4.0},
	]:
		var button := UITheme.make_button(String(spec["text"]), 15)
		button.custom_minimum_size = Vector2(46.0, 44.0)
		button.pressed.connect(_set_speed.bind(float(spec["speed"])))
		actions.add_child(button)
		_speed_buttons.append(button)

	var end_day := UITheme.make_button("Günü Bitir", 16, true, 112.0)
	end_day.custom_minimum_size = Vector2(112.0, 44.0)
	end_day.pressed.connect(_end_day)
	actions.add_child(end_day)
	if overlay_mode:
		var panel_button := UITheme.make_button("Panele Dön", 15)
		panel_button.custom_minimum_size = Vector2(112.0, 44.0)
		panel_button.pressed.connect(_go_management)
		actions.add_child(panel_button)
		var close_button := UITheme.make_button("Kapat", 15)
		close_button.custom_minimum_size = Vector2(88.0, 44.0)
		close_button.pressed.connect(close)
		actions.add_child(close_button)

	_time_bar = ProgressBar.new()
	_time_bar.custom_minimum_size = Vector2(0.0, 6.0)
	_time_bar.max_value = 1.0
	_time_bar.show_percentage = false
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(1.0, 1.0, 1.0, 0.08)
	var fill := StyleBoxFlat.new()
	fill.bg_color = UITheme.ACCENT
	_time_bar.add_theme_stylebox_override("background", bg_style)
	_time_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(_time_bar)
	return panel

func _stat(parent: Container, label: String, value: String) -> Label:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.custom_minimum_size = Vector2(84.0, 0.0)
	box.add_child(UITheme.make_label(label, 12, UITheme.TEXT_DIM))
	var value_label := UITheme.make_label(value, 18, UITheme.TEXT)
	box.add_child(value_label)
	parent.add_child(box)
	return value_label

func _build_diorama() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_SOFT, 16, 1))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.15

	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 6)
	panel.add_child(holder)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	var title := UITheme.make_label("SALON", 15, UITheme.TEXT_DIM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	holder.add_child(header)

	var container := SubViewportContainer.new()
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container.stretch = true
	holder.add_child(container)

	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_2X
	container.add_child(viewport)

	var world := Node3D.new()
	world.name = "Dunya"
	viewport.add_child(world)

	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.1, 0.12, 0.16)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.6, 0.7)
	environment.ambient_light_energy = 0.7
	env.environment = environment
	world.add_child(env)

	_diorama = _diorama_script.new()
	_diorama.name = "Diorama"
	world.add_child(_diorama)
	return panel

func _build_right_side() -> Control:
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(500.0, 0.0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_stretch_ratio = 1.0
	side.add_theme_constant_override("separation", 8)

	var tabs := GridContainer.new()
	tabs.columns = 5
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	side.add_child(tabs)
	for spec in TAB_LABELS:
		var button := UITheme.make_button(String(spec["label"]), 14)
		button.custom_minimum_size = Vector2(0.0, 44.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select_tab.bind(String(spec["id"])))
		tabs.add_child(button)
		_tab_buttons[String(spec["id"])] = button

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)

	_panel_host = VBoxContainer.new()
	_panel_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_panel_host)
	return side

func _build_bottom_bar() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG, 14, 1))
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var log_box := VBoxContainer.new()
	log_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_box.add_theme_constant_override("separation", 2)
	box.add_child(log_box)
	log_box.add_child(UITheme.make_label("GÜNLÜK", 12, UITheme.TEXT_DIM))
	_log = RichTextLabel.new()
	_log.bbcode_enabled = false
	_log.fit_content = false
	_log.scroll_active = false
	_log.custom_minimum_size = Vector2(0.0, 44.0)
	_log.add_theme_font_size_override("normal_font_size", 15)
	log_box.add_child(_log)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	box.add_child(buttons)
	var save_button := UITheme.make_button("Kaydet", 15)
	save_button.custom_minimum_size = Vector2(96.0, 46.0)
	save_button.pressed.connect(_save_now)
	buttons.add_child(save_button)
	var menu_button := UITheme.make_button("Menü", 15)
	menu_button.custom_minimum_size = Vector2(96.0, 46.0)
	menu_button.pressed.connect(_toggle_menu)
	buttons.add_child(menu_button)
	var walk_button := UITheme.make_button("Yardım", 15)
	walk_button.custom_minimum_size = Vector2(120.0, 46.0)
	walk_button.pressed.connect(_toggle_help)
	buttons.add_child(walk_button)
	if not overlay_mode:
		var world_button := UITheme.make_button("3B'de Gez", 15)
		world_button.custom_minimum_size = Vector2(120.0, 46.0)
		world_button.pressed.connect(_go_world)
		buttons.add_child(world_button)

	_toast = UITheme.make_label("", 15, UITheme.OK)
	return panel

func _connect_signals() -> void:
	Members.changed.connect(_refresh_all)
	Gym.changed.connect(_refresh_all)
	Market.changed.connect(_refresh_all)
	Sim.day_settled.connect(_on_day_settled)
	Events.toast.connect(_push_log)
	Events.money_changed.connect(_on_money_changed)

func close() -> void:
	closed.emit()
	queue_free()

func _select_tab(id: String) -> void:
	_current_tab = id
	_refresh_panel()
	_refresh_tabs()

func _refresh_tabs() -> void:
	for id in _tab_buttons.keys():
		var button: Button = _tab_buttons[id]
		var active := String(id) == _current_tab
		var color := UITheme.ACCENT if active else UITheme.BG_SOFT
		button.add_theme_stylebox_override("normal", UITheme.button_style(color))
		button.add_theme_stylebox_override("hover", UITheme.button_style(color.lightened(0.1)))
		button.add_theme_stylebox_override("pressed", UITheme.button_style(color.darkened(0.1)))

func _refresh_panel() -> void:
	if _panel != null:
		_panel.queue_free()
		_panel = null
	var script: Script = PANEL_SCRIPTS.get(_current_tab, PANEL_SCRIPTS["uyeler"])
	_panel = script.new()
	_panel_host.add_child(_panel)
	if _panel.has_method("refresh"):
		_panel.call("refresh")

func _refresh_all() -> void:
	_refresh_stats()
	_refresh_panel()
	_refresh_tabs()
	if _diorama != null and _diorama.has_method("refresh"):
		_diorama.call("refresh")

func _refresh_stats() -> void:
	if _day_label == null:
		return
	_day_label.text = "Gün %d" % Clock.day
	_money_label.text = UITheme.money(GameState.money)
	_money_label.add_theme_color_override("font_color", UITheme.OK if GameState.money >= 0 else UITheme.BAD)
	_member_label.text = "%d / %d" % [Members.active_count(), Members.capacity()]
	_rep_label.text = "%d" % int(round(GameState.reputation))
	if _city_label != null:
		_city_label.text = City.city_name()
	if _rank_label != null:
		_rank_label.text = Empire.rank_title()
	if _name_label != null:
		_name_label.text = "%s%s" % [Gym.gym_name, "" if Gym.is_open else " (kapalı)"]

func _on_money_changed(_money: int, _delta: int) -> void:
	_refresh_stats()

func _on_day_settled(entry: Dictionary) -> void:
	_refresh_stats()
	_refresh_panel()
	if _diorama != null and _diorama.has_method("refresh"):
		_diorama.call("refresh")
	var net := int(entry.get("net", 0))
	_push_log("Gün %d kapandı · net %s · üye %d · gelen aday %d" % [
		int(entry.get("day", 0)), UITheme.money(net), int(entry.get("members", 0)), int(entry.get("prospects", 0)),
	])

func _push_log(text: String) -> void:
	if _log == null:
		return
	var lines: Array = Array(_log.text.split("\n", false))
	lines.append(text)
	while lines.size() > 2:
		lines.pop_front()
	_log.text = "\n".join(lines)
	if _toast != null:
		_toast.text = text

func _process(delta: float) -> void:
	_clock += delta
	if _time_bar != null:
		_time_bar.value = Sim.day_progress()
	if _day_label != null and _clock > 0.25:
		_clock = 0.0
		_day_label.text = "Gün %d · %s" % [Clock.day, Clock.time_string()]

func _set_speed(value: float) -> void:
	Sim.set_speed(value)
	for i in range(_speed_buttons.size()):
		var button: Button = _speed_buttons[i]
		var active := absf(value - float([0.0, 1.0, 2.0, 4.0][i])) < 0.01
		var color := UITheme.ACCENT if active else UITheme.BG_SOFT
		button.add_theme_stylebox_override("normal", UITheme.button_style(color))

func _end_day() -> void:
	Sim.end_day()

func _save_now() -> void:
	SaveManager.save_game(true)
	_push_log("Oyun kaydedildi.")

func _toggle_menu() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null
		return
	var overlay := ColorRect.new()
	overlay.color = Color(0.0, 0.0, 0.0, 0.55)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_CARD, 18, 1))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(420.0, 0.0)
	overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(UITheme.make_title("Menü", 24))
	var save_button := UITheme.make_button("Şimdi Kaydet", 18, true)
	save_button.pressed.connect(_save_now)
	box.add_child(save_button)
	var sound_text := "Ses: Açık" if Sfx.enabled else "Ses: Kapalı"
	var sound_button := UITheme.make_button(sound_text, 18)
	sound_button.pressed.connect(func() -> void:
		Sfx.set_enabled(not Sfx.enabled)
		Ambient.set_enabled(Sfx.enabled)
		sound_button.text = "Ses: Açık" if Sfx.enabled else "Ses: Kapalı")
	box.add_child(sound_button)
	var reset_button := UITheme.make_button("Yeni Oyun (sıfırla)", 18)
	reset_button.pressed.connect(_confirm_reset)
	box.add_child(reset_button)
	var close := UITheme.make_button("Kapat", 18)
	close.pressed.connect(func() -> void:
		overlay.queue_free()
		_menu = null)
	box.add_child(close)
	_menu = overlay

func _confirm_reset() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null
	var overlay := ColorRect.new()
	overlay.color = Color(0.0, 0.0, 0.0, 0.7)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_CARD, 18, 1))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(460.0, 0.0)
	overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(UITheme.make_title("Emin misin?", 24))
	box.add_child(UITheme.make_label("Kayıt silinir ve yeni oyun başlar.", 16, UITheme.TEXT_DIM))
	var yes := UITheme.make_button("Evet, sıfırla", 18, true)
	yes.pressed.connect(_hard_reset)
	box.add_child(yes)
	var no := UITheme.make_button("Vazgeç", 18)
	no.pressed.connect(func() -> void: overlay.queue_free())
	box.add_child(no)

func _hard_reset() -> void:
	SaveManager.delete_save()
	City.reset()
	Campaign.reset()
	GameState.reset()
	Gym.reset()
	Members.reset()
	Market.reset()
	Sim.reset()
	Staff.reset()
	Construction.reset()
	RealEstate.reset()
	Clock.reset()
	Quests.set_chain("management")
	Quests.reset()
	get_tree().change_scene_to_file("res://scenes/city_select.tscn")

## Dünya modu: aynı kayıtla yürünebilir şehre geç.
func _go_world() -> void:
	if not SaveManager.save_game(false):
		Events.toast.emit("Kayıt alınamadı, dünya moduna geçilmedi.")
		return
	Sim.stop()
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _go_management() -> void:
	SaveManager.save_game(false)
	get_tree().change_scene_to_file("res://scenes/management.tscn")

func _toggle_help() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null
		return
	var overlay := ColorRect.new()
	overlay.color = Color(0.0, 0.0, 0.0, 0.6)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.BG_CARD, 18, 1))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(560.0, 0.0)
	overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(UITheme.make_title("Nasıl oynanır?", 24))
	var lines := [
		"Şehir: Oyun başında Türkiye haritasından şehir seçilir; kira, talep ve sermaye şehre göre değişir.",
		"Üyeler: Gelen adayları kaydet, aidatı peşin al. Aidat ve reklam dengesini kur.",
		"Ekipman: Piyasadan al, depodan salona kur. Bakım düşerse onar veya sat.",
		"Piyasa: Fiyat düşükken al, yüksekken sat. Endeks %100 taban fiyattır.",
		"Personel: Maaş giderini karşılayabiliyorsan işe al; gelir ve itibar artar.",
		"İşletme: Alan aç, yeni işletmeler (galeri, inşaat, şube, emlak) ile pasif gelir kur.",
		"Kampanya: İndirim, reklam veya ücretsiz deneme ile aday akışını artır; süre bitince etki kalkar.",
		"Finans: Günlük net akışı ve 14 günlük grafiği takip et.",
		"Günü Bitir ile zamanı hızlandır. Oyun her gün sonunda otomatik kaydeder.",
	]
	for line in lines:
		var label := UITheme.make_label(line, 16, UITheme.TEXT)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(label)
	var close := UITheme.make_button("Anladım", 18, true)
	close.pressed.connect(func() -> void:
		overlay.queue_free()
		_menu = null)
	box.add_child(close)
	_menu = overlay
