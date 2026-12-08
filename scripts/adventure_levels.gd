extends RefCounted
## Neon District charts. Each entry is a row read left to right:
## . clear, C crystal, X block, M moving block, L laser, S shield, G magnet, T bonus trail token.
## Movers land in the marked lane well before the hit line. Lasers occupy only
## marked lanes. All approaches share a minimum time between rows.

const MIN_GAP := 0.52
const FIRST_ROW_DELAY := 0.9
const LAST_ROW_CLEAR_Y := 792.0
const LEVELS := [
	{"name": "First Light", "tip": "Tap either side to move one lane. Follow the gold crystals.", "speed": 300.0, "gap": 233.0, "stars": [9, 16], "sections": [
		["Wake Up", ".C. X.C C.X .CX X.C X.C XC. XC. .CX .CX"],
		["Find Your Rhythm", "C.X C.X .CX X.C X.C .CX C.X .CX X.C .C."],
	]},
	{"name": "Crystal Street", "tip": "Optional: follow the three numbered gold rings for +600 points.", "speed": 350.0, "gap": 235.0, "stars": [13, 22], "sections": [
		["Gold Route", "C.X C.X CCX .CX XCC X.C .CC XC. CX. CTX TCX XTC"],
		["Cross Town", "X.C .CC .CX CX. C.X .CX XCC XC. CCX C.X .CX X.C XCC .C."],
	]},
	{"name": "Neon Traffic", "tip": "Read the next two rows. Double blocks leave one safe lane.", "speed": 400.0, "gap": 240.0, "stars": [13, 23], "sections": [
		["Rush Hour", ".CX CXX CCX XCX XCC XXC XCC XCX CCX CXX CCX .CX X.C"],
		["Green Light", "XXC XCC XCX CCX CXX CCX XCX XCC XXC XCC XCX CCX CXX .C."],
	]},
	{"name": "Shield Circuit", "tip": "Cyan shield pickups absorb one hit. A clean run is still possible.", "speed": 425.0, "gap": 245.0, "stars": [13, 23], "sections": [
		["Circuit Entry", "XSX XCX XCC XXC XCC XCX CCX CXX CCX XCX XCC XXC XCC XCX"],
		["Shield Relay", "CCX SXX CCX XCX XCC XXC XCC XCX CCX CXX CCX XCX XCC XXC XCC .C."],
	]},
	{"name": "Moving Shadows", "tip": "Orange blocks slide in from the side. Their chevrons mark where they'll land.", "speed": 445.0, "gap": 255.0, "stars": [28, 44], "sections": [
		["Side Shift", "XCM CMX CCX MCX XCC MXC XCC XCM CCX CMM CCX MCX XCC MXC"],
		["Shadow Run", "XCC XCM CCM CMX CCX XCM XCC XMC XCC XCM CCM CMM CCX MCX XCC XMC XCC .C."],
		["Shadow Sprint", "XMC XCM CMM CMX XCM XMC MXC XMC XCM CMM CMX XCM MXC XCM CMX CMM CCX XCM XCC XMC XCM CMM CMX .C."],
	]},
	{"name": "Laser Avenue", "tip": "Striped magenta panels warn you early. Aim for the open lane.", "speed": 465.0, "gap": 255.0, "stars": [29, 47], "sections": [
		["Power On", "LCL CC. CLL .CC LCL .CC LLC .CC LCL CC. CLL CC. LCL .CC LLC .CC"],
		["Grid Lock", "LCL CCX CLL CCX LCL XCC LLC XCC LCL CCM CLL CCX LCL XCC LLC XCC LCL .C."],
		["Blackout Lanes", "LCL CLL LCL LLC LCL CLL LCL LLC CC. CLL LCL LLC LCL CLL LCL LLC .CC LLC LCL CLL LCL LLC LCL .C."],
	]},
	{"name": "Magnetic Rush", "tip": "Violet magnets pull in adjacent crystals, not obstacles.", "speed": 490.0, "gap": 265.0, "stars": [34, 52], "sections": [
		["Magnet Line", "XGX CCC CCM CLL CCX XCM CCC XMC XCC LLC XCC XCM CCG CCM CMM CCM XCM"],
		["Gemfield", "CCC XCC LLC XCC LCL CCX CLL CCX XCM XCC XMC XCC XCM CCM CMX CCX XGX CCC .C."],
		["Polarity Shift", "LCL CMM CMX XCX MXC XMC XCL CLL LCL LLC XCX CMM CMX XCM MXC XMC LCL CLL LCL LLC XMC XCL CMM LCL LLC LCL .C."],
	]},
	{"name": "Velocity Zone", "tip": "The whole run is fast. Move early and read the open lanes.", "speed": 530.0, "gap": 280.0, "stars": [35, 57], "sections": [
		["Break the Limit", "XCM CCM CLL CCX XCM XCC XMC XCC LCL CCX CMM CCM XCM XCC LLC XCC LCL"],
		["Fast Lane", "CCM CMX CCX LCL XCC LLC XCC XCM CCM CLL CCM XCM XCC MXC XCC LCL CCX CLL CCX .C."],
		["Overdrive", "XMC XCL CMM LCL LLC XCX CLL XCX MXC XMC XCL CMM CMX XCL XMC LLC LCL CLL LCL LLC XMC XCL CMM CMX XCX MXC XMC XCL CLL LCL LLC XCX .C."],
	]},
	{"name": "Prism Approach", "tip": "Mix everything you've learned. Take the shield before the final sprint.", "speed": 565.0, "gap": 300.0, "stars": [38, 59], "sections": [
		["Outer Perimeter", "LCL CCX CMM CCX XCM XCC LLC XCC XCM CCX CLL CCX LCL XCC MXC XCC LCL CCX"],
		["Inner Perimeter", "XSX XCC XMC XCC LCL CCM CMX CCX CLL CCX LCL XCC LLC XCC XCM CCM CMM CCM LCL XCC .C."],
		["Prism Gauntlet", "LCL LLC XCX CMM CMX LCL LLC XMC XCL CLL LCL LLC XCX CMM XCX MXC XMC XCL CLL LCL LLC LCL CMM CMX XCX LLC LCL CLL LCL MXC XCX .C."],
	]},
	{"name": "Prism Warden", "tip": "Survive each wave to shatter an armor plate. Follow the gold crystals.", "speed": 590.0, "gap": 315.0, "stars": [24, 40], "sections": [
		["Prism Beam", "LCL XCC LLC XCC LCL CCX CLL CCX LCL XCC LLC XCC LCL .C."],
		["Mirror Drones", "XSX CCM CMM CCX XCM XCC MXC XCC XCM CCM CMX CCX XCM XCC XMC XCC .C."],
		["Overload", "LCL CCX CLL CCX XCM XCC LLC XCC LCL CCM CMM CCX LCL XCC LLC XCC LCL CCX CLL CCX LCL .C."],
	]},
]

static func chart(index: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var sections: Array = LEVELS[index]["sections"]
	for section_index in range(sections.size()):
		var section: Array = sections[section_index]
		var rows: PackedStringArray = section[1].split(" ", false)
		for i in range(rows.size()):
			result.append({"cells": rows[i], "cue": section[0] if i == 0 else "",
				"section_start": section_index if i == 0 else -1})
	return result

static func gap_seconds(index: int) -> float:
	var level: Dictionary = LEVELS[index]
	return maxf(MIN_GAP, float(level["gap"]) / float(level["speed"]))

static func rating(index: int, collected: int) -> int:
	var thresholds: Array = LEVELS[index]["stars"]
	return 3 if collected >= int(thresholds[1]) else (2 if collected >= int(thresholds[0]) else 1)
