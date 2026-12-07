extends "res://scripts/rewarded_ad_provider.gd"
## This adapter is inert unless the isolated Android debug build provides a
## native bridge. All reward decisions remain token-scoped in RewardedContinue.

var bridge: Object
var _reported_ready := false

func bind(native_bridge: Object) -> void:
	bridge = native_bridge
	_reported_ready = false

func is_ready() -> bool:
	return is_instance_valid(bridge) and bool(bridge.call("isRewardReady"))

func show_rewarded(request_id: int) -> bool:
	return is_instance_valid(bridge) and bool(bridge.call("showReward", request_id))

func poll() -> void:
	if not is_instance_valid(bridge):
		return
	var result: Variant = bridge.call("takeCompletion")
	if result is PackedInt32Array and result.size() == 2 and result[0] > 0 and result[1] in [0, 1]:
		finished.emit(result[0], result[1] == 1)
	var ready_now := is_ready()
	if ready_now != _reported_ready:
		_reported_ready = ready_now
		readiness_changed.emit()

func open_options() -> void:
	if is_instance_valid(bridge):
		bridge.call("openTestAdsOptions")

func privacy_status() -> int:
	return int(bridge.call("getPrivacyStatus")) if is_instance_valid(bridge) else 0
