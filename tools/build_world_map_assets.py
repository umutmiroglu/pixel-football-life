import os
import shutil
from PIL import Image

SRC = r"C:\Users\umutm\Desktop\asetler"
DST = os.getcwd()

MT = os.path.join(SRC, r"Gridwright Modern Town\Tiles\1x")
MO = os.path.join(SRC, r"Gridwright Modern Office & Home\Tiles\1x")
TD = os.path.join(SRC, r"Gridwright Top-Down Tileset\Tiles\1x")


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
# 1. EXPANDED 128x128 (8x8) WORLD TILESET ATLAS (Rows 0..3 backward-compatible!)
# ==============================================================================
atlas = Image.new("RGBA", (128, 128), (0, 0, 0, 0))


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
plaza_g2 = load_rgba(os.path.join(MT, r"ground\plaza_grey_2.png"))
plaza_r = load_rgba(os.path.join(MT, r"ground\plaza_red_1.png"))
plaza_r2 = load_rgba(os.path.join(MT, r"ground\plaza_red_2.png"))
sidewalk_c = load_rgba(os.path.join(MT, r"sidewalk\sidewalk_255.png"))
sidewalk_top_edge = load_rgba(os.path.join(MT, r"sidewalk\sidewalk_199.png"))
sidewalk_bot_edge = load_rgba(os.path.join(MT, r"sidewalk\sidewalk_124.png"))
sidewalk_left_edge = load_rgba(os.path.join(MT, r"sidewalk\sidewalk_031.png"))
sidewalk_right_edge = load_rgba(os.path.join(MT, r"sidewalk\sidewalk_241.png"))

# Row 0 (Existing compatible)
set_atlas(0, 0, grass1)
set_atlas(1, 0, grass2, load_rgba(os.path.join(TD, r"props\grass_tuft_1.png")))
set_atlas(2, 0, grass1, load_rgba(os.path.join(TD, r"props\flowers_yellow.png")))
set_atlas(3, 0, sidewalk_c)
set_atlas(4, 0, asph1)
set_atlas(5, 0, asph2, load_rgba(os.path.join(MT, r"markings\mark_dash_h_mid.png")))
set_atlas(6, 0, plaza_g)
set_atlas(7, 0, load_rgba(os.path.join(MO, r"floors\floor_oak_1.png")))

# Row 1 (Existing compatible)
set_atlas(0, 1, load_rgba(os.path.join(MT, r"roofs\gravel\roof_gravel_255.png")))
set_atlas(1, 1, load_rgba(os.path.join(MT, r"roofs\membrane\roof_membrane_255.png")))
set_atlas(2, 1, plaza_r)
set_atlas(3, 1, load_rgba(os.path.join(TD, r"ground\ground_dirt_1.png")))
set_atlas(4, 1, load_rgba(os.path.join(TD, r"ground\ground_cobble_1.png")))
set_atlas(5, 1, load_rgba(os.path.join(TD, r"ground\ground_grass_3.png")))
set_atlas(6, 1, load_rgba(os.path.join(TD, r"ground\ground_grass_4.png")))
set_atlas(7, 1, load_rgba(os.path.join(MO, r"floors\floor_walnut_1.png")))

# Row 2 (Existing compatible decor)
set_atlas(0, 2, load_rgba(os.path.join(MT, r"props\bush_round.png")))
set_atlas(1, 2, load_rgba(os.path.join(MT, r"props\bush_flowering.png")))
set_atlas(3, 2, load_rgba(os.path.join(MT, r"props\bench_down.png")))
set_atlas(4, 2, load_rgba(os.path.join(TD, r"ground\ground_water_f1.png")))
set_atlas(5, 2, plaza_r)
set_atlas(6, 2, grass1)
set_atlas(7, 2, grass2)

