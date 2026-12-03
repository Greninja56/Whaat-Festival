extends Node2D

const SAVE_PATH := "user://leaderboard.json"
const MAX_ENTRIES := 10
const MENU_PATH := "res://main_menu.tscn"
const NAME_LENGTH := 3

@export_group("Scenes")
@export var enemy_scene: PackedScene
@export var heavy_scene: PackedScene
@export var cloaked_scene: PackedScene
@export var mini_ship_scene: PackedScene
@export var heal_ship_scene: PackedScene

@export_group("Spawning")
@export_range(0.0, 1.0) var heavy_chance := 0.3
@export_range(0.0, 1.0) var cloaked_chance := 0.15
@export var spawn_start := 8.0
@export var spawn_min := 0.8
@export var spawn_ramp := 0.01
@export var base_hp := 3
@export var enemy_speed := 50.0
@export var heavy_speed_mult := 0.45
@export var heavy_hp_mult := 5
@export var cloaked_speed_mult := 0.75
@export var cloaked_hp_mult := 1
@export var heal_spawn_min := 40.0
@export var heal_spawn_max := 60.0

@export_group("Shields")
@export var shield_start_time := 180.0
@export var shield_ramp_time := 300.0
@export_range(0.0, 1.0) var shield_chance_start := 0.15
@export_range(0.0, 1.0) var shield_chance_max := 0.6
@export var shield_hp := 6.0

@export_group("Player")
@export var max_lives := 50
@export var enemy_damage := 2
@export var oxygen_tick := 1.0
@export var oxygen_damage := 1
@export var shield_damage_mult := 1.5

@export_group("Mini Ships")
@export var ship_cost := 1
@export var ship_margin := 40.0
@export var center_gap := 120.0
@export var station_y := 0.8

@export_group("Rewards")
@export var coin_normal := 0.5
@export var coin_heavy := 1.0
@export var coin_cloaked := 0.75
@export var score_normal := 10
@export var score_heavy := 30
@export var score_cloaked := 50
@export var score_fix := 70
@export var token_time := 0.6
@export var token_size := 6.0
@export var token_color := Color(1.0, 0.85, 0.2)

@export_group("Screen Effects")
@export var shake_max_offset := 14.0
@export var shake_decay := 2.5       

var status_layer: CanvasLayer
var status_dot_style: StyleBoxFlat
var status_label: Label

@export_group("Game Over")
@export var death_blasts := 70
@export var death_blast_gap := 0.03
@export var static_delay := 0.1
@export var banner_text := "GAME OVER"
@export var banner_font: Font            # optional: drag your title font here
@export var banner_size := 200
@export var banner_color := Color(0.4, 0.75, 1.0)
@export var banner_fade_in := 0.5
@export var banner_hold := 1.2
@export var banner_fade_out := 0.5

const BLUE := Color(0.35, 0.68, 0.95)
const BLUE_LIGHT := Color(0.65, 0.88, 1.0)
const NAVY := Color(0.04, 0.10, 0.22)

@export_group("Low Health")
@export_range(0.05, 1.0) var low_health_threshold := 0.3   # fraction of max lives
@export var low_pulse_speed := 9.0
@export var low_color_bright := Color("ff0024ff")
@export var low_color_dark := Color(0.302, 0.71, 0.0, 1.0)
@export var low_scale_pulse := 0.06

var lives_fill: StyleBoxFlat
var lives_fill_normal := Color(0.2, 0.8, 0.2)

@onready var ship: TextureRect = $Ship

var elapsed := 0.0
var lives := 0
var currency := 5.0
var score := 0
var game_over := false
var results_ready := false
var entering_name := false
var leaderboard: Array = []

var heal_timer := 0.0
var next_side_left := true
var shake_trauma := 0.0

var oxygen_active := false
var oxygen_tick_timer := 0.0
var shield_active := false
var power_active := false
var hangar_disabled := false

@onready var turret: Turret = %Turret
@onready var camera: Camera2D = %ScreenShake
@onready var bg: TextureRect = %Background
@onready var spawn_timer: Timer = %SpawnTimer
@onready var hangar_left: Marker2D = %HangarLeft
@onready var hangar_right: Marker2D = %HangarRight

