class_name TownPlayer
extends CharacterBody2D

@export var walk_speed: float = 62.0
@export var sprint_speed: float = 86.0
@export var acceleration: float = 1200.0
@export var friction: float = 1400.0
@export var sprint_drain_per_sec: float = 28.0
@export var sprint_recover_per_sec: float = 34.0
@export var exhausted_recover_per_sec: float = 24.0

@onready var char_visual: ProceduralCharacter = $ProceduralCharacter

var controls_locked: bool = false
var cutscene_controlled: bool = false
var facing_dir: Vector2 = Vector2.DOWN
var is_sprinting: bool = false
var default_surface: StringName = &"stone"
var enable_foot_dust: bool = true
var surface_resolver: Callable = Callable()

var _sprint_energy: float = 100.0
var _is_exhausted: bool = false
var _pant_hint_timer: float = 0.0
var _step_timer: float = 0.0
var _pant_label: Label = null

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 3
	add_to_group("town_player")
	_sprint_energy = clampf(GameState.town_sprint_energy, 28.0, 100.0)
	_is_exhausted = false
	if char_visual != null and GameState.player_appearance != null:
		char_visual.apply_appearance(GameState.player_appearance)
	_build_sprint_ui()

func _build_sprint_ui() -> void:
	_pant_label = Label.new()
	_pant_label.text = "Huf.."
	_pant_label.position = Vector2(-18.0, -20.0)
	_pant_label.size = Vector2(36.0, 10.0)
	_pant_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pant_label.add_theme_font_size_override("font_size", 5)
	_pant_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.45, 1.0))
	_pant_label.visible = false
	_pant_label.z_index = 12
	add_child(_pant_label)

func _physics_process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	if cutscene_controlled or SceneTransition.is_transitioning():
		is_sprinting = false
		velocity = Vector2.ZERO
		if _pant_label != null:
			_pant_label.visible = false
		return

	if controls_locked:
		is_sprinting = false
		velocity = Vector2.ZERO
		if _pant_label != null:
			_pant_label.visible = false
		if char_visual != null:
			char_visual.update_locomotion(Vector2.ZERO, facing_dir, dt, 0.0)
		return

	if _pant_hint_timer > 0.0:
		_pant_hint_timer = maxf(_pant_hint_timer - dt, 0.0)

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var wants_sprint: bool = (input_dir != Vector2.ZERO) and (Input.is_action_pressed("sprint_dribble") or Input.is_key_pressed(KEY_SHIFT))

	if _is_exhausted:
		# Nefes tamamen dolana kadar koşamaz, normal yürüyebilir
		is_sprinting = false
		_sprint_energy = minf(_sprint_energy + exhausted_recover_per_sec * dt, 100.0)
		if _sprint_energy >= 100.0:
			_is_exhausted = false
	elif wants_sprint and _sprint_energy > 0.0:
		is_sprinting = true
		_sprint_energy = maxf(_sprint_energy - sprint_drain_per_sec * dt, 0.0)
		if _sprint_energy <= 0.0:
			is_sprinting = false
			_is_exhausted = true
			_pant_hint_timer = 1.2
			SoundFX.play_error()
	else:
		is_sprinting = false
		_sprint_energy = minf(_sprint_energy + sprint_recover_per_sec * dt, 100.0)

	GameState.town_sprint_energy = _sprint_energy

	var target_speed: float = sprint_speed if is_sprinting else walk_speed
	if input_dir != Vector2.ZERO:
		facing_dir = input_dir.normalized()
		velocity = velocity.move_toward(facing_dir * target_speed, acceleration * dt)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * dt)

	move_and_slide()
	if char_visual != null:
		if _is_exhausted and input_dir == Vector2.ZERO:
			char_visual.set_breath_exertion(1.0)
		char_visual.update_locomotion(velocity, facing_dir, dt, 0.0)
	_update_footsteps_and_dust(dt)
	_refresh_sprint_ui()

func _update_footsteps_and_dust(delta: float) -> void:
	if velocity.length() < 16.0:
		_step_timer = 0.12
		return
	_step_timer -= delta
	if _step_timer > 0.0:
		return
	_step_timer = 0.22 if is_sprinting else 0.34
	var surf: StringName = default_surface
	if surface_resolver.is_valid():
		surf = surface_resolver.call(global_position) as StringName
	SoundFX.play_footstep(surf, is_sprinting)

	if not enable_foot_dust or surf == &"wood":
		return
	if not is_sprinting and randf() > 0.45:
		return
	var dust_sheet: String = "res://assets/sprites/vfx/dust_smoke.png"
	var dust_tint := Color(0.92, 0.94, 0.98, 0.48 if is_sprinting else 0.30)
	if surf == &"grass":
		dust_sheet = "res://assets/sprites/vfx/dust_nature.png"
		dust_tint = Color(0.86, 0.98, 0.80, 0.52 if is_sprinting else 0.32)
	elif surf == &"sand":
		dust_sheet = "res://assets/sprites/vfx/dust_sand.png"
		dust_tint = Color(1.0, 0.94, 0.78, 0.58 if is_sprinting else 0.36)
	var sc: float = 0.42 if is_sprinting else 0.30
	var foot_pos: Vector2 = global_position + Vector2(-facing_dir.x * 3.0, 5.0)
	PixelVFX.spawn_one_shot(
		get_parent(),
		dust_sheet,
		6,
		14.0,
		foot_pos,
		Vector2(sc, sc),
		dust_tint,
		-2,
		-facing_dir * 6.0 + Vector2(0.0, -3.0)
	)

func _refresh_sprint_ui() -> void:
	if _pant_label == null:
		return
	_pant_label.visible = (_pant_hint_timer > 0.0)
