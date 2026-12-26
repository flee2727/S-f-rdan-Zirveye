extends Control
## Sıfırdan Zirveye 2.0 — Dikey (Portrait) 2D Mobil Ticaret ve İşletme Simülasyonu kabuğu.
## Antrasit, beyaz ve zümrüt yeşili fintech arayüzü; koyu/açık tema destekli.
## Tüm veri ve işlemler mevcut autoload motorlarına (GameState, Ledger, Gym, Members,
## VehicleTrade, Contractor, RealEstate, Empire, Sim, City, SaveManager) doğrudan bağlıdır.

const TABS := [
	{"id": "home", "label": "Ana Sayfa", "icon": "⌂"},
	{"id": "gym", "label": "Salon", "icon": "⛨"},
	{"id": "gallery", "label": "Galeri", "icon": "◈"},
	{"id": "build", "label": "İnşaat", "icon": "▤"},
	{"id": "holding", "label": "Holding", "icon": "◆"},
]

const CITY_ORDER := ["istanbul", "bursa", "izmir", "ankara", "konya", "antalya", "adana", "gaziantep", "samsun", "trabzon"]

var active_tab := "home"
var player_name := "Patron"
var company_name := "Zirve Holding"
var _selected_city := "istanbul"
var _gallery_mode := "ilan" # ilan | garaj
var _gallery_filter := "Tümü"
var _gallery_sort := "firsat" # firsat | fiyat_artan | fiyat_azalan
var _favorites: Dictionary = {}

var _bg: ColorRect
var _content: VBoxContainer
var _scroll: ScrollContainer
var _header_title: Label
var _header_sub: Label
var _theme_btn: Button
var _nav_buttons: Dictionary = {}
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer := 0.0
var _onboarding_root: Control
var _main_shell: Control

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Events.money_changed.connect(func(_m: int, _d: int) -> void: _refresh_header_if_home())
	Events.day_changed.connect(func(_d: int) -> void: _refresh_all())
	Events.toast.connect(_show_toast)
	Sim.day_settled.connect(func(_s: Dictionary) -> void: _refresh_all())
	Gym.changed.connect(func() -> void: if active_tab == "gym" or active_tab == "home": _render_tab())
	Contractor.changed.connect(func() -> void: if active_tab == "build" or active_tab == "home": _render_tab())
	Economy.changed.connect(func() -> void: if active_tab == "home" or active_tab == "holding": _render_tab())

	if City.is_selected():
		_selected_city = City.selected
		Sim.start()
		_build_shell()
		_render_tab()
	else:
		_build_onboarding()

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false

func _clear_root() -> void:
	for child in get_children():
		child.queue_free()
	_nav_buttons.clear()
	_toast_panel = null
	_toast_label = null

func _show_toast(message: String) -> void:
	if _toast_panel == null or _toast_label == null:
		return
	_toast_label.text = message
	_toast_panel.visible = true
	_toast_timer = 3.2

func _refresh_header_if_home() -> void:
	if _header_title == null:
		return
	_header_title.text = company_name
	_header_sub.text = "Gün %d • %s" % [Clock.day, City.city_name()]
	if active_tab == "home":
		_render_tab()

func _refresh_all() -> void:
	if _header_title == null:
		return
	_header_title.text = company_name
	_header_sub.text = "Gün %d • %s" % [Clock.day, City.city_name()]
	_render_tab()

func _on_toggle_theme() -> void:
	UITheme.toggle_theme()
	if City.is_selected():
		_build_shell()
		_render_tab()
	else:
		_build_onboarding()

func _on_advance_day() -> void:
	Sim.end_day()
	_show_toast("Gün %d tamamlandı • Net: %s" % [Clock.day, UITheme.signed_tl(Sim.last_net())])

func _switch_tab(tab_id: String) -> void:
	if active_tab == tab_id:
		return
	active_tab = tab_id
	_update_nav_styles()
	_render_tab()
	if _scroll != null:
		_scroll.scroll_vertical = 0

## --- Başlangıç (Onboarding) ---

