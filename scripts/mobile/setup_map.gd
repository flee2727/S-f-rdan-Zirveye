extends Control

signal city_picked(id: String)

const MAP := preload("res://assets/setup_turkey.png")
const CITIES := {
	"istanbul": Vector2(28.9784, 41.0082), "bursa": Vector2(29.0610, 40.1950),
	"izmir": Vector2(27.1428, 38.4237), "ankara": Vector2(32.8597, 39.9334),
	"konya": Vector2(32.4846, 37.8746), "antalya": Vector2(30.7133, 36.8969),
	"adana": Vector2(35.3213, 37.0000), "gaziantep": Vector2(37.3833, 37.0662),
	"samsun": Vector2(36.3300, 41.2797), "trabzon": Vector2(39.7168, 41.0027),
}
const LABEL_NUDGES := {"adana": Vector2(-24, 24), "gaziantep": Vector2(8, -8)}

var selected_city := "ankara"
var pin_font := FontVariation.new()
var down := Vector2.INF

func _ready() -> void:
	name = "SetupMap"
	custom_minimum_size.y = 228
	mouse_filter = Control.MOUSE_FILTER_PASS
	pin_font.base_font = ThemeDB.fallback_font
	pin_font.variation_embolden = 0.35

func pin_position(id: String) -> Vector2:
	var coordinates: Vector2 = CITIES[id]
	return Vector2((coordinates.x - 24.8) / 21.6, (44.25 - coordinates.y) / 10.15) * size

func _draw() -> void:
	draw_texture_rect(MAP, Rect2(Vector2.ZERO, size), false)
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.set_corner_radius_all(12)
	frame.set_border_width_all(2)
	frame.border_color = Color("#496781")
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	for id in CITIES:
		_draw_pin(id)

func _draw_pin(id: String) -> void:
	var pos := pin_position(id)
	var chosen := id == selected_city
	var color := Color("#91defe") if chosen else Color("#c1d8e7")
	var text := String(Balance.city_data(id).name)
	if chosen:
		draw_circle(pos, 17, Color(0.19, 0.64, 0.93, 0.15), true, -1, true)
		draw_circle(pos, 11, Color(0.24, 0.68, 0.91, 0.26), true, -1, true)
		draw_arc(pos, 9, 0, TAU, 32, color, 1.3, true)
		draw_line(pos + Vector2(0, -2), pos + Vector2(0, -19), color, 1.5, true)
		draw_colored_polygon(PackedVector2Array([pos + Vector2(1, -19), pos + Vector2(13, -18),
			pos + Vector2(10, -15), pos + Vector2(13, -12), pos + Vector2(1, -12)]), color)
	else:
		draw_colored_polygon(PackedVector2Array([pos + Vector2(-4, -4), pos + Vector2(4, -4), pos + Vector2(0, 3)]), color)
		draw_circle(pos + Vector2(0, -4), 4.4, color, true, -1, true)
		draw_circle(pos + Vector2(0, -4), 1.7, Color("#284858"), true, -1, true)
	var text_pos := pos + Vector2(7, 0) + Vector2(LABEL_NUDGES.get(id, Vector2.ZERO))
	if chosen:
		text_pos.x += 5
	draw_string_outline(pin_font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color("#102634"))
	draw_string(pin_font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			down = event.position
		elif down.distance_to(event.position) < 12.0:
			var best := ""
			var distance := 17.0
			for id in CITIES:
				var next: float = event.position.distance_to(pin_position(id))
				if next < distance:
					distance = next
					best = id
			if not best.is_empty():
				city_picked.emit(best)
				accept_event()
