import os
import shutil
from PIL import Image, ImageDraw

SRC = r"C:\Users\umutm\Desktop\asetler"
DST = os.getcwd()

INT_DIR = os.path.join(SRC, r"Gridwright Interiors\Tiles\1x")
MO_DIR = os.path.join(SRC, r"Gridwright Modern Office & Home\Tiles\1x")
FOOD_DIR = os.path.join(SRC, r"Gridwright Food & Cooking Icons\PNG\1x\drinks")

_INDEX_CACHE: dict[str, dict[str, str]] = {}


def _build_index(root_dir: str) -> dict[str, str]:
    if root_dir in _INDEX_CACHE:
        return _INDEX_CACHE[root_dir]
    idx: dict[str, str] = {}
    for r, _ds, fs in os.walk(root_dir):
        for fn in fs:
            if fn.endswith(".png"):
                key = os.path.splitext(fn)[0]
                if key not in idx:
                    idx[key] = os.path.join(r, fn)
    _INDEX_CACHE[root_dir] = idx
    return idx


def load_tile(pack: str, name: str) -> Image.Image:
    root = INT_DIR if pack == "INT" else MO_DIR
    idx = _build_index(root)
    if name not in idx:
        raise FileNotFoundError(f"Tile '{name}' not found in {pack} ({root})")
    return Image.open(idx[name]).convert("RGBA")


def load_drink(name: str, size: int = 8) -> Image.Image:
    p = os.path.join(FOOD_DIR, f"{name}.png")
    img = Image.open(p).convert("RGBA")
    return img.resize((size, size), Image.Resampling.NEAREST)


def tint_image(img: Image.Image, rgb: tuple[float, float, float]) -> Image.Image:
    out = img.copy()
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0:
                px[x, y] = (
                    min(255, int(r * rgb[0])),
                    min(255, int(g * rgb[1])),
                    min(255, int(b * rgb[2])),
                    a,
                )
    return out


def paste_over(dst: Image.Image, src: Image.Image, x: int, y: int) -> None:
    dst.alpha_composite(src, (x, y))


def add_contact_shadow(dst: Image.Image, x: int, y: int, w: int, h: int, alpha: int = 62) -> None:
    ov = Image.new("RGBA", dst.size, (0, 0, 0, 0))
    dr = ImageDraw.Draw(ov)
    dr.ellipse([x, y, x + w, y + h], fill=(14, 18, 28, alpha))
    dst.alpha_composite(ov)


def paste_furniture(dst: Image.Image, pack: str, name: str, x: int, y: int, shadow: bool = True, tint=None) -> None:
    tile = load_tile(pack, name)
    if tint is not None:
        tile = tint_image(tile, tint)
    if shadow:
        tw, th = tile.size
        add_contact_shadow(dst, x + 2, y + th - 4, max(6, tw - 4), 5, 58)
    paste_over(dst, tile, x, y)


def draw_rug(dst: Image.Image, pack: str, color: str, x0: int, y0: int, cols: int, rows: int) -> None:
    for ry in range(rows):
        for rx in range(cols):
            if ry == 0:
                part = "tl" if rx == 0 else ("tr" if rx == cols - 1 else "t")
            elif ry == rows - 1:
                part = "bl" if rx == 0 else ("br" if rx == cols - 1 else "b")
            else:
                part = "l" if rx == 0 else ("r" if rx == cols - 1 else "c")
            t = load_tile(pack, f"rug_{color}_{part}")
            paste_over(dst, t, x0 + rx * 16, y0 + ry * 16)