# Row 3 (Existing compatible road curbs, crosswalk, flowerbeds, cobble, hatch)
set_atlas(0, 3, sidewalk_top_edge)
set_atlas(1, 3, sidewalk_bot_edge)
set_atlas(2, 3, asph1, load_rgba(os.path.join(MT, r"markings\mark_zebra_v.png")))
set_atlas(3, 3, load_rgba(os.path.join(MT, r"props\flower_bed_red.png")))
set_atlas(4, 3, load_rgba(os.path.join(TD, r"ground\ground_cobble_2.png")))
set_atlas(5, 3, asph1, load_rgba(os.path.join(MT, r"markings\mark_hatch.png")))
set_atlas(6, 3, load_rgba(os.path.join(MT, r"props\flower_bed_yellow.png")))
set_atlas(7, 3, load_rgba(os.path.join(MT, r"props\planter_flowers.png")))

# Row 4 (NEW: Sand, 4-frame animated water, Wooden Pier/Bridge planks)
sand1 = load_rgba(os.path.join(TD, r"ground\ground_sand_1.png"))
sand2 = load_rgba(os.path.join(TD, r"ground\ground_sand_2.png"))
set_atlas(0, 4, sand1)
set_atlas(1, 4, sand2, load_rgba(os.path.join(TD, r"props\pebbles.png")))
set_atlas(2, 4, load_rgba(os.path.join(TD, r"ground\ground_water_f1.png")))
set_atlas(3, 4, load_rgba(os.path.join(TD, r"ground\ground_water_f2.png")))
set_atlas(4, 4, load_rgba(os.path.join(TD, r"ground\ground_water_f3.png")))
set_atlas(5, 4, load_rgba(os.path.join(TD, r"ground\ground_water_f4.png")))
set_atlas(6, 4, load_rgba(os.path.join(TD, r"ground\ground_planks_1.png")))
set_atlas(7, 4, load_rgba(os.path.join(TD, r"ground\ground_planks_2.png")))

# Row 5 (NEW: Vertical road markings, City plazas, Bricks, Autumn grass)
set_atlas(0, 5, asph2, load_rgba(os.path.join(MT, r"markings\mark_dash_v_mid.png")))
set_atlas(1, 5, asph1, load_rgba(os.path.join(MT, r"markings\mark_zebra_h.png")))
set_atlas(2, 5, plaza_g2)
set_atlas(3, 5, plaza_r2)
set_atlas(4, 5, load_rgba(os.path.join(TD, r"ground\ground_bricks_1.png")))
set_atlas(5, 5, load_rgba(os.path.join(TD, r"ground\ground_bricks_2.png")))
set_atlas(6, 5, load_rgba(os.path.join(TD, r"ground\ground_cobble_3.png")))
set_atlas(7, 5, load_rgba(os.path.join(TD, r"ground\ground_autumn_1.png")))

# Row 6 (NEW: Left/right sidewalk curbs, quay wall, parking, coastal/flowers)
set_atlas(0, 6, sidewalk_left_edge)
set_atlas(1, 6, sidewalk_right_edge)
set_atlas(2, 6, load_rgba(os.path.join(TD, r"ground\ground_bricks_3.png")))
set_atlas(3, 6, asph1, load_rgba(os.path.join(MT, r"markings\mark_parking_h.png")))
set_atlas(4, 6, load_rgba(os.path.join(TD, r"ground\ground_sand_3.png")))
set_atlas(5, 6, grass1, load_rgba(os.path.join(TD, r"props\flowers_blue.png")))
set_atlas(6, 6, grass2, load_rgba(os.path.join(TD, r"props\flowers_red.png")))
set_atlas(7, 6, load_rgba(os.path.join(TD, r"ground\ground_dirt_2.png")))

# Row 7 (NEW: Transparent decor — railings, wood fence, hedges, city details)
set_atlas(0, 7, load_rgba(os.path.join(MT, r"fences\railing_10.png")))
set_atlas(1, 7, load_rgba(os.path.join(TD, r"fences\wood\fence_wood_10.png")))
set_atlas(2, 7, load_rgba(os.path.join(MT, r"fences\hedge_10.png")))
set_atlas(3, 7, load_rgba(os.path.join(MT, r"props\planter_shrub.png")))
set_atlas(4, 7, load_rgba(os.path.join(MT, r"props\mailbox.png")))
set_atlas(5, 7, load_rgba(os.path.join(MT, r"props\trash_can.png")))
set_atlas(6, 7, load_rgba(os.path.join(MT, r"props\fire_hydrant.png")))
set_atlas(7, 7, load_rgba(os.path.join(MT, r"props\manhole.png")))

