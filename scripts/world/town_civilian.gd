class_name TownCivilian
extends CharacterBody2D

const PROCEDURAL_CHAR_SCENE: PackedScene = preload("res://scenes/character/procedural_character.tscn")
const MARKER_QUEST_PATH: String = "res://assets/sprites/ui/emotes/marker_quest.png"
const MARKER_EVENT_PATH: String = "res://assets/sprites/ui/emotes/marker_event.png"

var npc_profile: NPCProfile = null
var street_event: Dictionary = {}
var has_quest_hook: bool = false
var is_talking: bool = false

var _visual: ProceduralCharacter = null
var _waypoints: Array[Vector2] = []
var _wp_idx: int = 0
var _wp_dir: int = 1
var _walk_speed: float = 24.0
var _pause_timer: float = 0.0
var _yield_timer: float = 0.0
var _stuck_timer: float = 0.0
var _facing: Vector2 = Vector2.DOWN

var _bark_root: PanelContainer = null
var _bark_label: Label = null
var _event_badge: Sprite2D = null
var _quest_tex: Texture2D = null
var _event_tex: Texture2D = null
var _bark_timer: float = 0.0
var _bark_cooldown: float = 0.0
var _badge_pulse_t: float = 0.0

func setup(
	p_waypoints: Array[Vector2],
	seed_val: int,
	p_speed: float = 24.0,
	start_at_end: bool = false,
	p_profile: NPCProfile = null
) -> void:
	_waypoints = p_waypoints
	_walk_speed = clampf(p_speed, 16.0, 34.0)
	if _waypoints.is_empty():
		return

	if start_at_end and _waypoints.size() > 1:
		_wp_idx = _waypoints.size() - 1
		_wp_dir = -1
		position = _waypoints[_wp_idx]
	else:
		_wp_idx = 0
		_wp_dir = 1
		var t_start: float = fmod(float(absi(seed_val) % 70) / 100.0, 0.7)
		if _waypoints.size() > 1:
			position = _waypoints[0].lerp(_waypoints[1], t_start)
			_wp_idx = 1
		else:
			position = _waypoints[0]

	npc_profile = p_profile if p_profile != null else UniverseDB.create_procedural_bot_profile(seed_val)

	_visual = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	add_child(_visual)

	var app: CharacterAppearance = npc_profile.appearance if npc_profile != null else null
	if app == null:
		var top_col := Color(0.28, 0.48, 0.72, 1.0)
		var bot_col := Color(0.20, 0.22, 0.30, 1.0)
		app = CharacterAppearance.create_random(top_col, bot_col, absi(seed_val), (absi(seed_val) % 2 == 1), &"casual", true)
	_visual.enable_ambient_phone = true
	_visual.apply_appearance(app)
	_visual.update_locomotion(Vector2.ZERO, Vector2.DOWN, 0.0, 0.0)
	_pause_timer = randf_range(0.4, 2.2)

	# Gercek CharacterBody2D fiziksel carpisma: oyuncu ve diger NPC'lerle ic ice gecme olmaz
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 3
	add_to_group("town_civilians")
	var col := CollisionShape2D.new()
	col.name = "FootCollider"
	var shape := CircleShape2D.new()
	shape.radius = 5.5
	col.shape = shape
	col.position = Vector2(0.0, 3.0)
	add_child(col)

	_build_overhead_ui()

func _build_overhead_ui() -> void:
	if ResourceLoader.exists(MARKER_QUEST_PATH):
		_quest_tex = load(MARKER_QUEST_PATH) as Texture2D
	if ResourceLoader.exists(MARKER_EVENT_PATH):
		_event_tex = load(MARKER_EVENT_PATH) as Texture2D

	_event_badge = Sprite2D.new()
	_event_badge.position = Vector2(0.0, -26.0)
	_event_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_event_badge.z_as_relative = false
	_event_badge.z_index = 20
	_event_badge.visible = false
	add_child(_event_badge)

	_bark_root = PanelContainer.new()
	_bark_root.z_as_relative = false
	_bark_root.z_index = 22
	_bark_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bark_root.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.11, 0.15, 0.92)
	sb.border_color = Color(0.86, 0.80, 0.64, 0.92)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 4.0
	sb.content_margin_right = 4.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	_bark_root.add_theme_stylebox_override("panel", sb)

	_bark_label = Label.new()
	_bark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bark_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bark_label.custom_minimum_size = Vector2(86.0, 0.0)
	_bark_label.add_theme_font_size_override("font_size", 5)
	_bark_label.add_theme_color_override("font_color", Color(0.97, 0.95, 0.88, 1.0))
	_bark_root.add_child(_bark_label)
	add_child(_bark_root)

func set_street_event(ev: Dictionary) -> void:
	street_event = ev
	_refresh_event_badge()

func set_quest_hook(active: bool) -> void:
	has_quest_hook = active
	_refresh_event_badge()

func clear_event_hook() -> void:
	street_event = {}
	has_quest_hook = false
	_refresh_event_badge()

func has_special_event() -> bool:
	return has_quest_hook or not street_event.is_empty()

func get_visual() -> ProceduralCharacter:
	return _visual

func _refresh_event_badge() -> void:
	if _event_badge == null:
		return
	if has_quest_hook:
		_apply_badge_texture(_quest_tex)
		_event_badge.visible = (_bark_timer <= 0.0 and not is_talking)
	elif not street_event.is_empty():
		_apply_badge_texture(_event_tex)
		_event_badge.visible = (_bark_timer <= 0.0 and not is_talking)
	else:
		_event_badge.visible = false

