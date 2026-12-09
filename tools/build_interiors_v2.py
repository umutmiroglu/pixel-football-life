import json
import os
from PIL import Image, ImageDraw

SRC = r"C:\Users\umutm\Desktop\asetler"
DST = os.getcwd()

INT_DIR = os.path.join(SRC, r"Gridwright Interiors\Tiles\1x")
MO_DIR = os.path.join(SRC, r"Gridwright Modern Office & Home\Tiles\1x")
FOOD_DIR = os.path.join(SRC, r"Gridwright Food & Cooking Icons\PNG\1x\drinks")

_INDEX_CACHE: dict[str, dict[str, str]] = {}
_CURRENT_COLLIDERS: list[dict] | None = None
_ALL_COLLIDERS: dict[str, list[dict]] = {}

# Wall-mounted or purely tabletop overlays that don't need their own floor collider
NO_COLLIDE_ITEMS = {"desk_laptop", "printer", "vase_flowers"}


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


def shift_hue_palette(img: Image.Image, fn) -> Image.Image:
    out = img.convert("RGBA").copy()
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0:
                nr, ng, nb = fn(r, g, b)
                px[x, y] = (max(0, min(255, int(nr))), max(0, min(255, int(ng))), max(0, min(255, int(nb))), a)
    return out


def paste_over(dst: Image.Image, src: Image.Image, x: int, y: int) -> None:
    dst.alpha_composite(src, (x, y))


def add_contact_shadow(dst: Image.Image, x: int, y: int, w: int, h: int, alpha: int = 62) -> None:
    ov = Image.new("RGBA", dst.size, (0, 0, 0, 0))
    dr = ImageDraw.Draw(ov)
    dr.ellipse([x, y, x + w, y + h], fill=(12, 16, 26, alpha))
    dst.alpha_composite(ov)


def paste_furniture(
    dst: Image.Image,
    pack: str,
    name: str,
    x: int,
    y: int,
    shadow: bool = True,
    tint=None,
    collide: bool = True,
) -> None:
    tile = load_tile(pack, name)
    tw, th = tile.size
    if tint is not None:
        tile = tint_image(tile, tint)
    if shadow:
        add_contact_shadow(dst, x + 2, y + th - 4, max(6, tw - 4), 5, 56)
    paste_over(dst, tile, x, y)
    if _CURRENT_COLLIDERS is not None and collide and name not in NO_COLLIDE_ITEMS and shadow:
        # 2.5D top-down RPG foot-depth hitbox (bottom ~58% of furniture sprite, trimmed 2px inset)
        cw = max(8, tw - 4)
        ch = max(7, int(th * 0.56))
        cx = x + tw * 0.5
        cy = y + th - ch * 0.5 - 1.0
        _CURRENT_COLLIDERS.append({"cx": round(cx, 1), "cy": round(cy, 1), "w": cw, "h": ch, "tag": name})


def draw_rug(dst: Image.Image, pack: str, color: str, x0: int, y0: int, cols: int, rows: int, tint=None) -> None:
    for ry in range(rows):
        for rx in range(cols):
            if ry == 0:
                part = "tl" if rx == 0 else ("tr" if rx == cols - 1 else "t")
            elif ry == rows - 1:
                part = "bl" if rx == 0 else ("br" if rx == cols - 1 else "b")
            else:
                part = "l" if rx == 0 else ("r" if rx == cols - 1 else "c")
            t = load_tile(pack, f"rug_{color}_{part}")
            if tint is not None:
                t = tint_image(t, tint)
            paste_over(dst, t, x0 + rx * 16, y0 + ry * 16)


def fill_floor_zone(dst: Image.Image, x0: int, y0: int, x1: int, y1: int, pack: str, prefix: str, tint=None) -> None:
    floors = [load_tile(pack, f"{prefix}_{i}") for i in range(1, 5)]
    if tint is not None:
        floors = [tint_image(f, tint) for f in floors]
    for py in range(y0, y1, 16):
        ry = py // 16
        for px in range(x0, x1, 16):
            rx = px // 16
            idx = (rx * 7 + ry * 13 + (rx ^ ry)) % len(floors)
            t = floors[idx]
            cw = min(16, x1 - px)
            ch = min(16, y1 - py)
            if cw < 16 or ch < 16:
                t = t.crop((0, 0, cw, ch))
            paste_over(dst, t, px, py)


def fill_back_wall_zone(dst: Image.Image, x0: int, x1: int, pack: str, wall_style: str, tint=None) -> None:
    top_cap = load_tile(pack, f"wall_{wall_style}_255")
    face_mid = load_tile(pack, f"wall_{wall_style}_068")
    if tint is not None:
        top_cap = tint_image(top_cap, tint)
        face_mid = tint_image(face_mid, tint)
    for px in range(x0, x1, 16):
        cw = min(16, x1 - px)
        tc = top_cap.crop((0, 0, cw, 16)) if cw < 16 else top_cap
        fm = face_mid.crop((0, 0, cw, 16)) if cw < 16 else face_mid
        paste_over(dst, tc, px, 0)
        paste_over(dst, fm, px, 16)


