extends Node2D
## Presentation layer for the title screen. Existing controls own all navigation.

const STARS := preload("res://assets/menu/stars_0.png")
const INK := Color("06091a")
const ICE := Color("73f8ff")
const VIOLET := Color("a38aff")
const MUTED := Color("aabbd5")

var panel: PanelContainer
var heading: Label
var hud: Label
var time := 0.0
var title_active := false

func bind(menu: PanelContainer, title: Label, status: Label, subtitle: Label,
		missions: Label, primary: Button, shop: Button, next_skin: Button) -> void:
	panel = menu
	heading = title
	hud = status
	var display_font := SystemFont.new()
	display_font.font_names = PackedStringArray(["Bahnschrift", "Roboto", "Noto Sans"])
	display_font.font_weight = 700
	panel.theme = Theme.new()
	panel.theme.default_font = display_font
	panel.add_theme_stylebox_override("panel", _box(Color("10152d"), Color("434475"), 24, 22))
	heading.add_theme_color_override("font_color", Color("e1fcff"))
	heading.add_theme_color_override("font_shadow_color", Color("5267ff"))
	heading.add_theme_constant_override("shadow_offset_y", 3)
	subtitle.add_theme_color_override("font_color", MUTED)
	subtitle.add_theme_font_size_override("font_size", 16)
	missions.add_theme_color_override("font_color", Color("b1b8ff"))
	missions.add_theme_font_size_override("font_size", 15)
	for button in [primary, shop, next_skin]:
		var accent := ICE if button == primary else VIOLET
		var fill := Color("173c50") if button == primary else Color("181b38")
		button.add_theme_stylebox_override("normal", _box(fill, accent.darkened(0.35), 12))
		button.add_theme_stylebox_override("hover", _box(fill.lightened(0.15), accent, 12))
		button.add_theme_stylebox_override("pressed", _box(fill.lightened(0.25), accent, 12))
		button.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, Color.WHITE, 12))
		button.add_theme_color_override("font_color", Color("e8fbff"))
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_pressed_color", Color.WHITE)
	panel.visibility_changed.connect(_sync)
	_sync()

func _box(fill: Color, border: Color, radius: int, inset := 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(inset)
	if fill.a > 0.0:
		style.shadow_color = Color(border, 0.22)
		style.shadow_size = 8
	return style

func _sync() -> void:
	var on_title := panel.visible and heading.text == "NEON RUSH"
	if on_title != title_active:
		panel.modulate.a = 0.82 if on_title else 1.0
	title_active = on_title
	visible = on_title
	hud.position = Vector2(76, 724) if on_title else Vector2(20, 12)
	hud.add_theme_font_size_override("font_size", 16 if on_title else 20)
	heading.add_theme_font_size_override("font_size", 56 if on_title else 40)

func _process(delta: float) -> void:
	if title_active != (panel.visible and heading.text == "NEON RUSH"):
		_sync()
	if not title_active:
		return
	panel.modulate.a = move_toward(panel.modulate.a, 1.0, delta * 1.9)
	time += delta
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 854), INK)
	draw_texture_rect(STARS, Rect2(0, 0, 480, 854), false, Color(0.58, 0.63, 0.92))
	var horizon := Vector2(240, 605)
	var center := Vector2(240, 101)
	for radius in range(94, 15, -4):
		draw_circle(center, radius, Color(0.29, 0.22, 0.92, 0.021))
	for radius in [42.0, 52.0, 62.0]:
		draw_arc(center, radius, time * 0.55 + radius, time * 0.55 + radius + 2.45,
			44, Color(ICE, 0.35), 1.5, true)
	var emblem := PackedVector2Array([center + Vector2(10, -30), center + Vector2(-20, 5),
		center + Vector2(-3, 5), center + Vector2(-11, 30), center + Vector2(23, -8),
		center + Vector2(4, -8)])
	draw_colored_polygon(emblem, ICE)
	for x in range(-720, 1201, 120):
		draw_line(horizon, Vector2(x, 854), Color(VIOLET, 0.23), 1.0, true)
	for row in range(12):
		var depth := fposmod(row / 12.0 + time * 0.25, 1.0)
		var y := horizon.y + pow(depth, 2.4) * 249.0
		draw_line(Vector2(0, y), Vector2(480, y), Color(ICE, depth * 0.4), 1.0, true)
	for i in range(5):
		var y := 714.0 + i * 15.0
		var width := 25.0 + 15.0 * sin(time * 2.0 + i)
		draw_line(Vector2(34, y), Vector2(34 + width, y), Color(ICE, 0.5), 2.0, true)
		draw_line(Vector2(446 - width, y), Vector2(446, y), Color(VIOLET, 0.5), 2.0, true)