save_png(atlas, r"assets\tilesets\town_tiles_16x16.png")


# ==============================================================================
# 2. BUILDING EXTERIORS — ALL SOUTH-FACING FRONT DOORS! (Town 2-story & City 3-story)
# ==============================================================================
def build_building(
    cols: int,
    roof_rows: int,
    facade_rows: int,
    roof_style: str,
    facade_style: str,
    awning_color: str,
    sign_file: str,
    roof_prop_file: str,
    use_shop_windows: bool,
    has_door: bool = True,
    tint_rgb: tuple = None,
) -> Image.Image:
    total_rows = roof_rows + facade_rows
    img = Image.new("RGBA", (cols * 16, total_rows * 16), (0, 0, 0, 0))

    # Roof block
    for ry in range(roof_rows):
        for rx in range(cols):
            m = rect_blob_mask(rx, ry, cols, roof_rows)
            tile = load_rgba(os.path.join(MT, "roofs", roof_style, f"roof_{roof_style}_{m:03d}.png"))
            paste_over(img, tile, rx * 16, ry * 16)

    # Facade stories (always south-facing!)
    door_col = cols // 2
    bottom_row = total_rows - 1
    win_kind = "shop_lit" if use_shop_windows else "window_lit"
    for fy in range(facade_rows):
        gy = roof_rows + fy
        for rx in range(cols):
            pos = "left" if rx == 0 else ("right" if rx == cols - 1 else "middle")
            if gy == bottom_row and rx == door_col and has_door:
                part = "door"
            elif gy == bottom_row and (rx in (1, cols - 2) or (not has_door and rx == door_col)):
                part = win_kind
            elif gy < bottom_row and rx in (1, door_col, cols - 2):
                part = "window_lit" if (fy == facade_rows - 2 or rx != door_col) else "window"
            else:
                part = "wall"
            tile = load_rgba(os.path.join(MT, "facades", facade_style, f"facade_{facade_style}_{part}_{pos}.png"))
            paste_over(img, tile, rx * 16, gy * 16)

    # Front awning above ground floor entrance
    if awning_color and has_door:
        aw_y = (bottom_row - 1) * 16 + 10
        aw_start = door_col - 1
        for i, side in enumerate(["left", "middle", "right"]):
            aw = load_rgba(os.path.join(MT, "awnings", f"awning_{awning_color}_{side}.png"))
            paste_over(img, aw, (aw_start + i) * 16, aw_y)

    # Hanging shop sign next to entrance
    if sign_file:
        sg = load_rgba(os.path.join(MT, "signs", sign_file))
        paste_over(img, sg, (door_col + 1) * 16, (bottom_row - 1) * 16 + 2)

    # Rooftop prop
    if roof_prop_file:
        rp = load_rgba(os.path.join(MT, "roof_props", roof_prop_file))
        paste_over(img, rp, 16, 10)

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


# 7 Town Buildings (2-story facade, ALL proper south-facing doors!)
save_png(build_building(7, 3, 2, "gravel", "siding", "blue", "", "solar_panel.png", False, True),
         r"assets\sprites\buildings\home_ext.png")
save_png(build_building(8, 3, 2, "membrane", "concrete", "blue", "", "satellite_dish.png", True, True, (0.90, 0.96, 1.12)),
         r"assets\sprites\buildings\clubhouse_ext.png")
save_png(build_building(7, 3, 2, "gravel", "brick", "", "sign_books.png", "antenna.png", False, True),
         r"assets\sprites\buildings\press_ext.png")
save_png(build_building(7, 3, 2, "gravel", "plaster", "red", "sign_cafe.png", "skylight.png", True, True),
         r"assets\sprites\buildings\gol_cafe_ext.png")
save_png(build_building(8, 3, 2, "membrane", "concrete", "", "", "ac_unit.png", True, True, (0.86, 0.72, 1.15)),
         r"assets\sprites\buildings\nightclub_ext.png")