def draw_multiroom_shell(
    w: int,
    h: int,
    zones: list[dict],
    dividers: list[dict],
    border_col: tuple[int, int, int, int],
    trim_col: tuple[int, int, int, int],
    door_cx: int,
) -> Image.Image:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for z in zones:
        fill_floor_zone(img, z["x0"], 32, z["x1"], h, z["floor_pack"], z["floor_prefix"], z.get("tint"))
        fill_back_wall_zone(img, z["x0"], z["x1"], z["wall_pack"], z["wall_style"], z.get("wall_tint", z.get("tint")))

    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dr = ImageDraw.Draw(ov)

    for dy, a in [(0, 82), (1, 56), (2, 36), (3, 20), (4, 10)]:
        dr.rectangle([0, 32 + dy, w - 1, 32 + dy], fill=(12, 16, 28, a))

    dr.rectangle([0, 0, 3, h - 1], fill=border_col)
    dr.rectangle([w - 4, 0, w - 1, h - 1], fill=border_col)
    dr.rectangle([0, h - 4, w - 1, h - 1], fill=border_col)
    dr.rectangle([4, 32, 4, h - 5], fill=trim_col)
    dr.rectangle([w - 5, 32, w - 5, h - 5], fill=trim_col)
    dr.rectangle([4, h - 5, w - 5, h - 5], fill=trim_col)

    for dx, a in [(0, 40), (1, 20), (2, 8)]:
        dr.rectangle([5 + dx, 32, 5 + dx, h - 6], fill=(12, 16, 28, a))
        dr.rectangle([w - 6 - dx, 32, w - 6 - dx, h - 6], fill=(12, 16, 28, a))

    for dv in dividers:
        dx = dv["x"]
        y0 = dv["door_y0"]
        y1 = dv["door_y1"]
        wc = dv.get("wall_col", border_col)
        tc = dv.get("trim_col", trim_col)
        th = dv.get("threshold_col", (142, 106, 70, 235))

        dr.rectangle([dx - 5, 0, dx + 4, y0], fill=wc)
        dr.rectangle([dx - 6, 32, dx - 6, y0], fill=tc)
        dr.rectangle([dx + 5, 32, dx + 5, y0], fill=tc)
        dr.rectangle([dx - 5, y0 - 8, dx + 4, y0], fill=tc)
        dr.rectangle([dx - 5, y0 - 2, dx + 4, y0], fill=(24, 28, 40, 255))
        for sy, sa in [(1, 66), (2, 40), (3, 20)]:
            dr.rectangle([dx - 6, y0 + sy, dx + 5, y0 + sy], fill=(10, 14, 24, sa))

        dr.rectangle([dx - 5, y1, dx + 4, h - 1], fill=wc)
        dr.rectangle([dx - 6, y1, dx - 6, h - 5], fill=tc)
        dr.rectangle([dx + 5, y1, dx + 5, h - 5], fill=tc)
        dr.rectangle([dx - 5, y1, dx + 4, y1 + 2], fill=tc)

        dr.rectangle([dx - 5, y0 + 2, dx + 4, y1 - 1], fill=th)
        dr.rectangle([dx - 3, y0 + 4, dx + 2, y1 - 3], fill=(min(255, th[0] + 22), min(255, th[1] + 20), min(255, th[2] + 16), 220))

        for sx, sa in [(1, 34), (2, 16)]:
            dr.rectangle([dx - 6 - sx, 32, dx - 6 - sx, y0], fill=(12, 16, 28, sa))
            dr.rectangle([dx + 5 + sx, 32, dx + 5 + sx, y0], fill=(12, 16, 28, sa))
            dr.rectangle([dx - 6 - sx, y1, dx - 6 - sx, h - 6], fill=(12, 16, 28, sa))
            dr.rectangle([dx + 5 + sx, y1, dx + 5 + sx, h - 6], fill=(12, 16, 28, sa))

    if door_cx >= 0:
        dr.rectangle([door_cx - 16, h - 5, door_cx + 15, h - 1], fill=(108, 72, 44, 255))
        dr.rectangle([door_cx - 14, h - 4, door_cx + 13, h - 1], fill=(154, 108, 66, 255))
        dr.rectangle([door_cx - 14, h - 12, door_cx + 13, h - 5], fill=(138, 92, 54, 220))
        dr.rectangle([door_cx - 12, h - 10, door_cx + 11, h - 7], fill=(176, 128, 78, 220))
        dr.rectangle([door_cx - 2, h - 3, door_cx + 1, h - 2], fill=(238, 210, 126, 255))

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


def begin_record(room_key: str, record: bool) -> None:
    global _CURRENT_COLLIDERS
    if record:
        _CURRENT_COLLIDERS = []
        _ALL_COLLIDERS[room_key] = _CURRENT_COLLIDERS
    else:
        _CURRENT_COLLIDERS = None


copy_anim_frames("MO", "washer", 4, "washer")
copy_anim_frames("MO", "desk_crt", 2, "desk_crt")
copy_anim_frames("MO", "shower", 3, "shower")


# ==============================================================================
# 1. HOME TIER 0 (320x144, wx0=-112, wy0=-78)
# ==============================================================================
for is_night in (False, True):
    begin_record("home", not is_night)
    room = draw_multiroom_shell(
        320, 144,
        zones=[
            {"x0": 0, "x1": 224, "wall_pack": "MO", "wall_style": "paint", "floor_pack": "MO", "floor_prefix": "floor_oak"},
            {"x0": 224, "x1": 320, "wall_pack": "MO", "wall_style": "tiles", "floor_pack": "MO", "floor_prefix": "floor_whitetile"},
        ],
        dividers=[{"x": 224, "door_y0": 72, "door_y1": 116, "threshold_col": (176, 186, 198, 240)}],
        border_col=(36, 42, 56, 255),
        trim_col=(136, 132, 126, 255),
        door_cx=112,
    )
    win = "window_night" if is_night else "window_day"
    draw_rug(room, "MO", "teal", 64, 72, 6, 3)
    paste_over(room, load_tile("MO", win), 24, 12)
    paste_over(room, load_tile("MO", win), 184, 12)
    paste_over(room, load_tile("MO", "poster_mountains"), 68, 12)
    paste_over(room, load_tile("MO", "poster_sun"), 118, 12)
    paste_furniture(room, "MO", "wardrobe", 8, 22)
    paste_furniture(room, "MO", "nightstand", 64, 32)
    paste_furniture(room, "MO", "bookshelf", 142, 22)
    paste_furniture(room, "MO", "plant_snake", 8, 106)
    paste_furniture(room, "MO", "beanbag", 22, 118)
    paste_furniture(room, "INT", "books_pile", 184, 118)
    paste_furniture(room, "INT", "plant_small", 200, 116)
    paste_over(room, load_tile("MO", "towel_rail"), 238, 14)
    paste_over(room, load_tile("MO", "bath_mirror"), 264, 12)
    paste_furniture(room, "MO", "vanity", 262, 24)
    paste_furniture(room, "MO", "toilet", 294, 102)
    paste_furniture(room, "MO", "trash_bin", 276, 114)
    paste_furniture(room, "MO", "plant_small", 238, 30)
    save_png(room, r"assets\sprites\interiors\home_bg_night.png" if is_night else r"assets\sprites\interiors\home_bg.png")