def draw_base_room(
    w: int,
    h: int,
    wall_pack: str,
    wall_style: str,
    floor_pack: str,
    floor_prefix: str,
    border_col: tuple[int, int, int, int],
    trim_col: tuple[int, int, int, int],
    door_pos: str = "bottom",
    tint_rgb=None,
) -> Image.Image:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cols = w // 16
    rows = h // 16

    # 1. Varied textured floor across rows 2..rows-1
    floors = [load_tile(floor_pack, f"{floor_prefix}_{i}") for i in range(1, 5)]
    for ry in range(2, rows):
        for rx in range(cols):
            idx = (rx * 7 + ry * 13 + (rx ^ ry)) % len(floors)
            paste_over(img, floors[idx], rx * 16, ry * 16)

    # 2. Back wall: row 0 = continuous wall top cap (255), row 1 = continuous wall face (068)
    top_cap = load_tile(wall_pack, f"wall_{wall_style}_255")
    face_mid = load_tile(wall_pack, f"wall_{wall_style}_068")
    for rx in range(cols):
        paste_over(img, top_cap, rx * 16, 0)
        paste_over(img, face_mid, rx * 16, 16)

    if tint_rgb is not None:
        img = tint_image(img, tint_rgb)

    # 3. Soft architectural wall-to-floor ambient shadow (adds crisp 3D depth!)
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dr = ImageDraw.Draw(ov)
    for dy, a in [(0, 82), (1, 56), (2, 36), (3, 20), (4, 10)]:
        dr.rectangle([0, 32 + dy, w - 1, 32 + dy], fill=(12, 16, 28, a))

    # 4. Crisp 4px perimeter architectural walls (left, right, bottom)
    dr.rectangle([0, 0, 3, h - 1], fill=border_col)
    dr.rectangle([w - 4, 0, w - 1, h - 1], fill=border_col)
    dr.rectangle([0, h - 4, w - 1, h - 1], fill=border_col)
    # Inner bevel trim highlight
    dr.rectangle([4, 32, 4, h - 5], fill=trim_col)
    dr.rectangle([w - 5, 32, w - 5, h - 5], fill=trim_col)
    dr.rectangle([4, h - 5, w - 5, h - 5], fill=trim_col)

    # Side wall floor shadows
    for dx, a in [(0, 40), (1, 20), (2, 8)]:
        dr.rectangle([5 + dx, 32, 5 + dx, h - 6], fill=(12, 16, 28, a))
        dr.rectangle([w - 6 - dx, 32, w - 6 - dx, h - 6], fill=(12, 16, 28, a))

    # 5. Doorway threshold
    if door_pos == "bottom":
        cx = w // 2
        # Break bottom wall cleanly for doorway + wooden threshold + warm doormat
        dr.rectangle([cx - 16, h - 5, cx + 15, h - 1], fill=(108, 72, 44, 255))
        dr.rectangle([cx - 14, h - 4, cx + 13, h - 1], fill=(154, 108, 66, 255))
        dr.rectangle([cx - 14, h - 12, cx + 13, h - 5], fill=(138, 92, 54, 220))
        dr.rectangle([cx - 12, h - 10, cx + 11, h - 7], fill=(176, 128, 78, 220))
        # Subtle upward arrow cue woven into mat
        dr.rectangle([cx - 2, h - 3, cx + 1, h - 2], fill=(232, 206, 134, 255))

    img.alpha_composite(ov)
    return img


def save_png(img: Image.Image, rel_path: str) -> None:
    out = os.path.join(DST, rel_path)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    img.save(out, "PNG")


def copy_anim_frames(pack: str, prefix: str, count: int, out_prefix: str) -> None:
    out_dir = os.path.join(DST, "assets", "sprites", "interiors", "anim")
    os.makedirs(out_dir, exist_ok=True)
    for i in range(1, count + 1):
        img = load_tile(pack, f"{prefix}_f{i}")
        img.save(os.path.join(out_dir, f"{out_prefix}_f{i}.png"), "PNG")


# ==============================================================================
# 1. COPY ANIMATED INTERIOR FIXTURES (assets/sprites/interiors/anim/)
# ==============================================================================
copy_anim_frames("INT", "fireplace", 4, "fireplace")
copy_anim_frames("MO", "desk_monitor", 3, "desk_monitor")
copy_anim_frames("MO", "tv_stand", 4, "tv_stand")
copy_anim_frames("MO", "wall_clock", 4, "wall_clock")
copy_anim_frames("MO", "water_cooler", 3, "water_cooler")
copy_anim_frames("MO", "server_rack", 3, "server_rack")
copy_anim_frames("MO", "vending_machine", 2, "vending_machine")
copy_anim_frames("INT", "candle_stand", 3, "candle_stand")
copy_anim_frames("MO", "shower", 3, "shower")


# ==============================================================================
# 2. UPGRADE INTERACTIVE INTERIOR PROPS (with coffee cups & club drinks!)
# ==============================================================================
# Cozy Cafe Seating Table (40x24): dining_chair_right + cafe_table + dining_chair_left + coffee mug
ct = Image.new("RGBA", (40, 24), (0, 0, 0, 0))
paste_over(ct, load_tile("MO", "dining_chair_right"), 0, 5)
paste_over(ct, load_tile("MO", "cafe_table"), 12, 4)
paste_over(ct, load_tile("MO", "dining_chair_left"), 24, 5)
paste_over(ct, load_drink("coffee", 8), 16, 4)
save_png(ct, r"assets\sprites\props\cafe_table_cozy.png")

