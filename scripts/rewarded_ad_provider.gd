extends RefCounted
## Platform adapters must normalize SDK callbacks into one terminal result.
## Only set earned if the SDK's reward callback fired for this exact ad.
signal readiness_changed
signal finished(request_id: int, earned: bool)

func is_ready() -> bool:
	return false

func show_rewarded(_request_id: int) -> bool:
	return false
