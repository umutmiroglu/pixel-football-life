class_name WeatherOverlay
extends Node2D

const WX_DIR: String = "res://assets/sprites/weather/"
const WX_ANIM_ICON_FRAMES: int = 8
const WX_ANIM_ICON_FRAME_SIZE: int = 32
const VIGNETTE_PATH: String = "res://assets/sprites/lights/vignette_320x180.png"
const GODRAY_SOFT_PATH: String = "res://assets/sprites/lights/godrays_soft_256.png"
const CLOUD_SCATTERED_PATH: String = "res://assets/sprites/weather/clouds/cloud_shadows_scattered_00.png"
const CLOUD_OVERCAST_PATH: String = "res://assets/sprites/weather/clouds/cloud_shadows_overcast_00.png"
const CLOUD_ALPHA_CLEAR: float = 0.08
const CLOUD_ALPHA_RAIN: float = 0.06

var _ground_sprite: Sprite2D = null
var _air_sprite: Sprite2D = null
var _cloud_sprite: Sprite2D = null
var _sunbeam_root: Node2D = null
var _firefly_root: Node2D = null
var _vignette_layer: CanvasLayer = null
var _vignette_rect: TextureRect = null

var _ground_frames: Array[Texture2D] = []
var _air_frames: Array[Texture2D] = []
var _firefly_frames: Array[Texture2D] = []
var _sunbeam_nodes: Array[Dictionary] = []
var _firefly_nodes: Array[Dictionary] = []

var _world_rect: Rect2 = Rect2(-560.0, -340.0, 1120.0, 680.0)
var _ground_fps: float = 11.0
var _air_fps: float = 10.0
var _air_wind: Vector2 = Vector2.ZERO
var _air_drift: Vector2 = Vector2.ZERO
var _cloud_drift: Vector2 = Vector2.ZERO
var _anim_t: float = 0.0
var _weather_kind: String = "clear"
var _is_night: bool = false
var _sunbeam_day_factor: float = 1.0
var _cloud_day_factor: float = 1.0

var _unshaded_mat: CanvasItemMaterial = null
var _add_unshaded_mat: CanvasItemMaterial = null

func _ready() -> void:
	z_index = 24

	_unshaded_mat = CanvasItemMaterial.new()
	_unshaded_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	_add_unshaded_mat = CanvasItemMaterial.new()
	_add_unshaded_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_add_unshaded_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# 1. Zemine sabitlenen yağmur sıçramaları (dünya uzayında!)
	_ground_sprite = Sprite2D.new()
	_ground_sprite.z_as_relative = false
	_ground_sprite.z_index = 2
	_ground_sprite.region_enabled = true
	_ground_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_ground_sprite.material = _unshaded_mat
	_ground_sprite.visible = false
	add_child(_ground_sprite)

	# 2. Havadaki yağmur / toz / yaprak / taç yaprak katmanı (dünya uzayında!)
	_air_sprite = Sprite2D.new()
	_air_sprite.region_enabled = true
	_air_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_air_sprite.material = _unshaded_mat
	_air_sprite.visible = false
	add_child(_air_sprite)

	# 2b. Gridwright Weather FX 256x256 kayan bulut gölgeleri (dünya uzayında, yumuşak atmosferik opaklıkta)
	_cloud_sprite = Sprite2D.new()
	_cloud_sprite.z_index = -2
	_cloud_sprite.region_enabled = true
	_cloud_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_cloud_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_cloud_sprite.material = _unshaded_mat
	_cloud_sprite.visible = false
	add_child(_cloud_sprite)

	# 3. Yumuşak hacimsel güneş huzmeleri (dünyadaki açık meydan/çim noktalarına sabit!)
	_sunbeam_root = Node2D.new()
	_sunbeam_root.z_index = -1
	add_child(_sunbeam_root)

	# 4. Doğal park/çeşme/çim alanlarında gezen ateş böcekleri (dünyaya sabit!)
	_firefly_root = Node2D.new()
	add_child(_firefly_root)
	_firefly_frames = _load_loop("fireflies", 16)

	# 5. Yalnızca ekran kenarını hafifçe karartan yumuşak gece vinyeti (CanvasLayer)
	_vignette_layer = CanvasLayer.new()
	_vignette_layer.layer = 1
	add_child(_vignette_layer)

	var v_holder := Control.new()
	v_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette_layer.add_child(v_holder)

	_vignette_rect = TextureRect.new()
	_vignette_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(VIGNETTE_PATH):
		_vignette_rect.texture = load(VIGNETTE_PATH) as Texture2D
	_vignette_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	v_holder.add_child(_vignette_rect)