# Nightclub VIP Table (40x24): bar stools + sleek dark coffee table + drinks
vt = Image.new("RGBA", (40, 24), (0, 0, 0, 0))
paste_over(vt, tint_image(load_tile("MO", "bar_stool"), (0.78, 0.72, 0.96)), 0, 6)
paste_over(vt, tint_image(load_tile("MO", "coffee_table"), (0.62, 0.56, 0.82)), 4, 4)
paste_over(vt, tint_image(load_tile("MO", "bar_stool"), (0.78, 0.72, 0.96)), 24, 6)
paste_over(vt, load_drink("wine_glass", 8), 12, 3)
paste_over(vt, load_drink("soda_can", 8), 21, 4)
save_png(vt, r"assets\sprites\props\club_vip_table.png")

# Nightclub Lounge Sofa (32x16) for Act 5 bench talk
ls = tint_image(load_tile("INT", "sofa_red"), (0.74, 0.52, 0.86))
save_png(ls, r"assets\sprites\props\club_lounge_sofa.png")


# ==============================================================================
# 3. BUILD 7 BUILDING INTERIORS (DAY + NIGHT VARIANTS, 224x144)
# ==============================================================================
# --- A. HOME ---
for is_night in (False, True):
    room = draw_base_room(
        224, 144, "MO", "paint", "MO", "floor_oak",
        (42, 46, 58, 255), (144, 134, 122, 255),
    )
    draw_rug(room, "MO", "teal", 64, 72, 6, 3)
    win = "window_night" if is_night else "window_day"
    paste_over(room, load_tile("MO", win), 24, 12)
    paste_over(room, load_tile("MO", win), 184, 12)
    paste_over(room, load_tile("MO", "poster_mountains"), 68, 12)
    paste_over(room, load_tile("MO", "poster_sun"), 116, 12)
    # Cozy bedroom & living perimeter (clear of bed (-68,-28), pc (68,-28), tv (0,-30), gym (-72,18), trophy (74,18))
    paste_furniture(room, "MO", "wardrobe", 8, 22)
    paste_furniture(room, "MO", "nightstand", 64, 32)
    paste_furniture(room, "MO", "bookshelf", 142, 22)
    paste_furniture(room, "MO", "plant_snake", 8, 106)
    paste_furniture(room, "MO", "beanbag", 22, 118)
    paste_furniture(room, "INT", "books_pile", 184, 118)
    paste_furniture(room, "INT", "plant_small", 200, 116)
    save_png(room, r"assets\sprites\interiors\home_bg_night.png" if is_night else r"assets\sprites\interiors\home_bg.png")

# --- B. GOL CAFE ---
for is_night in (False, True):
    room = draw_base_room(
        224, 144, "INT", "plaster", "MO", "floor_walnut",
        (56, 40, 30, 255), (156, 124, 92, 255),
    )
    draw_rug(room, "MO", "beige", 48, 74, 8, 3)
    win = "window_night" if is_night else "window_day"
    paste_over(room, load_tile("MO", win), 28, 12)
    paste_over(room, load_tile("INT", "painting_sea"), 62, 13)
    paste_over(room, load_tile("MO", "menu_board"), 96, 12)
    paste_over(room, load_tile("MO", "wall_shelf"), 144, 13)
    paste_over(room, load_tile("MO", win), 180, 12)
    # Cafe bar backdrop & warm corners (clear of left corridor x=16..52, tables (-22,14) & (54,14), counter (0,-30))
    paste_furniture(room, "MO", "plant_tall", 6, 20)
    paste_furniture(room, "MO", "counter_coffee", 148, 30)
    paste_furniture(room, "MO", "drinks_fridge", 200, 18)
    paste_furniture(room, "INT", "plant_small", 8, 116)
    paste_furniture(room, "INT", "vase_flowers", 168, 30)
    paste_furniture(room, "INT", "floor_lamp", 200, 102)
    save_png(room, r"assets\sprites\interiors\gol_cafe_bg_night.png" if is_night else r"assets\sprites\interiors\gol_cafe_bg.png")

