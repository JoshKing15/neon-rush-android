extends PanelContainer
## Audio preferences and auditioning for the level and boss music library.

signal closed
signal tones_mute_changed(muted: bool)
signal touch_style_changed(swipes: bool)
var content: VBoxContainer
var touch_choice: CheckButton

const PREFS := "user://neon_rush_audio.cfg"
const MUSIC_ROOT := "res://assets/audio/music/"
const EFFECT_ROOT := "res://assets/audio/sfx/"
const EFFECTS := ["crystal", "pickup", "impact", "menu", "near_miss"]

var music := AudioStreamPlayer.new()
var effects := AudioStreamPlayer.new()
var preferences := ConfigFile.new()
var tones_muted := false
var effects_muted := false
var music_muted := false
var active_track := ""
var preview_track := ""
var silent_qa := OS.get_environment("NEON_RUSH_QA_SILENT") == "1"

func _ready() -> void:
	hide()
	preferences.load(PREFS)
	tones_muted = bool(preferences.get_value("mute", "tones", false))
	effects_muted = bool(preferences.get_value("mute", "effects", false))
	music_muted = bool(preferences.get_value("mute", "music", false))
	add_child(music)
	music.volume_db = -17.0
	add_child(effects)
	effects.volume_db = -15.0
	effects.max_polyphony = 4
	_build_panel()

func stop_playback() -> void:
	music.stop()
	effects.stop()
	music.stream = null
	effects.stream = null

func play_level(number: int) -> void:
	_set_active_track("level", number)

func play_boss(number: int) -> void:
	_set_active_track("boss", number)

func _set_active_track(kind: String, number: int) -> void:
	if number < 1 or number > 10:
		return
	active_track = "%s_%02d" % [kind, number]
	_sync_music()

func _sync_music() -> void:
	var wanted := preview_track if not preview_track.is_empty() else active_track
	if silent_qa or wanted.is_empty() or music_muted:
		music.stop()
		return
	var path := MUSIC_ROOT + wanted + ".ogg"
	if music.playing and music.stream != null and music.stream.resource_path == path:
		return
	var track := load(path) as AudioStreamOggVorbis
	if track != null:
		track.loop = true
		music.stream = track
		music.play()

func play_effect(cue: String) -> void:
	if silent_qa or effects_muted or not EFFECTS.has(cue):
		return
	var sample := load(EFFECT_ROOT + cue + ".ogg") as AudioStream
	if sample != null:
		effects.stream = sample
		effects.play()

func set_muted(channel: String, muted: bool) -> void:
	match channel:
		"tones":
			tones_muted = muted
			tones_mute_changed.emit(muted)
		"effects":
			effects_muted = muted
			if muted:
				effects.stop()
		"music":
			music_muted = muted
			_sync_music()
		_:
			return
	preferences.set_value("mute", channel, muted)
	if preferences.save(PREFS) != OK:
		push_warning("Could not save Neon Rush audio preferences.")

func _build_panel() -> void:
	position = Vector2(30, 180)
	custom_minimum_size.x = 420
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("10152d")
	frame.border_color = Color("7572b4")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(20)
	frame.set_content_margin_all(22)
	add_theme_stylebox_override("panel", frame)
	var stack := VBoxContainer.new()
	content = stack
	stack.add_theme_constant_override("separation", 12)
	add_child(stack)
	var heading := Label.new()
	heading.text = "SETTINGS"
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", Color("73f8ff"))
	stack.add_child(heading)
	_add_toggle(stack, "Mute arcade tones", "tones", tones_muted)
	_add_toggle(stack, "Mute sound effects", "effects", effects_muted)
	var music_toggle := _add_toggle(stack, "Mute background music", "music", music_muted)
	var library := OptionButton.new()
	library.custom_minimum_size.y = 48
	for i in range(1, 11):
		library.add_item("Level %02d soundtrack" % i)
	for i in range(1, 11):
		library.add_item("Boss %02d soundtrack" % i)
	stack.add_child(library)
	var audition := Button.new()
	audition.text = "PREVIEW TRACK"
	audition.custom_minimum_size.y = 48
	audition.disabled = music_muted
	stack.add_child(audition)
	audition.pressed.connect(func() -> void:
		var index := library.selected
		preview_track = "level_%02d" % (index + 1) if index < 10 else "boss_%02d" % (index - 9)
		_sync_music())
	music_toggle.toggled.connect(func(muted: bool) -> void: audition.disabled = muted)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size.y = 48
	stack.add_child(back)
	back.pressed.connect(close_settings)

func add_touch_choice(enabled: bool) -> void:
	touch_choice = CheckButton.new()
	touch_choice.text = "Swipe instead of tapping"
	touch_choice.button_pressed = enabled
	touch_choice.custom_minimum_size.y = 44
	content.add_child(touch_choice)
	content.move_child(touch_choice, 1)
	touch_choice.toggled.connect(func(value: bool) -> void: touch_style_changed.emit(value))

func _add_toggle(stack: VBoxContainer, label: String, channel: String, pressed: bool) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = label
	toggle.button_pressed = pressed
	toggle.custom_minimum_size.y = 44
	toggle.toggled.connect(
		func(muted: bool) -> void:
			set_muted(channel, muted)
			play_effect("menu"))
	stack.add_child(toggle)
	return toggle

func close_settings() -> void:
	preview_track = ""
	hide()
	_sync_music()
	closed.emit()