func _build_onboarding() -> void:
	_clear_root()
	_bg = ColorRect.new()
	_bg.color = UITheme.bg()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 20.0
	root.offset_top = 24.0
	root.offset_right = -20.0
	root.offset_bottom = -20.0
	root.add_theme_constant_override("separation", 14)
	add_child(root)
	_onboarding_root = root

	# Üst başlık ve tema düğmesi
	var top := UITheme.hbox(10)
	var title_box := UITheme.vbox(2)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_child(UITheme.make_label("SIFIRDAN ZİRVEYE 2.0", 13, UITheme.ACCENT))
	title_box.add_child(UITheme.make_title("Şirketini Kur", 28))
	top.add_child(title_box)

	var tbtn := UITheme.make_button("☀" if UITheme.is_dark else "☾", 18, false, 48.0)
	tbtn.custom_minimum_size = Vector2(48.0, 44.0)
	tbtn.pressed.connect(_on_toggle_theme)
	top.add_child(tbtn)
	root.add_child(top)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var body := UITheme.vbox(14)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)

	# İsim / Şirket kartı
	var id_card := UITheme.make_card(18, 18.0, 16.0)
	body.add_child(id_card)
	var id_box := UITheme.vbox(10)
	id_card.add_child(id_box)
	id_box.add_child(UITheme.make_label("Yönetici ve Şirket Bilgileri", 18, UITheme.text_color()))

	var name_input := LineEdit.new()
	name_input.placeholder_text = "Oyuncu adı"
	name_input.text = player_name
	name_input.custom_minimum_size = Vector2(0.0, 46.0)
	name_input.text_changed.connect(func(v: String) -> void: player_name = v.strip_edges() if not v.strip_edges().is_empty() else "Patron")
	id_box.add_child(name_input)

	var comp_input := LineEdit.new()
	comp_input.placeholder_text = "Şirket / Holding adı"
	comp_input.text = company_name
	comp_input.custom_minimum_size = Vector2(0.0, 46.0)
	comp_input.text_changed.connect(func(v: String) -> void: company_name = v.strip_edges() if not v.strip_edges().is_empty() else "Zirve Holding")
	id_box.add_child(comp_input)

	# Şehir seçimi + vektör Türkiye haritası
	body.add_child(UITheme.make_label("Başlangıç Şehrini Seç", 18, UITheme.text_color()))
	var map_card := UITheme.make_card(18, 10.0, 10.0)
	body.add_child(map_card)
	var tmap := TurkeyMap2D.new()
	tmap.set_selected(_selected_city)
	tmap.city_picked.connect(func(cid: String) -> void:
		_selected_city = cid
		_build_onboarding()
	)
	map_card.add_child(tmap)

	var city_grid := GridContainer.new()
	city_grid.columns = 2
	city_grid.add_theme_constant_override("h_separation", 8)
	city_grid.add_theme_constant_override("v_separation", 8)
	body.add_child(city_grid)

	for cid in CITY_ORDER:
		var cdata := Balance.city_data(String(cid))
		var is_sel := (_selected_city == String(cid))
		var btn := UITheme.make_button(String(cdata.get("name", cid)), 16, is_sel)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 46.0)
		btn.pressed.connect(func() -> void:
			_selected_city = String(cid)
			_build_onboarding()
		)
		city_grid.add_child(btn)

	# Seçili şehir karşılaştırma kartı
	var sel_data := Balance.city_data(_selected_city)
	var city_card := UITheme.make_card(18, 18.0, 16.0)
	body.add_child(city_card)
	var cbox := UITheme.vbox(8)
	city_card.add_child(cbox)
	var head := UITheme.hbox(8)
	var cname := UITheme.make_label(String(sel_data.get("name", _selected_city)), 22, UITheme.text_color())
	cname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(cname)
	head.add_child(UITheme.make_pill("Sermaye: " + UITheme.tl(int(sel_data.get("start_money", Balance.START_MONEY))), UITheme.emerald_soft(), UITheme.ACCENT, 13))
	cbox.add_child(head)

	_add_city_metric(cbox, "Kira Çarpanı", float(sel_data.get("rent_mult", 1.0)), UITheme.WARN)
	_add_city_metric(cbox, "Personel Maaşı", float(sel_data.get("wage_mult", 1.0)), UITheme.INFO)
	_add_city_metric(cbox, "Müşteri Talebi", float(sel_data.get("demand_mult", 1.0)), UITheme.ACCENT)

	var start_btn := UITheme.make_button("%s ile Başla →" % String(sel_data.get("name", _selected_city)), 19, true)
	start_btn.custom_minimum_size = Vector2(0.0, 56.0)
	start_btn.pressed.connect(func() -> void:
		City.select(_selected_city)
		GameState.reset()
		Gym.reset()
		Members.reset()
		Market.reset()
		VehicleTrade.reset()
		Contractor.reset()
		Ledger.reset()
		Sim.reset()
		Empire.reset()
		Economy.reset()
		Gym.rename_gym(company_name + " Spor")
		Sim.start()
		_build_shell()
		_render_tab()
	)
	root.add_child(start_btn)

	if SaveManager.has_save():
		var cont_btn := UITheme.make_button("Kayıtlı Oyuna Devam Et", 16, false)
		cont_btn.pressed.connect(func() -> void:
			if SaveManager.load_game():
				Sim.start()
				_build_shell()
				_render_tab()
		)
		root.add_child(cont_btn)

func _add_city_metric(parent: Container, label_text: String, mult: float, col: Color) -> void:
	var line := UITheme.hbox(8)
	var left := UITheme.make_label(label_text, 14, UITheme.text_dim())
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(left)
	line.add_child(UITheme.make_label("x%.2f" % mult, 14, col))
	parent.add_child(line)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0.0, 8.0)
	bar.max_value = 100.0
	bar.value = clampf(mult * 60.0, 15.0, 100.0)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UITheme.button_style(UITheme.surface(), 6))
	bar.add_theme_stylebox_override("fill", UITheme.button_style(col, 6))
	parent.add_child(bar)

## --- Ana Uygulama Kabuğu ---

