class_name CharacterAppearance
extends Resource

# Geriye dönük kayıt uyumu + Gridwright Modern People (16x16) & Pixel Portraits (64x64) 1-e-1 eşleşmesi
const VARIANT_COUNT: int = 7

const SKIN_PALETTE: Array[Color] = [
	Color(0.98, 0.86, 0.76, 1.0), # 0: Çok açık
	Color(0.94, 0.77, 0.63, 1.0), # 1: Açık
	Color(0.87, 0.67, 0.50, 1.0), # 2: Buğday / Akdeniz
	Color(0.76, 0.54, 0.38, 1.0), # 3: Zeytin / Esmer
	Color(0.62, 0.41, 0.27, 1.0), # 4: Esmer
	Color(0.47, 0.30, 0.20, 1.0), # 5: Koyu esmer
	Color(0.33, 0.20, 0.14, 1.0), # 6: Koyu
]

const SKIN_MP_KEYS: PackedStringArray = ["pale", "light", "tan", "tan", "brown", "brown", "dark"]
const SKIN_PP_KEYS: PackedStringArray = ["pale", "light", "tan", "olive", "brown", "brown", "dark"]
const SKIN_LABELS: PackedStringArray = ["Cok Acik", "Acik", "Bugday", "Zeytin", "Esmer", "Koyu Es.", "Koyu"]

const HAIR_PALETTE: Array[Color] = [
	Color(0.11, 0.10, 0.12, 1.0), # 0: Siyah
	Color(0.24, 0.16, 0.11, 1.0), # 1: Koyu kahve
	Color(0.44, 0.28, 0.16, 1.0), # 2: Kestane
	Color(0.78, 0.62, 0.28, 1.0), # 3: Sarışın
	Color(0.68, 0.28, 0.14, 1.0), # 4: Kızıl
	Color(0.66, 0.68, 0.72, 1.0), # 5: Kır / Gümüş
	Color(0.92, 0.88, 0.58, 1.0), # 6: Platin
]

# Modern People gri tonlamalı *_tint.png katmanları için optimize edilmiş canlı saç tonları
const MP_HAIR_TINT_PALETTE: Array[Color] = [
	Color(0.22, 0.21, 0.26, 1.0), # 0: Siyah
	Color(0.42, 0.28, 0.20, 1.0), # 1: Koyu kahve
	Color(0.62, 0.38, 0.24, 1.0), # 2: Kestane
	Color(0.94, 0.80, 0.42, 1.0), # 3: Sarışın
	Color(0.82, 0.36, 0.22, 1.0), # 4: Kızıl
	Color(0.82, 0.85, 0.90, 1.0), # 5: Kır / Gümüş
	Color(0.98, 0.94, 0.68, 1.0), # 6: Platin
]

const HAIR_STYLES: PackedStringArray = [
	"short", "spiky", "buzz", "curly", "long", "bob", "ponytail", "bun",
	"sidepart", "slick", "mohawk", "braids", "pigtails"
]
const HAIR_BACK_STYLES: PackedStringArray = ["curly", "long", "bob", "ponytail"]
const HAIR_STYLE_LABELS: PackedStringArray = [
	"Kisa", "Dik", "Tras", "Kivircik", "Uzun", "Kut", "At Kuyr.", "Topuz",
	"Yan Ayrim", "Joleli", "Mohawk", "Orgu", "Iki Orgu"
]
const MP_HAIR_FALLBACKS: Dictionary = {
	"sidepart": "short",
	"slick": "short",
	"mohawk": "spiky",
	"braids": "long",
	"pigtails": "ponytail"
}

const HAIR_COLOR_KEYS: PackedStringArray = ["black", "brown", "chestnut", "blonde", "auburn", "silver", "blonde"]
const HAIR_COLOR_LABELS: PackedStringArray = ["Siyah", "Kahve", "Kestane", "Sari", "Kizil", "Kir", "Platin"]

const BEARD_KEYS: PackedStringArray = ["none", "stubble", "moustache", "goatee", "full", "long"]
const BEARD_LABELS: PackedStringArray = ["Yok", "Kirli", "Biyik", "Keci", "Tam", "Uzun"]

const EYE_COLOR_KEYS: PackedStringArray = ["brown", "dark", "blue", "green", "grey", "amber"]
const EYE_COLOR_LABELS: PackedStringArray = ["Kahve", "Koyu", "Mavi", "Yesil", "Gri", "Ela"]

