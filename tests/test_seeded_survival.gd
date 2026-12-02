extends SceneTree
# Run with Godot headless. Test profile writes are suppressed.
const RUNS := 100
const DURATION := 120.0
const DT := 1.0 / 60.0

class TestGame extends "res://scripts/game.gd":
	func _ready() -> void:
		_build_ui()
	func _save_profile() -> void:
		pass
	func _save_best() -> void:
		pass

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var failures := 0
	for seed_number in range(RUNS):
		var game := TestGame.new()
		root.add_child(game)
		game.set_process(false)
		game.rng.seed = seed_number + 2026
		game.fx_rng.seed = seed_number + 9000
		game.start_game()
		var cooldown := game.REACTION_SECONDS
		var previous_target_y := -10000.0
		var previous_target_lane := -1
		for frame in range(int(DURATION / DT)):
			var nearest_y := -10000.0
			var target_lane := game.lane
			for obj in game.objects:
				if obj["kind"] != "block":
					continue
				var y: float = obj["y"]
				if y <= game.PLAYER_Y + game.HIT_Y and y > nearest_y:
					nearest_y = y
					target_lane = int(obj["safe_lane"])
			# Do not leave a row while its collision band is active.
			# After it clears, wait a realistic reaction interval.
			if nearest_y < previous_target_y - 100.0 or target_lane != previous_target_lane:
				cooldown = game.REACTION_SECONDS
			previous_target_y = nearest_y
			previous_target_lane = target_lane
			cooldown = maxf(0.0, cooldown - DT)
			if nearest_y < game.PLAYER_Y - game.HIT_Y and cooldown <= 0.0 and game.lane != target_lane:
				game._step(1 if target_lane > game.lane else -1)
				cooldown = game.REACTION_SECONDS
			# Disable shield protection in this test so collisions cannot be hidden.
			game.shield_charges = 0
			game.invulnerable = 0.0
			game._process(DT)
			if game.game_over:
				failures += 1
				print(JSON.stringify({"seed": seed_number + 2026, "frame": frame, "classification": "collision_requires_analysis", "collision": game.last_collision, "bot_target": target_lane, "reaction_remaining": cooldown}))
				break
		game.free()
	print("Survival: %d/%d at %.0f seconds" % [RUNS - failures, RUNS, DURATION])
	quit(0 if failures == 0 else 1)
