extends RefCounted
## Additive field in the existing profile; no migration or overwrite of old keys.
const Levels := preload("res://scripts/adventure_levels.gd")
var stars: Array[int] = []

func _init() -> void:
	stars.resize(Levels.LEVELS.size())
	stars.fill(0)

func load_stars(value: Variant) -> void:
	stars.fill(0)
	if not value is Array:
		return
	# Never unlock a later level from malformed or noncontiguous save data.
	for i in range(mini(value.size(), stars.size())):
		var raw: Variant = value[i]
		if not (raw is int or raw is float):
			break
		var saved := clampi(int(raw), 0, 3)
		if saved == 0:
			break
		stars[i] = saved

func is_unlocked(index: int) -> bool:
	return index >= 0 and index < stars.size() and (index == 0 or stars[index - 1] > 0)

func record_clear(index: int, rating: int) -> int:
	if not is_unlocked(index):
		return 0
	var gained := maxi(0, clampi(rating, 1, 3) - stars[index])
	stars[index] += gained
	return gained
