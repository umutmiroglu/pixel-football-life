class_name CharacterPortrait
extends Control

# Gridwright Pixel Portraits 64x64 (resmi stack sırası: hair_back -> body -> outfit -> eyes -> beard -> hair -> brows -> accessory)
# 256x512 animasyonlu katmanlar (eyes, brows): 4 sütun (0=still, 1=blink, 2=talk1, 3=talk2) x 8 duygu satırı
const EXPR_NEUTRAL: int = 0
const EXPR_HAPPY: int = 1
const EXPR_SAD: int = 2
const EXPR_ANGRY: int = 3
const EXPR_SURPRISED: int = 4
const EXPR_THINKING: int = 5
const EXPR_SCARED: int = 6
const EXPR_HURT: int = 7

const LAYERS_DIR: String = "res://assets/sprites/portraits/layers/"

const SUIT_OUTFITS: PackedStringArray = [
	"outfit/outfit_suit_navy.png",
	"outfit/outfit_suit_black.png",
	"outfit/outfit_suit_grey.png",
	"outfit/outfit_suit_brown.png",
	"outfit/outfit_shirt_tie_white_navy.png",
	"outfit/outfit_shirt_tie_blue_navy.png",
	"outfit/outfit_shirt_tie_white_black.png"
]
const COACH_OUTFITS: PackedStringArray = [
	"outfit/outfit_hoodie_navy.png",
	"outfit/outfit_leather_jacket_black.png",
	"outfit/outfit_hoodie_grey.png"
]
const SMART_OUTFITS: PackedStringArray = [
	"outfit/outfit_shirt_tie_white_red.png",
	"outfit/outfit_sweater_purple.png",
	"outfit/outfit_leather_jacket_brown.png",
	"outfit/outfit_shirt_tie_blue_navy.png"
]
const CASUAL_FEMALE_OUTFITS: PackedStringArray = [
	"outfit/outfit_sweater_green.png",
	"outfit/outfit_sweater_cream.png",
	"outfit/outfit_sweater_mustard.png",
	"outfit/outfit_hoodie_green.png"
]
const CASUAL_MALE_OUTFITS: PackedStringArray = [
	"outfit/outfit_sweater_mustard.png",
	"outfit/outfit_hoodie_red.png",
	"outfit/outfit_hoodie_grey.png",
	"outfit/outfit_tshirt_blue.png",
	"outfit/outfit_tshirt_black.png",
	"outfit/outfit_tshirt_green.png",
	"outfit/outfit_tshirt_yellow.png"
]
const DOCTOR_OUTFITS: PackedStringArray = [
	"outfit/outfit_labcoat_white.png"
]
const CHEF_OUTFITS: PackedStringArray = [
	"outfit/outfit_chef_white.png",
	"outfit/outfit_chef_black.png"
]
const UNIFORM_OUTFITS: PackedStringArray = [
	"outfit/outfit_uniform_navy.png",
	"outfit/outfit_uniform_teal.png",
	"outfit/outfit_uniform_grey.png",
	"outfit/outfit_uniform_red.png"
]

const BEANIE_HEADWEAR: PackedStringArray = [
	"headwear/head_beanie_navy.png",
	"headwear/head_beanie_grey.png",
	"headwear/head_beanie_green.png",
	"headwear/head_beanie_red.png"
]
const CAP_HEADWEAR: PackedStringArray = [
	"headwear/head_cap_black.png",
	"headwear/head_cap_blue.png",
	"headwear/head_cap_red.png"
]
const BANDANA_HEADWEAR: PackedStringArray = [
	"headwear/head_bandana_black.png",
	"headwear/head_bandana_blue.png",
	"headwear/head_bandana_red.png"
]
const HEADSET_HEADWEAR: PackedStringArray = [
	"headwear/head_headset_black.png",
	"headwear/head_headset_white.png"
]
const HARDHAT_HEADWEAR: PackedStringArray = [
	"headwear/head_hardhat_yellow.png",
	"headwear/head_hardhat_orange.png"
]

