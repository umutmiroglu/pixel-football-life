import os
import shutil
from PIL import Image

SRC = r"C:\Users\umutm\Desktop\asetler"
DST = os.getcwd()

MT = os.path.join(SRC, r"Gridwright Modern Town\Tiles\1x")
MO = os.path.join(SRC, r"Gridwright Modern Office & Home\Tiles\1x")
INT = os.path.join(SRC, r"Gridwright Interiors\Tiles\1x")
TD = os.path.join(SRC, r"Gridwright Top-Down Tileset\Tiles\1x")
AN = os.path.join(SRC, r"Gridwright Animals & Pets")


def load_rgba(path: str) -> Image.Image:
    if not os.path.exists(path):
        raise FileNotFoundError(f"Missing tile: {path}")
    return Image.open(path).convert("RGBA")


def save_png(img: Image.Image, rel_dst: str) -> None:
    out = os.path.join(DST, rel_dst)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    img.save(out, "PNG")


def copy_raw(abs_src: str, rel_dst: str) -> None:
    if not os.path.exists(abs_src):
        raise FileNotFoundError(f"Missing raw asset: {abs_src}")
    out = os.path.join(DST, rel_dst)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    shutil.copy2(abs_src, out)


def paste_over(canvas: Image.Image, tile: Image.Image, x: int, y: int) -> None:
    canvas.alpha_composite(tile, (x, y))


def rect_blob_mask(x: int, y: int, w: int, h: int) -> int:
    # Standard 47-tile blob bitmask: N=1, NE=2, E=4, SE=8, S=16, SW=32, W=64, NW=128
    def inside(cx: int, cy: int) -> bool:
        return 0 <= cx < w and 0 <= cy < h

    n = inside(x, y - 1)
    e = inside(x + 1, y)
    s = inside(x, y + 1)
    west = inside(x - 1, y)
    mask = 0
    if n:
        mask |= 1
    if n and e and inside(x + 1, y - 1):
        mask |= 2
    if e:
        mask |= 4
    if s and e and inside(x + 1, y + 1):
        mask |= 8
    if s:
        mask |= 16
    if s and west and inside(x - 1, y + 1):
        mask |= 32
    if west:
        mask |= 64
    if n and west and inside(x - 1, y - 1):
        mask |= 128
    return mask


# ==============================================================================
# 1. TOWN TILESET ATLAS (assets/tilesets/town_tiles_16x16.png — 128x64, 8x4)
# ==============================================================================
atlas = Image.new("RGBA", (128, 64), (0, 0, 0, 0))


def set_atlas(col: int, row: int, base_img: Image.Image, overlay_img: Image.Image = None) -> None:
    tile = base_img.copy().crop((0, 0, 16, 16))
    if overlay_img is not None:
        tile.alpha_composite(overlay_img.crop((0, 0, 16, 16)))
    atlas.paste(tile, (col * 16, row * 16))


grass1 = load_rgba(os.path.join(TD, r"ground\ground_grass_1.png"))
grass2 = load_rgba(os.path.join(TD, r"ground\ground_grass_2.png"))
asph1 = load_rgba(os.path.join(MT, r"ground\asphalt_1.png"))
asph2 = load_rgba(os.path.join(MT, r"ground\asphalt_2.png"))
plaza_g = load_rgba(os.path.join(MT, r"ground\plaza_grey_1.png"))
plaza_r = load_rgba(os.path.join(MT, r"ground\plaza_red_1.png"))
sidewalk_c = load_rgba(os.path.join(MT, r"sidewalk\sidewalk_255.png"))
sidewalk_top_edge = load_rgba(os.path.join(MT, r"sidewalk\sidewalk_199.png"))   # kerb facing south (top of road)
sidewalk_bot_edge = load_rgba(os.path.join(MT, r"sidewalk\sidewalk_124.png"))   # kerb facing north (bottom of road)

