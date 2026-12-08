extends SceneTree

const GAME := preload("res://scenes/main.tscn")
const Gates := preload("res://scripts/prism_gates.gd")
var game: Node
var failed: Array[String] = []
var passed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed.append(label)
	print("GATE %s: %s" % ["PASS" if ok else "FAIL", label])

func _play_gate(second: bool, chase: bool, dt: float) -> void:
	game.start_game()
	game.rng.seed = 71
	game.elapsed = 17.99
	if second:
		game.prism_gate.start_if_due(18.0)
		game.prism_gate.pending_rows = 0
		game.elapsed = 43.99
	game.spawn_clock = 0.0
	game.powerup_clock = 999.0
	var expected := 2 if second else 1
	var first_at: float = game.elapsed
	var picked := 0
	var credited := 0
	var token_lanes: Array[int] = []
	for _i in range(2200):
		if game.prism_gate.event_id == expected and game.queued_rows.is_empty():
			game.spawn_clock = 999.0
		if chase:
			var next_token: Dictionary = {}
			for obj in game.objects:
				if obj["kind"] == "prism_gate" and int(obj["gate_token"]) == picked + 1:
					next_token = obj
					break
			if not next_token.is_empty() and float(next_token["y"]) > 495.0 and game.lane != next_token["lane"]:
				game._step(signi(int(next_token["lane"]) - game.lane))
		var prior: int = game.prism_gate.completed
		var score: int = game.score
		var wallet: int = game.wallet
		var crystals: int = game.crystals
		game._process(dt)
		if game.prism_gate.collected > picked:
			token_lanes.append(game.lane)
			picked = game.prism_gate.collected
		if game.prism_gate.completed > prior:
			credited += 1
			_check(game.score - score >= Gates.BONUS and game.score - score < Gates.BONUS + 130
				and game.wallet == wallet and game.crystals == crystals, "Physical fourth token awards points, not gems")
		if not game.running or game.elapsed - first_at > 6.5:
			break
	var name := "%s at %dHz" % ["Right" if second else "Left", roundi(1.0 / dt)]
	_check(game.running and not game.game_over and game.shield_charges == 0, name + " is survivable without a shield")
	_check(game.prism_gate.event_id == expected and game.prism_gate.spawned == Gates.TOKENS, name + " spawns four rings")
	if chase:
		var route := [2, 1, 2, 1] if second else [0, 1, 0, 1]
		_check(token_lanes == route and credited == 1 and game.prism_gate.completed == 1, name + " can be completed by adjacent inputs")
		game._end_game()
		_check("PRISM GATES CLEARED  1" in game.subtitle_label.text, name + " records the collect goal on results")
		game.play_button.pressed.emit()
	else:
		_check(game.lane == 1 and game.prism_gate.missed and credited == 0, name + " can be ignored in the middle")
		game.start_game()
	_check(game.prism_gate.event_id == 0 and game.prism_gate.completed == 0
		and game.prism_gate.next_at == Gates.FIRST_AT, name + " resets on Retry")

func _run() -> void:
	var report := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--report="):
			report = arg.substr(9)
	if report.is_empty():
		quit(2)
		return
	game = GAME.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var state := Gates.new()
	_check(state.start_if_due(17.99).is_empty(), "No gate before the opening")
	var left := state.start_if_due(18.0)
	_check(left.size() == 6 and state.next_at == 44.0 and state.notice_until > 18.0, "First cue and next opportunity are scheduled")
	var ids: Array[Dictionary] = []
	for j in range(4):
		ids.append(state.spawn_token(j % 2))
	var payout := 0
	for j in range(4):
		payout += state.touch(ids[j], 21.0)
	_check(payout == Gates.BONUS and state.touch(ids[3], 22.0) == 0 and state.completed == 1,
		"Four ordered tokens award once, not twice")
	var right := state.start_if_due(44.0)
	_check(right != left and right.size() == 6 and state.completed == 1 and state.collected == 0,
		"Second gate mirrors and preserves the run tally")
	for rows in [left, right]:
		_check(rows.all(func(row): return row.substr(1, 1) != "X"), "Middle stays safe in each trace")
	_check(state.touch(ids[0], 45.0) == 0 and not state.missed and state.collected == 0, "Stale token is ignored")
	var new_first := state.spawn_token(2)
	var new_second := state.spawn_token(1)
	_check(state.touch(new_second, 46.0) == 0 and state.missed and state.touch(new_first, 46.1) == 0,
		"Skipping forfeits only the optional bonus")
	state.abandon(46.0)
	_check(state.pending_rows == 0 and state.notice_until == 46.0, "A continue abandons the cleared route")
	for dt in [0.05, 1.0 / 60.0]:
		_play_gate(false, true, dt)
		_play_gate(true, true, dt)
		_play_gate(false, false, dt)
	game.start_game()
	game.elapsed = 18.0
	game._spawn_row()
	_check(game.prism_gate.event_id == 1 and not game.queued_rows.is_empty(), "Pending gate exists before an Endless crash")
	game._end_game()
	game._grant_rewarded_continue()
	_check(game.running and game.continued and game.objects.is_empty() and game.queued_rows.is_empty()
		and game.prism_gate.pending_rows == 0, "A second chance clears the gate without a stale bonus")
	game.start_game(0)
	game.elapsed = 19.0
	game._process(0.05)
	_check(game.prism_gate.event_id == 0, "Adventure never schedules a Prism Gate")
	var file := FileAccess.open(report, FileAccess.WRITE)
	if file == null:
		quit(2)
		return
	file.store_string(JSON.stringify({"runs_completed": 1, "passed": passed, "failed": failed.size(), "invariant_failures": failed}, "  "))
	file.close()
	quit(0 if failed.is_empty() else 1)
