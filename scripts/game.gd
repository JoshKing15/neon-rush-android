extends Node2D
## Neon Rush v0.3 — gameplay polish, particles, procedural sound and feedback.
## Ads are intentionally NOT integrated in this prototype.

const WIDTH := 480.0
const HEIGHT := 854.0
const PLAYER_Y := 700.0
const LANES := [110.0, 240.0, 370.0]
const SAVE_PATH := "user://neon_rush.save"
const PROFILE_PATH := "user://neon_rush_profile_v1.json"
const SKIN_NAMES := ["CYAN", "VIOLET", "LIME", "SUNSET", "FROST", "EMBER"]
const SKIN_COLORS := [Color("38eaff"), Color("ba7aff"), Color("78ff8c"), Color("ff9959"), Color("b9f5ff"), Color("ff5275")]
const SKIN_COSTS := [0, 25, 50, 75, 100, 125]
const MISSION_TARGETS := [12, 120, 20]
const MISSION_REWARDS := [15, 20, 25]
const BG := Color("080d22")
const CYAN := Color("38eaff")
const PINK := Color("ff4386")
const GOLD := Color("ffe16b")
const HIT_Y := 35.0
const HIT_X := 44.0
const NEAR_X := 145.0
const MOVE_SPEED := 1800.0
const ROW_GAP := 190.0
const OVERDRIVE_DURATION := 6.0
const PHASE_DURATION := 4.0
const GEM_RUSH_DURATION := 8.0
const POWERUPS := ["shield", "magnet", "overdrive", "phase", "gem_rush"]
const PHASE_COLOR := Color("b391ff")
const GEM_RUSH_COLOR := Color("6effab")
const CRYSTAL_ROUTES := [[".RX", "R.X", ".RX"], ["XR.", "X.R", "XR."]]

# X blocks a lane, . leaves it open, C favors a crystal, and R marks a guaranteed route crystal.
# Rows are scheduled sequentially; a path must exist for one-step movement.
const EASY := [["X.."], [".X."], ["..X"], ["X.C"], ["C.X"]]
const MEDIUM := [["XX."], ["X.X"], [".XX"], ["X..", ".X."], ["..X", ".X."], [".X.", "X.."]]
const HARD := [["XX.", ".X.", "X.."], [".XX", "X..", "..X"], ["X.X", ".X.", "X.X"], ["..X", "X..", "..X"]]

var rng := RandomNumberGenerator.new()
var fx_rng := RandomNumberGenerator.new()
var last_collision: Dictionary = {}
var objects: Array[Dictionary] = []
var lane := 1
var player_x := 240.0
var elapsed := 0.0
var spawn_clock := 0.9
var score_fraction := 0.0
var score := 0
var best := 0
var crystals := 0
var combo := 0
var speed := 270.0
var running := false
var paused := false
var game_over := false
var continued := false
var invulnerable := 0.0
var last_hud := ""
var last_safe_lane := 1
var queued_rows: Array[String] = []
var sparks: Array[Dictionary] = []
var trails: Array[Dictionary] = []
var pulse := 0.0
var feedback := ""
var feedback_timer := 0.0
var combo_banner := ""
var combo_banner_time := 0.0
const AudioSettings := preload("res://scripts/audio_settings.gd")
var audio_settings: AudioSettings
var audio_button: Button
var sound_player: AudioStreamPlayer
var sound_stream: AudioStreamGeneratorPlayback
var closing := false
var wallet := 0
var owned_skins: Array[int] = [0]
var selected_skin := 0
var shield_charges := 0
var magnet_time := 0.0
var powerup_clock := 11.0
var overdrive_time := 0.0
var phase_time := 0.0
var gem_rush_time := 0.0
var next_crystal_route := 9.0
const PrismGates := preload("res://scripts/prism_gates.gd")
const GATE_TINT := Color("74edff")
var prism_gate := PrismGates.new()
var mission_day := ""
var mission_progress: Array[int] = [0, 0, 0]
var mission_claimed: Array[bool] = [false, false, false]
var mission_seconds := 0.0
var menu_mode := "main"
var mission_label: Label
var skin_preview: Label
var shop_button: Button
var next_skin_button: Button
var shop_index := 0
var hud: Label
var hint: Label
var swipe_enabled := false
var swipe := preload("res://scripts/swipe_input.gd").new()
var clear_cue_stamp := 0
var overlay: PanelContainer
var title_label: Label
var subtitle_label: Label
var play_button: Button
var replay_button: Button
var practice_button: Button
var practice_selected := false
var practice_active := false
var reward_button: Button
const AndroidRewardedTestProvider := preload("res://scripts/android_rewarded_test_provider.gd")
var android_test_provider: AndroidRewardedTestProvider
var ad_options_button: Button
var rewarded_continue := preload("res://scripts/rewarded_continue.gd").new()
var pause_button: Button
const AdventureLevels := preload("res://scripts/adventure_levels.gd")
const AdventureProgress := preload("res://scripts/adventure_progress.gd")
const STAR_GEM_BONUS := 3
const CRYSTAL_STREET_INDEX := 1
const TRAIL_TOKEN_COUNT := 3
const TRAIL_BONUS := 600
var trail_spawned := 0
var trail_collected := 0
var trail_missed := false
const LASER_COLOR := Color("f368ff")
const MOVER_COLOR := Color("ff9a56")
const MOVER_SETTLED_Y := 350.0
const DISTRICT_PALETTES := [
	Color("38eaff"), Color("ffd471"), Color("af8bff"), Color("66efdf"), Color("ff9a56"),
	Color("ef78ff"), Color("ac9cff"), Color("79f2ad"), Color("9ac2ff"), Color("ff679a"),
]
const ADVENTURE_CUE_DURATION := 1.8
const WARDEN_INDEX := 9
const WARDEN_PLATE_TINT := Color("ff94c5")
const WARDEN_BREAK_TIME := 0.65
const WARDEN_CUES := [
	["READ THE STRIPED LASER LANES", Color("f368ff")],
	["WATCH WHERE THE DRONES LAND", Color("ffaf67")],
	["LASERS AND DRONES TOGETHER", Color("ff729a")],
]
const DISTRICT_SKYLINE := [42.0, 74.0, 31.0, 62.0, 91.0, 52.0, 66.0, 36.0, 83.0]
var adventure := AdventureProgress.new()
var adventure_index := -1
var adventure_selection := 0
var adventure_chart: Array[Dictionary] = []
var adventure_row := 0
var adventure_pickups := 0
var adventure_hits := 0
var adventure_rows_cleared := 0
var adventure_section := ""
var adventure_phase := -1
var adventure_cue_until := 0.0
var adventure_track: Array[float] = []
var warden_wave_ends: Array[int] = []
var warden_broken := 0
var warden_break_left := 0.0
var warden_finishing := false
var adventure_button: Button
var adventure_back: Button
var adventure_grid: GridContainer
var adventure_slots: Array[Button] = []

func _ready() -> void:
	_configure_window_close.call_deferred()
	rng.randomize()
	fx_rng.randomize()
	_load_best()
	_load_profile()
	_build_ui()
	_setup_test_ads()
	_setup_audio()
	audio_settings.play_level(1)
	_return_home()

