extends SceneTree
## Synthetic profiles and viewport bounds; optional real renderer screenshots.
const GAME := preload("res://scenes/main.tscn")
const LEVELS := preload("res://scripts/adventure_levels.gd")
var game: Node
var failures: Array[String] = []
var output := ""
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
	print("MAP %s: %s" % ["PASS" if ok else "FAIL", label])

func _state(label: String, target: int) -> void:
	game._open_adventure()
	_check(game.title_label.get_theme_font_size("font_size") == 40, label + " heading resizes synchronously")
	await process_frame
	var bounds := root.get_visible_rect()
	_check(bounds.encloses(game.overlay.get_global_rect()), label + " panel fits first frame")
	await process_frame
	await process_frame
	_check(bounds.encloses(game.overlay.get_global_rect()), label + " panel fits logical viewport")
	var visible: Array[Control] = []
	for slot in game.adventure_slots:
		visible.append(slot)
	visible.append(game.play_button)
	if game.practice_button.visible:
		visible.append(game.practice_button)
	for button in visible:
		var rect := button.get_global_rect()
		_check(button.is_visible_in_tree() and bounds.encloses(rect) and rect.size.y >= 48.0,
			label + " reachable " + button.text.replace("\n", " / "))
	var marks := 0
	for i in range(game.adventure_slots.size()):
		if "› " in game.adventure_slots[i].text:
			marks += 1
			_check(i == target and not game.adventure_slots[i].disabled, label + " correct recommended stage")
	_check(marks == (0 if target < 0 else 1), label + " exactly expected recommendation")
	if not output.is_empty():
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		_check(image != null and not image.is_empty() and image.save_png(output.path_join(label + ".png")) == OK, label + " rendered")

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			output = arg.substr(9)
	if not output.is_empty() and DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(2)
		return
	game = GAME.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.adventure.load_stars([])
	await _state("01_first_light", 0)
	game.adventure.record_clear(0, 2)
	await _state("02_next_stage", 1)
	for i in range(1, 10):
		game.adventure.record_clear(i, 3)
	await _state("03_missing_star", 0)
	game.adventure.record_clear(0, 3)
	for i in range(1, 10):
		game.adventure.record_result(i, 1000, true)
	await _state("04_clean_clear", 0)
	game.adventure.record_result(0, 1000, true)
	await _state("05_district_master", -1)
	game._return_home()
	await process_frame
	await process_frame
	await process_frame
	_check(game.overlay.position == Vector2(30, 190), "Main menu restores its normal position")
	_check(root.get_visible_rect().encloses(game.play_button.get_global_rect()), "Main menu play remains reachable")
	_check(root.get_visible_rect().encloses(game.overlay.get_global_rect()), "Main menu panel fits after map")
	game.start_game(0)
	# Staged crystal count, not a claimed playthrough. Exercise the actual pause UI.
	game.adventure_pickups = int(LEVELS.LEVELS[0]["stars"][0]) - 1
	game._pause()
	await process_frame
	await process_frame
	await process_frame
	_check(game.paused and "1 more crystal for the next star" in game.subtitle_label.text, "Paused goal reflects remaining crystals")
	_check(root.get_visible_rect().encloses(game.overlay.get_global_rect()), "Pause panel fits after map")
	_check(root.get_visible_rect().encloses(game.play_button.get_global_rect()), "Resume is reachable")
	if not output.is_empty():
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		_check(image != null and not image.is_empty() and image.save_png(output.path_join("06_pause_goal.png")) == OK, "Pause goal rendered")
	print("MAP LAYOUT: %d/%d checks passed" % [checks - failures.size(), checks])
	quit(0 if failures.is_empty() else 1)