@onready var hud: CanvasLayer = %HUD
@onready var lives_bar: ProgressBar = %LivesBar
@onready var currency_label: Label = %CurrencyLabel
@onready var score_label: Label = %ScoreLabel
@onready var sonar_bar: ProgressBar = %SonarBar
@onready var reload_bars: Array[ProgressBar] = [%ReloadNormal, %ReloadHeavy]

@onready var game_over_label: Label = %GameOver
@onready var leaderboard_label: Label = %Leaderboard
@onready var name_entry: LineEdit = %EnterName
@onready var menu_button: Button = %MainMenuButton
@onready var static_rect: ColorRect = %StaticRect

@onready var settings_panel: PanelContainer = %SettingsPanel
@onready var settings_button: Button = %SettingsButton

@onready var music: AudioStreamPlayer2D = %Music
@onready var cloaked_sound: AudioStreamPlayer2D = %CloakedSpawn
@onready var die_sound: AudioStreamPlayer2D = %EnemyDies
@onready var oxygen_sound: AudioStreamPlayer2D = %OxygenAlarm
@onready var overheat_sound: AudioStreamPlayer2D = %OverheatAlarm
@onready var power_sound: AudioStreamPlayer2D = %PowerDown
@onready var shield_sound: AudioStreamPlayer2D = %ShieldDown
@onready var hangar_sound: AudioStreamPlayer2D = %HangarDown
@onready var game_over_sound: AudioStreamPlayer2D = %GameOverSound
@onready var heal_sound: AudioStreamPlayer2D = %Heal
@onready var hurt_sound: AudioStreamPlayer2D = %Hurt
@onready var fix_sound: AudioStreamPlayer2D = %Fixed
@onready var launch_voice: AudioStreamPlayer = %LaunchVoices