func _setup_test_ads() -> void:
	if not OS.has_feature("neon_test_ads") or not OS.is_debug_build() or not Engine.has_singleton("NeonRewardedTest"):
		return
	android_test_provider = AndroidRewardedTestProvider.new()
	android_test_provider.bind(Engine.get_singleton("NeonRewardedTest"))
	rewarded_continue.set_provider(android_test_provider)
	reward_button.text = "WATCH TEST AD  •  CONTINUE"
	ad_options_button = _secondary_button("ENABLE TEST ADS")
	ad_options_button.pressed.connect(android_test_provider.open_options)
	audio_settings.content.add_child(ad_options_button)
	audio_settings.content.move_child(ad_options_button, audio_settings.content.get_child_count() - 2)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(20, 18)
	hud.add_theme_font_size_override("font_size", 20)
	hud.add_theme_color_override("font_color", Color("c9faff"))
	var hud_font := SystemFont.new()
	hud_font.font_names = PackedStringArray(["Bahnschrift", "Roboto", "Noto Sans"])
	hud_font.font_weight = 700
	hud.add_theme_font_override("font", hud_font)
	var hud_card := StyleBoxFlat.new()
	hud_card.bg_color = Color("10152d")
	hud_card.border_color = Color("6661a4")
	hud_card.set_border_width_all(1)
	hud_card.border_width_left = 4
	hud_card.set_corner_radius_all(12)
	hud_card.set_content_margin_all(10)
	hud.add_theme_stylebox_override("normal", hud_card)
	layer.add_child(hud)

	hint = Label.new()
	hint.position = Vector2(20, 108)
	hint.size.x = 430
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", GOLD)
	layer.add_child(hint)

	pause_button = Button.new()
	pause_button.text = "II"
	pause_button.position = Vector2(405, 20)
	pause_button.custom_minimum_size = Vector2(64, 64)
	pause_button.add_theme_font_size_override("font_size", 24)
	pause_button.pressed.connect(_toggle_pause)
	pause_button.visible = false
	layer.add_child(pause_button)

	overlay = PanelContainer.new()
	overlay.position = Vector2(30, 190)
	overlay.custom_minimum_size = Vector2(420, 390)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("111c38")
	panel_style.border_color = CYAN.darkened(0.35)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(20)
	panel_style.content_margin_left = 20
	panel_style.content_margin_right = 20
	panel_style.content_margin_top = 24
	panel_style.content_margin_bottom = 24
	overlay.add_theme_stylebox_override("panel", panel_style)
	layer.add_child(overlay)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	overlay.add_child(stack)
	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 40)
	title_label.add_theme_color_override("font_color", CYAN)
	stack.add_child(title_label)
	subtitle_label = Label.new()
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_font_size_override("font_size", 20)
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(subtitle_label)
	skin_preview = Label.new()
	skin_preview.text = "●"
	skin_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skin_preview.add_theme_font_size_override("font_size", 64)
	skin_preview.visible = false
	stack.add_child(skin_preview)
	play_button = Button.new()
	play_button.custom_minimum_size.y = 64
	play_button.add_theme_font_size_override("font_size", 23)
	play_button.pressed.connect(_primary_action)
	stack.add_child(play_button)
	reward_button = Button.new()
	reward_button.text = "WATCH AN AD  •  CONTINUE"
	reward_button.disabled = true
	reward_button.visible = false
	reward_button.custom_minimum_size.y = 48
	reward_button.pressed.connect(rewarded_continue.request)
	rewarded_continue.availability_changed.connect(_refresh_reward_button)
	rewarded_continue.continue_earned.connect(_grant_rewarded_continue)
	stack.add_child(reward_button)
	mission_label = Label.new()
	mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_label.add_theme_font_size_override("font_size", 17)
	mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(mission_label)
	shop_button = Button.new()
	shop_button.text = "SKIN SHOP"
	shop_button.custom_minimum_size.y = 54
	shop_button.add_theme_font_size_override("font_size", 20)
	shop_button.pressed.connect(_open_shop)
	stack.add_child(shop_button)
	next_skin_button = Button.new()
	next_skin_button.text = "NEXT SKIN"
	next_skin_button.custom_minimum_size.y = 54
	next_skin_button.add_theme_font_size_override("font_size", 20)
	next_skin_button.pressed.connect(_next_skin)
	next_skin_button.visible = false
	stack.add_child(next_skin_button)
	var menu_visuals := preload("res://scripts/menu_visuals.gd").new()
	layer.add_child(menu_visuals)
	layer.move_child(menu_visuals, 0)
	menu_visuals.bind(overlay, title_label, hud, subtitle_label, mission_label,
		play_button, shop_button, next_skin_button)
	replay_button = _secondary_button("REPLAY LEVEL")
	replay_button.hide()
	replay_button.pressed.connect(_replay_cleared_level)
	stack.add_child(replay_button)
	stack.move_child(replay_button, play_button.get_index() + 1)
	audio_button = Button.new()
	audio_button.text = "SETTINGS  /  AUDIO & TOUCH"
	audio_button.custom_minimum_size.y = 42
	for state in ["normal", "hover", "pressed", "focus"]:
		audio_button.add_theme_stylebox_override(state, shop_button.get_theme_stylebox(state))
	audio_button.pressed.connect(_open_audio_settings)
	stack.add_child(audio_button)
	adventure_button = _secondary_button("ADVENTURE  /  NEON DISTRICT")
	adventure_button.pressed.connect(_open_adventure)
	stack.add_child(adventure_button)
	practice_button = _secondary_button("PRACTICE PRISM WARDEN")
	practice_button.hide()
	practice_button.pressed.connect(_show_adventure_briefing.bind(WARDEN_INDEX, true))
	stack.add_child(practice_button)
	adventure_back = _secondary_button("BACK")
	adventure_back.pressed.connect(_adventure_back_pressed)
	stack.add_child(adventure_back)
	adventure_grid = GridContainer.new()
	adventure_grid.columns = 2
	adventure_grid.add_theme_constant_override("h_separation", 10)
	adventure_grid.add_theme_constant_override("v_separation", 7)
	stack.add_child(adventure_grid)
	for i in range(AdventureLevels.LEVELS.size()):
		var slot := _secondary_button("")
		slot.custom_minimum_size.y = 48
		# Two-line map rows need compact padding, unlike the single-line shop buttons.
		# Keep full-size touch targets while fitting all ten stages and navigation.
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			var compact := slot.get_theme_stylebox(state).duplicate() as StyleBox
			compact.set_content_margin(SIDE_TOP, 6)
			compact.set_content_margin(SIDE_BOTTOM, 6)
			compact.set_content_margin(SIDE_LEFT, 8)
			compact.set_content_margin(SIDE_RIGHT, 8)
			slot.add_theme_stylebox_override(state, compact)
		slot.add_theme_font_size_override("font_size", 16)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.pressed.connect(_show_adventure_briefing.bind(i))
		adventure_grid.add_child(slot)
		adventure_slots.append(slot)
	stack.move_child(adventure_grid, play_button.get_index())
	stack.move_child(adventure_button, play_button.get_index() + 1)
	audio_settings = AudioSettings.new()
	layer.add_child(audio_settings)
	audio_settings.theme = overlay.theme
	audio_settings.add_touch_choice(swipe_enabled)
	audio_settings.touch_style_changed.connect(_set_swipe_enabled)
	audio_settings.closed.connect(func() -> void: overlay.show(); _refresh_reward_button())
	_refresh_hud()

func _secondary_button(label: String) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size.y = 48
	button.add_theme_font_size_override("font_size", 18)
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, shop_button.get_theme_stylebox(state))
	return button

func _return_home() -> void:
	practice_selected = false
	practice_active = false
	_reset_player_input()
	rewarded_continue.begin_run()
	running = false
	paused = false
	game_over = false
	adventure_index = -1
	objects.clear()
	audio_settings.play_level(1)
	_show_menu("NEON RUSH", _control_instruction() + "\nDodge blocks. Chain crystals and near-misses.", "PLAY ENDLESS")
	_refresh_hud()
	queue_redraw()

func _open_adventure() -> void:
	if running and not paused:
		return
	practice_selected = false
	practice_active = false
	_reset_player_input()
	rewarded_continue.begin_run()
	running = false
	paused = false
	game_over = false
	adventure_index = -1
	objects.clear()
	audio_settings.play_level(1)
	var district := adventure.district_summary()
	var description := "%s\n%s" % [district["stats"], district["objective"]]
	if adventure.stars[0] == 0:
		description = "Start with First Light to unlock level 2.\nCollect crystals to earn up to 3 stars."
	_show_menu("NEON DISTRICT", description, "MAIN MENU")
	menu_mode = "adventure_map"
	overlay.position = Vector2(30, 60)
	overlay.reset_size.call_deferred()
	shop_button.hide()
	audio_button.hide()
	mission_label.hide()
	adventure_button.hide()
	adventure_grid.show()
	practice_button.visible = _boss_practice_available()
	hud.hide()
	hint.hide()
	for i in range(adventure_slots.size()):
		var slot := adventure_slots[i]
		var name: String = AdventureLevels.LEVELS[i]["name"]
		slot.disabled = not adventure.is_unlocked(i)
		# Keep both a text cue and colour so the route is legible without colour.
		var recommended: bool = i == district["target"]
		slot.add_theme_color_override("font_color", CYAN if recommended else Color("e8fbff"))
		if recommended:
			name = "› " + name
		var progress_text := "%d / 3 stars" % adventure.stars[i]
		if adventure.clean_clears[i]:
			progress_text += "  •  CLEAN"
		slot.text = "%02d  %s\n%s" % [i + 1, name, "LOCKED" if slot.disabled else progress_text]
	_refresh_hud()
	queue_redraw()

func _boss_practice_available() -> bool:
	return OS.is_debug_build() and (OS.has_feature("neon_playtest") or OS.get_cmdline_user_args().has("--playtest"))

func _show_adventure_briefing(index: int, practice: bool = false) -> void:
	if practice and (index != WARDEN_INDEX or not _boss_practice_available()):
		return
	if not practice and not adventure.is_unlocked(index):
		return
	practice_selected = practice
	adventure_selection = index
	var level: Dictionary = AdventureLevels.LEVELS[index]
	var goals: Array = level["stars"]
	var tip: String = level["tip"]
	if index == 0 and swipe_enabled:
		tip = "Swipe left or right to move one lane. Follow the gold crystals."
	var replay := "BONUS BADGE: CLEAR WITHOUT TAKING A HIT"
	if adventure.stars[index] > 0:
		replay = "BEST SCORE: %d  •  %s" % [adventure.scores[index],
			"CLEAN CLEAR EARNED" if adventure.clean_clears[index] else "CLEAN CLEAR STILL OPEN"]
	_show_menu(str(level["name"]).to_upper(), "NEON DISTRICT  /  LEVEL %02d\n%s\n\n2 STARS: %d CRYSTALS   •   3 STARS: %d\n%s" %
		[index + 1, tip, goals[0], goals[1], replay], "START LEVEL")
	if practice:
		subtitle_label.text = "PREVIEW PRACTICE  /  NO PROGRESS SAVED\n\n%s" % tip
		play_button.text = "START PRACTICE"
	menu_mode = "adventure_brief"
	mission_label.hide()
	shop_button.hide()
	adventure_button.hide()
	audio_button.hide()
	hud.hide()
	hint.hide()
	adventure_back.show()

func _adventure_back_pressed() -> void:
	if adventure_index >= 0 or menu_mode == "adventure_brief":
		_open_adventure()
	else:
		_return_home()

func _set_swipe_enabled(enabled: bool) -> void:
	swipe_enabled = enabled
	swipe.reset()
	_save_profile()
	if menu_mode == "main" and not game_over and title_label.text == "NEON RUSH":
		subtitle_label.text = _control_instruction() + "\nDodge blocks. Chain crystals and near-misses."

func _control_instruction() -> String:
	return "SWIPE LEFT OR RIGHT TO STEP ONE LANE" if swipe_enabled else "TAP LEFT OR RIGHT TO STEP ONE LANE"

func _play_controls_hint() -> String:
	return "SWIPE LEFT / RIGHT • A / D" if swipe_enabled else "TAP LEFT / RIGHT • A / D"

