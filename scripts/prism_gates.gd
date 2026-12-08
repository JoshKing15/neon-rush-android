extends RefCounted
## An optional bonus sequence; the middle is always clear during every gate.
const FIRST_AT := 18.0
const INTERVAL := 26.0
const TOKENS := 4
const BONUS := 800
const MIN_ROW_GAP := 0.40
const ROUTES := [
	["...", "Q.X", ".QX", "Q.X", "XQ.", "..."],
	["...", "X.Q", "XQ.", "X.Q", ".QX", "..."],
]
var next_at := FIRST_AT
var event_id := 0
var spawned := 0
var pending_rows := 0
var collected := 0
var completed := 0
var missed := false
var notice_until := 0.0

func reset() -> void:
	next_at = FIRST_AT
	event_id = 0
	spawned = 0
	pending_rows = 0
	collected = 0
	completed = 0
	missed = false
	notice_until = 0.0

func start_if_due(elapsed: float) -> Array[String]:
	var rows: Array[String] = []
	if elapsed < next_at:
		return rows
	rows.assign(ROUTES[event_id % ROUTES.size()])
	pending_rows = rows.size()
	event_id += 1
	next_at = elapsed + INTERVAL
	spawned = 0
	collected = 0
	missed = false
	notice_until = elapsed + 7.0
	return rows

func spawn_token(lane: int) -> Dictionary:
	spawned += 1
	return {"lane": lane, "y": -55.0, "kind": "prism_gate", "gate_id": event_id, "gate_token": spawned}

func miss(obj: Dictionary, elapsed: float) -> void:
	if int(obj.get("gate_id", 0)) != event_id or missed or collected == TOKENS:
		return
	missed = true
	notice_until = elapsed + 1.5

func touch(obj: Dictionary, elapsed: float) -> int:
	if event_id <= 0 or int(obj.get("gate_id", 0)) != event_id or missed or collected == TOKENS:
		return 0
	if int(obj.get("gate_token", 0)) != collected + 1:
		miss(obj, elapsed)
		return 0
	collected += 1
	if collected != TOKENS:
		return 0
	completed += 1
	notice_until = elapsed + 2.4
	return BONUS

func abandon(elapsed: float) -> void:
	pending_rows = 0
	# A continue clears the physical route in progress; never carry its tokens forward.
	missed = true
	notice_until = elapsed
