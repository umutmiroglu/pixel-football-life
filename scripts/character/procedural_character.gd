class_name ProceduralCharacter
extends Node2D

# Gridwright Modern People 160x64 (10x4 of 16x16):
# Satırlar: 0=Aşağı(Güney), 1=Sol(Batı), 2=Sağ(Doğu), 3=Yukarı(Kuzey)
# Sütunlar: 0..1=idle, 2..5=walk, 6..7=sit, 8..9=phone
const ROW_DOWN: int = 0
const ROW_LEFT: int = 1
const ROW_RIGHT: int = 2
const ROW_UP: int = 3
const COLS_PER_ROW: int = 10

const MODERN_DIR: String = "res://assets/sprites/character/modern/"

@onready var shadow_sprite: Sprite2D = $Shadow
@onready var body_sprite: Sprite2D = $BodySprite
@onready var shoes_sprite: Sprite2D = $ShoesSprite
@onready var bottom_sprite: Sprite2D = $BottomSprite
@onready var top_sprite: Sprite2D = $TopSprite
@onready var beard_sprite: Sprite2D = $BeardSprite
@onready var hair_sprite: Sprite2D = $HairSprite
@onready var accessory_sprite: Sprite2D = $AccessorySprite
@onready var headwear_sprite: Sprite2D = get_node_or_null("HeadwearSprite") as Sprite2D

var appearance: CharacterAppearance = null
var enable_ambient_phone: bool = false
var force_sit_pose: bool = false
var force_phone_pose: bool = false

var _anim_time: float = 0.0
var _idle_phase: float = 0.0
var _breath_exertion: float = 0.0 # 0.0 = sakin nefes, 1.0 = koştuktan sonra hızlı nefes nefese
var _current_row: int = ROW_DOWN
var _current_col: int = 0
var _locomotion_hold_timer: float = 0.0
var _phone_mode: bool = false
var _phone_timer: float = 0.0

static var _texture_cache: Dictionary[String, Texture2D] = {}

static func clear_cache() -> void:
	_texture_cache.clear()

func _ready() -> void:
	_idle_phase = randf_range(0.0, 2.0)
	_phone_timer = randf_range(4.0, 9.5)
	if appearance == null:
		apply_appearance(CharacterAppearance.new())
	else:
		apply_appearance(appearance)

func _process(delta: float) -> void:
	if body_sprite == null:
		return
	if _locomotion_hold_timer > 0.0:
		_locomotion_hold_timer -= delta
		return

	_breath_exertion = move_toward(_breath_exertion, 0.0, delta * 0.28)
	var breath_fps: float = lerpf(1.05, 2.8, _breath_exertion)
	_idle_phase += delta * breath_fps

	if force_sit_pose:
		_current_col = 6 + (int(floor(_idle_phase)) % 2)
		_apply_frame(_current_row, _current_col)
		return

	if force_phone_pose:
		_current_col = 8 + (int(floor(_idle_phase * 2.0)) % 2)
		_apply_frame(_current_row, _current_col)
		return

	if enable_ambient_phone:
		_phone_timer -= delta
		if _phone_timer <= 0.0:
			_phone_mode = not _phone_mode
			_phone_timer = randf_range(2.6, 4.8) if _phone_mode else randf_range(5.5, 11.0)
		if _phone_mode:
			_current_col = 8 + (int(floor(_idle_phase * 2.0)) % 2)
			_apply_frame(_current_row, _current_col)
			return

	_current_col = int(floor(_idle_phase)) % 2
	_apply_frame(_current_row, _current_col)