# ==============================================================================
# 2. HOME TIER 1: Modern 2+1 Apartment (448x160, wx0=-248, wy0=-78)
# ==============================================================================
for is_night in (False, True):
    begin_record("home_t1", not is_night)
    room = draw_multiroom_shell(
        448, 160,
        zones=[
            {"x0": 0, "x1": 152, "wall_pack": "MO", "wall_style": "paint", "floor_pack": "MO", "floor_prefix": "floor_walnut"},
            {"x0": 152, "x1": 344, "wall_pack": "MO", "wall_style": "paint", "floor_pack": "MO", "floor_prefix": "floor_oak"},
            {"x0": 344, "x1": 448, "wall_pack": "MO", "wall_style": "tiles", "floor_pack": "MO", "floor_prefix": "floor_whitetile"},
        ],
        dividers=[
            {"x": 152, "door_y0": 78, "door_y1": 124, "threshold_col": (150, 112, 74, 240)},
            {"x": 344, "door_y0": 78, "door_y1": 124, "threshold_col": (176, 188, 200, 240)},
        ],
        border_col=(30, 38, 54, 255),
        trim_col=(130, 144, 166, 255),
        door_cx=248,
    )
    win = "window_night" if is_night else "window_day"
    draw_rug(room, "MO", "teal", 32, 76, 5, 3)
    paste_over(room, load_tile("MO", win), 28, 12)
    paste_over(room, load_tile("MO", "poster_mountains"), 68, 12)
    paste_over(room, load_tile("MO", win), 106, 12)
    paste_furniture(room, "MO", "wardrobe", 8, 20)
    paste_furniture(room, "MO", "nightstand", 66, 30)
    paste_furniture(room, "MO", "bookshelf", 8, 114)
    paste_furniture(room, "MO", "plant_snake", 28, 126)
    paste_furniture(room, "MO", "beanbag", 122, 128)
    draw_rug(room, "MO", "beige", 192, 82, 7, 3)
    paste_over(room, load_tile("MO", "wall_cabinet"), 172, 12)
    paste_over(room, load_tile("MO", "range_hood"), 204, 12)
    paste_over(room, load_tile("MO", win), 252, 12)
    paste_over(room, load_tile("MO", "poster_sun"), 290, 12)
    paste_over(room, load_tile("MO", win), 312, 12)
    paste_furniture(room, "MO", "fridge", 160, 18)
    paste_furniture(room, "MO", "counter_sink", 176, 28)
    paste_furniture(room, "MO", "counter_hob", 192, 28)
    paste_furniture(room, "MO", "counter_coffee", 208, 28)
    paste_furniture(room, "MO", "coffee_table", 294, 112)
    paste_furniture(room, "MO", "plant_tall", 320, 22)
    paste_over(room, load_tile("MO", "towel_rail"), 358, 14)
    paste_over(room, load_tile("MO", "bath_mirror"), 386, 12)
    paste_furniture(room, "MO", "vanity", 384, 24)
    paste_furniture(room, "MO", "bathtub", 358, 122)
    paste_furniture(room, "MO", "toilet", 422, 116)
    paste_furniture(room, "MO", "plant_small", 356, 30)
    save_png(room, r"assets\sprites\interiors\home_t1_bg_night.png" if is_night else r"assets\sprites\interiors\home_t1_bg.png")


# ==============================================================================
# 3. HOME TIER 2: Luxury Villa (528x176, wx0=-264, wy0=-86)
# ==============================================================================
for is_night in (False, True):
    begin_record("home_t2", not is_night)
    room = draw_multiroom_shell(
        528, 176,
        zones=[
            {"x0": 0, "x1": 168, "wall_pack": "INT", "wall_style": "wallpaper", "floor_pack": "INT", "floor_prefix": "floor_parquet"},
            {"x0": 168, "x1": 376, "wall_pack": "MO", "wall_style": "paint", "floor_pack": "MO", "floor_prefix": "floor_walnut"},
            {"x0": 376, "x1": 528, "wall_pack": "MO", "wall_style": "tiles", "floor_pack": "MO", "floor_prefix": "floor_terrazzo"},
        ],
        dividers=[
            {"x": 168, "door_y0": 84, "door_y1": 134, "threshold_col": (178, 140, 86, 245)},
            {"x": 376, "door_y0": 84, "door_y1": 134, "threshold_col": (182, 196, 210, 245)},
        ],
        border_col=(24, 32, 48, 255),
        trim_col=(186, 152, 86, 255),
        door_cx=264,
    )
    win = "window_night" if is_night else "window_day"
    draw_rug(room, "INT", "blue", 32, 82, 6, 4)
    paste_over(room, load_tile("MO", win), 24, 12)
    paste_over(room, load_tile("INT", "painting_sea"), 66, 13)
    paste_over(room, load_tile("MO", win), 120, 12)
    paste_furniture(room, "MO", "wardrobe", 8, 20)
    paste_furniture(room, "MO", "bookshelf", 8, 124)
    paste_furniture(room, "INT", "dresser", 26, 136)
    paste_furniture(room, "MO", "plant_tall", 142, 20)
    draw_rug(room, "INT", "red", 212, 86, 7, 4)
    paste_over(room, load_tile("MO", "wall_cabinet"), 184, 12)
    paste_over(room, load_tile("MO", "range_hood"), 216, 12)
    paste_over(room, load_tile("MO", win), 296, 12)
    paste_over(room, load_tile("INT", "painting_landscape"), 330, 13)
    paste_furniture(room, "MO", "fridge", 176, 18)
    paste_furniture(room, "MO", "counter_sink", 192, 28)
    paste_furniture(room, "MO", "counter_oven", 208, 28)
    paste_furniture(room, "MO", "counter_coffee", 224, 28)
    paste_furniture(room, "MO", "armchair_teal", 204, 140)
    paste_furniture(room, "MO", "coffee_table", 316, 122)
    paste_furniture(room, "MO", "plant_tall", 352, 22)
    paste_furniture(room, "INT", "floor_lamp", 180, 124)
    draw_rug(room, "MO", "teal", 416, 86, 4, 3)
    paste_over(room, load_tile("MO", "towel_rail"), 392, 14)
    paste_over(room, load_tile("MO", "bath_mirror"), 424, 12)
    paste_over(room, load_tile("MO", "bath_mirror"), 446, 12)
    paste_over(room, load_tile("MO", win), 482, 12)
    paste_furniture(room, "MO", "vanity", 422, 24)
    paste_furniture(room, "MO", "vanity", 444, 24)
    paste_furniture(room, "MO", "bathtub", 392, 136)
    paste_furniture(room, "MO", "toilet", 500, 132)
    paste_furniture(room, "MO", "plant_tall", 386, 22)
    paste_furniture(room, "MO", "plant_snake", 498, 72)
    save_png(room, r"assets\sprites\interiors\home_t2_bg_night.png" if is_night else r"assets\sprites\interiors\home_t2_bg.png")


