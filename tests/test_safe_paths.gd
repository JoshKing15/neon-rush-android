extends SceneTree
## Deterministic reachability regression for Neon Rush v0.4.2.
## Run: godot --headless --path . --script res://tests/test_safe_paths.gd

const RUNS := 100
const ROWS_PER_RUN := 300

func _initialize() -> void:
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	if game_script == null:
		push_error("Could not load gameplay script")
		quit(1)
		return
	for seed_number in range(RUNS):
		var game: Variant = game_script.new()
		game.rng.seed = seed_number + 2026
		game.last_safe_lane = 1
		for row_number in range(ROWS_PER_RUN):
			# Cover easy, medium and hard tiers within every deterministic run.
			if row_number < 100:
				game.elapsed = 5.0
			elif row_number < 200:
				game.elapsed = 30.0
			else:
				game.elapsed = 70.0
			var prior_lane: int = game.last_safe_lane
			game.objects.clear()
			game._spawn_row()
			var planned_lane: int = game.last_safe_lane
			if planned_lane < 0 or planned_lane > 2 or absi(planned_lane - prior_lane) > 1:
				_fail("Unreachable lane transition", seed_number, row_number)
				return
			for obj in game.objects:
				if obj["kind"] == "block" and int(obj["lane"]) == planned_lane:
					_fail("Planned lane blocked", seed_number, row_number)
					return
		# A two-lane jump in one row must be rejected.
		var impossible: Array[int] = game._plan_safe_lanes(["XX."], 0)
		if not impossible.is_empty():
			_fail("Impossible one-step route accepted", seed_number, 0)
			return
		game.free()
	print("PASS: %d deterministic seeds x %d rows; planned routes remain reachable and clear" % [RUNS, ROWS_PER_RUN])
	quit(0)

func _fail(reason: String, seed_number: int, row_number: int) -> void:
	push_error("%s (seed %d, row %d)" % [reason, seed_number, row_number])
	quit(1)
