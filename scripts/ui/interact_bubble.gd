class_name InteractBubble
extends Node2D

const KEY_E_PROMPT_PATH: String = "res://assets/sprites/ui/emotes/key_e_prompt.png"
const KEY_SPRITE_SCALE: Vector2 = Vector2(0.58, 0.58)

var _key_sprite: Sprite2D = null
var _has_two_frames: bool = false
var _fallback_root: Node2D = null
var _bg: PanelContainer = null
var _lbl: Label = null
var _base_pos: Vector2 = Vector2.ZERO
var _bob_t: float = 0.0
var _last_key: String = ""
var _active: bool = false

func _ready() -> void:
	z_as_relative = false
	z_index = 32
	visible = false
	_build_visual()

func _build_visual() -> void:
	if ResourceLoader.exists(KEY_E_PROMPT_PATH):
		var key_tex: Texture2D = load(KEY_E_PROMPT_PATH) as Texture2D
		if key_tex != null:
			_key_sprite = Sprite2D.new()
			_key_sprite.texture = key_tex
			_key_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_key_sprite.scale = KEY_SPRITE_SCALE
			_key_sprite.position = Vector2(0.0, -4.0)
			if key_tex.get_width() >= key_tex.get_height() * 2:
				_key_sprite.hframes = 2
				_has_two_frames = true
			add_child(_key_sprite)

	_fallback_root = Node2D.new()
	add_child(_fallback_root)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.98, 0.96, 0.88, 0.96)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.14, 0.16, 0.24, 0.98)
	style.set_corner_radius_all(0)
	style.content_margin_left = 2.0
	style.content_margin_right = 2.0
	style.content_margin_top = 1.0
	style.content_margin_bottom = 1.0

	_bg = PanelContainer.new()
	_bg.add_theme_stylebox_override("panel", style)
	_bg.position = Vector2(-5.0, -9.0)
	_bg.custom_minimum_size = Vector2(10.0, 9.0)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fallback_root.add_child(_bg)

	var tail_out := ColorRect.new()
	tail_out.color = Color(0.14, 0.16, 0.24, 0.98)
	tail_out.size = Vector2(3.0, 2.0)
	tail_out.position = Vector2(-1.5, 0.0)
	_fallback_root.add_child(tail_out)

	var tail_in := ColorRect.new()
	tail_in.color = Color(0.98, 0.96, 0.88, 0.96)
	tail_in.size = Vector2(2.0, 1.0)
	tail_in.position = Vector2(-1.0, 0.0)
	_fallback_root.add_child(tail_in)

	_lbl = Label.new()
	_lbl.text = "E"
	_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl.add_theme_font_size_override("font_size", 5)
	_lbl.add_theme_color_override("font_color", Color(0.18, 0.20, 0.30, 1.0))
	_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.add_child(_lbl)

	if _key_sprite != null:
		_fallback_root.visible = false

func show_at(world_pos: Vector2, key_text: String = "E") -> void:
	var changed: bool = (not _active) or (_base_pos.distance_to(world_pos) > 4.0) or (_last_key != key_text)
	_base_pos = world_pos
	_last_key = key_text
	var use_sprite: bool = (_key_sprite != null and key_text.to_upper() == "E")
	if _key_sprite != null:
		_key_sprite.visible = use_sprite
	if _fallback_root != null:
		_fallback_root.visible = not use_sprite
	if _lbl != null:
		_lbl.text = key_text
	if not _active:
		_active = true
		visible = true
		_bob_t = 0.0
	if changed:
		global_position = _base_pos
		scale = Vector2(0.55, 0.55)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func hide_bubble() -> void:
	if _active or visible:
		_active = false
		visible = false

func _process(delta: float) -> void:
	if not _active:
		return
	_bob_t += delta
	global_position = _base_pos + Vector2(0.0, sin(_bob_t * 4.4) * 1.1)
	if _key_sprite != null and _key_sprite.visible and _has_two_frames:
		var pressed_now: bool = Input.is_key_pressed(KEY_E) or fmod(_bob_t, 1.15) > 0.88
		_key_sprite.frame = 1 if pressed_now else 0