func _reset_player_input() -> void:
	swipe.reset()
	clear_cue_stamp += 1

func _open_audio_settings() -> void:
	audio_settings.play_effect("menu")
	overlay.hide()
	audio_settings.show()

func _show_menu(heading: String, message: String, action: String) -> void:
	menu_mode = "pause" if paused else "main"
	overlay.position = Vector2(30, 190)
	overlay.reset_size.call_deferred()
	adventure_grid.hide()
	hud.show()
	hint.hide()
	adventure_back.visible = paused and adventure_index >= 0
	adventure_back.text = "LEVEL SELECT"
	adventure_button.visible = not paused
	adventure_button.text = "ADVENTURE  /  NEON DISTRICT"
	play_button.disabled = false
	mission_label.show()
	# Size the heading before changing its text. Otherwise the title screen
	# font can transiently inflate the next panel before MenuVisuals catches up.
	title_label.add_theme_font_size_override("font_size", 56 if heading == "NEON RUSH" else 40)
	title_label.text = heading
	subtitle_label.text = message
	mission_label.text = "" if practice_active else _mission_summary()
	skin_preview.visible = false
	shop_button.visible = not paused
	audio_button.visible = true
	next_skin_button.visible = false
	play_button.text = action
	overlay.visible = true
	pause_button.visible = false
	reward_button.visible = false
	replay_button.hide()
	practice_button.hide()

func _primary_action() -> void:
	if menu_mode == "shop":
		_shop_action()
	elif paused:
		_resume()
	elif menu_mode == "adventure_map":
		_return_home()
	elif menu_mode == "adventure_brief":
		start_game(adventure_selection, practice_selected)
	elif menu_mode == "adventure_clear":
		var next := adventure_index + 1
		if next < AdventureLevels.LEVELS.size():
			_show_adventure_briefing(next)
		else:
			_open_adventure()
	elif menu_mode == "adventure_retry":
		start_game(adventure_index, practice_active)
	else:
		start_game()

func _replay_cleared_level() -> void:
	if menu_mode == "adventure_clear" and adventure_index >= 0 and not running and not paused:
		start_game(adventure_index, practice_active)

func start_game(index: int = -1, practice: bool = false) -> void:
	if practice and (index != WARDEN_INDEX or not _boss_practice_available()):
		return
	if not practice and index != -1 and not adventure.is_unlocked(index):
		return
	practice_active = practice
	practice_selected = false
	_reset_player_input()
	rewarded_continue.begin_run()
	adventure_index = index
	adventure_row = 0
	adventure_rows_cleared = 0
	adventure_pickups = 0
	adventure_hits = 0
	adventure_track.clear()
	adventure_chart.clear()
	trail_spawned = 0
	trail_collected = 0
	trail_missed = false
	adventure_section = ""
	adventure_phase = -1
	adventure_cue_until = 0.0
	warden_wave_ends.clear()
	warden_broken = 0
	warden_break_left = 0.0
	warden_finishing = false
	if index < 0:
		audio_settings.play_level(1)
	else:
		adventure_chart = AdventureLevels.chart(index)
		if index == WARDEN_INDEX:
			for row in range(1, adventure_chart.size()):
				if int(adventure_chart[row]["section_start"]) >= 0:
					warden_wave_ends.append(row)
			warden_wave_ends.append(adventure_chart.size())
			audio_settings.play_boss(1)
		else:
			audio_settings.play_level(index + 1)
	lane = 1
	last_collision.clear()
	play_button.disabled = false
	player_x = LANES[lane]
	last_safe_lane = 1
	objects.clear()
	queued_rows.clear()
	sparks.clear()
	trails.clear()
	feedback = ""
	feedback_timer = 0.0
	combo_banner_time = 0.0
	shield_charges = 0
	magnet_time = 0.0
	powerup_clock = 11.0
	overdrive_time = 0.0
	phase_time = 0.0
	gem_rush_time = 0.0
	next_crystal_route = 9.0
	prism_gate.reset()
	mission_seconds = 0.0
	if not practice_active:
		_check_daily_reset()
	elapsed = 0.0
	spawn_clock = 0.9
	score_fraction = 0.0
	score = 0
	crystals = 0
	combo = 0
	speed = 270.0
	running = true
	paused = false
	game_over = false
	continued = false
	invulnerable = 0.0
	hint.text = _play_controls_hint()
	if adventure_index >= 0:
		hint.position = Vector2(25, 805)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		hint.position = Vector2(20, 108)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hint.visible = adventure_index != WARDEN_INDEX
	hud.show()
	replay_button.hide()
	practice_button.hide()
	overlay.visible = false
	pause_button.visible = true
	_refresh_hud()
	queue_redraw()

func _process(delta: float) -> void:
	if android_test_provider != null:
		android_test_provider.poll()
		var privacy_status := android_test_provider.privacy_status()
		ad_options_button.disabled = privacy_status == 1
		ad_options_button.text = "AD PRIVACY OPTIONS" if privacy_status == 2 else "ENABLE / RETRY TEST ADS"
	if not running or paused:
		return

	_animate_fx(delta)
	# Cap simulation delta to avoid collision tunnelling and huge resume jumps.
	var dt := minf(delta, 0.05)
	warden_break_left = maxf(0.0, warden_break_left - dt)
	# Give the last shatter a moment to land without moving hazards, changing
	# score, or delaying restart after a failed attempt.
	if warden_finishing:
		if warden_break_left <= 0.0:
			_clear_adventure()
		queue_redraw()
		return
	elapsed += dt
	invulnerable = maxf(0.0, invulnerable - dt)
	magnet_time = maxf(0.0, magnet_time - dt)
	overdrive_time = maxf(0.0, overdrive_time - dt)
	phase_time = maxf(0.0, phase_time - dt)
	gem_rush_time = maxf(0.0, gem_rush_time - dt)
	mission_seconds += dt
	if mission_seconds >= 1.0:
		var seconds := int(mission_seconds)
		mission_seconds -= float(seconds)
		_advance_mission(1, seconds)
	var previous_x := player_x
	player_x = move_toward(player_x, LANES[lane], MOVE_SPEED * dt)
	trails.append({"position": Vector2(player_x, PLAYER_Y), "life": 0.22})
	if trails.size() > 12:
		trails.pop_front()
	pulse += dt
	score_fraction += dt * (15.0 + float(mini(combo, 10)))
	var gained := int(floor(score_fraction))
	if gained > 0:
		score += gained
		score_fraction -= float(gained)

	if adventure_index < 0:
		# Endless remains uncapped; optional gates do not change the speed curve.
		speed = minf(680.0, 270.0 + elapsed * 7.0)
		spawn_clock -= dt
		if spawn_clock <= 0.0:
			var was_gate_row := _spawn_row()
			spawn_clock = maxf(ROW_GAP / speed, PrismGates.MIN_ROW_GAP) if was_gate_row else ROW_GAP / speed
		powerup_clock -= dt
		if powerup_clock <= 0.0:
			_spawn_powerup()
			powerup_clock = rng.randf_range(13.0, 19.0)
	else:
		speed = AdventureLevels.LEVELS[adventure_index]["speed"]
		_advance_adventure_chart(dt)

	for i in range(objects.size() - 1, -1, -1):
		var obj: Dictionary = objects[i]
		var previous_y: float = float(obj["y"])
		var next_y: float = previous_y + speed * dt
		obj["y"] = next_y
		var crosses := previous_y <= PLAYER_Y + HIT_Y and next_y >= PLAYER_Y - HIT_Y
		var dx := absf(player_x - LANES[int(obj["lane"])])
		var collision := _swept_hit(previous_x, player_x, previous_y, next_y, LANES[int(obj["lane"])])
		var hazard: bool = obj["kind"] in ["block", "mover", "laser"]
		if collision and hazard and phase_time > 0.0:
			_burst(Vector2(player_x, PLAYER_Y), PHASE_COLOR, 10)
			objects.remove_at(i)
			continue
		if collision and hazard and invulnerable <= 0.0:
			if adventure_index >= 0:
				adventure_hits += 1
			if shield_charges > 0:
				shield_charges -= 1
				invulnerable = 1.0
				_burst(Vector2(player_x, PLAYER_Y), CYAN, 20)
				_feedback("SHIELD SAVED YOU!")
				objects.remove_at(i)
				continue
			objects[i] = obj
			last_collision = {"kind": obj["kind"], "lane": int(obj["lane"]), "obstacle_y": next_y, "player_x": player_x, "previous_x": previous_x, "target_lane": lane, "speed": speed, "elapsed": elapsed}
			_end_game()
			break
		if crosses and obj["kind"] in POWERUPS and dx <= HIT_X:
			if obj["kind"] == "shield":
				shield_charges = 1
				_feedback("SHIELD READY")
			elif obj["kind"] == "magnet":
				magnet_time = 8.0
				_feedback("MAGNET 8 SECONDS")
			elif obj["kind"] == "overdrive":
				overdrive_time = OVERDRIVE_DURATION
				_feedback("OVERDRIVE: DOUBLE CRYSTAL POINTS")
			elif obj["kind"] == "phase":
				phase_time = PHASE_DURATION
				_feedback("PHASE: PASS THROUGH BLOCKS")
			else:
				gem_rush_time = GEM_RUSH_DURATION
				_feedback("GEM RUSH: DOUBLE GEMS")
			_burst(Vector2(player_x, PLAYER_Y), CYAN, 14)
			audio_settings.play_effect("pickup")
			_tone(820.0, 0.12)
			objects.remove_at(i)
			continue
		if obj["kind"] == "prism_gate":
			if crosses and dx <= HIT_X:
				var bonus := prism_gate.touch(obj, elapsed)
				if bonus > 0:
					score += bonus
					_burst(Vector2(player_x, PLAYER_Y), GATE_TINT, 24)
					_feedback("PRISM GATE +%d" % bonus)
					audio_settings.play_effect("pickup")
				objects.remove_at(i)
			elif next_y > PLAYER_Y + HIT_Y:
				prism_gate.miss(obj, elapsed)
				objects.remove_at(i)
			else:
				objects[i] = obj
			continue
		if obj["kind"] == "trail":
			if crosses and dx <= HIT_X:
				_collect_bonus_token(obj)
				objects.remove_at(i)
			elif next_y > PLAYER_Y + HIT_Y:
				trail_missed = true
				objects.remove_at(i)
			else:
				objects[i] = obj
			continue
		if crosses and obj["kind"] == "crystal" and (dx <= HIT_X or (magnet_time > 0.0 and dx <= 145.0)):
			var gems := 2 if gem_rush_time > 0.0 else 1
			crystals += gems
			if adventure_index >= 0:
				adventure_pickups += 1
			if not practice_active:
				wallet += gems
				_advance_mission(0, 1)
				_save_profile()
			combo += 1
			var crystal_points := 50 * mini(combo, 5)
			if overdrive_time > 0.0:
				crystal_points *= 2
			score += crystal_points
			hint.text = "CRYSTAL COMBO x%d" % mini(combo, 5)
			_burst(Vector2(LANES[int(obj["lane"])], PLAYER_Y), GOLD, 14)
			_feedback("+%d CRYSTAL" % crystal_points)
			audio_settings.play_effect("crystal")
			_combo_cue(660.0, 0.08)
			objects.remove_at(i)
			continue
		if previous_y <= PLAYER_Y and next_y > PLAYER_Y and hazard and not bool(obj.get("near", false)):
			if dx > HIT_X and dx <= NEAR_X:
				obj["near"] = true
				_advance_mission(2, 1)
				combo += 1
				score += 25 * mini(combo, 5)
				hint.text = "NEAR MISS! COMBO x%d" % mini(combo, 5)
				_burst(Vector2(LANES[int(obj["lane"])], PLAYER_Y), PINK, 6)
				_feedback("NEAR MISS +%d" % (25 * mini(combo, 5)))
				audio_settings.play_effect("near_miss")
				_combo_cue(480.0, 0.05)
		if next_y > HEIGHT + 70.0:
			objects.remove_at(i)
		else:
			objects[i] = obj

	if running and adventure_index == WARDEN_INDEX:
		_update_warden_armor()
	elif running and adventure_index >= 0 and adventure_rows_cleared == adventure_chart.size():
		_clear_adventure()
	_refresh_hud()
	queue_redraw()