func _build_shell() -> void:
	_clear_root()
	_bg = ColorRect.new()
	_bg.color = UITheme.bg()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	_main_shell = root

	# Üst Çubuk
	var header_panel := PanelContainer.new()
	var hp_style := UITheme.panel(UITheme.surface(), 0, 0)
	hp_style.content_margin_left = 18.0
	hp_style.content_margin_right = 18.0
	hp_style.content_margin_top = 14.0
	hp_style.content_margin_bottom = 12.0
	header_panel.add_theme_stylebox_override("panel", hp_style)
	root.add_child(header_panel)

	var header := UITheme.hbox(10)
	header_panel.add_child(header)
	var h_left := UITheme.vbox(2)
	h_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_title = UITheme.make_title(company_name, 22)
	_header_sub = UITheme.make_label("Gün %d • %s" % [Clock.day, City.city_name()], 13, UITheme.text_dim())
	h_left.add_child(_header_title)
	h_left.add_child(_header_sub)
	header.add_child(h_left)

	_theme_btn = UITheme.make_button("☀" if UITheme.is_dark else "☾", 16, false, 44.0)
	_theme_btn.custom_minimum_size = Vector2(44.0, 42.0)
	_theme_btn.pressed.connect(_on_toggle_theme)
	header.add_child(_theme_btn)

	# Kaydırılabilir İçerik
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)

	var content_margin := MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 16)
	content_margin.add_theme_constant_override("margin_right", 16)
	content_margin.add_theme_constant_override("margin_top", 14)
	content_margin.add_theme_constant_override("margin_bottom", 18)
	_scroll.add_child(content_margin)

	_content = UITheme.vbox(14)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_child(_content)

	# Günü İlerlet sabit alt aksiyonu
	var cta_wrap := MarginContainer.new()
	cta_wrap.add_theme_constant_override("margin_left", 16)
	cta_wrap.add_theme_constant_override("margin_right", 16)
	cta_wrap.add_theme_constant_override("margin_top", 6)
	cta_wrap.add_theme_constant_override("margin_bottom", 8)
	root.add_child(cta_wrap)

	var day_btn := UITheme.make_button("Günü İlerlet →", 17, true)
	day_btn.custom_minimum_size = Vector2(0.0, 48.0)
	day_btn.pressed.connect(_on_advance_day)
	cta_wrap.add_child(day_btn)

	# Alt Sekme Çubuğu
	var nav_panel := PanelContainer.new()
	var np_style := UITheme.panel(UITheme.surface(), 0, 0)
	np_style.border_width_top = 1
	np_style.border_color = UITheme.border_color()
	np_style.content_margin_left = 8.0
	np_style.content_margin_right = 8.0
	np_style.content_margin_top = 8.0
	np_style.content_margin_bottom = 10.0
	nav_panel.add_theme_stylebox_override("panel", np_style)
	root.add_child(nav_panel)

	var nav := UITheme.hbox(4)
	nav_panel.add_child(nav)
	for tab in TABS:
		var tid := String(tab["id"])
		var btn := Button.new()
		btn.text = "%s\n%s" % [String(tab["icon"]), String(tab["label"])]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 54.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(_switch_tab.bind(tid))
		nav.add_child(btn)
		_nav_buttons[tid] = btn
	_update_nav_styles()

	# Toast bildirimi
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override("panel", UITheme.panel(UITheme.DARK_CARD_ALT, 14, 1, UITheme.ACCENT))
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_panel.offset_left = 20.0
	_toast_panel.offset_right = -20.0
	_toast_panel.offset_top = 74.0
	_toast_panel.offset_bottom = 122.0
	_toast_label = UITheme.make_label("", 14, Color("#FFFFFF"))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_toast_label)
	add_child(_toast_panel)

func _update_nav_styles() -> void:
	for tid in _nav_buttons.keys():
		var btn: Button = _nav_buttons[tid]
		var active := (String(tid) == active_tab)
		var bg_col := UITheme.emerald_soft() if active else Color(0, 0, 0, 0)
		btn.add_theme_stylebox_override("normal", UITheme.button_style(bg_col, 12))
		btn.add_theme_stylebox_override("hover", UITheme.button_style(UITheme.emerald_soft(), 12))
		btn.add_theme_stylebox_override("pressed", UITheme.button_style(UITheme.emerald_soft(), 12))
		btn.add_theme_color_override("font_color", UITheme.ACCENT if active else UITheme.text_dim())

func _clear_content() -> void:
	for c in _content.get_children():
		c.queue_free()

func _render_tab() -> void:
	if _content == null:
		return
	_clear_content()
	match active_tab:
		"home":
			_render_home()
		"gym":
			_render_gym()
		"gallery":
			_render_gallery()
		"build":
			_render_build()
		"holding":
			_render_holding()

## --- 1. Ana Sayfa (Dashboard) ---

