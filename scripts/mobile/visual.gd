extends Control

var kind := ""
var variant := ""
var stage := 1.0
var values: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 88 if kind == "chart" else 132

func _draw() -> void:
	if kind == "chart":
		_chart()
		return
	var scale_factor := minf(size.x / 330.0, size.y / 130.0)
	draw_set_transform(Vector2((size.x - 330 * scale_factor) / 2, 0), 0.0, Vector2.ONE * scale_factor)
	draw_rect(Rect2(0, 0, 330, 130), Color("#132b29"))
	for i in range(7):
		draw_line(Vector2(0, 52 + i * 12), Vector2(330, 52 + i * 12), Color("#1d3733"))
	draw_circle(Vector2(262, 41), 27, Color("#204540"), true, -1, true)
	draw_rect(Rect2(0, 106, 330, 24), Color("#112321"))
	match kind:
		"car": _car()
		"gym": _gym()
		"land": _land()
		_: _building()

func _poly(coords: Array, color: String) -> void:
	var points := PackedVector2Array()
	for dot in coords:
		points.append(Vector2(dot[0], dot[1]))
	draw_colored_polygon(points, Color(color))

func _car() -> void:
	var roof := 41 if variant in ["SUV", "Ticari"] else 51
	var color := "#b0d1c6" if variant == "Sedan" else "#48cba1"
	_poly([[42,104], [88,91], [284,92], [303,111], [53,115]], "#0b1b19")
	_poly([[51,96], [61,76], [111,65], [139,roof], [212,roof], [258,68], [276,78], [284,96], [270,104], [66,104]], color)
	_poly([[124,66], [146,roof+5], [180,roof+5], [177,67]], "#254449")
	_poly([[184,67], [187,roof+5], [210,roof+5], [244,68]], "#294e55")
	_poly([[61,88], [278,85], [282,97], [270,104], [66,104]], "#258467")
	draw_line(Vector2(61,81), Vector2(80,77), Color("#ecf9e7"), 4, true)
	draw_line(Vector2(265,76), Vector2(277,81), Color("#ee8274"), 4, true)
	for x in [91, 243]:
		draw_circle(Vector2(x, 100), 15, Color("#0d1618"), true, -1, true)
		draw_circle(Vector2(x, 100), 8, Color("#a9bab8"), true, -1, true)
		draw_circle(Vector2(x, 100), 3, Color("#536768"), true, -1, true)

func _land() -> void:
	_poly([[55,85],[163,40],[278,71],[168,115]], "#547b53")
	_poly([[55,85],[168,115],[168,123],[55,93]], "#324c39")
	_poly([[168,115],[278,71],[278,79],[168,123]], "#3d6145")
	draw_polyline(PackedVector2Array([Vector2(75,84),Vector2(164,47),Vector2(255,72),Vector2(168,106),Vector2(75,84)]), Color("#a0c58f"), 2, true)

func _building() -> void:
	_land()
	var floors := ceili(stage * 6)
	for floor in range(floors):
		var y := 91 - floor * 11
		_poly([[119,y],[174,y+13],[221,y-6],[221,y-17],[174,y+2],[119,y-11]], "#579887")
		_poly([[119,y],[174,y+13],[174,y+2],[119,y-11]], "#32645d")
		for slot in range(4):
			draw_line(Vector2(127 + slot * 12, y - 7 + slot * 3), Vector2(127 + slot * 12, y - 1 + slot * 3), Color("#c8e1b9"), 4)
	if floors > 0:
		var top := 91 - (floors - 1) * 11
		_poly([[119,top-11],[164,top-30],[221,top-17],[174,top+2]], "#97c6b7")
	if stage < 1.0:
		draw_line(Vector2(240, 81), Vector2(240, 17), Color("#e8bd6e"), 3)
		draw_line(Vector2(183, 17), Vector2(261, 17), Color("#e8bd6e"), 3)
		draw_line(Vector2(192, 17), Vector2(192, 36), Color("#e8bd6e"), 2)

func _gym() -> void:
	draw_rect(Rect2(45, 39, 239, 62), Color("#31554d"))
	draw_rect(Rect2(45, 36, 239, 9), Color("#8ec3af"))
	for x in range(55, 275, 38):
		draw_rect(Rect2(x, 54, 29, 34), Color("#20373c"))
		draw_line(Vector2(x+4, 78), Vector2(x+22, 58), Color("#3d6062"), 2)
	draw_rect(Rect2(143, 51, 45, 50), Color("#182e2c"))
	draw_line(Vector2(147, 75), Vector2(184, 75), Color("#65d5a8"), 4, true)
	for x in [150, 181]:
		draw_line(Vector2(x, 67), Vector2(x, 83), Color("#c6e4d9"), 6, true)
	draw_rect(Rect2(42, 100, 246, 5), Color("#83ad9d"))

func _chart() -> void:
	if values.is_empty():
		return
	var low := minf(0, float(values.min()))
	var high := maxf(1, float(values.max()))
	var points := PackedVector2Array()
	var zero := remap(0, low, high, size.y - 10, 10)
	draw_line(Vector2(0, zero), Vector2(size.x, zero), Color("#61867d"), 1)
	for i in range(values.size()):
		var x := 8 + i * (size.x - 16) / maxf(1, values.size() - 1)
		points.append(Vector2(x, remap(float(values[i]), low, high, size.y - 10, 10)))
	if points.size() > 1:
		draw_polyline(points, Color("#19b482"), 3, true)
	for point in points:
		draw_circle(point, 3.5, Color("#19b482"), true, -1, true)