func _advance_adventure_chart(dt: float) -> void:
	for i in range(adventure_track.size() - 1, -1, -1):
		adventure_track[i] += speed * dt
		if adventure_track[i] >= AdventureLevels.LAST_ROW_CLEAR_Y:
			adventure_track.remove_at(i)
			adventure_rows_cleared += 1
	spawn_clock -= dt
	if spawn_clock > 0.0 or adventure_row >= adventure_chart.size():
		return
	var row: Dictionary = adventure_chart[adventure_row]
	adventure_row += 1
	spawn_clock += AdventureLevels.gap_seconds(adventure_index)
	adventure_track.append(-55.0 + speed * dt)
	var cue: String = row["cue"]
	if not cue.is_empty():
		adventure_section = cue
		adventure_phase = row["section_start"]
		adventure_cue_until = elapsed + ADVENTURE_CUE_DURATION
		# The Warden uses a separate cue panel below the hit line, not floating
		# text over an incoming pattern.
		if adventure_index != WARDEN_INDEX and adventure_index != 0:
			_feedback(cue.to_upper())
		audio_settings.play_effect("pickup")
	var cells: String = row["cells"]
	for n in range(3):
		var marker := cells.substr(n, 1)
		var kind: String = {"X": "block", "M": "mover", "L": "laser", "C": "crystal", "S": "shield", "G": "magnet", "T": "trail"}.get(marker, "")
		if not kind.is_empty():
			var obj := {"lane": n, "y": -55.0, "kind": kind, "near": false, "route": marker == "C", "row": adventure_row}
			if marker == "T":
				trail_spawned += 1
				obj["trail_number"] = trail_spawned
			objects.append(obj)

func _collect_bonus_token(obj: Dictionary) -> void:
	# Bonus tokens are independent of gems, missions, stars, the magnet, and
	# campaign unlocks. Missing an early ring never awards a partial bonus.
	if trail_missed or trail_collected >= TRAIL_TOKEN_COUNT:
		return
	if int(obj["trail_number"]) != trail_collected + 1:
		trail_missed = true
		return
	trail_collected += 1
	var complete := trail_collected == TRAIL_TOKEN_COUNT
	_burst(Vector2(LANES[int(obj["lane"])], PLAYER_Y), GOLD, 24 if complete else 8)
	_tone(560.0 + 165.0 * trail_collected, 0.19 if complete else 0.09)
	if complete:
		score += TRAIL_BONUS
		_feedback("TRAIL COMPLETE +%d" % TRAIL_BONUS)

func _update_warden_armor() -> void:
	# Count cleared rows, not spawned rows. The next wave can already be
	# visible above the player while the previous wave is still dangerous.
	if warden_broken >= warden_wave_ends.size() or adventure_rows_cleared < warden_wave_ends[warden_broken]:
		return
	warden_broken += 1
	warden_break_left = WARDEN_BREAK_TIME
	_tone(250.0 - 45.0 * float(warden_broken), 0.14)
	if warden_broken == warden_wave_ends.size():
		warden_finishing = true
		swipe.reset()
		pause_button.hide()

func _clear_adventure() -> void:
	warden_finishing = false
	running = false
	swipe.reset()
	var rating := AdventureLevels.rating(adventure_index, adventure_pickups)
	if practice_active:
		_show_menu("WARDEN DOWN!", "PRACTICE  •  %d / 3 STARS\n%d CRYSTALS  •  SCORE %d\nNO PROGRESS SAVED" %
			[rating, adventure_pickups, score], "LEVEL SELECT")
		menu_mode = "adventure_clear"
		_adventure_result_buttons()
		_play_clear_cue(true, rating == 3)
		return
	var new_stars := adventure.record_clear(adventure_index, rating)
	var achievements := adventure.record_result(adventure_index, score, adventure_hits == 0)
	var bonus := new_stars * STAR_GEM_BONUS
	wallet += bonus
	_save_profile()
	var last_level := adventure_index == WARDEN_INDEX
	var level_name: String = AdventureLevels.LEVELS[adventure_index]["name"]
	var thresholds: Array = AdventureLevels.LEVELS[adventure_index]["stars"]
	var improvement := "PERFECT CLEAR" if rating == 3 else "NEXT STAR AT %d CRYSTALS" % int(thresholds[rating - 1])
	var clean_line := "CLEAN CLEAR BADGE EARNED" if achievements["clean"] else (
		"CLEAN RUN" if adventure_hits == 0 else "%d HIT(S)  •  TRY FOR A CLEAN CLEAR" % adventure_hits)
	var record := "NEW BEST" if achievements["record"] else "YOUR BEST: %d" % adventure.scores[adventure_index]
	_show_menu("WARDEN DOWN!" if last_level else "LEVEL CLEAR",
		"%s  •  %d / 3 STARS\n%d CRYSTALS  •  +%d STAR BONUS\n%s\nSCORE %d  •  %s\n%s" %
		[level_name.to_upper(), rating, adventure_pickups, bonus, improvement, score, record, clean_line],
		"LEVEL SELECT" if last_level else "NEXT LEVEL")
	if adventure_index == CRYSTAL_STREET_INDEX:
		subtitle_label.text += "\n" + ("BONUS TRAIL +%d POINTS" % TRAIL_BONUS if trail_collected == TRAIL_TOKEN_COUNT else "BONUS TRAIL: CHASE ALL THREE RINGS")
	menu_mode = "adventure_clear"
	_adventure_result_buttons()
	_play_clear_cue(last_level, rating == 3)

func _play_clear_cue(is_boss: bool, perfect: bool) -> void:
	if sound_stream == null or audio_settings.tones_muted:
		return
	var stamp := clear_cue_stamp
	var notes := [523.25, 659.25, 783.99]
	if is_boss or perfect:
		notes.append(1046.5)
	for note in notes:
		if closing or stamp != clear_cue_stamp or audio_settings.tones_muted:
			return
		_tone(note, 0.11)
		await get_tree().create_timer(0.10).timeout

func _adventure_result_buttons() -> void:
	mission_label.hide()
	shop_button.hide()
	adventure_button.hide()
	adventure_back.visible = play_button.text != "LEVEL SELECT"
	adventure_back.text = "LEVEL SELECT"
	replay_button.visible = menu_mode == "adventure_clear"

func _swept_hit(x0: float, x1: float, y0: float, y1: float, block_x: float) -> bool:
	if y1 < PLAYER_Y - HIT_Y or y0 > PLAYER_Y + HIT_Y:
		return false
	var dy := y1 - y0
	var enter := clampf((PLAYER_Y - HIT_Y - y0) / dy, 0.0, 1.0) if dy > 0.0 else 0.0
	var leave := clampf((PLAYER_Y + HIT_Y - y0) / dy, 0.0, 1.0) if dy > 0.0 else 1.0
	var xa := lerpf(x0, x1, enter)
	var xb := lerpf(x0, x1, leave)
	return minf(xa, xb) <= block_x + HIT_X and maxf(xa, xb) >= block_x - HIT_X

