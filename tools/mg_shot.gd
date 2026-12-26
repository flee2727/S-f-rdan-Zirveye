extends Node
## Yönetim modu ekran görüntüsü aracı (görsel doğrulama).
## Kullanım: xvfb-run -a godot --path . res://tools/mg_shot.tscn -- --out=/tmp/mg.png --frames=90

var _frames := 90
var _out := "/tmp/mg_shot.png"
var _tab := ""
var _demo := false
var _trade := false
var _samples: Array = []

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.substr(6)
		elif arg.begins_with("--frames="):
			_frames = int(arg.substr(9))
		elif arg.begins_with("--tab="):
			_tab = arg.substr(6)
		elif arg == "--demo":
			_demo = true
		elif arg == "--trade":
			_trade = true
	var scene := load("res://scenes/management.tscn") as PackedScene
	if scene == null:
		push_error("management.tscn yuklenemedi")
		get_tree().quit(1)
		return
	var instance := scene.instantiate()
	add_child(instance)
	if _demo:
		await get_tree().process_frame
		for i in range(4):
			Members.sign_up(0)
		Members.upgrade_marketing()
		if Market.buy("treadmill"):
			Gym.install("treadmill")
		Staff.hire("trainer")
		for i in range(4):
			Sim.end_day()
		instance.call("_refresh_all")
		await get_tree().process_frame
	if _trade:
		await get_tree().process_frame
		print("TRADE | start")
		GameState.money = 400000
		VehicleTrade.unlock()
		VehicleTrade.refresh_listings()
		print("TRADE | unlocked listings=", VehicleTrade.listings.size())
		VehicleTrade.run_expertise(int(VehicleTrade.listings[0]["id"]))
		VehicleTrade.buy(int(VehicleTrade.listings[1]["id"]))
		print("TRADE | contractor")
		Contractor.unlock()
		Contractor.buy_land("cesme")
		Contractor.start_project("cesme", "apartman_kucuk")
		print("TRADE | days")
		for i in range(2):
			Sim.end_day()
		print("TRADE | days done")
		instance.call("_refresh_all")
		print("TRADE | refreshed")
		await get_tree().process_frame
		print("TRADE | frame ok")
	if not _tab.is_empty() and instance.has_method("_select_tab"):
		instance.call_deferred("_select_tab", _tab)

func _process(_delta: float) -> void:
	_frames -= 1
	if _frames < 40:
		_samples.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	if _frames > 0:
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(_out)
	print("SHOT | %s | %dx%d | err=%d" % [_out, image.get_width(), image.get_height(), err])
	_samples.sort()
	if not _samples.is_empty():
		var mid: float = _samples[_samples.size() / 2]
		print("PERF | frames=%d | p50_ms=%.2f | max_ms=%.2f | objects=%d | draw_calls=%d" % [
			_samples.size(), mid, _samples[_samples.size() - 1],
			Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit(0)
	set_process(false)