# Row 0: Ground
set_atlas(0, 0, grass1)
set_atlas(1, 0, grass2, load_rgba(os.path.join(TD, r"props\grass_tuft_1.png")))
set_atlas(2, 0, grass1, load_rgba(os.path.join(TD, r"props\flowers_yellow.png")))
set_atlas(3, 0, sidewalk_c)  # Clean sidewalk walkways connecting building doors to road!
set_atlas(4, 0, asph1)
set_atlas(5, 0, asph2, load_rgba(os.path.join(MT, r"markings\mark_dash_h_mid.png")))
set_atlas(6, 0, plaza_g)
set_atlas(7, 0, load_rgba(os.path.join(MO, r"floors\floor_oak_1.png")))

# Row 1: Accents & roofs fallback
set_atlas(0, 1, load_rgba(os.path.join(MT, r"roofs\gravel\roof_gravel_255.png")))
set_atlas(1, 1, load_rgba(os.path.join(MT, r"roofs\membrane\roof_membrane_255.png")))
set_atlas(2, 1, plaza_r)
set_atlas(3, 1, load_rgba(os.path.join(TD, r"ground\ground_dirt_1.png")))
set_atlas(4, 1, load_rgba(os.path.join(TD, r"ground\ground_cobble_1.png")))
set_atlas(5, 1, load_rgba(os.path.join(TD, r"ground\ground_grass_3.png")))
set_atlas(6, 1, load_rgba(os.path.join(TD, r"ground\ground_grass_4.png")))
set_atlas(7, 1, load_rgba(os.path.join(MO, r"floors\floor_walnut_1.png")))

# Row 2: Decor (Transparent overlays on DecorLayer)
set_atlas(0, 2, load_rgba(os.path.join(MT, r"props\bush_round.png")))
set_atlas(1, 2, load_rgba(os.path.join(MT, r"props\bush_flowering.png")))
# (2,2) left transparent because StarterTown now spawns real 16x32 day/night street_lamp sprites!
set_atlas(3, 2, load_rgba(os.path.join(MT, r"props\bench_down.png")))
set_atlas(4, 2, load_rgba(os.path.join(TD, r"ground\ground_water_f1.png")))
set_atlas(5, 2, plaza_r)
set_atlas(6, 2, grass1)
set_atlas(7, 2, grass2)

# Row 3: Road curbs, crosswalks, flowerbeds, alley cobble, bus hatch
set_atlas(0, 3, sidewalk_top_edge)  # Top kerb edge of boulevard
set_atlas(1, 3, sidewalk_bot_edge)  # Bottom kerb edge of boulevard
set_atlas(2, 3, asph1, load_rgba(os.path.join(MT, r"markings\mark_zebra_v.png")))
set_atlas(3, 3, load_rgba(os.path.join(MT, r"props\flower_bed_red.png")))
set_atlas(4, 3, load_rgba(os.path.join(TD, r"ground\ground_cobble_2.png")))
set_atlas(5, 3, asph1, load_rgba(os.path.join(MT, r"markings\mark_hatch.png")))
set_atlas(6, 3, load_rgba(os.path.join(MT, r"props\flower_bed_yellow.png")))
set_atlas(7, 3, load_rgba(os.path.join(MT, r"props\planter_flowers.png")))

save_png(atlas, r"assets\tilesets\town_tiles_16x16.png")