@onready var layers_root: Node2D = $LayersRoot
@onready var hair_back_sprite: Sprite2D = $LayersRoot/HairBackSprite
@onready var body_sprite: Sprite2D = $LayersRoot/BodySprite
@onready var outfit_sprite: Sprite2D = $LayersRoot/OutfitSprite
@onready var eyes_sprite: Sprite2D = $LayersRoot/EyesSprite
@onready var beard_sprite: Sprite2D = $LayersRoot/BeardSprite
@onready var hair_front_sprite: Sprite2D = $LayersRoot/HairFrontSprite
@onready var brows_sprite: Sprite2D = $LayersRoot/BrowsSprite
@onready var accessory_sprite: Sprite2D = $LayersRoot/AccessorySprite
@onready var headwear_sprite: Sprite2D = get_node_or_null("LayersRoot/HeadwearSprite") as Sprite2D

var appearance: CharacterAppearance = null

var _expr_row: int = EXPR_NEUTRAL
var _talk_timer: float = 0.0
var _talk_phase: float = 0.0
var _blink_cooldown: float = 2.8
var _blink_timer: float = 0.0

static var _tex_cache: Dictionary[String, Texture2D] = {}

static func clear_cache() -> void:
	_tex_cache.clear()

func _ready() -> void:
	_blink_cooldown = randf_range(2.2, 4.2)
	_fit_layers_to_box()
	if appearance != null:
		apply_appearance(appearance)
	else:
		_apply_frame(0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_layers_to_box()

func _fit_layers_to_box() -> void:
	if layers_root == null:
		return
	var box_dim: float = minf(size.x, size.y)
	if box_dim <= 1.0:
		box_dim = minf(custom_minimum_size.x, custom_minimum_size.y)
	if box_dim <= 1.0:
		box_dim = 64.0
	var s: float = box_dim / 64.0
	layers_root.scale = Vector2(s, s)
	layers_root.position = (size - Vector2(64.0, 64.0) * s) * 0.5

func apply_appearance(data: CharacterAppearance) -> void:
	appearance = data
	if body_sprite == null or data == null:
		return

	var hair_style: String = data.get_hair_style_key()
	var hair_col: String = data.get_pp_hair_color_key()

	# 1. Hair back (uzun / küt / kıvırcık / at kuyruğu arka saç)
	if data.has_portrait_hair_back():
		hair_back_sprite.visible = true
		hair_back_sprite.texture = _load_tex("hair_back/hairback_%s_%s.png" % [hair_style, hair_col])
	else:
		hair_back_sprite.visible = false

	# 2. Body (6 doğal insan ten tonu, yuvarlak kulak)
	body_sprite.texture = _load_tex("body/body_%s_round.png" % data.get_pp_body_key())

	# 3. Outfit (kulüp forması ve antrenman yeleği dinamik boyanır, sivil/başkan/hoca doğal Gridwright kıyafetleri giyer)
	if data.outfit_style == &"kit":
		var kit_rel: String = "outfit/outfit_kit_striped_tint.png" if ResourceLoader.exists(LAYERS_DIR + "outfit/outfit_kit_striped_tint.png") else "outfit/outfit_kit_tint.png"
		outfit_sprite.texture = _load_tex(kit_rel)
		outfit_sprite.self_modulate = data.primary_color
	elif data.outfit_style == &"bib":
		var bib_rel: String = "outfit/outfit_bib_tint.png" if ResourceLoader.exists(LAYERS_DIR + "outfit/outfit_bib_tint.png") else "outfit/outfit_kit_tint.png"
		outfit_sprite.texture = _load_tex(bib_rel)
		outfit_sprite.self_modulate = data.primary_color
	else:
		outfit_sprite.self_modulate = Color.WHITE
		var pool: PackedStringArray = CASUAL_FEMALE_OUTFITS if data.is_female else CASUAL_MALE_OUTFITS
		match data.outfit_style:
			&"suit":
				pool = SUIT_OUTFITS
			&"coach":
				pool = COACH_OUTFITS
			&"smart":
				pool = SMART_OUTFITS
			&"doctor":
				pool = DOCTOR_OUTFITS
			&"chef":
				pool = CHEF_OUTFITS
			&"uniform":
				pool = UNIFORM_OUTFITS
		outfit_sprite.texture = _load_tex(pool[data.body_idx % pool.size()])

	# 4. Eyes + mouth (256x512 = 4x8)
	eyes_sprite.texture = _load_tex("eyes/eyes_%s.png" % data.get_eye_color_key())

	# 5. Beard (kadınlarda daima gizli)
	var b_key: String = data.get_beard_key()
	if b_key == "none":
		beard_sprite.visible = false
	else:
		beard_sprite.visible = true
		beard_sprite.texture = _load_tex("beard/beard_%s_%s.png" % [b_key, hair_col])

	# 6. Hair front
	hair_front_sprite.texture = _load_tex("hair/hair_%s_%s.png" % [hair_style, hair_col])

	# 7. Brows (256x512 = 4x8 — saçın üstünde çizilir ki ifade net okunsun)
	brows_sprite.texture = _load_tex("brows/brows_%s.png" % hair_col)

	# 8. Accessory (gözlük, güneş gözlüğü, yara bandı, yüz izi, küpe)
	var acc_key: String = data.get_accessory_key()
	var acc_rel: String = ""
	match acc_key:
		"glasses":
			acc_rel = "accessory/acc_glasses_gold.png" if (data.outfit_style == &"suit" or data.outfit_style == &"doctor") else "accessory/acc_glasses_black.png"
		"sunglasses":
			acc_rel = "accessory/acc_sunglasses_black.png"
		"bandage":
			acc_rel = "accessory/acc_bandage_beige.png"
		"scar":
			acc_rel = "accessory/acc_scar_red.png"
		"earrings_gold":
			acc_rel = "accessory/acc_earrings_gold.png"
		"earrings_silver":
			acc_rel = "accessory/acc_earrings_silver.png"
	if acc_rel.is_empty():
		accessory_sprite.visible = false
	else:
		accessory_sprite.visible = true
		accessory_sprite.texture = _load_tex(acc_rel)

	# 9. Headwear (bere, şapka, bandana, kulaklık, aşçı şapkası, baret, polis şapkası)
	if headwear_sprite != null:
		var hw_key: String = data.get_headwear_key()
		var hw_rel: String = ""
		match hw_key:
			"beanie":
				hw_rel = BEANIE_HEADWEAR[data.body_idx % BEANIE_HEADWEAR.size()]
			"cap":
				hw_rel = CAP_HEADWEAR[data.body_idx % CAP_HEADWEAR.size()]
			"bandana":
				hw_rel = BANDANA_HEADWEAR[data.body_idx % BANDANA_HEADWEAR.size()]
			"headset":
				hw_rel = HEADSET_HEADWEAR[data.body_idx % HEADSET_HEADWEAR.size()]
			"chef_hat":
				hw_rel = "headwear/head_chef_hat_white.png"
			"hardhat":
				hw_rel = HARDHAT_HEADWEAR[data.body_idx % HARDHAT_HEADWEAR.size()]
			"police_cap":
				hw_rel = "headwear/head_police_cap_navy.png"
		if hw_rel.is_empty():
			headwear_sprite.visible = false
		else:
			headwear_sprite.visible = true
			headwear_sprite.texture = _load_tex(hw_rel)

	_fit_layers_to_box()
	_apply_frame(0)

func set_expression(expr_row: int, talk_duration: float = 0.0) -> void:
	_expr_row = clampi(expr_row, 0, 7)
	_talk_timer = maxf(talk_duration, 0.0)
	_talk_phase = 0.0
	_blink_timer = 0.0
	_apply_frame(2 if _talk_timer > 0.0 else 0)

func set_mood_from_text(mood_str: String, talk_duration: float = 1.05) -> void:
	set_expression(parse_mood(mood_str), talk_duration)

func trigger_talk(duration: float = 1.0) -> void:
	_talk_timer = maxf(duration, 0.0)
	_talk_phase = 0.0

func _process(delta: float) -> void:
	if not is_visible_in_tree() or eyes_sprite == null:
		return

	if _talk_timer > 0.0:
		_talk_timer -= delta
		_talk_phase += delta * 9.5
		var step: int = int(floor(_talk_phase)) % 4
		# Doğal konuşma ritmi: talk1 -> talk2 -> talk1 -> still
		var col: int = 2 if (step == 0 or step == 2) else (3 if step == 1 else 0)
		_apply_frame(col)
		if _talk_timer <= 0.0:
			_apply_frame(0)
		return

	if _blink_timer > 0.0:
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			_apply_frame(0)
	else:
		_blink_cooldown -= delta
		if _blink_cooldown <= 0.0:
			_blink_timer = 0.13
			_blink_cooldown = randf_range(2.6, 4.6)
			_apply_frame(1)

func _apply_frame(col: int) -> void:
	if eyes_sprite == null or brows_sprite == null:
		return
	var f_idx: int = _expr_row * 4 + clampi(col, 0, 3)
	eyes_sprite.frame = f_idx
	brows_sprite.frame = f_idx

static func parse_mood(mood_text: String) -> int:
	var s: String = mood_text.to_lower().strip_edges()
	if s.is_empty():
		return EXPR_NEUTRAL
	if s.contains("happy") or s.contains("mutlu") or s.contains("nese") or s.contains("neşe") or s.contains("heyecan") or s.contains("gulum") or s.contains("gülüm") or s.contains("sevinc") or s.contains("gurur") or s.contains("keyif") or s.contains("samimi") or s.contains("flort"):
		return EXPR_HAPPY
	if s.contains("angry") or s.contains("kizgin") or s.contains("kızgın") or s.contains("ofke") or s.contains("öfke") or s.contains("sert") or s.contains("sinir") or s.contains("agresif") or s.contains("tehdit") or s.contains("kibir"):
		return EXPR_ANGRY
	if s.contains("sad") or s.contains("uzgun") or s.contains("üzgün") or s.contains("kirgin") or s.contains("kırgın") or s.contains("buruk") or s.contains("mahcup") or s.contains("pisman") or s.contains("pişman") or s.contains("agla"):
		return EXPR_SAD
	if s.contains("surpris") or s.contains("saskin") or s.contains("şaşkın") or s.contains("sok") or s.contains("şok") or s.contains("hayret") or s.contains("flas"):
		return EXPR_SURPRISED
	if s.contains("scared") or s.contains("kork") or s.contains("endise") or s.contains("endişe") or s.contains("panik") or s.contains("tedirgin") or s.contains("gergin") or s.contains("stres"):
		return EXPR_SCARED
	if s.contains("hurt") or s.contains("yorgun") or s.contains("bitkin") or s.contains("hasta") or s.contains("hangover") or s.contains("sakat") or s.contains("yarali") or s.contains("perisan"):
		return EXPR_HURT
	if s.contains("think") or s.contains("dusun") or s.contains("düşün") or s.contains("taktik") or s.contains("ciddi") or s.contains("suphe") or s.contains("şüphe") or s.contains("merak") or s.contains("soguk") or s.contains("soğuk") or s.contains("gizem"):
		return EXPR_THINKING
	return EXPR_NEUTRAL

static func _load_tex(rel_path: String) -> Texture2D:
	var path: String = LAYERS_DIR + rel_path
	if _tex_cache.has(path):
		return _tex_cache[path]
	if not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	if tex != null:
		_tex_cache[path] = tex
	return tex
