extends RefCounted
## Mobil tarayıcıda Godot'nun geçici klavye alanı yerine sabit giriş diyaloğu.

static func bind(field: LineEdit, title: String, numeric := false) -> void:
	if not OS.has_feature("web"):
		return
	var keyboard := JavaScriptBridge.get_interface("zirveKeyboard")
	if keyboard == null or not bool(keyboard.touch):
		return
	field.virtual_keyboard_enabled = false
	var callback := JavaScriptBridge.create_callback(func(args: Array):
		if not is_instance_valid(field):
			return
		if not args.is_empty() and args[0] is String:
			field.text = String(args[0])
			field.text_changed.emit(field.text)
		field.release_focus())
	field.set_meta("zirve_keyboard_callback", callback)
	field.focus_entered.connect(func():
		keyboard.open(title, field.text, field.max_length, numeric, callback))