func _render_home() -> void:
	var nw := Empire.net_worth()
	var last_net := Sim.last_net()
	var income := Members.projected_daily_income() + Business.daily_income() + Contractor.daily_rent_income()
	var cost := Members.projected_daily_cost() + Members.daily_rent()

	# Hero Kart: Şirket Değeri + Nakit
	var hero := UITheme.make_card(20, 20.0, 18.0)
	_content.add_child(hero)
	var hbox := UITheme.vbox(8)
	hero.add_child(hbox)
	var h_top := UITheme.hbox(8)
	var lbl := UITheme.make_label("Toplam Şirket Değeri", 14, UITheme.text_dim())
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_top.add_child(lbl)
	h_top.add_child(UITheme.make_pill(Empire.rank_title(), UITheme.emerald_soft(), UITheme.ACCENT, 12))
	hbox.add_child(h_top)

	hbox.add_child(UITheme.make_title(UITheme.tl(nw), 34))

	var cash_row := UITheme.hbox(8)
	cash_row.add_child(UITheme.make_label("Nakit: " + UITheme.tl(GameState.money), 15, UITheme.text_color()))
	cash_row.add_child(UITheme.spacer())
	var net_pill_col := UITheme.emerald_soft() if last_net >= 0 else UITheme.bad_soft()
	var net_fg := UITheme.ACCENT if last_net >= 0 else UITheme.BAD
	cash_row.add_child(UITheme.make_pill("Son Gün: " + UITheme.signed_tl(last_net), net_pill_col, net_fg, 12))
	hbox.add_child(cash_row)

	# Günlük Gelir / Gider
	var kpi_row := UITheme.hbox(10)
	_content.add_child(kpi_row)
	kpi_row.add_child(_kpi_card("Tahmini Gelir", UITheme.tl(income), UITheme.ACCENT))
	kpi_row.add_child(_kpi_card("Sabit Gider", UITheme.tl(cost), UITheme.BAD))

	# 7 Günlük Net Kâr Grafiği
	var chart_card := UITheme.make_card(18, 16.0, 14.0)
	_content.add_child(chart_card)
	var chart_box := UITheme.vbox(6)
	chart_card.add_child(chart_box)
	chart_box.add_child(UITheme.make_label("Net Kâr (Son 7 Gün)", 16, UITheme.text_color()))
	var chart := ProfitChart.new()
	var vals: Array = []
	var lbls: Array = []
	var start_i := maxi(0, Sim.ledger.size() - 7)
	for i in range(start_i, Sim.ledger.size()):
		vals.append(float(Sim.ledger[i].get("net", 0)))
		lbls.append("G%d" % int(Sim.ledger[i].get("day", i + 1)))
	chart.set_series(vals, lbls)
	chart_box.add_child(chart)

	# Aktif Sektörler
	_content.add_child(UITheme.make_label("Aktif Sektörler", 16, UITheme.text_color()))
	var sec_row := UITheme.hbox(8)
	_content.add_child(sec_row)
	sec_row.add_child(_sector_chip("Spor Salonu", "%d Üye" % Members.active_count(), "gym"))
	sec_row.add_child(_sector_chip("Oto Galeri", "Açık" if VehicleTrade.is_unlocked() else "Kilitli", "gallery"))
	sec_row.add_child(_sector_chip("Müteahhitlik", "%d Proje" % Contractor.projects.size() if Contractor.is_unlocked() else "Kilitli", "build"))

	# Makro Ekonomi (Enflasyon, Mevsim, Vergi)
	var econ_card := UITheme.make_card(18, 16.0, 14.0)
	_content.add_child(econ_card)
	var econ_box := UITheme.vbox(8)
	econ_card.add_child(econ_box)
	var econ_head := UITheme.hbox(8)
	var et := UITheme.make_label("Ekonomi & Haberler", 16, UITheme.text_color())
	et.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	econ_head.add_child(et)
	econ_head.add_child(UITheme.make_pill(Economy.season_name(), UITheme.emerald_soft(), UITheme.ACCENT, 12))
	econ_box.add_child(econ_head)

	var macro_row := UITheme.hbox(8)
	macro_row.add_child(UITheme.make_pill("Enflasyon: %%%.1f" % (Economy.inflation_rate * 100.0), UITheme.surface(), UITheme.WARN, 12))
	macro_row.add_child(UITheme.make_pill("Birikmiş Vergi: %s" % UITheme.tl(Economy.pending_tax), UITheme.bad_soft() if Economy.pending_tax > 0 else UITheme.surface(), UITheme.BAD if Economy.pending_tax > 0 else UITheme.text_dim(), 12))
	econ_box.add_child(macro_row)

	for item_var in Economy.latest_news(2):
		var item: Dictionary = item_var
		var nbox := UITheme.vbox(2)
		nbox.add_child(UITheme.make_label("• " + String(item.get("title", "")), 14, UITheme.text_color()))
		var imp := UITheme.make_label(String(item.get("impact", "")), 13, UITheme.text_dim())
		imp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nbox.add_child(imp)
		econ_box.add_child(nbox)

	# Son Hareketler (Ledger)
	var rec_card := UITheme.make_card(18, 16.0, 14.0)
	_content.add_child(rec_card)
	var rec_box := UITheme.vbox(8)
	rec_card.add_child(rec_box)
	rec_box.add_child(UITheme.make_label("Son İşlemler", 16, UITheme.text_color()))
	var recent: Array = Ledger.recent(5)
	if recent.is_empty():
		rec_box.add_child(UITheme.make_label("Henüz işlem kaydı yok.", 14, UITheme.text_dim()))
	else:
		for entry in recent:
			var amt := int(entry.get("amount", 0))
			var line := UITheme.hbox(8)
			var ltext := String(entry.get("label", Ledger.category_label(String(entry.get("category", "genel")))))
			var l := UITheme.make_label(ltext, 14, UITheme.text_color())
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(l)
			line.add_child(UITheme.make_label(UITheme.signed_tl(amt), 14, UITheme.ACCENT if amt >= 0 else UITheme.BAD))
			rec_box.add_child(line)

func _kpi_card(title: String, val: String, col: Color) -> PanelContainer:
	var c := UITheme.make_card(16, 14.0, 14.0)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := UITheme.vbox(4)
	c.add_child(box)
	box.add_child(UITheme.make_label(title, 13, UITheme.text_dim()))
	box.add_child(UITheme.make_label(val, 21, col))
	return c

func _sector_chip(title: String, sub: String, target_tab: String) -> Button:
	var b := UITheme.make_button("%s\n%s" % [title, sub], 13, false)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0.0, 66.0)
	b.pressed.connect(_switch_tab.bind(target_tab))
	return b

## --- 2. Spor Salonu ---