# ==============================================================================
# 2. 7 MODERN TOWN BUILDING EXTERIORS (112x80 = 7x5 tiles & 128x80 = 8x5 tiles)
# ==============================================================================
def build_modern_building(
    cols: int,
    roof_style: str,
    facade_style: str,
    awning_color: str,
    sign_file: str,
    roof_prop_file: str,
    use_shop_windows: bool,
    lit_windows: bool,
    door_at_top: bool,
    tint_rgb: tuple = None,
) -> Image.Image:
    rows = 5
    img = Image.new("RGBA", (cols * 16, rows * 16), (0, 0, 0, 0))
    roof_rows = 3

    # Top 3 rows: autotiled roof
    for ry in range(roof_rows):
        for rx in range(cols):
            m = rect_blob_mask(rx, ry, cols, roof_rows)
            tile = load_rgba(os.path.join(MT, "roofs", roof_style, f"roof_{roof_style}_{m:03d}.png"))
            paste_over(img, tile, rx * 16, ry * 16)

    # Bottom 2 rows: facade walls + windows + door
    door_col = cols // 2
    win_kind = ("shop_lit" if lit_windows else "shop") if use_shop_windows else ("window_lit" if lit_windows else "window")
    for fy_idx, gy in enumerate([3, 4]):
        for rx in range(cols):
            pos = "left" if rx == 0 else ("right" if rx == cols - 1 else "middle")
            if gy == 4 and rx == door_col and not door_at_top:
                part = "door"
            elif gy == 3 and rx in (1, cols - 2):
                part = "window_lit" if lit_windows else "window"
            elif gy == 4 and rx in (1, cols - 2):
                part = win_kind
            elif gy == 4 and rx == door_col and door_at_top:
                part = win_kind
            else:
                part = "wall"
            tile = load_rgba(os.path.join(MT, "facades", facade_style, f"facade_{facade_style}_{part}_{pos}.png"))
            paste_over(img, tile, rx * 16, gy * 16)

    # Awning accent (centered over entrance or front windows)
    if awning_color:
        aw_y = 0 if door_at_top else 48
        aw_start = door_col - 1
        for i, side in enumerate(["left", "middle", "right"]):
            aw = load_rgba(os.path.join(MT, "awnings", f"awning_{awning_color}_{side}.png"))
            paste_over(img, aw, (aw_start + i) * 16, aw_y)

    # Hanging shop sign
    if sign_file:
        sg = load_rgba(os.path.join(MT, "signs", sign_file))
        paste_over(img, sg, (door_col + 1) * 16, 48 if not door_at_top else 16)

    # Rooftop prop (AC unit, satellite dish, solar panel, antenna)
    if roof_prop_file:
        rp = load_rgba(os.path.join(MT, "roof_props", roof_prop_file))
        paste_over(img, rp, 16, 12)

    # Subtle optional color tint (e.g. violet neon night club mood)
    if tint_rgb is not None:
        r_m, g_m, b_m = tint_rgb
        px = img.load()
        for py in range(img.height):
            for px_i in range(img.width):
                r, g, b, a = px[px_i, py]
                if a > 0:
                    px[px_i, py] = (
                        min(255, int(r * r_m)),
                        min(255, int(g * g_m)),
                        min(255, int(b * b_m)),
                        a,
                    )
    return img


save_png(build_modern_building(7, "gravel", "siding", "blue", "", "solar_panel.png", False, True, False),
         r"assets\sprites\buildings\home_ext.png")
save_png(build_modern_building(8, "membrane", "concrete", "blue", "", "satellite_dish.png", True, True, False, (0.90, 0.96, 1.12)),
         r"assets\sprites\buildings\clubhouse_ext.png")
save_png(build_modern_building(7, "gravel", "brick", "", "sign_books.png", "antenna.png", False, True, False),
         r"assets\sprites\buildings\press_ext.png")
save_png(build_modern_building(7, "gravel", "plaster", "red", "sign_cafe.png", "skylight.png", True, True, True),
         r"assets\sprites\buildings\gol_cafe_ext.png")
save_png(build_modern_building(8, "membrane", "concrete", "", "", "ac_unit.png", True, True, True, (0.86, 0.72, 1.15)),
         r"assets\sprites\buildings\nightclub_ext.png")
save_png(build_modern_building(7, "gravel", "plaster", "green", "sign_shop.png", "vent.png", True, True, True),
         r"assets\sprites\buildings\sport_shop_ext.png")
save_png(build_modern_building(7, "gravel", "brick", "yellow", "sign_bakery.png", "ac_unit.png", True, True, True),
         r"assets\sprites\buildings\corner_cafe_ext.png")