func _ready() -> void:
	lives = max_lives
	lives_bar.max_value = max_lives
	lives_bar.value = lives
	heal_timer = randf_range(heal_spawn_min, heal_spawn_max)

	game_over_label.visible = false
	leaderboard_label.visible = false
	name_entry.visible = false
	menu_button.visible = false
	static_rect.visible = false
	_build_status_box()

	sonar_bar.max_value = turret.sonar_full_recharge_time
	sonar_bar.show_percentage = false

	bg.pivot_offset = bg.size * 0.5
	var t := create_tween().set_loops()
	t.tween_property(bg, "scale", Vector2(1.06, 1.06), 20.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(bg, "scale", Vector2.ONE, 20.0).set_trans(Tween.TRANS_SINE)

	_connect_ui()
	_style_end_screen()
	_style_hud_button(settings_button)
	_style_hud_button(menu_button, 20)
	_load_leaderboard()
	_add_currency(0)
	_add_score(0)
	var base := lives_bar.get_theme_stylebox("fill")
	lives_fill = (base.duplicate() as StyleBoxFlat) if base is StyleBoxFlat else StyleBoxFlat.new()
	lives_fill_normal = lives_fill.bg_color if base is StyleBoxFlat else lives_fill_normal
	lives_fill.bg_color = lives_fill_normal
	lives_bar.add_theme_stylebox_override("fill", lives_fill)
	lives_bar.pivot_offset = lives_bar.size * 0.5

func _connect_ui() -> void:
	name_entry.max_length = NAME_LENGTH
	name_entry.text_submitted.connect(_on_name_submitted)
	settings_button.pressed.connect(settings_panel.toggle)
	settings_button.mouse_entered.connect(func() -> void: turret.ui_open = true)
	settings_button.mouse_exited.connect(func() -> void: turret.ui_open = settings_panel.visible)
	settings_panel.visibility_changed.connect(_on_settings_visibility_changed)
	menu_button.pressed.connect(_go_to_menu)

func _on_settings_visibility_changed() -> void:
	turret.ui_open = settings_panel.visible
	settings_button.visible = not settings_panel.visible and not game_over

func _process(delta: float) -> void:
	_update_shake(delta)
	if game_over:
		_process_game_over_input()
		return

	elapsed += delta
	heal_timer -= delta
	if heal_timer <= 0.0:
		heal_timer = randf_range(heal_spawn_min, heal_spawn_max)
		_spawn_heal_ship()

	if Input.is_action_just_pressed("launch_ship"):
		_launch_mini_ship()

	_process_problem_inputs()
	_process_oxygen_leak(delta)
	_update_status_box()
	sonar_bar.value = turret.sonar_progress
	_update_reload_bars()
	_update_low_health()

func _unhandled_input(event: InputEvent) -> void:
	if game_over or entering_name:
		return
	if event.is_action_pressed("ui_cancel"):
		settings_panel.toggle()

func _process_game_over_input() -> void:
	if not results_ready or entering_name:
		return
	elif Input.is_action_just_pressed("ui_cancel"):
		_go_to_menu()

func _go_to_menu() -> void:
	Esp.send("STOP")
	get_tree().change_scene_to_file(MENU_PATH)

func _process_problem_inputs() -> void:
	if Input.is_action_just_pressed("oxygen_leak"):
		_start_oxygen_leak()
	if Input.is_action_just_pressed("fix_oxygen") and oxygen_active:
		oxygen_active = false
		oxygen_sound.stop()
		_fixed()

	if Input.is_action_just_pressed("overheat"):
		turret.set_overheated(true)
		overheat_sound.play()
	if Input.is_action_just_pressed("fix_overheat") and turret.overheated:
		turret.set_overheated(false)
		overheat_sound.stop()
		_fixed()

	if Input.is_action_just_pressed("power_failure"):
		_set_power_failure(true)
		power_sound.play()
	if Input.is_action_just_pressed("fix_power") and power_active:
		_set_power_failure(false)
		power_sound.stop()
		_fixed()

	if Input.is_action_just_pressed("shield_failure"):
		shield_active = true
		shield_sound.play()
	if Input.is_action_just_pressed("fix_shield") and shield_active:
		shield_active = false
		shield_sound.stop()
		_fixed()

	if Input.is_action_just_pressed("hangar_failure"):
		_set_hangar_failure(true)
		hangar_sound.play()
	if Input.is_action_just_pressed("fix_hangar") and hangar_disabled:
		_set_hangar_failure(false)
		hangar_sound.stop()
		_fixed()

func _fixed() -> void:
	fix_sound.play()
	_add_score(score_fix)

func _start_oxygen_leak() -> void:
	if oxygen_active:
		return
	oxygen_active = true
	oxygen_tick_timer = oxygen_tick
	oxygen_sound.play()

func _process_oxygen_leak(delta: float) -> void:
	if not oxygen_active:
		return
	oxygen_tick_timer -= delta
	if oxygen_tick_timer <= 0.0:
		oxygen_tick_timer += oxygen_tick
		_lose_lives(oxygen_damage)

func _set_power_failure(on: bool) -> void:
	power_active = on
	hud.visible = not on

func _set_hangar_failure(on: bool) -> void:
	hangar_disabled = on
	currency_label.modulate = Color(1.0, 0.9, 0.2) if on else Color.WHITE

func _on_spawn_timer_timeout() -> void:
	_spawn_enemy()
	spawn_timer.start(maxf(spawn_min, spawn_start - elapsed * spawn_ramp))

func _pick_scene() -> PackedScene:
	var roll := randf()
	if roll < cloaked_chance:
		return cloaked_scene
	if roll < cloaked_chance + heavy_chance:
		return heavy_scene
	return enemy_scene

func _spawn_enemy() -> void:
	var width := get_viewport_rect().size.x
	var scene := _pick_scene()
	var e := scene.instantiate() as Enemy

	var speed_mult := 1.0
	var hp_mult := 1
	var coins := coin_normal
	var points := score_normal
	if scene == heavy_scene:
		speed_mult = heavy_speed_mult
		hp_mult = heavy_hp_mult
		coins = coin_heavy
		points = score_heavy
	elif scene == cloaked_scene:
		speed_mult = cloaked_speed_mult
		hp_mult = cloaked_hp_mult
		coins = coin_cloaked
		points = score_cloaked

	e.max_hp = base_hp * hp_mult
	e.currency_value = coins
	e.position = Vector2(randf_range(30.0, width - 30.0), -20.0)
	e.speed = enemy_speed * speed_mult
	e.bottom_y = turret.position.y
	e.reached_bottom.connect(_on_enemy_reached_bottom)
	e.died.connect(_on_enemy_died.bind(points))

	if scene != cloaked_scene and elapsed >= shield_start_time:
		var t := clampf((elapsed - shield_start_time) / shield_ramp_time, 0.0, 1.0)
		if randf() < lerpf(shield_chance_start, shield_chance_max, t):
			e.set_shield(shield_hp)
	add_child(e)

	if scene == cloaked_scene:
		cloaked_sound.play()

func _spawn_heal_ship() -> void:
	var view := get_viewport_rect().size
	var s := heal_ship_scene.instantiate() as HealShip
	s.position = Vector2(-40.0, randf_range(view.y * 0.1, view.y * 0.5))
	s.right_x = view.x + 40.0
	s.collected.connect(_on_heal_collected)
	add_child(s)

func _launch_mini_ship() -> void:
	if hangar_disabled or currency < ship_cost:
		return
	_add_currency(-ship_cost)

	var left := next_side_left
	next_side_left = not next_side_left

	var view := get_viewport_rect().size
	var door := hangar_left if left else hangar_right
	var x_min := ship_margin if left else view.x * 0.5 + center_gap
	var x_max := view.x * 0.5 - center_gap if left else view.x - ship_margin
	var station := Vector2(randf_range(x_min, x_max), view.y * station_y)

	var s := mini_ship_scene.instantiate() as MiniShip
	add_child(s)
	s.setup(door.global_position, station)

	var rand_stream := launch_voice.stream as AudioStreamRandomizer
	if rand_stream and rand_stream.streams_count > 0:
		launch_voice.play()

func _on_enemy_reached_bottom() -> void:
	var mult := shield_damage_mult if shield_active else 1.0
	_lose_lives(roundi(enemy_damage * mult))

func _on_enemy_died(value: float, pos: Vector2, points: int) -> void:
	_spawn_token(pos, value)
	_add_score(points)
	die_sound.play()

func _on_heal_collected(amount: int) -> void:
	if game_over:
		return
	lives = mini(lives + amount, max_lives)
	heal_sound.play()
	_update_lives_bar()

func _lose_lives(amount: int) -> void:
	if game_over:
		return
	lives = maxi(lives - amount, 0)
	_shake(0.3 + 0.15 * amount)
	hurt_sound.play()
	_update_lives_bar()
	if lives == 0:
		_end_game()

func _add_currency(amount: float) -> void:
	currency = snappedf(currency + amount, 0.01)   # avoids 0.30000000004 drift
	currency_label.text = "Fighters: %s" % String.num(currency, 2)

func _add_score(amount: int) -> void:
	score += amount
	score_label.text = "Score: %d" % score

func _update_lives_bar() -> void:
	lives_bar.value = lives

func _update_reload_bars() -> void:
	for i in reload_bars.size():
		var reloading := i == turret.current and turret.reload_left > 0.0
		reload_bars[i].visible = reloading
		if reloading:
			reload_bars[i].value = turret.reload_progress()


func _end_game() -> void:
	game_over = true
	oxygen_active = false
	shield_active = false
	power_active = false
	hangar_disabled = false
	oxygen_sound.stop()
	overheat_sound.stop()
	power_sound.stop()
	hangar_sound.stop()
	shield_sound.stop()
	music.stop()
	game_over_sound.play()
	spawn_timer.stop()
	settings_panel.close()
	status_layer.visible = false
	settings_button.visible = false
	Esp.send("STOP")
	lives_bar.scale = Vector2.ONE
	turret.ui_open = false
	turret.process_mode = Node.PROCESS_MODE_DISABLED
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	for h in get_tree().get_nodes_in_group("heal_ships"):
		h.queue_free()

	_death_explosions()
	await _game_over_banner()
	_show_static_screen()

func _death_explosions() -> void:
	var center := turret.global_position

	var tween := create_tween()
	for i in death_blasts:
		tween.tween_callback(func() -> void:
			var pos := _random_point_on_ship()
			var col := Color(1.0, randf_range(0.2, 0.7), 0.1)
			Explosion.spawn(self, pos, randf_range(1.5, 3.5), col)
			_shake(0.25)
		)
		tween.tween_interval(death_blast_gap)

	tween.tween_callback(func() -> void:
		Explosion.spawn(self, center, 6.0, Color(1.0, 0.5, 0.15))
		_shake(1.0)
		turret.visible = false
	)

func _show_static_screen() -> void:
	static_rect.modulate.a = 0.0
	static_rect.visible = true
	create_tween().tween_property(static_rect, "modulate:a", 1.0, 0.15)

	hud.visible = true
	for child in hud.get_children():
		if child is CanvasItem and child not in [game_over_label, leaderboard_label, name_entry, menu_button]:
			child.visible = false

	game_over_label.visible = true
	if _qualifies():
		entering_name = true
		game_over_label.text = "GAME OVER\nScore: %d\nNew high score! Enter your %d initials:" % [score, NAME_LENGTH]
		name_entry.text = ""
		name_entry.visible = true
		name_entry.grab_focus()
	else:
		_show_results()
	results_ready = true

func _show_results() -> void:
	game_over_label.text = "GAME OVER\nScore: %d\n" % score
	leaderboard_label.text = _leaderboard_text()
	leaderboard_label.visible = true
	menu_button.visible = true

func _style_end_screen() -> void:
	var view := get_viewport_rect().size
	for l: Label in [game_over_label, leaderboard_label]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 28)
		l.add_theme_constant_override("outline_size", 8)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
	game_over_label.position.y = view.y * 0.1
	leaderboard_label.size.x = view.x
	leaderboard_label.position = Vector2(0, view.y * 0.3)
	name_entry.custom_minimum_size = Vector2(260, 44)
	name_entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_entry.add_theme_font_size_override("font_size", 24)

