extends Control

const LEADERBOARD_PATH := "user://leaderboard.json"
const MAX_ENTRIES := 10
const GAME_PATH := "res://main.tscn"

@onready var buttons: Control = %Buttons
@onready var panels: Array[Control] = [%LeaderPanel, %SettingsPanel]
@onready var leaderboard_text: Label = %LeaderboardText
@onready var pictures: Control = %Pictures
@export var type_speed := 45.0   # characters per second
var type_tween: Tween

var starting := false

const BLUE := Color(0.35, 0.68, 0.95)
const BLUE_LIGHT := Color(0.65, 0.88, 1.0)
const NAVY := Color(0.04, 0.10, 0.22)

func _ready() -> void:
	%Dial.confirmed.connect(_on_dial_confirmed)
	%LeaderboardBack.pressed.connect(_close)
	%SettingsPanel.visibility_changed.connect(func() -> void:
		if not %SettingsPanel.visible and not buttons.visible:
			_close())
	_close()
	_style_hud_button(%LeaderboardBack)
	%LeaderboardTitle.add_theme_color_override("font_color", Color.WHITE)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not buttons.visible:
		_close()

func _on_play() -> void:
	if starting:
		return
	starting = true

	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)

	var boot := BootSequence.new()
	layer.add_child(boot)
	boot.position = Vector2.ZERO
	boot.size = get_viewport_rect().size

	create_tween().tween_property(%Music, "volume_db", -40.0, 4.0)
	await boot.run()

	Esp.send("START")
	get_tree().change_scene_to_file(GAME_PATH)

func _open(panel: Control) -> void:
	buttons.visible = false
	pictures.visible = false
	for p in panels:
		p.visible = (p == panel)
	%LeaderboardBackground.visible = (panel == %LeaderPanel || panel == %SettingsPanel)
	%LeaderboardTitle.visible = (panel == %LeaderPanel)
	if panel == %LeaderPanel:
		leaderboard_text.text = _leaderboard()
		_type_out(leaderboard_text)


func _close() -> void:
	if type_tween:
		type_tween.kill()
	for p in panels:
		p.visible = false
	%LeaderboardBackground.visible = false
	%LeaderboardTitle.visible = false
	buttons.visible = true
	pictures.visible = true

func _leaderboard() -> String:
	var data: Array = []
	if FileAccess.file_exists(LEADERBOARD_PATH):
		var f := FileAccess.open(LEADERBOARD_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Array:
			data = parsed

	var lines: Array[String] = []
	for i in MAX_ENTRIES:
		if i < data.size() and data[i] is Dictionary:
			lines.append("%2d.  %-3s  %6d" % [i + 1, str(data[i].get("name", "???")).left(3), int(data[i].get("score", 0))])
		else:
			lines.append("%2d.  ---  %6d" % [i + 1, 0])
	return "\n".join(lines)
	
func _on_dial_confirmed(i: int) -> void:
	match i:
		0: _on_play()
		1: _open(%LeaderPanel)
		2: _open(%SettingsPanel)

func _type_out(lbl: Label) -> void:
	if type_tween:
		type_tween.kill()
	lbl.visible_characters = 0
	var total := lbl.text.length()
	type_tween = create_tween()
	type_tween.tween_property(lbl, "visible_characters", total, total / type_speed)

func _style_hud_button(b: Button) -> void:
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
	b.add_theme_color_override("font_pressed_color", BLUE)
	b.add_theme_font_size_override("font_size", 20)
	b.custom_minimum_size = Vector2(180, 40)