func _render_gym() -> void:
	var head_card := UITheme.make_card(18, 16.0, 14.0)
	_content.add_child(head_card)
	var hbox := UITheme.vbox(8)
	head_card.add_child(hbox)
	hbox.add_child(UITheme.make_title(Gym.gym_name, 22))
	hbox.add_child(UITheme.make_label("Üyeler: %d / %d  •  Memnuniyet: %%%d" % [Members.active_count(), Members.capacity(), int(Members.satisfaction())], 14, UITheme.text_dim()))
	hbox.add_child(UITheme.make_label("Aidat: %s/gün  •  Pazarlama Sv.%d  •  Temizlik: %%%d" % [UITheme.tl(Members.daily_fee), Members.marketing_level, int(Gym.cleanliness)], 14, UITheme.text_color()))

	var btn_row := UITheme.hbox(8)
	hbox.add_child(btn_row)
	var clean_btn := UITheme.make_button("Temizle (%s)" % UITheme.tl(Gym.clean_cost()), 14, false)
	clean_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clean_btn.pressed.connect(func() -> void:
		Gym.clean()
		_render_tab()
	)
	btn_row.add_child(clean_btn)

	var mkt_btn := UITheme.make_button("Reklam (%s)" % UITheme.tl(Members.marketing_cost()), 14, true)
	mkt_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mkt_btn.pressed.connect(func() -> void:
		Members.upgrade_marketing()
		_render_tab()
	)
	btn_row.add_child(mkt_btn)

	# Üyelik adayları
	_content.add_child(UITheme.make_label("Yeni Üye Adayları (%d)" % Members.prospects.size(), 16, UITheme.text_color()))
	if Members.prospects.is_empty():
		var ec := UITheme.make_card(16, 16.0, 12.0)
		ec.add_child(UITheme.make_label("Bugün bekleyen aday yok. Günü ilerleterek yeni adaylar çekebilirsin.", 14, UITheme.text_dim()))
		_content.add_child(ec)
	else:
		for i in range(mini(Members.prospects.size(), 6)):
			var p: Dictionary = Members.prospects[i]
			var pc := UITheme.make_card(16, 14.0, 12.0)
			_content.add_child(pc)
			var row := UITheme.hbox(8)
			pc.add_child(row)
			var info := UITheme.vbox(2)
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(UITheme.make_label(String(p.get("name", "Aday")), 16, UITheme.text_color()))
			info.add_child(UITheme.make_label(Members.plan_label(String(p.get("plan", "standart"))), 13, UITheme.text_dim()))
			row.add_child(info)
			var add_btn := UITheme.make_button("Kaydet", 14, true, 88.0)
			add_btn.custom_minimum_size = Vector2(88.0, 40.0)
			add_btn.pressed.connect(func() -> void:
				Members.sign_up(i)
				_render_tab()
			)
			row.add_child(add_btn)

## --- 3. Oto Galerisi ---