const ACCESSORY_KEYS: PackedStringArray = [
	"none", "glasses", "sunglasses", "bandage", "scar", "earrings_gold", "earrings_silver"
]
const ACCESSORY_LABELS: PackedStringArray = [
	"Yok", "Gozluk", "Gunes G.", "Yara B.", "Yuz Izi", "Altin K.", "Gumus K."
]

const HEADWEAR_KEYS: PackedStringArray = [
	"", "beanie", "cap", "bandana", "headset", "chef_hat", "hardhat", "police_cap", "backpack"
]

const MALE_HAIR_POOL: Array[int] = [0, 1, 2, 3, 8, 9, 10]
const FEMALE_HAIR_POOL: Array[int] = [4, 5, 6, 7, 3, 11, 12]

@export_range(0, 6) var body_idx: int = 0
@export_range(0, 6) var legs_idx: int = 0
@export_range(0, 6) var face_idx: int = 0
@export_range(0, 12) var hair_idx: int = 0
@export_range(0, 5) var beard_idx: int = 0

@export_range(0, 6) var skin_color_idx: int = 2
@export_range(0, 6) var hair_color_idx: int = 1
@export_range(0, 5) var eye_color_idx: int = 0
@export_range(0, 6) var accessory_idx: int = 0

@export var is_female: bool = false
@export var outfit_style: StringName = &"kit" # &"kit", &"bib", &"suit", &"coach", &"smart", &"casual", &"doctor", &"chef", &"uniform"
@export var headwear_id: StringName = &""

@export var primary_color: Color = Color(0.16, 0.55, 0.96, 1.0)
@export var secondary_color: Color = Color(0.92, 0.94, 0.98, 1.0)
@export var boot_tint_override: Color = Color(0.0, 0.0, 0.0, 0.0)

func get_skin_color() -> Color:
	return SKIN_PALETTE[clampi(skin_color_idx, 0, SKIN_PALETTE.size() - 1)]

func get_hair_color() -> Color:
	return HAIR_PALETTE[clampi(hair_color_idx, 0, HAIR_PALETTE.size() - 1)]

func get_mp_hair_tint() -> Color:
	return MP_HAIR_TINT_PALETTE[clampi(hair_color_idx, 0, MP_HAIR_TINT_PALETTE.size() - 1)]

func get_mp_body_key() -> String:
	return SKIN_MP_KEYS[clampi(skin_color_idx, 0, SKIN_MP_KEYS.size() - 1)]

func get_pp_body_key() -> String:
	return SKIN_PP_KEYS[clampi(skin_color_idx, 0, SKIN_PP_KEYS.size() - 1)]

func get_hair_style_key() -> String:
	return HAIR_STYLES[clampi(hair_idx, 0, HAIR_STYLES.size() - 1)]

func get_mp_hair_style_key() -> String:
	var k: String = get_hair_style_key()
	return str(MP_HAIR_FALLBACKS.get(k, k))

func has_portrait_hair_back() -> bool:
	return get_hair_style_key() in HAIR_BACK_STYLES

func get_pp_hair_color_key() -> String:
	return HAIR_COLOR_KEYS[clampi(hair_color_idx, 0, HAIR_COLOR_KEYS.size() - 1)]

func get_beard_key() -> String:
	if is_female:
		return "none"
	return BEARD_KEYS[clampi(beard_idx, 0, BEARD_KEYS.size() - 1)]

func get_eye_color_key() -> String:
	return EYE_COLOR_KEYS[clampi(eye_color_idx, 0, EYE_COLOR_KEYS.size() - 1)]

func get_accessory_key() -> String:
	return ACCESSORY_KEYS[clampi(accessory_idx, 0, ACCESSORY_KEYS.size() - 1)]

func get_headwear_key() -> String:
	var h: String = String(headwear_id)
	return h if (h in HEADWEAR_KEYS) else ""

func with_kit_colors(kit_primary: Color, kit_secondary: Color) -> CharacterAppearance:
	var copy := duplicate() as CharacterAppearance
	copy.primary_color = kit_primary
	copy.secondary_color = kit_secondary
	copy.outfit_style = &"kit"
	copy.headwear_id = &""
	return copy

