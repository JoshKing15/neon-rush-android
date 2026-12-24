extends SceneTree
## Run in a disposable OS user-data directory; never against an existing player's files.
const GAME := preload("res://scenes/main.tscn")
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	print("PROFILE %s: %s" % ["PASS" if condition else "FAIL", label])
	if not condition:
		failures.append(label)

func _run() -> void:
	var phase := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--phase="):
			phase = arg.substr(8)
	if phase not in ["migrate", "relaunch"]:
		quit(2)
		return
	var game := GAME.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	_check(game.best == 4321, "Legacy Endless personal best")
	_check(game.wallet == 87, "Legacy crystal wallet")
	_check(game.owned_skins == [0, 1, 3] and game.selected_skin == 3, "Legacy owned and equipped skins")
	_check(game.mission_progress == [12, 36, 7] and game.mission_claimed == [true, false, false], "Legacy mission progress and claimed flags")
	if phase == "migrate":
		_check(game.adventure.stars.count(0) == 10 and game.adventure.is_unlocked(0) and not game.adventure.is_unlocked(1), "New adventure starts locked except First Light")
		_check(game.adventure.record_clear(0, 2) == 2, "Record two stars")
		game.adventure.record_result(0, 1850, true)
		game.swipe_enabled = true
		game._save_profile()
	else:
		_check(game.adventure.stars[0] == 2 and game.adventure.stars.count(0) == 9, "Stars persist across process restart")
		_check(game.adventure.is_unlocked(1) and not game.adventure.is_unlocked(2), "Unlocks persist without skipping levels")
		_check(game.adventure.scores[0] == 1850 and game.adventure.clean_clears[0], "Personal record and clean badge persist")
		_check(game.swipe_enabled, "Touch preference persists")
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