# ==============================================================================
# 3. 7 WALKABLE ROOM INTERIORS (224x144 = 14x9 tiles of 16x16)
# ==============================================================================
def build_interior_room(
    wall_pack: str,
    wall_style: str,
    floor_paths: list,
    rug_pack: str,
    rug_color: str,
    wall_props: list,
    corner_props: list,
    tint_rgb: tuple = None,
) -> Image.Image:
    cols, rows = 14, 9
    img = Image.new("RGBA", (cols * 16, rows * 16), (0, 0, 0, 255))
    floors = [load_rgba(p) for p in floor_paths]

    # Floor fill (rows 1..8, cols 0..13)
    for gy in range(rows):
        for gx in range(cols):
            f_tile = floors[(gx * 3 + gy * 5) % len(floors)]
            paste_over(img, f_tile, gx * 16, gy * 16)

    # Top back wall (2 rows: y=0 dark top, y=1 skirted face) using autotile wall pieces
    wall_dir = os.path.join(MO if wall_pack == "MO" else INT, "walls", wall_style)
    for gx in range(cols):
        m_top = 16 | (4 if gx < cols - 1 else 0) | (64 if gx > 0 else 0) | (8 if gx < cols - 1 else 0) | (32 if gx > 0 else 0)
        m_bot = 1 | (4 if gx < cols - 1 else 0) | (64 if gx > 0 else 0) | (2 if gx < cols - 1 else 0) | (128 if gx > 0 else 0)
        t0 = load_rgba(os.path.join(wall_dir, f"wall_{wall_style}_{m_top:03d}.png"))
        t1 = load_rgba(os.path.join(wall_dir, f"wall_{wall_style}_{m_bot:03d}.png"))
        paste_over(img, t0, gx * 16, 0)
        paste_over(img, t1, gx * 16, 16)

    # Center 9-slice rug (cols 4..9, rows 4..6 -> 6x3 tiles)
    if rug_color:
        r_dir = os.path.join(MO if rug_pack == "MO" else INT, "rugs")
        for ry, gy in enumerate(range(4, 7)):
            for rx, gx in enumerate(range(4, 10)):
                if ry == 0 and rx == 0:
                    suf = "tl"
                elif ry == 0 and rx == 5:
                    suf = "tr"
                elif ry == 2 and rx == 0:
                    suf = "bl"
                elif ry == 2 and rx == 5:
                    suf = "br"
                elif ry == 0:
                    suf = "t"
                elif ry == 2:
                    suf = "b"
                elif rx == 0:
                    suf = "l"
                elif rx == 5:
                    suf = "r"
                else:
                    suf = "c"
                rt = load_rgba(os.path.join(r_dir, f"rug_{rug_color}_{suf}.png"))
                paste_over(img, rt, gx * 16, gy * 16)

    # Wall decor props (windows, clocks, paintings, menu boards, whiteboards)
    for p_path, px, py in wall_props:
        paste_over(img, load_rgba(p_path), px, py)

    # Corner decorative plants/lamps/vending machines (outside walk center)
    for p_path, px, py in corner_props:
        paste_over(img, load_rgba(p_path), px, py)

    # Exit doorway visual at bottom center (cols 6..7, row 8)
    exit_sign = load_rgba(os.path.join(MO, r"wall_decor\exit_sign.png"))
    paste_over(img, exit_sign, 104, 128)

    if tint_rgb is not None:
        r_m, g_m, b_m = tint_rgb
        px = img.load()
        for py in range(img.height):
            for px_i in range(img.width):
                r, g, b, a = px[px_i, py]
                if a > 0:
                    px[px_i, py] = (min(255, int(r * r_m)), min(255, int(g * g_m)), min(255, int(b * b_m)), a)
    return img


# 1. Home
save_png(build_interior_room(
    "MO", "paint",
    [os.path.join(MO, f"floors\\floor_oak_{i}.png") for i in range(1, 5)],
    "MO", "teal",
    [
        (os.path.join(MO, r"wall_decor\window_day.png"), 32, 12),
        (os.path.join(MO, r"wall_decor\poster_mountains.png"), 104, 14),
        (os.path.join(MO, r"wall_decor\window_day.png"), 176, 12),
    ],
    [
        (os.path.join(MO, r"furniture\office\plant_tall.png"), 4, 24),
        (os.path.join(MO, r"furniture\office\plant_snake.png"), 204, 24),
    ],
), r"assets\sprites\interiors\home_bg.png")