func configure(
	weather_kind: String,
	time_minutes: int,
	world_rect: Rect2 = Rect2(-560.0, -340.0, 1120.0, 680.0),
	firefly_spots: Array[Vector2] = [],
	sunbeam_spots: Array[Vector2] = []
) -> void:
	_weather_kind = weather_kind
	_world_rect = world_rect
	_air_drift = Vector2.ZERO
	_air_wind = Vector2.ZERO

	_ground_frames.clear()
	_air_frames.clear()
	_ground_sprite.visible = false
	_air_sprite.visible = false

	var center_pos: Vector2 = _world_rect.get_center()
	_ground_sprite.position = center_pos
	_ground_sprite.region_rect = Rect2(Vector2.ZERO, _world_rect.size)
	_air_sprite.position = center_pos
	_air_sprite.region_rect = Rect2(Vector2.ZERO, _world_rect.size)

	_rebuild_clouds()
	_rebuild_sunbeams(sunbeam_spots)
	_rebuild_fireflies(firefly_spots)

	match weather_kind:
		"rain":
			_ground_frames = _load_loop("splash_light", 16)
			_air_frames = _load_loop("rain_medium", 16)
			_ground_fps = 12.0
			_air_fps = 15.0
			_air_wind = Vector2(-5.0, 0.0)
			_ground_sprite.modulate = Color(0.84, 0.92, 1.0, 0.48)
			_air_sprite.modulate = Color(0.85, 0.94, 1.0, 0.72)
			_ground_sprite.visible = not _ground_frames.is_empty()
			_air_sprite.visible = not _air_frames.is_empty()
		"sun_dust":
			_air_frames = _load_loop("dust_motes", 16)
			_air_fps = 7.0
			_air_wind = Vector2(-7.0, -3.0)
			_air_sprite.modulate = Color(1.0, 0.95, 0.76, 0.42)
			_air_sprite.visible = not _air_frames.is_empty()
		"confetti", "petals":
			_air_frames = _load_loop("petals", 16)
			_air_fps = 8.0
			_air_wind = Vector2(-10.0, -4.0)
			_air_sprite.modulate = Color(1.0, 0.96, 0.92, 0.80)
			_air_sprite.visible = not _air_frames.is_empty()
		"leaves":
			_air_frames = _load_loop("leaves_autumn", 16)
			_air_fps = 8.0
			_air_wind = Vector2(-12.0, -4.0)
			_air_sprite.modulate = Color(1.0, 0.94, 0.86, 0.78)
			_air_sprite.visible = not _air_frames.is_empty()

	update_time_of_day(time_minutes)

func _rebuild_clouds() -> void:
	if _cloud_sprite == null:
		return
	var cloud_path: String = CLOUD_OVERCAST_PATH if _weather_kind == "rain" else CLOUD_SCATTERED_PATH
	if ResourceLoader.exists(cloud_path):
		_cloud_sprite.texture = load(cloud_path) as Texture2D
		_cloud_sprite.position = _world_rect.get_center()
		_cloud_drift = Vector2.ZERO
		_cloud_sprite.region_rect = Rect2(Vector2.ZERO, _world_rect.size)
		_cloud_sprite.modulate = Color(1.0, 1.0, 1.0, CLOUD_ALPHA_CLEAR if _weather_kind != "rain" else CLOUD_ALPHA_RAIN)
	else:
		_cloud_sprite.texture = null

func _rebuild_sunbeams(spots: Array[Vector2]) -> void:
	for c in _sunbeam_root.get_children():
		c.queue_free()
	_sunbeam_nodes.clear()
	if not ResourceLoader.exists(GODRAY_SOFT_PATH):
		return
	var ray_tex: Texture2D = load(GODRAY_SOFT_PATH) as Texture2D
	if ray_tex == null:
		return

	var use_spots: Array[Vector2] = spots
	if use_spots.is_empty():
		use_spots = [_world_rect.get_center() + Vector2(-40.0, -20.0)]

	for i in range(use_spots.size()):
		var spr := Sprite2D.new()
		spr.texture = ray_tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		spr.material = _add_unshaded_mat
		spr.position = use_spots[i]
		spr.rotation = -0.16
		spr.scale = Vector2(0.85, 0.95)
		spr.modulate = Color(1.0, 0.94, 0.74, 0.11)
		_sunbeam_root.add_child(spr)
		_sunbeam_nodes.append({ "node": spr, "phase": float(i) * 1.9, "base_alpha": 0.10 })

