import json
import os
import shutil
from PIL import Image

SRC = r"C:\Users\umutm\Desktop\asetler"
DST = os.getcwd()

MP = os.path.join(SRC, r"Gridwright Modern People\Layers\1x")
PP = os.path.join(SRC, r"Gridwright Pixel Portraits\Layers\1x")
PP_META = os.path.join(SRC, r"Gridwright Pixel Portraits\Layers\layers.json")


def copy_raw(abs_src: str, rel_dst: str) -> None:
    if not os.path.exists(abs_src):
        raise FileNotFoundError(f"Missing Phase C asset: {abs_src}")
    out = os.path.join(DST, rel_dst)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    shutil.copy2(abs_src, out)


# Print official Pixel Portraits stack_order for exact z-order matching in Godot
if os.path.exists(PP_META):
    with open(PP_META, "r", encoding="utf-8") as f:
        meta = json.load(f)
    print("PP_STACK_ORDER:", meta.get("stack_order"))

# ==============================================================================
# 1. MODERN PEOPLE 16x16 LAYERS (160x64 = 10x4: idle 2, walk 4, sit 2, phone 2)
#    Rows: 0=down, 1=left, 2=right, 3=up
# ==============================================================================
mp_files = {
    "body": [
        "body_pale.png",
        "body_light.png",
        "body_tan.png",
        "body_brown.png",
        "body_dark.png",
    ],
    "shoes": [
        "shoes_tint.png",
        "boots_tint.png",
    ],
    "bottom": [
        "shorts_tint.png",
        "pants_tint.png",
        "skirt_tint.png",
    ],
    "top": [
        "tshirt_tint.png",
        "tank_tint.png",
        "hoodie_tint.png",
        "sweater_tint.png",
        "shirt_tie_tint.png",
        "blazer_tint.png",
        "coat_tint.png",
        "dress_tint.png",
    ],
    "hair": [
        "hair_short_tint.png",
        "hair_spiky_tint.png",
        "hair_buzz_tint.png",
        "hair_curly_tint.png",
        "hair_long_tint.png",
        "hair_bob_tint.png",
        "hair_ponytail_tint.png",
        "hair_bun_tint.png",
    ],
    "beard": [
        "beard_tint.png",
        "mustache_tint.png",
    ],
    "accessory": [
        "glasses.png",
        "sunglasses.png",
    ],
}

mp_count = 0
for folder, files in mp_files.items():
    for fn in files:
        copy_raw(
            os.path.join(MP, folder, fn),
            os.path.join("assets", "sprites", "character", "modern", folder, fn),
        )
        mp_count += 1

# ==============================================================================
# 2. PIXEL PORTRAITS 64x64 & 256x512 (4x8) LAYERS
# ==============================================================================
HAIR_COLORS = ["black", "brown", "chestnut", "blonde", "auburn", "silver"]
HAIR_STYLES = ["short", "spiky", "buzz", "curly", "long", "bob", "ponytail", "bun"]
HAIR_BACK_STYLES = ["curly", "long", "bob", "ponytail"]
BEARD_STYLES = ["stubble", "moustache", "goatee", "full"]

pp_count = 0

# Bodies (6 natural human skin tones, round ears)
for skin in ["pale", "light", "tan", "olive", "brown", "dark"]:
    fn = f"body_{skin}_round.png"
    copy_raw(
        os.path.join(PP, "body", fn),
        os.path.join("assets", "sprites", "portraits", "layers", "body", fn),
    )
    pp_count += 1

# Eyes + animated mouths (256x512 = 4 cols x 8 emotions)
for eye in ["brown", "dark", "blue", "green", "grey", "amber"]:
    fn = f"eyes_{eye}.png"
    copy_raw(
        os.path.join(PP, "eyes", fn),
        os.path.join("assets", "sprites", "portraits", "layers", "eyes", fn),
    )
    pp_count += 1

# Brows (256x512 = 4 cols x 8 emotions)
for col in HAIR_COLORS:
    fn = f"brows_{col}.png"
    copy_raw(
        os.path.join(PP, "brows", fn),
        os.path.join("assets", "sprites", "portraits", "layers", "brows", fn),
    )
    pp_count += 1

# Hair front (64x64)
for style in HAIR_STYLES:
    for col in HAIR_COLORS:
        fn = f"hair_{style}_{col}.png"
        copy_raw(
            os.path.join(PP, "hair", fn),
            os.path.join("assets", "sprites", "portraits", "layers", "hair", fn),
        )
        pp_count += 1

# Hair back (64x64)
for style in HAIR_BACK_STYLES:
    for col in HAIR_COLORS:
        fn = f"hairback_{style}_{col}.png"
        copy_raw(
            os.path.join(PP, "hair_back", fn),
            os.path.join("assets", "sprites", "portraits", "layers", "hair_back", fn),
        )
        pp_count += 1

# Beards (64x64)
for style in BEARD_STYLES:
    for col in HAIR_COLORS:
        fn = f"beard_{style}_{col}.png"
        copy_raw(
            os.path.join(PP, "beard", fn),
            os.path.join("assets", "sprites", "portraits", "layers", "beard", fn),
        )
        pp_count += 1

# Modern Outfits (64x64)
OUTFITS = [
    "outfit_tshirt_white.png",
    "outfit_tshirt_blue.png",
    "outfit_tshirt_red.png",
    "outfit_suit_navy.png",
    "outfit_suit_black.png",
    "outfit_suit_grey.png",
    "outfit_shirt_tie_white_navy.png",
    "outfit_shirt_tie_white_red.png",
    "outfit_hoodie_navy.png",
    "outfit_hoodie_grey.png",
    "outfit_hoodie_green.png",
    "outfit_hoodie_red.png",
    "outfit_sweater_cream.png",
    "outfit_sweater_green.png",
    "outfit_sweater_mustard.png",
    "outfit_sweater_purple.png",
    "outfit_leather_jacket_black.png",
    "outfit_leather_jacket_brown.png",
]
for fn in OUTFITS:
    copy_raw(
        os.path.join(PP, "outfit", fn),
        os.path.join("assets", "sprites", "portraits", "layers", "outfit", fn),
    )
    pp_count += 1

# Create clean grayscale club-tintable jersey portrait layer from outfit_tshirt_white.png
kit_src = os.path.join(PP, "outfit", "outfit_tshirt_white.png")
kit_img = Image.open(kit_src).convert("RGBA")
kpx = kit_img.load()
for y in range(kit_img.height):
    for x in range(kit_img.width):
        r, g, b, a = kpx[x, y]
        if a > 0:
            lum = int(round(0.299 * r + 0.587 * g + 0.114 * b))
            # Lift light grey fabric slightly so self_modulate produces rich club jersey colors
            if lum > 110:
                lum = min(255, int(lum * 1.06))
            kpx[x, y] = (lum, lum, lum, a)
kit_out = os.path.join(DST, "assets", "sprites", "portraits", "layers", "outfit", "outfit_kit_tint.png")
kit_img.save(kit_out, "PNG")
pp_count += 1

# Accessories (64x64)
for fn in ["acc_glasses_black.png", "acc_glasses_gold.png", "acc_sunglasses_black.png"]:
    copy_raw(
        os.path.join(PP, "accessory", fn),
        os.path.join("assets", "sprites", "portraits", "layers", "accessory", fn),
    )
    pp_count += 1

print(f"PHASE_C_IMPORT_OK: modern_people={mp_count}, pixel_portraits={pp_count}")