# ==============================================================================
# 4. CLUBHOUSE (448x160, wx0=-112, wy0=-78)
# ==============================================================================
for is_night in (False, True):
    begin_record("clubhouse", not is_night)
    room = draw_multiroom_shell(
        448, 160,
        zones=[
            {"x0": 0, "x1": 224, "wall_pack": "MO", "wall_style": "paint", "floor_pack": "MO", "floor_prefix": "floor_terrazzo"},
            {"x0": 224, "x1": 448, "wall_pack": "MO", "wall_style": "paint", "floor_pack": "MO", "floor_prefix": "floor_carpet", "tint": (0.86, 0.92, 1.04)},
        ],
        dividers=[{"x": 224, "door_y0": 72, "door_y1": 122, "wall_col": (28, 40, 66, 255), "trim_col": (118, 146, 188, 255), "threshold_col": (166, 134, 72, 240)}],
        border_col=(26, 38, 64, 255),
        trim_col=(112, 142, 186, 255),
        door_cx=112,
    )
    win = "window_night" if is_night else "window_day"
    draw_rug(room, "INT", "blue", 56, 82, 7, 3)
    paste_over(room, load_tile("MO", win), 24, 12)
    paste_over(room, load_tile("MO", "cork_board"), 64, 13)
    paste_over(room, load_tile("MO", "poster_stripes"), 144, 13)
    paste_over(room, load_tile("MO", win), 178, 12)
    paste_furniture(room, "MO", "reception_desk", 92, 40)
    paste_furniture(room, "MO", "desk_laptop", 98, 36, shadow=False)
    paste_furniture(room, "MO", "office_chair_down", 104, 26)
    paste_furniture(room, "MO", "plant_tall", 8, 20)
    paste_furniture(room, "MO", "bookshelf", 196, 20)
    paste_furniture(room, "MO", "coffee_table", 16, 108)
    paste_furniture(room, "INT", "armchair_blue", 174, 126)
    paste_furniture(room, "MO", "plant_snake", 198, 120)
    draw_rug(room, "INT", "blue", 280, 78, 7, 4)
    paste_over(room, load_tile("MO", win), 252, 12)
    paste_over(room, load_tile("MO", "whiteboard"), 312, 12)
    paste_over(room, load_tile("MO", "cork_board"), 354, 13)
    paste_over(room, load_tile("MO", win), 400, 12)
    paste_furniture(room, "MO", "filing_cabinet", 236, 20)
    paste_furniture(room, "MO", "bookshelf", 420, 20)
    paste_furniture(room, "MO", "bookshelf", 402, 20)
    paste_furniture(room, "MO", "plant_tall", 422, 118)
    paste_furniture(room, "INT", "armchair_blue", 386, 128)
    save_png(room, r"assets\sprites\interiors\clubhouse_bg_night.png" if is_night else r"assets\sprites\interiors\clubhouse_bg.png")


# ==============================================================================
# 5. PRESS CENTER (448x160, wx0=-112, wy0=-78)
# ==============================================================================
for is_night in (False, True):
    begin_record("press_center", not is_night)
    room = draw_multiroom_shell(
        448, 160,
        zones=[
            {"x0": 0, "x1": 224, "wall_pack": "MO", "wall_style": "concrete", "floor_pack": "MO", "floor_prefix": "floor_oak"},
            {"x0": 224, "x1": 448, "wall_pack": "MO", "wall_style": "concrete", "floor_pack": "MO", "floor_prefix": "floor_carpet", "tint": (0.82, 0.86, 0.96)},
        ],
        dividers=[{"x": 224, "door_y0": 72, "door_y1": 122, "wall_col": (38, 44, 58, 255), "trim_col": (132, 144, 168, 255), "threshold_col": (146, 152, 164, 240)}],
        border_col=(40, 44, 56, 255),
        trim_col=(140, 148, 164, 255),
        door_cx=112,
    )
    win = "window_night" if is_night else "window_blinds"
    draw_rug(room, "MO", "beige", 64, 82, 6, 3)
    paste_over(room, load_tile("MO", win), 28, 12)
    paste_over(room, load_tile("MO", "cork_board"), 72, 13)
    paste_over(room, load_tile("MO", "ac_unit"), 122, 12)
    paste_over(room, load_tile("MO", win), 178, 12)
    paste_furniture(room, "MO", "desk_white", 48, 42)
    paste_furniture(room, "MO", "desk_laptop", 52, 36, shadow=False)
    paste_furniture(room, "MO", "office_chair_down", 58, 28)
    paste_furniture(room, "MO", "desk_white", 142, 42)
    paste_furniture(room, "MO", "printer", 150, 36, shadow=False)
    paste_furniture(room, "MO", "copier", 196, 22)
    paste_furniture(room, "MO", "plant_snake", 196, 122)
    draw_rug(room, "INT", "blue", 276, 74, 8, 4)
    ov_st = Image.new("RGBA", room.size, (0, 0, 0, 0))
    dr_st = ImageDraw.Draw(ov_st)
    dr_st.rectangle([280, 12, 396, 31], fill=(24, 42, 76, 240), outline=(238, 194, 68, 255))
    dr_st.rectangle([284, 16, 392, 18], fill=(56, 196, 246, 220))
    dr_st.rectangle([284, 24, 392, 26], fill=(238, 194, 68, 200))
    room.alpha_composite(ov_st)
    paste_over(room, load_tile("MO", "exit_sign"), 244, 14)
    paste_over(room, load_tile("MO", "ac_unit"), 406, 12)
    paste_furniture(room, "MO", "filing_cabinet", 422, 114)
    paste_furniture(room, "MO", "armchair_grey", 252, 126)
    paste_furniture(room, "MO", "armchair_grey", 390, 126)
    save_png(room, r"assets\sprites\interiors\press_center_bg_night.png" if is_night else r"assets\sprites\interiors\press_center_bg.png")