func _rebuild_fireflies(spots: Array[Vector2]) -> void:
	for c in _firefly_root.get_children():
		c.queue_free()
	_firefly_nodes.clear()
	if _firefly_frames.is_empty():
		return

	var use_spots: Array[Vector2] = spots
	if use_spots.is_empty():
		use_spots = [_world_rect.get_center()]

	for i in range(use_spots.size()):
		var spr := Sprite2D.new()
		spr.texture = _firefly_frames[0]
		spr.material = _unshaded_mat
		spr.position = use_spots[i]
		spr.modulate = Color(1.0, 0.93, 0.58, 0.68)
		_firefly_root.add_child(spr)
		_firefly_nodes.append({
			"node": spr,
			"base_pos": use_spots[i],
			"phase": float(i) * 2.35,
			"frame_offset": (i * 5) % _firefly_frames.size()
		})

func update_time_of_day(time_minutes: int) -> void:
	_is_night = (time_minutes >= 19 * 60 + 30)

	# Güneş huzmeleri gündüz yumuşak, akşamüstü sönerek kaybolur
	if time_minutes < 16 * 60 + 30:
		_sunbeam_day_factor = 1.0
	elif time_minutes < 18 * 60:
		_sunbeam_day_factor = lerpf(1.0, 0.0, float(time_minutes - (16 * 60 + 30)) / 90.0)
	else:
		_sunbeam_day_factor = 0.0

	if _sunbeam_root != null:
		_sunbeam_root.visible = (_weather_kind == "sun_dust") and (_sunbeam_day_factor > 0.01)

	if time_minutes < 16 * 60 + 45:
		_cloud_day_factor = 1.0
	elif time_minutes < 18 * 60 + 15:
		_cloud_day_factor = lerpf(1.0, 0.0, float(time_minutes - (16 * 60 + 45)) / 90.0)
	else:
		_cloud_day_factor = 0.0

	if _cloud_sprite != null:
		_cloud_sprite.visible = (_cloud_sprite.texture != null) and (_cloud_day_factor > 0.01)
		var base_c_alpha: float = CLOUD_ALPHA_CLEAR if _weather_kind != "rain" else CLOUD_ALPHA_RAIN
		_cloud_sprite.modulate.a = base_c_alpha * _cloud_day_factor

	# Yağmursuz gecelerde yalnızca park/çeşme/çim alanlarında ateşböcekleri!
	if _firefly_root != null:
		_firefly_root.visible = _is_night and (_weather_kind != "rain") and (not _firefly_nodes.is_empty())

	# Gece hafif sinematik kenar vinyeti (ortası tam şeffaf smooth doku)
	if _vignette_rect != null:
		var v_alpha: float = 0.0
		if time_minutes >= 20 * 60 + 30:
			v_alpha = 0.30
		elif time_minutes >= 18 * 60 + 30:
			v_alpha = lerpf(0.0, 0.30, float(time_minutes - (18 * 60 + 30)) / 120.0)
		_vignette_rect.modulate = Color(1.0, 1.0, 1.0, v_alpha)

