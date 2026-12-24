extends SceneTree
## Simulates the actual scene, using the same one-lane input and delta cap.
const GAME := preload("res://scenes/main.tscn")
const LEVELS := preload("res://scripts/adventure_levels.gd")
const BLOCKING := "XML"
var checks: Array[Dictionary] = []
var failures: Array[String] = []
var clears: Array[Dictionary] = []
var game: Node

func _initialize() -> void:
	_run.call_deferred()

func _check(label: String, ok: bool) -> void:
	checks.append({"name": label, "passed": ok})
	print("ADVENTURE %s: %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		failures.append(label)

func _best_route(chart: Array[Dictionary], trail_mode: int = 0) -> Array[int]:
	# Dynamic programming over adjacent-lane moves. Never depends on a boost.
	var paths := {1: {"score": 0, "route": []}}
	for row in chart:
		var cells: String = row["cells"]
		if cells.length() != 3:
			return []
		var next := {}
		for lane in range(3):
			var cell := cells.substr(lane, 1)
			if BLOCKING.contains(cell) or (trail_mode < 0 and cell == "T"):
				continue
			if trail_mode > 0 and cells.contains("T") and cell != "T":
				continue
			if not ".CSGT".contains(cell):
				return []
			for old in paths:
				if absi(lane - old) > 1:
					continue
				var earned := int(paths[old]["score"]) + int(cell == "C")
				if not next.has(lane) or earned > int(next[lane]["score"]):
					var candidate: Array = paths[old]["route"].duplicate()
					candidate.append(lane)
					next[lane] = {"score": earned, "route": candidate}
		paths = next
		if paths.is_empty():
			return []
	var best := -1
	var result: Array[int] = []
	for key in paths:
		if int(paths[key]["score"]) > best:
			best = paths[key]["score"]
			result.assign(paths[key]["route"])
	return result

func _minimum_clean_moves(chart: Array[Dictionary]) -> int:
	# Minimize lane changes over every boost-free route, not just the highest score.
	var costs := {1: 0}
	for row in chart:
		var next := {}
		var cells: String = row["cells"]
		for lane in range(3):
			if BLOCKING.contains(cells.substr(lane, 1)):
				continue
			for old in costs:
				if absi(lane - old) <= 1:
					var moves := int(costs[old]) + int(lane != old)
					next[lane] = mini(int(next.get(lane, 9999)), moves)
		costs = next
	if costs.is_empty():
		return -1
	var best := 9999
	for moves in costs.values():
		best = mini(best, int(moves))
	return best

func _check_late_balance() -> void:
	var minimum_rows := [56, 58, 63, 70, 71]
	var minimum_moves := [29, 36, 34, 44, 42]
	var old_rows := [32, 34, 36, 37, 39]
	for index in range(4, 9):
		var chart := LEVELS.chart(index)
		var added_seconds: float = (chart.size() - int(old_rows[index - 4])) * LEVELS.gap_seconds(index)
		_check("Level %02d adds a third section and at least 12 seconds of chart" % (index + 1),
			LEVELS.LEVELS[index]["sections"].size() == 3 and chart.size() >= minimum_rows[index - 4] and added_seconds >= 12.0)
		_check("Level %02d requires deliberate lane changes on every clean route" % (index + 1),
			_minimum_clean_moves(chart) >= minimum_moves[index - 4])

func _exercise(index: int, route: Array[int], dt: float) -> bool:
	game.start_game(index)
	game.set_process(false)
	var start_wallet: int = game.wallet
	var phases := {}
	var quiet_phases := {}
	var plate_break_rows: Array[int] = []
	var last_plate_count := 0
	var finishing_frames := 0
	var finish_stable := true
	for step in range(ceili(50.0 / dt)):
		if not game.running:
			break
		var row: int = game.adventure_rows_cleared
		# Move only after the previous row has cleared, with one adjacent step.
		if row < route.size() and route[row] != game.lane:
			game._step(signi(route[row] - game.lane))
		var was_finishing: bool = game.warden_finishing
		var score_at_finish: int = game.score
		var time_at_finish: float = game.elapsed
		var lane_at_finish: int = game.lane
		if was_finishing:
			game._step(-1 if game.lane > 0 else 1)
		game._process(dt)
		if was_finishing:
			finishing_frames += 1
			finish_stable = finish_stable and game.score == score_at_finish and game.elapsed == time_at_finish and game.lane == lane_at_finish
		if game.warden_broken != last_plate_count:
			last_plate_count = game.warden_broken
			plate_break_rows.append(game.adventure_rows_cleared)
		if game._warden_cue_active():
			phases[game.adventure_phase] = game.adventure_section
		elif game.adventure_phase >= 0:
			quiet_phases[game.adventure_phase] = true
	var result: bool = game.menu_mode == "adventure_clear" and not game.game_over
	result = result and game.adventure.stars[index] == 3 and game.adventure_hits == 0
	if index == 9:
		_check("All three Warden cards announce their proper phase at %dHz" % roundi(1.0 / dt),
			phases == {0: "Prism Beam", 1: "Mirror Drones", 2: "Overload"})
		_check("Warden cards expire during each phase at %dHz" % roundi(1.0 / dt), quiet_phases.size() == 3)
		_check("Warden loses one plate only after each final row at %dHz" % roundi(1.0 / dt),
			plate_break_rows == [14, 31, 53] and game.warden_broken == 3)
		_check("Warden finale is visible without scoring or movement at %dHz" % roundi(1.0 / dt),
			finishing_frames > 1 and finish_stable and not game.warden_finishing)
	clears.append({"level": index + 1, "delta": dt, "cleared": result, "stars": game.adventure.stars[index], "crystals": game.adventure_pickups, "seconds": game.elapsed, "wallet_gain": game.wallet - start_wallet})
	return result

func _delayed_touch_clear(index: int, route: Array[int]) -> bool:
	# Rows count as cleared 92 px beyond the player. Allow a further 120 ms
	# before tapping, even as the frame cadence changes around the input.
	const FRAMES := [1.0 / 60.0, 1.0 / 30.0, 1.0 / 60.0, 0.05, 1.0 / 60.0]
	game.start_game(index)
	var tapped_row := -1
	var row_age := 0.0
	var touch := InputEventScreenTouch.new()
	for frame in range(3000):
		if not game.running:
			break
		var row: int = game.adventure_rows_cleared
		if row < route.size() and row != tapped_row and row_age >= 0.12 and route[row] != game.lane:
			tapped_row = row
			touch.position = Vector2(40.0 if route[row] < game.lane else 420.0, 400.0)
			touch.pressed = true
			game._unhandled_input(touch)
			touch.pressed = false
			game._unhandled_input(touch)
			if game.lane != route[row]:
				return false
		var dt: float = FRAMES[frame % FRAMES.size()]
		game._process(dt)
		row_age = row_age + dt if game.adventure_rows_cleared == row else 0.0
	# Saved stars may already be maxed out from the fixed-rate runs.
	return game.menu_mode == "adventure_clear" and game.adventure_rows_cleared == route.size() \
		and game.adventure_hits == 0 and LEVELS.rating(index, game.adventure_pickups) == 3

func _check_practice() -> void:
	var enabled := OS.get_cmdline_user_args().has("--playtest")
	_check("Preview practice visibility matches debug opt-in",
		game.practice_button.is_visible_in_tree() == enabled and game.adventure_slots[9].disabled)
	if not enabled:
		game.start_game(9, true)
		_check("Ordinary runs cannot bypass the boss lock", not game.running and game.menu_mode == "adventure_map")
		return
	var before_profile := FileAccess.get_file_as_string("user://neon_rush_profile_v1.json")
	var before_mission: Array = game.mission_progress.duplicate()
	var before_wallet: int = game.wallet
	game.practice_button.pressed.emit()
	_check("Practice has a clearly labelled briefing", game.practice_selected and "NO PROGRESS SAVED" in game.subtitle_label.text)
	game.play_button.pressed.emit()
	_check("Practice starts on Warden from a locked save", game.running and game.practice_active and game.adventure_index == 9 and not game.adventure.is_unlocked(9))
	game.spawn_clock = 999.0
	game.objects.append({"lane": 1, "y": 690.0, "kind": "laser", "near": false})
	game._process(0.05)
	_check("Practice fails normally and never offers a rewarded continue", game.play_button.text == "RETRY PRACTICE" and not game.rewarded_continue.request())
	_check("Practice still shows both the reason and the no-save notice",
		"HIT A LASER" in game.subtitle_label.text and "NO PROGRESS SAVED" in game.subtitle_label.text)
	game.play_button.pressed.emit()
	_check("Practice retry starts the fight with all armor", game.running and game.practice_active and game.warden_broken == 0)
	var route := _best_route(LEVELS.chart(9))
	for i in range(1000):
		if not game.running:
			break
		var row: int = game.adventure_rows_cleared
		if row < route.size() and route[row] != game.lane:
			game._step(signi(route[row] - game.lane))
		game._process(0.05)
	_check("The full three-wave practice chart is playable", game.menu_mode == "adventure_clear" and game.warden_broken == 3 and game.adventure_pickups >= 40)
	_check("Practice shows a result without awarding progress",
		"NO PROGRESS SAVED" in game.subtitle_label.text and not game.adventure.is_unlocked(9) and game.adventure.scores[9] == 0 and game.adventure.stars[9] == 0 and not game.adventure.clean_clears[9])
	_check("Practice leaves wallet, missions and saved bytes unchanged",
		game.wallet == before_wallet and game.mission_progress == before_mission and FileAccess.get_file_as_string("user://neon_rush_profile_v1.json") == before_profile)
	game.replay_button.pressed.emit()
	_check("Practice result can replay the boss without changing modes", game.running and game.practice_active and game.warden_broken == 0)
	game._pause()
	game.adventure_back.pressed.emit()
	_check("Leaving practice restores the normal level map", not game.practice_active and game.menu_mode == "adventure_map" and game.adventure_slots[9].disabled)

func _check_crash_coaching() -> void:
	var expected := {
		"block": ["HIT A BLOCK", "open lane"],
		"mover": ["HIT A MOVING BLOCK", "Orange chevrons"],
		"laser": ["HIT A LASER", "striped lanes"],
	}
	for kind in expected.keys():
		game.start_game(0)
		game.spawn_clock = 999.0
		game.objects.append({"lane": 1, "y": 690.0, "kind": kind, "near": false, "row": 1})
		game._process(0.05)
		_check("Fatal %s collision yields the matching actionable tip" % kind,
			game.game_over and game.menu_mode == "adventure_retry" and expected[kind][0] in game.subtitle_label.text and expected[kind][1] in game.subtitle_label.text)
		_check("Retry remains the primary button for a %s collision" % kind,
			game.play_button.text == "RETRY LEVEL" and not game.replay_button.visible)
		game.play_button.pressed.emit()
		_check("Retry after a %s starts fresh without stale collision data" % kind,
			game.running and game.last_collision.is_empty() and game._adventure_crash_tip().is_empty())
	game._end_game()
	_check("A result without hazard data shows no guessed cause", not "HIT A " in game.subtitle_label.text)

func _check_crystal_street_trail() -> void:
	var chart := LEVELS.chart(1)
	var safe := _best_route(chart, -1)
	var chase := _best_route(chart, 1)
	_check("Crystal Street has adjacent routes with and without the optional rings", safe.size() == chart.size() and chase.size() == chart.size())
	if safe.is_empty() or chase.is_empty():
		return
	_check("Skipping all rings still gives a clean three-star clear", _exercise(1, safe, 0.05) and game.trail_collected == 0 and game.trail_missed)
	for dt in [0.05, 1.0 / 60.0]:
		_exercise(1, chase, dt)
		_check("All three rings are reachable in order at %dHz" % roundi(1.0 / dt),
			game.menu_mode == "adventure_clear" and game.adventure_hits == 0 and game.trail_collected == 3 and not game.trail_missed and "BONUS TRAIL +600" in game.subtitle_label.text)
	game.replay_button.pressed.emit()
	_check("Replay resets the bonus trail", game.running and game.adventure_index == 1 and game.trail_collected == 0 and not game.trail_missed)
	var original_score: int = game.score
	var original_wallet: int = game.wallet
	var original_gems: int = game.adventure_pickups
	for ring in [1, 2, 3, 3]:
		game._collect_bonus_token({"lane": 1, "trail_number": ring})
	_check("Three rings award 600 score exactly once without minting gems or crystals",
		game.score == original_score + 600 and game.wallet == original_wallet and game.adventure_pickups == original_gems)
	game.start_game(1)
	game._collect_bonus_token({"lane": 1, "trail_number": 2})
	game._collect_bonus_token({"lane": 1, "trail_number": 1})
	_check("A skipped ring cannot be rescued by a later pickup", game.trail_missed and game.trail_collected == 0 and game.score == 0)

func _run() -> void:
	var report_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--report="):
			report_path = arg.substr(9)
	if report_path.is_empty():
		printerr("Missing --report")
		quit(2)
		return
	var legacy := FileAccess.open("user://neon_rush_profile_v1.json", FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"version": 1, "best": 4299, "wallet": 55,
		"owned": [0, 1], "selected": 1, "day": Time.get_date_string_from_system(false),
		"progress": [3, 4, 5], "claimed": [false, false, false]}))
	legacy.close()
	game = GAME.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	_check("Legacy wallet, best, skin and daily missions load", game.wallet == 55 and game.best == 4299 and game.selected_skin == 1 and game.mission_progress == [3, 4, 5])
	game.adventure_button.pressed.emit()
	_check("World map offers First Light and locks the rest", game.menu_mode == "adventure_map" and not game.adventure_slots[0].disabled and game.adventure_slots[1].disabled)
	_check_practice()
	game.start_game(1)
	_check("Locked levels cannot be entered directly", game.menu_mode == "adventure_map" and not game.running)
	game.adventure_slots[0].pressed.emit()
	_check("First Light briefing shows crystal targets", game.menu_mode == "adventure_brief" and not game.running and "3 STARS" in game.subtitle_label.text)
	game.play_button.pressed.emit()
	_check("First Light starts through the menu", game.running and game.adventure_index == 0)
	_check("First Light explains the safe starting lane", "MIDDLE" in game._first_light_tip())
	for step in range(75):
		game._process(0.05)
	_check("First Light gives an idle player the first crystal", game.running and game.adventure_pickups == 1 and game.adventure_hits == 0)
	_check("First Light points to the gold route after the first crystal", "GOLD" in game._first_light_tip())
	for step in range(35):
		game._process(0.05)
	_check("First Light retires coaching after the opening", game.running and game._first_light_tip().is_empty())
	game.start_game(0)
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = Vector2(420.0, 400.0)
	game._unhandled_input(touch)
	_check("Right touch moves exactly one lane", game.lane == 2)
	touch.position = Vector2(40.0, 400.0)
	game._unhandled_input(touch)
	_check("Left touch moves exactly one lane", game.lane == 1)
	game._pause()
	var before: float = game.elapsed
	game._process(0.05)
	_check("Pause stops the chart and its clock", game.paused and game.elapsed == before)
	game.play_button.pressed.emit()
	_check("Pause button resumes same attempt", not game.paused and game.running)
	game._pause()
	game.adventure_back.pressed.emit()
	_check("Paused Adventure can return to world map", not game.running and game.menu_mode == "adventure_map")
	game.start_game(0)
	game.spawn_clock = 999.0
	game.objects.append({"lane": 1, "y": 690.0, "kind": "laser", "near": false})
	game._process(0.05)
	_check("Laser hit ends the attempt without updating Endless best", game.game_over and game.menu_mode == "adventure_retry" and game.best == 4299 and game.adventure.stars[0] == 0)
	_check("Rewarded continue does not revive Adventure", not game.rewarded_continue.request() and game.game_over)
	game.play_button.pressed.emit()
	_check("Retry starts fresh on the same level", game.adventure_index == 0 and game.running and game.adventure_pickups == 0)
	game.spawn_clock = 999.0
	game.shield_charges = 1
	game.objects.append({"lane": 1, "y": 690.0, "kind": "mover", "near": false})
	game._process(0.05)
	_check("A moving block can consume a shield and count as a hit", game.running and game.shield_charges == 0 and game.adventure_hits == 1)
	game.score = 12
	game._clear_adventure()
	_check("A shielded clear records a score, not the clean badge", game.adventure.scores[0] == 12 and not game.adventure.clean_clears[0])
	_check_crash_coaching()
	_check_late_balance()
	# First visit at capped 20Hz, then replay at 60Hz. Both must reach all stars.
	for i in range(LEVELS.LEVELS.size()):
		var chart := LEVELS.chart(i)
		var route := _best_route(chart)
		_check("Level %02d has a non-boosted route" % (i + 1), not route.is_empty() and route.size() == chart.size())
		if route.is_empty():
			continue
		_check("Level %02d three-star clear at 20Hz" % (i + 1), _exercise(i, route, 0.05))
		if i == 0:
			_check("Next Level takes you directly to level 2", not game.adventure_slots.is_empty() and game.adventure.is_unlocked(1))
			game.play_button.pressed.emit()
			_check("Result next button opens level two briefing", game.menu_mode == "adventure_brief" and game.adventure_selection == 1)
			game.play_button.pressed.emit()
			_check("Next level starts from its briefing", game.adventure_index == 1 and game.running)
		_check("Level %02d three-star replay at 60Hz" % (i + 1), _exercise(i, route, 1.0 / 60.0))
		_check("Level %02d clean three-star replay with delayed taps at mixed 20–60Hz" % (i + 1),
			_delayed_touch_clear(i, route))
	_check("Replaying or lowering a rating does not re-award stars", game.adventure.record_clear(0, 1) == 0 and game.adventure.stars[0] == 3)
	var prior_level_best: int = game.adventure.scores[0]
	var weaker: Dictionary = game.adventure.record_result(0, 1, false)
	_check("A worse replay cannot remove records or clean badges", not weaker["record"] and game.adventure.scores[0] == prior_level_best and game.adventure.clean_clears[0])
	_check("Boss clear keeps Level Select primary and has direct replay",
		game.play_button.text == "LEVEL SELECT" and game.replay_button.visible and not game.adventure_back.visible)
	game.replay_button.pressed.emit()
	_check("Boss rematch starts with all three plates restored", game.warden_broken == 0 and not game.warden_finishing and game.warden_break_left == 0.0)
	game.adventure_rows_cleared = 14
	game._update_warden_armor()
	game._pause()
	var before_pause: float = game.warden_break_left
	game._process(0.05)
	_check("Pause preserves plate damage and shatter time", game.warden_broken == 1 and game.warden_break_left == before_pause)
	game._resume()
	game._end_game()
	game.play_button.pressed.emit()
	_check("Retry restores boss armor without a fake clear", game.warden_broken == 0 and not game.warden_finishing and game.running and game.adventure_index == 9)
	game._open_adventure()
	_check_crystal_street_trail()
	game._return_home()
	var restored = GAME.instantiate()
	root.add_child(restored)
	await process_frame
	restored.set_process(false)
	_check("Stars and all unlocks persist across scene reload", restored.adventure.stars.count(3) == 10 and restored.adventure.is_unlocked(9))
	_check("Personal bests and clean badges reload separately from Endless", restored.adventure.scores[0] == prior_level_best and restored.adventure.clean_clears.count(true) == 10)
	restored._open_adventure()
	_check("Level select displays saved clean badges", "CLEAN" in restored.adventure_slots[0].text)
	restored._return_home()
	_check("Endless best and selected skin survive an Adventure save", restored.best == 4299 and restored.selected_skin == 1 and restored.owned_skins.has(1))
	restored.play_button.pressed.emit()
	_check("Main Play still starts Endless", restored.running and restored.adventure_index == -1)
	var report := {"test_type": "adventure_world1", "runs_completed": 1, "passed": checks.size() - failures.size(),
		"failed": failures.size(), "checks": checks, "invariant_failures": failures, "clears": clears}
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file == null:
		printerr("Could not write Adventure report")
		quit(2)
		return
	file.store_string(JSON.stringify(report, "  "))
	file.close()
	quit(0 if failures.is_empty() else 1)