func _spawn_row() -> bool:
	if queued_rows.is_empty():
		var gate_rows := prism_gate.start_if_due(elapsed)
		if not gate_rows.is_empty():
			queued_rows.assign(gate_rows)
	if queued_rows.is_empty() and elapsed >= next_crystal_route:
		var route: Array = CRYSTAL_ROUTES[rng.randi_range(0, CRYSTAL_ROUTES.size() - 1)]
		queued_rows.assign(route)
		next_crystal_route = elapsed + 18.0
	if queued_rows.is_empty():
		var tier := 0
		if elapsed >= 60.0:
			tier = 2
		elif elapsed >= 25.0:
			tier = 1
		var patterns: Array = EASY if tier == 0 else (MEDIUM if tier == 1 else HARD)
		var candidates: Array = []
		for pattern in patterns:
			if _pattern_reachable(pattern, last_safe_lane):
				candidates.append(pattern)
		if candidates.is_empty():
			queued_rows.append("...")
		else:
			var selected: Array = candidates[rng.randi_range(0, candidates.size() - 1)]
			for row in selected:
				queued_rows.append(row)
	var row: String = queued_rows.pop_front()
	var is_gate_row := prism_gate.pending_rows > 0
	if is_gate_row:
		prism_gate.pending_rows -= 1
	var safe: Array[int] = []
	for n in range(3):
		if row.substr(n, 1) != "X":
			safe.append(n)
		else:
			objects.append({"lane": n, "y": -55.0, "kind": "block", "near": false})
	# Prefer reachable safe lane closest to previous planned path.
	var reachable: Array[int] = []
	for n in safe:
		if absi(n - last_safe_lane) <= 1 and _pattern_reachable(queued_rows, n):
			reachable.append(n)
	if not reachable.is_empty():
		last_safe_lane = reachable[rng.randi_range(0, reachable.size() - 1)]
	if row.contains("Q"):
		objects.append(prism_gate.spawn_token(row.find("Q")))
	elif row.contains("R"):
		objects.append({"lane": row.find("R"), "y": -55.0, "kind": "crystal", "route": true})
	elif not safe.is_empty():
		var crystal_lane: int = safe[rng.randi_range(0, safe.size() - 1)]
		if row.contains("C"):
			crystal_lane = row.find("C")
		if rng.randf() < 0.75:
			objects.append({"lane": crystal_lane, "y": -55.0, "kind": "crystal"})
	return is_gate_row

func _pattern_reachable(pattern: Array, initial_lane: int) -> bool:
	var reachable: Array[int] = [initial_lane]
	for row in pattern:
		var next_lanes: Array[int] = []
		for n in range(3):
			if row.substr(n, 1) == "X":
				continue
			for previous in reachable:
				if absi(n - previous) <= 1 and not next_lanes.has(n):
					next_lanes.append(n)
		if next_lanes.is_empty():
			return false
		reachable = next_lanes
	return true

func _adventure_crash_tip() -> String:
	match last_collision.get("kind", ""):
		"block":
			return "HIT A BLOCK\nPick an open lane one row ahead."
		"mover":
			return "HIT A MOVING BLOCK\nOrange chevrons show where it lands."
		"laser":
			return "HIT A LASER\nAvoid the striped lanes."
	return ""

func _end_game() -> void:
	running = false
	game_over = true
	combo = 0
	_burst(Vector2(player_x, PLAYER_Y), PINK, 25)
	audio_settings.play_effect("impact")
	_tone(150.0, 0.18)
	if adventure_index >= 0:
		if not practice_active:
			_save_profile()
		_show_menu("RUN ENDED", "%s\n%d%% COMPLETE  •  %d CRYSTALS" %
			[AdventureLevels.LEVELS[adventure_index]["name"].to_upper(),
			roundi(100.0 * adventure_rows_cleared / adventure_chart.size()), adventure_pickups], "RETRY LEVEL")
		var tip := _adventure_crash_tip()
		if not tip.is_empty():
			subtitle_label.text += "\n\n" + tip
		if practice_active:
			subtitle_label.text += "\nPRACTICE  •  NO PROGRESS SAVED"
			play_button.text = "RETRY PRACTICE"
		menu_mode = "adventure_retry"
		_adventure_result_buttons()
		return
	var previous_best := best
	var comparison := "%d POINTS TO TIE BEST" % (best - score)
	if score > previous_best:
		best = score
		_save_best()
		comparison = "NEW PERSONAL BEST"
	elif score == previous_best:
		comparison = "PERSONAL BEST MATCHED"
	_save_profile()
	var summary := "SCORE %d   BEST %d\n%s\nRUN CRYSTALS %d  BANK %d" % [score, best, comparison, crystals, wallet]
	if prism_gate.completed > 0:
		summary += "\nPRISM GATES CLEARED  %d" % prism_gate.completed
	_show_menu("GAME OVER", summary, "RETRY")
	rewarded_continue.set_eligible(not continued)
	play_button.disabled = false

func _refresh_hud() -> void:
	var value := "SCORE  %06d     BEST  %06d\nGEMS  %d    BANK  %d    COMBO  x%d\nSHIELD  %d     MAGNET  %.0fs" % [score, best, crystals, wallet, mini(combo, 5), shield_charges, magnet_time]
	if adventure_index >= 0:
		var thresholds: Array = AdventureLevels.LEVELS[adventure_index]["stars"]
		var mode_label := "PRACTICE" if practice_active else "LEVEL %02d" % (adventure_index + 1)
		value = "%s  •  %s\nCRYSTALS %d  /  ★★ %d  /  ★★★ %d\nSHIELD %d     MAGNET %.0fs" % [
			mode_label, AdventureLevels.LEVELS[adventure_index]["name"].to_upper(),
			adventure_pickups, thresholds[0], thresholds[1], shield_charges, magnet_time]
	if overdrive_time > 0.0:
		value += "  |  2X %.0fs" % ceilf(overdrive_time)
	if hud != null and value != last_hud:
		hud.text = value
		last_hud = value

func _toggle_pause() -> void:
	if paused:
		_resume()
	elif running:
		_pause()

func _pause() -> void:
	if not running or warden_finishing:
		return
	swipe.reset()
	paused = true
	var reminder := _play_controls_hint()
	if adventure_index >= 0:
		var goals: Array = AdventureLevels.LEVELS[adventure_index]["stars"]
		var goal := "Finish for 3 stars"
		for threshold in goals:
			if adventure_pickups < int(threshold):
				var remaining := int(threshold) - adventure_pickups
				goal = "%d more %s for the next star" % [remaining, "crystal" if remaining == 1 else "crystals"]
				break
		reminder = "%s  •  %d%%\n%s" % [AdventureLevels.LEVELS[adventure_index]["name"],
			int(100.0 * adventure_rows_cleared / adventure_chart.size()), goal]
		if practice_active:
			reminder = "PRACTICE  •  NO PROGRESS SAVED"
	_show_menu("PAUSED", reminder, "RESUME")

func _resume() -> void:
	swipe.reset()
	paused = false
	hint.text = _play_controls_hint()
	hint.visible = adventure_index != WARDEN_INDEX
	overlay.visible = false
	pause_button.visible = true

func _configure_window_close() -> void:
	if get_tree().current_scene == self:
		get_tree().auto_accept_quit = false

func _close_game() -> void:
	if closing:
		return
	closing = true
	set_process(false)
	set_process_input(false)
	set_process_unhandled_input(false)
	get_viewport().gui_disable_input = true
	audio_settings.stop_playback()
	sound_stream = null
	if is_instance_valid(sound_player):
		sound_player.stop()
		sound_player.stream = null
	# Let the audio mixer retire its playback objects while the tree is still alive.
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()

func _go_back(quit_from_home: bool = false) -> void:
	if audio_settings.visible:
		audio_settings.close_settings()
	elif paused:
		_resume()
	elif running:
		_pause()
	elif menu_mode in ["adventure_brief", "adventure_clear", "adventure_retry"]:
		_open_adventure()
	elif menu_mode != "main" or game_over:
		_return_home()
	elif quit_from_home:
		_close_game()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(audio_settings):
		_go_back(true)
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(audio_settings):
		_close_game()
		return
	# Mobile can lose application focus before the OS suspends it. Treat both
	# signals like window focus loss; never auto-resume on focus gain.
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if running and not paused:
			_pause()

func _input(event: InputEvent) -> void:
	# Release/cancellation can land over a UI button after a gesture began on
	# the track. Retire the gesture even if GUI later consumes this event.
	if event is InputEventScreenTouch and (not event.pressed or event.is_canceled()):
		swipe.end(event.index)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()
		get_viewport().set_input_as_handled()
		return
	if not running or paused:
		return
	if event.is_action_pressed("move_left"):
		_step(-1)
	elif event.is_action_pressed("move_right"):
		_step(1)
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		# The physical event already drives the game. Let GUI see mouse
		# emulation for buttons, but never count both streams for movement.
		return
	elif event is InputEventScreenTouch:
		if event.is_canceled() or not event.pressed:
			swipe.end(event.index)
		elif pause_button.visible and pause_button.get_global_rect().has_point(event.position):
			# On some devices this touch is followed by an emulated GUI click.
			# Reserve the control's hit box even if GUI did not consume the raw touch.
			return
		elif swipe_enabled:
			swipe.begin(event.index, event.position)
		else:
			_step(-1 if event.position.x < WIDTH * 0.5 else 1)
	elif event is InputEventScreenDrag and swipe_enabled:
		var direction := swipe.drag(event.index, event.position)
		if direction != 0:
			_step(direction)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_step(-1 if event.position.x < WIDTH * 0.5 else 1)

func _step(direction: int) -> void:
	if warden_finishing:
		return
	var old_lane := lane
	lane = clampi(lane + direction, 0, 2)
	if old_lane != lane:
		_burst(Vector2(player_x, PLAYER_Y), CYAN, 4)
		_tone(320.0, 0.03)