# ==============================================================================
# 6. NIGHTCLUB (432x144, wx0=-112, wy0=-78)
# ==============================================================================
begin_record("nightclub", True)
nc = draw_multiroom_shell(
    432, 144,
    zones=[
        {"x0": 0, "x1": 228, "wall_pack": "MO", "wall_style": "brick", "floor_pack": "INT", "floor_prefix": "floor_checker", "tint": (0.40, 0.32, 0.62)},
        {"x0": 228, "x1": 432, "wall_pack": "MO", "wall_style": "brick", "floor_pack": "INT", "floor_prefix": "floor_carpet", "tint": (0.46, 0.28, 0.60)},
    ],
    dividers=[{"x": 228, "door_y0": 62, "door_y1": 112, "wall_col": (24, 16, 42, 255), "trim_col": (222, 64, 190, 255), "threshold_col": (148, 36, 98, 235)}],
    border_col=(22, 16, 38, 255),
    trim_col=(136, 52, 168, 255),
    door_cx=112,
)
ov_nc = Image.new("RGBA", (432, 144), (0, 0, 0, 0))
dr_nc = ImageDraw.Draw(ov_nc)
dr_nc.rectangle([5, 31, 220, 32], fill=(236, 68, 198, 190))
dr_nc.rectangle([235, 31, 426, 32], fill=(64, 226, 250, 190))
dr_nc.rectangle([76, 68, 148, 116], fill=(46, 22, 82, 85), outline=(56, 224, 248, 155))
dr_nc.rectangle([82, 74, 142, 110], outline=(238, 72, 192, 125))
nc.alpha_composite(ov_nc)
paste_over(nc, load_tile("MO", "window_night"), 28, 12)
paste_over(nc, load_tile("MO", "ac_unit"), 64, 12)
paste_over(nc, load_tile("MO", "poster_stripes"), 104, 13)
paste_over(nc, load_tile("MO", "window_night"), 176, 12)
paste_over(nc, load_tile("MO", "exit_sign"), 198, 14)
paste_furniture(nc, "MO", "drinks_fridge", 150, 18, tint=(0.82, 0.74, 1.02))
draw_rug(nc, "INT", "red", 272, 66, 7, 3, tint=(0.76, 0.42, 0.84))
paste_over(nc, load_tile("MO", "poster_stripes"), 264, 13)
paste_over(nc, load_tile("MO", "window_night"), 316, 12)
paste_over(nc, load_tile("MO", "poster_sun"), 368, 13)
paste_furniture(nc, "MO", "drinks_fridge", 240, 18, tint=(0.86, 0.72, 1.06))
paste_furniture(nc, "MO", "plant_tall", 408, 102, tint=(0.78, 0.72, 1.04))
save_png(nc, r"assets\sprites\interiors\nightclub_bg.png")


# ==============================================================================
# 7. GOL CAFE (384x144, wx0=-112, wy0=-78)
# ==============================================================================
for is_night in (False, True):
    begin_record("gol_cafe", not is_night)
    room = draw_multiroom_shell(
        384, 144,
        zones=[
            {"x0": 0, "x1": 228, "wall_pack": "INT", "wall_style": "plaster", "floor_pack": "MO", "floor_prefix": "floor_walnut"},
            {"x0": 228, "x1": 384, "wall_pack": "INT", "wall_style": "plaster", "floor_pack": "INT", "floor_prefix": "floor_parquet"},
        ],
        dividers=[{"x": 228, "door_y0": 72, "door_y1": 118, "wall_col": (56, 40, 30, 255), "trim_col": (162, 128, 94, 255)}],
        border_col=(56, 40, 30, 255),
        trim_col=(156, 124, 92, 255),
        door_cx=112,
    )
    win = "window_night" if is_night else "window_day"
    draw_rug(room, "MO", "beige", 48, 74, 8, 3)
    paste_over(room, load_tile("MO", win), 28, 12)
    paste_over(room, load_tile("INT", "painting_sea"), 62, 13)
    paste_over(room, load_tile("MO", "menu_board"), 96, 12)
    paste_over(room, load_tile("MO", "wall_shelf"), 144, 13)
    paste_over(room, load_tile("MO", win), 180, 12)
    paste_furniture(room, "MO", "plant_tall", 6, 20)
    paste_furniture(room, "MO", "counter_coffee", 148, 30)
    paste_furniture(room, "MO", "drinks_fridge", 202, 18)
    paste_furniture(room, "INT", "plant_small", 8, 116)
    paste_furniture(room, "INT", "vase_flowers", 168, 30, shadow=False)
    draw_rug(room, "INT", "green", 262, 68, 6, 3)
    paste_over(room, load_tile("MO", win), 254, 12)
    paste_over(room, load_tile("INT", "painting_still_life"), 298, 13)
    paste_over(room, load_tile("MO", win), 338, 12)
    paste_furniture(room, "INT", "bookcase", 238, 20)
    paste_furniture(room, "MO", "plant_tall", 360, 20)
    paste_furniture(room, "INT", "floor_lamp", 360, 102)
    paste_furniture(room, "INT", "armchair_red", 248, 112)
    paste_furniture(room, "MO", "plant_snake", 342, 114)
    save_png(room, r"assets\sprites\interiors\gol_cafe_bg_night.png" if is_night else r"assets\sprites\interiors\gol_cafe_bg.png")


# ==============================================================================
# 8. SPORT SHOP (384x144, wx0=-112, wy0=-78)
# ==============================================================================
for is_night in (False, True):
    begin_record("sport_shop", not is_night)
    room = draw_multiroom_shell(
        384, 144,
        zones=[
            {"x0": 0, "x1": 228, "wall_pack": "MO", "wall_style": "paint", "floor_pack": "MO", "floor_prefix": "floor_whitetile"},
            {"x0": 228, "x1": 384, "wall_pack": "MO", "wall_style": "concrete", "floor_pack": "MO", "floor_prefix": "floor_terrazzo"},
        ],
        dividers=[{"x": 228, "door_y0": 72, "door_y1": 118, "wall_col": (30, 56, 44, 255), "trim_col": (106, 168, 132, 255), "threshold_col": (62, 152, 86, 235)}],
        border_col=(30, 58, 44, 255),
        trim_col=(108, 168, 134, 255),
        door_cx=112,
    )
    win = "window_night" if is_night else "window_day"
    draw_rug(room, "MO", "teal", 64, 74, 6, 3)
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
    draw_rug(room, "INT", "green", 266, 62, 5, 4)
    paste_over(room, load_tile("INT", "mirror"), 264, 13)
    paste_over(room, load_tile("MO", "poster_stripes"), 302, 13)
    paste_over(room, load_tile("INT", "mirror"), 340, 13)
    paste_furniture(room, "MO", "shop_shelf", 240, 20)
    paste_furniture(room, "INT", "goods_shelf", 360, 20)
    paste_furniture(room, "INT", "bench", 282, 38)
    paste_furniture(room, "MO", "boxes", 242, 116)
    paste_furniture(room, "INT", "crate", 358, 114)
    save_png(room, r"assets\sprites\interiors\sport_shop_bg_night.png" if is_night else r"assets\sprites\interiors\sport_shop_bg.png")


