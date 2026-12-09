class_name TownAnimal
extends Node2D

const SHADOW_TEX_PATH: String = "res://assets/sprites/animals/shadow_small.png"

enum AnimalState {
	IDLE,
	WALK,
	SLEEP,
	FLIGHT
}

var pet_name: String = "Kedi"
var species: StringName = &"cat" # &"cat", &"dog", &"bird"
var can_pet: bool = true

var _home_pos: Vector2 = Vector2.ZERO
var _wander_radius: float = 28.0
var _sprite: Sprite2D = null
var _shadow: Sprite2D = null
var _state: AnimalState = AnimalState.IDLE
var _state_timer: float = 2.0
var _move_dir: Vector2 = Vector2.ZERO
var _facing_row: int = 0 # 0=down, 1=left, 2=right, 3=up
var _anim_t: float = 0.0
var _flight_alt: float = 0.0
var _flight_target: Vector2 = Vector2.ZERO
var _flight_returning: bool = false

func setup(p_name: String, p_species: StringName, sheet_path: String, spawn_pos: Vector2, p_radius: float = 26.0) -> void:
	pet_name = p_name
	species = p_species
	can_pet = (species != &"bird")
	_home_pos = spawn_pos
	_wander_radius = p_radius
	position = spawn_pos

	if ResourceLoader.exists(SHADOW_TEX_PATH):
		_shadow = Sprite2D.new()
		_shadow.texture = load(SHADOW_TEX_PATH) as Texture2D
		_shadow.position = Vector2(0.0, 2.0)
		_shadow.modulate = Color(1.0, 1.0, 1.0, 0.55)
		add_child(_shadow)

	_sprite = Sprite2D.new()
	if ResourceLoader.exists(sheet_path):
		_sprite.texture = load(sheet_path) as Texture2D
	_sprite.hframes = 18
	_sprite.vframes = 4
	_sprite.frame_coords = Vector2i(0, 0)
	add_child(_sprite)

	_state_timer = randf_range(1.2, 3.0)

func _process(delta: float) -> void:
	if _sprite == null:
		return

	if species == &"bird":
		_check_bird_startle()

	if _state == AnimalState.FLIGHT:
		_process_bird_flight(delta)
		_update_animation(delta)
		return

	_state_timer -= delta
	if _state_timer <= 0.0:
		_pick_next_state()

	var spd: float = 24.0 if species == &"bird" else (22.0 if species == &"dog" else 16.0)
	if _state == AnimalState.WALK:
		position += _move_dir * spd * delta
		if position.distance_to(_home_pos) > _wander_radius:
			_move_dir = (_home_pos - position).normalized()
			_update_facing_row(_move_dir)

	_update_animation(delta)

func _check_bird_startle() -> void:
	if _state == AnimalState.FLIGHT or CutsceneDirector.is_playing():
		return
	var p_node: Node = get_tree().get_first_node_in_group("town_player")
	if not (p_node is Node2D):
		return
	var p_pos: Vector2 = (p_node as Node2D).global_position
	if global_position.distance_to(p_pos) < 34.0:
		_state = AnimalState.FLIGHT
		_flight_returning = false
		var away: Vector2 = (global_position - p_pos).normalized()
		if away.length_squared() < 0.05:
			away = Vector2(1.0, -0.5).normalized()
		_flight_target = _home_pos + away * 76.0
		_move_dir = away
		_update_facing_row(_move_dir)
		_state_timer = 2.6

func _process_bird_flight(delta: float) -> void:
	if not _flight_returning:
		_flight_alt = move_toward(_flight_alt, 26.0, 52.0 * delta)
		var diff: Vector2 = _flight_target - position
		if diff.length() > 4.0:
			_move_dir = diff.normalized()
			position += _move_dir * 68.0 * delta
			_update_facing_row(_move_dir)
		_state_timer -= delta
		if _state_timer <= 0.0:
			var p_node: Node = get_tree().get_first_node_in_group("town_player")
			var safe_to_land: bool = true
			if p_node is Node2D and (p_node as Node2D).global_position.distance_to(_home_pos) < 64.0:
				safe_to_land = false
			if safe_to_land:
				_flight_returning = true
			else:
				_state_timer = 1.2
	else:
		var back: Vector2 = _home_pos - position
		var dist: float = back.length()
		if dist > 4.0:
			_move_dir = back / dist
			position += _move_dir * 54.0 * delta
			_update_facing_row(_move_dir)
			_flight_alt = lerpf(0.0, 26.0, clampf(dist / 54.0, 0.0, 1.0))
		else:
			position = _home_pos
			_flight_alt = 0.0
			_state = AnimalState.IDLE
			_state_timer = randf_range(1.6, 3.0)

	_sprite.position.y = -_flight_alt
	if _shadow != null:
		var sc: float = clampf(1.0 - _flight_alt / 44.0, 0.35, 1.0)
		_shadow.scale = Vector2(sc, sc)
		_shadow.modulate.a = 0.55 * sc

func _pick_next_state() -> void:
	var roll: float = randf()
	if roll < 0.42:
		_state = AnimalState.WALK
		_state_timer = randf_range(1.2, 2.6)
		var target: Vector2 = _home_pos + Vector2(randf_range(-_wander_radius, _wander_radius), randf_range(-_wander_radius, _wander_radius))
		_move_dir = (target - position).normalized()
		if _move_dir.length_squared() < 0.01:
			_move_dir = Vector2.RIGHT
		_update_facing_row(_move_dir)
	elif roll < 0.72 or species == &"bird":
		_state = AnimalState.IDLE
		_state_timer = randf_range(1.5, 3.2)
		_move_dir = Vector2.ZERO
	else:
		_state = AnimalState.SLEEP
		_state_timer = randf_range(3.5, 6.0)
		_move_dir = Vector2.ZERO

func _update_facing_row(dir: Vector2) -> void:
	if absf(dir.x) > absf(dir.y):
		_facing_row = 2 if dir.x >= 0.0 else 1
	else:
		_facing_row = 0 if dir.y >= 0.0 else 3

func _update_animation(delta: float) -> void:
	_anim_t += delta
	var col: int = 0
	if _state == AnimalState.FLIGHT:
		col = 2 + (int(_anim_t * 16.0) % 4)
	elif _state == AnimalState.WALK:
		var fps: float = 9.0 if species == &"bird" else 7.0
		col = 2 + (int(_anim_t * fps) % 4)
	elif _state == AnimalState.SLEEP:
		col = 12 + (int(_anim_t * 2.0) % 2)
	else:
		if species == &"bird" and int(_anim_t) % 3 == 0:
			col = 6 + (int(_anim_t * 5.0) % 2) # peck!
		else:
			col = int(_anim_t * 3.0) % 2
	_sprite.frame_coords = Vector2i(col, _facing_row)

func pet_reaction() -> String:
	_state = AnimalState.IDLE
	_state_timer = 2.5
	_facing_row = 0
	var tw := create_tween()
	tw.tween_property(_sprite, "position:y", -3.0, 0.10)
	tw.tween_property(_sprite, "position:y", 0.0, 0.14)
	PixelVFX.spawn_one_shot(
		get_parent(),
		"res://assets/sprites/vfx/sparkle_holy.png",
		8,
		14.0,
		global_position + Vector2(0.0, -14.0),
		Vector2(0.45, 0.45),
		Color(1.0, 0.96, 0.68, 0.92),
		20
	)
	if species == &"dog":
		return "%s heyecanla kuyruk sallayip elini yaladi!" % pet_name
	return "%s gozlerini kisip mirildayarak bacaklarina surtundu!" % pet_name