func _spawn_powerup() -> void:
	# Spawn only in a lane with no newly spawned obstacle; pickups are optional.
	var free_lanes: Array[int] = [0, 1, 2]
	for obj in objects:
		if absf(float(obj["y"]) + 55.0) < 80.0:
			free_lanes.erase(int(obj["lane"]))
	if free_lanes.is_empty():
		return
	var target: int = free_lanes[rng.randi_range(0, free_lanes.size() - 1)]
	objects.append({"lane": target, "y": -55.0, "kind": POWERUPS[rng.randi_range(0, POWERUPS.size() - 1)]})

func _setup_audio() -> void:
	if OS.get_environment("NEON_RUSH_QA_SILENT") == "1":
		return
	sound_player = AudioStreamPlayer.new()
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = 22050.0
	generator.buffer_length = 0.3
	sound_player.stream = generator
	sound_player.volume_db = -80.0 if audio_settings.tones_muted else -12.0
	audio_settings.tones_mute_changed.connect(func(muted: bool) -> void:
		sound_player.volume_db = -80.0 if muted else -12.0)
	add_child(sound_player)
	sound_player.play()
	sound_stream = sound_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _combo_cue(base_pitch: float, duration: float) -> void:
	var pitch := base_pitch + float(mini(combo, 5)) * 70.0
	if combo == 3 or combo == 5 or combo == 10:
		combo_banner = "MAX MULTIPLIER x5" if combo == 5 else "%d HIT STREAK" % combo
		combo_banner_time = 0.85
		_tone(pitch + 180.0, 0.15)
	else:
		_tone(pitch, duration)

func _tone(frequency: float, duration: float) -> void:
	if sound_stream == null or audio_settings.tones_muted:
		return
	var count := mini(int(duration * 22050.0), sound_stream.get_frames_available())
	for i in range(count):
		var t := float(i) / 22050.0
		var envelope := 1.0 - float(i) / float(maxi(count, 1))
		var value := sin(TAU * frequency * t) * envelope * 0.16
		sound_stream.push_frame(Vector2(value, value))

func _burst(origin: Vector2, tint: Color, count: int) -> void:
	for i in range(count):
		if sparks.size() >= 80:
			sparks.pop_front()
		var angle := fx_rng.randf_range(0.0, TAU)
		sparks.append({"position": origin, "velocity": Vector2(cos(angle), sin(angle)) * fx_rng.randf_range(65.0, 180.0), "life": 0.4, "color": tint})

func _feedback(message: String) -> void:
	feedback = message
	feedback_timer = 0.8

func _animate_fx(delta: float) -> void:
	var dt := minf(delta, 0.05)
	feedback_timer = maxf(0.0, feedback_timer - dt)
	combo_banner_time = maxf(0.0, combo_banner_time - dt)
	for i in range(sparks.size() - 1, -1, -1):
		var fx: Dictionary = sparks[i]
		fx["life"] = float(fx["life"]) - dt
		if float(fx["life"]) <= 0.0:
			sparks.remove_at(i)
		else:
			fx["position"] = Vector2(fx["position"]) + Vector2(fx["velocity"]) * dt
			sparks[i] = fx
	for i in range(trails.size() - 1, -1, -1):
		var fx: Dictionary = trails[i]
		fx["life"] = float(fx["life"]) - dt
		if float(fx["life"]) <= 0.0:
			trails.remove_at(i)
		else:
			trails[i] = fx
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(WIDTH, HEIGHT)), Color("08091c"))
	var district_tint := CYAN
	if adventure_index >= 0:
		district_tint = DISTRICT_PALETTES[adventure_index]
		_draw_district_edges(district_tint)
	for i in range(3):
		var x: float = LANES[i]
		var asphalt := Color("15203a") if i == lane else Color("10152c")
		draw_rect(Rect2(x - 65, 112, 130, HEIGHT - 112), asphalt)
		draw_line(Vector2(x, 112), Vector2(x, HEIGHT), Color("263b57"), 1.0)
	for x in [45.0, 175.0, 305.0, 435.0]:
		var outer: bool = x == 45.0 or x == 435.0
		var rail := Color("a17cff") if outer else Color("586284")
		if adventure_index >= 0 and outer:
			rail = district_tint
		draw_line(Vector2(x, 112), Vector2(x, HEIGHT), Color(rail, 0.15), 8.0)
		draw_line(Vector2(x, 112), Vector2(x, HEIGHT), Color(rail, 0.75), 1.0)
	var offset := fposmod(elapsed * speed * 0.28, 72.0)
	for y in range(60, 854, 72):
		var yy := float(y) + offset
		if yy > 115.0 and yy < HEIGHT:
			draw_line(Vector2(45, yy), Vector2(435, yy), Color("252d53"))
			for x in [32.0, 448.0]:
				draw_line(Vector2(x, yy), Vector2(x, yy + 12), Color("7362bd"), 2.0)
	draw_line(Vector2(46, PLAYER_Y), Vector2(434, PLAYER_Y), Color(CYAN, 0.18), 2.0)
	if running and adventure_index >= 0:
		_draw_adventure_status(district_tint)
	for fx in trails:
		var alpha := float(fx["life"]) / 0.22
		var intensity := float(mini(combo, 5)) / 5.0
		var trail_color := Color("38eaff").lerp(Color("a98aff"), intensity)
		draw_circle(Vector2(fx["position"]), (19.0 + intensity * 7.0) * alpha,
			Color(trail_color, alpha * (0.24 + intensity * 0.12)))
	draw_circle(Vector2(player_x, PLAYER_Y), 40.0 + sin(pulse * 9.0) * 2.0, Color(0.1, 0.9, 1.0, 0.13))
	draw_circle(Vector2(player_x, PLAYER_Y), 33.0, Color(0.23, 0.92, 1.0, 0.2))
	var orb_color: Color = SKIN_COLORS[selected_skin]
	var core := Vector2(player_x, PLAYER_Y)
	var rim := orb_color if invulnerable <= 0.0 else GOLD
	draw_circle(core, 23.0, Color("081626"))
	draw_arc(core, 22.0, 0.0, TAU, 40, rim, 3.0, true)
	draw_arc(core, 17.0, pulse * 3.2, pulse * 3.2 + PI, 28, Color(rim, 0.7), 2.0, true)
	draw_circle(core, 10.0, rim.lightened(0.45), true, -1.0, true)
	if shield_charges > 0:
		draw_circle(Vector2(player_x, PLAYER_Y), 48.0, Color(0.1, 0.9, 1.0, 0.09))
		draw_arc(Vector2(player_x, PLAYER_Y), 37.0, 0.0, TAU, 48, CYAN, 5.0)
		draw_arc(Vector2(player_x, PLAYER_Y), 43.0, 0.0, TAU, 48, Color(0.2, 0.9, 1.0, 0.4), 2.0)
	if magnet_time > 0.0:
		var magnet_tint := Color("ba7aff")
		draw_arc(Vector2(player_x, PLAYER_Y), 53.0, -PI * 0.8 + pulse * 1.6, PI * 0.8 + pulse * 1.6, 36, magnet_tint, 4.0)
		draw_arc(Vector2(player_x, PLAYER_Y), 59.0, PI * 0.2 - pulse * 1.6, PI * 1.4 - pulse * 1.6, 36, Color(0.73, 0.48, 1.0, 0.6), 3.0)
	if overdrive_time > 0.0:
		draw_arc(core, 30.0, pulse * 3.0, pulse * 3.0 + TAU * 0.85, 48, GOLD, 3.0, true)
	if phase_time > 0.0:
		draw_arc(core, 34.0, -pulse * 4.0, -pulse * 4.0 + PI * 1.6, 40, PHASE_COLOR, 3.0, true)
	if gem_rush_time > 0.0:
		draw_arc(core, 39.0, pulse * 2.0, pulse * 2.0 + PI * 1.5, 40, GEM_RUSH_COLOR, 3.0, true)
	if running and (phase_time > 0.0 or gem_rush_time > 0.0):
		draw_rect(Rect2(70, 797, 340, 34), Color("10152d"))
		if phase_time > 0.0:
			draw_string(ThemeDB.fallback_font, Vector2(70, 820), "PHASE  %ds" % ceili(phase_time),
				HORIZONTAL_ALIGNMENT_CENTER, 170, 16, PHASE_COLOR)
		if gem_rush_time > 0.0:
			draw_string(ThemeDB.fallback_font, Vector2(240, 820), "GEM RUSH  %ds" % ceili(gem_rush_time),
				HORIZONTAL_ALIGNMENT_CENTER, 170, 16, GEM_RUSH_COLOR)
	for obj in objects:
		var p := Vector2(LANES[int(obj["lane"])], float(obj["y"]))
		if obj["kind"] in ["phase", "gem_rush"]:
			var is_phase: bool = obj["kind"] == "phase"
			var color := PHASE_COLOR if is_phase else GEM_RUSH_COLOR
			draw_circle(p, 22.0, Color(color, 0.24))
			draw_arc(p, 19.0, 0.0, TAU, 32, color, 2.0, true)
			draw_string(ThemeDB.fallback_font, p + Vector2(-19, 6), "PH" if is_phase else "G+",
				HORIZONTAL_ALIGNMENT_CENTER, 38, 15, color)
		elif obj["kind"] == "overdrive":
			draw_circle(p, 22.0, Color(GOLD, 0.19))
			draw_arc(p, 19.0, 0.0, TAU, 32, GOLD, 2.0, true)
			draw_string(ThemeDB.fallback_font, p + Vector2(-16, 6), "2X",
				HORIZONTAL_ALIGNMENT_CENTER, 32, 15, GOLD)
		elif obj["kind"] == "shield" or obj["kind"] == "magnet":
			var tint: Color = CYAN if obj["kind"] == "shield" else Color("ad70ff")
			draw_circle(p, 23.0, Color(tint.r, tint.g, tint.b, 0.18))
			draw_arc(p, 17.0, 0.0, TAU, 24, tint, 4.0)
			draw_line(p + Vector2(-8, 0), p + Vector2(8, 0), tint, 3.0)
		elif obj["kind"] == "prism_gate":
			var live: bool = not prism_gate.missed
			var color := GATE_TINT if live else Color("71829d")
			draw_circle(p, 24.0, Color("0d253b"))
			draw_arc(p, 24.0, -PI * 0.78, PI * 0.78, 24, color, 3.0, true)
			draw_arc(p, 30.0, PI * 0.22, PI * 1.78, 24, Color(color, 0.4), 2.0, true)
			draw_string(ThemeDB.fallback_font, p + Vector2(-20.0, 7.0), str(obj["gate_token"]),
				HORIZONTAL_ALIGNMENT_CENTER, 40, 20, color)
		elif obj["kind"] == "trail":
			var ring := GOLD if not trail_missed else Color("a68b6d")
			draw_circle(p, 27.0, Color("21152d"), true, -1.0, true)
			draw_arc(p, 26.0, 0.0, TAU, 32, ring, 3.0, true)
			draw_arc(p, 21.0, 0.0, TAU, 32, Color(ring, 0.5), 1.0, true)
			draw_string(ThemeDB.fallback_font, p + Vector2(-22.0, 8.0), str(obj["trail_number"]),
				HORIZONTAL_ALIGNMENT_CENTER, 44, 21, ring)
		elif obj["kind"] == "laser":
			var warn := p.y < PLAYER_Y - 135.0
			var beam := LASER_COLOR if not warn else Color("c85bd1")
			var rect := Rect2(p - Vector2(45, 26), Vector2(90, 52))
			draw_rect(rect, Color(beam, 0.2 if warn else 0.45))
			draw_rect(rect, beam, false, 2.0)
			for x in [p.x - 26.0, p.x, p.x + 26.0]:
				draw_line(Vector2(x - 8.0, p.y + 12), Vector2(x + 8.0, p.y - 12),
					Color(beam, 0.7 if warn else 1.0), 3.0, true)
		elif obj["kind"] == "mover":
			var target: int = obj["lane"]
			var from := int(obj["row"]) % 2 if target == 1 else 1
			if target == 1 and from == 1:
				from = 2
			var progress := smoothstep(95.0, MOVER_SETTLED_Y, p.y)
			var moving := Vector2(lerpf(LANES[from], p.x, progress), p.y)
			if progress < 1.0:
				draw_rect(Rect2(p - Vector2(36, 26), Vector2(72, 52)), Color(MOVER_COLOR, 0.55), false, 2.0)
				draw_line(moving, p, Color(MOVER_COLOR, 0.45), 2.0, true)
			draw_rect(Rect2(moving - Vector2(34, 22), Vector2(68, 44)), Color("482734"))
			draw_rect(Rect2(moving - Vector2(34, 22), Vector2(68, 44)), MOVER_COLOR, false, 3.0)
			var direction := 1.0 if target > from else -1.0
			for offset_x in [-13.0, 5.0]:
				var q := moving + Vector2(offset_x, 0.0)
				draw_polyline(PackedVector2Array([q + Vector2(-6 * direction, -9), q + Vector2(4 * direction, 0), q + Vector2(-6 * direction, 9)]),
					MOVER_COLOR, 2.0, true)
		elif obj["kind"] == "block":
			var hazard := PackedVector2Array([p + Vector2(-24, -26), p + Vector2(24, -26),
				p + Vector2(33, -17), p + Vector2(33, 17), p + Vector2(24, 26),
				p + Vector2(-24, 26), p + Vector2(-33, 17), p + Vector2(-33, -17)])
			draw_rect(Rect2(p - Vector2(38, 31), Vector2(76, 62)), Color(PINK, 0.14))
			draw_colored_polygon(hazard, Color("43132e"))
			hazard.append(hazard[0])
			draw_polyline(hazard, PINK, 3.0, true)
			for stripe in [-14.0, 0.0, 14.0]:
				draw_line(p + Vector2(stripe - 6.0, 9), p + Vector2(stripe + 6.0, -9),
					Color("ff8ab0"), 3.0, true)
		else:
			if obj.get("route", false):
				draw_arc(p, 32.0, -PI, PI, 32, Color(CYAN, 0.75), 2.0, true)
			draw_circle(p, 29.0, Color(1.0, 0.85, 0.25, 0.12))
			var scale := 1.0 + 0.08 * sin(pulse * 8.0 + p.y * 0.03)
			var diamond := PackedVector2Array([p + Vector2(0, -23) * scale, p + Vector2(18, 0) * scale, p + Vector2(0, 23) * scale, p + Vector2(-18, 0) * scale])
			draw_colored_polygon(diamond, GOLD)
			draw_colored_polygon(PackedVector2Array([diamond[0], diamond[1], diamond[2], p]), Color("ffae41"))
	for fx in sparks:
		var alpha := float(fx["life"]) / 0.4
		var tint: Color = fx["color"]
		tint.a = alpha
		draw_circle(Vector2(fx["position"]), 3.0 + 2.0 * alpha, tint)
	if feedback_timer > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(100, PLAYER_Y - 80.0 - (0.8 - feedback_timer) * 30.0), feedback, HORIZONTAL_ALIGNMENT_CENTER, 280, 23, GOLD)
	if running and combo_banner_time > 0.0:
		var opacity := minf(combo_banner_time * 4.0, 1.0)
		draw_rect(Rect2(100, 144, 280, 36), Color(0.07, 0.09, 0.19, opacity * 0.94))
		draw_rect(Rect2(100, 144, 280, 36), Color(CYAN, opacity * 0.8), false, 1.0)
		draw_string(ThemeDB.fallback_font, Vector2(100, 169), combo_banner,
			HORIZONTAL_ALIGNMENT_CENTER, 280, 18, Color(CYAN, opacity))

	if running and adventure_index == WARDEN_INDEX:
		_draw_warden_armor()
	if running and adventure_index == CRYSTAL_STREET_INDEX:
		_draw_bonus_trail_status()
	if running and adventure_index < 0 and elapsed < prism_gate.notice_until:
		_draw_prism_gate_status()