# ==============================================================================
# 9. CORNER CAFE (368x144, wx0=-112, wy0=-78)
# ==============================================================================
for is_night in (False, True):
    begin_record("corner_cafe", not is_night)
    room = draw_multiroom_shell(
        368, 144,
        zones=[
            {"x0": 0, "x1": 228, "wall_pack": "INT", "wall_style": "logs", "floor_pack": "INT", "floor_prefix": "floor_planks"},
            {"x0": 228, "x1": 368, "wall_pack": "INT", "wall_style": "logs", "floor_pack": "INT", "floor_prefix": "floor_planks"},
        ],
        dividers=[{"x": 228, "door_y0": 72, "door_y1": 118, "wall_col": (54, 38, 26, 255), "trim_col": (138, 102, 68, 255)}],
        border_col=(54, 38, 26, 255),
        trim_col=(138, 102, 68, 255),
        door_cx=112,
    )
    win = "window_night" if is_night else "window_day"
    draw_rug(room, "INT", "red", 48, 76, 8, 3)
    paste_over(room, load_tile("INT", win), 24, 12)
    paste_over(room, load_tile("INT", "painting_landscape"), 150, 13)
    paste_over(room, load_tile("INT", "clock"), 182, 12)
    paste_furniture(room, "INT", "plant_tall", 6, 20)
    paste_furniture(room, "INT", "bookcase", 200, 20)
    paste_furniture(room, "INT", "barrel", 10, 114)
    paste_furniture(room, "INT", "stool", 26, 116)
    draw_rug(room, "INT", "red", 260, 72, 5, 3)
    paste_over(room, load_tile("INT", win), 256, 12)
    paste_over(room, load_tile("INT", "painting_sea"), 306, 13)
    paste_furniture(room, "INT", "bookcase", 344, 20)
    paste_furniture(room, "INT", "desk", 276, 30)
    paste_furniture(room, "INT", "chair_right", 268, 106)
    paste_furniture(room, "INT", "table_round", 282, 106)
    paste_furniture(room, "INT", "chair_left", 296, 106)
    paste_over(room, load_drink("tea", 8), 286, 106)
    paste_furniture(room, "INT", "sofa_red", 326, 114)
    save_png(room, r"assets\sprites\interiors\corner_cafe_bg_night.png" if is_night else r"assets\sprites\interiors\corner_cafe_bg.png")


# ==============================================================================
# 10. REAL ESTATE OFFICE (384x144, wx0=-112, wy0=-78)
#     Room 1: Sales Showcase & Reception -> Room 2: Title Deeds & Architect Office
# ==============================================================================
for is_night in (False, True):
    begin_record("real_estate", not is_night)
    room = draw_multiroom_shell(
        384, 144,
        zones=[
            {"x0": 0, "x1": 228, "wall_pack": "MO", "wall_style": "paint", "floor_pack": "MO", "floor_prefix": "floor_oak"},
            {"x0": 228, "x1": 384, "wall_pack": "MO", "wall_style": "paint", "floor_pack": "MO", "floor_prefix": "floor_terrazzo"},
        ],
        dividers=[{"x": 228, "door_y0": 72, "door_y1": 118, "wall_col": (24, 52, 42, 255), "trim_col": (212, 174, 74, 255), "threshold_col": (182, 148, 72, 240)}],
        border_col=(24, 48, 38, 255),
        trim_col=(198, 166, 82, 255),
        door_cx=112,
    )
    win = "window_night" if is_night else "window_day"
    # Room 1: Real Estate Showroom
    draw_rug(room, "INT", "green", 56, 76, 7, 3)
    paste_over(room, load_tile("MO", win), 24, 12)
    paste_over(room, load_tile("MO", "whiteboard"), 64, 12)
    paste_over(room, load_tile("MO", "cork_board"), 144, 13)
    paste_over(room, load_tile("MO", win), 182, 12)
    paste_furniture(room, "MO", "reception_desk", 92, 40)
    paste_furniture(room, "MO", "desk_laptop", 98, 36, shadow=False)
    paste_furniture(room, "MO", "office_chair_down", 104, 26)
    paste_furniture(room, "MO", "plant_tall", 8, 20)
    paste_furniture(room, "MO", "bookshelf", 200, 20)
    paste_furniture(room, "MO", "coffee_table", 16, 98)
    paste_furniture(room, "MO", "armchair_grey", 174, 116)
    paste_furniture(room, "MO", "plant_snake", 202, 108)
    # Room 2: Title Deeds & Architecture Room
    draw_rug(room, "MO", "beige", 264, 72, 5, 3)
    paste_over(room, load_tile("MO", win), 258, 12)
    paste_over(room, load_tile("INT", "painting_landscape"), 300, 13)
    paste_over(room, load_tile("MO", win), 336, 12)
    paste_furniture(room, "MO", "filing_cabinet", 240, 20)
    paste_furniture(room, "MO", "filing_cabinet", 258, 20)
    paste_furniture(room, "MO", "meeting_table", 294, 42)
    paste_furniture(room, "MO", "office_chair_up", 306, 62)
    paste_furniture(room, "MO", "bookshelf", 358, 20)
    paste_furniture(room, "MO", "plant_tall", 358, 102)
    save_png(room, r"assets\sprites\interiors\real_estate_bg_night.png" if is_night else r"assets\sprites\interiors\real_estate_bg.png")


# ==============================================================================
# 11. FRIEND HOUSE INTERIOR (336x144, wx0=-112, wy0=-78)
#     Room 1: Cozy Footballer Living Room -> Room 2: Bedroom
# ==============================================================================
for is_night in (False, True):
    begin_record("friend_home", not is_night)
    room = draw_multiroom_shell(
        336, 144,
        zones=[
            {"x0": 0, "x1": 216, "wall_pack": "INT", "wall_style": "plaster", "floor_pack": "MO", "floor_prefix": "floor_oak"},
            {"x0": 216, "x1": 336, "wall_pack": "MO", "wall_style": "paint", "floor_pack": "MO", "floor_prefix": "floor_walnut"},
        ],
        dividers=[{"x": 216, "door_y0": 72, "door_y1": 116, "wall_col": (48, 38, 34, 255), "trim_col": (152, 128, 102, 255)}],
        border_col=(46, 38, 34, 255),
        trim_col=(150, 128, 102, 255),
        door_cx=108,
    )
    win = "window_night" if is_night else "window_day"
    # Room 1: Living & Kitchen
    draw_rug(room, "INT", "blue", 52, 74, 7, 3)
    paste_over(room, load_tile("MO", win), 24, 12)
    paste_over(room, load_tile("MO", "poster_stripes"), 72, 13)
    paste_over(room, load_tile("INT", "painting_sea"), 118, 13)
    paste_over(room, load_tile("MO", win), 172, 12)
    paste_furniture(room, "MO", "fridge", 8, 18)
    paste_furniture(room, "MO", "counter_sink", 24, 28)
    paste_furniture(room, "MO", "counter_coffee", 40, 28)
    paste_furniture(room, "MO", "bookshelf", 190, 20)
    paste_furniture(room, "MO", "coffee_table", 16, 98)
    paste_furniture(room, "MO", "plant_tall", 190, 102)
    # Room 2: Friend Bedroom
    draw_rug(room, "MO", "beige", 244, 76, 4, 3)
    paste_over(room, load_tile("MO", win), 274, 12)
    paste_furniture(room, "MO", "bed_single_teal", 296, 26)
    paste_furniture(room, "MO", "nightstand", 278, 30)
    paste_furniture(room, "MO", "wardrobe", 228, 20)
    paste_furniture(room, "MO", "desk_oak", 294, 112)
    paste_furniture(room, "MO", "plant_small", 232, 116)
    save_png(room, r"assets\sprites\interiors\friend_home_bg_night.png" if is_night else r"assets\sprites\interiors\friend_home_bg.png")