func apply_appearance(data: CharacterAppearance) -> void:
	appearance = data
	if body_sprite == null:
		return

	# 1. Ten rengi / temel beden (Modern People kendi piksel gölgeli 5 ten tonunu kullanır)
	body_sprite.texture = _load_tex("body/body_%s.png" % data.get_mp_body_key())
	body_sprite.self_modulate = Color.WHITE

	# 2. Rol & cinsiyete göre kıyafet + ayakkabı katmanları
	var top_file: String = "top/tshirt_tint.png"
	var bottom_file: String = "bottom/shorts_tint.png"
	var shoes_file: String = "shoes/shoes_tint.png"
	var top_col: Color = data.primary_color
	var shoes_col: Color = Color(0.24, 0.26, 0.32, 1.0)
	var show_bottom: bool = true

	match data.outfit_style:
		&"kit":
			top_file = "top/kit_striped_tint.png" if ResourceLoader.exists(MODERN_DIR + "top/kit_striped_tint.png") else "top/tshirt_tint.png"
			bottom_file = "bottom/shorts_tint.png"
			shoes_file = "shoes/shoes_tint.png"
			shoes_col = Color(0.92, 0.94, 0.98, 1.0) if (data.legs_idx % 2 == 0) else Color(0.22, 0.24, 0.30, 1.0)
		&"bib":
			top_file = "top/tank_tint.png"
			bottom_file = "bottom/shorts_tint.png"
			shoes_file = "shoes/shoes_tint.png"
			shoes_col = Color(0.92, 0.94, 0.98, 1.0) if (data.legs_idx % 2 == 0) else Color(0.22, 0.24, 0.30, 1.0)
		&"suit":
			top_file = "top/shirt_tie_tint.png" if (data.body_idx % 2 == 0) else "top/blazer_tint.png"
			bottom_file = "bottom/pants_tint.png"
			shoes_file = "shoes/shoes_tint.png"
			shoes_col = Color(0.20, 0.18, 0.18, 1.0)
		&"coach":
			top_file = "top/coat_tint.png" if (data.body_idx % 2 == 0) else "top/hoodie_tint.png"
			bottom_file = "bottom/pants_tint.png"
			shoes_file = "shoes/shoes_tint.png"
			shoes_col = Color(0.24, 0.26, 0.30, 1.0)
		&"doctor":
			top_file = "top/coat_tint.png"
			top_col = Color(0.95, 0.97, 0.99, 1.0)
			bottom_file = "bottom/pants_tint.png"
			shoes_file = "shoes/shoes_tint.png"
			shoes_col = Color(0.24, 0.28, 0.34, 1.0)
		&"chef":
			top_file = "top/shirt_tie_tint.png"
			top_col = Color(0.96, 0.96, 0.98, 1.0) if (data.body_idx % 2 == 0) else Color(0.24, 0.23, 0.27, 1.0)
			bottom_file = "bottom/pants_tint.png"
			shoes_file = "shoes/shoes_tint.png"
			shoes_col = Color(0.18, 0.18, 0.22, 1.0)
		&"uniform":
			top_file = "top/blazer_tint.png"
			bottom_file = "bottom/skirt_tint.png" if data.is_female else "bottom/pants_tint.png"
			shoes_file = "shoes/shoes_tint.png"
			shoes_col = Color(0.18, 0.20, 0.26, 1.0)
		&"smart":
			if data.is_female and (data.body_idx % 2 == 0):
				top_file = "top/dress_tint.png"
				show_bottom = false
			else:
				top_file = "top/shirt_tie_tint.png"
				bottom_file = "bottom/skirt_tint.png" if data.is_female else "bottom/pants_tint.png"
			shoes_file = "shoes/boots_tint.png"
			shoes_col = Color(0.28, 0.22, 0.20, 1.0)
		_:
			# &"casual" (barista, esnaf, sivil, yan görev konukları)
			if data.is_female and (data.body_idx % 3 == 0):
				top_file = "top/dress_tint.png"
				show_bottom = false
			else:
				top_file = "top/sweater_tint.png" if (data.body_idx % 2 == 0) else "top/hoodie_tint.png"
				bottom_file = "bottom/skirt_tint.png" if (data.is_female and data.legs_idx % 2 == 0) else "bottom/pants_tint.png"
			shoes_file = "shoes/shoes_tint.png"
			shoes_col = Color(0.32, 0.28, 0.26, 1.0)

	if (data.outfit_style == &"kit" or data.outfit_style == &"bib") and data.boot_tint_override.a > 0.05:
		shoes_file = "shoes/boots_tint.png" if ResourceLoader.exists(MODERN_DIR + "shoes/boots_tint.png") else "shoes/shoes_tint.png"
		shoes_col = data.boot_tint_override

	shoes_sprite.texture = _load_tex(shoes_file)
	shoes_sprite.self_modulate = shoes_col

	bottom_sprite.visible = show_bottom
	if show_bottom:
		bottom_sprite.texture = _load_tex(bottom_file)
		bottom_sprite.self_modulate = data.secondary_color

	top_sprite.texture = _load_tex(top_file)
	top_sprite.self_modulate = top_col

	# 3. Sakal / bıyık (kadınlarda daima kapalı)
	var b_key: String = data.get_beard_key()
	if b_key == "none":
		beard_sprite.visible = false
	else:
		beard_sprite.visible = true
		var b_file: String = "beard/mustache_tint.png" if b_key == "moustache" else "beard/beard_tint.png"
		beard_sprite.texture = _load_tex(b_file)
		var b_col: Color = data.get_mp_hair_tint()
		if b_key == "stubble":
			b_col.a = 0.65
		beard_sprite.self_modulate = b_col

	# 4. Saç katmanı (yeni 5 portre saç stili en yakın 16x16 siluete eşlenir)
	hair_sprite.texture = _load_tex("hair/hair_%s_tint.png" % data.get_mp_hair_style_key())
	hair_sprite.self_modulate = data.get_mp_hair_tint()

	# 5. Yüz aksesuarı (16x16 yürüyen sprite'da yalnızca gözlük / güneş gözlüğü)
	var acc_key: String = data.get_accessory_key()
	if acc_key == "glasses" or acc_key == "sunglasses":
		accessory_sprite.visible = true
		accessory_sprite.texture = _load_tex("accessory/%s.png" % acc_key)
		accessory_sprite.self_modulate = Color.WHITE
	else:
		accessory_sprite.visible = false

	# 6. Şapka / kulaklık / sırt çantası / baret katmanı (16x16)
	if headwear_sprite != null:
		var hw_key: String = data.get_headwear_key()
		var hw_file: String = ""
		var hw_tint: Color = Color.WHITE
		match hw_key:
			"beanie":
				hw_file = "accessory/beanie_tint.png"
				hw_tint = data.primary_color.lerp(Color(0.24, 0.28, 0.36, 1.0), 0.35)
			"cap":
				hw_file = "accessory/cap_tint.png"
				hw_tint = data.primary_color
			"headset":
				hw_file = "accessory/headphones_tint.png"
				hw_tint = Color(0.22, 0.24, 0.30, 1.0) if (data.body_idx % 2 == 0) else Color(0.88, 0.90, 0.95, 1.0)
			"backpack":
				hw_file = "accessory/backpack_tint.png"
				hw_tint = Color(0.32, 0.38, 0.48, 1.0)
			"hardhat":
				hw_file = "accessory/hardhat_yellow.png"
				hw_tint = Color.WHITE
		if hw_file.is_empty():
			headwear_sprite.visible = false
		else:
			headwear_sprite.visible = true
			headwear_sprite.texture = _load_tex(hw_file)
			headwear_sprite.self_modulate = hw_tint

	_apply_frame(_current_row, _current_col)

