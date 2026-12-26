class_name ProfitChart
extends Control
## Sıfırdan Zirveye 2.0: günlük net kâr trend grafiği (2D çizim, dış eklenti gerektirmez).

var values: Array[float] = []
var labels: Array[String] = []
var line_color: Color = UITheme.ACCENT
var fill_color: Color = Color(0.06, 0.73, 0.51, 0.16)

func _ready() -> void:
	custom_minimum_size = Vector2(0.0, 140.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func set_series(new_values: Array, new_labels: Array = []) -> void:
	values = []
	labels = []
	for v in new_values:
		values.append(float(v))
	for l in new_labels:
		labels.append(String(l))
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 20.0 or h < 20.0:
		return

	var pad_top := 14.0
	var pad_bottom := 26.0
	var pad_x := 10.0
	var plot_w := w - pad_x * 2.0
	var plot_h := h - pad_top - pad_bottom

	# İnce yatay kılavuz çizgileri
	var grid_col := Color(1.0, 1.0, 1.0, 0.06) if UITheme.is_dark else Color(0.08, 0.1, 0.12, 0.08)
	for i in range(4):
		var gy := pad_top + plot_h * (float(i) / 3.0)
		draw_line(Vector2(pad_x, gy), Vector2(w - pad_x, gy), grid_col, 1.0)

	if values.size() < 2:
		var msg := "Grafik için en az 2 gün veri bekleniyor"
		draw_string(ThemeDB.fallback_font, Vector2(pad_x + 4.0, h * 0.5), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UITheme.text_dim())
		return

	var min_v := values[0]
	var max_v := values[0]
	for v in values:
		min_v = minf(min_v, v)
		max_v = maxf(max_v, v)
	if is_equal_approx(min_v, max_v):
		min_v -= 1.0
		max_v += 1.0
	var span := max_v - min_v

	var pts := PackedVector2Array()
	var step := plot_w / float(values.size() - 1)
	for i in range(values.size()):
		var px := pad_x + step * float(i)
		var norm := (values[i] - min_v) / span
		var py := pad_top + plot_h * (1.0 - norm)
		pts.append(Vector2(px, py))

	# Dolgu poligonu
	var poly := PackedVector2Array()
	poly.append(Vector2(pts[0].x, pad_top + plot_h))
	for p in pts:
		poly.append(p)
	poly.append(Vector2(pts[pts.size() - 1].x, pad_top + plot_h))
	draw_colored_polygon(poly, fill_color)

	# Ana çizgi
	draw_polyline(pts, line_color, 3.0, true)

	# Son gün vurgusu
	var last := pts[pts.size() - 1]
	draw_circle(last, 7.0, Color(line_color.r, line_color.g, line_color.b, 0.25))
	draw_circle(last, 4.0, line_color)

	# Alt etiketler
	if labels.size() == values.size():
		var font := ThemeDB.fallback_font
		var text_col := UITheme.text_dim()
		for i in range(labels.size()):
			var lx := pts[i].x - 14.0
			draw_string(font, Vector2(clampf(lx, 0.0, w - 34.0), h - 6.0), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, text_col)