# ==============================================================================
# 12. HOME GARDEN HOUSE (Mahalle Bahçeli Müstakil Ev, 464x160, wx0=-232, wy0=-78)
#     Left: Cozy Bedroom & Study | Center: Timber Living & Kitchen | Right: Tiled Bath
# ==============================================================================
for is_night in (False, True):
    begin_record("home_garden", not is_night)
    room = draw_multiroom_shell(
        464, 160,
        zones=[
            {"x0": 0, "x1": 152, "wall_pack": "INT", "wall_style": "plaster", "floor_pack": "MO", "floor_prefix": "floor_oak"},
            {"x0": 152, "x1": 352, "wall_pack": "INT", "wall_style": "plaster", "floor_pack": "INT", "floor_prefix": "floor_parquet"},
            {"x0": 352, "x1": 464, "wall_pack": "MO", "wall_style": "tiles", "floor_pack": "MO", "floor_prefix": "floor_whitetile"},
        ],
        dividers=[
            {"x": 152, "door_y0": 78, "door_y1": 124, "threshold_col": (162, 122, 80, 240)},
            {"x": 352, "door_y0": 78, "door_y1": 124, "threshold_col": (176, 190, 200, 240)},
        ],
        border_col=(44, 52, 42, 255),
        trim_col=(142, 168, 126, 255),
        door_cx=232,
    )
    win = "window_night" if is_night else "window_day"
    # Left: Bedroom & PC Study (px 0..144)
    draw_rug(room, "INT", "green", 30, 76, 5, 3)
    paste_over(room, load_tile("MO", win), 28, 12)
    paste_over(room, load_tile("INT", "painting_landscape"), 68, 13)
    paste_over(room, load_tile("MO", win), 108, 12)
    paste_furniture(room, "MO", "wardrobe", 8, 20)
    paste_furniture(room, "MO", "nightstand", 66, 30)
    paste_furniture(room, "INT", "bookcase", 8, 114)
    paste_furniture(room, "MO", "plant_tall", 28, 112)
    # Center: Sunlit Garden Living & Kitchen (px 160..344)
    draw_rug(room, "MO", "beige", 196, 80, 7, 3)
    paste_over(room, load_tile("MO", "wall_cabinet"), 172, 12)
    paste_over(room, load_tile("MO", win), 246, 12)
    paste_over(room, load_tile("INT", "painting_still_life"), 282, 13)
    paste_over(room, load_tile("MO", win), 316, 12)
    paste_furniture(room, "MO", "fridge", 160, 18)
    paste_furniture(room, "MO", "counter_sink", 176, 28)
    paste_furniture(room, "MO", "counter_hob", 192, 28)
    paste_furniture(room, "MO", "counter_coffee", 208, 28)
    paste_furniture(room, "MO", "coffee_table", 296, 110)
    paste_furniture(room, "MO", "plant_tall", 326, 20)
    paste_furniture(room, "INT", "floor_lamp", 164, 112)
    # Right: Garden Bath (px 360..460)
    paste_over(room, load_tile("MO", "towel_rail"), 366, 14)
    paste_over(room, load_tile("MO", "bath_mirror"), 396, 12)
    paste_furniture(room, "MO", "vanity", 394, 24)
    paste_furniture(room, "MO", "bathtub", 366, 122)
    paste_furniture(room, "MO", "toilet", 436, 116)
    paste_furniture(room, "MO", "plant_snake", 364, 30)
    save_png(room, r"assets\sprites\interiors\home_garden_bg_night.png" if is_night else r"assets\sprites\interiors\home_garden_bg.png")


# ==============================================================================
# 13. BOULEVARD BISTRO CAFE (Kuzey Bulvarı Şık Bistro & Pastane, 384x144, wx0=-112, wy0=-78)
#     Room 1: Espresso & Patisserie Bar -> Room 2: Sunlit Garden Lounge
# ==============================================================================
for is_night in (False, True):
    begin_record("bistro_cafe", not is_night)
    room = draw_multiroom_shell(
        384, 144,
        zones=[
            {"x0": 0, "x1": 228, "wall_pack": "MO", "wall_style": "paint", "floor_pack": "MO", "floor_prefix": "floor_terrazzo"},
            {"x0": 228, "x1": 384, "wall_pack": "INT", "wall_style": "wallpaper", "floor_pack": "MO", "floor_prefix": "floor_oak"},
        ],
        dividers=[{"x": 228, "door_y0": 72, "door_y1": 118, "wall_col": (42, 46, 62, 255), "trim_col": (212, 174, 86, 255), "threshold_col": (176, 144, 86, 240)}],
        border_col=(36, 40, 56, 255),
        trim_col=(204, 168, 86, 255),
        door_cx=112,
    )
    win = "window_night" if is_night else "window_day"
    # Room 1: Boulevard Patisserie & Espresso Bar
    draw_rug(room, "MO", "teal", 48, 76, 8, 3)
    paste_over(room, load_tile("MO", win), 24, 12)
    paste_over(room, load_tile("MO", "menu_board"), 70, 12)
    paste_over(room, load_tile("INT", "painting_still_life"), 124, 13)
    paste_over(room, load_tile("MO", win), 178, 12)
    paste_furniture(room, "MO", "plant_tall", 6, 20)
    paste_furniture(room, "MO", "counter_coffee", 148, 30)
    paste_furniture(room, "MO", "drinks_fridge", 200, 18)
    paste_furniture(room, "INT", "vase_flowers", 168, 30, shadow=False)
    # Room 2: Quiet Bistro Lounge
    draw_rug(room, "MO", "beige", 258, 70, 6, 3)
    paste_over(room, load_tile("MO", win), 254, 12)
    paste_over(room, load_tile("INT", "painting_sea"), 298, 13)
    paste_over(room, load_tile("MO", win), 338, 12)
    paste_furniture(room, "MO", "bookshelf", 240, 20)
    paste_furniture(room, "MO", "plant_tall", 360, 20)
    paste_furniture(room, "MO", "coffee_table", 256, 98)
    paste_furniture(room, "MO", "armchair_grey", 344, 114)
    save_png(room, r"assets\sprites\interiors\bistro_cafe_bg_night.png" if is_night else r"assets\sprites\interiors\bistro_cafe_bg.png")