# 2. Clubhouse
save_png(build_interior_room(
    "MO", "brick",
    [os.path.join(MO, f"floors\\floor_carpet_{i}.png") for i in range(1, 5)],
    "INT", "blue",
    [
        (os.path.join(MO, r"wall_decor\whiteboard.png"), 48, 12),
        (os.path.join(MO, r"wall_decor\wall_clock_f1.png"), 104, 12),
        (os.path.join(MO, r"wall_decor\cork_board.png"), 160, 12),
    ],
    [
        (os.path.join(MO, r"furniture\office\water_cooler_f1.png"), 6, 20),
        (os.path.join(MO, r"furniture\office\plant_tall.png"), 202, 24),
    ],
), r"assets\sprites\interiors\clubhouse_bg.png")

# 3. Press Center
save_png(build_interior_room(
    "MO", "concrete",
    [os.path.join(MO, f"floors\\floor_terrazzo_{i}.png") for i in range(1, 5)],
    "MO", "beige",
    [
        (os.path.join(MO, r"wall_decor\cork_board.png"), 40, 12),
        (os.path.join(MO, r"wall_decor\wall_clock_f1.png"), 104, 12),
        (os.path.join(MO, r"wall_decor\window_blinds.png"), 168, 12),
    ],
    [
        (os.path.join(MO, r"furniture\office\copier.png"), 8, 22),
        (os.path.join(MO, r"furniture\office\vending_machine_f1.png"), 198, 18),
    ],
), r"assets\sprites\interiors\press_center_bg.png")

# 4. Gol Cafe
save_png(build_interior_room(
    "INT", "plaster",
    [os.path.join(MO, f"floors\\floor_walnut_{i}.png") for i in range(1, 5)],
    "MO", "beige",
    [
        (os.path.join(MO, r"wall_decor\window_day.png"), 28, 12),
        (os.path.join(MO, r"wall_decor\menu_board.png"), 104, 12),
        (os.path.join(MO, r"wall_decor\window_day.png"), 180, 12),
    ],
    [
        (os.path.join(MO, r"furniture\office\plant_tall.png"), 6, 24),
        (os.path.join(MO, r"furniture\cafe\drinks_fridge.png"), 202, 18),
    ],
), r"assets\sprites\interiors\gol_cafe_bg.png")

# 5. Nightclub
save_png(build_interior_room(
    "MO", "concrete",
    [os.path.join(INT, f"floors\\floor_checker_{i}.png") for i in range(1, 5)],
    "", "",
    [
        (os.path.join(MO, r"wall_decor\window_night.png"), 32, 12),
        (os.path.join(MO, r"wall_decor\poster_stripes.png"), 104, 14),
        (os.path.join(MO, r"wall_decor\window_night.png"), 176, 12),
    ],
    [
        (os.path.join(MO, r"furniture\living\arc_lamp.png"), 8, 22),
        (os.path.join(MO, r"furniture\living\arc_lamp.png"), 200, 22),
    ],
    tint_rgb=(0.72, 0.54, 1.05),
), r"assets\sprites\interiors\nightclub_bg.png")

# 6. Sport Shop
save_png(build_interior_room(
    "MO", "paint",
    [os.path.join(MO, f"floors\\floor_concrete_{i}.png") for i in range(1, 5)],
    "INT", "green",
    [
        (os.path.join(MO, r"wall_decor\poster_sun.png"), 42, 14),
        (os.path.join(MO, r"wall_decor\wall_shelf.png"), 104, 14),
        (os.path.join(MO, r"wall_decor\window_day.png"), 172, 12),
    ],
    [
        (os.path.join(MO, r"furniture\cafe\shop_shelf.png"), 8, 20),
        (os.path.join(MO, r"furniture\cafe\shop_shelf.png"), 200, 20),
    ],
), r"assets\sprites\interiors\sport_shop_bg.png")

