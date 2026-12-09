class_name TownNPC
extends StaticBody2D

const PROCEDURAL_CHAR_SCENE: PackedScene = preload("res://scenes/character/procedural_character.tscn")
const MARKER_QUEST_PATH: String = "res://assets/sprites/ui/emotes/marker_quest.png"
const MARKER_EVENT_PATH: String = "res://assets/sprites/ui/emotes/marker_event.png"

var npc_profile: NPCProfile = null
var street_event: Dictionary = {}
var _char_visual: ProceduralCharacter = null
var _name_label: Label = null
var _quest_badge: Sprite2D = null
var _quest_tex: Texture2D = null
var _event_tex: Texture2D = null
var _has_quest_badge: bool = false
var _bark_root: PanelContainer = null
var _bark_label: Label = null
var _bark_timer: float = 0.0
var _bark_cooldown: float = 0.0
var _badge_pulse_t: float = 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 2
	add_to_group("town_npcs")
	_build_visuals()
	if npc_profile != null:
		_apply_profile()

func setup(profile: NPCProfile, spawn_pos: Vector2) -> void:
	npc_profile = profile
	global_position = spawn_pos
	if _char_visual != null:
		_apply_profile()

func set_quest_badge_visible(vis: bool) -> void:
	_has_quest_badge = vis
	_refresh_badge_visual()

func set_street_event(ev: Dictionary) -> void:
	street_event = ev
	_refresh_badge_visual()

func clear_street_event() -> void:
	street_event = {}
	_refresh_badge_visual()

func _refresh_badge_visual() -> void:
	if _quest_badge == null:
		return
	if _has_quest_badge:
		_apply_badge_texture(_quest_tex)
		_quest_badge.visible = (_bark_timer <= 0.0)
	elif not street_event.is_empty():
		_apply_badge_texture(_event_tex)
		_quest_badge.visible = (_bark_timer <= 0.0)
	else:
		_quest_badge.visible = false

func _apply_badge_texture(tex: Texture2D) -> void:
	if _quest_badge == null or tex == null:
		return
	_quest_badge.texture = tex
	_quest_badge.hframes = 2 if tex.get_width() >= tex.get_height() * 2 else 1
	_quest_badge.frame = 0

func can_show_bark() -> bool:
	return _bark_timer <= 0.0 and _bark_cooldown <= 0.0

func snooze_bark(cooldown: float = 18.0) -> void:
	_bark_cooldown = maxf(_bark_cooldown, cooldown)

func show_bark(text: String, duration: float = 3.0, cooldown: float = 13.0) -> void:
	if text.is_empty() or _bark_root == null or _bark_label == null:
		return
	var target_w: float = clampf(float(text.length()) * 3.4 + 8.0, 44.0, 106.0)
	_bark_label.custom_minimum_size = Vector2(target_w, 0.0)
	_bark_label.text = text
	_bark_root.reset_size()
	_bark_root.visible = true
	_recenter_bark()
	call_deferred("_recenter_bark")
	_bark_timer = duration
	_bark_cooldown = duration + cooldown
	if _quest_badge != null:
		_quest_badge.visible = false

func _recenter_bark() -> void:
	if _bark_root == null or not is_instance_valid(_bark_root):
		return
	var sz: Vector2 = _bark_root.get_combined_minimum_size()
	_bark_root.size = sz
	_bark_root.position = Vector2(-sz.x * 0.5, -24.0 - sz.y)

func _process(delta: float) -> void:
	if _bark_cooldown > 0.0:
		_bark_cooldown = maxf(_bark_cooldown - delta, 0.0)
	if _bark_timer > 0.0:
		_bark_timer -= delta
		if _bark_timer <= 0.0:
			if _bark_root != null:
				_bark_root.visible = false
			_refresh_badge_visual()
	if _quest_badge != null and _quest_badge.visible:
		_badge_pulse_t += delta
		_quest_badge.position.y = -30.0 + sin(_badge_pulse_t * 4.0) * 1.2
		if _quest_badge.hframes > 1:
			_quest_badge.frame = int(_badge_pulse_t * 2.6) % _quest_badge.hframes

func get_visual() -> ProceduralCharacter:
	return _char_visual

func _build_visuals() -> void:
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 5.5
	col.shape = shape
	col.position = Vector2(0.0, 3.0)
	add_child(col)

	_char_visual = PROCEDURAL_CHAR_SCENE.instantiate() as ProceduralCharacter
	add_child(_char_visual)

	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.position = Vector2(-36.0, -20.0)
	_name_label.size = Vector2(72.0, 12.0)
	_name_label.add_theme_font_size_override("font_size", 5)
	_name_label.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0, 0.98))
	_name_label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.10, 0.95))
	_name_label.add_theme_constant_override("outline_size", 2)
	add_child(_name_label)

	if ResourceLoader.exists(MARKER_QUEST_PATH):
		_quest_tex = load(MARKER_QUEST_PATH) as Texture2D
	if ResourceLoader.exists(MARKER_EVENT_PATH):
		_event_tex = load(MARKER_EVENT_PATH) as Texture2D

	_quest_badge = Sprite2D.new()
	_quest_badge.position = Vector2(0.0, -30.0)
	_quest_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_quest_badge.z_as_relative = false
	_quest_badge.z_index = 20
	if _quest_tex != null:
		_apply_badge_texture(_quest_tex)
	_quest_badge.visible = false
	add_child(_quest_badge)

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
	_bark_label.custom_minimum_size = Vector2(84.0, 0.0)
	_bark_label.add_theme_font_size_override("font_size", 5)
	_bark_label.add_theme_color_override("font_color", Color(0.97, 0.95, 0.88, 1.0))
	_bark_root.add_child(_bark_label)
	add_child(_bark_root)

func _apply_profile() -> void:
	if npc_profile == null:
		return
	if _char_visual != null and npc_profile.appearance != null:
		_char_visual.enable_ambient_phone = (not npc_profile.is_football_world) or (npc_profile.role == &"agent")
		_char_visual.apply_appearance(npc_profile.appearance)
		_char_visual.update_locomotion(Vector2.ZERO, Vector2.DOWN, 0.0, 0.0)
	if _name_label != null:
		_name_label.text = npc_profile.full_name