# ==============================================================================
# SAVE AUTO-GENERATED PIXEL-EXACT FURNITURE COLLIDERS JSON
# ==============================================================================
col_out = os.path.join(DST, "data", "json", "interior_colliders.json")
os.makedirs(os.path.dirname(col_out), exist_ok=True)
with open(col_out, "w", encoding="utf-8") as f:
    json.dump(_ALL_COLLIDERS, f, indent=2)
print(f"INTERIOR_COLLIDERS_EXPORTED rooms={len(_ALL_COLLIDERS)} total_boxes={sum(len(v) for v in _ALL_COLLIDERS.values())}")


# ==============================================================================
# BUILD DISTINCT EXTERIOR BUILDING SPRITES + FOR SALE SIGN + KNOCK DOORS
# ==============================================================================
def build_recolored_ext(src_rel: str, dst_rel: str, fn, banner_text=None, banner_bg=None) -> None:
    p = os.path.join(DST, src_rel)
    if not os.path.exists(p):
        return
    img = shift_hue_palette(Image.open(p), fn)
    if banner_bg is not None:
        ov = Image.new("RGBA", img.size, (0, 0, 0, 0))
        dr = ImageDraw.Draw(ov)
        w, h = img.size
        # Small sleek storefront accent bar above door
        dr.rectangle([w // 2 - 20, h - 30, w // 2 + 20, h - 22], fill=banner_bg, outline=(242, 202, 76, 255))
        img.alpha_composite(ov)
    save_png(img, dst_rel)


# 1. Real Estate Office (Emerald & Gold agency facade based on sport_shop/clubhouse)
build_recolored_ext(
    r"assets\sprites\buildings\clubhouse_ext.png",
    r"assets\sprites\buildings\real_estate_ext.png",
    lambda r, g, b: (r * 0.78 + 14, min(255, g * 1.12 + 12), b * 0.72),
    banner_bg=(20, 84, 54, 245),
)
build_recolored_ext(
    r"assets\sprites\buildings\city_clubhouse_ext.png",
    r"assets\sprites\buildings\city_real_estate_ext.png",
    lambda r, g, b: (r * 0.78 + 12, min(255, g * 1.12 + 12), b * 0.72),
    banner_bg=(18, 78, 52, 245),
)

# 2. Modern 2+1 Apartment Exterior (Warm Cream & Slate-Blue Residence)
build_recolored_ext(
    r"assets\sprites\buildings\home_ext.png",
    r"assets\sprites\buildings\home_apt_ext.png",
    lambda r, g, b: (r * 0.94 + 10, g * 0.96 + 12, min(255, b * 1.14 + 14)),
)
build_recolored_ext(
    r"assets\sprites\buildings\city_home_ext.png",
    r"assets\sprites\buildings\city_home_apt_ext.png",
    lambda r, g, b: (r * 0.92 + 12, g * 0.96 + 14, min(255, b * 1.14 + 14)),
)

# 3. Luxury Footballer Villa Exterior (Ivory Marble & Stadium Gold Roof)
build_recolored_ext(
    r"assets\sprites\buildings\clubhouse_ext.png",
    r"assets\sprites\buildings\home_villa_ext.png",
    lambda r, g, b: (min(255, r * 1.16 + 22), min(255, g * 1.08 + 16), b * 0.84 + 12),
)
build_recolored_ext(
    r"assets\sprites\buildings\city_clubhouse_ext.png",
    r"assets\sprites\buildings\city_home_villa_ext.png",
    lambda r, g, b: (min(255, r * 1.14 + 20), min(255, g * 1.06 + 14), b * 0.84 + 10),
)

# 4. Neighbor / Friend Houses + Garden House + Boulevard Bistro Cafe Exteriors
build_recolored_ext(
    r"assets\sprites\buildings\home_ext.png",
    r"assets\sprites\buildings\neighbor_home_1_ext.png",
    lambda r, g, b: (min(255, r * 1.08 + 8), g * 0.90 + 4, b * 0.86),
)
build_recolored_ext(
    r"assets\sprites\buildings\home_ext.png",
    r"assets\sprites\buildings\neighbor_home_2_ext.png",
    lambda r, g, b: (r * 0.84, min(255, g * 1.02 + 8), min(255, b * 1.06 + 10)),
)
build_recolored_ext(
    r"assets\sprites\buildings\home_ext.png",
    r"assets\sprites\buildings\home_garden_ext.png",
    lambda r, g, b: (r * 0.88 + 8, min(255, g * 1.12 + 12), b * 0.82 + 6),
)
build_recolored_ext(
    r"assets\sprites\buildings\city_home_ext.png",
    r"assets\sprites\buildings\city_home_garden_ext.png",
    lambda r, g, b: (r * 0.88 + 8, min(255, g * 1.10 + 10), b * 0.84 + 8),
)
build_recolored_ext(
    r"assets\sprites\buildings\gol_cafe_ext.png",
    r"assets\sprites\buildings\bistro_cafe_ext.png",
    lambda r, g, b: (r * 0.88 + 10, min(255, g * 0.96 + 10), min(255, b * 1.18 + 14)),
    banner_bg=(34, 52, 84, 245),
)
build_recolored_ext(
    r"assets\sprites\buildings\city_gol_cafe_ext.png",
    r"assets\sprites\buildings\city_bistro_cafe_ext.png",
    lambda r, g, b: (r * 0.88 + 10, min(255, g * 0.96 + 10), min(255, b * 1.18 + 14)),
    banner_bg=(30, 48, 78, 245),
)

# 5. Crisp Pixel 'SATILIK' Yard Sign (16x18)
sign = Image.new("RGBA", (16, 18), (0, 0, 0, 0))
ds = ImageDraw.Draw(sign)
ds.rectangle([7, 9, 8, 17], fill=(92, 62, 36, 255))
ds.rectangle([1, 1, 14, 10], fill=(18, 28, 44, 255), outline=(244, 198, 66, 255))
ds.rectangle([2, 2, 13, 9], fill=(28, 112, 68, 255))
# Tiny golden house roof + price bar icon on sign
ds.polygon([(8, 3), (4, 6), (12, 6)], fill=(252, 214, 86, 255))
ds.rectangle([5, 6, 10, 8], fill=(246, 244, 232, 255))
save_png(sign, r"assets\sprites\props\for_sale_sign.png")

print("ALL_V2_INTERIORS_EXTERIORS_OK")