# 7. Corner Cafe
save_png(build_interior_room(
    "INT", "logs",
    [os.path.join(INT, f"floors\\floor_planks_{i}.png") for i in range(1, 5)],
    "INT", "green",
    [
        (os.path.join(INT, r"wall_decor\window_day.png"), 30, 12),
        (os.path.join(INT, r"wall_decor\painting_landscape.png"), 104, 14),
        (os.path.join(INT, r"wall_decor\clock.png"), 178, 12),
    ],
    [
        (os.path.join(INT, r"furniture\decor\plant_tall.png"), 6, 24),
        (os.path.join(INT, r"furniture\decor\floor_lamp.png"), 202, 24),
    ],
), r"assets\sprites\interiors\corner_cafe_bg.png")


# ==============================================================================
# 4. INTERACTIVE FURNITURE, VEHICLE & LIVING TOWN PROPS (assets/sprites/props/)
# ==============================================================================
# Direct crisp replacements for existing props
copy_raw(os.path.join(MT, r"vehicles\bus\bus_left.png"), r"assets\sprites\props\bus_vehicle.png")
copy_raw(os.path.join(MO, r"furniture\bedroom\bed_double_teal.png"), r"assets\sprites\props\bed.png")
copy_raw(os.path.join(MO, r"furniture\living\tv_stand_f1.png"), r"assets\sprites\props\arcade_tv.png")
copy_raw(os.path.join(MO, r"furniture\living\bookshelf.png"), r"assets\sprites\props\trophy_shelf.png")
copy_raw(os.path.join(TD, r"props\tree_round_green.png"), r"assets\sprites\props\tree_oak.png")

# Stitched crisp furniture combos
# PC Desk (32x24) = desk_monitor_f1 + office_chair_up tucked beneath
pc_img = Image.new("RGBA", (32, 24), (0, 0, 0, 0))
paste_over(pc_img, load_rgba(os.path.join(MO, r"furniture\office\desk_monitor_f1.png")), 0, 0)
paste_over(pc_img, load_rgba(os.path.join(MO, r"furniture\office\office_chair_up.png")), 8, 8)
save_png(pc_img, r"assets\sprites\props\pc_desk.png")

# Negotiation Desk (56x32) = meeting_table + chairs on left & right
neg_img = Image.new("RGBA", (56, 32), (0, 0, 0, 0))
paste_over(neg_img, load_rgba(os.path.join(MO, r"furniture\office\office_chair_right.png")), 0, 8)
paste_over(neg_img, load_rgba(os.path.join(MO, r"furniture\office\meeting_table.png")), 12, 0)
paste_over(neg_img, load_rgba(os.path.join(MO, r"furniture\office\office_chair_left.png")), 40, 8)
save_png(neg_img, r"assets\sprites\props\negotiation_desk.png")

# Press Desk (48x24) = desk_laptop + filing_cabinet
pr_img = Image.new("RGBA", (48, 24), (0, 0, 0, 0))
paste_over(pr_img, load_rgba(os.path.join(MO, r"furniture\office\desk_laptop.png")), 0, 4)
paste_over(pr_img, load_rgba(os.path.join(MO, r"furniture\office\filing_cabinet.png")), 32, 0)
save_png(pr_img, r"assets\sprites\props\press_desk.png")

# Cafe Counter (64x24) = cafe_counter x2
cf_img = Image.new("RGBA", (64, 24), (0, 0, 0, 0))
paste_over(cf_img, load_rgba(os.path.join(MO, r"furniture\cafe\cafe_counter.png")), 0, 4)
paste_over(cf_img, load_rgba(os.path.join(MO, r"furniture\cafe\cafe_counter.png")), 32, 4)
save_png(cf_img, r"assets\sprites\props\cafe_counter.png")

# Card Table (40x24) = dining_chair_right + cafe_table + dining_chair_left
ct_img = Image.new("RGBA", (40, 24), (0, 0, 0, 0))
paste_over(ct_img, load_rgba(os.path.join(MO, r"furniture\kitchen\dining_chair_right.png")), 0, 4)
paste_over(ct_img, load_rgba(os.path.join(MO, r"furniture\cafe\cafe_table.png")), 12, 4)
paste_over(ct_img, load_rgba(os.path.join(MO, r"furniture\kitchen\dining_chair_left.png")), 24, 4)
save_png(ct_img, r"assets\sprites\props\card_table.png")

