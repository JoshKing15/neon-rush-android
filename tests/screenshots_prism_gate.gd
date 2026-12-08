extends SceneTree

const GAME := preload("res://scenes/main.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var dest := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			dest = arg.substr(9)
	if dest.is_empty():
		quit(2)
		return
	var game := GAME.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.start_game()
	game.rng.seed = 71
	game.elapsed = 17.99
	game.spawn_clock = 0.0
	game.powerup_clock = 999.0
	for _i in range(120):
		if game.prism_gate.event_id == 1 and game.queued_rows.is_empty():
			game.spawn_clock = 999.0
		game._process(0.05)
		var rings := 0
		for obj in game.objects:
			if obj["kind"] == "prism_gate" and float(obj["y"]) >= 158.0 and float(obj["y"]) < 715.0:
				rings += 1
		if rings >= 3:
			await process_frame
			await RenderingServer.frame_post_draw
			var err := root.get_texture().get_image().save_png(dest.path_join("Neon-Rush-Prism-Gate.png"))
			quit(0 if err == OK else 1)
			return
	quit(1)
