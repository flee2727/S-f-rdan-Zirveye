extends ScrollContainer
## Kart veya buton üstünde başlayan tek parmak, sürüklenince kaydırır.
## Eşik aşılmazsa basma ve bırakma, aynı hedefe bir dokunuş olarak geri gönderilir.

const DRAG_THRESHOLD := 11.0

var _press: InputEventMouseButton
var _origin_scroll := 0
var _dragging := false
var _replaying := false
var _finger := -1
var _suppress_mouse := false

func has_pending_touch() -> bool:
	return _finger >= 0 or _press != null or _replaying

func _input(event: InputEvent) -> void:
	if _replaying or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		_track_finger(event)
	elif event is InputEventScreenDrag and event.index == _finger:
		_move_pointer(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_suppress_mouse = get_global_rect().has_point(event.position)
			if _suppress_mouse:
				get_viewport().set_input_as_handled()
			if not event.pressed:
				_suppress_mouse = false
		elif _suppress_mouse:
			get_viewport().set_input_as_handled()

func _track_finger(event: InputEventScreenTouch) -> void:
	if event.pressed and _finger < 0 and get_global_rect().has_point(event.position):
		_finger = event.index
		_press = InputEventMouseButton.new()
		_press.button_index = MOUSE_BUTTON_LEFT
		_press.position = event.position
		_press.global_position = event.position
		_press.pressed = true
		_press.button_mask = MOUSE_BUTTON_MASK_LEFT
		_origin_scroll = scroll_vertical
		_dragging = false
		get_viewport().set_input_as_handled()
	elif _finger == event.index:
		_move_pointer(event.position)
		_finger = -1
		get_viewport().set_input_as_handled()
		if not _dragging and not event.canceled:
			_replay_tap.call_deferred(_press, event.position)
		else:
			_press = null

func _move_pointer(position_on_screen: Vector2) -> void:
	if _press == null:
		return
	var delta := position_on_screen - _press.position
	if absf(delta.y) >= DRAG_THRESHOLD:
		_dragging = true
	if _dragging:
		scroll_vertical = _origin_scroll - roundi(delta.y)

func _replay_tap(start: InputEventMouseButton, position_on_screen: Vector2) -> void:
	if _press != start or not is_inside_tree() or not is_visible_in_tree():
		return
	_press = null
	var finish := InputEventMouseButton.new()
	finish.button_index = MOUSE_BUTTON_LEFT
	finish.position = position_on_screen
	finish.global_position = position_on_screen
	var viewport := get_viewport()
	_replaying = true
	viewport.push_input(start, true)
	viewport.push_input(finish, true)
	_replaying = false