func to_dict() -> Dictionary:
	return {
		"body_idx": body_idx,
		"legs_idx": legs_idx,
		"face_idx": face_idx,
		"hair_idx": hair_idx,
		"beard_idx": beard_idx,
		"skin_color_idx": skin_color_idx,
		"hair_color_idx": hair_color_idx,
		"eye_color_idx": eye_color_idx,
		"accessory_idx": accessory_idx,
		"is_female": is_female,
		"outfit_style": String(outfit_style),
		"headwear_id": String(headwear_id),
		"primary_color": primary_color.to_html(false),
		"secondary_color": secondary_color.to_html(false),
	}

static func from_dict(d: Dictionary) -> CharacterAppearance:
	var a := CharacterAppearance.new()
	a.body_idx = clampi(int(d.get("body_idx", 0)), 0, 6)
	a.legs_idx = clampi(int(d.get("legs_idx", 0)), 0, 6)
	a.face_idx = clampi(int(d.get("face_idx", 0)), 0, 6)
	a.hair_idx = clampi(int(d.get("hair_idx", 0)), 0, HAIR_STYLES.size() - 1)
	var raw_beard: int = int(d.get("beard_idx", 0))
	a.beard_idx = clampi(raw_beard if raw_beard < BEARD_KEYS.size() else (raw_beard % BEARD_KEYS.size()), 0, BEARD_KEYS.size() - 1)
	a.skin_color_idx = clampi(int(d.get("skin_color_idx", 2)), 0, SKIN_PALETTE.size() - 1)
	a.hair_color_idx = clampi(int(d.get("hair_color_idx", 1)), 0, HAIR_PALETTE.size() - 1)
	a.eye_color_idx = clampi(int(d.get("eye_color_idx", a.face_idx % EYE_COLOR_KEYS.size())), 0, EYE_COLOR_KEYS.size() - 1)
	a.accessory_idx = clampi(int(d.get("accessory_idx", 0)), 0, ACCESSORY_KEYS.size() - 1)
	a.is_female = bool(d.get("is_female", false))
	if a.is_female:
		a.beard_idx = 0
	a.outfit_style = StringName(str(d.get("outfit_style", "kit")))
	var hw: String = str(d.get("headwear_id", ""))
	a.headwear_id = StringName(hw) if (hw in HEADWEAR_KEYS) else &""
	a.primary_color = Color.html(str(d.get("primary_color", "298cf5")))
	a.secondary_color = Color.html(str(d.get("secondary_color", "ebeffa")))
	return a

static func create_random(
	kit_primary: Color = Color(0.16, 0.55, 0.96, 1.0),
	kit_secondary: Color = Color(0.92, 0.94, 0.98, 1.0),
	seed_val: int = -1,
	p_is_female: bool = false,
	p_outfit_style: StringName = &"kit",
	p_allow_glasses: bool = false
) -> CharacterAppearance:
	var rng := RandomNumberGenerator.new()
	if seed_val >= 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	var a := CharacterAppearance.new()
	a.is_female = p_is_female
	a.outfit_style = p_outfit_style
	a.body_idx = rng.randi_range(0, VARIANT_COUNT - 1)
	a.legs_idx = rng.randi_range(0, VARIANT_COUNT - 1)
	a.face_idx = rng.randi_range(0, VARIANT_COUNT - 1)
	var h_pool: Array[int] = FEMALE_HAIR_POOL if p_is_female else MALE_HAIR_POOL
	a.hair_idx = h_pool[rng.randi() % h_pool.size()]
	if p_is_female:
		a.beard_idx = 0
	else:
		# Uzun sakal (idx 5) yalnizca yasli/ozel rollerde atansin; genc karakterlerde 0..4 havuzu
		a.beard_idx = 0 if rng.randf() < 0.45 else rng.randi_range(1, 4)
	a.skin_color_idx = rng.randi_range(0, SKIN_PALETTE.size() - 1)
	a.hair_color_idx = rng.randi_range(0, 4) # Genç doğal saç tonları (kır saç yaşlı rollerde atanır)
	a.eye_color_idx = rng.randi_range(0, EYE_COLOR_KEYS.size() - 1)
	a.accessory_idx = 1 if (p_allow_glasses and rng.randf() < 0.35) else 0
	a.primary_color = kit_primary
	a.secondary_color = kit_secondary
	return a