func _process(delta: float) -> void:
	_anim_t += delta

	if _ground_sprite != null and _ground_sprite.visible and not _ground_frames.is_empty():
		_ground_sprite.texture = _ground_frames[int(_anim_t * _ground_fps) % _ground_frames.size()]

	if _air_sprite != null and _air_sprite.visible and not _air_frames.is_empty():
		_air_sprite.texture = _air_frames[int(_anim_t * _air_fps) % _air_frames.size()]
		if _air_wind != Vector2.ZERO:
			_air_drift.x = fposmod(_air_drift.x - _air_wind.x * delta, 128.0)
			_air_drift.y = fposmod(_air_drift.y - _air_wind.y * delta, 128.0)
			_air_sprite.region_rect = Rect2(_air_drift, _world_rect.size)

	if _cloud_sprite != null and _cloud_sprite.visible:
		_cloud_drift.x = fposmod(_cloud_drift.x - 14.0 * delta, 256.0)
		_cloud_drift.y = fposmod(_cloud_drift.y - 4.5 * delta, 256.0)
		_cloud_sprite.region_rect = Rect2(_cloud_drift, _world_rect.size)

	if _sunbeam_root != null and _sunbeam_root.visible:
		for entry in _sunbeam_nodes:
			var spr: Sprite2D = entry["node"] as Sprite2D
			if is_instance_valid(spr):
				var ph: float = float(entry["phase"])
				var a: float = (float(entry["base_alpha"]) + 0.025 * sin(_anim_t * 0.7 + ph)) * _sunbeam_day_factor
				spr.modulate.a = clampf(a, 0.0, 0.16)

	if _firefly_root != null and _firefly_root.visible and not _firefly_frames.is_empty():
		var base_f: int = int(_anim_t * 6.0)
		for entry in _firefly_nodes:
			var spr: Sprite2D = entry["node"] as Sprite2D
			if not is_instance_valid(spr):
				continue
			var ph: float = float(entry["phase"])
			var f_idx: int = (base_f + int(entry["frame_offset"])) % _firefly_frames.size()
			spr.texture = _firefly_frames[f_idx]
			var bp: Vector2 = entry["base_pos"] as Vector2
			spr.position = bp + Vector2(sin(_anim_t * 0.65 + ph) * 5.0, cos(_anim_t * 0.85 + ph * 1.3) * 3.5)
			spr.modulate.a = 0.45 + 0.28 * (0.5 + 0.5 * sin(_anim_t * 1.4 + ph))

static func get_icon_path_for(weather_kind: String, time_minutes: int) -> String:
	var is_night: bool = (time_minutes >= 19 * 60 + 30)
	var is_sunset: bool = (time_minutes >= 16 * 60 + 30 and not is_night)
	if weather_kind == "rain":
		return WX_DIR + ("icons/icon_rainy_night.png" if is_night else "icons/icon_rain.png")
	if is_night:
		return WX_DIR + "icons/icon_clear_night.png"
	if is_sunset:
		return WX_DIR + "icons/icon_sunset.png"
	if weather_kind == "leaves":
		return WX_DIR + "icons/icon_windy.png"
	return WX_DIR + "icons/icon_sunny.png"

static func get_anim_icon_path_for(weather_kind: String, time_minutes: int) -> String:
	var is_night: bool = (time_minutes >= 19 * 60 + 30)
	var is_sunset: bool = (time_minutes >= 16 * 60 + 30 and not is_night)
	var is_sunrise: bool = (time_minutes < 8 * 60 + 30)
	var file_name: String = "icon_sunny.png"
	match weather_kind:
		"rain":
			file_name = "icon_rainy_night.png" if is_night else "icon_rain.png"
		"heavy_rain":
			file_name = "icon_rainy_night.png" if is_night else "icon_heavy_rain.png"
		"drizzle":
			file_name = "icon_rainy_night.png" if is_night else "icon_drizzle.png"
		"thunderstorm", "storm":
			file_name = "icon_thunderstorm.png"
		"fog":
			file_name = "icon_fog.png"
		"snow":
			file_name = "icon_snow.png"
		"cloudy", "overcast":
			file_name = "icon_cloudy_night.png" if is_night else "icon_cloudy.png"
		"leaves", "windy":
			file_name = "icon_clear_night.png" if is_night else "icon_windy.png"
		_:
			if is_night:
				file_name = "icon_clear_night.png"
			elif is_sunset:
				file_name = "icon_sunset.png"
			elif is_sunrise:
				file_name = "icon_sunrise.png"
			else:
				file_name = "icon_sunny.png"
	var anim_path: String = WX_DIR + "icons_anim/" + file_name
	if ResourceLoader.exists(anim_path):
		return anim_path
	return get_icon_path_for(weather_kind, time_minutes)

static func _load_loop(folder: String, count: int) -> Array[Texture2D]:
	var arr: Array[Texture2D] = []
	for i in count:
		var p: String = "%s%s/%s_%02d.png" % [WX_DIR, folder, folder, i]
		if ResourceLoader.exists(p):
			var t := load(p) as Texture2D
			if t != null:
				arr.append(t)
	return arr