func _render_gallery() -> void:
	if not VehicleTrade.is_unlocked():
		var lock_card := UITheme.make_card(18, 20.0, 20.0)
		_content.add_child(lock_card)
		var lbox := UITheme.vbox(10)
		lock_card.add_child(lbox)
		lbox.add_child(UITheme.make_title("Oto Galerisi Kilitli", 22))
		lbox.add_child(UITheme.make_label("İkinci el araç alıp bakım ve ekspertiz sonrası kârla satabileceğin ilan platformu.", 14, UITheme.text_dim()))
		var open_btn := UITheme.make_button("Galeriyi Aç (%s)" % UITheme.tl(int(Balance.business_data("oto_galeri").get("cost", 0))), 16, true)
		open_btn.pressed.connect(func() -> void:
			VehicleTrade.unlock()
			_render_tab()
		)
		lbox.add_child(open_btn)
		return

	if VehicleTrade.listings.is_empty():
		VehicleTrade.refresh_listings()

	var top_card := UITheme.make_card(16, 14.0, 12.0)
	_content.add_child(top_card)
	var t_row := UITheme.hbox(8)
	top_card.add_child(t_row)
	var cap := UITheme.make_label("Kapasite: %d / %d" % [VehicleTrade.inventory.size(), VehicleTrade.slots], 14, UITheme.text_color())
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_row.add_child(cap)
	t_row.add_child(UITheme.make_pill("Kâr: " + UITheme.signed_tl(VehicleTrade.realized_profit), UITheme.emerald_soft(), UITheme.ACCENT, 12))

	var seg := UITheme.hbox(8)
	_content.add_child(seg)
	var b1 := UITheme.make_button("İlanlar (%d)" % VehicleTrade.listings.size(), 15, _gallery_mode == "ilan")
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b1.pressed.connect(func() -> void: _gallery_mode = "ilan"; _render_tab())
	var b2 := UITheme.make_button("Stok (%d)" % VehicleTrade.inventory.size(), 15, _gallery_mode == "garaj")
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b2.pressed.connect(func() -> void: _gallery_mode = "garaj"; _render_tab())
	seg.add_child(b1)
	seg.add_child(b2)

	if _gallery_mode == "ilan":
		# Filtre çipleri (segment + Favori)
		var fscroll := ScrollContainer.new()
		fscroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		fscroll.custom_minimum_size = Vector2(0.0, 44.0)
		_content.add_child(fscroll)
		var frow := UITheme.hbox(6)
		fscroll.add_child(frow)
		for seg_name in ["Tümü", "Sedan", "SUV", "Hatchback", "Coupe", "Elektrikli", "Ticari", "Favori"]:
			var sn := String(seg_name)
			var fb := UITheme.make_button(sn, 12, _gallery_filter == sn, 0.0)
			fb.custom_minimum_size = Vector2(0.0, 36.0)
			fb.pressed.connect(func() -> void: _gallery_filter = sn; _render_tab())
			frow.add_child(fb)

		# Sıralama şeridi
		var srow := UITheme.hbox(6)
		_content.add_child(srow)
		for sp in [["Fırsat", "firsat"], ["Fiyat ↑", "fiyat_artan"], ["Fiyat ↓", "fiyat_azalan"]]:
			var sb := UITheme.make_button(sp[0], 12, _gallery_sort == sp[1])
			sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sb.custom_minimum_size = Vector2(0.0, 36.0)
			sb.pressed.connect(func() -> void: _gallery_sort = sp[1]; _render_tab())
			srow.add_child(sb)

		# Filtrele & sırala
		var filtered: Array = []
		for l_var in VehicleTrade.listings:
			var l_item: Dictionary = l_var
			var mid := String(l_item.get("model", ""))
			var mdata := Balance.car_data(mid)
			var seg_txt := String(mdata.get("segment", ""))
			var lid := int(l_item.get("id", 0))
			if _gallery_filter == "Favori" and not bool(_favorites.get(lid, false)):
				continue
			if _gallery_filter != "Tümü" and _gallery_filter != "Favori" and seg_txt != _gallery_filter:
				continue
			filtered.append(l_item)

		filtered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var pa := VehicleTrade.agreed_price(a)
			var pb := VehicleTrade.agreed_price(b)
			if _gallery_sort == "fiyat_artan":
				return pa < pb
			if _gallery_sort == "fiyat_azalan":
				return pa > pb
			return (VehicleTrade.fair_value(a) - pa) > (VehicleTrade.fair_value(b) - pb)
		)

		if filtered.is_empty():
			var ec := UITheme.make_card(16, 16.0, 14.0)
			ec.add_child(UITheme.make_label("Bu filtreye uygun ilan bulunamadı.", 14, UITheme.text_dim()))
			_content.add_child(ec)

		for l_var in filtered:
			var l: Dictionary = l_var
			var id := int(l.get("id", 0))
			var ask := VehicleTrade.agreed_price(l)
			var fair := VehicleTrade.fair_value(l)
			var mdata := Balance.car_data(String(l.get("model", "")))
			var is_fav := bool(_favorites.get(id, false))
			var c := UITheme.make_card(18, 16.0, 14.0)
			_content.add_child(c)
			var box := UITheme.vbox(8)
			c.add_child(box)
			var head := UITheme.hbox(8)
			var nm := UITheme.make_label(VehicleTrade.vehicle_label(l), 17, UITheme.text_color())
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			head.add_child(nm)
			if ask < fair:
				head.add_child(UITheme.make_pill("Fırsat", UITheme.emerald_soft(), UITheme.ACCENT, 11))
			var fav_btn := UITheme.make_button("★" if is_fav else "☆", 15, is_fav, 40.0)
			fav_btn.custom_minimum_size = Vector2(40.0, 34.0)
			fav_btn.pressed.connect(func() -> void:
				_favorites[id] = not is_fav
				_render_tab()
			)
			head.add_child(fav_btn)
			box.add_child(head)

			var fuel := String(mdata.get("fuel", "Benzin"))
			var gear := String(mdata.get("gear", "Manuel"))
			box.add_child(UITheme.make_label("%s • %s • %s km • Kondisyon %%%d" % [fuel, gear, UITheme.money(int(l.get("km", 0))), int(float(l.get("condition", 0.0)) * 100.0)], 12, UITheme.text_dim()))
			var p_row := UITheme.hbox(8)
			var price_lbl := UITheme.make_label(UITheme.tl(ask), 21, UITheme.text_color())
			price_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			p_row.add_child(price_lbl)
			p_row.add_child(UITheme.make_label("Piyasa: %s" % UITheme.tl(fair), 12, UITheme.text_dim()))
			box.add_child(p_row)

			var acts := UITheme.hbox(6)
			box.add_child(acts)
			var ex_btn := UITheme.make_button("Ekspertiz", 13, false)
			ex_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ex_btn.pressed.connect(func() -> void: VehicleTrade.run_expertise(id); _render_tab())
			var neg_btn := UITheme.make_button("Pazarlık", 13, false)
			neg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			neg_btn.pressed.connect(func() -> void:
				var res := VehicleTrade.offer(id, int(round(float(ask) * 0.92)))
				_show_toast(String(res.get("message", "Teklif iletildi.")))
				_render_tab()
			)
			var buy_btn := UITheme.make_button("Satın Al", 13, true)
			buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			buy_btn.pressed.connect(func() -> void: VehicleTrade.buy(id); _render_tab())
			acts.add_child(ex_btn)
			acts.add_child(neg_btn)
			acts.add_child(buy_btn)
	else:
		if VehicleTrade.inventory.is_empty():
			var ec := UITheme.make_card(16, 16.0, 14.0)
			ec.add_child(UITheme.make_label("Garajda henüz araç yok. İlanlar sekmesinden araç alabilirsin.", 14, UITheme.text_dim()))
			_content.add_child(ec)
		for i in range(VehicleTrade.inventory.size()):
			var v: Dictionary = VehicleTrade.inventory[i]
			var c := UITheme.make_card(18, 16.0, 14.0)
			_content.add_child(c)
			var box := UITheme.vbox(8)
			c.add_child(box)
			box.add_child(UITheme.make_label(VehicleTrade.vehicle_label(v), 18, UITheme.text_color()))
			box.add_child(UITheme.make_label("Önerilen: %s • Beklenen Kâr: %s" % [UITheme.tl(VehicleTrade.suggested_price(i)), UITheme.signed_tl(VehicleTrade.profit_of(i))], 13, UITheme.ACCENT))
			var acts := UITheme.hbox(8)
			box.add_child(acts)
			var rep_btn := UITheme.make_button("Bakım (%s)" % UITheme.tl(VehicleTrade.repair_cost(i)), 14, false)
			rep_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rep_btn.pressed.connect(func() -> void: VehicleTrade.repair(i); _render_tab())
			var sell_btn := UITheme.make_button("Satış Dene", 14, true)
			sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sell_btn.pressed.connect(func() -> void: VehicleTrade.try_sell(i); _render_tab())
			acts.add_child(rep_btn)
			acts.add_child(sell_btn)

