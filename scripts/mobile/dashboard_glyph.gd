extends Control
## Ortak küçük simgeler. Aynı çizimler Android ve Web'de yazı tipinden bağımsız görünür.

var kind := ""
var ink := Color.WHITE
var icon_size := 20.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * icon_size

func _draw() -> void:
	var factor := icon_size / 24.0
	draw_set_transform((size - Vector2.ONE * icon_size) / 2.0, 0, Vector2.ONE * factor)
	match kind:
		"done":
			_line([Vector2(5, 12), Vector2(10, 17), Vector2(20, 7)])
		"todo":
			draw_circle(Vector2(12, 12), 5, ink, false, 1.8, true)
		"up", "down":
			var y := 5 if kind == "up" else 17
			_line([Vector2(5, 22 - y), Vector2(12, y), Vector2(19, 22 - y)])
		"overview":
			for x in [3, 13]:
				for y in [3, 13]:
					draw_rect(Rect2(x, y, 8, 8), ink, false, 1.6)
		"gym":
			_line([Vector2(6, 12), Vector2(18, 12)])
			for x in [3, 7, 17, 21]:
				draw_line(Vector2(x, 7 if x in [7, 17] else 9), Vector2(x, 17 if x in [7, 17] else 15), ink, 2, true)
		"market":
			_line([Vector2(3, 19), Vector2(9, 12), Vector2(13, 15), Vector2(21, 6)])
			_line([Vector2(15, 6), Vector2(21, 6), Vector2(21, 12)])
		"holding":
			_line([Vector2(4, 21), Vector2(4, 3), Vector2(14, 3), Vector2(14, 21), Vector2(4, 21)])
			_line([Vector2(14, 9), Vector2(21, 9), Vector2(21, 21), Vector2(14, 21)])
			for x in [7, 10, 17]:
				for y in [6, 10, 14, 18]:
					if x < 14 or y > 9:
						draw_rect(Rect2(x, y, 1.5, 1.5), ink)
		"settings":
			draw_arc(Vector2(12, 12), 6.5, 0, TAU, 32, ink, 1.7, true)
			draw_circle(Vector2(12, 12), 2.5, ink, false, 1.5, true)
			for i in range(8):
				var axis := Vector2.RIGHT.rotated(i * TAU / 8.0)
				draw_line(Vector2(12, 12) + axis * 6.1, Vector2(12, 12) + axis * 9.1, ink, 2, true)
		"bell":
			draw_arc(Vector2(12, 9), 5, PI, TAU, 20, ink, 1.7, true)
			_line([Vector2(7, 9), Vector2(6, 15), Vector2(4, 17), Vector2(20, 17), Vector2(18, 15), Vector2(17, 9)])
			draw_arc(Vector2(12, 18), 2, 0, PI, 12, ink, 1.7, true)
		"car":
			_line([Vector2(3, 17), Vector2(3, 11), Vector2(6, 11), Vector2(9, 7), Vector2(15, 7),
				Vector2(18, 11), Vector2(21, 11), Vector2(21, 17), Vector2(3, 17)])
			draw_line(Vector2(4, 13), Vector2(20, 13), ink, 1.5, true)
			draw_circle(Vector2(7, 17), 2, ink)
			draw_circle(Vector2(17, 17), 2, ink)
		"build":
			_line([Vector2(5, 21), Vector2(5, 5), Vector2(21, 5), Vector2(21, 11), Vector2(18, 11)])
			_line([Vector2(5, 8), Vector2(11, 5), Vector2(5, 2), Vector2(2, 5), Vector2(5, 8)])
			draw_line(Vector2(2, 21), Vector2(11, 21), ink, 1.6, true)
		"lock":
			draw_arc(Vector2(12, 10), 4, PI, TAU, 20, ink, 1.6, true)
			draw_rect(Rect2(6, 10, 12, 10), ink, false, 1.7)
			draw_circle(Vector2(12, 15), 1.3, ink)
		"tools":
			_line([Vector2(4, 20), Vector2(13, 11), Vector2(12, 7), Vector2(16, 3),
				Vector2(16, 7), Vector2(19, 8), Vector2(21, 5), Vector2(21, 10), Vector2(17, 13), Vector2(7, 21)])
		"cash":
			draw_circle(Vector2(12, 12), 8, ink, false, 1.7, true)
			_line([Vector2(10, 7), Vector2(10, 17), Vector2(14, 16), Vector2(16, 12)])
			draw_line(Vector2(8, 11), Vector2(14, 9), ink, 1.5, true)
		"trophy":
			_line([Vector2(7, 4), Vector2(17, 4), Vector2(17, 11), Vector2(12, 15), Vector2(7, 11), Vector2(7, 4)])
			_line([Vector2(7, 7), Vector2(3, 7), Vector2(3, 11), Vector2(8, 13)])
			_line([Vector2(17, 7), Vector2(21, 7), Vector2(21, 11), Vector2(16, 13)])
			_line([Vector2(12, 15), Vector2(12, 20), Vector2(7, 20), Vector2(17, 20)])
		"globe":
			draw_circle(Vector2(12, 12), 8, ink, false, 1.6, true)
			draw_arc(Vector2(12, 12), 4, 0, TAU, 24, ink, 1.4, true)
			draw_line(Vector2(4, 12), Vector2(20, 12), ink, 1.5, true)

func _line(points: PackedVector2Array) -> void:
	draw_polyline(points, ink, 1.85, true)