func _qualifies() -> bool:
	if score <= 0:
		return false
	return leaderboard.size() < MAX_ENTRIES or score > int(leaderboard.back()["score"])

func _on_name_submitted(text: String) -> void:
	var player_name := text.strip_edges().to_upper()
	if player_name.length() < NAME_LENGTH:
		return
	leaderboard.append({"name": player_name, "score": score})
	leaderboard.sort_custom(func(a, b): return a["score"] > b["score"])
	leaderboard.resize(mini(leaderboard.size(), MAX_ENTRIES))
	_save_leaderboard()
	name_entry.visible = false
	name_entry.release_focus()
	_show_results()
	await get_tree().create_timer(0.4).timeout
	entering_name = false

func _leaderboard_text() -> String:
	var lines: Array[String] = ["HIGH SCORES"]
	for i in leaderboard.size():
		var e: Dictionary = leaderboard[i]
		lines.append("%d. %s   %d" % [i + 1, str(e["name"]).left(NAME_LENGTH), int(e["score"])])
	return "\n".join(lines)

func _load_leaderboard() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if data is Array:
		leaderboard = data

func _save_leaderboard() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(leaderboard))

func _shake(amount: float) -> void:
	shake_trauma = minf(shake_trauma + amount, 1.0)

func _update_shake(delta: float) -> void:
	shake_trauma = maxf(shake_trauma - shake_decay * delta, 0.0)
	var power := shake_trauma * shake_trauma
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_max_offset * power


