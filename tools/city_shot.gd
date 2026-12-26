extends Node
## Geliştirme aracı: şehir seçimi ve yönetim panelinin ekran görüntüsünü alır.
## Kullanım: xvfb-run -a godot --path . res://tools/city_shot.tscn -- --out=/tmp/city.png --scene=city

func _ready() -> void:
	var args := _parse_args()
	var scene_path := "res://scenes/city_select.tscn"
	if String(args.get("scene", "city")) == "management":
		City.select("istanbul")
		GameState.reset()
		Sim.reset()
		Quests.set_chain("management")
		Quests.reset()
		scene_path = "res://scenes/management.tscn"
	var packed: PackedScene = load(scene_path)
	var node: Node = packed.instantiate()
	if args.has("overlay") and node.has_method("_build_top_bar"):
		node.set("overlay_mode", true)
	add_child(node)
	if node.has_method("_select_tab") and args.has("tab"):
		node.call("_select_tab", String(args.get("tab")))
	for i in range(int(args.get("frames", "30"))):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := String(args.get("out", "/tmp/shot.png"))
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(out)
	print("SCREENSHOT ", out, " err=", err, " size=", image.get_size())
	get_tree().quit()

func _parse_args() -> Dictionary:
	var out := {}
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--"):
			continue
		var body := arg.substr(2)
		var idx := body.find("=")
		if idx < 0:
			out[body] = "1"
		else:
			out[body.substr(0, idx)] = body.substr(idx + 1)
	return out