func set_breath_exertion(val: float) -> void:
	_breath_exertion = clampf(val, 0.0, 1.0)

func set_pose(pose_name: StringName) -> void:
	_locomotion_hold_timer = 0.0
	force_sit_pose = (pose_name == &"sit")
	force_phone_pose = (pose_name == &"phone")
	if force_sit_pose:
		_current_col = 6
	elif force_phone_pose:
		_current_col = 8
	else:
		_current_col = 0
	if body_sprite != null:
		_apply_frame(_current_row, _current_col)

func face_direction(dir: Vector2) -> void:
	if dir.length_squared() <= 0.001:
		return
	if absf(dir.x) > absf(dir.y):
		_current_row = ROW_RIGHT if dir.x > 0.0 else ROW_LEFT
	else:
		_current_row = ROW_DOWN if dir.y > 0.0 else ROW_UP
	if body_sprite != null:
		_apply_frame(_current_row, _current_col)

func update_locomotion(world_velocity: Vector2, world_facing: Vector2, delta: float, camera_rot: float = 0.0) -> void:
	if delta > 0.0:
		_locomotion_hold_timer = 0.15
	rotation = camera_rot

	var speed: float = world_velocity.length()
	var ref_dir: Vector2 = world_velocity.normalized() if speed > 10.0 else world_facing
	var screen_dir: Vector2 = ref_dir.rotated(-camera_rot)

	if screen_dir.length_squared() > 0.01:
		if absf(screen_dir.x) > absf(screen_dir.y):
			_current_row = ROW_RIGHT if screen_dir.x > 0.0 else ROW_LEFT
		else:
			_current_row = ROW_DOWN if screen_dir.y > 0.0 else ROW_UP

	if speed > 10.0:
		# Sprint/depar sırasında efor birikir; normal yürüyüşte efor yavaşça sakinleşir
		if speed >= 74.0:
			_breath_exertion = move_toward(_breath_exertion, 1.0, delta * 1.6)
		else:
			_breath_exertion = move_toward(_breath_exertion, 0.0, delta * 0.35)
		var fps: float = clampf(speed * 0.125, 3.8, 9.5)
		_anim_time += delta * fps
		_current_col = 2 + (int(floor(_anim_time)) % 4)
	else:
		_anim_time = 0.0
		_breath_exertion = move_toward(_breath_exertion, 0.0, delta * 0.28)
		var breath_fps: float = lerpf(1.05, 2.8, _breath_exertion)
		_idle_phase += delta * breath_fps
		_current_col = int(floor(_idle_phase)) % 2

	_apply_frame(_current_row, _current_col)

func _apply_frame(row: int, col: int) -> void:
	var frame_idx: int = row * COLS_PER_ROW + col
	body_sprite.frame = frame_idx
	shoes_sprite.frame = frame_idx
	bottom_sprite.frame = frame_idx
	top_sprite.frame = frame_idx
	beard_sprite.frame = frame_idx
	hair_sprite.frame = frame_idx
	accessory_sprite.frame = frame_idx
	if headwear_sprite != null:
		headwear_sprite.frame = frame_idx

static func _load_tex(rel_path: String) -> Texture2D:
	var path: String = MODERN_DIR + rel_path
	if _texture_cache.has(path):
		return _texture_cache[path]
	if not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	if tex != null:
		_texture_cache[path] = tex
	return tex