func _spawn_token(world_pos: Vector2, value: float) -> void:
	var start := get_viewport().get_canvas_transform() * world_pos
	var end := currency_label.global_position + currency_label.size * 0.5

	var t := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 12:
		pts.append(Vector2.from_angle(TAU * i / 12.0) * token_size)
	t.polygon = pts
	t.color = token_color
	t.position = start
	hud.add_child(t)

	var tween := create_tween()
	tween.tween_property(t, "position", end, token_time) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(t, "scale", Vector2(0.5, 0.5), token_time)
	tween.tween_callback(func() -> void:
		_add_currency(value)
		t.queue_free()
	)

func _random_point_on_ship() -> Vector2:
	var rect := Rect2(ship.global_position, ship.size * ship.scale)
	var view := get_viewport_rect()
	rect = rect.intersection(view)
	return Vector2(
		randf_range(rect.position.x, rect.end.x),
		randf_range(rect.position.y, rect.end.y)
	)

func _banner_label(outline: int, outline_alpha: float, color: Color, mat: Material) -> Label:
	var l := Label.new()
	l.text = banner_text
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if banner_font:
		l.add_theme_font_override("font", banner_font)
	l.add_theme_font_size_override("font_size", banner_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color",
		Color(banner_color.r, banner_color.g, banner_color.b, outline_alpha))
	l.material = mat
	return l