func _draw_prism_gate_status() -> void:
	var tint := GATE_TINT
	var label := "PRISM GATE   %d / %d   •   +%d" % [prism_gate.collected, PrismGates.TOKENS, PrismGates.BONUS]
	if prism_gate.collected == 0:
		label = "OPTIONAL PRISM GATE  •  CHASE 4 RINGS"
	if prism_gate.missed:
		tint = Color("abb7d0")
		label = "OPTIONAL GATE MISSED  •  KEEP RUNNING"
	elif prism_gate.collected == PrismGates.TOKENS:
		label = "PRISM GATE COMPLETE   +%d" % PrismGates.BONUS
	var band := Rect2(50, 752, 380, 41)
	draw_rect(band, Color("102037"))
	draw_line(Vector2(50, 752), Vector2(430, 752), Color(tint, 0.65), 1.0, true)
	draw_string(ThemeDB.fallback_font, Vector2(50, 780), label,
		HORIZONTAL_ALIGNMENT_CENTER, 380, 17, tint)

func _draw_bonus_trail_status() -> void:
	var caption := "OPTIONAL BONUS TRAIL   %d / %d" % [trail_collected, TRAIL_TOKEN_COUNT]
	if trail_missed:
		caption = "BONUS TRAIL MISSED  •  KEEP GOING"
	elif trail_collected == TRAIL_TOKEN_COUNT:
		caption = "BONUS TRAIL COMPLETE  +%d POINTS" % TRAIL_BONUS
	draw_rect(Rect2(55, 829, 370, 25), Color("101226"))
	draw_string(ThemeDB.fallback_font, Vector2(55, 847), caption, HORIZONTAL_ALIGNMENT_CENTER, 370, 15,
		Color("b5a2b9") if trail_missed else GOLD)

func _draw_warden_armor() -> void:
	var panel := Rect2(55, 801, 370, 53)
	draw_rect(panel, Color("101226"))
	draw_line(Vector2(55, 801), Vector2(425, 801), Color(WARDEN_PLATE_TINT, 0.55), 1.0)
	var label := "WARDEN ARMOR   %d / 3" % (3 - warden_broken)
	if warden_finishing:
		label = "WARDEN DOWN"
	elif warden_break_left > 0.0:
		label = "PLATE SHATTERED   •   %d LEFT" % (3 - warden_broken)
	draw_string(ThemeDB.fallback_font, Vector2(55, 819), label, HORIZONTAL_ALIGNMENT_CENTER,
		370, 14, WARDEN_PLATE_TINT if warden_break_left <= 0.0 else GOLD)
	for p in range(3):
		var origin := Vector2(175.0 + 65.0 * p, 839.0)
		var intact := p >= warden_broken
		var plate := PackedVector2Array([origin + Vector2(-17, -6), origin + Vector2(0, -11),
			origin + Vector2(17, -6), origin + Vector2(12, 4), origin + Vector2(0, 9),
			origin + Vector2(-12, 4), origin + Vector2(-17, -6)])
		draw_colored_polygon(plate, Color("582b55") if intact else Color("22263b"))
		draw_polyline(plate, WARDEN_PLATE_TINT if intact else Color("586079"), 1.5, true)
		if intact:
			draw_line(origin + Vector2(-7, -1), origin + Vector2(7, -1), WARDEN_PLATE_TINT, 2.0, true)
		else:
			draw_line(origin + Vector2(-5, -4), origin + Vector2(5, 4), Color("8b91a8"), 1.5, true)
			draw_line(origin + Vector2(5, -4), origin + Vector2(-5, 4), Color("8b91a8"), 1.5, true)
		if p == warden_broken - 1 and warden_break_left > 0.0:
			var progress := 1.0 - warden_break_left / WARDEN_BREAK_TIME
			for shard in range(6):
				var side := -1.0 if shard < 3 else 1.0
				var v := Vector2(side * (9.0 + float(shard % 3) * 6.0), -2.0 - float(shard % 3) * 4.0)
				var pos := origin + v * (0.4 + progress * 1.45)
				draw_colored_polygon(PackedVector2Array([pos, pos + Vector2(4.0 * side, -3),
					pos + Vector2(6.0 * side, 3)]), Color(GOLD, 1.0 - progress))

