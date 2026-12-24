extends SceneTree
## Rendered (not headless) capture of new gameplay checkpoints.
const GAME := preload("res://scenes/main.tscn")
var game: Node
var folder := ""
var count := 0

func _initialize() -> void:
	_run.call_deferred()

func _capture(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	if game.overlay.visible and not root.get_visible_rect().encloses(game.overlay.get_global_rect()):
		printerr("Visible menu outside viewport at " + label + ": " + str(game.overlay.get_global_rect()))
		quit(1)
		return
	var texture := root.get_texture()
	var image := texture.get_image()
	if image != null and not image.is_empty() and image.save_png(folder.path_join(label + ".png")) == OK:
		count += 1
		print("CAPTURED " + label)
	else:
		printerr("Could not capture " + label)

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			folder = arg.substr(9)
	if folder.is_empty() or DirAccess.make_dir_recursive_absolute(folder) != OK:
		printerr("A writable --output=PATH is required")
		quit(2)
		return
	game = GAME.instantiate()
	root.add_child(game)
	game.set_process(false)
	await _capture("01_main_menu")
	game.audio_button.pressed.emit()
	await _capture("07_settings")
	game.audio_settings.close_settings()
	game.adventure_button.pressed.emit()
	await _capture("02_level_select")
	var practice: bool = game._boss_practice_available()
	if practice:
		game.practice_button.pressed.emit()
		await _capture("10_warden_practice_briefing")
		game.adventure_back.pressed.emit()
	game.adventure_slots[0].pressed.emit()
	await _capture("03_first_light_briefing")
	game.play_button.pressed.emit()
	for i in range(45):
		game._process(0.05)
	await _capture("04_first_light")
	# First Light is safe in the middle. Complete it for a genuine result with
	# fewer than three stars and a visible target for the next replay.
	for frame in range(500):
		if not game.running:
			break
		game._process(0.05)
	if game.menu_mode != "adventure_clear":
		printerr("Did not reach First Light results")
		quit(1)
		return
	await _capture("09_first_light_clear")
	game.start_game(1)
	# Stage the numbered markers in the real renderer. The Adventure suite
	# separately plays the entire bonus route without any invulnerability.
	for frame in range(500):
		if game.trail_spawned == 3:
			break
		game.invulnerable = 1.0
		game._process(0.05)
	for frame in range(10):
		game.invulnerable = 1.0
		game._process(0.05)
	await _capture("12_crystal_street_trail")
	if not practice:
		for i in range(9):
			game.adventure.record_clear(i, 2)
	for kind in ["block", "mover", "laser"]:
		game.start_game(9, practice)
		game.spawn_clock = 999.0
		game.objects.append({"lane": 1, "y": 690.0, "kind": kind, "near": false, "row": 1})
		game._process(0.05)
		if game.menu_mode != "adventure_retry":
			quit(1)
			return
		await _capture("11_retry_" + kind)
	game.start_game(9, practice)
	for phase in range(3):
		for frame in range(500):
			if game._warden_cue_active() and game.adventure_phase == phase:
				break
			# This is a capture, not simulation QA; stay alive for each cue.
			game.invulnerable = 1.0
			game._process(0.05)
		await _capture("05_prism_warden_wave_%d" % (phase + 1))
		for frame in range(500):
			if game.warden_broken > phase:
				break
			# Keep the actual chart advancing for the rendered damage state.
			game.invulnerable = 1.0
			game._process(0.05)
		if game.warden_broken != phase + 1:
			printerr("Did not reach armor break %d" % (phase + 1))
			quit(1)
			return
		for frame in range(4):
			game._process(0.05)
		await _capture("08_warden_armor_break_%d" % (phase + 1))
	for frame in range(35):
		game._process(0.05)
	await _capture("06_warden_down")
	quit(0 if count == (18 if practice else 17) and game.menu_mode == "adventure_clear" else 1)