# --- C. CORNER CAFE ---
for is_night in (False, True):
    room = draw_base_room(
        224, 144, "INT", "logs", "INT", "floor_planks",
        (54, 38, 26, 255), (138, 102, 68, 255),
    )
    draw_rug(room, "INT", "red", 48, 76, 8, 3)
    win = "window_night" if is_night else "window_day"
    paste_over(room, load_tile("INT", win), 24, 12)
    paste_over(room, load_tile("INT", "painting_landscape"), 150, 13)
    paste_over(room, load_tile("INT", "clock"), 182, 12)
    # Cozy hearth & tea-house corners (fireplace anim spawned at wx=10, wy=-56 -> ix=122, iy=22)
    paste_furniture(room, "INT", "plant_tall", 6, 20)
    paste_furniture(room, "INT", "bookcase", 200, 20)
    paste_furniture(room, "INT", "barrel", 10, 114)
    paste_furniture(room, "INT", "stool", 26, 116)
    paste_furniture(room, "INT", "chair_right", 164, 108)
    paste_furniture(room, "INT", "table_round", 178, 108)
    paste_furniture(room, "INT", "chair_left", 192, 108)
    paste_over(room, load_drink("tea", 8), 182, 108)
    save_png(room, r"assets\sprites\interiors\corner_cafe_bg_night.png" if is_night else r"assets\sprites\interiors\corner_cafe_bg.png")

# --- D. NIGHTCLUB (always night / neon!) ---
nc = draw_base_room(
    224, 144, "MO", "brick", "INT", "floor_checker",
    (22, 16, 38, 255), (126, 48, 152, 255),
    tint_rgb=(0.40, 0.32, 0.62),
)
# Glowing neon dance floor border in center + neon baseboard accent
ov_nc = Image.new("RGBA", (224, 144), (0, 0, 0, 0))
dr_nc = ImageDraw.Draw(ov_nc)
dr_nc.rectangle([5, 31, 218, 32], fill=(236, 68, 198, 185))
dr_nc.rectangle([76, 68, 148, 116], fill=(46, 22, 82, 85), outline=(56, 224, 248, 150))
dr_nc.rectangle([82, 74, 142, 110], outline=(238, 72, 192, 120))
nc.alpha_composite(ov_nc)
paste_over(nc, load_tile("MO", "window_night"), 28, 12)
paste_over(nc, load_tile("MO", "ac_unit"), 64, 12)
paste_over(nc, load_tile("MO", "poster_stripes"), 104, 13)
paste_over(nc, load_tile("MO", "window_night"), 176, 12)
paste_over(nc, load_tile("MO", "exit_sign"), 198, 14)
paste_furniture(nc, "MO", "arc_lamp", 8, 20, tint=(0.86, 0.72, 1.05))
paste_furniture(nc, "MO", "drinks_fridge", 150, 18, tint=(0.82, 0.74, 1.02))
paste_furniture(nc, "MO", "arc_lamp", 200, 20, tint=(0.86, 0.72, 1.05))
paste_furniture(nc, "INT", "sofa_red", 12, 114, tint=(0.74, 0.52, 0.88))
paste_furniture(nc, "MO", "sofa_teal", 178, 114, tint=(0.72, 0.76, 1.05))
save_png(nc, r"assets\sprites\interiors\nightclub_bg.png")

# --- E. CLUBHOUSE ---
for is_night in (False, True):
    room = draw_base_room(
        224, 144, "MO", "paint", "MO", "floor_carpet",
        (30, 42, 68, 255), (108, 136, 178, 255),
        tint_rgb=(0.86, 0.92, 1.04),
    )
    draw_rug(room, "INT", "blue", 56, 74, 7, 3)
    win = "window_night" if is_night else "window_day"
    paste_over(room, load_tile("MO", win), 28, 12)
    paste_over(room, load_tile("MO", "cork_board"), 62, 13)
    paste_over(room, load_tile("MO", "whiteboard"), 96, 12)
    paste_over(room, load_tile("MO", win), 180, 12)
    paste_furniture(room, "MO", "filing_cabinet", 8, 20)
    paste_furniture(room, "MO", "bookshelf", 198, 20)
    paste_furniture(room, "INT", "sofa_blue", 12, 112)
    paste_furniture(room, "MO", "plant_tall", 200, 102)
    paste_furniture(room, "INT", "armchair_blue", 180, 114)
    save_png(room, r"assets\sprites\interiors\clubhouse_bg_night.png" if is_night else r"assets\sprites\interiors\clubhouse_bg.png")

