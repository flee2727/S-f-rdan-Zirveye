extends RefCounted

static func bind(button: BaseButton) -> void:
	button.button_down.connect(func(): _animate(button, Vector2(0.975, 0.975), 0.055))
	button.button_up.connect(func(): _animate(button, Vector2.ONE, 0.14, true))

static func _animate(button: BaseButton, target: Vector2, seconds: float, released := false) -> void:
	var current: Tween = button.get_meta("press_tween") if button.has_meta("press_tween") else null
	if current and current.is_valid():
		current.kill()
	button.pivot_offset = button.size / 2.0
	var tween := button.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	button.set_meta("press_tween", tween)
	if released and button.scale.x > 0.99:
		tween.tween_property(button, "scale", Vector2(0.975, 0.975), 0.045)
	tween.tween_property(button, "scale", target, seconds)