func _game_over_banner() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60                      # above the HUD, below the brightness layer
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.pivot_offset = get_viewport_rect().size * 0.5
	root.modulate.a = 0.0
	root.scale = Vector2(1.25, 1.25)
	layer.add_child(root)

	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD   # makes the glow bright

	# wide, faint outlines first = soft glow; bright core text last
	root.add_child(_banner_label(40, 0.08, banner_color, add))
	root.add_child(_banner_label(24, 0.14, banner_color, add))
	root.add_child(_banner_label(12, 0.30, banner_color, add))
	root.add_child(_banner_label(0, 0.0, banner_color.lightened(0.6), null))

	# fade/scale in together
	var t_in := create_tween().set_parallel(true)
	t_in.tween_property(root, "modulate:a", 1.0, banner_fade_in)
	t_in.tween_property(root, "scale", Vector2.ONE, banner_fade_in) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t_in.finished

	await get_tree().create_timer(banner_hold).timeout

	var t_out := create_tween()
	t_out.tween_property(root, "modulate:a", 0.0, banner_fade_out)
	await t_out.finished

	layer.queue_free()

func _style_hud_button(b: Button, font_size := 16) -> void:
	var states := {
		"normal":  [Color(NAVY.r, NAVY.g, NAVY.b, 0.8), BLUE],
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
		s.set_content_margin_all(8)
		if state == "hover" or state == "focus":
			s.shadow_color = Color(BLUE.r, BLUE.g, BLUE.b, 0.5)
			s.shadow_size = 8
		b.add_theme_stylebox_override(state, s)
	b.add_theme_color_override("font_color", BLUE_LIGHT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", BLUE)
	b.add_theme_font_size_override("font_size", font_size)
	
func _update_low_health() -> void:
	var frac := float(lives) / float(max_lives)
	if frac > low_health_threshold:
		lives_fill.bg_color = lives_fill_normal
		lives_bar.scale = Vector2.ONE
		return

	# the lower the health, the faster the pulse
	var urgency := 1.0 - frac / low_health_threshold          # 0..1
	var speed := low_pulse_speed * (1.0 + urgency)
	var wave := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * speed)

	lives_fill.bg_color = low_color_dark.lerp(low_color_bright, wave)
	lives_bar.scale = Vector2.ONE * (1.0 + low_scale_pulse * wave)
	
func _build_status_box() -> void:
	status_layer = CanvasLayer.new()
	status_layer.layer = 5
	add_child(status_layer)

	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(NAVY.r, NAVY.g, NAVY.b, 0.85)
	box.border_color = BLUE
	box.set_border_width_all(2)
	box.set_corner_radius_all(2)
	box.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", box)
	status_layer.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(16, 16)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_dot_style = StyleBoxFlat.new()
	status_dot_style.set_corner_radius_all(8)
	dot.add_theme_stylebox_override("panel", status_dot_style)
	row.add_child(dot)

	status_label = Label.new()
	status_label.custom_minimum_size.x = 280     # fixed width so the box doesn't jump
	status_label.add_theme_font_size_override("font_size", 18)
	row.add_child(status_label)

	# top center; change the preset or the 12 to move it
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 12)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH


func _has_problem() -> bool:
	return oxygen_active or power_active or shield_active or hangar_disabled or turret.overheated


func _update_status_box() -> void:
	if _has_problem():
		var wave := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 8.0)
		status_dot_style.bg_color = Color(0.4, 0.0, 0.0).lerp(Color(1.0, 0.1, 0.1), wave)
		status_label.text = "CRUISER STATUS: CHECK LIGHTS"
		status_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	else:
		status_dot_style.bg_color = Color(0.2, 0.9, 0.3)
		status_label.text = "CRUISER STATUS: STABLE"
		status_label.add_theme_color_override("font_color", BLUE_LIGHT)
