extends Node
## Platform hazırlık denetimi: Android ve iOS için proje ayarlarının mobil uyumunu
## ve sahnede platforma özel API kullanımı olmadığını doğrular.
## Kullanım: godot --headless --path . res://tools/platform_check.tscn

var _failures := 0
var _checks := 0

const ANDROID_ONLY := ["JavaClassWrapper", "JNISingleton", "android_plugin"]

func _ready() -> void:
	await get_tree().process_frame
	_check_common()
	_check_android()
	_check_ios()
	await _check_scripts()
	print("SUMMARY | checks=", _checks, " failures=", _failures)
	print("RESULT | ", "PLATFORM_OK" if _failures == 0 else "PLATFORM_ISSUES")
	get_tree().quit(0 if _failures == 0 else 1)

func _check(ok: bool, label: String, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("PASS | ", label, " | ", detail)
	else:
		_failures += 1
		print("FAIL | ", label, " | ", detail)

func _check_common() -> void:
	var method := String(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	var mobile := String(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile", ""))
	_check(method == "gl_compatibility", "masaüstü işleyici GL uyumlu", method)
	_check(mobile == "gl_compatibility", "mobil işleyici GL uyumlu", mobile)
	var w := int(ProjectSettings.get_setting("display/window/size/viewport_width", 0))
	var h := int(ProjectSettings.get_setting("display/window/size/viewport_height", 0))
	_check(w == 420 and h == 840, "dikey referans çözünürlük 420x840", "%dx%d" % [w, h])
	_check(String(ProjectSettings.get_setting("display/window/stretch/mode", "")) == "canvas_items", "ölçekleme canvas_items")
	_check(String(ProjectSettings.get_setting("display/window/stretch/aspect", "")) == "keep_width", "en-boy oranı keep_width")
	var presets := ConfigFile.new()
	var err := presets.load("res://export_presets.cfg")
	_check(err == OK, "dışa aktarma ön ayarları okunabilir")
	var names: Array = []
	var platforms: Array = []
	for section in presets.get_sections():
		if section.begins_with("preset.") and not section.ends_with(".options"):
			names.append(String(presets.get_value(section, "name", "")))
			platforms.append(String(presets.get_value(section, "platform", "")))
	_check(platforms.has("Android"), "Android ön ayarı tanımlı", str(platforms))
	_check(platforms.has("iOS"), "iOS ön ayarı tanımlı", str(platforms))
	_check(names.size() == platforms.size(), "ön ayar adları eşleşiyor", str(names))

func _check_android() -> void:
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var found := false
	for section in presets.get_sections():
		if section.ends_with(".options") and String(presets.get_value(section.replace(".options", ""), "platform", "")) == "Android":
			found = true
			var pkg := String(presets.get_value(section, "package/unique_name", ""))
			_check(pkg.begins_with("com."), "Android paket adı geçerli", pkg)
			_check(bool(presets.get_value(section, "architectures/arm64-v8a", false)), "arm64 mimarisi açık")
			_check(bool(presets.get_value(section, "screen/immersive_mode", false)), "tam ekran modu açık")
	_check(found, "Android seçenek bölümü bulundu")

func _check_ios() -> void:
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var found := false
	for section in presets.get_sections():
		if section.ends_with(".options") and String(presets.get_value(section.replace(".options", ""), "platform", "")) == "iOS":
			found = true
			var bundle := String(presets.get_value(section, "application/bundle_identifier", ""))
			_check(bundle == "com.sifirdanzirveye.game", "iOS paket kimliği ayarlı", bundle)
			_check(String(presets.get_value(section, "application/short_version", "")) != "", "iOS sürüm numarası ayarlı")
			var min_ios := String(presets.get_value(section, "application/min_ios_version", ""))
			_check(min_ios != "", "iOS asgari sürüm ayarlı", min_ios)
			var landscape := bool(presets.get_value(section, "orientation/landscape_left", false)) \
				or bool(presets.get_value(section, "orientation/landscape_right", false))
			_check(landscape, "yatay yönelim destekleniyor")
	_check(found, "iOS seçenek bölümü bulundu")
	_check(OS.get_name() != "macOS", "iOS dışa aktarımı macOS gerektirir", "bu makine: %s" % OS.get_name())

func _check_scripts() -> void:
	var hits: Array = []
	for path in _gd_files("res://scripts"):
		var text := FileAccess.get_file_as_string(path)
		for token in ANDROID_ONLY:
			if text.contains(token):
				hits.append("%s -> %s" % [path, token])
	_check(hits.is_empty(), "platforma özel API kullanılmıyor", str(hits))
	var touch_hits := 0
	for path in _gd_files("res://scripts"):
		if FileAccess.get_file_as_string(path).contains("InputEventScreenTouch"):
			touch_hits += 1
	_check(touch_hits >= 1, "dokunmatik girdi işleniyor", str(touch_hits))
	await get_tree().process_frame

func _gd_files(dir_path: String) -> Array:
	var result: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return result
	for name in dir.get_files():
		if name.ends_with(".gd"):
			result.append(dir_path.path_join(name))
	for sub in dir.get_directories():
		result.append_array(_gd_files(dir_path.path_join(sub)))
	return result
