class_name VirtualJoystick
extends Control
## Dokunmatik sanal joystick. Dokunduğun yerde belirir, çoklu dokunuşu doğru izler.
## Masaüstü testleri için fare ile de çalışır.

signal value_changed(value: Vector2)

var value := Vector2.ZERO
var radius := 78.0

var _touch_index := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO
var _active := false

func _ready() -> void:
	custom_minimum_size = Vector2(280.0, 280.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_center = size * 0.5
	resized.connect(_on_resized)

func _on_resized() -> void:
	if not _active:
		_center = size * 0.5
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_begin(event.position)
		elif not event.pressed and event.index == _touch_index:
			_end()
	elif event is InputEventScreenDrag:
		if event.index == _touch_index:
			_update(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _touch_index == -1:
				_touch_index = 0
				_begin(event.position)
			elif not event.pressed and _touch_index == 0:
				_end()
	elif event is InputEventMouseMotion and _touch_index == 0 and _active:
		_update(event.position)

func _begin(pos: Vector2) -> void:
	_active = true
	_center = pos
	_update(pos)

func _update(pos: Vector2) -> void:
	var offset := pos - _center
	if offset.length() > radius:
		offset = offset.normalized() * radius
	_knob = offset
	value = offset / radius
	value_changed.emit(value)
	queue_redraw()

func _end() -> void:
	_touch_index = -1
	_active = false
	_knob = Vector2.ZERO
	value = Vector2.ZERO
	_center = size * 0.5
	value_changed.emit(value)
	queue_redraw()

## Testler ve harici kontrol için.
func set_value(v: Vector2) -> void:
	value = v.limit_length(1.0)
	_knob = value * radius
	value_changed.emit(value)
	queue_redraw()

func is_active() -> bool:
	return _active

func _draw() -> void:
	var center := _center if _active else size * 0.5
	draw_circle(center, radius + 12.0, Color(0.05, 0.07, 0.1, 0.35))
	draw_circle(center, radius, Color(0.85, 0.88, 0.92, 0.12))
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.9, 0.93, 0.97, 0.35), 3.0, true)
	var knob_pos := center + _knob
	draw_circle(knob_pos, 34.0, Color(0.95, 0.36, 0.26, 0.75))
	draw_arc(knob_pos, 34.0, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.55), 2.0, true)
