extends SceneTree
const GAME := preload("res://scenes/main.tscn")
const Provider := preload("res://scripts/rewarded_ad_provider.gd")
const AndroidTestProvider := preload("res://scripts/android_rewarded_test_provider.gd")

class FakeNativeBridge extends RefCounted:
	var ready := false
	var available_result := PackedInt32Array()
	var request_id := 0
	var opened := 0
	func isRewardReady() -> bool:
		return ready
	func showReward(token: int) -> bool:
		if not ready:
			return false
		ready = false
		request_id = token
		return true
	func takeCompletion() -> PackedInt32Array:
		var result := available_result
		available_result = PackedInt32Array()
		return result
	func openTestAdsOptions() -> void:
		opened += 1
	func getPrivacyStatus() -> int:
		return 2


class FakeProvider extends Provider:
	var online := true
	var show_succeeds := true
	var last_request := 0

	func is_ready() -> bool:
		return online

	func show_rewarded(request_id: int) -> bool:
		last_request = request_id
		return show_succeeds

var failures: Array[String] = []
var checks: Array[Dictionary] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(label: String, ok: bool) -> void:
	print("REWARD %s: %s" % ["PASS" if ok else "FAIL", label])
	checks.append({"name": label, "passed": ok})
	if not ok:
		failures.append(label)

func _check_native_adapter(game: Node) -> void:
	var adapter := AndroidTestProvider.new()
	_check("Test adapter without a native bridge never exposes an ad", not adapter.is_ready() and not adapter.show_rewarded(1))
	var bridge := FakeNativeBridge.new()
	adapter.bind(bridge)
	game.rewarded_continue.set_provider(adapter)
	game.start_game()
	game._end_game()
	_check("Unavailable native test ad never disables normal Retry", not game.reward_button.visible and not game.play_button.disabled)
	adapter.open_options()
	_check("Privacy entry invokes the bridge without requesting a reward", bridge.opened == 1 and adapter.privacy_status() == 2 and bridge.request_id == 0)
	bridge.ready = true
	adapter.poll()
	_check("Readiness from native only exposes the opted-in second chance", game.reward_button.visible and game.game_over)
	game.reward_button.pressed.emit()
	_check("The native request carries the current attempt token", bridge.request_id > 0 and not game.reward_button.visible and not game.play_button.disabled)
	bridge.available_result = PackedInt32Array([bridge.request_id, 4])
	adapter.poll()
	_check("Malformed native result cannot award a continue", game.game_over and not game.continued)
	bridge.available_result = PackedInt32Array([bridge.request_id, 0])
	adapter.poll()
	_check("Native dismissal without earning preserves Retry", game.game_over and not game.continued and not game.play_button.disabled)
	bridge.ready = true
	adapter.poll()
	game.reward_button.pressed.emit()
	var previous := bridge.request_id
	game.play_button.pressed.emit()
	game._end_game()
	bridge.available_result = PackedInt32Array([previous, 1])
	adapter.poll()
	_check("Retry makes a late native reward stale", game.game_over and not game.continued)
	bridge.ready = true
	adapter.poll()
	game.reward_button.pressed.emit()
	bridge.available_result = PackedInt32Array([bridge.request_id, 1])
	adapter.poll()
	_check("A native earned result grants one continue to this attempt", game.running and game.continued)
	game._end_game()
	bridge.available_result = PackedInt32Array([bridge.request_id, 1])
	bridge.ready = true
	adapter.poll()
	_check("Native duplicate and later readiness cannot grant twice", game.game_over and not game.reward_button.visible)

func _run() -> void:
	var report_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--report="):
			report_path = arg.substr(9)
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file == null:
		printerr("Could not write reward report")
		quit(2)
		return
	var game = GAME.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.start_game()
	game._end_game()
	_check("No SDK provider means no ad button and no reward", not game.reward_button.visible and not game.rewarded_continue.request())
	var fake := FakeProvider.new()
	game.rewarded_continue.set_provider(fake)
	_check("Ready provider exposes opt-in after Endless game over", game.reward_button.visible)
	fake.online = false
	fake.readiness_changed.emit()
	_check("Offline or unavailable ad never blocks Retry", not game.reward_button.visible and not game.play_button.disabled)
	fake.online = true
	fake.show_succeeds = false
	fake.readiness_changed.emit()
	_check("Immediate show failure grants no continue", not game.rewarded_continue.request() and game.game_over)
	fake.show_succeeds = true
	game.reward_button.pressed.emit()
	var dismissed := fake.last_request
	_check("One in-flight ad suppresses duplicate requests", dismissed > 0 and not game.rewarded_continue.request())
	fake.finished.emit(dismissed, false)
	_check("Dismissal without a reward returns to Game Over", game.game_over and game.reward_button.visible)
	game.reward_button.pressed.emit()
	var stale := fake.last_request
	game.start_game()
	game._end_game()
	fake.finished.emit(stale, true)
	_check("Reward from another attempt is ignored", game.game_over and not game.continued)
	game.reward_button.pressed.emit()
	var earned := fake.last_request
	fake.finished.emit(earned, true)
	_check("Verified reward resumes the correct attempt", game.running and game.continued and not game.game_over)
	game._end_game()
	fake.finished.emit(earned, true)
	_check("Second death and duplicate callbacks cannot grant another continue", game.game_over and not game.reward_button.visible and not game.rewarded_continue.request())
	game.start_game(0)
	game._end_game()
	_check("Adventure never displays an ad continue", not game.reward_button.visible and not game.rewarded_continue.request())
	_check_native_adapter(game)
	file.store_string(JSON.stringify({"runs_completed": 1, "checks": checks, "passed": checks.size() - failures.size(), "failed": failures.size(), "invariant_failures": failures}, "  "))
	file.close()
	quit(0 if failures.is_empty() else 1)