save_png(build_building(7, 3, 2, "gravel", "plaster", "green", "sign_shop.png", "vent.png", True, True),
         r"assets\sprites\buildings\sport_shop_ext.png")
save_png(build_building(7, 3, 2, "gravel", "brick", "yellow", "sign_bakery.png", "ac_unit.png", True, True),
         r"assets\sprites\buildings\corner_cafe_ext.png")

# 7 Multi-Story City Buildings (3-story urban facade = 96px tall, south-facing doors!)
save_png(build_building(7, 3, 3, "membrane", "brick", "blue", "", "water_tank.png", False, True, (0.98, 0.98, 1.02)),
         r"assets\sprites\buildings\city_home_ext.png")
save_png(build_building(8, 3, 3, "membrane", "concrete", "blue", "", "satellite_dish.png", True, True, (0.86, 0.95, 1.15)),
         r"assets\sprites\buildings\city_clubhouse_ext.png")
save_png(build_building(7, 3, 3, "membrane", "concrete", "", "sign_books.png", "antenna.png", False, True, (0.95, 0.96, 1.05)),
         r"assets\sprites\buildings\city_press_ext.png")
save_png(build_building(7, 3, 3, "gravel", "plaster", "red", "sign_cafe.png", "skylight.png", True, True, (1.03, 0.99, 0.95)),
         r"assets\sprites\buildings\city_gol_cafe_ext.png")
save_png(build_building(8, 3, 3, "membrane", "concrete", "", "", "ac_unit.png", True, True, (0.80, 0.65, 1.18)),
         r"assets\sprites\buildings\city_nightclub_ext.png")
save_png(build_building(7, 3, 3, "membrane", "plaster", "green", "sign_shop.png", "vent.png", True, True, (0.96, 1.02, 1.04)),
         r"assets\sprites\buildings\city_sport_shop_ext.png")
save_png(build_building(7, 3, 3, "gravel", "brick", "yellow", "sign_bakery.png", "water_tank.png", True, True),
         r"assets\sprites\buildings\city_corner_cafe_ext.png")

# 2 Decorative Urban Apartment Blocks (96x96 = 6x6 tiles, for framing city streets!)
save_png(build_building(6, 3, 3, "membrane", "brick", "", "", "water_tank.png", False, False, (0.90, 0.88, 0.90)),
         r"assets\sprites\buildings\city_decor_brick.png")
save_png(build_building(6, 3, 3, "membrane", "concrete", "", "", "ac_unit.png", True, False, (0.88, 0.92, 0.98)),
         r"assets\sprites\buildings\city_decor_concrete.png")

# ==============================================================================
# 3. EXTRA WORLD PROPS FOR COASTAL / RIVER / CITY VARIETY
# ==============================================================================
extra_props = [
    (os.path.join(MT, r"props\tree_cypress.png"), r"assets\sprites\props\tree_cypress.png"),
    (os.path.join(MT, r"props\tree_street_green.png"), r"assets\sprites\props\tree_street_green.png"),
    (os.path.join(MT, r"props\tree_street_autumn.png"), r"assets\sprites\props\tree_street_autumn.png"),
    (os.path.join(TD, r"props\tree_pine_green.png"), r"assets\sprites\props\tree_pine.png"),
    (os.path.join(MT, r"vehicles\taxi\taxi_right.png"), r"assets\sprites\props\taxi_right.png"),
    (os.path.join(MT, r"props\phone_booth.png"), r"assets\sprites\props\phone_booth.png"),
    (os.path.join(MT, r"props\bike_rack.png"), r"assets\sprites\props\bike_rack.png"),
    (os.path.join(TD, r"props\sign.png"), r"assets\sprites\props\signpost.png"),
    (os.path.join(MT, r"props\dumpster.png"), r"assets\sprites\props\dumpster.png"),
]
for src_p, dst_p in extra_props:
    copy_raw(src_p, dst_p)

print("WORLD_MAP_ASSETS_OK: atlas=128x128 buildings=16 extra_props=9")