## --- 4. Müteahhitlik ---

func _render_build() -> void:
	if not Contractor.is_unlocked():
		var lock_card := UITheme.make_card(18, 20.0, 20.0)
		_content.add_child(lock_card)
		var lbox := UITheme.vbox(10)
		lock_card.add_child(lbox)
		lbox.add_child(UITheme.make_title("Müteahhitlik Ofisi Kilitli", 22))
		lbox.add_child(UITheme.make_label("Arsa satın al, aşamalı bina projeleri inşa et ve daireleri sat veya kiraya ver.", 14, UITheme.text_dim()))
		var open_btn := UITheme.make_button("Ofisi Aç (%s)" % UITheme.tl(Balance.CONTRACTOR_OPEN_COST), 16, true)
		open_btn.pressed.connect(func() -> void:
			Contractor.unlock()
			_render_tab()
		)
		lbox.add_child(open_btn)
		return

	_content.add_child(UITheme.make_label("Aktif ve Tamamlanan Projeler (%d)" % Contractor.projects.size(), 16, UITheme.text_color()))
	if Contractor.projects.is_empty():
		var ec := UITheme.make_card(16, 16.0, 14.0)
		ec.add_child(UITheme.make_label("Henüz proje yok. Aşağıdan arsa seçerek başlayabilirsin.", 14, UITheme.text_dim()))
		_content.add_child(ec)
	else:
		for i in range(Contractor.projects.size()):
			var p: Dictionary = Contractor.projects[i]
			var land_id := String(p.get("land_id", ""))
			var proj_id := String(p.get("project_id", ""))
			var done := int(p.get("days_done", 0))
			var total := maxi(int(p.get("days_total", 1)), 1)
			var pct := clampf(float(done) / float(total) * 100.0, 0.0, 100.0)
			var c := UITheme.make_card(18, 16.0, 14.0)
			_content.add_child(c)
			var box := UITheme.vbox(8)
			c.add_child(box)
			var head := UITheme.hbox(8)
			var title := UITheme.make_label(Contractor.project_title(p), 17, UITheme.text_color())
			title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			head.add_child(title)
			if proj_id.is_empty():
				head.add_child(UITheme.make_pill("Sözleşme Bekliyor", UITheme.surface(), UITheme.WARN, 11))
			elif Contractor.is_completed(p):
				head.add_child(UITheme.make_pill("Tamamlandı", UITheme.emerald_soft(), UITheme.ACCENT, 11))
			else:
				head.add_child(UITheme.make_pill(Contractor.stage_label(p), UITheme.surface(), UITheme.INFO, 11))
			box.add_child(head)

			if proj_id.is_empty():
				box.add_child(UITheme.make_label("Bu arsa için inşaat sözleşmesi seçip şantiyeyi başlat:", 13, UITheme.text_dim()))
				for eligible_id in Balance.land_projects(land_id):
					var eid := String(eligible_id)
					var edata := Balance.project_data(eid)
					var pbtn := UITheme.make_button("%s • %s (%d gün)" % [String(edata.get("name", eid)), UITheme.tl(int(edata.get("cost", 0))), int(edata.get("days", 10))], 13, true)
					pbtn.pressed.connect(func() -> void:
						Contractor.start_project(land_id, eid)
						_render_tab()
					)
					box.add_child(pbtn)
			elif not Contractor.is_completed(p):
				box.add_child(UITheme.make_label("İlerleme: %d / %d gün (%%%d)" % [done, total, int(pct)], 13, UITheme.text_dim()))
				var bar := ProgressBar.new()
				bar.custom_minimum_size = Vector2(0.0, 10.0)
				bar.max_value = 100.0
				bar.value = pct
				bar.show_percentage = false
				bar.add_theme_stylebox_override("background", UITheme.button_style(UITheme.surface(), 6))
				bar.add_theme_stylebox_override("fill", UITheme.button_style(UITheme.ACCENT, 6))
				box.add_child(bar)
			else:
				# Daire satış / kiralama gridi
				var units: Array = Contractor.units_of(i)
				box.add_child(UITheme.make_label("Daireler (%d) • Gelir: %s" % [units.size(), UITheme.tl(int(p.get("revenue", 0)))], 13, UITheme.ACCENT))
				for u_idx in range(units.size()):
					var u: Dictionary = units[u_idx]
					var st := String(u.get("status", "sahip"))
					var urow := UITheme.hbox(6)
					var ulbl := UITheme.make_label("Daire %d • %s" % [int(u.get("no", u_idx + 1)), Contractor.unit_status_label(st)], 13, UITheme.text_color())
					ulbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					urow.add_child(ulbl)
					if st == "sahip":
						var sell_u := UITheme.make_button("Sat", 12, true, 64.0)
						sell_u.custom_minimum_size = Vector2(64.0, 34.0)
						sell_u.pressed.connect(func() -> void: Contractor.sell_unit(i, u_idx); _render_tab())
						var rent_u := UITheme.make_button("Kirala", 12, false, 74.0)
						rent_u.custom_minimum_size = Vector2(74.0, 34.0)
						rent_u.pressed.connect(func() -> void: Contractor.rent_unit(i, u_idx); _render_tab())
						urow.add_child(rent_u)
						urow.add_child(sell_u)
					else:
						urow.add_child(UITheme.make_pill("Tamam" if st == "satildi" else "Kira +" + UITheme.tl(int(u.get("rent", 0))), UITheme.emerald_soft() if st == "satildi" else UITheme.surface(), UITheme.ACCENT if st == "satildi" else UITheme.INFO, 11))
					box.add_child(urow)

	_content.add_child(UITheme.make_label("Satılık Arsalar", 16, UITheme.text_color()))
	for land_id in Balance.LANDS.keys():
		var ldata := Balance.land_data(String(land_id))
		var owned := Contractor.land_owned(String(land_id))
		var lc := UITheme.make_card(16, 14.0, 12.0)
		_content.add_child(lc)
		var row := UITheme.hbox(8)
		lc.add_child(row)
		var info := UITheme.vbox(2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(UITheme.make_label(String(ldata.get("name", land_id)), 16, UITheme.text_color()))
		info.add_child(UITheme.make_label("%s • %d m² • %s" % [String(ldata.get("zone", "")), int(ldata.get("area", 0)), UITheme.tl(int(ldata.get("price", 0)))], 13, UITheme.ACCENT))
		row.add_child(info)
		var btn := UITheme.make_button("Alındı" if owned else "Satın Al", 14, not owned, 96.0)
		btn.disabled = owned
		btn.pressed.connect(func() -> void:
			Contractor.buy_land(String(land_id))
			_render_tab()
		)
		row.add_child(btn)

## --- 5. Holding ---

func _render_holding() -> void:
	var c := UITheme.make_card(18, 18.0, 16.0)
	_content.add_child(c)
	var box := UITheme.vbox(8)
	c.add_child(box)
	box.add_child(UITheme.make_label("HOLDİNG ÖZETİ", 12, UITheme.ACCENT))
	box.add_child(UITheme.make_title(company_name, 24))
	box.add_child(UITheme.make_label("Yönetici: %s  •  Unvan: %s" % [player_name, Empire.rank_title()], 14, UITheme.text_dim()))

	# Vergi & Enflasyon Kartı
	var tax_card := UITheme.make_card(18, 16.0, 14.0)
	_content.add_child(tax_card)
	var tbox := UITheme.vbox(8)
	tax_card.add_child(tbox)
	tbox.add_child(UITheme.make_label("Vergi & Makro Ekonomi", 16, UITheme.text_color()))
	tbox.add_child(UITheme.make_label("Mevsim: %s  •  Enflasyon: %%%.1f  •  Vergi Oranı: %%%d" % [Economy.season_name(), Economy.inflation_rate * 100.0, int(Economy.tax_rate * 100.0)], 13, UITheme.text_dim()))
	tbox.add_child(UITheme.make_label("Birikmiş Vergi: %s  •  Toplam Ödenen: %s" % [UITheme.tl(Economy.pending_tax), UITheme.tl(Economy.total_tax_paid)], 14, UITheme.BAD if Economy.pending_tax > 0 else UITheme.ACCENT))
	if Economy.pending_tax > 0:
		var tax_btn := UITheme.make_button("Vergiyi Öde (%s)" % UITheme.tl(Economy.pending_tax), 15, true)
		tax_btn.pressed.connect(func() -> void: Economy.pay_tax(false); _render_tab())
		tbox.add_child(tax_btn)

	var br := Empire.breakdown()
	var bd_card := UITheme.make_card(18, 16.0, 14.0)
	_content.add_child(bd_card)
	var bd_box := UITheme.vbox(8)
	bd_card.add_child(bd_box)
	bd_box.add_child(UITheme.make_label("Konsolide Varlık Dağılımı", 16, UITheme.text_color()))
	for pair in [["Kasa", "kasa"], ["Emlak", "mulk"], ["İşletmeler", "isletme"], ["Ekipman", "ekipman"], ["Araçlar", "arac"], ["Binalar", "bina"]]:
		var line := UITheme.hbox(8)
		var l := UITheme.make_label(pair[0], 14, UITheme.text_dim())
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(l)
		line.add_child(UITheme.make_label(UITheme.tl(int(br.get(pair[1], 0))), 14, UITheme.text_color()))
		bd_box.add_child(line)

	var save_btn := UITheme.make_button("Oyunu Kaydet", 16, true)
	save_btn.pressed.connect(func() -> void: SaveManager.save_game(true))
	_content.add_child(save_btn)

	var theme_btn := UITheme.make_button("Tema Değiştir (%s)" % ("Açık Temaya Geç" if UITheme.is_dark else "Koyu Temaya Geç"), 15, false)
	theme_btn.pressed.connect(_on_toggle_theme)
	_content.add_child(theme_btn)