func _draw_district_edges(tint: Color) -> void:
	# Decorative side walls stay outside the playable lanes and touch zones.
	for j in range(11):
		var y := 128.0 + j * 69.0 + fposmod(pulse * speed * 0.35, 69.0)
		var block_height: float = DISTRICT_SKYLINE[(j + 3 * adventure_index) % DISTRICT_SKYLINE.size()]
		for x in [4.0, 446.0]:
			draw_rect(Rect2(x, y, 30.0, block_height * 0.58), Color("131931").lerp(tint, 0.14))
			draw_line(Vector2(x + 3, y), Vector2(x + 27, y), Color(tint, 0.46), 2.0)
			for window in range(3):
				draw_rect(Rect2(x + 5 + 7 * window, y + 7, 3, 7), Color(tint, 0.24))

func _first_light_tip() -> String:
	if adventure_index != 0 or adventure_rows_cleared >= 3:
		return ""
	if adventure_pickups == 0 and adventure_rows_cleared == 0:
		return "FIRST CRYSTAL: START IN THE MIDDLE"
	return "FOLLOW THE GOLD CRYSTALS"

func _warden_cue_active() -> bool:
	return adventure_index == WARDEN_INDEX and \
		adventure_phase >= 0 and elapsed < adventure_cue_until

func _draw_adventure_status(tint: Color) -> void:
	var progress := float(adventure_rows_cleared) / float(adventure_chart.size())
	var caption := adventure_section if not adventure_section.is_empty() else "GET READY"
	var is_warden := adventure_index == WARDEN_INDEX
	if is_warden and adventure_phase >= 0:
		tint = WARDEN_CUES[adventure_phase][1]
		caption = "WAVE %d/3: %s" % [adventure_phase + 1, adventure_section.to_upper()]
	var coaching := _first_light_tip()
	if _warden_cue_active():
		var card := Rect2(55, 751, 370, 47)
		draw_rect(card, Color("101226"))
		draw_rect(card, tint, false, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(55, 771), caption,
			HORIZONTAL_ALIGNMENT_CENTER, 370, 17, tint)
		draw_string(ThemeDB.fallback_font, Vector2(55, 790), WARDEN_CUES[adventure_phase][0],
			HORIZONTAL_ALIGNMENT_CENTER, 370, 13, Color("e1fcff"))
	else:
		draw_rect(Rect2(60, 771, 360, 22), Color("10152d"))
		draw_rect(Rect2(60, 771, 360 * progress, 22), Color(tint, 0.24))
		draw_rect(Rect2(60, 771, 360, 22), Color(tint, 0.65), false, 1.0)
		var status := coaching if not coaching.is_empty() else "%s   %d%%" % [caption, roundi(100 * progress)]
		draw_string(ThemeDB.fallback_font, Vector2(60, 787), status,
			HORIZONTAL_ALIGNMENT_CENTER, 360, 14, Color("e1fcff"))
	if adventure_row == adventure_chart.size() and not adventure_track.is_empty():
		var last_y: float = adventure_track.back() - 52.0
		if last_y > 185.0:
			for tile in range(26):
				if tile % 2 == 0:
					draw_rect(Rect2(45 + tile * 15, last_y, 15, 5), Color(tint, 0.66))
				else:
					draw_rect(Rect2(45 + tile * 15, last_y + 5, 15, 5), Color(tint, 0.66))

func _check_daily_reset() -> void:
	var today := Time.get_date_string_from_system(false)
	if mission_day != today:
		mission_day = today
		mission_progress = [0, 0, 0]
		mission_claimed = [false, false, false]
		_save_profile()

func _advance_mission(index: int, amount: int) -> void:
	if practice_active:
		return
	_check_daily_reset()
	if mission_claimed[index]:
		return
	mission_progress[index] = mini(MISSION_TARGETS[index], mission_progress[index] + amount)
	if mission_progress[index] >= MISSION_TARGETS[index]:
		mission_claimed[index] = true
		wallet += MISSION_REWARDS[index]
		_feedback("DAILY MISSION +%d GEMS" % MISSION_REWARDS[index])
		_save_profile()

func _mission_summary() -> String:
	_check_daily_reset()
	return "DAILY MISSIONS  •  AUTO REWARDS\nGEMS  %d/%d   •   SURVIVE  %ds/%ds\nNEAR MISSES  %d/%d" % [mission_progress[0], MISSION_TARGETS[0], mission_progress[1], MISSION_TARGETS[1], mission_progress[2], MISSION_TARGETS[2]]

func _open_shop() -> void:
	if running or paused:
		return
	menu_mode = "shop"
	rewarded_continue.set_eligible(false)
	adventure_button.hide()
	adventure_back.hide()
	audio_button.visible = false
	shop_index = selected_skin
	shop_button.visible = false
	next_skin_button.visible = true
	mission_label.text = ""
	skin_preview.visible = true
	_update_shop()

func _next_skin() -> void:
	shop_index = (shop_index + 1) % SKIN_NAMES.size()
	_update_shop()

func _update_shop() -> void:
	var owned := owned_skins.has(shop_index)
	title_label.text = "NEON SHOP"
	subtitle_label.text = "%s ORB\nBANK: %d GEMS\n%s" % [SKIN_NAMES[shop_index], wallet, "OWNED" if owned else "COST: %d GEMS" % SKIN_COSTS[shop_index]]
	skin_preview.add_theme_color_override("font_color", SKIN_COLORS[shop_index])
	play_button.text = "EQUIP" if owned else "BUY"

func _shop_action() -> void:
	if owned_skins.has(shop_index):
		selected_skin = shop_index
		_save_profile()
		_show_menu("NEON RUSH", "SKIN EQUIPPED: %s" % SKIN_NAMES[selected_skin], "PLAY")
	elif wallet >= SKIN_COSTS[shop_index]:
		wallet -= SKIN_COSTS[shop_index]
		owned_skins.append(shop_index)
		selected_skin = shop_index
		_save_profile()
		_show_menu("NEON RUSH", "UNLOCKED: %s" % SKIN_NAMES[selected_skin], "PLAY")
	else:
		subtitle_label.text = "NOT ENOUGH GEMS\nBANK: %d / COST: %d" % [wallet, SKIN_COSTS[shop_index]]

func _save_profile() -> void:
	var profile := {"version": 1, "best": best, "wallet": wallet, "owned": owned_skins, "selected": selected_skin, "day": mission_day, "progress": mission_progress, "claimed": mission_claimed, "adventure_stars": adventure.stars,
		"adventure_scores": adventure.scores, "adventure_clean_clears": adventure.clean_clears,
		"swipe_enabled": swipe_enabled}
	var file := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(profile))

func _load_profile() -> void:
	if not FileAccess.file_exists(PROFILE_PATH):
		_check_daily_reset()
		return
	var file := FileAccess.open(PROFILE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return
	var profile: Dictionary = parsed
	var saved_input: Variant = profile.get("swipe_enabled", false)
	swipe_enabled = saved_input is bool and saved_input
	adventure.load_stars(profile.get("adventure_stars", []))
	adventure.load_records(profile.get("adventure_scores", []), profile.get("adventure_clean_clears", []))
	best = maxi(best, int(profile.get("best", 0)))
	wallet = maxi(0, int(profile.get("wallet", 0)))
	owned_skins = [0]
	for item in profile.get("owned", []):
		var index := int(item)
		if index >= 0 and index < SKIN_NAMES.size() and not owned_skins.has(index):
			owned_skins.append(index)
	selected_skin = int(profile.get("selected", 0))
	if not owned_skins.has(selected_skin):
		selected_skin = 0
	mission_day = str(profile.get("day", ""))
	var progress: Array = profile.get("progress", [])
	var claimed: Array = profile.get("claimed", [])
	for i in range(3):
		if i < progress.size():
			mission_progress[i] = clampi(int(progress[i]), 0, MISSION_TARGETS[i])
		if i < claimed.size():
			mission_claimed[i] = bool(claimed[i])
	_check_daily_reset()

func _save_best() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_32(best)

func _load_best() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			best = int(file.get_32())

func _refresh_reward_button() -> void:
	reward_button.visible = adventure_index < 0 and game_over and menu_mode == "main" and rewarded_continue.can_request()
	reward_button.disabled = not reward_button.visible

func _grant_rewarded_continue() -> void:
	# Only connected to the verified, current-request reward flow.
	if adventure_index >= 0 or not game_over or continued:
		return
	continued = true
	game_over = false
	running = true
	paused = false
	lane = 1
	player_x = LANES[lane]
	last_safe_lane = lane
	objects.clear()
	queued_rows.clear()
	prism_gate.abandon(elapsed)
	spawn_clock = 1.2
	invulnerable = 2.0
	hint.text = "SECOND CHANCE!"
	hint.show()
	overlay.visible = false
	pause_button.visible = true