# Nightclub Bar Counter (64x28) = counter_left + counter_coffee + counter_middle + counter_right + bar stools
bar_img = Image.new("RGBA", (64, 28), (0, 0, 0, 0))
paste_over(bar_img, load_rgba(os.path.join(MO, r"furniture\kitchen\counter_left.png")), 0, 0)
paste_over(bar_img, load_rgba(os.path.join(MO, r"furniture\kitchen\counter_coffee.png")), 16, 0)
paste_over(bar_img, load_rgba(os.path.join(MO, r"furniture\kitchen\counter_middle.png")), 32, 0)
paste_over(bar_img, load_rgba(os.path.join(MO, r"furniture\kitchen\counter_right.png")), 48, 0)
paste_over(bar_img, load_rgba(os.path.join(MO, r"furniture\kitchen\bar_stool.png")), 8, 12)
paste_over(bar_img, load_rgba(os.path.join(MO, r"furniture\kitchen\bar_stool.png")), 24, 12)
paste_over(bar_img, load_rgba(os.path.join(MO, r"furniture\kitchen\bar_stool.png")), 40, 12)
save_png(bar_img, r"assets\sprites\props\bar_counter.png")

# Sport Shop Rack (48x32) = shop_counter + shop_shelf
sr_img = Image.new("RGBA", (48, 32), (0, 0, 0, 0))
paste_over(sr_img, load_rgba(os.path.join(INT, r"furniture\shop\shop_counter.png")), 0, 12)
paste_over(sr_img, load_rgba(os.path.join(MO, r"furniture\cafe\shop_shelf.png")), 32, 0)
save_png(sr_img, r"assets\sprites\props\shop_rack.png")

# Extra Living Town Props (Bus stop, fountain, lamps, car, newspaper box, locker bench)
copy_raw(os.path.join(MT, r"props\bus_stop.png"), r"assets\sprites\props\bus_stop.png")
copy_raw(os.path.join(MT, r"props\fountain_f1.png"), r"assets\sprites\props\fountain_f1.png")
copy_raw(os.path.join(MT, r"props\fountain_f2.png"), r"assets\sprites\props\fountain_f2.png")
copy_raw(os.path.join(MT, r"props\fountain_f3.png"), r"assets\sprites\props\fountain_f3.png")
copy_raw(os.path.join(MT, r"props\street_lamp_day.png"), r"assets\sprites\props\street_lamp_day.png")
copy_raw(os.path.join(MT, r"props\street_lamp_night.png"), r"assets\sprites\props\street_lamp_night.png")
copy_raw(os.path.join(MT, r"props\newspaper_box.png"), r"assets\sprites\props\newspaper_box.png")
copy_raw(os.path.join(MT, r"vehicles\car\car_red_right.png"), r"assets\sprites\props\car_red_right.png")
copy_raw(os.path.join(INT, r"furniture\living\bench.png"), r"assets\sprites\props\locker_bench.png")
copy_raw(os.path.join(MO, r"floors\floor_terrazzo_1.png"), r"assets\sprites\props\locker_floor_tile.png")
copy_raw(os.path.join(TD, r"ground\ground_grass_1.png"), r"assets\sprites\props\pitch_grass_tile.png")

# ==============================================================================
# 5. WANDERING TOWN ANIMALS (288x64, 18x4 of 16x16 + 16x16 shadow)
# ==============================================================================
for animal in ["cat_orange_tabby.png", "cat_calico.png", "dog_golden.png", "sparrow.png"]:
    copy_raw(os.path.join(AN, "Sheets", "1x", animal), os.path.join(r"assets\sprites\animals", animal))
copy_raw(os.path.join(AN, "Extras", "1x", "shadow_small.png"), r"assets\sprites\animals\shadow_small.png")

print("PHASE_B_IMPORT_AND_COMPOSITE_OK")
