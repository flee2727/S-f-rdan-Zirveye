class_name TurkeyMap2D
extends Control
## Sıfırdan Zirveye 2.0 — Dikey ekrana uyumlu vektör Türkiye haritası ve şehir seçici.

signal city_picked(city_id: String)

const TURKEY_OUTLINE := [
	Vector2(0.030, 0.320), Vector2(0.040, 0.300), Vector2(0.055, 0.278),
	Vector2(0.100, 0.220), Vector2(0.140, 0.186), Vector2(0.176, 0.172),
	Vector2(0.240, 0.170), Vector2(0.300, 0.148), Vector2(0.375, 0.066),
	Vector2(0.430, 0.060), Vector2(0.478, 0.070), Vector2(0.520, 0.120),
	Vector2(0.575, 0.186), Vector2(0.640, 0.206), Vector2(0.700, 0.193),
	Vector2(0.762, 0.150), Vector2(0.812, 0.146), Vector2(0.875, 0.186),
	Vector2(0.925, 0.260), Vector2(0.952, 0.360), Vector2(0.945, 0.546),
	Vector2(0.935, 0.693), Vector2(0.880, 0.712), Vector2(0.850, 0.706),
	Vector2(0.775, 0.720), Vector2(0.725, 0.746), Vector2(0.625, 0.773),
	Vector2(0.560, 0.786), Vector2(0.535, 0.840), Vector2(0.500, 0.786),
	Vector2(0.425, 0.826), Vector2(0.350, 0.853), Vector2(0.300, 0.830),
	Vector2(0.260, 0.786), Vector2(0.200, 0.826), Vector2(0.150, 0.780),
	Vector2(0.100, 0.733), Vector2(0.075, 0.626), Vector2(0.045, 0.560),
	Vector2(0.035, 0.466), Vector2(0.035, 0.386),
]

var selected_city := "istanbul"

func _ready() -> void:
	custom_minimum_size = Vector2(0.0, 220.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP

func set_selected(city_id: String) -> void:
	selected_city = city_id
	queue_redraw()

func _map_rect() -> Rect2:
	var pad := 12.0
	var avail_w := maxf(size.x - pad * 2.0, 40.0)
	var avail_h := maxf(size.y - pad * 2.0, 40.0)
	# Türkiye yaklaşık 2.2 : 1 en/boy oranı
	var w := avail_w
	var h := w / 2.2
	if h > avail_h:
		h = avail_h
		w = h * 2.2
	var ox := (size.x - w) * 0.5
	var oy := (size.y - h) * 0.5
	return Rect2(ox, oy, w, h)

func _to_screen(norm: Vector2, rect: Rect2) -> Vector2:
	return Vector2(rect.position.x + norm.x * rect.size.x, rect.position.y + norm.y * rect.size.y)

func _gui_input(event: InputEvent) -> void:
	var pos := Vector2.INF
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pos = event.position
	if pos == Vector2.INF:
		return
	var rect := _map_rect()
	var best_id := ""
	var best_dist := 34.0
	for id in Balance.CITIES.keys():
		var cdata := Balance.city_data(String(id))
		var p := _to_screen(cdata.get("map", Vector2(0.5, 0.5)), rect)
		var d := pos.distance_to(p)
		if d < best_dist:
			best_dist = d
			best_id = String(id)
	if not best_id.is_empty():
		selected_city = best_id
		Sfx.play("click")
		city_picked.emit(best_id)
		queue_redraw()

func _draw() -> void:
	var rect := _map_rect()
	var poly := PackedVector2Array()
	for pt in TURKEY_OUTLINE:
		poly.append(_to_screen(pt, rect))

	var fill_col := Color("#1E252F") if UITheme.is_dark else Color("#E2EAE6")
	var stroke_col := Color(1.0, 1.0, 1.0, 0.14) if UITheme.is_dark else Color("#94A3B8")
	draw_colored_polygon(poly, fill_col)
	var closed := poly.duplicate()
	closed.append(poly[0])
	draw_polyline(closed, stroke_col, 2.0, true)

	var font := ThemeDB.fallback_font
	for id in Balance.CITIES.keys():
		var cid := String(id)
		var cdata := Balance.city_data(cid)
		var p := _to_screen(cdata.get("map", Vector2(0.5, 0.5)), rect)
		var is_sel := (cid == selected_city)
		if is_sel:
			draw_circle(p, 15.0, Color(UITheme.ACCENT.r, UITheme.ACCENT.g, UITheme.ACCENT.b, 0.22))
			draw_circle(p, 8.0, UITheme.ACCENT)
			draw_circle(p, 3.0, Color("#FFFFFF"))
			var lbl := String(cdata.get("name", cid))
			draw_string(font, p + Vector2(12.0, 5.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.ACCENT)
		else:
			draw_circle(p, 5.0, UITheme.text_dim())
			draw_circle(p, 2.5, fill_col)
