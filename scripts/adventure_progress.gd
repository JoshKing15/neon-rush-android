extends RefCounted
## Additive field in the existing profile; no migration or overwrite of old keys.
const Levels := preload("res://scripts/adventure_levels.gd")
var stars: Array[int] = []
var scores: Array[int] = []
var clean_clears: Array[bool] = []

func _init() -> void:
	stars.resize(Levels.LEVELS.size())
	scores.resize(stars.size())
	clean_clears.resize(stars.size())
	load_stars([])

func load_stars(value: Variant) -> void:
	stars.fill(0)
	scores.fill(0)
	clean_clears.fill(false)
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

func load_records(score_values: Variant, clean_values: Variant) -> void:
	for i in range(stars.size()):
		if stars[i] <= 0:
			continue
		if score_values is Array and score_values.size() > i:
			var raw: Variant = score_values[i]
			if raw is int or (raw is float and is_finite(raw)):
				scores[i] = int(clampf(float(raw), 0.0, 9999999.0))
		if clean_values is Array and clean_values.size() > i:
			clean_clears[i] = clean_values[i] is bool and clean_values[i]

func record_result(index: int, score: int, clean: bool) -> Dictionary:
	if not is_unlocked(index) or stars[index] <= 0:
		return {"record": false, "clean": false}
	var bested := score > scores[index]
	var first_clean := clean and not clean_clears[index]
	scores[index] = clampi(maxi(scores[index], score), 0, 9999999)
	clean_clears[index] = clean_clears[index] or clean
	return {"record": bested, "clean": first_clean}

# Derive objectives from existing records so old profiles earn them immediately.
func district_summary() -> Dictionary:
	var cleared := 0
	var total := 0
	var clean := 0
	var missing_star := -1
	var missing_clean := -1
	for i in range(stars.size()):
		total += stars[i]
		if stars[i] > 0:
			cleared += 1
		if clean_clears[i]:
			clean += 1
		elif missing_clean < 0:
			missing_clean = i
		if stars[i] < 3 and missing_star < 0:
			missing_star = i
	var target := cleared
	var action := "NEXT"
	if cleared == stars.size():
		target = missing_star
		action = "3 STARS"
		if target < 0:
			target = missing_clean
			action = "CLEAN RUN"
	var objective := "DISTRICT MASTER"
	if target >= 0:
		objective = "%s  /  %02d  %s" % [action, target + 1, Levels.LEVELS[target]["name"]]
	return {"target": target, "objective": objective, "stats": "%d/%d levels   •   %d/%d stars   •   %d clean" %
		[cleared, stars.size(), total, 3 * stars.size(), clean]}
