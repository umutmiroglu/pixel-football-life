class_name PixelVFX
extends Node2D

var _sprite: Sprite2D = null
var _hframes: int = 1
var _fps: float = 12.0
var _loop: bool = false
var _t: float = 0.0
var _drift_vel: Vector2 = Vector2.ZERO

static var _tex_cache: Dictionary[String, Texture2D] = {}

static func clear_cache() -> void:
	_tex_cache.clear()

static func _get_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	if not ResourceLoader.exists(path):
		return null
	var t: Texture2D = load(path) as Texture2D
	if t != null:
		_tex_cache[path] = t
	return t

static func spawn_one_shot(
	parent: Node,
	sheet_path: String,
	p_hframes: int,
	p_fps: float,
	world_pos: Vector2,
	p_scale: Vector2 = Vector2(0.5, 0.5),
	tint: Color = Color.WHITE,
	z_ord: int = -1,
	drift: Vector2 = Vector2.ZERO
) -> PixelVFX:
	if parent == null or not is_instance_valid(parent):
		return null
	var tex: Texture2D = _get_tex(sheet_path)
	if tex == null:
		return null
	var fx := PixelVFX.new()
	fx.global_position = world_pos
	fx.scale = p_scale
	fx.z_as_relative = false
	fx.z_index = z_ord
	fx._setup(tex, p_hframes, p_fps, false, tint, drift)
	parent.add_child(fx)
	return fx

static func spawn_loop(
	parent: Node,
	sheet_path: String,
	p_hframes: int,
	p_fps: float,
	local_pos: Vector2,
	p_scale: Vector2 = Vector2(0.38, 0.38),
	tint: Color = Color(1.0, 1.0, 1.0, 0.36),
	z_ord: int = 4
) -> PixelVFX:
	if parent == null or not is_instance_valid(parent):
		return null
	var tex: Texture2D = _get_tex(sheet_path)
	if tex == null:
		return null
	var fx := PixelVFX.new()
	fx.position = local_pos
	fx.scale = p_scale
	fx.z_as_relative = false
	fx.z_index = z_ord
	fx._setup(tex, p_hframes, p_fps, true, tint, Vector2.ZERO)
	fx._t = randf_range(0.0, 2.0)
	parent.add_child(fx)
	return fx

func _setup(tex: Texture2D, p_hframes: int, p_fps: float, p_loop: bool, tint: Color, drift: Vector2) -> void:
	_hframes = maxi(p_hframes, 1)
	_fps = maxf(p_fps, 1.0)
	_loop = p_loop
	_drift_vel = drift
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.hframes = _hframes
	_sprite.frame = 0
	_sprite.modulate = tint
	add_child(_sprite)

func _process(delta: float) -> void:
	if _sprite == null:
		queue_free()
		return
	_t += delta
	if _drift_vel != Vector2.ZERO:
		global_position += _drift_vel * delta
	var frame_i: int = int(floor(_t * _fps))
	if _loop:
		_sprite.frame = frame_i % _hframes
	else:
		if frame_i >= _hframes:
			queue_free()
			return
		_sprite.frame = frame_i
