extends SceneTree
const GAME := preload("res://scenes/main.tscn")
var game: Node
var failures: Array[String] = []
var checks: Array[Dictionary] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(label: String, ok: bool) -> void:
	checks.append({"name": label, "passed": ok})
	print("CONTROLS %s: %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		failures.append(label)

func _touch(index: int, point: Vector2, pressed: bool = true, cancelled: bool = false) -> void:
	var evt := InputEventScreenTouch.new()
	evt.index = index
	evt.position = point
	evt.pressed = pressed
	evt.canceled = cancelled
	root.push_input(evt, true)

func _drag(index: int, point: Vector2) -> void:
	var evt := InputEventScreenDrag.new()
	evt.index = index
	evt.position = point
	root.push_input(evt, true)

func _mouse(point: Vector2, button: MouseButton, pressed: bool = true, emulated: bool = false) -> void:
	var evt := InputEventMouseButton.new()
	evt.position = point
	evt.global_position = point
	evt.button_index = button
	evt.pressed = pressed
	if emulated:
		evt.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(evt, true)

func _action(action: StringName) -> void:
	var evt := InputEventAction.new()
	evt.action = action
	evt.pressed = true
	root.push_input(evt, true)

func _run_snapshot() -> Array:
	return [game.elapsed, game.score, game.lane, game.player_x, game.wallet,
		game.adventure_rows_cleared, game.adventure_pickups, game.mission_seconds,
		game.magnet_time, game.objects.duplicate(true)]

func _check_interruption(loss: int, gain: int, label: String, level: int) -> void:
	game.start_game(level)
	game.set_process(false)
	game.magnet_time = 2.0
	for frame in range(20):
		game._process(0.05)
	_touch(7, Vector2(150, 400))
	_check(label + " begins with a live swipe at the center",
		game.swipe_enabled and game.swipe.finger == 7 and game.lane == 1)
	var before := _run_snapshot()
	game.notification(loss)
	_check(label + " opens Pause and cancels the active finger",
		game.running and game.paused and game.menu_mode == "pause" and
		game.overlay.visible and game.swipe.finger == -1)
	for frame in range(10):
		game._process(0.05)
	_check(label + " freezes score, run time, hazards and boost", _run_snapshot() == before)
	# Mobile may deliver overlapping loss/suspend signals; these must be idempotent.
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_check(label + " stays paused after overlapping loss events", game.paused and _run_snapshot() == before)
	game.notification(gain)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_check(label + " does not auto-resume on return", game.paused and game.overlay.visible)
	game.play_button.pressed.emit()
	_check(label + " resumes only with the Resume button", game.running and not game.paused)
	var resumed_lane: int = game.lane
	_drag(7, Vector2(300, 400))
	_touch(7, Vector2(300, 400), false)
	_check(label + " ignores a stale pre-interruption drag", game.lane == resumed_lane)
	_touch(8, Vector2(150, 400))
	_drag(8, Vector2(250, 400))
	_touch(8, Vector2(250, 400), false)
	_check(label + " accepts a fresh gesture", game.lane == mini(2, resumed_lane + 1))
	game._return_home()

func _run() -> void:
	var report := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--report="):
			report = arg.substr(9)
	if report.is_empty():
		printerr("Missing --report")
		quit(2)
		return
	game = GAME.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	_check("Existing profiles default to tap", not game.swipe_enabled and not game.audio_settings.touch_choice.button_pressed)
	game.play_button.pressed.emit()
	await process_frame
	game.lane = 0
	_touch(0, Vector2(330, 400))
	_mouse(Vector2(330, 400), MOUSE_BUTTON_LEFT, true, true)
	_touch(0, Vector2(330, 400), false)
	_check("Physical touch plus emulated mouse moves only one lane", game.lane == 1)
	_mouse(Vector2(330, 400), MOUSE_BUTTON_RIGHT)
	_mouse(Vector2(330, 400), MOUSE_BUTTON_WHEEL_DOWN)
	_check("Right mouse and scrolling do not move the player", game.lane == 1)
	_mouse(Vector2(330, 400), MOUSE_BUTTON_LEFT)
	_check("Physical desktop click still moves one lane", game.lane == 2)
	game.lane = 0
	var pause_center: Vector2 = game.pause_button.get_global_rect().get_center()
	_touch(0, pause_center)
	_check("A raw touch over Pause never moves the player", game.lane == 0)
	_mouse(pause_center, MOUSE_BUTTON_LEFT, true, true)
	_mouse(pause_center, MOUSE_BUTTON_LEFT, false, true)
	_touch(0, pause_center, false)
	_check("The emulated GUI click still activates Pause", game.paused)
	_action("ui_cancel")
	_check("Escape can resume gameplay", not game.paused)
	game.lane = 2
	_action("ui_cancel")
	_check("Escape pauses gameplay", game.paused)
	_touch(0, Vector2(100, 440))
	_check("Paused touches cannot move the player", game.lane == 2)
	_touch(0, Vector2(100, 440), false)
	game.audio_button.pressed.emit()
	await process_frame
	_check("The same settings panel opens from Pause", game.audio_settings.visible and not game.overlay.visible)
	game.audio_settings.touch_choice.button_pressed = true
	_check("Settings switch applies swipe mode", game.swipe_enabled)
	_action("ui_cancel")
	_check("Back dismisses settings without unpausing", not game.audio_settings.visible and game.paused)
	_action("ui_cancel")
	_check("Back on Pause resumes and updates the instruction", not game.paused and "SWIPE" in game.hint.text)
	game.lane = 0
	_touch(0, Vector2(150, 400))
	_drag(0, Vector2(173, 402))
	_touch(0, Vector2(173, 402), false)
	_check("Short swipes never fall back to taps on release", game.lane == 0)
	_touch(0, Vector2(150, 400))
	_touch(1, Vector2(100, 450))
	_drag(1, Vector2(260, 450))
	_check("Only the first active finger drives a swipe", game.lane == 0)
	_drag(0, Vector2(230, 404))
	_drag(0, Vector2(300, 405))
	_check("A long horizontal swipe triggers only one lane", game.lane == 1)
	_touch(0, Vector2(430, 45), false)
	_touch(1, Vector2(260, 450), false)
	_touch(0, Vector2(300, 400))
	_drag(0, Vector2(210, 405))
	_check("Release outside the track leaves the next swipe available", game.lane == 0)
	_touch(0, Vector2(210, 405), false)
	_touch(0, Vector2(150, 400))
	_drag(0, Vector2(153, 464))
	_drag(0, Vector2(260, 471))
	_check("A vertical gesture never becomes a lateral step", game.lane == 0)
	_touch(0, Vector2(260, 471), false)
	_touch(0, Vector2(150, 400))
	_touch(0, Vector2(165, 401), false, true)
	_drag(0, Vector2(250, 404))
	_check("Cancelled touches cannot produce a later swipe", game.lane == 0)
	_touch(0, Vector2(150, 400))
	_action("ui_cancel")
	_action("ui_cancel")
	_drag(0, Vector2(250, 404))
	_check("An in-progress finger cannot step after pause and resume", game.lane == 0)
	_action("move_right")
	_check("Keyboard input works with swipe enabled", game.lane == 1)
	game._return_home()
	game._open_adventure()
	game._show_adventure_briefing(0)
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check("System Back exits the level briefing to the map", game.menu_mode == "adventure_map")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check("System Back exits the map to Home", game.menu_mode == "main" and game.title_label.text == "NEON RUSH")
	game.start_game(0)
	game.adventure_pickups = 16
	game._clear_adventure()
	await process_frame
	_check("Clear offers replay with Next Level still primary", game.replay_button.is_visible_in_tree() and game.play_button.text == "NEXT LEVEL")
	_check("Replay and Level Select have separate tap targets",
		not game.replay_button.get_global_rect().intersects(game.adventure_back.get_global_rect()))
	var replay_center: Vector2 = game.replay_button.get_global_rect().get_center()
	var stars_before_replay: int = game.adventure.stars[0]
	var wallet_before_replay: int = game.wallet
	_touch(0, replay_center)
	_mouse(replay_center, MOUSE_BUTTON_LEFT, true, true)
	_mouse(replay_center, MOUSE_BUTTON_LEFT, false, true)
	_touch(0, replay_center, false)
	_check("A tap on Replay starts the same level at the center",
		game.running and game.adventure_index == 0 and game.lane == 1 and game.adventure_pickups == 0)
	_check("Starting a replay does not spend gems or reset stars",
		game.wallet == wallet_before_replay and game.adventure.stars[0] == stars_before_replay)
	game._end_game()
	await process_frame
	_check("Failure keeps one Retry Level button rather than duplicate actions",
		game.play_button.text == "RETRY LEVEL" and not game.replay_button.is_visible_in_tree())
	game._replay_cleared_level()
	_check("The hidden replay action cannot start a failed run", not game.running and game.menu_mode == "adventure_retry")
	game.play_button.pressed.emit()
	game._clear_adventure()
	await process_frame
	game.replay_button.grab_focus()
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter, true)
	enter.pressed = false
	root.push_input(enter, true)
	_check("Enter activates a focused Replay Level button", game.running and game.adventure_index == 0)
	game._return_home()
	_check("Home hides the replay action", not game.replay_button.is_visible_in_tree())
	var restored = GAME.instantiate()
	root.add_child(restored)
	await process_frame
	restored.set_process(false)
	_check("Swipe choice persists across reload and hints agree", restored.swipe_enabled and restored.audio_settings.touch_choice.button_pressed and "SWIPE" in restored.subtitle_label.text)
	restored._open_adventure()
	_check("Reloaded map shows earned stars and recommends level two",
		"3/30 stars" in restored.subtitle_label.text and "02  Crystal Street" in restored.subtitle_label.text)
	restored.start_game(0)
	restored.adventure_pickups = 8
	restored._pause()
	_check("Pause counts down to the next crystal goal", "1 more crystal for the next star" in restored.subtitle_label.text)
	restored._resume()
	restored.adventure_pickups = 16
	restored._pause()
	_check("Pause keeps three-star runs focused on finishing", "Finish for 3 stars" in restored.subtitle_label.text)
	var records = preload("res://scripts/adventure_progress.gd").new()
	records.stars.fill(3)
	records.stars[4] = 2
	_check("Finished district recommends missing stars first", records.district_summary()["target"] == 4)
	records.stars[4] = 3
	_check("All stars switches the goal to clean clears", "CLEAN RUN" in records.district_summary()["objective"])
	records.clean_clears.fill(true)
	_check("Full completion ends the replay suggestions", records.district_summary()["objective"] == "DISTRICT MASTER")
	# The reload check has a second scene; retire it before injecting input.
	restored.free()
	await process_frame
	# Exercise the engine notification path, not merely the Escape shortcut.
	# These synthesized messages do not substitute for actual Android OS delivery.
	_check_interruption(Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_APPLICATION_RESUMED,
		"Endless app suspend", -1)
	_check_interruption(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_IN,
		"Adventure window focus loss", 0)
	_check_interruption(Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_FOCUS_IN,
		"Adventure application focus loss", 0)
	var f := FileAccess.open(report, FileAccess.WRITE)
	if f == null:
		printerr("Could not write controls report")
		quit(2)
		return
	f.store_string(JSON.stringify({"test_type": "touch_controls", "runs_completed": 1, "passed": checks.size() - failures.size(),
		"failed": failures.size(), "checks": checks, "invariant_failures": failures}, "  "))
	f.close()
	quit(0 if failures.is_empty() else 1)
