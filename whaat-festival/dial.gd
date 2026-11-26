class_name Dial
extends Control

signal changed(index: int)      # a new stop was reached
signal confirmed(index: int)    # player clicked the knob or pressed Enter

@export var labels: PackedStringArray = ["PLAY", "LEADERBOARD", "SETTINGS"]
@export var start_index := 0
@export var sweep_deg := 240.0          # total turn from the left stop to the right stop
@export var radius := 90.0
@export var label_distance := 44.0

@export_group("Label text")
@export var label_font: Font                     # drag a .ttf here; empty = project default
@export var label_font_size := 22
@export var selected_color := Color(0.85, 0.7, 0.25)
@export var dim_color := Color(0.7, 0.7, 0.7, 0.8)

@export_group("Hint text")
@export var hint_font: Font
@export var hint_font_size := 14
@export var hint_color := Color(0.7, 0.7, 0.7, 0.8)

@export var knob_color := Color(0.55, 0.65, 0.3)
@export var rim_color := Color(0.85, 0.7, 0.25)
@export var pointer_color := Color.WHITE

@export var hint_text := "TURN TO SELECT  -  CLICK TO ENTER"

var index := 0
var angle := 0.0:                        # pointer angle in degrees, 0 = straight up
	set(v):
		angle = v
		queue_redraw()

var dragging := false
var drag_total := 0.0
var last_mouse_angle := 0.0
var tween: Tween


func _ready() -> void:
	custom_minimum_size = Vector2(
		2.0 * (radius + label_distance + 170.0),
		2.0 * (radius + label_distance + 30.0))
	index = clampi(start_index, 0, labels.size() - 1)
	angle = _stop_angle(index)


func _stop_angle(i: int) -> float:
	var half := sweep_deg * 0.5
	return lerpf(-half, half, float(i) / maxf(labels.size() - 1, 1))


func _draw() -> void:
	var c := size * 0.5
	var half := sweep_deg * 0.5
	var font: Font = label_font if label_font else get_theme_default_font()
	var hfont: Font = hint_font if hint_font else font

	# arc behind the labels
	draw_arc(c, radius + 14.0, deg_to_rad(-90.0 - half), deg_to_rad(-90.0 + half),
		48, Color(1, 1, 1, 0.25), 3.0, true)

	# stop ticks and labels
	for i in labels.size():
		var dir := Vector2.from_angle(deg_to_rad(-90.0 + _stop_angle(i)))
		draw_line(c + dir * (radius + 8.0), c + dir * (radius + 24.0),
			selected_color if i == index else dim_color, 3.0)
		var text := labels[i]
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size).x
		var p := c + dir * (radius + label_distance)
		if dir.x < -0.3:
			p.x -= w            # left stop: text extends away from the knob
		elif dir.x <= 0.3:
			p.x -= w * 0.5      # middle stop: centered
		p.y += label_font_size * 0.35
		draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size,
			selected_color if i == index else dim_color)

	# knob
	draw_circle(c, radius, knob_color)
	draw_circle(c, radius * 0.55, knob_color.darkened(0.25))
	draw_arc(c, radius, 0.0, TAU, 64, rim_color, 4.0, true)
	var pdir := Vector2.from_angle(deg_to_rad(-90.0 + angle))
	draw_line(c + pdir * radius * 0.2, c + pdir * (radius - 8.0), pointer_color, 6.0, true)
	draw_circle(c, 7.0, rim_color)

	# hint
	var hw := hfont.get_string_size(hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, hint_font_size).x
	draw_string(hfont, Vector2(c.x - hw * 0.5, c.y + radius + 40.0), hint_text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, hint_font_size, hint_color)


func _gui_input(event: InputEvent) -> void:
	var c := size * 0.5
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and event.position.distance_to(c) <= radius + 12.0:
				dragging = true
				drag_total = 0.0
				if tween:
					tween.kill()
				last_mouse_angle = _mouse_angle(event.position)
			elif not event.pressed and dragging:
				dragging = false
				_tween_to(_stop_angle(index))
				if drag_total < 4.0:             # a click, not a turn
					confirmed.emit(index)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_step(-1)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_step(1)
	elif event is InputEventMouseMotion and dragging:
		var a := _mouse_angle(event.position)
		var d := wrapf(a - last_mouse_angle, -180.0, 180.0)   # no jump at the bottom
		last_mouse_angle = a
		drag_total += absf(d)
		var half := sweep_deg * 0.5
		angle = clampf(angle + d, -half, half)
		_update_index()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_left"):
		_step(-1)
	elif event.is_action_pressed("ui_right"):
		_step(1)
	elif event.is_action_pressed("ui_accept"):
		confirmed.emit(index)


func _mouse_angle(pos: Vector2) -> float:
	var v := pos - size * 0.5
	return rad_to_deg(atan2(v.x, -v.y))      # degrees clockwise from straight up


func _update_index() -> void:
	var half := sweep_deg * 0.5
	var i := roundi(inverse_lerp(-half, half, angle) * (labels.size() - 1))
	if i != index:
		index = i
		changed.emit(index)


func _step(dir: int) -> void:
	var i := clampi(index + dir, 0, labels.size() - 1)
	if i == index:
		return
	index = i
	changed.emit(index)
	_tween_to(_stop_angle(index))


func _tween_to(target: float) -> void:
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "angle", target, 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