# --- F. PRESS CENTER ---
for is_night in (False, True):
    room = draw_base_room(
        224, 144, "MO", "concrete", "MO", "floor_oak",
        (46, 50, 62, 255), (144, 150, 164, 255),
    )
    draw_rug(room, "MO", "beige", 64, 76, 6, 3)
    paste_over(room, load_tile("MO", "window_night" if is_night else "window_blinds"), 28, 12)
    paste_over(room, load_tile("MO", "cork_board"), 64, 13)
    paste_over(room, load_tile("MO", "whiteboard"), 96, 12)
    paste_over(room, load_tile("MO", "ac_unit"), 148, 12)
    paste_over(room, load_tile("MO", "window_night" if is_night else "window_blinds"), 180, 12)
    paste_furniture(room, "MO", "copier", 198, 20)
    paste_furniture(room, "MO", "desk_white", 10, 112)
    paste_furniture(room, "MO", "printer", 18, 106, shadow=False)
    paste_furniture(room, "MO", "filing_cabinet", 198, 100)
    paste_furniture(room, "MO", "plant_snake", 180, 102)
    save_png(room, r"assets\sprites\interiors\press_center_bg_night.png" if is_night else r"assets\sprites\interiors\press_center_bg.png")

# --- G. SPORT SHOP ---
for is_night in (False, True):
    room = draw_base_room(
        224, 144, "MO", "paint", "MO", "floor_whitetile",
        (34, 62, 48, 255), (112, 168, 136, 255),
    )
    draw_rug(room, "MO", "teal", 64, 74, 6, 3)
    win = "window_night" if is_night else "window_day"
    paste_over(room, load_tile("MO", win), 28, 12)
    paste_over(room, load_tile("MO", "poster_sun"), 66, 13)
    paste_over(room, load_tile("MO", "wall_shelf"), 104, 13)
    paste_over(room, load_tile("INT", "mirror"), 142, 13)
    paste_over(room, load_tile("MO", win), 180, 12)
    paste_furniture(room, "MO", "shop_shelf", 8, 20)
    paste_furniture(room, "INT", "goods_shelf", 8, 66)
    paste_furniture(room, "MO", "shop_shelf", 200, 20)
    paste_furniture(room, "INT", "crate", 12, 114)
    paste_furniture(room, "INT", "plant_small", 200, 116)
    save_png(room, r"assets\sprites\interiors\sport_shop_bg_night.png" if is_night else r"assets\sprites\interiors\sport_shop_bg.png")


# ==============================================================================
# 4. BUILD LOCKER ROOM INTERIOR (272x160 centered at (0, -6))
# ==============================================================================
lr = draw_base_room(
    272, 160, "MO", "tiles", "MO", "floor_terrazzo",
    (30, 38, 54, 255), (120, 138, 162, 255),
    door_pos="none",
)
# Club crest mat in center + green pitch tunnel carpet on right + wooden exit threshold on left
draw_rug(lr, "INT", "blue", 88, 62, 6, 3)
ov_lr = Image.new("RGBA", (272, 160), (0, 0, 0, 0))
dr_lr = ImageDraw.Draw(ov_lr)
# Left door to town (x=0..8, y=62..106)
dr_lr.rectangle([0, 62, 7, 106], fill=(116, 78, 46, 255))
dr_lr.rectangle([1, 65, 6, 103], fill=(166, 118, 72, 255))
# Right pitch tunnel (x=220..272, y=62..108)
dr_lr.rectangle([222, 64, 271, 106], fill=(38, 128, 66, 210))
dr_lr.rectangle([222, 64, 271, 66], fill=(230, 244, 232, 180))
dr_lr.rectangle([222, 104, 271, 106], fill=(230, 244, 232, 180))
dr_lr.rectangle([264, 62, 271, 108], fill=(64, 214, 106, 235))
lr.alpha_composite(ov_lr)

# Back wall lockers, tactical whiteboard, towel rail, fire extinguisher, exit sign
paste_over(lr, load_tile("MO", "towel_rail"), 40, 13)
paste_over(lr, load_tile("MO", "cork_board"), 84, 13)
paste_over(lr, load_tile("MO", "whiteboard"), 120, 12)
paste_over(lr, load_tile("MO", "towel_rail"), 198, 13)
paste_over(lr, load_tile("MO", "fire_extinguisher"), 224, 15)
paste_over(lr, load_tile("MO", "exit_sign"), 246, 14)
# Locker cabinets tucked at corners (leaving benches at x=50..90 & x=180..226 clear!)
paste_furniture(lr, "MO", "wardrobe", 10, 20)
paste_furniture(lr, "MO", "filing_cabinet", 244, 116)
paste_furniture(lr, "MO", "trash_bin", 12, 134)
save_png(lr, r"assets\sprites\interiors\locker_room_bg.png")

print("ADIM3_INTERIORS_BUILT_OK")
