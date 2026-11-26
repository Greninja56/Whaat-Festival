extends PanelContainer

const MIN_DB := -40.0
const MAX_DB := 20.0
const DEFAULT_VOLUME := 0.4
const BUSES := ["Master", "Music"]

const BLUE := Color(0.35, 0.68, 0.95)
const BLUE_LIGHT := Color(0.65, 0.88, 1.0)
const NAVY := Color(0.04, 0.10, 0.22)

@onready var sliders := {
	"Master": %MasterSlider,
	"Music": %MusicSlider,
}
@onready var brightness_slider: HSlider = %BrightnessSlider


func _ready() -> void:
	for bus in BUSES:
		var sl: HSlider = sliders[bus]
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.01
		sl.value_changed.connect(_apply.bind(bus))
		_style_slider(sl)

	brightness_slider.min_value = 0.0
	brightness_slider.max_value = 1.0
	brightness_slider.step = 0.01
	brightness_slider.value_changed.connect(_on_brightness_changed)
	_style_slider(brightness_slider)

	%SettingsBack.pressed.connect(close)
	_style_panel()
	_style_button(%SettingsBack)

	_sync_sliders()
	visible = false


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	_sync_sliders()
	visible = true


func close() -> void:
	visible = false
	get_viewport().gui_release_focus()


func _apply(value: float, bus_name: String) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, lerpf(MIN_DB, MAX_DB, value))
	AudioServer.set_bus_mute(idx, value <= 0.001)


func _on_brightness_changed(v: float) -> void:
	Brightness.set_brightness(lerpf(0.5, 1.5, v))


# Match every slider to the current bus volumes and brightness
func _sync_sliders() -> void:
	for bus in BUSES:
		var idx := AudioServer.get_bus_index(bus)
		if idx == -1:
			continue
		var v := inverse_lerp(MIN_DB, MAX_DB, AudioServer.get_bus_volume_db(idx))
		(sliders[bus] as HSlider).set_value_no_signal(clampf(v, 0.0, 1.0))
	brightness_slider.set_value_no_signal(inverse_lerp(0.5, 1.5, Brightness.value))


# ---- Styling ----
func _style_panel() -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(NAVY.r, NAVY.g, NAVY.b, 0.9)
	s.set_border_width_all(2)
	s.border_color = BLUE
	s.set_corner_radius_all(2)
	s.set_content_margin_all(28)
	add_theme_stylebox_override("panel", s)


func _style_slider(sl: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.08, 0.14, 0.28)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var fill := StyleBoxFlat.new()
	fill.bg_color = BLUE
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	sl.add_theme_icon_override("grabber", _dot(18, BLUE_LIGHT))
	sl.add_theme_icon_override("grabber_highlight", _dot(22, Color.WHITE))


func _style_button(b: Button) -> void:
	var states := {
		"normal":  [Color(NAVY.r, NAVY.g, NAVY.b, 0.9), BLUE],
		"hover":   [Color(0.10, 0.28, 0.55, 0.95), BLUE_LIGHT],
		"pressed": [Color(0.03, 0.07, 0.15, 0.95), BLUE],
		"focus":   [Color(0.10, 0.28, 0.55, 0.95), BLUE_LIGHT],
	}
	for state in states:
		var s := StyleBoxFlat.new()
		s.bg_color = states[state][0]
		s.border_color = states[state][1]
		s.set_border_width_all(2)
		s.set_corner_radius_all(2)
		s.set_content_margin_all(10)
		if state == "hover" or state == "focus":
			s.shadow_color = Color(BLUE.r, BLUE.g, BLUE.b, 0.5)
			s.shadow_size = 8
		b.add_theme_stylebox_override(state, s)
	b.add_theme_color_override("font_color", BLUE_LIGHT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.custom_minimum_size = Vector2(180, 40)


func _dot(diameter: int, color: Color) -> ImageTexture:
	var img := Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
	var c := Vector2(diameter, diameter) * 0.5
	for x in diameter:
		for y in diameter:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			img.set_pixel(x, y, Color(color.r, color.g, color.b, clampf(c.x - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)
