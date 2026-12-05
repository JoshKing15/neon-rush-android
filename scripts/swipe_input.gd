extends RefCounted
## One finger and one step per gesture, in viewport units (not raw device pixels).
const DISTANCE := 44.0
const DOMINANCE := 1.35
var finger := -1
var origin := Vector2.ZERO
var consumed := false

func begin(index: int, point: Vector2) -> void:
	if finger < 0:
		finger = index
		origin = point
		consumed = false

func drag(index: int, point: Vector2) -> int:
	if index != finger or consumed:
		return 0
	var travel := point - origin
	if absf(travel.y) >= DISTANCE and absf(travel.y) > absf(travel.x):
		# A vertical gesture cannot turn into an accidental sideways step.
		consumed = true
		return 0
	if absf(travel.x) < DISTANCE or absf(travel.x) < DOMINANCE * absf(travel.y):
		return 0
	consumed = true
	return -1 if travel.x < 0.0 else 1

func end(index: int) -> void:
	if index == finger:
		reset()

func reset() -> void:
	finger = -1
	consumed = false