func _apply_badge_texture(tex: Texture2D) -> void:
	if _event_badge == null or tex == null:
		return
	_event_badge.texture = tex
	_event_badge.hframes = 2 if tex.get_width() >= tex.get_height() * 2 else 1
	_event_badge.frame = 0

func can_show_bark() -> bool:
	return not is_talking and _bark_timer <= 0.0 and _bark_cooldown <= 0.0

func snooze_bark(cooldown: float = 16.0) -> void:
	_bark_cooldown = maxf(_bark_cooldown, cooldown)

func show_bark(text: String, duration: float = 3.2, cooldown: float = 12.0) -> void:
	if text.is_empty() or _bark_root == null or _bark_label == null:
		return
	var target_w: float = clampf(float(text.length()) * 3.4 + 8.0, 44.0, 108.0)
	_bark_label.custom_minimum_size = Vector2(target_w, 0.0)
	_bark_label.text = text
	_bark_root.reset_size()
	_bark_root.visible = true
	_recenter_bark()
	call_deferred("_recenter_bark")
	_bark_timer = duration
	_bark_cooldown = duration + cooldown
	if _event_badge != null:
		_event_badge.visible = false

func _recenter_bark() -> void:
	if _bark_root == null or not is_instance_valid(_bark_root):
		return
	var sz: Vector2 = _bark_root.get_combined_minimum_size()
	_bark_root.size = sz
	_bark_root.position = Vector2(-sz.x * 0.5, -24.0 - sz.y)

func set_talking(active: bool, face_world_pos: Vector2 = Vector2.ZERO) -> void:
	is_talking = active
	if active:
		_bark_timer = 0.0
		if _bark_root != null:
			_bark_root.visible = false
		if _event_badge != null:
			_event_badge.visible = false
		var diff: Vector2 = face_world_pos - global_position
		if diff.length_squared() > 1.0:
			_facing = diff.normalized()
	else:
		_refresh_event_badge()

func _process(delta: float) -> void:
	if _bark_cooldown > 0.0:
		_bark_cooldown = maxf(_bark_cooldown - delta, 0.0)
	if _bark_timer > 0.0:
		_bark_timer -= delta
		if _bark_timer <= 0.0:
			if _bark_root != null:
				_bark_root.visible = false
			_refresh_event_badge()

	if _event_badge != null and _event_badge.visible:
		_badge_pulse_t += delta
		_event_badge.position.y = -26.0 + sin(_badge_pulse_t * 4.2) * 1.2
		if _event_badge.hframes > 1:
			_event_badge.frame = int(_badge_pulse_t * 2.6) % _event_badge.hframes

func _physics_process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	if _visual == null or _waypoints.size() < 2:
		velocity = Vector2.ZERO
		return
	if is_talking or CutsceneDirector.is_playing():
		velocity = Vector2.ZERO
		_visual.update_locomotion(Vector2.ZERO, _facing, dt, 0.0)
		return

	if _yield_timer > 0.0:
		_yield_timer = maxf(_yield_timer - dt, 0.0)
		velocity = Vector2.ZERO
		_visual.update_locomotion(Vector2.ZERO, _facing, dt, 0.0)
		return

	if _pause_timer > 0.0:
		_pause_timer -= dt
		velocity = Vector2.ZERO
		_visual.update_locomotion(Vector2.ZERO, _facing, dt, 0.0)
		return

	var target: Vector2 = _waypoints[_wp_idx]
	var diff: Vector2 = target - position
	var dist: float = diff.length()
	if dist <= 3.0:
		velocity = Vector2.ZERO
		_stuck_timer = 0.0
		_pause_timer = randf_range(1.4, 3.6)
		_facing = Vector2.DOWN
		_wp_idx += _wp_dir
		if _wp_idx >= _waypoints.size():
			_wp_idx = _waypoints.size() - 2
			_wp_dir = -1
		elif _wp_idx < 0:
			_wp_idx = 1
			_wp_dir = 1
		_visual.update_locomotion(Vector2.ZERO, _facing, dt, 0.0)
		return

	var dir: Vector2 = diff / dist
	_facing = dir
	velocity = dir * minf(_walk_speed, dist / maxf(dt, 0.001))
	var prev_pos: Vector2 = global_position
	move_and_slide()
	var moved_dist: float = global_position.distance_to(prev_pos)

	var hit_actor: bool = false
	for i in range(get_slide_collision_count()):
		var col: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = col.get_collider()
		if collider is Node and (
			(collider as Node).is_in_group("town_player")
			or (collider as Node).is_in_group("town_npcs")
			or (collider as Node).is_in_group("town_civilians")
		):
			hit_actor = true
			break

	if hit_actor and moved_dist < 0.25:
		velocity = Vector2.ZERO
		_yield_timer = 0.45
		_visual.update_locomotion(Vector2.ZERO, _facing, dt, 0.0)
		return

	if get_slide_collision_count() > 0 and moved_dist < 0.15:
		_stuck_timer += dt
		if _stuck_timer >= 0.65:
			_stuck_timer = 0.0
			_wp_dir = -_wp_dir
			_wp_idx = clampi(_wp_idx + _wp_dir, 0, _waypoints.size() - 1)
			_pause_timer = 0.4
	else:
		_stuck_timer = 0.0

	_visual.update_locomotion(velocity if moved_dist > 0.05 else Vector2.ZERO, _facing, dt, 0.0)
